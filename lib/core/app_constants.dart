import 'package:flutter/material.dart';

const kNavy = Color(0xFF0D1242);          // header, nav, textes titres
const kNavyLight = Color(0xFFF5F6FA);     // cards fond clair
const kNavyBorder = Color(0xFFE0E3EF);    // bordures
const kRed = Color(0xFFE8001C);           // boutons, accents
const kMuted = Color(0xFF6B7280);         // textes secondaires
const kBackground = Color(0xFFFFFFFF);    // fond blanc

class FranceLutteLogo extends StatelessWidget {
  final double size;
  const FranceLutteLogo({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_france_lutte.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}