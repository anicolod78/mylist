import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/shopping_item.dart';

/// Persistenza locale della lista tramite SharedPreferences.
///
/// Funziona identica su Android e Web (su web usa localStorage).
/// È il punto in cui, in una fase 2, si potrebbe innestare un backend
/// (Firestore / API REST) mantenendo la stessa interfaccia.
class ListRepository {
  static const _key = 'shopping_list_v1';

  Future<List<ShoppingItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Dato corrotto: riparto pulito invece di crashare.
      return [];
    }
  }

  Future<void> save(List<ShoppingItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}
