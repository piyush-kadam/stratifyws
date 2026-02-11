import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:neopop/widgets/buttons/neopop_button/neopop_button.dart';
import 'package:stratify/screens/ai.dart';
import 'package:stratify/screens/news.dart';
import 'package:stratify/screens/post.dart';
import 'package:stratify/screens/profile.dart';
import 'package:stratify/screens/tv.dart';
// ✅ Import your PostPage

class Navbar extends StatelessWidget {
  const Navbar({super.key});

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(color: Color(0xffede7f6)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo / Brand
          Text(
            "STRATIFY",
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.deepPurple,
              letterSpacing: 1.2,
            ),
          ),

          // Desktop nav
          if (!isMobile)
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const NewsPage()),
                    );
                  },
                  child: _navItem("Discover"),
                ),

                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AIPage()),
                    );
                  },
                  child: _navItem("AI Tools"),
                ),

                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const StratifyTVPage(),
                      ),
                    );
                  },
                  child: _navItem("StratifyTv"),
                ),

                // ✅ Post nav item
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const PostPage()),
                    );
                  },
                  child: _navItem("Post"),
                ),

                const SizedBox(width: 24),

                // NeoPop Button (squeeze effect)
                NeoPopButton(
                  color: Colors.deepPurple,
                  onTapUp: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProfilePage(),
                      ),
                    );
                  },
                  onTapDown: () {},
                  parentColor: Colors.white,
                  buttonPosition: Position.fullBottom,
                  border: Border.all(color: Colors.deepPurple, width: 2),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: Text(
                      "Get Started",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            // Mobile menu
            IconButton(
              icon: const Icon(Icons.menu, color: Colors.deepPurple),
              onPressed: () {},
            ),
        ],
      ),
    );
  }

  Widget _navItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
    );
  }
}
