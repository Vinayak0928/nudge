import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/post_card.dart';


class BuddiesScreen extends StatelessWidget {
  const BuddiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7), // Match deep purple clean theme
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'NUDGE',
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.blue.shade100,
              backgroundImage: const NetworkImage('https://i.pravatar.cc/150?img=11'),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('memories')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            // Fallback if index fails
            return _buildStaticList(context);
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('No recent memories to show.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              return PostCard(
                postId: docs[index].id,
                authorId: data['userId'] ?? '',
                authorName: data['userName'] ?? 'Unknown',
                authorAvatar: data['userPhoto'] ?? 'https://i.pravatar.cc/150?img=11',
                imageUrl: data['imageUrl'] ?? 'https://images.unsplash.com/photo-1544816155-12df9643f363?w=600&q=80',
                caption: data['caption'] ?? '',
                time: 'RECENT',
                initialLikes: data['likes'] ?? [],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStaticList(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      children: const [
        PostCard(
          postId: '',
          authorId: '',
          authorName: 'Leo Sterling',
          authorAvatar: 'https://i.pravatar.cc/150?img=68',
          imageUrl: 'https://images.unsplash.com/photo-1511895426328-dc8714191300?w=600&q=80',
          caption: '"Morning coffee & intention setting. Ready for the day!"',
          time: '2 HOURS AGO',
          initialLikes: [],
        ),
        PostCard(
          postId: '',
          authorId: '',
          authorName: 'Sarah Chen',
          authorAvatar: 'https://i.pravatar.cc/150?img=44',
          imageUrl: 'https://images.unsplash.com/photo-1544816155-12df9643f363?w=600&q=80',
          caption: '"Finally finished the gratitude map. Highly recommend this exercise."',
          time: 'YESTERDAY',
          initialLikes: [],
        ),
      ],
    );
  }
}
