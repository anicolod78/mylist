import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:share_plus/share_plus.dart';

/// Incapsula le integrazioni native di condivisione.
///
/// - USCITA: [shareText] apre il menu di sistema (WhatsApp/SMS/...).
/// - ENTRATA: [incomingText] emette il testo condiviso VERSO l'app da
///   altre app (WhatsApp/SMS) tramite `receive_sharing_intent`.
///
/// Entrambe le funzioni native girano solo su Android/iOS: su Web sono
/// disattivate in modo sicuro (l'ingest su web avviene con l'incolla manuale,
/// la condivisione su web usa il Web Share API quando disponibile).
class ShareService {
  final _incomingController = StreamController<String>.broadcast();
  StreamSubscription<List<SharedMediaFile>>? _sub;

  /// Testo ricevuto da altre app. Ogni evento è il testo grezzo del messaggio.
  Stream<String> get incomingText => _incomingController.stream;

  /// Avvia l'ascolto dei messaggi in entrata (solo mobile).
  Future<void> init() async {
    if (kIsWeb) return;

    // Messaggi arrivati mentre l'app era già aperta.
    _sub = ReceiveSharingIntent.instance.getMediaStream().listen(
      _emitFrom,
      onError: (_) {},
    );

    // Messaggio che ha lanciato l'app da chiusa.
    final initial = await ReceiveSharingIntent.instance.getInitialMedia();
    if (initial.isNotEmpty) {
      _emitFrom(initial);
      ReceiveSharingIntent.instance.reset();
    }
  }

  void _emitFrom(List<SharedMediaFile> media) {
    for (final m in media) {
      if (m.type == SharedMediaType.text || m.type == SharedMediaType.url) {
        final text = m.path.trim();
        if (text.isNotEmpty) _incomingController.add(text);
      }
    }
  }

  /// Condivide la lista in uscita (WhatsApp/SMS/...).
  Future<void> shareText(String text, {String? subject}) async {
    if (text.trim().isEmpty) return;
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  void dispose() {
    _sub?.cancel();
    _incomingController.close();
  }
}
