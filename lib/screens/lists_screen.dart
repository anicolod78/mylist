import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/shopping_list_meta.dart';
import '../services/category_learning.dart';
import '../services/crypto_service.dart';
import '../services/firestore_repository.dart';
import '../state/followed_lists_controller.dart';
import '../state/shopping_list_provider.dart';
import '../widgets/list_edit_dialog.dart';
import '../widgets/sharing_id_dialog.dart';
import '../widgets/text_input_dialog.dart';
import 'shopping_list_screen.dart';

/// Schermata iniziale: elenco delle liste seguite dal dispositivo, con
/// creazione/aggiunta di liste, gestione della lista preferita e apertura
/// automatica della preferita all'avvio.
class ListsScreen extends StatefulWidget {
  const ListsScreen({super.key});

  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openList(ShoppingListMeta meta) async {
    final controller = context.read<FollowedListsController>();
    final repo = context.read<FirestoreRepository>();
    final learning = context.read<CategoryLearning>();
    await controller.setLastSelected(meta.id);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => ShoppingListProvider(
              repo, meta.id, meta.keyBytes, learning, meta.type),
          child: ShoppingListScreen(
            listId: meta.id,
            listName: meta.name,
            shareCode: buildShareCode(meta.id, meta.keyBytes),
          ),
        ),
      ),
    );
  }

  Future<void> _createList() async {
    final result = await showDialog<ListEditResult>(
      context: context,
      builder: (_) => const ListEditDialog(
        title: 'Nuova lista',
        confirmLabel: 'Crea',
      ),
    );
    if (result == null || !mounted) return;
    final controller = context.read<FollowedListsController>();
    try {
      final meta =
          await controller.createList(result.name, type: result.type);
      if (!mounted) return;
      await showSharingIdDialog(context,
          listName: meta.name,
          shareCode: buildShareCode(meta.id, meta.keyBytes));
      if (!mounted) return;
      await _openList(meta);
    } catch (_) {
      if (mounted) _snack('Errore nella creazione della lista.');
    }
  }

  Future<void> _editList(ShoppingListMeta meta) async {
    final result = await showDialog<ListEditResult>(
      context: context,
      builder: (_) => ListEditDialog(
        title: 'Modifica lista',
        confirmLabel: 'Salva',
        initialName: meta.name,
        initialType: meta.type,
      ),
    );
    if (result == null || !mounted) return;
    await context
        .read<FollowedListsController>()
        .updateList(meta.id, name: result.name, type: result.type);
  }

  Future<void> _addByCode() async {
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
    if (code == null || !mounted) return;
    final controller = context.read<FollowedListsController>();
    final error = await controller.addByCode(code);
    if (!mounted) return;
    _snack(error ?? 'Lista aggiunta.');
  }

  Future<void> _confirmRemove(ShoppingListMeta meta) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rimuovi dal dispositivo'),
        content: Text(
          'Vuoi togliere "${meta.name}" da questo dispositivo?\n'
          'La lista resta su Firestore e sugli altri dispositivi; potrai '
          'riaggiungerla con il suo codice.',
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
    if (ok == true && mounted) {
      await context.read<FollowedListsController>().removeLocal(meta.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FollowedListsController>();

    // Apertura automatica della lista preferita, una sola volta per avvio.
    if (!controller.loading && !controller.startupAutoOpenDone) {
      controller.startupAutoOpenDone = true;
      final fav = controller.favorite;
      if (fav != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openList(fav);
        });
      }
    }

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
                    final fav = controller.isFavorite(meta.id);
                    return ListTile(
                      leading: Icon(
                        fav ? Icons.star : Icons.list_alt,
                        color: fav ? const Color(0xFFFFC107) : null,
                      ),
                      title: Text(meta.name),
                      subtitle: Text(
                        fav
                            ? '${meta.type.emoji} ${meta.type.label} · preferita'
                            : '${meta.type.emoji} ${meta.type.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _openList(meta),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          switch (v) {
                            case 'favorite':
                              controller.setFavorite(fav ? null : meta.id);
                              _snack(fav
                                  ? 'Preferita rimossa'
                                  : '"${meta.name}" si aprirà all\'avvio');
                            case 'edit':
                              _editList(meta);
                            case 'share':
                              showSharingIdDialog(context,
                                  listName: meta.name,
                                  shareCode:
                                      buildShareCode(meta.id, meta.keyBytes));
                            case 'remove':
                              _confirmRemove(meta);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'favorite',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                  fav ? Icons.star_border : Icons.star),
                              title: Text(fav
                                  ? 'Rimuovi dai preferiti'
                                  : 'Apri all\'avvio (preferita)'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.edit_outlined),
                              title: Text('Modifica (nome / tipo)'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'share',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.share),
                              title: Text('Condividi codice'),
                            ),
                          ),
                          const PopupMenuItem(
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
            onPressed: _addByCode,
            icon: const Icon(Icons.input),
            label: const Text('Aggiungi con ID'),
            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            foregroundColor:
                Theme.of(context).colorScheme.onSecondaryContainer,
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'create',
            onPressed: _createList,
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
              'Crea una nuova lista e condividine il codice, oppure aggiungi una '
              'lista esistente con il codice ricevuto da un altro dispositivo.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
