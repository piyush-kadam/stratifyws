import 'dart:typed_data';
import 'dart:io' show File; // only for mobile
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:stratify/widgets/postcard.dart';
// Import your PostWidget

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? userData;
  bool loading = true;

  List<String> userPostIds = [];
  bool postsLoading = true;

  // Supabase project details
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
      userData = doc.data();
      setState(() => loading = false);

      // Fetch user's post IDs
      if (userData?["posts"] != null &&
          (userData!["posts"] as List).isNotEmpty) {
        userPostIds = userData!["posts"].cast<String>();
      }
      setState(() => postsLoading = false);
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    String fileName = "${user!.uid}.jpg";
    Uint8List fileBytes;
    if (kIsWeb) {
      fileBytes = await picked.readAsBytes();
    } else {
      fileBytes = await File(picked.path).readAsBytes();
    }

    final url = Uri.parse("$supabaseUrl/storage/v1/object/pfp/$fileName");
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
      final publicUrl =
          "$supabaseUrl/storage/v1/object/public/pfp/$fileName?v=${DateTime.now().millisecondsSinceEpoch}";

      await FirebaseFirestore.instance
          .collection("Users")
          .doc(user!.uid)
          .update({"pfp": publicUrl});

      setState(() {
        userData?["pfp"] = publicUrl;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Profile picture updated!")));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Upload failed: ${res.body}")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Profile")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Profile Picture
            GestureDetector(
              onTap: _pickAndUploadImage,
              child: CircleAvatar(
                radius: 60,
                backgroundImage: userData!["pfp"] != null
                    ? NetworkImage(userData!["pfp"])
                    : null,
                child: userData!["pfp"] == null
                    ? const Icon(Icons.person, size: 60)
                    : null,
              ),
            ),
            const SizedBox(height: 20),

            // Show user fields
            ...userData!.entries.map((e) {
              if (e.key == "pfp" || e.value is Timestamp || e.key == "posts") {
                return const SizedBox();
              }
              return ListTile(
                title: Text("${e.key}"),
                subtitle: Text("${e.value}"),
              );
            }).toList(),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            // User Posts Section
            postsLoading
                ? const Center(child: CircularProgressIndicator())
                : userPostIds.isEmpty
                ? const Text("No posts yet.")
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: userPostIds.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return PostWidget(postId: userPostIds[index]);
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
