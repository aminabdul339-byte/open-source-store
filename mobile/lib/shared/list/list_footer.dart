import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../widgets/app_button_size.dart';
import '../widgets/app_spinner.dart';
import '../widgets/secondary_button.dart';

enum _FooterKind { loading, end, error }

/// Bottom-of-list indicator: "Loading more…" spinner, the "No more" rule, or
/// an inline retry after a failed next page.
class ListFooter extends StatelessWidget {
  const ListFooter.loading({super.key})
    : _kind = _FooterKind.loading,
      onRetry = null,
      failure = null,
      endLabel = null;

  const ListFooter.end({super.key, this.endLabel})
    : _kind = _FooterKind.end,
      onRetry = null,
      failure = null;

  const ListFooter.error({super.key, required this.onRetry, this.failure})
    : _kind = _FooterKind.error,
      endLabel = null;

  final _FooterKind _kind;
  final VoidCallback? onRetry;
  final ApiFailure? failure;

  /// Text of the end line, already translated; defaults to "No more".
  /// Canvas variants: "No more data", "No more products".
  final String? endLabel;

  @override
  Widget build(BuildContext context) {
    return switch (_kind) {
      _FooterKind.loading => _Loading(),
      _FooterKind.end => _End(label: endLabel ?? 'No more'.tr()),
      _FooterKind.error => _Retry(onRetry: onRetry!, failure: failure),
    };
  }
}

class _Loading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 22.w),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppSpinner(),
            SizedBox(width: 8.w),
            Text(
              'Loading more…'.tr(),
              style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _End extends StatelessWidget {
  const _End({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    const rule = Expanded(
      child: SizedBox(
        height: 1,
        child: ColoredBox(color: AppColors.ruleSubtle),
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 22.w),
      child: Row(
        children: [
          rule,
          SizedBox(width: 10.w),
          Text(
            label,
            style: TextStyle(fontSize: 12.sp, color: AppColors.subtle),
          ),
          SizedBox(width: 10.w),
          rule,
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry, this.failure});

  final VoidCallback onRetry;
  final ApiFailure? failure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (failure != null) ...[
            Text(
              failure!.message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
            ),
            SizedBox(height: 8.w),
          ],
          SecondaryButton(
            label: 'Try again'.tr(),
            onPressed: onRetry,
            size: AppButtonSize.small,
            expand: false,
          ),
        ],
      ),
    );
  }
}
