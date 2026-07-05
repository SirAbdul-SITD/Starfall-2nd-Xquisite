import 'package:flutter/material.dart';

/// Midnight-astronomy theme: deep space navy, warm star-gold, region tints
/// in muted constellation colors -- distinct from every prior game's
/// palette in this catalog.
class Palette {
  static const void_ = Color(0xFF0F1420);
  static const panel = Color(0xFF171E2E);
  static const raised = Color(0xFF202A3E);
  static const board = Color(0xFF141A28);

  static const starGold = Color(0xFFF0C766);
  static const cream = Color(0xFFEDEAE0);
  static const haze = Color(0xFF8B94AA);
  static const line = Color(0xFF2C3650);
  static const coral = Color(0xFFD1685A);
  static const sage = Color(0xFF6FA37B);
  static const amber = Color(0xFFD9A64E);

  // region tint palette (cycled by region id)
  static const regionTints = <Color>[
    Color(0xFF2A3B5C),
    Color(0xFF3B2F55),
    Color(0xFF2F4A4A),
    Color(0xFF4A3A2F),
    Color(0xFF3F2F4A),
    Color(0xFF2F4A3A),
    Color(0xFF4A2F3A),
    Color(0xFF3A4A2F),
    Color(0xFF2F3A4A),
    Color(0xFF4A3F2F),
  ];

  static const tierColors = {
    'easy': Color(0xFF6FA37B),
    'medium': Color(0xFFD9A64E),
    'hard': Color(0xFFD1685A),
  };
}
