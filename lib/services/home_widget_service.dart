import 'dart:async';

import 'package:flutter/foundation.dart';

import '../state/followed_lists_controller.dart';
import 'category_learning.dart';
import 'crypto_service.dart';
import 'firestore_repository.dart';
import 'widget_content.dart';

/// Alimenta il widget della home screen (Android) con il contenuto della lista
/// PREFERITA MENTRE l'app è viva: resta in ascolto della lista preferita e
/// aggiorna il widget a ogni modifica in tempo reale.
///
/// L'aggiornamento ad app chiusa è gestito separatamente dal task di background
/// (workmanager, vedi widget_background.dart). Su Web è un no-op sicuro.
class HomeWidgetService {
  FirestoreRepository? _repo;
  FollowedListsController? _lists;
  CategoryLearning? _learning;
  StreamSubscription? _sub;
  String? _boundFavId;

  void bind(FirestoreRepository repo, FollowedListsController lists,
      CategoryLearning learning) {
    if (kIsWeb) return;
    _repo = repo;
    _lists = lists;
    _learning = learning;
    lists.addListener(_onListsChanged);
    _resubscribe();
  }

  void _onListsChanged() => _resubscribe();

  void _resubscribe() {
    final fav = _lists?.favorite;
    if (fav?.id == _boundFavId && _sub != null) return; // nessun cambiamento
    _sub?.cancel();
    _sub = null;
    _boundFavId = fav?.id;

    if (fav == null) {
      pushWidgetData('Lista spesa',
          'Nessuna lista preferita.\nAprila nell\'app e impostala con ★.');
      return;
    }

    final crypto = ListCrypto(fav.keyBytes);
    _sub = _repo!.itemsStream(fav.id).listen((snap) {
      final pending = snap.items
          .where((i) => !i.purchased)
          .map((i) =>
              widgetItemFromEncrypted(crypto, i.name, i.category, _learning!))
          .toList();
      final c = renderWidgetContent(fav.name, pending,
          categorized: fav.type.categorized);
      pushWidgetData(c.title, c.body);
    }, onError: (_) {});
  }

  void dispose() {
    _lists?.removeListener(_onListsChanged);
    _sub?.cancel();
  }
}
