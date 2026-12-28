/// Tipo di lista: determina se gli articoli vengono raggruppati per settore
/// merceologico (lista spesa) o mostrati in un semplice elenco.
enum ListType {
  shopping(
    'shopping',
    'Lista spesa',
    '🛒',
    'Raggruppa per settore (frutta e verdura, salumi…)',
  ),
  plain(
    'plain',
    'Elenco',
    '📝',
    'Lista semplice, senza categorie',
  );

  const ListType(this.id, this.label, this.emoji, this.hint);

  final String id;
  final String label;
  final String emoji;
  final String hint;

  /// Se true gli articoli vanno raggruppati/ordinati per categoria.
  bool get categorized => this == ListType.shopping;

  /// Default = lista spesa, così le liste create prima di questa funzione
  /// mantengono il comportamento con categorie.
  static ListType byId(String? id) =>
      values.firstWhere((t) => t.id == id, orElse: () => ListType.shopping);
}
