import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:typed_data';
import 'dart:html' as html;
// ignore: avoid_web_libraries_in_flutter
import 'dart:ui_web' as ui_web;

class StratifyTVPage extends StatefulWidget {
  const StratifyTVPage({Key? key}) : super(key: key);

  @override
  State<StratifyTVPage> createState() => _StratifyTVPageState();
}

class _StratifyTVPageState extends State<StratifyTVPage> {
  final String supabaseUrl = "https://fqkzciwuqskcsokqdflp.supabase.co";
  final String anonKey =
      "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZxa3pjaXd1cXNrY3Nva3FkZmxwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTc0ODIzMTUsImV4cCI6MjA3MzA1ODMxNX0.sDP9UPcydutnraS8t3ihkOLlh6Eo6fIhWCdK8hdB2lc";
  final String bucketName = "pitches";

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final _formKey = GlobalKey<FormState>();
  final _startupNameController = TextEditingController();
  final _founderNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _descriptionController = TextEditingController();

  html.File? _videoFile;
  List<html.File> _documentFiles = [];
  List<html.File> _imageFiles = [];

  List<Map<String, dynamic>> _pitches = [];
  int _currentPitchIndex = 0;
  html.VideoElement? _videoElement;
  String _videoViewId = 'video-player-${DateTime.now().millisecondsSinceEpoch}';

  bool _isUploading = false;
  double _uploadProgress = 0.0;
  bool _showLearnMore = false;
  bool _showPitchInfo = false;

  @override
  void initState() {
    super.initState();
    _fetchPitches();
  }

  Future<void> _fetchPitches() async {
    try {
      final snapshot = await _firestore
          .collection('pitches')
          .orderBy('created_at', descending: true)
          .get();

      setState(() {
        _pitches = snapshot.docs
            .map((doc) => {'id': doc.id, ...doc.data()})
            .toList();
      });

      if (_pitches.isNotEmpty) {
        _loadVideo(_pitches[0]['video_url']);
      }
    } catch (e) {
      _showSnackBar('Error fetching pitches: $e', isError: true);
    }
  }

  void _loadVideo(String videoUrl) {
    // Pause and remove old video
    _videoElement?.pause();
    _videoElement?.remove();

    // Create new video element
    final newViewId = 'video-player-${DateTime.now().millisecondsSinceEpoch}';

    _videoElement = html.VideoElement()
      ..src = videoUrl
      ..autoplay = true
      ..loop = true
      ..controls = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain';

    // Register the new view
    ui_web.platformViewRegistry.registerViewFactory(
      newViewId,
      (int viewId) => _videoElement!,
    );

    setState(() {
      _videoViewId = newViewId;
    });
  }

  Future<void> _pickVideo() async {
    final html.FileUploadInputElement uploadInput =
        html.FileUploadInputElement();
    uploadInput.accept = 'video/*';
    uploadInput.click();

    uploadInput.onChange.listen((e) {
      final files = uploadInput.files;
      if (files != null && files.isNotEmpty) {
        setState(() {
          _videoFile = files[0];
        });
      }
    });
  }

  Future<void> _pickDocuments() async {
    final html.FileUploadInputElement uploadInput =
        html.FileUploadInputElement();
    uploadInput.accept = '.pdf,.doc,.docx';
    uploadInput.multiple = true;
    uploadInput.click();

    uploadInput.onChange.listen((e) {
      final files = uploadInput.files;
      if (files != null && files.isNotEmpty) {
        setState(() {
          _documentFiles.addAll(files);
        });
      }
    });
  }

  Future<void> _pickImages() async {
    final html.FileUploadInputElement uploadInput =
        html.FileUploadInputElement();
    uploadInput.accept = 'image/*';
    uploadInput.multiple = true;
    uploadInput.click();

    uploadInput.onChange.listen((e) {
      final files = uploadInput.files;
      if (files != null && files.isNotEmpty) {
        setState(() {
          _imageFiles.addAll(files);
        });
      }
    });
  }

  Future<Uint8List> _readFileAsBytes(html.File file) async {
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    await reader.onLoad.first;
    return reader.result as Uint8List;
  }

  Future<String> _uploadFileToSupabase(html.File file, String folder) async {
    final bytes = await _readFileAsBytes(file);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
    final path = '$folder/$fileName';

    final uploadUrl = '$supabaseUrl/storage/v1/object/$bucketName/$path';

    final response = await http.post(
      Uri.parse(uploadUrl),
      headers: {
        'Authorization': 'Bearer $anonKey',
        'Content-Type': file.type.isNotEmpty
            ? file.type
            : 'application/octet-stream',
      },
      body: bytes,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to upload file: ${response.body}');
    }

    final publicUrl = '$supabaseUrl/storage/v1/object/public/$bucketName/$path';
    return publicUrl;
  }

  Future<void> _submitPitch() async {
    if (!_formKey.currentState!.validate()) return;
    if (_videoFile == null) {
      _showSnackBar('Please upload a pitch video', isError: true);
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
    });

    try {
      final docRef = _firestore.collection('pitches').doc();
      final userId = docRef.id;

      setState(() => _uploadProgress = 0.2);
      final videoUrl = await _uploadFileToSupabase(_videoFile!, 'videos');

      setState(() => _uploadProgress = 0.4);
      List<String> documentUrls = [];
      for (var doc in _documentFiles) {
        final url = await _uploadFileToSupabase(doc, 'documents');
        documentUrls.add(url);
      }

      setState(() => _uploadProgress = 0.6);
      List<String> imageUrls = [];
      for (var img in _imageFiles) {
        final url = await _uploadFileToSupabase(img, 'images');
        imageUrls.add(url);
      }

      setState(() => _uploadProgress = 0.8);
      await docRef.set({
        'user_id': userId,
        'startup_name': _startupNameController.text,
        'founder_name': _founderNameController.text,
        'email': _emailController.text,
        'description': _descriptionController.text,
        'video_url': videoUrl,
        'document_urls': documentUrls,
        'image_urls': imageUrls,
        'created_at': FieldValue.serverTimestamp(),
      });

      setState(() => _uploadProgress = 1.0);
      _showSnackBar('Pitch uploaded successfully!');
      _clearForm();
      await _fetchPitches();
    } catch (e) {
      _showSnackBar('Error uploading pitch: $e', isError: true);
    } finally {
      setState(() {
        _isUploading = false;
        _uploadProgress = 0.0;
      });
    }
  }

  void _clearForm() {
    _startupNameController.clear();
    _founderNameController.clear();
    _emailController.clear();
    _descriptionController.clear();
    setState(() {
      _videoFile = null;
      _documentFiles.clear();
      _imageFiles.clear();
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    _videoElement?.pause();
    _videoElement?.remove();
    _startupNameController.dispose();
    _founderNameController.dispose();
    _emailController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [const Color(0xFF1A1F3A), const Color(0xFF0A0E27)],
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 32),
                    _buildUploadForm(),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF1E2139), Color(0xFF0A0E27)],
                ),
              ),
              child: _buildReelView(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.tv, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 16),
            const Text(
              'StratifyTV',
              style: TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Upload Your Startup Pitch',
          style: TextStyle(color: Colors.grey[400], fontSize: 18),
        ),
      ],
    );
  }

  Widget _buildUploadForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTextField(
            controller: _startupNameController,
            label: 'Startup Name',
            icon: Icons.business,
          ),
          const SizedBox(height: 20),
          _buildTextField(
            controller: _founderNameController,
            label: 'Founder Name',
            icon: Icons.person,
          ),
          const SizedBox(height: 20),
          _buildTextField(
            controller: _emailController,
            label: 'Email',
            icon: Icons.email,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 20),
          _buildTextField(
            controller: _descriptionController,
            label: 'Description',
            icon: Icons.description,
            maxLines: 3,
          ),
          const SizedBox(height: 24),
          _buildFileUploadCard(
            title: 'Pitch Video',
            icon: Icons.videocam,
            fileName: _videoFile?.name,
            onTap: _pickVideo,
            color: const Color(0xFFEF4444),
          ),
          const SizedBox(height: 16),
          _buildMultiFileUploadCard(
            title: 'Documents',
            icon: Icons.file_present,
            files: _documentFiles,
            onTap: _pickDocuments,
            onRemove: (index) {
              setState(() => _documentFiles.removeAt(index));
            },
            color: const Color(0xFF3B82F6),
          ),
          const SizedBox(height: 16),
          _buildMultiFileUploadCard(
            title: 'Images',
            icon: Icons.image,
            files: _imageFiles,
            onTap: _pickImages,
            onRemove: (index) {
              setState(() => _imageFiles.removeAt(index));
            },
            color: const Color(0xFF10B981),
          ),
          const SizedBox(height: 32),
          if (_isUploading)
            Column(
              children: [
                LinearProgressIndicator(
                  value: _uploadProgress,
                  backgroundColor: Colors.grey[800],
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF6366F1),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_uploadProgress * 100).toInt()}% uploaded',
                  style: TextStyle(color: Colors.grey[400]),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ElevatedButton(
            onPressed: _isUploading ? null : _submitPitch,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
            ),
            child: _isUploading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Upload Pitch',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[400]),
        prefixIcon: Icon(icon, color: const Color(0xFF6366F1)),
        filled: true,
        fillColor: const Color(0xFF1A1F3A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter $label';
        }
        return null;
      },
    );
  }

  Widget _buildFileUploadCard({
    required String title,
    required IconData icon,
    required String? fileName,
    required VoidCallback onTap,
    required Color color,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F3A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: fileName != null ? color : Colors.grey[700]!,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fileName ?? 'Click to upload',
                    style: TextStyle(color: Colors.grey[400], fontSize: 14),
                  ),
                ],
              ),
            ),
            if (fileName != null)
              Icon(Icons.check_circle, color: color)
            else
              Icon(Icons.upload, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiFileUploadCard({
    required String title,
    required IconData icon,
    required List<html.File> files,
    required VoidCallback onTap,
    required Function(int) onRemove,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F3A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: files.isNotEmpty ? color : Colors.grey[700]!,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        files.isEmpty
                            ? 'Click to upload'
                            : '${files.length} file(s) selected',
                        style: TextStyle(color: Colors.grey[400], fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.add_circle, color: color),
              ],
            ),
          ),
          if (files.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...files.asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0E27),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: color, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.value.name,
                          style: TextStyle(
                            color: Colors.grey[300],
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        color: Colors.red,
                        onPressed: () => onRemove(entry.key),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ],
        ],
      ),
    );
  }

  // In your _buildReelView() method, replace the return statement with this:

  Widget _buildReelView() {
    if (_pitches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.tv_off, size: 80, color: Colors.grey[700]),
            const SizedBox(height: 16),
            Text(
              'No pitches yet. Upload the first one!',
              style: TextStyle(color: Colors.grey[400], fontSize: 18),
            ),
          ],
        ),
      );
    }

    final currentPitch = _pitches[_currentPitchIndex];

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              // Video Container
              Container(
                margin: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF6366F1), width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.3),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: HtmlElementView(viewType: _videoViewId),
                ),
              ),

              // Info Button (Top Right)
              Positioned(
                top: 48,
                right: 48,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: () {
                      setState(() {
                        _showPitchInfo = !_showPitchInfo;
                      });
                    },
                    icon: Icon(
                      _showPitchInfo ? Icons.close : Icons.info,
                      color: Colors.white,
                    ),
                    iconSize: 24,
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),

              // Pitch Info Overlay (Only shows when _showPitchInfo is true)
              if (_showPitchInfo)
                Positioned(
                  top: 100,
                  left: 48,
                  right: 48,
                  bottom: 20,
                  child: SingleChildScrollView(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.6),
                            Colors.black.withOpacity(0.9),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF6366F1).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.business,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  currentPitch['startup_name'],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Icon(
                                Icons.person,
                                color: Color(0xFF8B5CF6),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                currentPitch['founder_name'],
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.email,
                                color: Color(0xFF8B5CF6),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                currentPitch['email'],
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            currentPitch['description'],
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 14,
                              height: 1.5,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                _showLearnMore = !_showLearnMore;
                              });
                            },
                            icon: Icon(
                              _showLearnMore ? Icons.close : Icons.info_outline,
                            ),
                            label: Text(
                              _showLearnMore ? 'Close Details' : 'Learn More',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6366F1),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Learn More Modal - THIS SHOULD BE THE ONLY ONE
              if (_showLearnMore)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _showLearnMore = false;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Center(
                        child: GestureDetector(
                          onTap: () {},
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.5,
                            constraints: BoxConstraints(
                              maxHeight:
                                  MediaQuery.of(context).size.height * 0.8,
                            ),
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1F3A),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: const Color(0xFF6366F1),
                                width: 2,
                              ),
                            ),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Pitch Details',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _showLearnMore = false;
                                          });
                                        },
                                        icon: const Icon(Icons.close),
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  if (currentPitch['document_urls'] != null &&
                                      (currentPitch['document_urls'] as List)
                                          .isNotEmpty) ...[
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFF3B82F6,
                                            ).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.description,
                                            color: Color(0xFF3B82F6),
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Documents',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    ...(currentPitch['document_urls'] as List)
                                        .asMap()
                                        .entries
                                        .map((entry) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: InkWell(
                                              onTap: () {
                                                html.window.open(
                                                  entry.value,
                                                  '_blank',
                                                );
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  16,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFF0A0E27,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFF3B82F6,
                                                    ).withOpacity(0.3),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.insert_drive_file,
                                                      color: Color(0xFF3B82F6),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Text(
                                                        'Document ${entry.key + 1}',
                                                        style: TextStyle(
                                                          color:
                                                              Colors.grey[300],
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                                    ),
                                                    const Icon(
                                                      Icons.download,
                                                      color: Color(0xFF3B82F6),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        })
                                        .toList(),
                                    const SizedBox(height: 24),
                                  ],
                                  if (currentPitch['image_urls'] != null &&
                                      (currentPitch['image_urls'] as List)
                                          .isNotEmpty) ...[
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFF10B981,
                                            ).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.image,
                                            color: Color(0xFF10B981),
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Images',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            crossAxisSpacing: 12,
                                            mainAxisSpacing: 12,
                                          ),
                                      itemCount:
                                          (currentPitch['image_urls'] as List)
                                              .length,
                                      itemBuilder: (context, index) {
                                        return InkWell(
                                          onTap: () {
                                            html.window.open(
                                              currentPitch['image_urls'][index],
                                              '_blank',
                                            );
                                          },
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0A0E27),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(
                                                  0xFF10B981,
                                                ).withOpacity(0.3),
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Image.network(
                                                currentPitch['image_urls'][index],
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 24),
                                  ],
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF6366F1,
                                          ).withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.description,
                                          color: Color(0xFF6366F1),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Text(
                                        'Full Description',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0A0E27),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(
                                          0xFF6366F1,
                                        ).withOpacity(0.3),
                                      ),
                                    ),
                                    child: Text(
                                      currentPitch['description'],
                                      style: TextStyle(
                                        color: Colors.grey[300],
                                        fontSize: 16,
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Pitch List (Bottom) - KEEP THIS OUTSIDE THE STACK
        Container(
          height: 180,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.8),
                Colors.black.withOpacity(0.95),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 16, 32, 8),
                child: Text(
                  'All Pitches',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  itemCount: _pitches.length,
                  itemBuilder: (context, index) {
                    final pitch = _pitches[index];
                    final isActive = index == _currentPitchIndex;

                    return GestureDetector(
                      onTap: () {
                        _videoElement?.pause();
                        setState(() {
                          _currentPitchIndex = index;
                          _showLearnMore = false;
                          _showPitchInfo = false;
                        });
                        _loadVideo(pitch['video_url']);
                      },
                      child: Container(
                        width: 200,
                        margin: const EdgeInsets.only(right: 16, bottom: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1F3A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isActive
                                ? const Color(0xFF6366F1)
                                : Colors.grey[800]!,
                            width: isActive ? 3 : 1,
                          ),
                          boxShadow: isActive
                              ? [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF6366F1,
                                    ).withOpacity(0.4),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? const Color(0xFF6366F1)
                                          : const Color(
                                              0xFF6366F1,
                                            ).withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Icon(
                                      Icons.business,
                                      color: isActive
                                          ? Colors.white
                                          : const Color(0xFF6366F1),
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isActive)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF6366F1),
                                            Color(0xFF8B5CF6),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'PLAYING',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                pitch['startup_name'],
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.white
                                      : Colors.grey[300],
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.person,
                                    color: Colors.grey[500],
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      pitch['founder_name'],
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
