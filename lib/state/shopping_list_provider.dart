import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/category.dart';
import '../models/list_type.dart';
import '../models/shopping_item.dart';
import '../services/category_learning.dart';
import '../services/crypto_service.dart';
import '../services/firestore_repository.dart';
import '../services/message_parser.dart';

/// Un gruppo di articoli appartenenti allo stesso settore merceologico.
typedef CategoryGroup = ({ShoppingCategory category, List<ShoppingItem> items});

/// Stato di sincronizzazione della lista con il server.
enum SyncStatus {
  /// In attesa del primo dato dal server.
  connecting,

  /// Allineata col server.
  synced,

  /// Modifiche locali non ancora confermate dal server.
  pending,

  /// Nessuna connessione al server: si lavora sulla cache locale.
  offline,
}

/// Stato di UNA lista della spesa condivisa (identificata da [listId]),
/// alimentato in tempo reale da Firestore.
///
/// Le scritture vanno su Firestore; la UI si aggiorna tramite lo stream degli
/// snapshot (Firestore applica subito le modifiche in locale, quindi la
/// risposta è immediata anche offline).
class ShoppingListProvider extends ChangeNotifier {
  ShoppingListProvider(this._repo, this.listId, List<int>? keyBytes,
      this._learning, this.type)
      : _crypto = ListCrypto(keyBytes) {
    _sub = _repo.itemsStream(listId).listen((snap) {
      _items
        ..clear()
        ..addAll(snap.items.map(_decryptItem));
      _loading = false;
      _syncStatus = _statusFrom(snap);
      notifyListeners();
    }, onError: (_) {
      _loading = false;
      _syncStatus = SyncStatus.offline;
      notifyListeners();
    });
  }

  final FirestoreRepository _repo;
  final String listId;
  final ListCrypto _crypto;
  final CategoryLearning _learning;
  final ListType type;

  /// Se true gli articoli sono raggruppati per settore (lista spesa).
  bool get categorized => type.categorized;

  final List<ShoppingItem> _items = [];
  bool _loading = true;
  SyncStatus _syncStatus = SyncStatus.connecting;
  StreamSubscription? _sub;

  bool get loading => _loading;
  SyncStatus get syncStatus => _syncStatus;

  SyncStatus _statusFrom(ListItemsSnapshot snap) {
    if (snap.hasPendingWrites) return SyncStatus.pending;
    if (snap.fromCache) return SyncStatus.offline;
    return SyncStatus.synced;
  }

  ShoppingItem _decryptItem(ShoppingItem i) => ShoppingItem(
        id: i.id,
        name: _crypto.decryptText(i.name),
        purchased: i.purchased,
        createdAt: i.createdAt,
        category: i.category == null ? null : _crypto.decryptText(i.category!),
      );

  /// Categoria effettiva: override sull'articolo, poi regola appresa, poi
  /// euristica statica.
  ShoppingCategory categoryOf(ShoppingItem i) =>
      _learning.resolve(i.name, i.category);

  /// Categoria che verrebbe assegnata automaticamente a un nome (appresa o
  /// statica), per mostrarla nell'opzione "Automatico".
  ShoppingCategory autoCategoryFor(String name) => _learning.auto(name);

  List<ShoppingItem> get pending =>
      _items.where((i) => !i.purchased).toList();

  /// Articoli da comprare raggruppati per settore, in ordine di supermercato.
  List<CategoryGroup> get pendingGrouped {
    final byCat = <ShoppingCategory, List<ShoppingItem>>{};
    for (final i in _items.where((i) => !i.purchased)) {
      byCat.putIfAbsent(categoryOf(i), () => []).add(i);
    }
    return ShoppingCategory.values
        .where((c) => byCat.containsKey(c))
        .map((c) => (category: c, items: byCat[c]!))
        .toList();
  }

  List<ShoppingItem> get purchased =>
      _items.where((i) => i.purchased).toList();

  int get purchasedCount => _items.where((i) => i.purchased).length;

  bool get isEmpty => _items.isEmpty;

  /// Aggiunge un elemento (dedup case-insensitive tra i pending).
  /// Ritorna false se già presente.
  bool addItem(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    if (_existsPending(trimmed)) return false;
    _repo.addItem(listId, _crypto.encryptText(trimmed));
    return true;
  }

  /// Aggiunge molti elementi da un testo grezzo; ritorna quanti ne inserisce.
  int addFromMessage(String rawText) {
    final names = MessageParser.parse(rawText);
    final toAdd = <String>[];
    for (final n in names) {
      final t = n.trim();
      if (t.isEmpty) continue;
      if (_existsPending(t) || toAdd.any((x) => x.toLowerCase() == t.toLowerCase())) {
        continue;
      }
      toAdd.add(t);
    }
    if (toAdd.isNotEmpty) {
      _repo.addMany(listId, toAdd.map(_crypto.encryptText).toList());
    }
    return toAdd.length;
  }

  void togglePurchased(String id) {
    final item = _byId(id);
    if (item == null) return;
    _repo.setPurchased(listId, id, !item.purchased);
  }

  void editItem(String id, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    _repo.rename(listId, id, _crypto.encryptText(trimmed));
  }

  /// Imposta l'override di categoria sul singolo articolo (sincronizzato,
  /// cifrato); [category] null = torna ad automatico.
  void setCategory(String id, ShoppingCategory? category) {
    _repo.setCategory(
      listId,
      id,
      category == null ? null : _crypto.encryptText(category.id),
    );
  }

  /// Registra la scelta manuale per arricchire il classificatore: gli articoli
  /// futuri con lo stesso nome verranno categorizzati così in automatico.
  Future<void> rememberCategory(String name, ShoppingCategory category) async {
    await _learning.remember(name, category);
    notifyListeners(); // riflette l'apprendimento su articoli con lo stesso nome
  }

  void removeItem(String id) => _repo.remove(listId, id);

  void confirmPurchased() {
    final ids =
        _items.where((i) => i.purchased).map((i) => i.id).toList();
    _repo.deleteItems(listId, ids);
  }

  String buildShareText() {
    final items = pending;
    if (items.isEmpty) return 'La lista è vuota.';

    // Elenco semplice: lista piatta senza categorie.
    if (!categorized) {
      final lines = items.map((i) => '• ${i.name}').join('\n');
      return 'Lista:\n$lines';
    }

    // Lista spesa: raggruppata per settore.
    final buffer = StringBuffer('Lista della spesa:');
    for (final g in pendingGrouped) {
      buffer.write('\n\n${g.category.emoji} ${g.category.label}');
      for (final i in g.items) {
        buffer.write('\n• ${i.name}');
      }
    }
    return buffer.toString();
  }

  bool _existsPending(String name) => _items.any(
        (i) => !i.purchased && i.name.toLowerCase() == name.toLowerCase(),
      );

  ShoppingItem? _byId(String id) {
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
