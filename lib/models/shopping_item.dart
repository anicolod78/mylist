import 'package:uuid/uuid.dart';

/// Un singolo elemento della lista della spesa.
class ShoppingItem {
  final String id;

  /// Testo mostrato (es. "latte", "2 uova").
  final String name;

  /// Se true l'elemento è stato spuntato come acquistato ma NON ancora
  /// eliminato: attende la conferma dell'utente.
  final bool purchased;

  /// Momento di inserimento, usato per ordinare la lista.
  final DateTime createdAt;

  /// Override manuale della categoria (id di ShoppingCategory). Se null, la
  /// categoria viene dedotta automaticamente dal nome.
  final String? category;

  ShoppingItem({
    String? id,
    required this.name,
    this.purchased = false,
    DateTime? createdAt,
    this.category,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  ShoppingItem copyWith({String? name, bool? purchased}) => ShoppingItem(
        id: id,
        name: name ?? this.name,
        purchased: purchased ?? this.purchased,
        createdAt: createdAt,
        category: category,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'purchased': purchased,
        'createdAt': createdAt.toIso8601String(),
        if (category != null) 'category': category,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
        id: json['id'] as String,
        name: json['name'] as String,
        purchased: json['purchased'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        category: json['category'] as String?,
      );
}
