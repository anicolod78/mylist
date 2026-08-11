import 'package:flutter_test/flutter_test.dart';
import 'package:mylist/services/crypto_service.dart';

void main() {
  group('ListCrypto', () {
    test('round-trip: decrypt(encrypt(x)) == x', () {
      final crypto = ListCrypto(ListCrypto.generateKey());
      const plain = 'latte, 2 uova 🥚';
      final token = crypto.encryptText(plain);
      expect(token.startsWith('v1:'), isTrue);
      expect(token, isNot(contains('latte'))); // niente testo in chiaro
      expect(crypto.decryptText(token), plain);
    });

    test('nonce casuale: due cifrature dello stesso testo differiscono', () {
      final crypto = ListCrypto(ListCrypto.generateKey());
      expect(crypto.encryptText('pane'), isNot(crypto.encryptText('pane')));
    });

    test('chiave sbagliata non rivela il testo', () {
      final a = ListCrypto(ListCrypto.generateKey());
      final b = ListCrypto(ListCrypto.generateKey());
      final token = a.encryptText('segreto');
      expect(b.decryptText(token), isNot('segreto'));
    });

    test('senza chiave = passthrough (retrocompatibilità)', () {
      final plain = ListCrypto(null);
      expect(plain.encryptText('x'), 'x');
      expect(plain.decryptText('x'), 'x');
    });
  });

  group('share code', () {
    test('build/parse round-trip con chiave', () {
      final key = ListCrypto.generateKey();
      final code = buildShareCode('AbC123', key);
      expect(code, contains('#'));
      final parsed = parseShareCode(code);
      expect(parsed.id, 'AbC123');
      expect(parsed.key, key);
    });

    test('codice senza chiave (legacy)', () {
      final parsed = parseShareCode('SoloId');
      expect(parsed.id, 'SoloId');
      expect(parsed.key, isNull);
    });
  });
}
