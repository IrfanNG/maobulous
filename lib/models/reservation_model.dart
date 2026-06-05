class ReservationModel {
  final int? reservationID;
  final DateTime appointmentDateTime;
  final String status;
  final double totalAmount;
  final String remarks;
  final int catID;
  final int userID;
  final int serviceID;

  ReservationModel({
    this.reservationID,
    required this.appointmentDateTime,
    required this.status,
    required this.totalAmount,
    required this.remarks,
    required this.catID,
    required this.userID,
    required this.serviceID,
  });


  factory ReservationModel.fromMap(Map<String, dynamic> json) => ReservationModel(
        reservationID: json['reservationID'],
        appointmentDateTime: DateTime.parse(json['appointmentDateTime']), //use DateTime.parse() data readable
        status: json['status'],
        totalAmount: json['totalAmount'].toDouble(), //toDouble() flutter baca as double bukan decimal macam DB
        remarks: json['remarks'],
        catID: json['catID'],
        userID: json['userID'],
        serviceID: json['serviceID'],
      );


  Map<String, dynamic> toMap() {
    return {
      'reservationID': reservationID,
      'appointmentDateTime': appointmentDateTime.toIso8601String(), //tukar tarikh Flutter jadi international format.
      'status': status,
      'totalAmount': totalAmount,
      'remarks': remarks,
      'catID': catID,
      'userID': userID,
      'serviceID': serviceID,
    };
  }
}