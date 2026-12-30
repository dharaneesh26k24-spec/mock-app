/// A single ingredient entry belonging to a saved recipe.
class RecipeIngredient {
  const RecipeIngredient({
    required this.name,
    required this.quantity,
    this.unit = '',
  });

  final String name;
  final String quantity;
  final String unit;

  String get quantityLabel {
    final trimmedQty = quantity.trim();
    final trimmedUnit = unit.trim();
    if (trimmedQty.isEmpty) return trimmedUnit;
    if (trimmedUnit.isEmpty) return trimmedQty;
    return '$trimmedQty $trimmedUnit';
  }

  Map<String, Object?> toJson() => {
        'name': name,
        'quantity': quantity,
        'unit': unit,
      };

  factory RecipeIngredient.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'A recipe ingredient in local storage is not an object.',
      );
    }
    final json = Map<String, Object?>.from(value);
    final name = json['name'];
    final quantity = json['quantity'];
    final unit = json['unit'];
    if (name is! String ||
        quantity is! String ||
        (unit != null && unit is! String)) {
      throw const FormatException(
        'A recipe ingredient in local storage is invalid.',
      );
    }
    return RecipeIngredient(
      name: name,
      quantity: quantity,
      unit: unit ?? '',
    );
  }
}

/// A user-created recipe with ingredients, quantities, and instructions.
class RecipeEntry {
  const RecipeEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.ingredients,
    required this.instructions,
    this.prepMinutes,
    this.servings,
    this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final List<RecipeIngredient> ingredients;
  final String instructions;
  final int? prepMinutes;
  final int? servings;
  final DateTime? createdAt;

  RecipeEntry copyWith({
    String? title,
    String? category,
    List<RecipeIngredient>? ingredients,
    String? instructions,
    int? prepMinutes,
    bool clearPrepMinutes = false,
    int? servings,
    bool clearServings = false,
    DateTime? createdAt,
  }) =>
      RecipeEntry(
        id: id,
        title: title ?? this.title,
        category: category ?? this.category,
        ingredients: ingredients ?? this.ingredients,
        instructions: instructions ?? this.instructions,
        prepMinutes:
            clearPrepMinutes ? null : (prepMinutes ?? this.prepMinutes),
        servings: clearServings ? null : (servings ?? this.servings),
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'ingredients': ingredients.map((item) => item.toJson()).toList(),
        'instructions': instructions,
        'prepMinutes': prepMinutes,
        'servings': servings,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory RecipeEntry.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'A recipe in local storage is not an object.',
      );
    }
    final json = Map<String, Object?>.from(value);
    final id = json['id'];
    final title = json['title'];
    final category = json['category'];
    final ingredientsData = json['ingredients'];
    final instructions = json['instructions'];
    final prepMinutes = json['prepMinutes'];
    final servings = json['servings'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        title is! String ||
        category is! String ||
        ingredientsData is! List ||
        instructions is! String ||
        (prepMinutes != null && prepMinutes is! int) ||
        (servings != null && servings is! int) ||
        (createdAt != null && createdAt is! String)) {
      throw const FormatException('A recipe in local storage is invalid.');
    }
    return RecipeEntry(
      id: id,
      title: title,
      category: category,
      ingredients: ingredientsData.map(RecipeIngredient.fromJson).toList(),
      instructions: instructions,
      prepMinutes: prepMinutes,
      servings: servings,
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }
}
