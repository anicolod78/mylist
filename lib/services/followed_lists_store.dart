import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/shopping_list_meta.dart';

/// Persistenza locale (SharedPreferences) dell'elenco delle liste che QUESTO
/// dispositivo segue, più l'ultima aperta. I dati veri delle liste stanno su
/// Firestore; qui teniamo solo i riferimenti (id + nome).
class FollowedListsStore {
  static const _kLists = 'followed_lists_v1';
  static const _kLast = 'last_list_id_v1';
  static const _kFavorite = 'favorite_list_id_v1';

  // Esposte per l'isolate di background del widget (legge le stesse prefs).
  static const kListsKey = _kLists;
  static const kFavoriteKey = _kFavorite;

  Future<List<ShoppingListMeta>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLists);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => ShoppingListMeta.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<ShoppingListMeta> lists) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLists,
      jsonEncode(lists.map((e) => e.toJson()).toList()),
    );
  }

  Future<String?> lastSelectedId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLast);
  }

  Future<void> setLastSelectedId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_kLast);
    } else {
      await prefs.setString(_kLast, id);
    }
  }

  /// ID della lista preferita (aperta automaticamente all'avvio).
  Future<String?> favoriteId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kFavorite);
  }

  Future<void> setFavoriteId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_kFavorite);
    } else {
      await prefs.setString(_kFavorite, id);
    }
  }
}
