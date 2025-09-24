import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:stratify/widgets/postcard.dart'; // your PostWidget

class AllPostsPage extends StatelessWidget {
  const AllPostsPage({super.key});

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 800;

    // 4 posts per row on desktop, full width on mobile
    double cardWidth = isMobile
        ? screenWidth - 48
        : (screenWidth - 48 - (12 * 3)) /
              3; // total spacing between 4 cards is 12*3

    return Scaffold(
      appBar: AppBar(
        title: const Text("All Posts"),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No posts available'));
            }

            final posts = snapshot.data!.docs;

            return SingleChildScrollView(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: posts.map((doc) {
                  return SizedBox(
                    width: cardWidth,
                    child: PostWidget(postId: doc.id),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}
