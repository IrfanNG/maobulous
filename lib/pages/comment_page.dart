import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'post_provider.dart';
import 'package:maobulous/models/comment_model.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 

class CommentBottomSheet {
  static void show({
    required BuildContext context,
    required String postId,
    required Map<String, dynamic> postData,
    required String currentUsername,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Colors.transparent, 
      builder: (context) {
        return _CommentBottomSheetContent(
          postId: postId,
          postData: postData,
          currentUsername: currentUsername,
        );
      },
    );
  }
}

class _CommentBottomSheetContent extends StatefulWidget {
  final String postId;
  final Map<String, dynamic> postData;
  final String currentUsername;

  const _CommentBottomSheetContent({
    required this.postId,
    required this.postData,
    required this.currentUsername,
  });

  @override
  State<_CommentBottomSheetContent> createState() => _CommentBottomSheetContentState();
}

class _CommentBottomSheetContentState extends State<_CommentBottomSheetContent> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _commentController = TextEditingController();
  
  // Dapatkan ID pengguna semasa secara terus dari Firebase Auth
  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "guest_user";

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _formatCommentTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';
    DateTime commentDate = timestamp.toDate();
    Duration difference = DateTime.now().difference(commentDate);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  Future<void> _showDeleteCommentConfirmation(String commentId) async {
    final currentContext = context; 

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white, 
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text(
            'Delete Comment?',
            style: TextStyle(color:Color.fromARGB(255, 73, 41, 29), fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to permanently delete this comment?',
            style: TextStyle(color:  Color.fromARGB(255, 73, 41, 29)),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Delete'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(currentContext);
                Navigator.of(context).pop(); 

                try {
                  await _firestore
                      .collection('posts')
                      .doc(widget.postId)
                      .collection('comments')
                      .doc(commentId)
                      .delete();

                  messenger.showSnackBar(
                    const SnackBar(content: Text('Comment deleted successfully.'), backgroundColor: Colors.green),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Failed to delete comment.'), backgroundColor: Colors.red),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const creamGold = Color(0xFFF5E6CA);

    String postType = widget.postData['postType'] ?? 'General';
    String? missingStatus = widget.postData['missingStatus'];
    String postOwnerId = widget.postData['userId'] ?? '';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            color: const Color.fromARGB(255, 73, 41, 29),
            width: double.infinity,
            child: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white38,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),

          Container(
            width: double.infinity,
            color: const Color.fromARGB(255, 73, 41, 29),
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.white12,
                          backgroundImage: (widget.postData['userImage'] != null && widget.postData['userImage'].toString().isNotEmpty)
                              ? NetworkImage(widget.postData['userImage'])
                              : null,
                          child: (widget.postData['userImage'] == null || widget.postData['userImage'].toString().isEmpty)
                              ? const Icon(Icons.person, color: creamGold)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          widget.postData['username'] ?? 'Cat Lover',
                          style: const TextStyle(
                            color: creamGold,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    if (postType == 'Missing Cat' && missingStatus != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: missingStatus == 'Missing' ? Colors.redAccent : Colors.green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          missingStatus,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.postData['content'] ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('posts')
                  .doc(widget.postId)
                  .collection('comments')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color:  Color.fromARGB(255, 73, 41, 29)));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No replies yet. Be the first to reply!',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  );
                }

                final commentsDocs = snapshot.data!.docs;
                List<CommentModel> comments = commentsDocs
                    .map((doc) => CommentModel.fromDocument(doc))
                    .toList();

                return ListView.builder(
                  itemCount: comments.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final comment = comments[index]; 
                    final String commentId = commentsDocs[index].id; // Ambil ID dokumen komen untuk operasi delete
                    String timeAgo = _formatCommentTimestamp(comment.createdAt);
                    bool isCommentOwner = comment.username == widget.currentUsername || postOwnerId == currentUserId;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          )
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            radius: 16,
                            backgroundColor:  Color.fromARGB(255, 73, 41, 29),
                            child: Icon(Icons.person, size: 16, color: creamGold),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        comment.username,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color:  Color.fromARGB(255, 73, 41, 29),
                                          fontSize: 13,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          timeAgo,
                                          style: const TextStyle(color: Colors.grey, fontSize: 11),
                                        ),
                                        
                                        if (isCommentOwner)
                                          PopupMenuButton<String>(
                                            icon: const Icon(Icons.more_vert, color: Colors.grey, size: 16),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            color: Colors.white, 
                                            onSelected: (value) {
                                              if (value == 'delete_comment') {
                                                _showDeleteCommentConfirmation(commentId);
                                              }
                                            },
                                            itemBuilder: (BuildContext context) => [
                                              const PopupMenuItem<String>(
                                                value: 'delete_comment',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                                    SizedBox(width: 8),
                                                    Text('Delete', style: TextStyle(color:  Color.fromARGB(255, 73, 41, 29), fontSize: 13)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  comment.commentText,
                                  style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 12, 
              top: 12,
              left: 16,
              right: 16,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                )
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      hintText: "Write a reply...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFFFFF5F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Consumer<PostProvider>(
                  builder: (context, postProvider, child) {
                    return CircleAvatar(
                      backgroundColor: const Color.fromARGB(255, 73, 41, 29),
                      radius: 20,
                      child: IconButton(
                        icon: postProvider.isLoading
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(color: creamGold, strokeWidth: 2),
                              )
                            : const Icon(Icons.send, color: creamGold, size: 18),
                        onPressed: postProvider.isLoading
                            ? null
                            : () async {
                                String text = _commentController.text.trim();
                                if (text.isEmpty) return;

                                bool success = await postProvider.addComment(
                                  postId: widget.postId,
                                  username: widget.currentUsername,
                                  commentText: text,
                                );

                                if (success) {
                                    _commentController.clear();
                                    if (!mounted) return;
                                    FocusScope.of(this.context).unfocus();
                                }
                              },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}