class VaccinationLogModel {
  final int? vaccineLogID;
  final String vaccineName;
  final DateTime vaccinatedDate;
  final DateTime expiryDate;
  final int catID;

  VaccinationLogModel({
    this.vaccineLogID,
    required this.vaccineName,
    required this.vaccinatedDate,
    required this.expiryDate,
    required this.catID,
  });

  factory VaccinationLogModel.fromMap(Map<String, dynamic> json) => VaccinationLogModel(
        vaccineLogID: json['vaccineLogID'],
        vaccineName: json['vaccineName'],
        vaccinatedDate: DateTime.parse(json['vaccinatedDate']),
        expiryDate: DateTime.parse(json['ExpiryDate']),
        catID: json['catID'],
      );

  Map<String, dynamic> toMap() {
    return {
      'vaccineLogID': vaccineLogID,
      'vaccineName': vaccineName,
      'vaccinatedDate': vaccinatedDate.toIso8601String(),
      'ExpiryDate': expiryDate.toIso8601String(),
      'catID': catID,
    };
  }
}