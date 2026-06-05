import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String id;
  final String username;
  final String commentText;
  final Timestamp? createdAt;

  CommentModel({
    required this.id,
    required this.username,
    required this.commentText,
    this.createdAt,
  });

  // Fungsi untuk tukar data dari Firebase (DocumentSnapshot) kepada Model Komen
  factory CommentModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CommentModel(
      id: doc.id,
      username: data['username'] ?? 'Anonymous',
      commentText: data['commentText'] ?? '',
      createdAt: data['createdAt'] as Timestamp?,
    );
  }

  // Fungsi untuk tukar dari Model kepada Map (Bila nak simpan ke Firebase)
  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'commentText': commentText,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}