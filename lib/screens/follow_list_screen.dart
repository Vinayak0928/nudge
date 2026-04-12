import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_screen.dart';

class FollowListScreen extends StatelessWidget {
  final String userId;
  final String listType; // 'followers' or 'following'

  const FollowListScreen({
    super.key,
    required this.userId,
    required this.listType,
  });

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    final isFollowers = listType == 'followers';
    final queryField = isFollowers ? 'following' : 'follower';
    final displayField = isFollowers ? 'follower' : 'following';

    // We use a query that gets all docs where the target user is the [queryField]
    final stream = firestore
        .collection('follows')
        .where(queryField, isEqualTo: userId)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isFollowers ? 'Followers' : 'Following',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(
                isFollowers ? 'No followers yet.' : 'Not following anyone yet.',
                style: const TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              // Extract target UID
              final targetUid = data[displayField] as String;
              
              // We could extract name/photo if stored, otherwise fallback
              final targetName = data[isFollowers ? 'followerName' : 'followingName'] as String? ?? 'User';
              final targetPhoto = data[isFollowers ? 'followerPhoto' : 'followingPhoto'] as String? ?? '';

              return ListTile(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfileScreen(userId: targetUid),
                    ),
                  );
                },
                leading: CircleAvatar(
                  backgroundColor: Colors.deepPurple.shade100,
                  backgroundImage: targetPhoto.isNotEmpty ? NetworkImage(targetPhoto) : null,
                  child: targetPhoto.isEmpty
                      ? Text(
                          targetName[0].toUpperCase(),
                          style: const TextStyle(color: Colors.deepPurple),
                        )
                      : null,
                ),
                title: Text(
                  targetName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
