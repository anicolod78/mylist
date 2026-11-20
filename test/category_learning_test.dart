import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mylist/models/category.dart';
import 'package:mylist/services/category_learning.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('impara dalla correzione e la applica a stesso nome (anche futuro)',
      () async {
    final l = CategoryLearning();
    await l.load();

    // Prima dell'apprendimento: euristica statica.
    expect(l.auto('pane carasau'), ShoppingCategory.panetteria);

    // L'utente corregge un nome che l'euristica sbaglierebbe.
    expect(l.auto('tortillas'), ShoppingCategory.altro);
    await l.remember('tortillas', ShoppingCategory.panetteria);
    expect(l.auto('tortillas'), ShoppingCategory.panetteria);
  });

  test('normalizza nome (case/spazi)', () async {
    final l = CategoryLearning();
    await l.load();
    await l.remember('Latte  di  Mandorla', ShoppingCategory.bevande);
    expect(l.auto('latte di mandorla'), ShoppingCategory.bevande);
    expect(l.auto('  LATTE DI MANDORLA '), ShoppingCategory.bevande);
  });

  test('override sul singolo articolo ha priorità sull\'appreso', () async {
    final l = CategoryLearning();
    await l.load();
    await l.remember('insalata russa', ShoppingCategory.gastronomia);
    // resolve con override esplicito ignora l'appreso
    expect(l.resolve('insalata russa', ShoppingCategory.dispensa.id),
        ShoppingCategory.dispensa);
    // senza override usa l'appreso
    expect(l.resolve('insalata russa', null), ShoppingCategory.gastronomia);
  });

  test('persistenza tra "sessioni"', () async {
    final l1 = CategoryLearning();
    await l1.load();
    await l1.remember('xyzzy', ShoppingCategory.dispensa);

    final l2 = CategoryLearning();
    await l2.load();
    expect(l2.auto('xyzzy'), ShoppingCategory.dispensa);
  });

  test('forget rimuove la regola appresa', () async {
    final l = CategoryLearning();
    await l.load();
    await l.remember('xyzzy', ShoppingCategory.dispensa);
    await l.forget('xyzzy');
    expect(l.auto('xyzzy'), ShoppingCategory.altro);
  });
}
