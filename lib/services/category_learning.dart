import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/category.dart';

/// Classificatore "che impara": memorizza le correzioni manuali di categoria
/// (nome articolo → settore) per applicarle automaticamente agli articoli
/// futuri con lo stesso nome.
///
/// I dati sono salvati SOLO in locale (SharedPreferences), coerentemente col
/// modello di privacy: nessun nome in chiaro finisce sul server. È quindi un
/// apprendimento per-dispositivo.
class CategoryLearning {
  static const _key = 'learned_categories_v1';

  final Map<String, String> _map = {}; // nomeNormalizzato -> categoryId

  static String normalize(String s) =>
      s.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _map
          ..clear()
          ..addAll(decoded.map((k, v) => MapEntry(k, v as String)));
      }
    } catch (_) {
      // dato corrotto: si riparte a vuoto
    }
  }

  /// Categoria effettiva di un articolo:
  /// 1) override manuale sul singolo articolo (se presente);
  /// 2) regola appresa per quel nome;
  /// 3) euristica statica sul nome.
  ShoppingCategory resolve(String name, String? overrideId) {
    if (overrideId != null) return ShoppingCategory.byId(overrideId);
    final learned = _map[normalize(name)];
    if (learned != null) return ShoppingCategory.byId(learned);
    return ShoppingCategory.classify(name);
  }

  /// Categoria che verrebbe assegnata automaticamente (appresa o statica),
  /// ignorando eventuali override sul singolo articolo.
  ShoppingCategory auto(String name) => resolve(name, null);

  bool hasLearned(String name) => _map.containsKey(normalize(name));
  int get count => _map.length;

  Future<void> remember(String name, ShoppingCategory category) async {
    final key = normalize(name);
    if (key.isEmpty) return;
    if (_map[key] == category.id) return; // già così
    _map[key] = category.id;
    await _persist();
  }

  Future<void> forget(String name) async {
    if (_map.remove(normalize(name)) != null) await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_map));
    } catch (_) {}
  }
}
