import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/shopping_list_meta.dart';
import '../services/crypto_service.dart';
import '../services/firestore_repository.dart';
import '../state/followed_lists_controller.dart';
import '../state/shopping_list_provider.dart';
import '../widgets/sharing_id_dialog.dart';
import '../widgets/text_input_dialog.dart';
import 'shopping_list_screen.dart';

/// Schermata iniziale: elenco delle liste seguite dal dispositivo, con
/// creazione di una nuova lista e aggiunta di una lista esistente tramite ID.
class ListsScreen extends StatelessWidget {
  const ListsScreen({super.key});

  void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openList(BuildContext context, ShoppingListMeta meta) async {
    final controller = context.read<FollowedListsController>();
    final repo = context.read<FirestoreRepository>();
    await controller.setLastSelected(meta.id);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => ShoppingListProvider(repo, meta.id, meta.keyBytes),
          child: ShoppingListScreen(
            listName: meta.name,
            shareCode: buildShareCode(meta.id, meta.keyBytes),
          ),
        ),
      ),
    );
  }

  Future<void> _createList(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const TextInputDialog(
        title: 'Nuova lista',
        hint: 'Es. Spesa settimanale',
        confirmLabel: 'Crea',
      ),
    );
    if (name == null || !context.mounted) return;
    final controller = context.read<FollowedListsController>();
    try {
      final meta = await controller.createList(name);
      if (!context.mounted) return;
      await showSharingIdDialog(context,
          listName: meta.name,
          shareCode: buildShareCode(meta.id, meta.keyBytes));
      if (!context.mounted) return;
      await _openList(context, meta);
    } catch (_) {
      if (context.mounted) _snack(context, 'Errore nella creazione della lista.');
    }
  }

  Future<void> _addByCode(BuildContext context) async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const TextInputDialog(
        title: 'Aggiungi con codice',
        description:
            'Incolla il codice di condivisione ricevuto dall\'altro dispositivo.',
        hint: 'codice di condivisione',
        confirmLabel: 'Aggiungi',
      ),
    );
    if (code == null || !context.mounted) return;
    final controller = context.read<FollowedListsController>();
    final error = await controller.addByCode(code);
    if (!context.mounted) return;
    if (error != null) {
      _snack(context, error);
    } else {
      _snack(context, 'Lista aggiunta.');
    }
  }

  Future<void> _confirmRemove(
      BuildContext context, ShoppingListMeta meta) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rimuovi dal dispositivo'),
        content: Text(
          'Vuoi togliere "${meta.name}" da questo dispositivo?\n'
          'La lista resta su Firestore e sugli altri dispositivi; potrai '
          'riaggiungerla con il suo ID.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rimuovi'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<FollowedListsController>().removeLocal(meta.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FollowedListsController>();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: const [
            SizedBox(width: 16),
            Icon(Icons.shopping_cart),
            SizedBox(width: 10),
            Text('Le mie liste'),
          ],
        ),
      ),
      body: controller.loading
          ? const Center(child: CircularProgressIndicator())
          : controller.isEmpty
              ? _EmptyLists()
              : ListView.separated(
                  itemCount: controller.lists.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final meta = controller.lists[i];
                    return ListTile(
                      leading: const Icon(Icons.list_alt),
                      title: Text(meta.name),
                      subtitle: Text(
                        'ID: ${meta.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _openList(context, meta),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'share') {
                            showSharingIdDialog(context,
                                listName: meta.name,
                                shareCode:
                                    buildShareCode(meta.id, meta.keyBytes));
                          } else if (v == 'remove') {
                            _confirmRemove(context, meta);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'share',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.share),
                              title: Text('Condividi ID'),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'remove',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.delete_outline),
                              title: Text('Rimuovi dal dispositivo'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'add_by_id',
            onPressed: () => _addByCode(context),
            icon: const Icon(Icons.input),
            label: const Text('Aggiungi con ID'),
            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            foregroundColor:
                Theme.of(context).colorScheme.onSecondaryContainer,
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'create',
            onPressed: () => _createList(context),
            icon: const Icon(Icons.add),
            label: const Text('Nuova lista'),
          ),
        ],
      ),
    );
  }
}

class _EmptyLists extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.playlist_add,
                size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Nessuna lista', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Crea una nuova lista e condividine l\'ID, oppure aggiungi una '
              'lista esistente con l\'ID ricevuto da un altro dispositivo.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
