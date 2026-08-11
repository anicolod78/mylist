import 'dart:convert';

/// Riferimento locale a una lista condivisa: l'ID (= ID del documento
/// Firestore), il nome mostrato all'utente e la chiave di cifratura.
///
/// La chiave (`key`, base64 della chiave AES) è salvata SOLO sul dispositivo e
/// nel codice di condivisione: non finisce mai su Firestore. `key == null`
/// indica una lista non cifrata (retrocompatibilità).
class ShoppingListMeta {
  final String id;
  final String name;
  final String? key;

  const ShoppingListMeta({required this.id, required this.name, this.key});

  List<int>? get keyBytes => key == null ? null : base64.decode(key!);

  ShoppingListMeta copyWith({String? name}) =>
      ShoppingListMeta(id: id, name: name ?? this.name, key: key);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'key': key};

  factory ShoppingListMeta.fromJson(Map<String, dynamic> json) =>
      ShoppingListMeta(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Lista',
        key: json['key'] as String?,
      );
}
