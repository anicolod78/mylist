import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mylist/services/font_controller.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('default size e clamp nei limiti', () async {
    final f = FontController();
    await f.init();
    expect(f.fontSize, FontController.defaultSize);

    await f.setFontSize(999);
    expect(f.fontSize, FontController.maxSize);

    await f.setFontSize(1);
    expect(f.fontSize, FontController.minSize);
  });

  test('persistenza della dimensione tra sessioni', () async {
    final f1 = FontController();
    await f1.init();
    await f1.setFontSize(28);

    final f2 = FontController();
    await f2.init();
    expect(f2.fontSize, 28);
  });
}
