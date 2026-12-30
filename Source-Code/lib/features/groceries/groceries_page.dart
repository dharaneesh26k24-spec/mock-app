import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/features/shared/widgets/entry_list_page.dart';
import 'package:pantrymate/services/ingredient_checker.dart';

enum _ShoppingFilter { all, toBuy, purchased }

/// Shopping List screen with automatic generation, edit, delete, and purchase tracking.
class GroceriesPage extends StatefulWidget {
  const GroceriesPage({
    super.key,
    required this.entries,
    required this.pantryEntries,
    required this.autoPreview,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    required this.onAutoGenerate,
    required this.onClearPurchased,
  });

  final List<PantryEntry> entries;
  final List<PantryEntry> pantryEntries;
  final ({int total, int fromMeals, int fromLowStock}) autoPreview;
  final VoidCallback onAdd;
  final void Function(PantryEntry) onEdit;
  final Future<void> Function(PantryEntry) onDelete;
  final Future<void> Function(PantryEntry) onToggle;
  final Future<void> Function() onAutoGenerate;
  final Future<void> Function() onClearPurchased;

  @override
  State<GroceriesPage> createState() => _GroceriesPageState();
}

class _GroceriesPageState extends State<GroceriesPage> {
  _ShoppingFilter _filter = _ShoppingFilter.all;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activeEntries =
        widget.entries.where((entry) => !entry.isChecked).toList();
    final purchasedEntries =
        widget.entries.where((entry) => entry.isChecked).toList();

    final showActive = _filter != _ShoppingFilter.purchased;
    final showPurchased = _filter != _ShoppingFilter.toBuy;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 110),
      children: [
        const PageHeader(
          eyebrow: 'YOUR NEXT SHOP',
          title: 'Shopping List',
          description:
              'Auto-generate from planned meals and low stock, or manage items manually.',
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            CountBadge(
              label:
                  '${activeEntries.length} ${activeEntries.length == 1 ? 'thing' : 'things'} to pick up',
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: widget.onAdd,
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add item'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _AutoGenerateCard(
          preview: widget.autoPreview,
          onGenerate: widget.onAutoGenerate,
        ),
        if (widget.entries.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ShoppingFilterChip(
                        label: 'All (${widget.entries.length})',
                        selected: _filter == _ShoppingFilter.all,
                        onTap: () =>
                            setState(() => _filter = _ShoppingFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _ShoppingFilterChip(
                        label: 'To buy (${activeEntries.length})',
                        selected: _filter == _ShoppingFilter.toBuy,
                        onTap: () =>
                            setState(() => _filter = _ShoppingFilter.toBuy),
                      ),
                      const SizedBox(width: 8),
                      _ShoppingFilterChip(
                        label: 'Purchased (${purchasedEntries.length})',
                        selected: _filter == _ShoppingFilter.purchased,
                        onTap: () =>
                            setState(() => _filter = _ShoppingFilter.purchased),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
        if (purchasedEntries.isNotEmpty) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onClearPurchased,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.muted,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.cleaning_services_outlined, size: 16),
              label: Text(
                'Clear purchased (${purchasedEntries.length})',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (widget.entries.isEmpty)
          LargeEmptyState(
            icon: Icons.shopping_basket_outlined,
            title: 'Your list is a fresh start',
            description:
                'Add items manually or generate them from your planned meals and low-stock pantry.',
            buttonLabel: 'Add to shopping list',
            onPressed: widget.onAdd,
          )
        else ...[
          if (showActive && activeEntries.isNotEmpty)
            ...activeEntries.map(
              (entry) {
                final dup = IngredientChecker.checkDuplicatePurchase(
                  itemName: entry.name,
                  pantry: widget.pantryEntries,
                  groceries: const [],
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntryTile(
                    entry: entry,
                    icon: categoryIcon(entry.category),
                    trailing: dup.hasPantryMatch
                        ? _SourcePill(
                            label:
                                'In pantry (${dup.pantryMatches.first.quantityLabel})',
                            isWarning: true,
                          )
                        : entry.source == null
                            ? null
                            : _SourcePill(label: entry.source!),
                    onEdit: () => widget.onEdit(entry),
                    onDelete: () => widget.onDelete(entry),
                    onToggle: () => widget.onToggle(entry),
                  ),
                );
              },
            ),
          if (showPurchased && purchasedEntries.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 12, 0, 10),
              child: Text(
                'PURCHASED',
                style: textTheme.labelSmall?.copyWith(color: AppColors.muted),
              ),
            ),
            ...purchasedEntries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: EntryTile(
                  entry: entry,
                  icon: categoryIcon(entry.category),
                  trailing: entry.source == null
                      ? null
                      : _SourcePill(label: entry.source!),
                  onEdit: () => widget.onEdit(entry),
                  onDelete: () => widget.onDelete(entry),
                  onToggle: () => widget.onToggle(entry),
                ),
              ),
            ),
          ],
          if ((_filter == _ShoppingFilter.toBuy && activeEntries.isEmpty) ||
              (_filter == _ShoppingFilter.purchased &&
                  purchasedEntries.isEmpty))
            AppCard(
              radius: 20,
              padding: const EdgeInsets.all(24),
              child: Text(
                _filter == _ShoppingFilter.toBuy
                    ? 'Everything on your list has been purchased.'
                    : 'No purchased items yet. Check items off as you shop.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ),
        ],
      ],
    );
  }
}

class _AutoGenerateCard extends StatelessWidget {
  const _AutoGenerateCard({
    required this.preview,
    required this.onGenerate,
  });

  final ({int total, int fromMeals, int fromLowStock}) preview;
  final Future<void> Function() onGenerate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasSuggestions = preview.total > 0;
    final subtitle = hasSuggestions
        ? '${preview.fromMeals} from meals · ${preview.fromLowStock} low stock'
        : 'All meal ingredients and stock look covered.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: hasSuggestions ? AppColors.sage : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasSuggestions
              ? AppColors.forest.withOpacity(0.14)
              : AppColors.border,
        ),
        boxShadow: AppShadows.tile,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: hasSuggestions ? AppColors.white : AppColors.sage,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.forest,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasSuggestions
                      ? '${preview.total} suggested ${preview.total == 1 ? 'item' : 'items'}'
                      : 'Smart shopping list',
                  style: textTheme.titleSmall,
                ),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onGenerate,
            style: FilledButton.styleFrom(
              backgroundColor:
                  hasSuggestions ? AppColors.forest : AppColors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            child: const Text(
              'Auto-generate',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourcePill extends StatelessWidget {
  const _SourcePill({required this.label, this.isWarning = false});

  final String label;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final highlightOrange = isWarning || label == 'Low stock';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: highlightOrange ? AppColors.orangeSoft : AppColors.sage,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: highlightOrange ? AppColors.orangeDark : AppColors.forest,
        ),
      ),
    );
  }
}

class _ShoppingFilterChip extends StatelessWidget {
  const _ShoppingFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.forest,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: AppColors.sage,
      selectedColor: AppColors.forest,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }
}
