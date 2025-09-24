import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xffede7f6), // lavender background
      ),
      child: Column(
        children: [
          Text(
            "How It Works",
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "Follow our proven path from idea to launch, with AI guidance and community support every step of the way.",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 40),
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _StepCard(
                "💡",
                "Share Your Idea",
                "No matter how crazy or simple, start with what you have",
              ),
              _StepCard(
                "🎯",
                "Get Guided",
                "AI helps you plan, prioritize, and refine your concept",
              ),
              _StepCard(
                "🤝",
                "Find Your Team",
                "Connect with co-founders, developers, and supporters",
              ),
              _StepCard(
                "🚀",
                "Launch Together",
                "Build, validate, and grow with community backing",
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatefulWidget {
  final String emoji;
  final String title;
  final String desc;

  const _StepCard(this.emoji, this.title, this.desc);

  @override
  State<_StepCard> createState() => _StepCardState();
}

class _StepCardState extends State<_StepCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: _hovering
            ? Matrix4.translationValues(0, -8, 0)
            : Matrix4.identity(),
        width: 250,
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(0), // sharp edges
          boxShadow: [
            BoxShadow(
              color: _hovering ? Colors.black26 : Colors.black12,
              blurRadius: _hovering ? 12 : 6,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: Colors.grey.shade200, width: 1),
        ),
        child: Column(
          children: [
            Text(widget.emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 12),
            Text(
              widget.title,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.desc,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.black54,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
