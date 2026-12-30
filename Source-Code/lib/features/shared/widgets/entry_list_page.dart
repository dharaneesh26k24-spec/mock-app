import 'package:flutter/material.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/services/ingredient_checker.dart';

/// Shared list view used by the Shopping List screen (and reusable lists).
class EntryListPage extends StatelessWidget {
  const EntryListPage({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.countLabel,
    required this.entries,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
    required this.addLabel,
    required this.onAdd,
    required this.onDelete,
    this.lowStockThreshold,
    this.expiryWarningDays,
    this.onToggle,
  });

  final String eyebrow;
  final String title;
  final String description;
  final String countLabel;
  final List<PantryEntry> entries;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;
  final String addLabel;
  final VoidCallback onAdd;
  final Future<void> Function(PantryEntry) onDelete;
  final int? lowStockThreshold;
  final int? expiryWarningDays;
  final Future<void> Function(PantryEntry)? onToggle;

  @override
  Widget build(BuildContext context) {
    final activeEntries = entries.where((entry) => !entry.isChecked).toList();
    final checkedEntries = entries.where((entry) => entry.isChecked).toList();
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 110),
      children: [
        PageHeader(
          eyebrow: eyebrow,
          title: title,
          description: description,
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            CountBadge(label: countLabel),
            const Spacer(),
            FilledButton.icon(
              onPressed: onAdd,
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
        const SizedBox(height: 18),
        if (entries.isEmpty)
          LargeEmptyState(
            icon: emptyIcon,
            title: emptyTitle,
            description: emptyDescription,
            buttonLabel: addLabel,
            onPressed: onAdd,
          )
        else ...[
          ...activeEntries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: EntryTile(
                entry: entry,
                icon: categoryIcon(entry.category),
                lowStockThreshold: lowStockThreshold,
                expiryWarningDays: expiryWarningDays,
                onDelete: () => onDelete(entry),
                onToggle: onToggle == null ? null : () => onToggle!(entry),
              ),
            ),
          ),
          if (checkedEntries.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 14, 0, 11),
              child: Text(
                'PICKED UP',
                style: textTheme.labelSmall?.copyWith(color: AppColors.muted),
              ),
            ),
            ...checkedEntries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: EntryTile(
                  entry: entry,
                  icon: categoryIcon(entry.category),
                  lowStockThreshold: lowStockThreshold,
                  expiryWarningDays: expiryWarningDays,
                  onDelete: () => onDelete(entry),
                  onToggle: onToggle == null ? null : () => onToggle!(entry),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// Rounded list row card for a pantry or shopping list item.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.icon,
    required this.onDelete,
    this.lowStockThreshold,
    this.expiryWarningDays,
    this.trailing,
    this.onToggle,
    this.onEdit,
    this.onIncrement,
    this.onDecrement,
    this.onRestock,
  });

  final PantryEntry entry;
  final IconData icon;
  final Future<void> Function() onDelete;
  final int? lowStockThreshold;
  final int? expiryWarningDays;
  final Widget? trailing;
  final Future<void> Function()? onToggle;
  final VoidCallback? onEdit;
  final Future<void> Function()? onIncrement;
  final Future<void> Function()? onDecrement;
  final Future<void> Function()? onRestock;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final warningDays =
        expiryWarningDays ?? AppConstants.defaultExpiryWarningDays;
    final expiryStatus = entry.expiryStatus(warningDays: warningDays);
    final expiryAlert = entry.expiryAlertLabel(warningDays: warningDays);

    final showLowStock =
        lowStockThreshold != null && entry.isLowStock(lowStockThreshold!);
    final showOutOfStock = lowStockThreshold != null && entry.isOutOfStock;
    final showStepper = onIncrement != null && onDecrement != null;

    final details = '${entry.quantityLabel} · ${entry.category}'
        '${entry.expiresAt == null ? '' : ' · Exp ${formatDate(entry.expiresAt!)}'}';

    final iconBg = showOutOfStock || expiryStatus == ExpiryStatus.expired
        ? AppColors.errorSoft
        : showLowStock || expiryStatus == ExpiryStatus.expiringSoon
            ? AppColors.orangeSoft
            : AppColors.sage;
    final iconColor = showOutOfStock || expiryStatus == ExpiryStatus.expired
        ? AppColors.error
        : showLowStock || expiryStatus == ExpiryStatus.expiringSoon
            ? AppColors.orangeDark
            : AppColors.forest;

    return GestureDetector(
      onTap: onEdit,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        radius: 19,
        shadows: AppShadows.tile,
        child: Column(
          children: [
            Row(
              children: [
                if (onToggle != null)
                  Checkbox(
                    value: entry.isChecked,
                    onChanged: (_) => onToggle!(),
                  )
                else
                  Container(
                    width: 41,
                    height: 41,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              decoration: entry.isChecked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (showLowStock)
                            const _StatusPill(
                              label: 'Low',
                              backgroundColor: AppColors.orangeSoft,
                              textColor: AppColors.orangeDark,
                            )
                          else if (showOutOfStock)
                            const _StatusPill(
                              label: 'Out',
                              backgroundColor: AppColors.errorSoft,
                              textColor: AppColors.error,
                            ),
                          if (expiryWarningDays != null && expiryAlert != null)
                            _StatusPill(
                              label: expiryAlert,
                              backgroundColor:
                                  expiryStatus == ExpiryStatus.expired
                                      ? AppColors.errorSoft
                                      : AppColors.amberSoft,
                              textColor: expiryStatus == ExpiryStatus.expired
                                  ? AppColors.error
                                  : AppColors.amberDark,
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        details,
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
                if (onEdit != null || onRestock != null)
                  PopupMenuButton<String>(
                    tooltip: 'Options for ${entry.name}',
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.muted,
                    ),
                    color: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: (value) async {
                      if (value == 'edit') {
                        onEdit?.call();
                      } else if (value == 'restock') {
                        await onRestock?.call();
                      } else if (value == 'remove') {
                        await onDelete();
                      }
                    },
                    itemBuilder: (context) => [
                      if (onEdit != null)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Edit item'),
                            ],
                          ),
                        ),
                      if (onRestock != null)
                        const PopupMenuItem(
                          value: 'restock',
                          child: Row(
                            children: [
                              Icon(
                                Icons.add_shopping_cart_rounded,
                                size: 18,
                              ),
                              SizedBox(width: 10),
                              Text('Add to shopping list'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'remove',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Remove',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  IconButton(
                    tooltip: 'Remove ${entry.name}',
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            if (showStepper) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const SizedBox(width: 52),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StepperButton(
                          icon: Icons.remove_rounded,
                          tooltip: 'Decrease ${entry.name}',
                          onTap: entry.isOutOfStock ? null : onDecrement,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            entry.quantityLabel,
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _StepperButton(
                          icon: Icons.add_rounded,
                          tooltip: 'Increase ${entry.name}',
                          onTap: onIncrement,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (onRestock != null && (showLowStock || showOutOfStock))
                    TextButton.icon(
                      onPressed: onRestock,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.orangeDark,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 15,
                      ),
                      label: const Text(
                        'Restock',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Future<void> Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? AppColors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap == null ? null : () => onTap!(),
        borderRadius: BorderRadius.circular(9),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 16,
              color: enabled ? AppColors.forest : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _DuplicateWarningBanner extends StatelessWidget {
  const _DuplicateWarningBanner({required this.check});

  final DuplicateCheckResult check;

  @override
  Widget build(BuildContext context) {
    final messages = <String>[
      if (check.hasPantryMatch)
        'Already in pantry: ${check.pantryMatches.first.name} (${check.pantryMatches.first.quantityLabel})',
      if (check.hasShoppingMatch)
        'Already on Shopping List: ${check.shoppingMatches.first.name} (${check.shoppingMatches.first.quantityLabel})',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.orange.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.warning_amber_rounded,
              color: AppColors.orangeDark,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              messages.join('\n'),
              style: const TextStyle(
                color: AppColors.orangeDark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Modal bottom sheet form for adding or editing a pantry or shopping item.
class AddEntrySheet extends StatefulWidget {
  const AddEntrySheet({
    super.key,
    required this.toPantry,
    required this.onSave,
    this.initialEntry,
    this.defaultUnit,
    this.checkDuplicate,
  });

  final bool toPantry;
  final Future<bool> Function(PantryEntry) onSave;
  final PantryEntry? initialEntry;
  final String? defaultUnit;
  final DuplicateCheckResult Function(String name)? checkDuplicate;

  @override
  State<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends State<AddEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late String _category;
  late String _unit;
  DateTime? _expiresAt;
  DuplicateCheckResult _duplicateCheck = const DuplicateCheckResult();
  bool _isSaving = false;

  bool get _isEditing => widget.initialEntry != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialEntry;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _quantityController = TextEditingController(text: existing?.quantity ?? '1');
    _category = (existing != null &&
            AppConstants.categories.contains(existing.category))
        ? existing.category
        : AppConstants.categories.first;
    final fallbackUnit = (widget.defaultUnit != null &&
            AppConstants.measurementUnits.contains(widget.defaultUnit))
        ? widget.defaultUnit!
        : AppConstants.measurementUnits.first;
    _unit = (existing != null &&
            AppConstants.measurementUnits.contains(existing.unit))
        ? existing.unit
        : fallbackUnit;
    _expiresAt = existing?.expiresAt;
    _nameController.addListener(_recheckDuplicate);
    _recheckDuplicate();
  }

  void _recheckDuplicate() {
    final checker = widget.checkDuplicate;
    if (widget.toPantry || checker == null) return;
    final next = checker(_nameController.text);
    final changed = next.hasPantryMatch != _duplicateCheck.hasPantryMatch ||
        next.hasShoppingMatch != _duplicateCheck.hasShoppingMatch ||
        next.pantryMatches.length != _duplicateCheck.pantryMatches.length ||
        next.shoppingMatches.length != _duplicateCheck.shoppingMatches.length;
    if (changed && mounted) {
      setState(() => _duplicateCheck = next);
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_recheckDuplicate);
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<bool> _confirmDuplicate(DuplicateCheckResult check) async {
    final lines = <String>[];
    if (check.hasPantryMatch) {
      final first = check.pantryMatches.first;
      lines.add(
        '• Already in your pantry: ${first.name} (${first.quantityLabel}, ${first.category}).',
      );
    }
    if (check.hasShoppingMatch) {
      final first = check.shoppingMatches.first;
      lines.add(
        '• Already on your Shopping List: ${first.name} (${first.quantityLabel}).',
      );
    }

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppColors.orangeDark,
            ),
            SizedBox(width: 8),
            Expanded(child: Text('Possible duplicate purchase')),
          ],
        ),
        content: Text(
          '${lines.join('\n')}\n\nDo you still want to save this item to your Shopping List?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
            child: Text(_isEditing ? 'Save anyway' : 'Add anyway'),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    final checker = widget.checkDuplicate;
    if (!widget.toPantry && checker != null) {
      final check = checker(_nameController.text);
      if (check.hasAnyWarning) {
        final shouldProceed = await _confirmDuplicate(check);
        if (!shouldProceed || !mounted) return;
      }
    }

    setState(() => _isSaving = true);
    final now = DateTime.now();
    final existing = widget.initialEntry;
    final entry = existing != null
        ? existing.copyWith(
            name: _nameController.text.trim(),
            quantity: _quantityController.text.trim(),
            unit: _unit,
            category: _category,
            expiresAt: _expiresAt,
            clearExpiry: _expiresAt == null,
          )
        : PantryEntry(
            id: now.microsecondsSinceEpoch.toString(),
            name: _nameController.text.trim(),
            quantity: _quantityController.text.trim(),
            unit: _unit,
            category: _category,
            isChecked: false,
            expiresAt: _expiresAt,
            createdAt: now,
          );
    final saved = await widget.onSave(entry);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _selectExpiry() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      helpText: 'EXPIRY DATE (OPTIONAL)',
    );
    if (selected != null) setState(() => _expiresAt = selected);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                const SizedBox(height: 22),
                Text(
                  _isEditing
                      ? (widget.toPantry
                          ? 'Update pantry item'
                          : 'Update shopping item')
                      : widget.toPantry
                          ? 'Add pantry item'
                          : 'Add to shopping list',
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  _isEditing
                      ? 'Adjust quantity, measurement unit, or expiry date.'
                      : widget.toPantry
                          ? 'Record item details, unit, and expiry date.'
                          : 'Add what you need to pick up on your next trip.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 21),
                TextFormField(
                  controller: _nameController,
                  autofocus: !_isEditing,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                    hintText: 'e.g. Rolled oats',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add an item name'
                      : null,
                ),
                if (!widget.toPantry && _duplicateCheck.hasAnyWarning) ...[
                  const SizedBox(height: 10),
                  _DuplicateWarningBanner(check: _duplicateCheck),
                ],
                const SizedBox(height: 13),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: AppConstants.categories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(
                            category,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 13),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          hintText: 'e.g. 2',
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return 'Enter quantity';
                          final parsed = double.tryParse(trimmed);
                          if (parsed != null && parsed < 0) {
                            return 'Must be 0 or more';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _unit,
                        decoration: const InputDecoration(
                          labelText: 'Measurement unit',
                        ),
                        items: AppConstants.measurementUnits
                            .map(
                              (unit) => DropdownMenuItem(
                                value: unit,
                                child: Text(unit),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _unit = value);
                        },
                      ),
                    ),
                  ],
                ),
                if (widget.toPantry) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _selectExpiry,
                          icon: const Icon(Icons.event_outlined, size: 18),
                          label: Text(
                            _expiresAt == null
                                ? 'Expiry date (optional)'
                                : 'Expires ${formatDate(_expiresAt!)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (_expiresAt != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Clear expiry date',
                          onPressed: () => setState(() => _expiresAt = null),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: Text(
                      _isSaving
                          ? 'Saving...'
                          : _isEditing
                              ? 'Update item'
                              : 'Save item',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
