import 'package:flutter/material.dart';
import 'package:visionmatecapstone/pallete.dart';

class MicButton extends StatelessWidget {
  final bool isListening;
  final bool isSpeaking;
  final VoidCallback onStartListening;
  final VoidCallback onStopListening;

  const MicButton({
    super.key,
    required this.isListening,
    required this.isSpeaking,
    required this.onStartListening,
    required this.onStopListening,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isListening ? onStopListening : onStartListening,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: isListening ? 150 : 130, // ⭐ BIGGER WIDTH
        height: isListening ? 150 : 130, // ⭐ BIGGER HEIGHT
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isListening
              ? Colors.redAccent
              : Pallete.primaryBlue.withOpacity(0.85),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Center(
          child: Icon(
            isSpeaking ? Icons.volume_up : Icons.mic,
            size: 70, // ⭐ BIG MIC ICON
            color: Pallete.primaryGreen,
          ),
        ),
      ),
    );
  }
}
