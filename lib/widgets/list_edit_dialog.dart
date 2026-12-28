import 'package:flutter/material.dart';

import '../models/list_type.dart';

/// Risultato del dialog di creazione/modifica lista.
typedef ListEditResult = ({String name, ListType type});

/// Dialog per creare o modificare una lista: nome + tipo (Elenco / Lista spesa).
class ListEditDialog extends StatefulWidget {
  const ListEditDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.initialName = '',
    this.initialType = ListType.shopping,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final ListType initialType;

  @override
  State<ListEditDialog> createState() => _ListEditDialogState();
}

class _ListEditDialogState extends State<ListEditDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initialName);
  late ListType _type = widget.initialType;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nome',
              hintText: 'Es. Spesa settimanale',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Tipo'),
          const SizedBox(height: 4),
          RadioGroup<ListType>(
            groupValue: _type,
            onChanged: (v) => setState(() => _type = v ?? _type),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: ListType.values
                  .map(
                    (t) => RadioListTile<ListType>(
                      value: t,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${t.emoji}  ${t.label}'),
                      subtitle: Text(t.hint),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop<ListEditResult>(
            context,
            (name: _name.text, type: _type),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
