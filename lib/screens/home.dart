import 'package:flutter/material.dart';
import 'package:stratify/sections/chatbot.dart';
import 'package:stratify/sections/footer.dart';
import 'package:stratify/sections/hero.dart';
import 'package:stratify/sections/how_it_works.dart';
import 'package:stratify/sections/ideas.dart';
import 'package:stratify/sections/nav.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f3ff),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: const [
                Navbar(),
                HeroSection(),
                HowItWorks(),
                IdeasSection(),
                Footer(),
              ],
            ),
          ),

          // 👇 Floating ChatBot
          const ChatBot(),
        ],
      ),
    );
  }
}
