class CategoryModel {
  final int? categoryID;
  final String categoryName;
  final String categoryIcon;

  CategoryModel({
    this.categoryID,
    required this.categoryName,
    required this.categoryIcon,
  });


  factory CategoryModel.fromMap(Map<String, dynamic> json) => CategoryModel(
        categoryID: json['categoryID'],
        categoryName: json['categoryName'],
        categoryIcon: json['categoryIcon'],
      );


  Map<String, dynamic> toMap() {
    return {
      'categoryID': categoryID,
      'categoryName': categoryName,
      'categoryIcon': categoryIcon,
    };
  }
}