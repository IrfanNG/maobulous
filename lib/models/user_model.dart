class UserModel {


  final String? userID;
  final String username;
  final String? profileImg;
  final String email;
  final String password; 
  final String phoneNum;

  UserModel({
    this.userID,
    required this.username,
    this.profileImg,
    required this.email,
    required this.phoneNum,
    required this.password,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> json, String documentId) {
    return UserModel (
        userID: documentId, //firebase generate id 
        username: json['username'] ?? '',
        profileImg: json['profile_img'],
        email: json['email'] ?? '',
        phoneNum: json['phoneNum'] ?? '', 
        password: json['password'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'username': username,
      'profile_img': profileImg ??"",
      'email': email,
      'phoneNum': phoneNum, 
      'password': password,
    };
  }
}