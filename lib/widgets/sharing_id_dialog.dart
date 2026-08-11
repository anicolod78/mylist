import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/share_service.dart';

/// Mostra il codice di condivisione di una lista con azioni Copia e Condividi.
///
/// Il [shareCode] contiene ID + chiave di cifratura: è il segreto che permette
/// all'altro dispositivo di leggere la lista. Va condiviso su un canale fidato.
Future<void> showSharingIdDialog(
  BuildContext context, {
  required String listName,
  required String shareCode,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Condividi la lista'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comunica questo codice all\'altro dispositivo: dall\'app, '
            '"Aggiungi con ID" e incollalo.',
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              shareCode,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock, size: 16, color: Theme.of(ctx).hintColor),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Il codice contiene la chiave di cifratura: chi lo riceve può '
                  'leggere la lista. Condividilo solo con chi vuoi.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('Copia'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: shareCode));
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Codice copiato negli appunti')),
              );
            }
          },
        ),
        FilledButton.icon(
          icon: const Icon(Icons.share),
          label: const Text('Condividi'),
          onPressed: () {
            ctx.read<ShareService>().shareText(
                  'Unisciti alla lista della spesa "$listName".\n'
                  'Aprila con questo codice: $shareCode',
                  subject: 'Lista della spesa condivisa',
                );
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Chiudi'),
        ),
      ],
    ),
  );
}
