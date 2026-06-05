class ServiceModel {
  final int? serviceID;
  final String serviceName;
  final double price; 
  final String description;
  final int categoryID; 

  ServiceModel({
    this.serviceID,
    required this.serviceName,
    required this.price,
    required this.description,
    required this.categoryID,
  });


  factory ServiceModel.fromMap(Map<String, dynamic> json) => ServiceModel(
        serviceID: json['serviceID'],
        serviceName: json['serviceName'],
        price: json['price'].toDouble(), 
        description: json['description'],
        categoryID: json['categoryID'],
      );


  Map<String, dynamic> toMap() {
    return {
      'serviceID': serviceID,
      'serviceName': serviceName,
      'price': price,
      'description': description,
      'categoryID': categoryID,
    };
  }
}