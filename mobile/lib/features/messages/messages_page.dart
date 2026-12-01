import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_failure.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/list/refresh_header.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import 'data/notifications.dart';
import 'unread_message_count.dart';
import 'widgets/notification_card.dart';

/// Lists recent notifications and marks them read on the server in the
/// background, keeping the unread indicators from the last fetch.
class MessagesPage extends ConsumerStatefulWidget {
  const MessagesPage({super.key});

  @override
  ConsumerState<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends ConsumerState<MessagesPage> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(notificationsProvider, (_, next) {
      if (next case AsyncData(:final value, isLoading: false)) {
        unawaited(
          ref.read(notificationsProvider.notifier).markAllReadOnServer(value),
        );
      }
    }, fireImmediately: true);
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(notificationsProvider)
      ..invalidate(unreadMessageCountProvider);
    try {
      await ref.read(notificationsProvider.future);
    } on ApiFailure catch (failure) {
      if (mounted) ref.read(toasterProvider).error(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final notifications = ref.watch(notificationsProvider);
    final items = notifications.value;
    final error = notifications.error;
    final showError = items == null && !notifications.isLoading;
    final panelDecoration = BoxDecoration(
      color: AppColors.background,
      border: Border.all(color: AppColors.divider),
      borderRadius: BorderRadius.circular(8),
    );
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(title: 'Messages'.tr()),
          Expanded(
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                CupertinoSliverRefreshControl(
                  onRefresh: _refresh,
                  refreshTriggerPullDistance: 80,
                  refreshIndicatorExtent: refreshHeaderExtent,
                  builder: buildRefreshHeader,
                ),
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    12.w,
                    12.w,
                    12.w,
                    28.w,
                  ),
                  sliver: showError
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: DecoratedBox(
                            decoration: panelDecoration,
                            child: ErrorState(
                              failure: error is ApiFailure ? error : null,
                              onRetry: () =>
                                  ref.invalidate(notificationsProvider),
                            ),
                          ),
                        )
                      : SliverToBoxAdapter(
                          child: DecoratedBox(
                            decoration: panelDecoration,
                            child: Padding(
                              padding: EdgeInsets.all(16.w),
                              child: items != null
                                  ? _List(items: items)
                                  : const NotificationsSkeleton(),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.items});

  final List<AppNotification> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
        illustration: EmptyIllustration.messages,
        caption: 'No messages yet'.tr(),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: 12.w),
          NotificationCard(key: ValueKey(items[i].id), notification: items[i]),
        ],
      ],
    );
  }
}
