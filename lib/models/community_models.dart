class Post {
  final String uid;
  final String userName;
  final String content;
  final String? imageUrl;
  final String timeAgo;
  int likes;
  int commentsCount;
  bool isLiked;
  List<Comment> comments; // Menyimpan senarai komen sebenar

  Post({
    required this.uid,
    required this.userName,
    required this.content,
    this.imageUrl,
    required this.timeAgo,
    this.likes = 0,
    this.commentsCount = 0,
    this.isLiked = false,
    List<Comment>? comments,
  }) : comments = comments ?? [];
}

class Comment {
  final String userName;
  final String content;
  final String timeAgo;

  Comment({
    required this.userName,
    required this.content,
    required this.timeAgo,
  });
}