import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/category.dart';
import 'category_learning.dart';
import 'crypto_service.dart';

/// Nome della classe AppWidgetProvider lato Android.
const String kAndroidWidgetName = 'ShoppingWidgetProvider';

/// Un articolo pendente pronto per il widget: nome + categoria effettiva.
typedef WidgetItem = ({String name, ShoppingCategory category});

/// Decifra nome e categoria di un articolo e ne ricava la categoria effettiva,
/// tenendo conto anche delle categorie apprese dalle correzioni manuali.
WidgetItem widgetItemFromEncrypted(ListCrypto crypto, String encName,
    String? encCategory, CategoryLearning learning) {
  final name = crypto.decryptText(encName);
  final overrideId =
      encCategory != null ? crypto.decryptText(encCategory) : null;
  return (name: name, category: learning.resolve(name, overrideId));
}

/// Compone titolo e corpo del widget dalla lista preferita.
/// Se [categorized] è true ordina per settore e antepone l'emoji di categoria;
/// altrimenti (elenco semplice) mantiene l'ordine e usa un semplice "•".
({String title, String body}) renderWidgetContent(
    String listName, List<WidgetItem> pending,
    {required bool categorized}) {
  final List<String> lines;
  if (categorized) {
    final sorted = [...pending]
      ..sort((a, b) => a.category.index.compareTo(b.category.index));
    lines = sorted.map((e) => '${e.category.emoji}  ${e.name}').toList();
  } else {
    lines = pending.map((e) => '•  ${e.name}').toList();
  }

  final title = '$listName (${lines.length})';
  final String body;
  if (lines.isEmpty) {
    body = 'Tutto preso 🎉';
  } else {
    final shown = lines.take(8).join('\n');
    body = lines.length > 8
        ? '$shown\n…  +${lines.length - 8} altri'
        : shown;
  }
  return (title: title, body: body);
}

/// Scrive i dati nel widget e ne forza l'aggiornamento. No-op/silenzioso se il
/// widget non è installato o la piattaforma non lo supporta (es. Web).
Future<void> pushWidgetData(String title, String body) async {
  if (kIsWeb) return;
  try {
    await HomeWidget.saveWidgetData<String>('title', title);
    await HomeWidget.saveWidgetData<String>('body', body);
    await HomeWidget.updateWidget(androidName: kAndroidWidgetName);
  } catch (_) {}
}
