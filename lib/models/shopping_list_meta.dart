import 'dart:convert';

import 'list_type.dart';

/// Riferimento locale a una lista condivisa: l'ID (= ID del documento
/// Firestore), il nome mostrato all'utente, la chiave di cifratura e il tipo.
///
/// La chiave (`key`, base64 della chiave AES) è salvata SOLO sul dispositivo e
/// nel codice di condivisione: non finisce mai su Firestore. `key == null`
/// indica una lista non cifrata (retrocompatibilità).
class ShoppingListMeta {
  final String id;
  final String name;
  final String? key;
  final ListType type;

  const ShoppingListMeta({
    required this.id,
    required this.name,
    this.key,
    this.type = ListType.shopping,
  });

  List<int>? get keyBytes => key == null ? null : base64.decode(key!);

  ShoppingListMeta copyWith({String? name, ListType? type}) => ShoppingListMeta(
        id: id,
        name: name ?? this.name,
        key: key,
        type: type ?? this.type,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'key': key, 'type': type.id};

  factory ShoppingListMeta.fromJson(Map<String, dynamic> json) =>
      ShoppingListMeta(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Lista',
        key: json['key'] as String?,
        type: ListType.byId(json['type'] as String?),
      );
}
