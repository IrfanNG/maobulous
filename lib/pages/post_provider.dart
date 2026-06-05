import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PostProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // 1. Tambah senarai untuk simpan data
  List<DocumentSnapshot> _posts = [];
  bool _isLoading = true; // Set true supaya UI tahu aplikasi sedang load

  List<DocumentSnapshot> get posts => _posts;
  bool get isLoading => _isLoading;

  // 2. Tambah Constructor untuk panggil data automatik bila provider dimulakan
  PostProvider() {
    fetchPosts();
  }

  // 3. Fungsi untuk ambil data dari Firestore secara real-time
  void fetchPosts() {
    _firestore.collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _posts = snapshot.docs;
      _isLoading = false; // Data dah sampai, berhenti loading
      notifyListeners(); // Bagitahu UI supaya update
    });
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // Fungsi-fungsi lain (createPost, addComment, dll) kekal sama
  Future<bool> createPost({
    required String username,
    String? userImage,
    required String content,
    required String postType,
    String? missingStatus,
    required String userId,
  }) async {
    _setLoading(true);
    try {
      await _firestore.collection('posts').add({
        'username': username,
        'userImage': userImage ?? '',
        'content': content,
        'createdAt': FieldValue.serverTimestamp(),
        'likes': 0,
        'likedBy': [],
        'postType': postType,
        'missingStatus': missingStatus,
        'userId': userId,
      });
      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      return false;
    }
  }

  Future<void> toggleLikePost(String postId, String userId) async {
    try {
      DocumentReference postRef = _firestore.collection('posts').doc(postId);
      DocumentSnapshot postSnap = await postRef.get();

      if (postSnap.exists) {
        List likedBy = List.from(postSnap['likedBy'] ?? []);

        if (likedBy.contains(userId)) {
          await postRef.update({
            'likedBy': FieldValue.arrayRemove([userId]),
            'likes': FieldValue.increment(-1),
          });
        } else {
          await postRef.update({
            'likedBy': FieldValue.arrayUnion([userId]),
            'likes': FieldValue.increment(1),
          });
        }
      }
    } catch (e) {
      return;
    }
  }

  Future<bool> addComment({
    required String postId,
    required String username,
    required String commentText,
  }) async {
    _setLoading(true);
    try {
      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .add({
        'username': username,
        'commentText': commentText,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _setLoading(false);
      return true;
    } catch (e) {
      _setLoading(false);
      return false;
    }
  }

  Future<void> updatePostStatus(String postId, String newStatus) async {
    try {
      await _firestore.collection('posts').doc(postId).update({'missingStatus': newStatus});
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> deletePost(String postId) async {
    try {
      await _firestore.collection('posts').doc(postId).delete();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }
}