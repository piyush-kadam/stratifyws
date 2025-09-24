import 'dart:typed_data';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

class PostPage extends StatefulWidget {
  const PostPage({super.key});

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _startupNameController = TextEditingController();
  final TextEditingController _stageController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  final user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? userData;
  bool loading = false;
  List<XFile> pickedImages = [];

  final String supabaseUrl = "https://fqkzciwuqskcsokqdflp.supabase.co";
  final String anonKey =
      "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZxa3pjaXd1cXNrY3Nva3FkZmxwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTc0ODIzMTUsImV4cCI6MjA3MzA1ODMxNX0.sDP9UPcydutnraS8t3ihkOLlh6Eo6fIhWCdK8hdB2lc";

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection("Users")
        .doc(user!.uid)
        .get();
    if (doc.exists) {
      setState(() => userData = doc.data());
    }
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();
    if (picked.isNotEmpty) {
      setState(() => pickedImages = picked);
    }
  }

  Future<String> _uploadToSupabase(XFile file, String fileName) async {
    Uint8List fileBytes = kIsWeb
        ? await file.readAsBytes()
        : await File(file.path).readAsBytes();

    final url = Uri.parse("$supabaseUrl/storage/v1/object/posts/$fileName");
    final res = await http.put(
      url,
      headers: {
        "Authorization": "Bearer $anonKey",
        "apikey": anonKey,
        "Content-Type": "application/octet-stream",
      },
      body: fileBytes,
    );

    if (res.statusCode == 200 || res.statusCode == 201) {
      return "$supabaseUrl/storage/v1/object/public/posts/$fileName";
    } else {
      throw Exception("Failed to upload: ${res.body}");
    }
  }

  Future<void> _uploadPost() async {
    if (!_formKey.currentState!.validate()) return;
    if (user == null) return;

    setState(() => loading = true);

    try {
      // Upload images to Supabase
      List<String> photoUrls = [];
      for (var img in pickedImages) {
        String fileName =
            "${user!.uid}_${DateTime.now().millisecondsSinceEpoch}_${img.name}";
        final url = await _uploadToSupabase(img, fileName);
        photoUrls.add(url);
      }

      // Create post in Firestore
      final postDoc = FirebaseFirestore.instance.collection("posts").doc();
      await postDoc.set({
        "startupName": _startupNameController.text.trim(),
        "stage": _stageController.text.trim(),
        "description": _descController.text.trim(),
        "photos": photoUrls,
        "likes": 0,
        "createdAt": FieldValue.serverTimestamp(),
        "userId": user!.uid,
      });

      // Add post ID to user's document
      await FirebaseFirestore.instance
          .collection("Users")
          .doc(user!.uid)
          .update({
            "posts": FieldValue.arrayUnion([postDoc.id]),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Post uploaded successfully!")),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create Post"),
        backgroundColor: Colors.deepPurple,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Share your Startup Idea",
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Startup Name
                    _buildTextField(
                      controller: _startupNameController,
                      label: "Startup Name",
                    ),
                    const SizedBox(height: 12),

                    // Stage
                    _buildTextField(
                      controller: _stageController,
                      label: "Stage",
                    ),
                    const SizedBox(height: 12),

                    // Description
                    _buildTextField(
                      controller: _descController,
                      label: "Description",
                      maxLines: 5,
                    ),
                    const SizedBox(height: 20),

                    // Pick Images Button
                    ElevatedButton.icon(
                      onPressed: _pickImages,
                      icon: const Icon(Icons.photo_library),
                      label: Text(
                        "Pick Photos",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 20,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Preview picked images
                    if (pickedImages.isNotEmpty)
                      SizedBox(
                        height: 100,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemBuilder: (context, index) {
                            final img = pickedImages[index];
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                kIsWeb ? img.path : img.path,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            );
                          },
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemCount: pickedImages.length,
                        ),
                      ),
                    const SizedBox(height: 24),

                    // Upload Button
                    Center(
                      child: ElevatedButton(
                        onPressed: _uploadPost,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        child: Text(
                          "Upload Post",
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.poppins(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: Colors.deepPurple),
        filled: true,
        fillColor: Colors.deepPurple.shade50.withOpacity(0.3),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.deepPurple),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.deepPurple.shade200),
        ),
      ),
      validator: (v) => v == null || v.isEmpty ? "Required" : null,
    );
  }
}
