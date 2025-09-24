import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:stratify/widgets/postcard.dart'; // your PostWidget
import 'package:stratify/screens/allposts.dart';

class IdeasSection extends StatefulWidget {
  const IdeasSection({super.key});

  @override
  State<IdeasSection> createState() => _IdeasSectionState();
}

class _IdeasSectionState extends State<IdeasSection> {
  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 800;
    double cardWidth = isMobile ? screenWidth - 48 : (screenWidth / 3) - 32;

    return Container(
      width: screenWidth,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(color: Color(0xffede7f6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            "Explore Startup Ideas",
            style: GoogleFonts.poppins(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.deepPurple,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Browse real ideas from students and aspiring founders. Join, comment, or give feedback.",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.black54,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),

          // Latest 4 posts, fully reactive
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .orderBy('createdAt', descending: true)
                .limit(4)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No posts found'));
              }

              final posts = snapshot.data!.docs;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: posts.map((doc) {
                  final postData = doc.data() as Map<String, dynamic>;
                  final updatedAt =
                      postData['updatedAt'] ?? postData['createdAt'];

                  // Wrap each PostWidget in a StreamBuilder listening to the user document
                  return SizedBox(
                    width: cardWidth,
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Users')
                          .doc(postData['userId'])
                          .snapshots(),
                      builder: (context, userSnapshot) {
                        return PostWidget(
                          key: ValueKey('${doc.id}_${updatedAt.toString()}'),
                          postId: doc.id,
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AllPostsPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              "View All",
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
