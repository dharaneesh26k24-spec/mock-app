import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/features/shared/widgets/entry_list_page.dart';
import 'package:pantrymate/features/shared/widgets/inventory_alerts.dart';

enum PantryAvailabilityFilter { all, available, unavailable }

enum PantryExpiryFilter { all, expiringSoon, expired, noExpiry }

enum PantryStockFilter { all, healthy, lowStock, outOfStock }

/// Searchable pantry screen with filters for category, availability,
/// expiry date, and stock level.
class PantryPage extends StatefulWidget {
  const PantryPage({
    super.key,
    required this.entries,
    required this.lowStockThreshold,
    required this.expiryWarningDays,
    required this.lowStockAlertsEnabled,
    required this.expiryAlertsEnabled,
    required this.replenishmentItems,
    required this.expiryAlertItems,
    required this.onAdd,
    required this.onEdit,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
    required this.onRestock,
    required this.onRemoveUnavailable,
  });

  final List<PantryEntry> entries;
  final int lowStockThreshold;
  final int expiryWarningDays;
  final bool lowStockAlertsEnabled;
  final bool expiryAlertsEnabled;
  final List<PantryEntry> replenishmentItems;
  final List<PantryEntry> expiryAlertItems;
  final VoidCallback onAdd;
  final void Function(PantryEntry) onEdit;
  final Future<void> Function(PantryEntry) onIncrement;
  final Future<void> Function(PantryEntry) onDecrement;
  final Future<void> Function(PantryEntry) onDelete;
  final Future<void> Function(PantryEntry) onRestock;
  final Future<void> Function() onRemoveUnavailable;

  @override
  State<PantryPage> createState() => _PantryPageState();
}

class _PantryPageState extends State<PantryPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;
  PantryAvailabilityFilter _availabilityFilter = PantryAvailabilityFilter.all;
  PantryExpiryFilter _expiryFilter = PantryExpiryFilter.all;
  PantryStockFilter _stockFilter = PantryStockFilter.all;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final next = _searchController.text;
      if (next != _searchQuery) {
        setState(() => _searchQuery = next);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _activeFilterCount {
    var count = 0;
    if (_selectedCategory != null) count++;
    if (_availabilityFilter != PantryAvailabilityFilter.all) count++;
    if (_expiryFilter != PantryExpiryFilter.all) count++;
    if (_stockFilter != PantryStockFilter.all) count++;
    return count;
  }

  bool get _hasQueryOrFilters =>
      _searchQuery.trim().isNotEmpty || _activeFilterCount > 0;

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
      _availabilityFilter = PantryAvailabilityFilter.all;
      _expiryFilter = PantryExpiryFilter.all;
      _stockFilter = PantryStockFilter.all;
    });
  }

  List<PantryEntry> _filteredEntries() {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = widget.entries.where((item) {
      if (query.isNotEmpty) {
        final haystack =
            '${item.name} ${item.category} ${item.unit}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }

      switch (_availabilityFilter) {
        case PantryAvailabilityFilter.all:
          break;
        case PantryAvailabilityFilter.available:
          if (!item.isAvailable) return false;
        case PantryAvailabilityFilter.unavailable:
          if (item.isAvailable) return false;
      }

      switch (_expiryFilter) {
        case PantryExpiryFilter.all:
          break;
        case PantryExpiryFilter.expiringSoon:
          final status =
              item.expiryStatus(warningDays: widget.expiryWarningDays);
          if (status != ExpiryStatus.expiringSoon &&
              status != ExpiryStatus.expired) {
            return false;
          }
        case PantryExpiryFilter.expired:
          if (item.expiryStatus(warningDays: widget.expiryWarningDays) !=
              ExpiryStatus.expired) {
            return false;
          }
        case PantryExpiryFilter.noExpiry:
          if (item.expiresAt != null) return false;
      }

      switch (_stockFilter) {
        case PantryStockFilter.all:
          break;
        case PantryStockFilter.healthy:
          if (item.isOutOfStock || item.isLowStock(widget.lowStockThreshold)) {
            return false;
          }
        case PantryStockFilter.lowStock:
          if (!item.isLowStock(widget.lowStockThreshold)) return false;
        case PantryStockFilter.outOfStock:
          if (!item.isOutOfStock) return false;
      }

      return true;
    }).toList();

    if (_expiryFilter == PantryExpiryFilter.expiringSoon ||
        _expiryFilter == PantryExpiryFilter.expired) {
      filtered.sort((a, b) => a.expiresAt!.compareTo(b.expiresAt!));
    }

    return filtered;
  }

  Future<void> _openFilterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _PantryFilterSheet(
        selectedCategory: _selectedCategory,
        availabilityFilter: _availabilityFilter,
        expiryFilter: _expiryFilter,
        stockFilter: _stockFilter,
        onApply: ({
          required String? category,
          required PantryAvailabilityFilter availability,
          required PantryExpiryFilter expiry,
          required PantryStockFilter stock,
        }) {
          setState(() {
            _selectedCategory = category;
            _availabilityFilter = availability;
            _expiryFilter = expiry;
            _stockFilter = stock;
          });
        },
      ),
    );
  }

  Future<void> _confirmRemoveUnavailable() async {
    final count = widget.entries.where((item) => item.isOutOfStock).length;
    if (count == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Remove unavailable items?'),
        content: Text(
          'This removes $count out-of-stock ${count == 1 ? 'item' : 'items'} (quantity 0) from your pantry.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onRemoveUnavailable();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredEntries();
    final lowCount = widget.entries
        .where((item) => item.isLowStock(widget.lowStockThreshold))
        .length;
    final unavailableCount =
        widget.entries.where((item) => item.isOutOfStock).length;
    final expiringCount = widget.expiryAlertItems.length;
    final filterCount = _activeFilterCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 110),
      children: [
        const PageHeader(
          eyebrow: 'YOUR KITCHEN',
          title: 'The pantry',
          description:
              'Search, filter, adjust stock quantities, and track expiry dates.',
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            CountBadge(
              label: _hasQueryOrFilters
                  ? '${filtered.length} of ${widget.entries.length} shown'
                  : '${widget.entries.length} ${widget.entries.length == 1 ? 'item' : 'items'}',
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
        if (widget.entries.isNotEmpty) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search pantry by name, category, or unit...',
              fillColor: AppColors.white,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.muted,
                size: 20,
              ),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () => _searchController.clear(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.muted,
                        size: 19,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  onPressed: _openFilterSheet,
                  backgroundColor:
                      filterCount > 0 ? AppColors.forest : AppColors.white,
                  side: BorderSide(
                    color: filterCount > 0
                        ? AppColors.forest
                        : AppColors.border,
                  ),
                  avatar: Icon(
                    Icons.tune_rounded,
                    size: 16,
                    color: filterCount > 0 ? AppColors.white : AppColors.forest,
                  ),
                  label: Text(
                    filterCount > 0 ? 'Filters ($filterCount)' : 'Filters',
                    style: TextStyle(
                      color:
                          filterCount > 0 ? AppColors.white : AppColors.forest,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                const SizedBox(width: 8),
                _FilterChipPill(
                  label: 'Low stock ($lowCount)',
                  selected: _stockFilter == PantryStockFilter.lowStock,
                  onTap: () => setState(
                    () => _stockFilter =
                        _stockFilter == PantryStockFilter.lowStock
                            ? PantryStockFilter.all
                            : PantryStockFilter.lowStock,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterChipPill(
                  label: 'Unavailable ($unavailableCount)',
                  selected: _availabilityFilter ==
                      PantryAvailabilityFilter.unavailable,
                  onTap: () => setState(
                    () => _availabilityFilter = _availabilityFilter ==
                            PantryAvailabilityFilter.unavailable
                        ? PantryAvailabilityFilter.all
                        : PantryAvailabilityFilter.unavailable,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterChipPill(
                  label: 'Expiring ($expiringCount)',
                  selected: _expiryFilter == PantryExpiryFilter.expiringSoon,
                  onTap: () => setState(
                    () => _expiryFilter =
                        _expiryFilter == PantryExpiryFilter.expiringSoon
                            ? PantryExpiryFilter.all
                            : PantryExpiryFilter.expiringSoon,
                  ),
                ),
                if (_hasQueryOrFilters) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _clearAllFilters,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.orangeDark,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 15),
                    label: const Text(
                      'Reset',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (widget.expiryAlertsEnabled &&
            widget.expiryAlertItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          ExpiryAlertBanner(
            items: widget.expiryAlertItems,
            warningDays: widget.expiryWarningDays,
            onViewAll: () => setState(
              () => _expiryFilter = PantryExpiryFilter.expiringSoon,
            ),
          ),
        ],
        if (widget.lowStockAlertsEnabled &&
            widget.replenishmentItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          LowStockAlertBanner(
            items: widget.replenishmentItems,
            lowStockThreshold: widget.lowStockThreshold,
            onRestock: widget.onRestock,
            onViewAll: () => setState(() {
              if (unavailableCount > 0) {
                _availabilityFilter = PantryAvailabilityFilter.unavailable;
              } else {
                _stockFilter = PantryStockFilter.lowStock;
              }
            }),
          ),
        ],
        if (unavailableCount > 0) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _confirmRemoveUnavailable,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                backgroundColor: AppColors.errorSoft,
                side: BorderSide(color: AppColors.error.withOpacity(0.25)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              ),
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: Text(
                'Remove unavailable ($unavailableCount)',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (widget.entries.isEmpty)
          LargeEmptyState(
            icon: Icons.shelves,
            title: 'Nothing on the shelves yet',
            description:
                'Add the things in your kitchen and keep your pantry in one happy place.',
            buttonLabel: 'Add pantry item',
            onPressed: widget.onAdd,
          )
        else if (filtered.isEmpty)
          AppCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Column(
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  color: AppColors.muted,
                  size: 38,
                ),
                const SizedBox(height: 10),
                Text(
                  'No matching pantry items',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Try adjusting your search query or active filters.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _clearAllFilters,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Reset filters'),
                ),
              ],
            ),
          )
        else
          ...filtered.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: EntryTile(
                entry: entry,
                icon: categoryIcon(entry.category),
                lowStockThreshold: widget.lowStockThreshold,
                expiryWarningDays: widget.expiryWarningDays,
                onEdit: () => widget.onEdit(entry),
                onIncrement: () => widget.onIncrement(entry),
                onDecrement: () => widget.onDecrement(entry),
                onRestock: () => widget.onRestock(entry),
                onDelete: () => widget.onDelete(entry),
              ),
            ),
          ),
      ],
    );
  }
}

class _PantryFilterSheet extends StatefulWidget {
  const _PantryFilterSheet({
    required this.selectedCategory,
    required this.availabilityFilter,
    required this.expiryFilter,
    required this.stockFilter,
    required this.onApply,
  });

  final String? selectedCategory;
  final PantryAvailabilityFilter availabilityFilter;
  final PantryExpiryFilter expiryFilter;
  final PantryStockFilter stockFilter;
  final void Function({
    required String? category,
    required PantryAvailabilityFilter availability,
    required PantryExpiryFilter expiry,
    required PantryStockFilter stock,
  }) onApply;

  @override
  State<_PantryFilterSheet> createState() => _PantryFilterSheetState();
}

class _PantryFilterSheetState extends State<_PantryFilterSheet> {
  late String? _category = widget.selectedCategory;
  late PantryAvailabilityFilter _availability = widget.availabilityFilter;
  late PantryExpiryFilter _expiry = widget.expiryFilter;
  late PantryStockFilter _stock = widget.stockFilter;

  void _reset() {
    setState(() {
      _category = null;
      _availability = PantryAvailabilityFilter.all;
      _expiry = PantryExpiryFilter.all;
      _stock = PantryStockFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text('Filter pantry', style: textTheme.headlineSmall),
                  const Spacer(),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Grocery category', style: textTheme.titleSmall),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChipPill(
                    label: 'All categories',
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  ...AppConstants.categories.map(
                    (category) => _FilterChipPill(
                      label: category,
                      selected: _category == category,
                      onTap: () => setState(() => _category = category),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Availability', style: textTheme.titleSmall),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChipPill(
                    label: 'All',
                    selected: _availability == PantryAvailabilityFilter.all,
                    onTap: () => setState(
                      () => _availability = PantryAvailabilityFilter.all,
                    ),
                  ),
                  _FilterChipPill(
                    label: 'Available',
                    selected:
                        _availability == PantryAvailabilityFilter.available,
                    onTap: () => setState(
                      () => _availability = PantryAvailabilityFilter.available,
                    ),
                  ),
                  _FilterChipPill(
                    label: 'Unavailable',
                    selected:
                        _availability == PantryAvailabilityFilter.unavailable,
                    onTap: () => setState(
                      () =>
                          _availability = PantryAvailabilityFilter.unavailable,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Expiry date', style: textTheme.titleSmall),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChipPill(
                    label: 'All',
                    selected: _expiry == PantryExpiryFilter.all,
                    onTap: () =>
                        setState(() => _expiry = PantryExpiryFilter.all),
                  ),
                  _FilterChipPill(
                    label: 'Expiring soon',
                    selected: _expiry == PantryExpiryFilter.expiringSoon,
                    onTap: () => setState(
                      () => _expiry = PantryExpiryFilter.expiringSoon,
                    ),
                  ),
                  _FilterChipPill(
                    label: 'Expired',
                    selected: _expiry == PantryExpiryFilter.expired,
                    onTap: () =>
                        setState(() => _expiry = PantryExpiryFilter.expired),
                  ),
                  _FilterChipPill(
                    label: 'No expiry',
                    selected: _expiry == PantryExpiryFilter.noExpiry,
                    onTap: () =>
                        setState(() => _expiry = PantryExpiryFilter.noExpiry),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Stock level', style: textTheme.titleSmall),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChipPill(
                    label: 'All',
                    selected: _stock == PantryStockFilter.all,
                    onTap: () => setState(() => _stock = PantryStockFilter.all),
                  ),
                  _FilterChipPill(
                    label: 'Healthy',
                    selected: _stock == PantryStockFilter.healthy,
                    onTap: () =>
                        setState(() => _stock = PantryStockFilter.healthy),
                  ),
                  _FilterChipPill(
                    label: 'Low stock',
                    selected: _stock == PantryStockFilter.lowStock,
                    onTap: () =>
                        setState(() => _stock = PantryStockFilter.lowStock),
                  ),
                  _FilterChipPill(
                    label: 'Out of stock',
                    selected: _stock == PantryStockFilter.outOfStock,
                    onTap: () =>
                        setState(() => _stock = PantryStockFilter.outOfStock),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(
                      category: _category,
                      availability: _availability,
                      expiry: _expiry,
                      stock: _stock,
                    );
                    Navigator.of(context).pop();
                  },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('Apply filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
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
