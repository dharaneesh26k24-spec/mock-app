import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pantrymate/core/constants/app_constants.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/pantrymate_data.dart';
import 'package:pantrymate/features/shared/widgets/app_cards.dart';
import 'package:pantrymate/features/shared/widgets/pantrymate_logo.dart';
import 'package:pantrymate/services/backup_service.dart';

/// Settings screen with preferred units, notification preferences, JSON backup
/// & restore options, and local SQLite data management.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.preferredUnit,
    required this.lowStockThreshold,
    required this.expiryWarningDays,
    required this.lowStockAlertsEnabled,
    required this.expiryAlertsEnabled,
    required this.pantryCount,
    required this.unavailablePantryCount,
    required this.recipeCount,
    required this.mealPlanCount,
    required this.shoppingCount,
    required this.purchasedShoppingCount,
    required this.lastBackupAt,
    required this.onPreferredUnitChanged,
    required this.onLowStockAlertsChanged,
    required this.onExpiryAlertsChanged,
    required this.onThresholdChanged,
    required this.onExpiryWarningDaysChanged,
    required this.onExportBackup,
    required this.onRestoreBackup,
    required this.onRemoveUnavailable,
    required this.onClearPurchased,
    required this.onReplayOnboarding,
    required this.onClearAllData,
  });

  final String preferredUnit;
  final int lowStockThreshold;
  final int expiryWarningDays;
  final bool lowStockAlertsEnabled;
  final bool expiryAlertsEnabled;
  final int pantryCount;
  final int unavailablePantryCount;
  final int recipeCount;
  final int mealPlanCount;
  final int shoppingCount;
  final int purchasedShoppingCount;
  final DateTime? lastBackupAt;

  final Future<void> Function(String) onPreferredUnitChanged;
  final Future<void> Function(bool) onLowStockAlertsChanged;
  final Future<void> Function(bool) onExpiryAlertsChanged;
  final Future<void> Function(int) onThresholdChanged;
  final Future<void> Function(int) onExpiryWarningDaysChanged;
  final String Function() onExportBackup;
  final Future<PantryMateData> Function(String json, BackupRestoreMode mode)
      onRestoreBackup;
  final Future<void> Function() onRemoveUnavailable;
  final Future<void> Function() onClearPurchased;
  final Future<void> Function() onReplayOnboarding;
  final Future<void> Function() onClearAllData;

  Future<void> _showExportSheet(BuildContext context) async {
    final json = onExportBackup();
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                const SizedBox(height: 20),
                Text(
                  'Backup copied to clipboard',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'Save this JSON somewhere safe to restore your pantry, recipes, meal plans, and shopping list later.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 220),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      json,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Done'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: json));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Backup JSON copied again.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text('Copy again'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showRestoreSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _RestoreBackupSheet(
        onRestore: onRestoreBackup,
      ),
    );
  }

  Future<void> _confirmClearData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Clear all local data?'),
        content: const Text(
          'This removes all pantry items, recipes, meal plans, and shopping list entries stored in SQLite on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Clear data'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onClearAllData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 110),
      children: [
        const PageHeader(
          eyebrow: 'PREFERENCES',
          title: 'Settings',
          description:
              'Configure units, notification alerts, backups, and local SQLite data.',
        ),
        const SizedBox(height: 22),

        // 1. Preferred measurement unit
        AppCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SettingsSectionHeader(
                icon: Icons.straighten_rounded,
                iconBg: AppColors.sage,
                iconColor: AppColors.forest,
                title: 'Preferred measurement unit',
                subtitle: 'Preselected automatically when adding new items.',
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: AppConstants.measurementUnits.contains(preferredUnit)
                    ? preferredUnit
                    : AppConstants.defaultPreferredUnit,
                decoration: const InputDecoration(
                  labelText: 'Default unit',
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
                  if (value != null) {
                    onPreferredUnitChanged(value);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Notification preferences
        AppCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SettingsSectionHeader(
                icon: Icons.notifications_outlined,
                iconBg: AppColors.orangeSoft,
                iconColor: AppColors.orangeDark,
                title: 'Notification preferences',
                subtitle: 'Control stock and expiry alerts in PantryMate.',
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Low stock alerts', style: textTheme.titleSmall),
                subtitle: Text(
                  'Warn when items drop to or below threshold.',
                  style: textTheme.bodySmall,
                ),
                value: lowStockAlertsEnabled,
                activeColor: AppColors.forest,
                onChanged: (value) => onLowStockAlertsChanged(value),
              ),
              _StepperRow(
                label:
                    '$lowStockThreshold ${lowStockThreshold == 1 ? 'unit' : 'units'}',
                decreaseTooltip: 'Decrease threshold',
                increaseTooltip: 'Increase threshold',
                onDecrease: lowStockThreshold > 1
                    ? () => onThresholdChanged(lowStockThreshold - 1)
                    : null,
                onIncrease: lowStockThreshold < 20
                    ? () => onThresholdChanged(lowStockThreshold + 1)
                    : null,
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Expiry date alerts', style: textTheme.titleSmall),
                subtitle: Text(
                  'Warn before saved items reach their expiry date.',
                  style: textTheme.bodySmall,
                ),
                value: expiryAlertsEnabled,
                activeColor: AppColors.forest,
                onChanged: (value) => onExpiryAlertsChanged(value),
              ),
              _StepperRow(
                label:
                    '$expiryWarningDays ${expiryWarningDays == 1 ? 'day' : 'days'}',
                decreaseTooltip: 'Decrease expiry warning days',
                increaseTooltip: 'Increase expiry warning days',
                onDecrease: expiryWarningDays > 1
                    ? () => onExpiryWarningDaysChanged(expiryWarningDays - 1)
                    : null,
                onIncrease: expiryWarningDays < 14
                    ? () => onExpiryWarningDaysChanged(expiryWarningDays + 1)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Backup options
        AppCard(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: _SettingsSectionHeader(
                  icon: Icons.backup_outlined,
                  iconBg: AppColors.amberSoft,
                  iconColor: AppColors.amberDark,
                  title: 'Backup options',
                  subtitle: lastBackupAt == null
                      ? 'Export or restore a portable JSON snapshot.'
                      : 'Last backup: ${formatDate(lastBackupAt!)}',
                ),
              ),
              ListTile(
                leading: const _TileIconBox(
                  icon: Icons.upload_file_outlined,
                  bg: AppColors.sage,
                  color: AppColors.forest,
                ),
                title: Text('Export backup (JSON)', style: textTheme.titleSmall),
                subtitle: Text(
                  'Copy all local data and settings to clipboard.',
                  style: textTheme.bodySmall,
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
                onTap: () => _showExportSheet(context),
              ),
              const Divider(indent: 68, endIndent: 16),
              ListTile(
                leading: const _TileIconBox(
                  icon: Icons.download_for_offline_outlined,
                  bg: AppColors.leafSoft,
                  color: AppColors.leafDark,
                ),
                title:
                    Text('Restore backup (JSON)', style: textTheme.titleSmall),
                subtitle: Text(
                  'Paste a PantryMate backup to restore SQLite data.',
                  style: textTheme.bodySmall,
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
                onTap: () => _showRestoreSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Local data management
        AppCard(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: _SettingsSectionHeader(
                  icon: Icons.storage_rounded,
                  iconBg: AppColors.sage,
                  iconColor: AppColors.forest,
                  title: 'Local data management',
                  subtitle:
                      '$pantryCount pantry · $recipeCount recipes · $mealPlanCount meals · $shoppingCount list items',
                ),
              ),
              if (unavailablePantryCount > 0) ...[
                ListTile(
                  leading: const _TileIconBox(
                    icon: Icons.delete_sweep_outlined,
                    bg: AppColors.orangeSoft,
                    color: AppColors.orangeDark,
                  ),
                  title: Text(
                    'Remove unavailable items ($unavailablePantryCount)',
                    style: textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'Delete out-of-stock pantry items (quantity 0).',
                    style: textTheme.bodySmall,
                  ),
                  onTap: onRemoveUnavailable,
                ),
                const Divider(indent: 68, endIndent: 16),
              ],
              if (purchasedShoppingCount > 0) ...[
                ListTile(
                  leading: const _TileIconBox(
                    icon: Icons.cleaning_services_outlined,
                    bg: AppColors.amberSoft,
                    color: AppColors.amberDark,
                  ),
                  title: Text(
                    'Clear purchased list items ($purchasedShoppingCount)',
                    style: textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'Remove checked-off Shopping List entries.',
                    style: textTheme.bodySmall,
                  ),
                  onTap: onClearPurchased,
                ),
                const Divider(indent: 68, endIndent: 16),
              ],
              ListTile(
                leading: const _TileIconBox(
                  icon: Icons.auto_stories_outlined,
                  bg: AppColors.sage,
                  color: AppColors.forest,
                ),
                title: Text('Replay onboarding', style: textTheme.titleSmall),
                subtitle: Text(
                  'View the three-page intro again.',
                  style: textTheme.bodySmall,
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
                onTap: onReplayOnboarding,
              ),
              const Divider(indent: 68, endIndent: 16),
              ListTile(
                leading: const _TileIconBox(
                  icon: Icons.delete_outline_rounded,
                  bg: AppColors.errorSoft,
                  color: AppColors.error,
                ),
                title: Text(
                  'Clear all local data',
                  style: textTheme.titleSmall?.copyWith(color: AppColors.error),
                ),
                subtitle: Text(
                  'Reset pantry, recipes, meals, and shopping list.',
                  style: textTheme.bodySmall,
                ),
                onTap: () => _confirmClearData(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5. About
        AppCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const PantryMateLogo(size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppConstants.appName} v${AppConstants.appVersion}',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Local-first kitchen organizer powered by SQLite. All your data stays on this device.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        _TileIconBox(icon: icon, bg: iconBg, color: iconColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleSmall),
              Text(subtitle, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _TileIconBox extends StatelessWidget {
  const _TileIconBox({
    required this.icon,
    required this.bg,
    required this.color,
  });

  final IconData icon;
  final Color bg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: decreaseTooltip,
            onPressed: onDecrease,
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: increaseTooltip,
            onPressed: onIncrease,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _RestoreBackupSheet extends StatefulWidget {
  const _RestoreBackupSheet({required this.onRestore});

  final Future<PantryMateData> Function(String json, BackupRestoreMode mode)
      onRestore;

  @override
  State<_RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends State<_RestoreBackupSheet> {
  final _controller = TextEditingController();
  BackupRestoreMode _mode = BackupRestoreMode.replace;
  ParsedBackup? _preview;
  String? _error;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updatePreview);
  }

  @override
  void dispose() {
    _controller.removeListener(_updatePreview);
    _controller.dispose();
    super.dispose();
  }

  void _updatePreview() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      if (_preview != null || _error != null) {
        setState(() {
          _preview = null;
          _error = null;
        });
      }
      return;
    }
    try {
      final parsed = BackupService.parse(text);
      if (mounted) {
        setState(() {
          _preview = parsed;
          _error = null;
        });
      }
    } on FormatException {
      if (mounted && _preview != null) {
        setState(() => _preview = null);
      }
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      setState(() {
        _controller.text = data.text!;
        _error = null;
      });
    }
  }

  Future<void> _restore() async {
    if (_isRestoring) return;
    setState(() {
      _isRestoring = true;
      _error = null;
    });
    try {
      final restored = await widget.onRestore(_controller.text, _mode);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Restored ${restored.pantry.length} pantry items, ${restored.recipes.length} recipes, '
            '${restored.mealPlans.length} meals, and ${restored.groceries.length} list items.',
          ),
        ),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _isRestoring = false;
        _error = 'Invalid backup JSON: ${error.message}';
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _isRestoring = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;
    final preview = _preview;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Restore backup',
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pasteFromClipboard,
                    icon: const Icon(Icons.paste_rounded, size: 17),
                    label: const Text('Paste'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Paste a PantryMate JSON backup to replace or merge with your local SQLite data.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Replace all')),
                      selected: _mode == BackupRestoreMode.replace,
                      showCheckmark: false,
                      selectedColor: AppColors.forest,
                      backgroundColor: AppColors.sage,
                      labelStyle: TextStyle(
                        color: _mode == BackupRestoreMode.replace
                            ? AppColors.white
                            : AppColors.forest,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) =>
                          setState(() => _mode = BackupRestoreMode.replace),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Merge by ID')),
                      selected: _mode == BackupRestoreMode.merge,
                      showCheckmark: false,
                      selectedColor: AppColors.forest,
                      backgroundColor: AppColors.sage,
                      labelStyle: TextStyle(
                        color: _mode == BackupRestoreMode.merge
                            ? AppColors.white
                            : AppColors.forest,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) =>
                          setState(() => _mode = BackupRestoreMode.merge),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: '{"app": "PantryMate", "data": {...}}',
                  alignLabelWithHint: true,
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.leafSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Valid backup: ${preview.data.pantry.length} pantry · '
                    '${preview.data.recipes.length} recipes · '
                    '${preview.data.mealPlans.length} meals · '
                    '${preview.data.groceries.length} shopping items',
                    style: const TextStyle(
                      color: AppColors.leafDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isRestoring ? null : _restore,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: Text(
                    _isRestoring ? 'Restoring...' : 'Restore data',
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
