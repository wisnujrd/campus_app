import 'package:flutter/material.dart';

abstract final class AppColors {
  static const blue = Color(0xFF1D4ED8);
  static const blueLight = Color(0xFF2563EB);
  static const softBlue = Color(0xFFEFF6FF);
  static const pill = Color(0xFFDBEAFE);
  static const ink = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
  static const paper = Color(0xFFF8FAFC);
  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFDC2626);
  static const headerGradient = LinearGradient(colors: [blue, blueLight]);
}

abstract final class AppSpacing {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 20.0, xl = 32.0;
}

abstract final class AppRadius {
  static const control = 12.0, card = 16.0, header = 28.0;
}

abstract final class AppElevation {
  static const none = 0.0, raised = 1.0;
}

abstract final class AppBreakpoints {
  static const tablet = 600.0, desktop = 1024.0, content = 1120.0;
}
