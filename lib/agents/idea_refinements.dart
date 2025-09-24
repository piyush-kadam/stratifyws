import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class IdeaRefinerAgent extends StatefulWidget {
  const IdeaRefinerAgent({super.key});

  @override
  State<IdeaRefinerAgent> createState() => _IdeaRefinerAgentState();
}

class _IdeaRefinerAgentState extends State<IdeaRefinerAgent> {
  final TextEditingController _controller = TextEditingController();
  String result = "";

  @override
  Widget build(BuildContext context) {
    return _agentCard(
      title: "💡 Idea Refiner Agent",
      description: "Turn your messy idea into a clear startup concept.",
      controller: _controller,
      result: result,
      onGenerate: () {
        setState(() {
          result = "👉 Refined Idea for: ${_controller.text}";
        });
      },
    );
  }

  Widget _agentCard({
    required String title,
    required String description,
    required TextEditingController controller,
    required String result,
    required VoidCallback onGenerate,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: "Enter your idea here...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onGenerate,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text("Generate"),
            ),
            if (result.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                "Result:",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  result,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
