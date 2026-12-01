import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFFCF0C02);
  static const orange = Color(0xFFFF6A00);
  static const lightOrange = Color(0xFFFF8A3D);

  // Contrast on white: text 16.9:1, textSecondary 7.6:1, textMuted 4.8:1.
  static const text = Color(0xFF111827);
  static const textSecondary = Color(0xFF4B5563);
  static const textMuted = Color(0xFF6B7280);

  static const background = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF5F6F8);
  static const divider = Color(0xFFE5E7EB);

  // Canvas text ramp (Poppins pages), darkest to lightest.
  static const ink = Color(0xFF222222);
  static const inkSoft = Color(0xFF333333);
  static const captionStrong = Color(0xFF374151);
  static const muted = Color(0xFF6B7078);
  static const subtle = Color(0xFF8A8F98);
  static const faint = Color(0xFF999999);
  static const placeholder = Color(0xFFB8BDC6);
  static const onPrimary = Color(0xFFFFFFFF);

  // Surfaces.
  static const pageBackground = Color(0xFFF6F6F8);
  static const refreshHeader = Color(0xFFFAFAFA);
  static const placeholderSurface = Color(0xFFF1F2F4);

  // Borders and rules.
  static const borderHairline = Color(0xFFF0F0F2);
  static const border = Color(0xFFE2E4F0);
  static const ruleSubtle = Color(0xFFECECEF);
  static const sheetHandle = Color(0xFFE2E4E8);

  // Primary states.
  static const primaryDisabled = Color(0xFFE8A29E);
  static const primaryTint = Color(0xFFF1D3D0);

  // Tab bar.
  static const tabInactiveLabel = muted;
  static const badge = orange;

  // Skeleton shimmer (canvas `.sk`).
  static const skeletonBase = Color(0xFFEEEFF2);
  static const skeletonHighlight = Color(0xFFF7F7F9);

  // Overlays.
  static const scrimDialog = Color(0x80000000);
  static const scrimSheet = Color(0x73000000);
}
