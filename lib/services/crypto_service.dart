import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;

/// Cifratura end-to-end dei contenuti di una lista (AES-256-GCM).
///
/// La chiave NON viene mai salvata su Firestore: sta solo sui dispositivi e
/// viaggia dentro il "codice di condivisione". Così chi ha accesso al database
/// (anche l'amministratore Firebase) vede solo testo cifrato.
///
/// I testi cifrati hanno prefisso `v1:` per distinguerli da eventuali dati in
/// chiaro (retrocompatibilità con liste create prima della cifratura).
class ListCrypto {
  ListCrypto(this.keyBytes)
      : _encrypter = keyBytes == null
            ? null
            : enc.Encrypter(
                enc.AES(
                  enc.Key(Uint8List.fromList(keyBytes)),
                  mode: enc.AESMode.gcm,
                ),
              );

  /// Chiave AES a 256 bit (32 byte). Null = lista non cifrata.
  final List<int>? keyBytes;
  final enc.Encrypter? _encrypter;

  bool get enabled => _encrypter != null;

  String encryptText(String plain) {
    final e = _encrypter;
    if (e == null) return plain;
    final iv = enc.IV.fromSecureRandom(12);
    final encrypted = e.encrypt(plain, iv: iv);
    return 'v1:${base64.encode([...iv.bytes, ...encrypted.bytes])}';
  }

  String decryptText(String token) {
    final e = _encrypter;
    if (e == null || !token.startsWith('v1:')) return token; // legacy/plaintext
    try {
      final raw = base64.decode(token.substring(3));
      final iv = enc.IV(Uint8List.fromList(raw.sublist(0, 12)));
      final ct = enc.Encrypted(Uint8List.fromList(raw.sublist(12)));
      return e.decrypt(ct, iv: iv);
    } catch (_) {
      return token; // chiave sbagliata o dato non decifrabile
    }
  }

  /// Genera una nuova chiave AES-256 casuale.
  static List<int> generateKey() => enc.Key.fromSecureRandom(32).bytes;
}

/// Costruisce il codice di condivisione `listId#chiaveBase64url`.
/// Senza chiave (lista non cifrata) restituisce solo l'id.
String buildShareCode(String id, List<int>? keyBytes) =>
    keyBytes == null ? id : '$id#${base64Url.encode(keyBytes)}';

/// Estrae id ed eventuale chiave da un codice di condivisione.
({String id, List<int>? key}) parseShareCode(String code) {
  final t = code.trim();
  final i = t.indexOf('#');
  if (i < 0) return (id: t, key: null);
  final id = t.substring(0, i);
  try {
    return (id: id, key: base64Url.decode(t.substring(i + 1)));
  } catch (_) {
    return (id: id, key: null);
  }
}
