import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gestisce il font usato per gli elementi della lista.
///
/// L'utente finale può scegliere un file `.ttf`/`.otf` dal dispositivo: i byte
/// vengono caricati a runtime con [FontLoader] e persistiti (base64) così il
/// font resta impostato anche dopo il riavvio dell'app.
class FontController extends ChangeNotifier {
  static const _defaultFamily = 'PatrickHand';
  static const _kFamily = 'custom_font_family';
  static const _kBytes = 'custom_font_b64';
  static const _kName = 'custom_font_name';

  /// Limite prudenziale sulla dimensione del file font.
  static const int _maxBytes = 8 * 1024 * 1024;

  String _family = _defaultFamily;
  String? _customName;

  /// Famiglia font attualmente in uso (da passare a [TextStyle.fontFamily]).
  String get family => _family;

  /// Nome del file font scelto dall'utente, se presente.
  String? get customName => _customName;

  bool get isCustom => _customName != null;

  /// Carica l'eventuale font personalizzato salvato in precedenza.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final family = prefs.getString(_kFamily);
    final b64 = prefs.getString(_kBytes);
    if (family == null || b64 == null) return;

    try {
      final bytes = base64Decode(b64);
      await _loadFont(family, bytes);
      _family = family;
      _customName = prefs.getString(_kName);
      notifyListeners();
    } catch (_) {
      // Font salvato non valido: torno al predefinito senza bloccare l'app.
      await _clear(prefs);
    }
  }

  /// Apre il selettore file, carica e persiste il font scelto.
  /// Ritorna null in caso di successo o annullamento, oppure un messaggio
  /// d'errore da mostrare all'utente.
  Future<String?> pickFromFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['ttf', 'otf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null; // annullato

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      return 'Impossibile leggere il file selezionato.';
    }
    if (bytes.length > _maxBytes) {
      return 'File troppo grande (max 8 MB).';
    }

    // Nome famiglia univoco per evitare collisioni nella cache dei font.
    final family = 'UserFont_${DateTime.now().millisecondsSinceEpoch}';
    try {
      await _loadFont(family, bytes);
    } catch (_) {
      return 'Il file non sembra un font valido.';
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kFamily, family);
    await prefs.setString(_kBytes, base64Encode(bytes));
    await prefs.setString(_kName, file.name);

    _family = family;
    _customName = file.name;
    notifyListeners();
    return null;
  }

  /// Ripristina il font predefinito (Patrick Hand).
  Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await _clear(prefs);
    _family = _defaultFamily;
    _customName = null;
    notifyListeners();
  }

  Future<void> _loadFont(String family, Uint8List bytes) async {
    final loader = FontLoader(family)
      ..addFont(Future.value(
        bytes.buffer.asByteData(bytes.offsetInBytes, bytes.lengthInBytes),
      ));
    await loader.load();
  }

  Future<void> _clear(SharedPreferences prefs) async {
    await prefs.remove(_kFamily);
    await prefs.remove(_kBytes);
    await prefs.remove(_kName);
  }
}
