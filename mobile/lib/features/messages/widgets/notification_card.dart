import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/notifications.dart';

/// `Nov 25, 2026, 9:12 AM` in the device time zone: the site's
/// `dateStyle: "medium", timeStyle: "short"` in [locale].
String formatNotificationTime(DateTime time, String locale) {
  final local = time.toLocal();
  try {
    return locale == 'en'
        ? DateFormat('MMM d, y, h:mm a', 'en').format(local)
        : DateFormat.yMMMd(locale).add_jm().format(local);
  } on Object {
    // A locale without date data.
    return DateFormat('MMM d, y, h:mm a', 'en').format(local);
  }
}

/// Displays a notification's unread state, title, body and time.
class NotificationCard extends StatelessWidget {
  const NotificationCard({super.key, required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _NotificationCardLayout(
      title: Row(
        children: [
          if (!notification.read) ...[
            Semantics(
              label: 'Unread'.tr(),
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SizedBox(width: 8.w),
          ],
          Expanded(
            child: Text(
              notification.title,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
      body: Text(
        notification.body,
        style: TextStyle(
          fontSize: 14.sp,
          height: 1.5,
          color: AppColors.textMuted,
        ),
      ),
      time: Text(
        formatNotificationTime(notification.createdAt, locale),
        style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
      ),
    );
  }
}

/// Five notification card placeholders with title, body and time bars.
class NotificationsSkeleton extends StatelessWidget {
  const NotificationsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 5; i++) ...[
        if (i > 0) SizedBox(height: 12.w),
        _NotificationCardLayout(
          title: FractionallySizedBox(
            widthFactor: 0.6,
            child: SkeletonBox(height: 14.sp),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8.w,
            children: const [
              FractionallySizedBox(
                widthFactor: 1,
                child: SkeletonBox(height: 12),
              ),
              FractionallySizedBox(
                widthFactor: 0.66,
                child: SkeletonBox(height: 12),
              ),
            ],
          ),
          time: const FractionallySizedBox(
            widthFactor: 0.4,
            child: SkeletonBox(height: 12),
          ),
        ),
      ],
    ],
  );
}

class _NotificationCardLayout extends StatelessWidget {
  const _NotificationCardLayout({
    required this.title,
    required this.body,
    required this.time,
  });

  final Widget title;
  final Widget body;
  final Widget time;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.divider),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: EdgeInsets.all(16.w),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8.w,
          children: [title, body, time],
        ),
      ),
    ),
  );
}
