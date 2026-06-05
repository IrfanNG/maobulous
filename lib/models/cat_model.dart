class CatModel {
  final int? catID;
  final String catName;
  final int catAge;
  final String gender;
  final String breed;
  final String medicalSensitivities;
  final String catImage;
  final int userID;

  CatModel({
    this.catID,
    required this.catName,
    required this.catAge, 
    required this.gender,
    required this.breed,
    required this.medicalSensitivities,
    required this.catImage, 
    required this.userID,
  });

  
  //Convert from Map (DB) to Object (Flutter).
  factory CatModel.fromMap(Map<String, dynamic> json) => CatModel(
        catID: json['catID'],
        catName: json['catName'],
        catAge: json['catAge'],
        gender: json['gender'],
        breed: json['breed'],
        medicalSensitivities: json['medicalSensitivities'],
        catImage: json['catImage'], 
        userID: json['userID'],
      );

  // Convert from Object (Flutter) to Map (DB)
  Map<String, dynamic> toMap() {
    return {
      'catID': catID,
      'catName': catName,
      'catAge': catAge,
      'gender': gender,
      'breed': breed,
      'medicalSensitivities': medicalSensitivities,
      'catImage': catImage, 
      'userID': userID, 
    };
  }
}