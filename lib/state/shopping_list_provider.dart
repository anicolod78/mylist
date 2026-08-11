import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/shopping_item.dart';
import '../services/crypto_service.dart';
import '../services/firestore_repository.dart';
import '../services/message_parser.dart';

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
  ShoppingListProvider(this._repo, this.listId, List<int>? keyBytes)
      : _crypto = ListCrypto(keyBytes) {
    _sub = _repo.itemsStream(listId).listen((snap) {
      _items
        ..clear()
        ..addAll(snap.items.map(
          (i) => i.copyWith(name: _crypto.decryptText(i.name)),
        ));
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

  List<ShoppingItem> get pending =>
      _items.where((i) => !i.purchased).toList();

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

  void removeItem(String id) => _repo.remove(listId, id);

  void confirmPurchased() {
    final ids =
        _items.where((i) => i.purchased).map((i) => i.id).toList();
    _repo.deleteItems(listId, ids);
  }

  String buildShareText() {
    final lines = pending.map((i) => '• ${i.name}').toList();
    if (lines.isEmpty) return 'La lista della spesa è vuota.';
    return 'Lista della spesa:\n${lines.join('\n')}';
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
