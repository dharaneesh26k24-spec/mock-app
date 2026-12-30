/// A planned meal saved locally for a specific date and meal slot.
class MealPlanEntry {
  const MealPlanEntry({
    required this.id,
    required this.title,
    required this.mealType,
    required this.plannedDate,
    this.notes = '',
    this.recipeId,
  });

  final String id;
  final String title;
  final String mealType;
  final DateTime plannedDate;
  final String notes;
  final String? recipeId;

  MealPlanEntry copyWith({
    String? title,
    String? mealType,
    DateTime? plannedDate,
    String? notes,
    String? recipeId,
    bool clearRecipeId = false,
  }) =>
      MealPlanEntry(
        id: id,
        title: title ?? this.title,
        mealType: mealType ?? this.mealType,
        plannedDate: plannedDate ?? this.plannedDate,
        notes: notes ?? this.notes,
        recipeId: clearRecipeId ? null : (recipeId ?? this.recipeId),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'mealType': mealType,
        'plannedDate': plannedDate.toIso8601String(),
        'notes': notes,
        'recipeId': recipeId,
      };

  factory MealPlanEntry.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'A meal plan in local storage is not an object.',
      );
    }
    final json = Map<String, Object?>.from(value);
    final id = json['id'];
    final title = json['title'];
    final mealType = json['mealType'];
    final plannedDate = json['plannedDate'];
    final notes = json['notes'];
    final recipeId = json['recipeId'];
    if (id is! String ||
        title is! String ||
        mealType is! String ||
        plannedDate is! String ||
        (notes != null && notes is! String) ||
        (recipeId != null && recipeId is! String)) {
      throw const FormatException('A meal plan in local storage is invalid.');
    }
    final parsedDate = DateTime.tryParse(plannedDate);
    if (parsedDate == null) {
      throw const FormatException(
        'A meal plan date in local storage is invalid.',
      );
    }
    return MealPlanEntry(
      id: id,
      title: title,
      mealType: mealType,
      plannedDate: parsedDate,
      notes: notes ?? '',
      recipeId: recipeId,
    );
  }
}
