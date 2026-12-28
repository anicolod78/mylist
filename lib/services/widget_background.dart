import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import '../models/shopping_list_meta.dart';
import 'category_learning.dart';
import 'crypto_service.dart';
import 'firestore_repository.dart';
import 'followed_lists_store.dart';
import 'widget_content.dart';

/// Nome univoco del task periodico di aggiornamento widget.
const String kWidgetRefreshTask = 'it.anicolod.mylist.widgetRefresh';

/// Entry-point del worker di background. Deve essere una funzione top-level
/// annotata con vm:entry-point perché gira in un isolate separato.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      await refreshFavoriteWidget();
    } catch (_) {
      // Non far fallire il task: verrà ritentato al prossimo ciclo.
    }
    return true;
  });
}

/// Scarica (una tantum) la lista preferita, la decifra e aggiorna il widget.
/// Usata sia dal background worker sia all'avvio dell'app.
Future<void> refreshFavoriteWidget() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  if (FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }

  final prefs = await SharedPreferences.getInstance();
  final favId = prefs.getString(FollowedListsStore.kFavoriteKey);
  final listsRaw = prefs.getString(FollowedListsStore.kListsKey);

  final meta = _findFavorite(favId, listsRaw);
  if (meta == null) {
    await pushWidgetData('Lista spesa',
        'Nessuna lista preferita.\nAprila nell\'app e impostala con ★.');
    return;
  }

  final learning = CategoryLearning();
  await learning.load();

  final repo = FirestoreRepository();
  final items = await repo.fetchItemsOnce(meta.id);
  final crypto = ListCrypto(meta.keyBytes);
  final pending = items
      .where((i) => !i.purchased)
      .map((i) => widgetItemFromEncrypted(crypto, i.name, i.category, learning))
      .toList();

  final c = renderWidgetContent(meta.name, pending,
      categorized: meta.type.categorized);
  await pushWidgetData(c.title, c.body);
}

ShoppingListMeta? _findFavorite(String? favId, String? listsRaw) {
  if (favId == null || listsRaw == null) return null;
  try {
    final decoded = jsonDecode(listsRaw) as List<dynamic>;
    for (final e in decoded) {
      final m = ShoppingListMeta.fromJson(e as Map<String, dynamic>);
      if (m.id == favId) return m;
    }
  } catch (_) {}
  return null;
}
