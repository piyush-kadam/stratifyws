import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:google_fonts/google_fonts.dart';

class PostWidget extends StatefulWidget {
  final String postId;

  const PostWidget({super.key, required this.postId});

  @override
  State<PostWidget> createState() => _PostWidgetState();
}

class _PostWidgetState extends State<PostWidget> {
  late DocumentReference postRef;
  int likes = 0;
  int currentPhoto = 0;
  late CarouselSliderController _carouselController;
  bool showComments = false;

  @override
  void initState() {
    super.initState();
    postRef = FirebaseFirestore.instance.collection('posts').doc(widget.postId);
    _carouselController = CarouselSliderController();
  }

  @override
  void didUpdateWidget(PostWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postId != widget.postId) {
      postRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId);
      currentPhoto = 0;
      showComments = false;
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Add Comment",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.deepPurple,
          ),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: "Share your thoughts...",
            hintStyle: GoogleFonts.poppins(color: Colors.grey),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.deepPurple.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: GoogleFonts.poppins(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                _addComment(username, controller.text.trim());
                Navigator.pop(context);
                setState(() {
                  showComments = true;
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              "Post",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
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

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
              shadowColor: Colors.deepPurple.withOpacity(0.1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // User Info Header
                        Row(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.deepPurple.shade100,
                                  width: 2,
                                ),
                              ),
                              child: CircleAvatar(
                                backgroundImage: userPfp.isNotEmpty
                                    ? NetworkImage(userPfp)
                                    : null,
                                radius: 22,
                                backgroundColor: Colors.deepPurple.shade50,
                                child: userPfp.isEmpty
                                    ? Icon(
                                        Icons.person,
                                        color: Colors.deepPurple,
                                        size: 24,
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    username,
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    startupName,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.shade50,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.deepPurple.shade100,
                                ),
                              ),
                              child: Text(
                                stage,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.deepPurple.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Description
                        Text(
                          description,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            height: 1.5,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Photos Carousel
                  if (photos.isNotEmpty)
                    Stack(
                      children: [
                        CarouselSlider.builder(
                          key: ValueKey('${widget.postId}_carousel'),
                          carouselController: _carouselController,
                          itemCount: photos.length,
                          options: CarouselOptions(
                            height: 280,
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
                            return Container(
                              width: double.infinity,
                              color: Colors.grey.shade100,
                              child: Image.network(
                                photos[index],
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey.shade200,
                                    child: Icon(
                                      Icons.image_not_supported,
                                      color: Colors.grey.shade400,
                                      size: 48,
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                        // Navigation arrows
                        if (photos.length > 1)
                          Positioned(
                            left: 8,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.9),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new,
                                    color: Colors.deepPurple,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _carouselController.previousPage(),
                                ),
                              ),
                            ),
                          ),
                        if (photos.length > 1)
                          Positioned(
                            right: 8,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.9),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.deepPurple,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _carouselController.nextPage(),
                                ),
                              ),
                            ),
                          ),
                        // Photo indicator dots
                        if (photos.length > 1)
                          Positioned(
                            bottom: 12,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: photos.asMap().entries.map((entry) {
                                return Container(
                                  width: currentPhoto == entry.key ? 24 : 8,
                                  height: 8,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: currentPhoto == entry.key
                                        ? Colors.deepPurple
                                        : Colors.white.withOpacity(0.7),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),

                  // Action Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        _actionButton(
                          Icons.thumb_up_outlined,
                          "$likes",
                          onTap: _incrementLikes,
                        ),
                        _actionButton(
                          Icons.chat_bubble_outline,
                          "Comment",
                          onTap: () {
                            setState(() {
                              showComments = !showComments;
                            });
                          },
                        ),
                        _actionButton(Icons.group_add_outlined, "Join"),
                      ],
                    ),
                  ),

                  // Divider before comments
                  if (showComments)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: Colors.grey.shade200,
                    ),

                  // Comments Section
                  if (showComments)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: StreamBuilder<QuerySnapshot>(
                        stream: postRef
                            .collection('comments')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, commentSnapshot) {
                          if (!commentSnapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Colors.deepPurple,
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }

                          final comments = commentSnapshot.data!.docs;

                          if (comments.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline,
                                      size: 40,
                                      color: Colors.grey.shade300,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No comments yet',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey.shade500,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Be the first to comment!',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey.shade400,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(16),
                            itemCount: comments.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final commentData =
                                  comments[index].data()
                                      as Map<String, dynamic>;
                              final commentUsername =
                                  commentData['username'] ?? 'Anonymous';
                              final commentText = commentData['comment'] ?? '';
                              final timestamp =
                                  commentData['createdAt'] as Timestamp?;

                              return _buildCommentItem(
                                commentUsername,
                                commentText,
                                timestamp,
                              );
                            },
                          );
                        },
                      ),
                    ),

                  // Add Comment Button
                  if (showComments)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: InkWell(
                        onTap: () => _showCommentDialog(context, username),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add_comment,
                                color: Colors.grey.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Add a comment...',
                                style: GoogleFonts.poppins(
                                  color: Colors.grey.shade600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCommentItem(
    String username,
    String comment,
    Timestamp? timestamp,
  ) {
    String timeAgo = 'Just now';
    if (timestamp != null) {
      final difference = DateTime.now().difference(timestamp.toDate());
      if (difference.inDays > 0) {
        timeAgo = '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        timeAgo = '${difference.inHours}h ago';
      } else if (difference.inMinutes > 0) {
        timeAgo = '${difference.inMinutes}m ago';
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: Colors.deepPurple.shade100,
          child: Text(
            username[0].toUpperCase(),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.deepPurple,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      username,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeAgo,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionButton(IconData icon, String label, {void Function()? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: Colors.deepPurple),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
