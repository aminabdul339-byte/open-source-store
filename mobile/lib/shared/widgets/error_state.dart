import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import 'app_button_size.dart';
import 'empty_state.dart';
import 'primary_button.dart';

/// A centred failure message with a retry action. Use [compact] for inline
/// errors and sheets.
///
/// "Try again" turns into a spinner until a new [failure] arrives (or the
/// state is replaced by content): `AsyncValue.when` keeps showing the old
/// error while a provider refreshes, so without this a fast failing retry
/// looks like the button did nothing.
class ErrorState extends StatefulWidget {
  const ErrorState({
    super.key,
    this.failure,
    this.compact = false,
    this.padding,
    required this.onRetry,
  });

  final ApiFailure? failure;
  final bool compact;

  /// Defaults to 16 all round; pass zero where the parent already pads.
  final EdgeInsetsGeometry? padding;
  final VoidCallback onRetry;

  @override
  State<ErrorState> createState() => _ErrorStateState();
}

class _ErrorStateState extends State<ErrorState> {
  /// The spinner stays at least this long, so a retry is always visible.
  static const _minSpin = Duration(milliseconds: 500);

  /// Without a [ErrorState.failure] there is no new error to wait for.
  static const _blindSpin = Duration(seconds: 1);

  /// Safety net when the retry never answers.
  static const _maxSpin = Duration(seconds: 20);

  bool _retrying = false;
  DateTime? _startedAt;
  Timer? _timer;

  void _retry() {
    if (_retrying) return;
    setState(() {
      _retrying = true;
      _startedAt = DateTime.now();
    });
    _timer?.cancel();
    _timer = Timer(widget.failure == null ? _blindSpin : _maxSpin, _stop);
    widget.onRetry();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (mounted && _retrying) setState(() => _retrying = false);
  }

  @override
  void didUpdateWidget(ErrorState oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A refresh keeps the same failure object; a new one means it answered.
    if (_retrying && !identical(oldWidget.failure, widget.failure)) {
      final elapsed = DateTime.now().difference(_startedAt!);
      _timer?.cancel();
      _timer = elapsed >= _minSpin ? null : Timer(_minSpin - elapsed, _stop);
      if (_timer == null) _retrying = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failure = widget.failure;
    final compact = widget.compact;
    final offline = failure is NetworkFailure || failure is TimeoutFailure;
    final title = offline ? 'Network error'.tr() : 'Something went wrong'.tr();
    // l10n-keys: "The service is temporarily unavailable Please try again"
    final generic = serviceUnavailableKey.tr();
    final message = failure?.message ?? generic;
    final retryLabel = 'Try again'.tr();
    final illustration = offline
        ? EmptyIllustration.network
        : EmptyIllustration.error;
    final retry = compact
        ? Semantics(
            button: true,
            enabled: !_retrying,
            label: retryLabel,
            excludeSemantics: true,
            onTap: _retrying ? null : _retry,
            child: Opacity(
              opacity: _retrying ? 0.5 : 1,
              child: TextButton(
                onPressed: _retrying ? null : _retry,
                child: _retrying
                    ? SizedBox.square(
                        dimension: 16.w,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(retryLabel),
              ),
            ),
          )
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 200.w),
            child: PrimaryButton(
              label: retryLabel,
              onPressed: _retry,
              loading: _retrying,
              size: AppButtonSize.cart,
            ),
          );
    final content = Padding(
      padding: widget.padding ?? EdgeInsets.all(16.w),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compact) ...[
              ExcludeSemantics(
                child: SvgPicture.asset(
                  illustration.assetPath,
                  width: 160.w,
                  theme: SvgTheme(
                    currentColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              SizedBox(height: 12.w),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 6.w),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 280.w),
              child: Text(
                !compact && message == title ? generic : message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
              ),
            ),
            SizedBox(height: compact ? 4.w : 18.w),
            Semantics(container: true, child: retry),
          ],
        ),
      ),
    );

    return Center(
      child: compact
          ? content
          : SingleChildScrollView(primary: false, child: content),
    );
  }
}
