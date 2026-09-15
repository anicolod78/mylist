import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mylist/models/shopping_list_meta.dart';
import 'package:mylist/services/firestore_repository.dart';
import 'package:mylist/services/followed_lists_store.dart';
import 'package:mylist/state/followed_lists_controller.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  FollowedListsController controller(FollowedListsStore store) =>
      FollowedListsController(FirestoreRepository(), store);

  test('preferita: set, getter e persistenza tra "sessioni"', () async {
    final store = FollowedListsStore();
    await store.save(const [
      ShoppingListMeta(id: 'a', name: 'Casa'),
      ShoppingListMeta(id: 'b', name: 'Ufficio'),
    ]);

    final c = controller(store);
    await c.init();
    expect(c.favorite, isNull);

    await c.setFavorite('b');
    expect(c.isFavorite('b'), isTrue);
    expect(c.favorite?.name, 'Ufficio');

    // Nuova sessione: la preferita è ricaricata dallo store.
    final c2 = controller(store);
    await c2.init();
    expect(c2.favoriteId, 'b');
    expect(c2.favorite?.name, 'Ufficio');
  });

  test('rimuovendo la lista preferita si azzera la preferita', () async {
    final store = FollowedListsStore();
    await store.save(const [ShoppingListMeta(id: 'a', name: 'Casa')]);
    final c = controller(store);
    await c.init();
    await c.setFavorite('a');
    expect(c.isFavorite('a'), isTrue);

    await c.removeLocal('a');
    expect(c.favoriteId, isNull);
    expect(c.favorite, isNull);
  });

  test('setFavorite(null) rimuove la preferita', () async {
    final store = FollowedListsStore();
    await store.save(const [ShoppingListMeta(id: 'a', name: 'Casa')]);
    final c = controller(store);
    await c.init();
    await c.setFavorite('a');
    await c.setFavorite(null);
    expect(c.favoriteId, isNull);
  });
}
