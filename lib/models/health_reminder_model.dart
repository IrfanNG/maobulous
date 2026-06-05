class HealthReminderModel {
  final int? reminderID;
  final String reminderTitle;
  final DateTime reminderDate;
  final int isActive; // 1 untuk aktif, 0 untuk tidak
  final int categoryID;
  final int catID;

  HealthReminderModel({
    this.reminderID,
    required this.reminderTitle,
    required this.reminderDate,
    required this.isActive,
    required this.categoryID,
    required this.catID,
  });

  factory HealthReminderModel.fromMap(Map<String, dynamic> json) => HealthReminderModel(
        reminderID: json['reminderID'],
        reminderTitle: json['reminderTitle'],
        reminderDate: DateTime.parse(json['reminderDate']),
        isActive: json['IsActive'],
        categoryID: json['categoryID'],
        catID: json['catID'],
      );

  Map<String, dynamic> toMap() {
    return {
      'reminderID': reminderID,
      'reminderTitle': reminderTitle,
      'reminderDate': reminderDate.toIso8601String(),
      'IsActive': isActive,
      'categoryID': categoryID,
      'catID': catID,
    };
  }
}