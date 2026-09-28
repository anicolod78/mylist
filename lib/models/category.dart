/// Settori merceologici per ordinare la lista come un percorso di spesa.
/// L'ordine dell'enum è l'ordine di visualizzazione (tipico giro supermercato).
enum ShoppingCategory {
  ortofrutta('Frutta e verdura', '🥬'),
  panetteria('Pane e panetteria', '🥖'),
  carnePesce('Carne e pesce', '🥩'),
  salumiFormaggi('Salumi e formaggi', '🧀'),
  latticiniUova('Latticini e uova', '🥚'),
  gastronomia('Gastronomia', '🍲'),
  surgelati('Surgelati', '🧊'),
  colazioneDolci('Colazione e dolci', '🍪'),
  dispensa('Dispensa e scatolame', '🥫'),
  bevande('Bevande', '🥤'),
  curaCasa('Cura casa', '🧽'),
  igienePersona('Igiene persona', '🧴'),
  altro('Altro', '🛒');

  const ShoppingCategory(this.label, this.emoji);

  final String label;
  final String emoji;

  /// Identificativo stabile salvato (nome dell'enum).
  String get id => name;

  static ShoppingCategory byId(String? id) =>
      values.firstWhere((c) => c.name == id, orElse: () => altro);

  /// Indovina la categoria dal nome dell'articolo (euristica, sovrascrivibile).
  static ShoppingCategory classify(String rawName) {
    final n = _normalize(rawName);
    for (final entry in _rules) {
      for (final kw in entry.$2) {
        if (n.contains(kw)) return entry.$1;
      }
    }
    return altro;
  }

  static String _normalize(String s) => s.toLowerCase().trim();

  /// Regole in ordine di PRIORITÀ (la prima che combacia vince). L'ordine è
  /// scelto per ridurre i conflitti (es. "passata di pomodoro" → dispensa
  /// prima che "pomodoro" cada in ortofrutta).
  static final List<(ShoppingCategory, List<String>)> _rules = [
    (curaCasa, [
      'detersiv', 'detergent', 'ammorbidente', 'candeggina', 'sgrassatore',
      'anticalcare', 'lavastoviglie', 'piatti', 'carta igienica', 'scottex',
      'tovagliol', 'sacchetti', 'spugn', 'sapone piatti', 'lampadin', 'pile',
      'straccio', 'panno',
    ]),
    (igienePersona, [
      'shampoo', 'balsamo', 'bagnoschiuma', 'doccia', 'dentifricio',
      'spazzolino', 'collutorio', 'deodorante', 'assorbenti', 'pannolin',
      'rasoi', 'schiuma da barba', 'cotone', 'salviett', 'crema', 'sapone',
      'fazzoletti',
    ]),
    (surgelati, [
      'surgelat', 'gelato', 'gelati', 'bastoncini', 'ghiaccio', 'sofficini',
    ]),
    (bevande, [
      'acqua', 'vino', 'birra', 'succo', 'succhi', 'coca', 'cola', 'aranciata',
      'bibit', 'spremuta', 'tè freddo', 'the freddo', 'gassosa', 'tonica',
      'spuman', 'prosecco',
    ]),
    (salumiFormaggi, [
      'prosciutto', 'salame', 'salamin', 'mortadella', 'speck', 'bresaola',
      'pancetta', 'coppa', 'wurstel', 'wurstel', 'formaggi', 'parmigian',
      'grana', 'mozzarella', 'gorgonzola', 'pecorino', 'stracchino',
      'philadelphia', 'brie', 'emmental', 'fontina', 'scamorza', 'asiago',
      'provolone', 'taleggio',
    ]),
    (carnePesce, [
      'carne', 'manzo', 'vitello', 'maiale', 'pollo', 'tacchino', 'salsicc',
      'macinat', 'hamburger', 'bistecc', 'costine', 'arrosto', 'pesce',
      'pesci', 'salmone', 'gamber', 'cozze', 'vongole', 'merluzzo', 'orata',
      'branzino', 'calamari', 'alici', 'sogliola', 'platessa',
    ]),
    (latticiniUova, [
      'latte', 'uova', 'uovo', 'yogurt', 'burro', 'panna', 'mascarpone',
      'besciamella', 'ricotta', 'kefir',
    ]),
    (panetteria, [
      'pane', 'pancarr', 'baguette', 'focaccia', 'grissini', 'cracker',
      'piadina', 'brioche', 'cornetti', 'michette', 'ciabatta', 'schiacciata',
    ]),
    (colazioneDolci, [
      'biscott', 'cereali', 'marmellata', 'confettura', 'miele', 'nutella',
      'crema spalmabile', 'cioccolat', 'merendine', 'fette biscottate',
      'caffè', 'caffe', 'tè', 'the', 'zucchero', 'torta', 'wafer', 'caramelle',
      'fette', 'plumcake', 'croissant',
    ]),
    (dispensa, [
      'pasta', 'spaghetti', 'penne', 'riso', 'farina', 'sale', 'olio',
      'aceto', 'passata', 'pelati', 'legumi', 'fagioli', 'ceci', 'lenticchie',
      'mais', 'sugo', 'brodo', 'dado', 'spezie', 'pangrattato', 'conserve',
      'tonno', 'scatolame', 'origano', 'lievito',
    ]),
    (gastronomia, [
      'olive', 'sott\'olio', 'sottaceti', 'insalata russa', 'rosticceria',
      'piatti pronti', 'lasagne pronte', 'polpette',
    ]),
    (ortofrutta, [
      'mela', 'mele', 'banan', 'pera', 'pere', 'aranc', 'limon', 'pomodor',
      'insalata', 'lattuga', 'zucchin', 'melanzan', 'peperon', 'patat',
      'cipoll', 'aglio', 'carot', 'finocchi', 'spinaci', 'funghi', 'uva',
      'fragol', 'pesca', 'pesche', 'albicocc', 'kiwi', 'avocado', 'broccoli',
      'cavolo', 'verza', 'sedano', 'zucca', 'mandarin', 'clementine',
      'prezzemolo', 'basilico', 'rucola', 'frutta', 'verdura', 'ortaggi',
      'ciliege', 'ciliegie', 'anguria', 'melone', 'nespole', 'fichi',
    ]),
  ];
}
