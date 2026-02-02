import 'package:flutter/material.dart';
import '../pallete.dart';

class ChatBubble extends StatelessWidget {
  final String? text;

  const ChatBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      margin: const EdgeInsets.symmetric(horizontal: 40),
      decoration: BoxDecoration(
        border: Border.all(color: Pallete.borderColor),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text ?? 'Good Morning, What can VisionMate do for you?',
        style: const TextStyle(
          fontFamily: 'Cera Pro',
          color: Colors.white,
          fontSize: 18,
        ),
      ),
    );
  }
}
