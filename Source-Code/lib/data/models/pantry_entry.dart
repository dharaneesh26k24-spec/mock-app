/// Expiry state derived from an item's optional expiry date.
enum ExpiryStatus { none, fresh, expiringSoon, expired }

/// A household pantry or grocery shopping list item stored locally.
class PantryEntry {
  const PantryEntry({
    required this.id,
    required this.name,
    required this.quantity,
    required this.category,
    required this.isChecked,
    this.unit = '',
    this.source,
    this.expiresAt,
    this.createdAt,
  });

  final String id;
  final String name;
  final String quantity;
  final String unit;
  final String category;
  final bool isChecked;
  final String? source;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  /// Combined display label such as "2 kg" or "1 pcs".
  String get quantityLabel {
    final trimmedQuantity = quantity.trim();
    final trimmedUnit = unit.trim();
    if (trimmedUnit.isEmpty) return trimmedQuantity;
    return '$trimmedQuantity $trimmedUnit';
  }

  /// Extracts a numeric quantity when entered as a number (e.g. "2" or "1.5").
  double? get numericQuantity {
    final match = RegExp(r'^\d+(\.\d+)?').firstMatch(quantity.trim());
    if (match == null) return null;
    return double.tryParse(match.group(0)!);
  }

  /// True when the item has a positive quantity on hand.
  bool get isAvailable {
    final parsed = numericQuantity;
    if (parsed == null) return true;
    return parsed > 0;
  }

  /// True when the item quantity is explicitly zero.
  bool get isOutOfStock => !isAvailable;

  /// True when the item quantity is positive and at or below [threshold].
  bool isLowStock(int threshold) {
    final parsed = numericQuantity;
    if (parsed == null) return false;
    return parsed > 0 && parsed <= threshold;
  }

  /// Whole calendar days until expiry (negative if already expired).
  int? daysUntilExpiry({DateTime? now}) {
    final expiry = expiresAt;
    if (expiry == null) return null;
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final expiryDay = DateTime(expiry.year, expiry.month, expiry.day);
    return expiryDay.difference(today).inDays;
  }

  /// Categorizes expiry status using [warningDays] as the soon-to-expire window.
  ExpiryStatus expiryStatus({int warningDays = 3, DateTime? now}) {
    final days = daysUntilExpiry(now: now);
    if (days == null) return ExpiryStatus.none;
    if (days < 0) return ExpiryStatus.expired;
    if (days <= warningDays) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.fresh;
  }

  /// Human-friendly alert label when an item is expired or expiring soon.
  String? expiryAlertLabel({int warningDays = 3, DateTime? now}) {
    final days = daysUntilExpiry(now: now);
    if (days == null) return null;
    if (days < -1) return 'Expired ${-days}d ago';
    if (days == -1) return 'Expired yesterday';
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    if (days <= warningDays) return 'Expires in ${days}d';
    return null;
  }

  /// Returns a copy with [value] formatted cleanly (e.g. 2.0 -> "2").
  PantryEntry withQuantityValue(double value) {
    final clamped = value < 0 ? 0.0 : value;
    final formatted = clamped == clamped.roundToDouble()
        ? clamped.toInt().toString()
        : clamped.toStringAsFixed(1);
    return copyWith(quantity: formatted);
  }

  /// Returns a copy with its numeric quantity shifted by [delta] (min 0).
  PantryEntry adjustQuantity(double delta) {
    final current = numericQuantity ?? 0;
    return withQuantityValue(current + delta);
  }

  PantryEntry copyWith({
    String? name,
    String? quantity,
    String? unit,
    String? category,
    bool? isChecked,
    String? source,
    bool clearSource = false,
    DateTime? expiresAt,
    bool clearExpiry = false,
    DateTime? createdAt,
  }) =>
      PantryEntry(
        id: id,
        name: name ?? this.name,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        category: category ?? this.category,
        isChecked: isChecked ?? this.isChecked,
        source: clearSource ? null : (source ?? this.source),
        expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'category': category,
        'isChecked': isChecked,
        'source': source,
        'expiresAt': expiresAt?.toIso8601String(),
        'createdAt': createdAt?.toIso8601String(),
      };

  factory PantryEntry.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('An item in local storage is not an object.');
    }
    final json = Map<String, Object?>.from(value);
    final id = json['id'];
    final name = json['name'];
    final quantity = json['quantity'];
    final unit = json['unit'];
    final category = json['category'];
    final isChecked = json['isChecked'];
    final source = json['source'];
    final expiresAt = json['expiresAt'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        name is! String ||
        quantity is! String ||
        (unit != null && unit is! String) ||
        category is! String ||
        isChecked is! bool ||
        (source != null && source is! String) ||
        (expiresAt != null && expiresAt is! String) ||
        (createdAt != null && createdAt is! String)) {
      throw const FormatException('An item in local storage is invalid.');
    }
    return PantryEntry(
      id: id,
      name: name,
      quantity: quantity,
      unit: unit ?? '',
      category: category,
      isChecked: isChecked,
      source: source,
      expiresAt: expiresAt == null ? null : DateTime.tryParse(expiresAt),
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }
}
