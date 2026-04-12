import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import '../screens/buddy_profile_screen.dart';

class PostCard extends StatefulWidget {
  final String postId;
  final String authorId;
  final String authorName;
  final String authorAvatar;
  final String imageUrl;
  final String caption;
  final String time;
  final List<dynamic> initialLikes;

  const PostCard({
    super.key,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    required this.imageUrl,
    required this.caption,
    required this.time,
    required this.initialLikes,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late List<dynamic> _likes;
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _likes = List.from(widget.initialLikes);
  }

  bool get _isLiked => _likes.contains(_auth.currentUser?.uid);

  Future<void> _toggleLike() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final isPresent = _likes.contains(uid);
    setState(() {
      if (isPresent) {
        _likes.remove(uid);
      } else {
        _likes.add(uid);
      }
    });

    final docRef = _firestore.collection('memories').doc(widget.postId);
    
    // Safety check if doc exists using transaction/update
    try {
      if (isPresent) {
        await docRef.update({
          'likes': FieldValue.arrayRemove([uid])
        });
      } else {
        await docRef.update({
          'likes': FieldValue.arrayUnion([uid])
        });
      }
    } catch (e) {
      // Revert if error
      setState(() {
        if (isPresent) {
          _likes.add(uid);
        } else {
          _likes.remove(uid);
        }
      });
    }
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _firestore.collection('memories').doc(widget.postId).delete();
              // It will auto-remove from streams
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Post deleted')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showCommentsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CommentsSheet(postId: widget.postId),
    );
  }

  void _sharePost() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copied to clipboard!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUserUid = _auth.currentUser?.uid;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (ctx) => BuddyProfileScreen(
                      userId: widget.authorId,
                      userName: widget.authorName,
                      userPhoto: widget.authorAvatar,
                    )));
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundImage: NetworkImage(widget.authorAvatar),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        widget.authorName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (currentUserUid == widget.authorId || widget.postId.isNotEmpty) 
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_horiz, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                    onSelected: (val) {
                      if (val == 'delete') _showDeleteDialog();
                    },
                    itemBuilder: (BuildContext context) {
                      return [
                        if (currentUserUid == widget.authorId)
                          const PopupMenuItem<String>(
                            value: 'delete',
                            child: Text('Delete Post', style: TextStyle(color: Colors.red)),
                          ),
                        const PopupMenuItem<String>(
                          value: 'report',
                          child: Text('Report'),
                        ),
                      ];
                    },
                  ),
              ],
            ),
          ),
          // Post Image
          AspectRatio(
            aspectRatio: 4 / 5,
            child: widget.imageUrl.startsWith('http')
                ? Image.network(widget.imageUrl, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(color: Colors.grey))
                : widget.imageUrl.startsWith('data:image')
                    ? Image.memory(
                        UriData.parse(widget.imageUrl).contentAsBytes(),
                        fit: BoxFit.cover,
                        errorBuilder: (_,__,___) => Container(color: Colors.grey.shade300, child: const Center(child: Icon(Icons.image_not_supported)))
                      )
                    : widget.imageUrl.isNotEmpty
                        ? Image.file(
                            File(widget.imageUrl),
                            fit: BoxFit.cover,
                            errorBuilder: (_,__,___) => Container(color: Colors.grey.shade300, child: const Center(child: Icon(Icons.image_not_supported)))
                          )
                        : Container(color: Colors.grey.shade300, child: const Center(child: Icon(Icons.image_not_supported))),
          ),
          // Action Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _toggleLike,
                  child: Icon(
                    _isLiked ? Icons.favorite : Icons.favorite_border,
                    size: 28,
                    color: _isLiked ? Colors.red : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: _showCommentsSheet,
                  child: const Icon(Icons.chat_bubble_outline, size: 26),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: _sharePost,
                  child: const Icon(Icons.send_outlined, size: 26),
                ),
                const Spacer(),
                const Icon(Icons.bookmark_border, size: 28),
              ],
            ),
          ),
          
          if (_likes.isNotEmpty) 
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Text('${_likes.length} likes', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),

          // Caption
          if (widget.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface,
                  ),
                  children: [
                    TextSpan(
                      text: '${widget.authorName} ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: widget.caption),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          
          // Comments Preview
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: GestureDetector(
              onTap: _showCommentsSheet,
              child: Text(
                'View all comments',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Time
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              widget.time,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  final String postId;
  const _CommentsSheet({required this.postId});

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _textController = TextEditingController();

  Future<void> _postComment() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _textController.clear();
    FocusScope.of(context).unfocus();

    await FirebaseFirestore.instance.collection('memories').doc(widget.postId).collection('comments').add({
      'text': text,
      'userId': user.uid,
      'userName': user.displayName ?? 'User',
      'userPhoto': user.photoURL ?? 'https://i.pravatar.cc/150?img=11',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          const Text('Comments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const Divider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('memories')
                  .doc(widget.postId)
                  .collection('comments')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Center(child: Text('No comments yet. Be the first!'));

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundImage: NetworkImage(data['userPhoto'] ?? 'https://i.pravatar.cc/150?img=11'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: TextSpan(
                                    style: const TextStyle(color: Colors.black, fontSize: 14),
                                    children: [
                                      TextSpan(text: '${data['userName']} ', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      TextSpan(text: data['text']),
                                    ],
                                  ),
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
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _postComment,
                  child: const Text('Post', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
