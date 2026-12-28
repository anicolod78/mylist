import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/shopping_item.dart';
import '../services/font_controller.dart';
import '../services/share_service.dart';
import '../state/followed_lists_controller.dart';
import '../state/shopping_list_provider.dart';
import '../widgets/sharing_id_dialog.dart';
import '../widgets/text_input_dialog.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({
    super.key,
    required this.listId,
    required this.listName,
    required this.shareCode,
  });

  final String listId;
  final String listName;
  final String shareCode;

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final _addController = TextEditingController();
  final _addFocus = FocusNode();
  StreamSubscription<String>? _incomingSub;

  @override
  void initState() {
    super.initState();
    // I messaggi condivisi da WhatsApp/SMS alimentano la lista aperta.
    _incomingSub = context.read<ShareService>().incomingText.listen((text) {
      if (!mounted) return;
      final added = context.read<ShoppingListProvider>().addFromMessage(text);
      _snack(added > 0
          ? 'Aggiunti $added elementi dal messaggio'
          : 'Nessun nuovo elemento nel messaggio');
    });
  }

  @override
  void dispose() {
    _incomingSub?.cancel();
    _addController.dispose();
    _addFocus.dispose();
    super.dispose();
  }

  void _submitAdd(ShoppingListProvider provider) {
    final text = _addController.text;
    if (text.trim().isEmpty) return;
    final ok = provider.addItem(text);
    _addController.clear();
    _addFocus.requestFocus();
    if (!ok) {
      _snack('"$text" è già in lista');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _shareList(ShoppingListProvider provider) async {
    final service = context.read<ShareService>();
    await service.shareText(provider.buildShareText(),
        subject: 'Lista della spesa');
  }

  Future<void> _pickFont() async {
    final font = context.read<FontController>();
    final error = await font.pickFromFile();
    if (!mounted) return;
    if (error != null) {
      _snack(error);
    } else if (font.isCustom) {
      _snack('Font impostato: ${font.customName}');
    }
  }

  Future<void> _resetFont() async {
    await context.read<FontController>().resetToDefault();
    if (!mounted) return;
    _snack('Font predefinito ripristinato');
  }

  Future<void> _pickFontSize() async {
    final font = context.read<FontController>();
    final chosen = await showDialog<double>(
      context: context,
      builder: (_) => _FontSizeDialog(
        initial: font.fontSize,
        fontFamily: font.family,
      ),
    );
    if (chosen != null) await font.setFontSize(chosen);
  }

  Future<void> _pasteMessage(ShoppingListProvider provider) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => const TextInputDialog(
        title: 'Incolla un messaggio',
        description: 'Incolla qui il testo di un messaggio (WhatsApp/SMS).\n'
            'Righe e virgole diventano elementi separati.',
        hint: 'latte, pane\n2 uova\n- pomodori',
        confirmLabel: 'Aggiungi',
        multiline: true,
      ),
    );
    if (result == null) return;
    final added = provider.addFromMessage(result);
    _snack(added > 0
        ? 'Aggiunti $added elementi'
        : 'Nessun nuovo elemento trovato');
  }

  Future<void> _confirmPurchased(ShoppingListProvider provider) async {
    final n = provider.purchasedCount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Conferma acquisti'),
        content: Text(
          'Eliminare definitivamente $n ${n == 1 ? "elemento acquistato" : "elementi acquistati"} dalla lista?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (ok == true) {
      provider.confirmPurchased();
      _snack('Eliminati $n elementi');
    }
  }

  Future<void> _editItem(
      ShoppingListProvider provider, ShoppingItem item) async {
    final result = await showDialog<_EditResult>(
      context: context,
      builder: (ctx) => _EditItemDialog(
        initialName: item.name,
        // Il selettore di settore ha senso solo per le liste spesa.
        showCategory: provider.categorized,
        // override corrente (null = automatico)
        overrideCategory: item.category == null
            ? null
            : ShoppingCategory.byId(item.category),
        // auto = ciò che il classificatore (anche appreso) assegnerebbe
        autoCategory: provider.autoCategoryFor(item.name),
      ),
    );
    if (result == null || result.name.trim().isEmpty) return;
    provider.editItem(item.id, result.name);
    if (!provider.categorized) return; // elenco semplice: niente categorie
    provider.setCategory(item.id, result.auto ? null : result.category);
    // Se l'utente ha scelto un settore, lo impara per gli articoli futuri.
    if (!result.auto && result.category != null) {
      provider.rememberCategory(result.name, result.category!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShoppingListProvider>();
    final font = context.watch<FontController>();
    final fontFamily = font.family;
    final fontSize = font.fontSize;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.listName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          _SyncIndicator(
            status: provider.syncStatus,
            onTap: (msg) => _snack(msg),
          ),
          Builder(builder: (context) {
            final isFav =
                context.watch<FollowedListsController>().isFavorite(widget.listId);
            return IconButton(
              tooltip: isFav
                  ? 'Preferita (si apre all\'avvio)'
                  : 'Imposta come preferita',
              icon: Icon(isFav ? Icons.star : Icons.star_border,
                  color: isFav ? const Color(0xFFFFD54F) : null),
              onPressed: () {
                final c = context.read<FollowedListsController>();
                c.setFavorite(isFav ? null : widget.listId);
                _snack(isFav
                    ? 'Preferita rimossa'
                    : 'Questa lista si aprirà all\'avvio');
              },
            );
          }),
          IconButton(
            tooltip: 'Condividi accesso (ID)',
            icon: const Icon(Icons.group_add),
            onPressed: () => showSharingIdDialog(
              context,
              listName: widget.listName,
              shareCode: widget.shareCode,
            ),
          ),
          IconButton(
            tooltip: 'Incolla messaggio',
            icon: const Icon(Icons.content_paste_go),
            onPressed: () => _pasteMessage(provider),
          ),
          IconButton(
            tooltip: 'Condividi lista',
            icon: const Icon(Icons.share),
            onPressed: provider.pending.isEmpty
                ? null
                : () => _shareList(provider),
          ),
          PopupMenuButton<String>(
            tooltip: 'Font della lista',
            icon: const Icon(Icons.font_download),
            onSelected: (value) {
              if (value == 'pick') {
                _pickFont();
              } else if (value == 'reset') {
                _resetFont();
              } else if (value == 'size') {
                _pickFontSize();
              }
            },
            itemBuilder: (ctx) {
              final font = ctx.read<FontController>();
              return [
                const PopupMenuItem(
                  value: 'pick',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.upload_file),
                    title: Text('Scegli font da file…'),
                    subtitle: Text('.ttf / .otf'),
                  ),
                ),
                PopupMenuItem(
                  value: 'size',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.format_size),
                    title: const Text('Dimensione testo…'),
                    subtitle:
                        Text('${font.fontSize.round()} pt'),
                  ),
                ),
                PopupMenuItem(
                  value: 'reset',
                  enabled: font.isCustom,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.restart_alt),
                    title: const Text('Font predefinito'),
                    subtitle: Text(font.isCustom
                        ? 'Attuale: ${font.customName}'
                        : 'Patrick Hand (predefinito)'),
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: _LinedPaper(
        child: provider.loading
            ? const Center(child: CircularProgressIndicator())
            : _buildBody(provider, fontFamily, fontSize),
      ),
      bottomNavigationBar: _buildBottomBar(provider),
    );
  }

  Widget _buildBody(
      ShoppingListProvider provider, String fontFamily, double fontSize) {
    if (provider.isEmpty) {
      return _EmptyState(onPaste: () => _pasteMessage(provider));
    }

    final pending = provider.pending;
    final purchased = provider.purchased;

    _ItemTile tile(item) => _ItemTile(
          item: item,
          fontFamily: fontFamily,
          fontSize: fontSize,
          onToggle: () => provider.togglePurchased(item.id),
          onEdit: () => _editItem(provider, item),
          onDelete: () => provider.removeItem(item.id),
        );

    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (pending.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Tutto spuntato! Conferma gli acquisti qui sotto.'),
          )
        else if (provider.categorized)
          // Lista spesa: raggruppata per settore.
          for (final g in provider.pendingGrouped) ...[
            _SectionHeader(
              label: '${g.category.emoji}  ${g.category.label}',
              count: g.items.length,
            ),
            ...g.items.map(tile),
          ]
        else
          // Elenco semplice: lista piatta.
          ...pending.map(tile),
        if (purchased.isNotEmpty) ...[
          const Divider(height: 24),
          _SectionHeader(
            label: 'Acquistati (in attesa di conferma)',
            count: purchased.length,
          ),
          ...purchased.map(tile),
        ],
      ],
    );
  }

  Widget _buildBottomBar(ShoppingListProvider provider) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (provider.purchasedCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                    ),
                    icon: const Icon(Icons.delete_sweep),
                    label: Text(
                        'Conferma acquisti (${provider.purchasedCount})'),
                    onPressed: () => _confirmPurchased(provider),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addController,
                    focusNode: _addFocus,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: 'Aggiungi un elemento…',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _submitAdd(provider),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  onPressed: () => _submitAdd(provider),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Risultato del dialog di modifica: nome + scelta categoria.
class _EditResult {
  const _EditResult({required this.name, required this.category, required this.auto});
  final String name;
  final ShoppingCategory? category;
  final bool auto; // true = categoria automatica (nessun override)
}

/// Dialog di modifica di un articolo: nome + settore merceologico.
class _EditItemDialog extends StatefulWidget {
  const _EditItemDialog({
    required this.initialName,
    required this.showCategory,
    required this.overrideCategory,
    required this.autoCategory,
  });

  final String initialName;
  final bool showCategory;
  final ShoppingCategory? overrideCategory;
  final ShoppingCategory autoCategory;

  @override
  State<_EditItemDialog> createState() => _EditItemDialogState();
}

class _EditItemDialogState extends State<_EditItemDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);
  static const _auto = 'auto';
  late String _selected = widget.overrideCategory?.id ?? _auto;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifica elemento'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nome',
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.showCategory) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selected,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Settore',
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: _auto,
                  child: Text(
                    'Automatico (${widget.autoCategory.emoji} ${widget.autoCategory.label})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ...ShoppingCategory.values.map(
                  (c) => DropdownMenuItem(
                    value: c.id,
                    child: Text('${c.emoji}  ${c.label}',
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _selected = v ?? _auto),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _EditResult(
              name: _controller.text,
              auto: _selected == _auto,
              category: _selected == _auto
                  ? null
                  : ShoppingCategory.byId(_selected),
            ),
          ),
          child: const Text('Salva'),
        ),
      ],
    );
  }
}

/// Dialog per scegliere la dimensione del testo (in punti) con anteprima.
class _FontSizeDialog extends StatefulWidget {
  const _FontSizeDialog({required this.initial, required this.fontFamily});

  final double initial;
  final String fontFamily;

  @override
  State<_FontSizeDialog> createState() => _FontSizeDialogState();
}

class _FontSizeDialogState extends State<_FontSizeDialog> {
  late double _size = widget.initial;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Dimensione testo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: Text(
              'Anteprima: pane, latte, mele',
              style: TextStyle(
                fontFamily: widget.fontFamily,
                fontSize: _size,
                height: 1.1,
                color: const Color(0xFF1A2A33),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.text_fields, size: 18),
              Expanded(
                child: Slider(
                  value: _size,
                  min: FontController.minSize,
                  max: FontController.maxSize,
                  divisions:
                      (FontController.maxSize - FontController.minSize).round(),
                  label: '${_size.round()} pt',
                  onChanged: (v) => setState(() => _size = v),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text('${_size.round()} pt',
                    textAlign: TextAlign.end),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        TextButton(
          onPressed: () =>
              setState(() => _size = FontController.defaultSize),
          child: const Text('Predefinita'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _size),
          child: const Text('Fatto'),
        ),
      ],
    );
  }
}

/// Icona di stato sincronizzazione nella AppBar. Al tap mostra la descrizione.
class _SyncIndicator extends StatelessWidget {
  const _SyncIndicator({required this.status, required this.onTap});

  final SyncStatus status;
  final void Function(String message) onTap;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String label) = switch (status) {
      SyncStatus.connecting => (
          Icons.cloud_queue,
          Colors.white70,
          'Connessione al server…',
        ),
      SyncStatus.synced => (
          Icons.cloud_done,
          const Color(0xFF9CCC65), // verde chiaro
          'Sincronizzato',
        ),
      SyncStatus.pending => (
          Icons.cloud_sync,
          const Color(0xFFFFD54F), // ambra
          'Sincronizzazione in corso…',
        ),
      SyncStatus.offline => (
          Icons.cloud_off,
          Colors.white54,
          'Offline — le modifiche sono salvate in locale e verranno '
              'sincronizzate al ritorno della connessione',
        ),
    };

    return IconButton(
      tooltip: label,
      icon: Icon(icon, color: color),
      onPressed: () => onTap(label),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        '$label · $count',
        style: theme.textTheme.titleSmall?.copyWith(
          fontFamily: 'PatrickHand',
          fontSize: 18,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.fontFamily,
    required this.fontSize,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final ShoppingItem item;
  final String fontFamily;
  final double fontSize;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        color: Colors.red.shade400,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: CheckboxListTile(
        value: item.purchased,
        onChanged: (_) => onToggle(),
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          item.name,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: fontSize,
            height: 1.1,
            color: item.purchased ? Colors.grey : const Color(0xFF1A2A33),
            decoration:
                item.purchased ? TextDecoration.lineThrough : TextDecoration.none,
          ),
        ),
        secondary: IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: onEdit,
        ),
      ),
    );
  }
}

/// Sfondo "foglio di carta a righe": bianco, righe orizzontali azzurre e
/// margine verticale rosso, in stile quaderno.
class _LinedPaper extends StatelessWidget {
  const _LinedPaper({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LinedPaperPainter(),
      child: child,
    );
  }
}

class _LinedPaperPainter extends CustomPainter {
  static const double lineGap = 40;
  static const double marginX = 60;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = Colors.white;
    canvas.drawRect(Offset.zero & size, bg);

    final rule = Paint()
      ..color = const Color(0xFFAFD0E8) // azzurro riga
      ..strokeWidth = 1;
    for (double y = lineGap; y < size.height; y += lineGap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }

    final margin = Paint()
      ..color = const Color(0x55E57373) // rosso margine, semitrasparente
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(marginX, 0), Offset(marginX, size.height), margin);
  }

  @override
  bool shouldRepaint(covariant _LinedPaperPainter oldDelegate) => false;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onPaste});
  final VoidCallback onPaste;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_cart_outlined,
                size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('La lista è vuota',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Aggiungi elementi dal campo in basso, oppure incolla un '
              'messaggio ricevuto su WhatsApp/SMS.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              icon: const Icon(Icons.content_paste_go),
              label: const Text('Incolla un messaggio'),
              onPressed: onPaste,
            ),
          ],
        ),
      ),
    );
  }
}
