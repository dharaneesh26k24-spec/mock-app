import 'package:flutter/material.dart';
import 'package:pantrymate/core/theme/app_colors.dart';
import 'package:pantrymate/data/models/pantry_entry.dart';

/// Alert card highlighting low-stock and out-of-stock pantry items.
class LowStockAlertBanner extends StatelessWidget {
  const LowStockAlertBanner({
    super.key,
    required this.items,
    required this.lowStockThreshold,
    required this.onRestock,
    this.onViewAll,
  });

  final List<PantryEntry> items;
  final int lowStockThreshold;
  final Future<void> Function(PantryEntry) onRestock;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final outCount = items.where((item) => item.isOutOfStock).length;
    final lowCount = items.length - outCount;

    final summaryParts = <String>[
      if (outCount > 0) '$outCount out of stock',
      if (lowCount > 0) '$lowCount running low',
    ];

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.orange.withOpacity(0.28)),
        boxShadow: AppShadows.tile,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.orangeDark,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Low stock alert',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.orangeDark,
                      ),
                    ),
                    Text(
                      summaryParts.join(' · '),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.ink.withOpacity(0.75),
                      ),
                    ),
                  ],
                ),
              ),
              if (onViewAll != null)
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.orangeDark,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Review'),
                ),
            ],
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: items.take(3).map((item) {
              final label = item.isOutOfStock
                  ? '${item.name} · Out'
                  : '${item.name} · ${item.quantityLabel}';
              return ActionChip(
                onPressed: () => onRestock(item),
                backgroundColor: AppColors.white,
                side: BorderSide(color: AppColors.orange.withOpacity(0.25)),
                avatar: const Icon(
                  Icons.add_shopping_cart_rounded,
                  size: 15,
                  color: AppColors.orangeDark,
                ),
                label: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Alert card highlighting expired and soon-to-expire pantry items.
class ExpiryAlertBanner extends StatelessWidget {
  const ExpiryAlertBanner({
    super.key,
    required this.items,
    required this.warningDays,
    this.onViewAll,
  });

  final List<PantryEntry> items;
  final int warningDays;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final expiredCount = items
        .where(
          (item) =>
              item.expiryStatus(warningDays: warningDays) ==
              ExpiryStatus.expired,
        )
        .length;
    final soonCount = items.length - expiredCount;

    final hasExpired = expiredCount > 0;
    final bgColor = hasExpired ? AppColors.errorSoft : AppColors.amberSoft;
    final accentColor = hasExpired ? AppColors.error : AppColors.amberDark;

    final summaryParts = <String>[
      if (expiredCount > 0) '$expiredCount expired',
      if (soonCount > 0) '$soonCount expiring soon',
    ];

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withOpacity(0.24)),
        boxShadow: AppShadows.tile,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.event_busy_rounded,
                  color: accentColor,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Expiry alert',
                      style: textTheme.titleSmall?.copyWith(color: accentColor),
                    ),
                    Text(
                      summaryParts.join(' · '),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.ink.withOpacity(0.75),
                      ),
                    ),
                  ],
                ),
              ),
              if (onViewAll != null)
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: accentColor,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Review'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.take(3).map((item) {
            final label =
                item.expiryAlertLabel(warningDays: warningDays) ?? '';
            final isExpired = item.expiryStatus(warningDays: warningDays) ==
                ExpiryStatus.expired;
            return Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 7,
                    color: isExpired ? AppColors.error : AppColors.amberDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    label,
                    style: textTheme.labelMedium?.copyWith(
                      color: isExpired ? AppColors.error : AppColors.amberDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
