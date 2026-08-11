import 'package:flutter/material.dart';

/// Dialog di input testo che possiede e smaltisce il proprio controller nel
/// corretto ciclo di vita dello State (evita l'uso dopo dispose()).
///
/// Restituisce via [Navigator.pop] il testo inserito, oppure null se annullato.
class TextInputDialog extends StatefulWidget {
  const TextInputDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.description,
    this.hint,
    this.initialValue,
    this.multiline = false,
  });

  final String title;
  final String confirmLabel;
  final String? description;
  final String? hint;
  final String? initialValue;
  final bool multiline;

  @override
  State<TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<TextInputDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: _controller,
      autofocus: true,
      maxLines: widget.multiline ? 6 : 1,
      minLines: widget.multiline ? 3 : 1,
      textInputAction:
          widget.multiline ? TextInputAction.newline : TextInputAction.done,
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: widget.hint,
      ),
      onSubmitted:
          widget.multiline ? null : (v) => Navigator.pop(context, v),
    );

    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.description != null) ...[
            Text(widget.description!),
            const SizedBox(height: 12),
          ],
          field,
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
