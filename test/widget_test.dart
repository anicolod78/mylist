import 'package:flutter_test/flutter_test.dart';

import 'package:mylist/models/shopping_item.dart';
import 'package:mylist/services/message_parser.dart';

void main() {
  group('MessageParser', () {
    test('separa per righe e virgole e ripulisce i bullet', () {
      final result = MessageParser.parse('latte, pane\n- 2 uova\n1. pomodori');
      expect(result, ['latte', 'pane', '2 uova', 'pomodori']);
    });

    test('ignora righe vuote e spazi multipli', () {
      final result = MessageParser.parse('  latte  \n\n ,, \n  pane   fresco ');
      expect(result, ['latte', 'pane fresco']);
    });

    test('testo vuoto → lista vuota', () {
      expect(MessageParser.parse('   '), isEmpty);
    });
  });

  group('ShoppingItem', () {
    test('serializzazione round-trip', () {
      final item = ShoppingItem(name: 'latte', purchased: true);
      final restored = ShoppingItem.fromJson(item.toJson());
      expect(restored.id, item.id);
      expect(restored.name, 'latte');
      expect(restored.purchased, true);
    });
  });
}
