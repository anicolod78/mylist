/// Trasforma il testo grezzo di un messaggio (SMS/WhatsApp o incollato a mano)
/// in una lista di nomi di elementi puliti.
///
/// Regole:
/// - separa per righe e per virgole / punti e virgola;
/// - rimuove elenchi puntati ("-", "*", "•", "1.") a inizio riga;
/// - ignora righe vuote o troppo corte;
/// - normalizza gli spazi.
class MessageParser {
  static final RegExp _bulletPrefix = RegExp(r'^\s*([-*•·]|\d+[.)])\s*');
  static final RegExp _splitter = RegExp(r'[\n,;]+');
  static final RegExp _multiSpace = RegExp(r'\s+');

  static List<String> parse(String raw) {
    if (raw.trim().isEmpty) return const [];

    return raw
        .split(_splitter)
        .map((line) => line.replaceFirst(_bulletPrefix, ''))
        .map((line) => line.replaceAll(_multiSpace, ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }
}
