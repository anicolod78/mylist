import 'package:flutter_test/flutter_test.dart';
import 'package:mylist/models/category.dart';

void main() {
  group('ShoppingCategory.classify', () {
    void expectCat(String name, ShoppingCategory cat) =>
        expect(ShoppingCategory.classify(name), cat, reason: name);

    test('ortofrutta', () {
      expectCat('mele', ShoppingCategory.ortofrutta);
      expectCat('2 banane', ShoppingCategory.ortofrutta);
      expectCat('insalata', ShoppingCategory.ortofrutta);
      expectCat('pomodori', ShoppingCategory.ortofrutta);
    });

    test('salumi e formaggi', () {
      expectCat('prosciutto crudo', ShoppingCategory.salumiFormaggi);
      expectCat('mozzarella', ShoppingCategory.salumiFormaggi);
    });

    test('latticini e uova', () {
      expectCat('latte', ShoppingCategory.latticiniUova);
      expectCat('uova', ShoppingCategory.latticiniUova);
      expectCat('yogurt', ShoppingCategory.latticiniUova);
    });

    test('dispensa vince su ortofrutta per la passata', () {
      expectCat('passata di pomodoro', ShoppingCategory.dispensa);
      expectCat('pasta', ShoppingCategory.dispensa);
    });

    test('cura casa e bevande', () {
      expectCat('detersivo piatti', ShoppingCategory.curaCasa);
      expectCat('carta igienica', ShoppingCategory.curaCasa);
      expectCat('acqua naturale', ShoppingCategory.bevande);
      expectCat('vino rosso', ShoppingCategory.bevande);
    });

    test('sconosciuto → altro', () {
      expectCat('xyzzy', ShoppingCategory.altro);
    });

    test('byId round-trip e fallback', () {
      expect(ShoppingCategory.byId('ortofrutta'), ShoppingCategory.ortofrutta);
      expect(ShoppingCategory.byId('inesistente'), ShoppingCategory.altro);
      expect(ShoppingCategory.byId(null), ShoppingCategory.altro);
    });
  });
}
