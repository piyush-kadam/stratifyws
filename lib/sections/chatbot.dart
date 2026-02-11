import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ChatBot extends StatefulWidget {
  const ChatBot({super.key});

  @override
  State<ChatBot> createState() => _ChatBotState();
}

class _ChatBotState extends State<ChatBot> with SingleTickerProviderStateMixin {
  bool isOpen = false;
  bool isLoading = false;
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> messages = [];
  final ScrollController _scrollController = ScrollController();

  late AnimationController _animationController;
  late Animation<Offset> _offsetAnimation;

  // Replace with your actual Google Cloud API key
  final String apiKey = "AIzaSyBNt3UsFDh-OS2CAAz5ItUoOWQe2decUiI";

  // Google Gemini API endpoint
  final String apiUrl =
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent";

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _offsetAnimation =
        Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );
  }

  @override
  void dispose() {
    _controller.dispose();
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    setState(() {
      messages.add({"user": message});
      isLoading = true;
    });

    _controller.clear();
    _scrollToBottom();

    try {
      final url = Uri.parse(apiUrl);
      final response = await http
          .post(
            url,
            headers: {
              "Content-Type": "application/json",
              "x-goog-api-key": apiKey,
            },
            body: jsonEncode({
              "contents": [
                {
                  "parts": [
                    {"text": message},
                  ],
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 30));

      print("Response Status: ${response.statusCode}");
      print("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String botResponse = "";

        if (data is Map<String, dynamic> && data["candidates"] != null) {
          var content = data["candidates"][0]["content"];
          if (content != null &&
              content["parts"] != null &&
              content["parts"] is List) {
            var parts = content["parts"];
            if (parts.isNotEmpty && parts[0]["text"] != null) {
              botResponse = parts[0]["text"];
            }
          }
        }

        if (botResponse.isEmpty) {
          botResponse = "Sorry, I couldn’t understand that.";
        }

        setState(() {
          messages.add({"bot": botResponse});
          isLoading = false;
        });
      } else {
        print("API Error: ${response.statusCode} - ${response.body}");
        setState(() {
          messages.add({
            "bot":
                "Sorry, I'm having trouble connecting right now. Please try again in a moment.",
          });
          isLoading = false;
        });
      }
    } catch (e) {
      print("Network Error: $e");
      setState(() {
        messages.add({
          "bot":
              "I'm having trouble connecting to the internet. Please check your connection and try again.",
        });
        isLoading = false;
      });
    }

    _scrollToBottom();
  }

  Widget _buildMessage(Map<String, String> message, int index) {
    final isUser = message.containsKey("user");
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        decoration: BoxDecoration(
          color: isUser ? Colors.deepPurple : Colors.grey[300],
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          message[isUser ? "user" : "bot"]!,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text("Typing..."),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (isOpen)
          SlideTransition(
            position: _offsetAnimation,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Container(
                margin: const EdgeInsets.only(right: 16, bottom: 100, left: 16),
                height: 400,
                width: 320,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Colors.deepPurple,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "ChatBot",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              _animationController.reverse();
                              setState(() {
                                isOpen = false;
                              });
                            },
                            child: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: messages.isEmpty
                          ? const Center(
                              child: Text(
                                "Hi! How can I help you today?",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: messages.length + (isLoading ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == messages.length && isLoading) {
                                  return _buildLoadingIndicator();
                                }
                                return _buildMessage(messages[index], index);
                              },
                            ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey, width: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              enabled: !isLoading,
                              decoration: InputDecoration(
                                hintText: "Type a message...",
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: Colors.grey[100],
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                              ),
                              onSubmitted: (value) {
                                if (value.trim().isNotEmpty && !isLoading) {
                                  sendMessage(value.trim());
                                }
                              },
                              maxLines: null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            decoration: const BoxDecoration(
                              color: Colors.deepPurple,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(
                                isLoading ? Icons.hourglass_empty : Icons.send,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      if (_controller.text.trim().isNotEmpty) {
                                        sendMessage(_controller.text.trim());
                                      }
                                    },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          bottom: 30,
          right: 30,
          child: GestureDetector(
            onTap: isOpen
                ? null
                : () {
                    setState(() {
                      isOpen = true;
                    });
                    _animationController.forward();
                  },
            child: Container(
              height: 60,
              width: 60,
              decoration: BoxDecoration(
                color: Colors.deepPurple,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.chat, color: Colors.white, size: 28),
            ),
          ),
        ),
      ],
    );
  }
}
