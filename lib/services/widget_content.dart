import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Nome della classe AppWidgetProvider lato Android.
const String kAndroidWidgetName = 'ShoppingWidgetProvider';

/// Compone titolo e corpo del widget dalla lista preferita.
({String title, String body}) renderWidgetContent(
    String listName, List<String> pending) {
  final title = '$listName (${pending.length})';
  final String body;
  if (pending.isEmpty) {
    body = 'Tutto preso 🎉';
  } else {
    final shown = pending.take(8).map((n) => '•  $n').join('\n');
    body = pending.length > 8
        ? '$shown\n…  +${pending.length - 8} altri'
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
