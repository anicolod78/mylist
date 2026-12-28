import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shopping_item.dart';

/// Elementi di una lista + metadata di sincronizzazione dello snapshot.
class ListItemsSnapshot {
  const ListItemsSnapshot({
    required this.items,
    required this.fromCache,
    required this.hasPendingWrites,
  });

  final List<ShoppingItem> items;

  /// I dati provengono dalla cache locale (tipicamente: offline o non ancora
  /// confermati dal server).
  final bool fromCache;

  /// Ci sono scritture locali non ancora confermate dal server.
  final bool hasPendingWrites;
}

/// Accesso a Firestore per liste della spesa condivise.
///
/// Struttura dati:
///   lists/{listId}                     -> { name, createdAt }
///   lists/{listId}/items/{itemId}      -> { name, purchased, createdAt }
///
/// L'`{listId}` (ID casuale del documento) è l'identificativo di sharing:
/// chi lo conosce può aprire la lista sul proprio dispositivo.
class FirestoreRepository {
  FirestoreRepository([FirebaseFirestore? firestore]) : _override = firestore;

  final FirebaseFirestore? _override;

  // Risolto pigramente: FirebaseFirestore.instance richiede Firebase già
  // inizializzato, quindi non lo tocchiamo alla costruzione del repository.
  FirebaseFirestore get _db => _override ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _lists =>
      _db.collection('lists');

  CollectionReference<Map<String, dynamic>> _items(String listId) =>
      _lists.doc(listId).collection('items');

  /// Crea una nuova lista e ne restituisce l'ID di sharing.
  /// [typeId] è il tipo lista ('shopping' | 'plain'), salvato in chiaro.
  Future<String> createList(String name, String typeId) async {
    final doc = _lists.doc();
    await doc.set({
      'name': name,
      'type': typeId,
      'createdAt': Timestamp.now(),
    });
    return doc.id;
  }

  /// Nome (cifrato) e tipo della lista, o null se non esiste.
  Future<({String name, String? typeId})?> fetchListInfo(String listId) async {
    final snap = await _lists.doc(listId).get();
    if (!snap.exists) return null;
    final data = snap.data();
    return (
      name: (data?['name'] as String?) ?? 'Lista',
      typeId: data?['type'] as String?,
    );
  }

  Future<void> renameList(String listId, String name) =>
      _lists.doc(listId).update({'name': name});

  Future<void> setListType(String listId, String typeId) =>
      _lists.doc(listId).update({'type': typeId});

  /// Stream in tempo reale degli elementi della lista, dai più recenti.
  /// Include i metadata (`isFromCache`, `hasPendingWrites`) per derivare lo
  /// stato di sincronizzazione.
  Stream<ListItemsSnapshot> itemsStream(String listId) {
    return _items(listId)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => ListItemsSnapshot(
              items: snap.docs.map(_itemFromDoc).toList(),
              fromCache: snap.metadata.isFromCache,
              hasPendingWrites: snap.metadata.hasPendingWrites,
            ));
  }

  /// Lettura una tantum degli elementi (usata dal task di background del
  /// widget, che non può tenere aperto uno stream).
  Future<List<ShoppingItem>> fetchItemsOnce(String listId) async {
    final snap = await _items(listId)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map(_itemFromDoc).toList();
  }

  ShoppingItem _itemFromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final ts = data['createdAt'];
    return ShoppingItem(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      purchased: (data['purchased'] as bool?) ?? false,
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      category: data['category'] as String?,
    );
  }

  Future<void> addItem(String listId, String name) {
    return _items(listId).add({
      'name': name,
      'purchased': false,
      'createdAt': Timestamp.now(),
    });
  }

  Future<void> addMany(String listId, List<String> names) async {
    if (names.isEmpty) return;
    final batch = _db.batch();
    final now = DateTime.now();
    for (var i = 0; i < names.length; i++) {
      final ref = _items(listId).doc();
      batch.set(ref, {
        'name': names[i],
        'purchased': false,
        // Micro-incrementi per preservare l'ordine di inserimento.
        'createdAt': Timestamp.fromDate(now.add(Duration(milliseconds: i))),
      });
    }
    await batch.commit();
  }

  Future<void> setPurchased(String listId, String itemId, bool value) {
    return _items(listId).doc(itemId).update({'purchased': value});
  }

  Future<void> rename(String listId, String itemId, String name) {
    return _items(listId).doc(itemId).update({'name': name});
  }

  /// Imposta (o rimuove, con [encCategory] null) l'override di categoria.
  Future<void> setCategory(String listId, String itemId, String? encCategory) {
    return _items(listId).doc(itemId).update({
      'category': encCategory ?? FieldValue.delete(),
    });
  }

  Future<void> remove(String listId, String itemId) {
    return _items(listId).doc(itemId).delete();
  }

  Future<void> deleteItems(String listId, List<String> itemIds) async {
    if (itemIds.isEmpty) return;
    final batch = _db.batch();
    for (final id in itemIds) {
      batch.delete(_items(listId).doc(id));
    }
    await batch.commit();
  }
}
