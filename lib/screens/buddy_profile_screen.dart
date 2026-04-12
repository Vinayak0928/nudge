import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/post_card.dart';

class BuddyProfileScreen extends StatelessWidget {
  final String userId;
  final String userName;
  final String userPhoto;

  const BuddyProfileScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.userPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          userName.toUpperCase(),
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              // Big Avatar
              Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      userPhoto,
                      width: 140,
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (_,__,___) => Container(
                        width: 140, height: 140, color: Colors.grey.shade300,
                        child: const Icon(Icons.person, size: 60),
                      )
                    ),
                  ),
                  Positioned(
                    bottom: -10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary, // Teal
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        "Buddy Member",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF004D40), // Dark green text
                        ),
                      ),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 24),
              Text(
                userName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF3E2723), // Deep brown
                ),
              ),
              const SizedBox(height: 16),
              
              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Followed!')));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary, // Orange
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text("Follow", style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Coming soon!')));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEBE5DF), // Muted beige
                      foregroundColor: const Color(0xFF3E2723),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text("Message", style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              const Divider(),
              const SizedBox(height: 16),
              
              // Recent Posts
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.photo_library, size: 16, color: theme.colorScheme.onSurface),
                  const SizedBox(width: 8),
                  Text(
                    "POSTS",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Posts List Feed
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('memories')
                    .where('userId', isEqualTo: userId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  }
                  
                  final docs = snapshot.data?.docs.toList() ?? [];
                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text("No posts found for this user."),
                    );
                  }
                  
                  // Sort descending locally to avoid Firestore Composite Index
                  docs.sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    Timestamp? t1 = aData['createdAt'] as Timestamp?;
                    Timestamp? t2 = bData['createdAt'] as Timestamp?;
                    if (t1 == null || t2 == null) return 0;
                    return t2.compareTo(t1);
                  });

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;
                      return PostCard(
                        postId: docs[index].id,
                        authorId: data['userId'] ?? '',
                        authorName: data['userName'] ?? 'Unknown',
                        authorAvatar: data['userPhoto'] ?? 'https://i.pravatar.cc/150?img=11',
                        imageUrl: data['imageUrl'] ?? '',
                        caption: data['caption'] ?? '',
                        time: 'RECENT',
                        initialLikes: data['likes'] ?? [],
                      );
                    },
                  );
                },
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
