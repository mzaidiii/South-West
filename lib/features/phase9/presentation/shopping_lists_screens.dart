import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../phase7/presentation/providers/cart_controller.dart';
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/models/phase9_models.dart';
import '../data/phase9_repository.dart';
import 'providers/phase9_providers.dart';

/// Shopping Lists landing screen matching Figma `411:25461`.
/// Household sharing (`411:26520`) is kept for the last phase per user request
/// (backend spec sent under **Q5 / G7**).
class ShoppingListsScreen extends ConsumerWidget {
  const ShoppingListsScreen({super.key});

  Future<void> _createListDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create a list'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            hintText: 'e.g. Weekly groceries',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create list'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      final created = await ref
          .read(phase9RepositoryProvider)
          .createShoppingList(name);
      ref.invalidate(shoppingListsProvider);
      if (context.mounted && created.id > 0) {
        context.push('/lists/${created.id}');
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final listsAsync = ref.watch(shoppingListsProvider);

    return Phase8Scaffold(
      title: 'Shopping Lists',
      body: !isAuth
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sign in to manage shopping lists',
                      textAlign: TextAlign.center,
                      style: AppTypography.sheetHeading,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => context.go('/welcome'),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text('Sign in'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : listsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.actionPrimary,
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(err.toString(), style: AppTypography.errorCaption),
                ),
              ),
              data: (lists) => SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    const Text(
                      'Your shopping lists',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Plan now. Add to your cart when you're ready.",
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: 14),
                    for (final list in lists) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              list.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.labelPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${list.displayCount} products',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.labelVibrantSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: ElevatedButton(
                                onPressed: () =>
                                    context.push('/lists/${list.id}'),
                                style: ElevatedButton.styleFrom(
                                  elevation: 0,
                                  backgroundColor: AppColors.actionPrimary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                ),
                                child: const Text(
                                  'Open list',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => _createListDialog(context, ref),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text(
                          'Create a list',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Shopping List Detail screen matching Figma `411:25461` (`Rename`, `Delete`,
/// `Move all to cart`, and deferred `Share a shop, later` sheet).
class ShoppingListDetailScreen extends ConsumerWidget {
  const ShoppingListDetailScreen({super.key, required this.listId});

  final int listId;

  Future<void> _renameDialog(
    BuildContext context,
    WidgetRef ref,
    ShoppingListModel list,
  ) async {
    final ctrl = TextEditingController(text: list.name);
    int? repeatDays = list.repeatEveryDays;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Rename list'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'List name'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: repeatDays,
                decoration: const InputDecoration(labelText: 'Repeat reminder'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Off')),
                  DropdownMenuItem(value: 7, child: Text('Every 7 days')),
                  DropdownMenuItem(value: 14, child: Text('Every 14 days')),
                  DropdownMenuItem(value: 30, child: Text('Every 30 days')),
                ],
                onChanged: (v) => setState(() => repeatDays = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.actionPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save name'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || ctrl.text.trim().isEmpty) return;
    try {
      await ref
          .read(phase9RepositoryProvider)
          .updateShoppingList(
            listId: list.id,
            name: ctrl.text.trim(),
            repeatEveryDays: repeatDays,
            clearRepeat: repeatDays == null,
          );
      ref.invalidate(shoppingListDetailProvider(list.id));
      ref.invalidate(shoppingListsProvider);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  Future<void> _deleteList(
    BuildContext context,
    WidgetRef ref,
    ShoppingListModel list,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${list.name}?'),
        content: const Text(
          'This deletes the list. Products in your cart and your other lists are unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.textDangerAccessible,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete list'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(phase9RepositoryProvider).deleteShoppingList(list.id);
      ref.invalidate(shoppingListsProvider);
      if (context.mounted) context.pop();
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  void _showShareLaterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.group_outlined,
                size: 40,
                color: AppColors.actionPrimary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Share a shop, later',
                style: AppTypography.sheetHeading,
              ),
              const SizedBox(height: 6),
              const Text(
                "Sharing isn't available yet. You can create and manage private lists now. Household invitations and permissions are planned in the final phase.",
                textAlign: TextAlign.center,
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text('Back to my lists'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(shoppingListDetailProvider(listId));

    return Phase8Scaffold(
      title: 'Shopping List',
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(err.toString(), style: AppTypography.errorCaption),
          ),
        ),
        data: (list) => SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                list.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${list.items.length} products'
                '${list.repeatEveryDays != null ? ' \u00B7 Repeats every ${list.repeatEveryDays} days' : ''}',
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 14),
              if (list.items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Text(
                    'Start your list by adding products from the catalog.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySecondary,
                  ),
                )
              else
                for (final item in list.items) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                              Text(
                                'Qty ${item.quantity.round()}'
                                '${item.price != null ? ' \u00B7 \$${item.price!.toStringAsFixed(2)}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.labelVibrantSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: item.quantity <= 1
                                  ? null
                                  : () async {
                                      try {
                                        await ref
                                            .read(phase9RepositoryProvider)
                                            .updateListItem(
                                              listId: list.id,
                                              itemId: item.id,
                                              quantity: item.quantity - 1,
                                            );
                                        ref.invalidate(
                                          shoppingListDetailProvider(list.id),
                                        );
                                      } catch (_) {}
                                    },
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                                color: AppColors.actionPrimary,
                              ),
                            ),
                            Text(
                              '${item.quantity.round()}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(phase9RepositoryProvider)
                                      .updateListItem(
                                        listId: list.id,
                                        itemId: item.id,
                                        quantity: item.quantity + 1,
                                      );
                                  ref.invalidate(
                                    shoppingListDetailProvider(list.id),
                                  );
                                } catch (_) {}
                              },
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                                color: AppColors.actionPrimary,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(phase9RepositoryProvider)
                                  .deleteListItem(
                                    listId: list.id,
                                    itemId: item.id,
                                  );
                              ref.invalidate(
                                shoppingListDetailProvider(list.id),
                              );
                            } catch (_) {}
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.textDangerAccessible,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 14),
              if (list.items.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        final storeId = await ref.read(
                          effectiveStoreIdProvider.future,
                        );
                        if (storeId == null) return;
                        final res = await ref
                            .read(phase9RepositoryProvider)
                            .addListToCart(listId: list.id, storeId: storeId);
                        await ref
                            .read(cartControllerProvider.notifier)
                            .refresh();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              persist: false,
                              behavior: SnackBarBehavior.floating,
                              content: Text(
                                '${res.addedCount} added to cart'
                                '${res.skippedCount > 0 ? ', ${res.skippedCount} skipped' : ''}.',
                              ),
                            ),
                          );
                      } on ApiException catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              persist: false,
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.textDangerAccessible,
                              content: Text(e.message),
                            ),
                          );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.actionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: Text(
                      'Move all (${list.items.length}) to cart',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => context.push('/search?type=all'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Add more products',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () => _renameDialog(context, ref, list),
                    child: const Text('Rename list'),
                  ),
                  TextButton(
                    onPressed: () => _showShareLaterSheet(context),
                    child: const Text('Share later'),
                  ),
                  TextButton(
                    onPressed: () => _deleteList(context, ref, list),
                    child: const Text(
                      'Delete list',
                      style: TextStyle(color: AppColors.textDangerAccessible),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
