import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

/// The only file that imports flutter_easyloading.
abstract final class AppToast {
  static void configure() {
    EasyLoading.instance
      ..displayDuration = const Duration(milliseconds: 2000)
      ..loadingStyle = EasyLoadingStyle.custom
      ..toastPosition = EasyLoadingToastPosition.center
      ..maskType = EasyLoadingMaskType.clear
      ..indicatorType = EasyLoadingIndicatorType.circle
      ..radius = 12
      ..backgroundColor = const Color(0xE6111827)
      ..textColor = Colors.white
      ..indicatorColor = Colors.white
      ..progressColor = Colors.white
      ..textStyle = const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 14,
        color: Colors.white,
      )
      ..contentPadding = const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 16,
      )
      ..userInteractions = false
      ..dismissOnTap = false;
  }

  /// Builder for `MaterialApp.builder`; wraps [child] with the overlay.
  static TransitionBuilder init() => EasyLoading.init();

  static Future<void> success(String message) =>
      EasyLoading.showSuccess(message, maskType: EasyLoadingMaskType.none);

  static Future<void> error(String message) =>
      EasyLoading.showError(message, maskType: EasyLoadingMaskType.none);

  static Future<void> info(String message) =>
      EasyLoading.showInfo(message, maskType: EasyLoadingMaskType.none);

  /// Blocks taps until [dismiss] is called.
  static Future<void> loading([String? message]) =>
      EasyLoading.show(status: message, maskType: EasyLoadingMaskType.clear);

  static Future<void> dismiss() => EasyLoading.dismiss();
}
