import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Footer extends StatelessWidget {
  const Footer({super.key});

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return Container(
      color: Colors.deepPurple.shade900,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _footerSection("Stratify", [
                "Helping students turn ideas into startups.",
                "Guided by AI & powered by community.",
              ]),
              const SizedBox(height: 20),
              _footerSection("Quick Links", [
                "Home",
                "How It Works",
                "Startups",
                "Community",
              ], clickable: true),
              const SizedBox(height: 20),
              _footerSection("Connect", [
                "Twitter",
                "LinkedIn",
                "Instagram",
              ], clickable: true),
            ],
          ),
          const SizedBox(height: 30),
          Divider(color: Colors.white24, thickness: 1),
          const SizedBox(height: 20),
          Text(
            "© 2025 StartupLaunch - All Rights Reserved",
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _footerSection(
    String title,
    List<String> items, {
    bool clickable = false,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => clickable
                ? _HoverLink(item)
                : Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      item,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _HoverLink extends StatefulWidget {
  final String text;
  const _HoverLink(this.text);

  @override
  State<_HoverLink> createState() => _HoverLinkState();
}

class _HoverLinkState extends State<_HoverLink> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: _hovering ? Colors.white : Colors.white70,
          fontWeight: _hovering ? FontWeight.w600 : FontWeight.w400,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(widget.text),
        ),
      ),
    );
  }
}
