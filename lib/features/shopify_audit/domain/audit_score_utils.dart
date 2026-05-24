import 'package:flutter/material.dart';

/// PageSpeed performance score color coding.
abstract final class AuditScoreUtils {
  static const goodColor = Color(0xFF22C55E);
  static const needsImprovementColor = Color(0xFFF59E0B);
  static const poorColor = Color(0xFFEF4444);

  static Color colorForScore(int score) {
    if (score >= 90) return goodColor;
    if (score >= 50) return needsImprovementColor;
    return poorColor;
  }

  static String labelForScore(int score) {
    if (score >= 90) return 'Good';
    if (score >= 50) return 'Needs improvement';
    return 'Poor';
  }

  static String interpretationForScore(int score) {
    if (score >= 90) {
      return 'Your store loads fast. Keep it up.';
    }
    if (score >= 50) {
      return 'Some improvements needed. See recommendations.';
    }
    return 'Critical speed issues detected.';
  }
}
