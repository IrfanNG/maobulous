import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'post_provider.dart';
import 'comment_page.dart'; // Import halaman komen
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _postController = TextEditingController();
  
  String _selectedPostType = 'General'; 

  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "guest_user";
final String currentUsername = FirebaseAuth.instance.currentUser?.email?.split('@')[0] ?? "Cat Lover";

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';
    DateTime postDate = timestamp.toDate();
    Duration difference = DateTime.now().difference(postDate);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mins ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else {
      return '${difference.inDays} days ago';
    }
  }

  void _showCreatePostDialog(BuildContext context) {
    _selectedPostType = 'General'; 
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder( 
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share Something with Cat Lovers',
                    style: GoogleFonts.raleway(
                      textStyle: const TextStyle(
                        color: Color.fromARGB(255, 73, 41, 29),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  RadioGroup<String>(
                    groupValue: _selectedPostType,
                    onChanged: (value) {
                    setModalState(() {
                    _selectedPostType = value!;
                     });
                    },
                    child: Row(
                    children: [
                  Expanded(
                    child: RadioListTile<String>(
                    title: const Text(
                      'Normal Post',
                      style: TextStyle(
                      color: Color.fromARGB(255, 73, 41, 29),
                      fontSize: 14,
                      ),
                    ),
                    value: 'General',
                    activeColor: const Color.fromARGB(255, 73, 41, 29),
                    contentPadding: EdgeInsets.zero,
                  ),
                  ),
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text(
                        '🚨 Missing Cat',
                        style: TextStyle(
                        color: Color.fromARGB(255, 73, 41, 29),
                        fontSize: 14,
                        ),
                      ),
                      value: 'Missing Cat',
                      activeColor: const Color.fromARGB(255, 73, 41, 29),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
               ),
              ),
                  const SizedBox(height: 10),
                  
                  TextField(
                    controller: _postController,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      hintText: _selectedPostType == 'General'
                          ? "What's on your mind about your feline friend?"
                          : "e.g., Orange tabby, wearing a red collar. Last seen at Section 7, Shah Alam. Contact: 012-3456789",
                      hintStyle: const TextStyle(color: Colors.black54, fontSize: 13.5),
                      filled: true,
                      fillColor: const Color.fromARGB(255, 255, 241, 235),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  Consumer<PostProvider>(
                    builder: (context, postProvider, child) {
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(255, 73, 41, 29),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: postProvider.isLoading
                              ? null
                              : () async {
                                  if (_postController.text.trim().isEmpty) return;

                                  bool isSuccess = await postProvider.createPost(
                                    username: currentUsername,
                                    userImage: null,
                                    content: _postController.text.trim(),
                                    postType: _selectedPostType,
                                    missingStatus: _selectedPostType == 'Missing Cat' ? 'Missing' : null,
                                    userId: currentUserId,
                                  );

                                  if (isSuccess) {
                                    _postController.clear();
                                    if (!context.mounted) return;
                                     Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Post shared successfully!')),
                                    );
                                  }
                                },
                          child: postProvider.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Color(0xFFF5E6CA), strokeWidth: 2),
                                )
                              : Text(
                                  'Post Now',
                                  style: GoogleFonts.raleway(
                                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _toggleMissingStatus(String postId, String currentStatus) {
    _showConfirmationDialog(postId, currentStatus);
  }

  Future<void> _showConfirmationDialog(String postId, String currentStatus) async {
    String newStatus = currentStatus == 'Missing' ? 'Found' : 'Missing';
    final currentContext = context;
    
    return showDialog<void>(
      context: context,
      barrierDismissible: false, 
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor:  Colors.white, 
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            'Change Status?',
            style: const TextStyle(
              color:  Color.fromARGB(255, 73, 41, 29), 
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to change this pet\'s status to "$newStatus"?',
            style: const TextStyle(color: Color.fromARGB(255, 73, 41, 29)),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.red)),
              onPressed: () => Navigator.of(context).pop(), 
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Yes, Confirm'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(currentContext);
                Navigator.of(context).pop();
                
                try {
                  await Provider.of<PostProvider>(currentContext, listen: false)
                      .updatePostStatus(postId, newStatus); 
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Status successfully updated to $newStatus!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update status. Please try again.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDeletePostConfirmation(String postId) async {
    final currentContext = context; 

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white, 
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text(
            'Delete Post?',
            style: TextStyle(color:  Color.fromARGB(255, 73, 41, 29), fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to permanently delete this post? This action cannot be undone.',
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
                Navigator.of(context).pop(); // Tutup dialog

                bool success = await Provider.of<PostProvider>(currentContext, listen: false)
                    .deletePost(postId);

                if (success) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Post deleted successfully.'), backgroundColor: Colors.green),
                  );
                } else {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Failed to delete post.'), backgroundColor: Colors.red),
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
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5), 
      appBar: AppBar(
        title: Text(
          'Mãobulous Community',
          style: GoogleFonts.raleway(
            textStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('posts').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color.fromARGB(255, 73, 41, 29)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No posts yet. Be the first to share!',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          final posts = snapshot.data!.docs;

          return ListView.builder(
            itemCount: posts.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final postDoc = posts[index];
              final postData = postDoc.data() as Map<String, dynamic>;
              final String postId = postDoc.id;

              return _buildPostCard(postId, postData);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFF5E6CA), 
        foregroundColor: const Color.fromARGB(255, 107, 70, 57), 
        shape: const CircleBorder(), 
        onPressed: () => _showCreatePostDialog(context),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  Widget _buildPostCard(String postId, Map<String, dynamic> post) {
    List likedByList = post['likedBy'] ?? [];
    bool isLikedByMe = likedByList.contains(currentUserId);
    
    String postType = post['postType'] ?? 'General';
    String? missingStatus = post['missingStatus'];
    String postOwnerId = post['userId'] ?? '';

    String timeAgo = _formatTimestamp(post['createdAt'] as Timestamp?);

    const creamGold = Color(0xFFF5E6CA);

    return Card(
      color: const Color.fromARGB(255, 107, 70, 57),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white12,
                        backgroundImage: (post['userImage'] != null && post['userImage'].toString().isNotEmpty)
                            ? NetworkImage(post['userImage'])
                            : null,
                        child: (post['userImage'] == null || post['userImage'].toString().isEmpty)
                            ? const Icon(Icons.person, color: creamGold)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post['username'] ?? 'Cat Lover',
                              style: const TextStyle(color: creamGold, fontWeight: FontWeight.bold, fontSize: 15),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Community Member • $timeAgo',
                              style: const TextStyle(color: Colors.white54, fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(width: 8), 

                if (postType == 'Missing Cat' && missingStatus != null)
                  GestureDetector(
                    onTap: () {
                      if (postOwnerId == currentUserId) {
                        _toggleMissingStatus(postId, missingStatus);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: missingStatus == 'Missing' ? Colors.redAccent : Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min, 
                        children: [
                          Icon(
                            missingStatus == 'Missing' ? Icons.warning_amber_rounded : Icons.check_circle,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            missingStatus,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (postOwnerId == currentUserId)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: creamGold),
                    color:Colors.white, 
                    onSelected: (value) {
                      if (value == 'delete') {
                        _showDeletePostConfirmation(postId);
                      }
                    },
                    itemBuilder: (BuildContext context) => [
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                            SizedBox(width: 8),
                            Text('Delete Post', style: TextStyle(color:  Color.fromARGB(255, 73, 41, 29))),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            
            const SizedBox(height: 14),

            Text(
              post['content'] ?? '',
              style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 12),

            if (post['postImageUrl'] != null && post['postImageUrl'].toString().isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  post['postImageUrl'],
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(),
                ),
              ),
              const SizedBox(height: 12),
            ],

            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 4),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        isLikedByMe ? Icons.favorite : Icons.favorite_border,
                        color: isLikedByMe ? Colors.redAccent : creamGold,
                      ),
                      onPressed: () {
                        Provider.of<PostProvider>(context, listen: false)
                            .toggleLikePost(postId, currentUserId);
                      },
                    ),
                    Text(
                      '${post['likes'] ?? 0}',
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
                
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chat_bubble_outline, color: creamGold),
                      onPressed: () {
                        CommentBottomSheet.show(
                          context: context,
                          postId: postId,
                          postData: post,
                          currentUsername: currentUsername,
                        );
                      },
                    ),
                    StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('posts')
                          .doc(postId)
                          .collection('comments')
                          .snapshots(),
                      builder: (context, commentSnapshot) {
                        if (!commentSnapshot.hasData) {
                          return const Text(
                            'Reply',
                            style: TextStyle(color: Colors.white70, fontSize: 14),
                          );
                        }
                        
                        int commentCount = commentSnapshot.data!.docs.length;
                        
                        return Text(
                          commentCount > 0 
                              ? '$commentCount ${commentCount == 1 ? 'Reply' : 'Replies'}' 
                              : 'Reply',
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        );
                      },
                    ),
                  ],
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}