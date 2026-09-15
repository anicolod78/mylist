import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/shopping_list_meta.dart';
import '../services/crypto_service.dart';
import '../services/firestore_repository.dart';
import '../services/followed_lists_store.dart';

/// Gestisce l'elenco delle liste seguite da questo dispositivo (selezionabili
/// all'avvio) e le operazioni di creazione / aggiunta-per-ID.
class FollowedListsController extends ChangeNotifier {
  FollowedListsController(this._repo, this._store);

  final FirestoreRepository _repo;
  final FollowedListsStore _store;

  final List<ShoppingListMeta> _lists = [];
  bool _loading = true;
  String? _favoriteId;

  /// Impedisce che l'apertura automatica della preferita si ripeta ogni volta
  /// che si torna all'elenco (solo una volta per avvio dell'app).
  bool startupAutoOpenDone = false;

  bool get loading => _loading;
  List<ShoppingListMeta> get lists => List.unmodifiable(_lists);
  bool get isEmpty => _lists.isEmpty;

  String? get favoriteId => _favoriteId;
  bool isFavorite(String id) => _favoriteId == id;

  /// La lista preferita, se impostata ed esistente tra quelle seguite.
  ShoppingListMeta? get favorite {
    if (_favoriteId == null) return null;
    for (final l in _lists) {
      if (l.id == _favoriteId) return l;
    }
    return null;
  }

  Future<void> init() async {
    _lists
      ..clear()
      ..addAll(await _store.load());
    _favoriteId = await _store.favoriteId();
    _loading = false;
    notifyListeners();
  }

  /// Imposta (o azzera, passando lo stesso id già preferito) la lista preferita.
  Future<void> setFavorite(String? id) async {
    _favoriteId = id;
    await _store.setFavoriteId(id);
    notifyListeners();
  }

  /// Crea una nuova lista CIFRATA su Firestore e la aggiunge alle seguite.
  /// Genera una chiave AES nuova, tenuta solo sul dispositivo.
  Future<ShoppingListMeta> createList(String name) async {
    final cleaned = name.trim().isEmpty ? 'Lista della spesa' : name.trim();
    final keyBytes = ListCrypto.generateKey();
    final crypto = ListCrypto(keyBytes);
    final id = await _repo.createList(crypto.encryptText(cleaned));
    final meta = ShoppingListMeta(
      id: id,
      name: cleaned,
      key: base64.encode(keyBytes),
    );
    _lists.insert(0, meta);
    await _persist();
    notifyListeners();
    return meta;
  }

  /// Aggiunge una lista esistente tramite codice di condivisione
  /// (`listId#chiave`). Ritorna null in caso di successo, o un errore.
  Future<String?> addByCode(String rawCode) async {
    if (rawCode.trim().isEmpty) return 'Inserisci un codice valido.';
    final parsed = parseShareCode(rawCode);
    final id = parsed.id;
    if (id.isEmpty) return 'Codice non valido.';
    if (_lists.any((l) => l.id == id)) {
      return 'Questa lista è già tra le tue.';
    }

    String? encName;
    try {
      encName = await _repo.fetchListName(id);
    } catch (_) {
      return 'Errore di rete durante la verifica del codice.';
    }
    if (encName == null) return 'Nessuna lista trovata con questo codice.';

    final crypto = ListCrypto(parsed.key);
    _lists.insert(
      0,
      ShoppingListMeta(
        id: id,
        name: crypto.decryptText(encName),
        key: parsed.key == null ? null : base64.encode(parsed.key!),
      ),
    );
    await _persist();
    notifyListeners();
    return null;
  }

  /// Rimuove la lista SOLO da questo dispositivo (non la elimina da Firestore).
  Future<void> removeLocal(String id) async {
    _lists.removeWhere((l) => l.id == id);
    if (_favoriteId == id) {
      _favoriteId = null;
      await _store.setFavoriteId(null);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setLastSelected(String id) => _store.setLastSelectedId(id);
  Future<String?> lastSelectedId() => _store.lastSelectedId();

  Future<void> _persist() => _store.save(_lists);
}
