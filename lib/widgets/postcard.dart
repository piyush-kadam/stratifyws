import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:google_fonts/google_fonts.dart';

class PostWidget extends StatefulWidget {
  final String postId; // Firestore document ID

  const PostWidget({super.key, required this.postId});

  @override
  State<PostWidget> createState() => _PostWidgetState();
}

class _PostWidgetState extends State<PostWidget> {
  late DocumentReference postRef;
  int likes = 0;
  int currentPhoto = 0;
  late CarouselSliderController _carouselController;

  @override
  void initState() {
    super.initState();
    postRef = FirebaseFirestore.instance.collection('posts').doc(widget.postId);
    _carouselController = CarouselSliderController();
  }

  @override
  void didUpdateWidget(PostWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset state when postId changes
    if (oldWidget.postId != widget.postId) {
      postRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId);
      currentPhoto = 0;
      _carouselController = CarouselSliderController();
    }
  }

  Future<void> _incrementLikes() async {
    await postRef.update({'likes': FieldValue.increment(1)});
  }

  Future<void> _addComment(String username, String comment) async {
    await postRef.collection('comments').add({
      'username': username,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  void _showCommentDialog(BuildContext context, String username) {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add Comment"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Type your comment..."),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                _addComment(username, controller.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text("Post"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: postRef.snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('Post not found'));
        }

        final postData = snapshot.data!.data() as Map<String, dynamic>;
        final description = postData['description'] ?? '';
        final photos = List<String>.from(postData['photos'] ?? []);
        final stage = postData['stage'] ?? '';
        final startupName = postData['startupName'] ?? '';
        likes = postData['likes'] ?? 0;
        final userId = postData['userId'] ?? '';

        if (currentPhoto >= photos.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                currentPhoto = 0;
              });
            }
          });
        }

        // Fetch user info
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('Users')
              .doc(userId)
              .get(),
          builder: (context, userSnapshot) {
            String userPfp = '';
            String username = '';

            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final userData =
                  userSnapshot.data!.data() as Map<String, dynamic>;
              userPfp = userData['pfp'] ?? '';
              username = userData['username'] ?? userData['email'] ?? 'Unknown';
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                return Card(
                  margin: const EdgeInsets.all(12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(3),
                  ),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // User Info
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundImage: userPfp.isNotEmpty
                                  ? NetworkImage(userPfp)
                                  : null,
                              radius: 24,
                              child: userPfp.isEmpty
                                  ? const Icon(Icons.person)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  username,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  startupName,
                                  style: GoogleFonts.poppins(
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Chip(
                              label: Text(
                                stage,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.deepPurple,
                                ),
                              ),
                              backgroundColor: Colors.deepPurple.shade50,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Description
                        Text(
                          description,
                          style: GoogleFonts.poppins(fontSize: 14),
                        ),
                        const SizedBox(height: 16),

                        // Photos Carousel
                        if (photos.isNotEmpty)
                          Stack(
                            children: [
                              CarouselSlider.builder(
                                key: ValueKey('${widget.postId}_carousel'),
                                carouselController: _carouselController,
                                itemCount: photos.length,
                                options: CarouselOptions(
                                  height: 200,
                                  viewportFraction: 1.0,
                                  enableInfiniteScroll: false,
                                  initialPage: currentPhoto.clamp(
                                    0,
                                    photos.length - 1,
                                  ),
                                  onPageChanged: (index, reason) {
                                    if (mounted) {
                                      setState(() {
                                        currentPhoto = index;
                                      });
                                    }
                                  },
                                ),
                                itemBuilder: (context, index, realIndex) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: Image.network(
                                      photos[index],
                                      width: double.infinity,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Container(
                                              width: double.infinity,
                                              height: 200,
                                              color: Colors.grey[200],
                                              child: const Icon(
                                                Icons.image_not_supported,
                                              ),
                                            );
                                          },
                                    ),
                                  );
                                },
                              ),
                              // Left & Right arrows
                              if (photos.length > 1)
                                Positioned(
                                  left: 4,
                                  top: 0,
                                  bottom: 0,
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.arrow_back_ios,
                                      color: Colors.deepPurple,
                                    ),
                                    onPressed: () =>
                                        _carouselController.previousPage(),
                                  ),
                                ),
                              if (photos.length > 1)
                                Positioned(
                                  right: 4,
                                  top: 0,
                                  bottom: 0,
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.arrow_forward_ios,
                                      color: Colors.deepPurple,
                                    ),
                                    onPressed: () =>
                                        _carouselController.nextPage(),
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 16),

                        // Like, Comment, Join Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _actionButton(
                              Icons.thumb_up_alt_outlined,
                              "Like ($likes)",
                              onTap: _incrementLikes,
                            ),
                            _actionButton(
                              Icons.mode_comment_outlined,
                              "Comment",
                              onTap: () =>
                                  _showCommentDialog(context, username),
                            ),
                            _actionButton(Icons.group_add_outlined, "Join"),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _actionButton(IconData icon, String label, {void Function()? onTap}) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: Colors.deepPurple),
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.deepPurple,
        ),
      ),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(50, 26),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
