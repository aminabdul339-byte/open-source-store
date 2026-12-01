import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/currency/money.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/external_actions.dart';
import '../../core/ui/toaster.dart';
import '../../gen/api.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../../shared/widgets/tracking_timeline_event.dart';
import 'data/forwarding_models.dart';
import 'data/forwarding_repository.dart';
import 'widgets/forwarding_controls.dart';
import 'widgets/forwarding_photo.dart';

const _cardRadius = 14.0;
const _outline = Color(0xFFD9DCE1);

/// What the confirm dialog did, so the page knows what to do next.
enum _Outcome { stay, close, leave }

/// The site's `warehouse/[id]` parcel details: the parcel, Storage Service,
/// photos, exceptions with their actions, value-added services and tracking.
/// On the website it is reached from notifications; here a Warehouse card
/// opens it too (app-only).
class WarehouseParcelPage extends ConsumerStatefulWidget {
  const WarehouseParcelPage({super.key, required this.packageId});

  final String packageId;

  @override
  ConsumerState<WarehouseParcelPage> createState() =>
      _WarehouseParcelPageState();
}

class _WarehouseParcelPageState extends ConsumerState<WarehouseParcelPage> {
  ExceptionSupport? _support;

  void _reload() => ref.invalidate(warehouseParcelProvider(widget.packageId));

  /// Asks for confirmation of [code] (an exception action, or `delete`).
  Future<void> _ask(Package parcel, String code, String label) async {
    final outcome = await showDialog<_Outcome>(
      context: context,
      barrierColor: AppColors.scrimDialog,
      builder: (_) => _ConfirmDialog(
        title: label,
        subtitle: parcel.publicId,
        onConfirm: () => _run(parcel, code),
      ),
    );
    if (outcome == _Outcome.leave && mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        const ForwardingRoute().go(context);
      }
    }
  }

  Future<_Outcome> _run(Package parcel, String code) async {
    final toaster = ref.read(toasterProvider);
    final repository = ref.read(forwardingRepositoryProvider);
    final isDelete = code == 'delete';
    try {
      if (isDelete) {
        await repository.deletePending(parcel.id);
        toaster.success('Deleted successfully'.tr());
        return _Outcome.leave;
      }
      final result = await repository.resolveException(parcel.id, code);
      if (result is ExceptionSupport) {
        if (mounted) setState(() => _support = result);
      } else {
        toaster.success('Submitted successfully'.tr());
        if (mounted) _reload();
      }
      return _Outcome.close;
    } on Object catch (error) {
      toaster.error(mapApiError(error).message);
      if (isDelete) {
        if (mounted) _reload();
        return _Outcome.close;
      }
      return _Outcome.stay;
    }
  }

  Future<void> _mailSupport(ExceptionSupport support) async {
    final url = Uri(
      scheme: 'mailto',
      path: support.email,
      query: 'body=${Uri.encodeComponent(support.context)}',
    );
    try {
      if (await ref.read(externalUrlOpenerProvider)(url)) return;
    } on Exception {
      // A missing mail app and a launch failure have the same result.
    }
    if (mounted) ref.read(toasterProvider).error('Something went wrong'.tr());
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final detail = ref.watch(warehouseParcelProvider(widget.packageId));
    final parcel = detail.value;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Parcel details'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const ForwardingRoute().go(context);
              }
            },
          ),
          Expanded(
            child: parcel != null
                ? _Content(
                    parcel: parcel,
                    support: _support,
                    onAsk: (code, label) =>
                        unawaited(_ask(parcel, code, label)),
                    onMail: (support) => unawaited(_mailSupport(support)),
                  )
                : detail.hasError
                ? _Failure(error: detail.error!, onRetry: _reload)
                : const _DetailSkeleton(),
          ),
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = mapApiError(error);
    final notFound = failure is ServerFailure && failure.statusCode == 404;
    if (notFound) {
      return Padding(
        padding: EdgeInsets.all(16.w),
        child: Text(
          'Page not found'.tr(),
          style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
        ),
      );
    }
    return ErrorState(failure: failure, onRetry: onRetry);
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading more…'.tr(),
    child: Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 14.w, 16.w, 0),
      child: Column(
        spacing: 12.w,
        children: [
          _Section(
            gap: 12,
            children: const [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 200, height: 16, radius: 8),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 130, height: 12, radius: 6),
              ),
              SkeletonBox(height: 12, radius: 6),
              SkeletonBox(height: 12, radius: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 200, height: 12, radius: 6),
              ),
            ],
          ),
          _Section(
            gap: 12,
            children: const [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 120, height: 14, radius: 7),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonBox(width: 240, height: 12, radius: 6),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.children, this.title, this.gap = 10});

  final String? title;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(_cardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap.w,
      children: [
        if (title != null)
          Text(
            title!,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ...children,
      ],
    ),
  );
}

class _Content extends ConsumerWidget {
  const _Content({
    required this.parcel,
    required this.support,
    required this.onAsk,
    required this.onMail,
  });

  final Package parcel;
  final ExceptionSupport? support;
  final void Function(String code, String label) onAsk;
  final ValueChanged<ExceptionSupport> onMail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settlement = ref
        .watch(exchangeRatesProvider)
        .value
        ?.settlementCurrency;
    final photos = photoUrls(parcel.photos);
    final exception = parcel.exception;
    final timeline = parcel.timeline ?? const <PackageTimelineItem>[];
    final days = parcel.freeStorageRemainingDays;
    final fields = _fields(parcel);
    final reason = parcel.ineligibleReason;
    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 14.w, 16.w, 36.w),
      children: [
        Column(
          spacing: 12.w,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Section(
              gap: 14,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10.w,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            parcel.productName?.isNotEmpty == true
                                ? parcel.productName!
                                : parcel.publicId,
                            style: TextStyle(
                              fontSize: 15.sp,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          SizedBox(height: 3.w),
                          LtrText(
                            parcel.publicId,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusPill(status: parcel.displayStatus),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12.w,
                  children: [
                    for (final (label, value) in fields)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2.w,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.muted,
                            ),
                          ),
                          Text(
                            value,
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                Text(
                  formatDetailTime(parcel.receivedAt ?? parcel.createdAt),
                  style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
                  textDirection: TextDirection.ltr,
                ),
                if (parcel.packageStatus == 'PENDING')
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _PillButton(
                      label: 'Delete'.tr(),
                      filled: false,
                      onTap: () => onAsk('delete', 'Confirm deletion'.tr()),
                    ),
                  ),
                if (reason != null && reason.isNotEmpty)
                  Text(
                    reason,
                    style: TextStyle(
                      fontSize: 12.sp,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            _Section(
              title: 'Storage Service'.tr(),
              children: [
                if (days != null)
                  Text(
                    '{days} days of free storage remaining'.tr(
                      namedArgs: {'days': '$days'},
                    ),
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: parcel.storageWarning
                          ? const Color(0xFFB91C1C)
                          : AppColors.ink,
                    ),
                  ),
                if (settlement != null && parcel.storageFeeFen > 0)
                  Text.rich(
                    TextSpan(
                      text: '${'Storage fee'.tr()} ',
                      children: [
                        TextSpan(
                          text:
                              '$settlement ${formatMinor(parcel.storageFeeFen)}',
                        ),
                      ],
                    ),
                    style: TextStyle(fontSize: 13.sp, color: AppColors.ink),
                  ),
                if (days == null)
                  Text(
                    'Pending Storage'.tr(),
                    style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
                  ),
              ],
            ),
            _Section(
              title: 'Parcel Photo'.tr(),
              children: [
                if (photos.isEmpty)
                  Text(
                    'No photos'.tr(),
                    style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
                  )
                else
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.w,
                    children: [
                      for (var i = 0; i < photos.length; i++)
                        ForwardingPhoto(
                          url: photos[i],
                          side: 64.w,
                          radius: 6,
                          onTap: () =>
                              previewForwardingPhotos(context, ref, photos, i),
                        ),
                    ],
                  ),
              ],
            ),
            if (exception != null)
              _Section(
                title: 'Exceptions'.tr(),
                children: [
                  Text(
                    exception.description,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    exception.message,
                    style: TextStyle(
                      fontSize: 12.sp,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.w,
                    children: [
                      for (final action in exception.actions)
                        _OutlineChip(
                          label: action.label,
                          onTap: () => onAsk(action.code, action.label),
                        ),
                    ],
                  ),
                  if (support != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Semantics(
                        link: true,
                        child: GestureDetector(
                          onTap: () => onMail(support!),
                          child: Text(
                            support!.email,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              color: AppColors.ink,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            if (parcel.vasRequests.isNotEmpty)
              _Section(
                title: 'Parcel Value-Added Services'.tr(),
                children: [
                  for (final service in parcel.vasRequests)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3.w,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: service.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            children: [
                              TextSpan(
                                text: ' · ${service.status}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: AppColors.ink,
                          ),
                        ),
                        if (service.note != null && service.note!.isNotEmpty)
                          Text(
                            service.note!,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            if (timeline.isNotEmpty)
              _Section(
                title: 'Tracking'.tr(),
                gap: 12,
                children: [_Timeline(events: timeline)],
              ),
          ],
        ),
      ],
    );
  }

  /// The labelled fields the website lists (an empty value is left out; a
  /// missing weight or size is a dash).
  List<(String, String)> _fields(Package parcel) {
    final value = parcel.declaredValueFen;
    return [
      if (parcel.domesticTrackingNumber.isNotEmpty)
        ('Tracking Number'.tr(), parcel.domesticTrackingNumber),
      if (parcel.courier.isNotEmpty) ('Courier'.tr(), parcel.courier),
      if (parcel.quantity != null) ('Quantity'.tr(), '${parcel.quantity}'),
      if (parcel.sellerPlatform?.isNotEmpty == true)
        ('Platform'.tr(), parcel.sellerPlatform!),
      ('Weight (kg)'.tr(), formatWeightLong(parcel.weightGrams)),
      (
        'Dimensions (cm)'.tr(),
        formatDimensionsLong(parcel.lengthMm, parcel.widthMm, parcel.heightMm),
      ),
      if (parcel.cargoAttributes.isNotEmpty)
        ('Attributes'.tr(), parcel.cargoAttributes.join(', ')),
      if (value != null)
        (
          'Parcel Value'.tr(),
          '${parcel.declaredCurrency} ${formatMinor(value)}',
        ),
      if (parcel.notes?.isNotEmpty == true) ('Notes'.tr(), parcel.notes!),
    ];
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final DisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status.tone.toJson()) {
      'success' => (const Color(0xFFF0FDF4), const Color(0xFF166534)),
      'warning' => (const Color(0xFFFFFBEB), const Color(0xFF92400E)),
      'danger' => (const Color(0xFFFEF2F2), const Color(0xFF991B1B)),
      'info' => (const Color(0xFFEFF6FF), const Color(0xFF1E40AF)),
      _ => (const Color(0xFFF3F4F6), AppColors.muted),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.w),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: filled ? AppColors.primary : AppColors.background,
      shape: StadiumBorder(
        side: filled ? BorderSide.none : const BorderSide(color: _outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
              color: filled ? AppColors.onPrimary : AppColors.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

class _OutlineChip extends StatelessWidget {
  const _OutlineChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: AppColors.background,
      shape: const StadiumBorder(side: BorderSide(color: _outline)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 34,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});

  final List<PackageTimelineItem> events;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, event) in events.indexed)
          Stack(
            clipBehavior: Clip.none,
            children: [
              if (i < events.length - 1)
                const PositionedDirectional(
                  start: TrackingTimelineEvent.connectorStart,
                  top: TrackingTimelineEvent.nodeCenter,
                  // Extend to the centre of the next row's marker.
                  bottom: -TrackingTimelineEvent.nodeCenter,
                  child: SizedBox(
                    width: 2,
                    child: ColoredBox(color: AppColors.divider),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: i < events.length - 1 ? 24.w : 0,
                ),
                child: TrackingTimelineEvent(
                  latest: i == 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        event.title,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: i == 0
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: i == 0 ? AppColors.primary : AppColors.ink,
                        ),
                      ),
                      if (event.detail.isNotEmpty)
                        Text(
                          event.detail,
                          style: TextStyle(
                            fontSize: 12.sp,
                            height: 1.45,
                            color: AppColors.muted,
                          ),
                        ),
                      Text(
                        formatDetailTime(event.at),
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColors.muted,
                        ),
                        textDirection: TextDirection.ltr,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

/// The canvas confirm dialog: the action as the title, the parcel number
/// under it, Cancel and Confirm. It stays open (Confirm spinning) while the
/// request runs.
class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.title,
    required this.subtitle,
    required this.onConfirm,
  });

  final String title;
  final String subtitle;
  final Future<_Outcome> Function() onConfirm;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  bool _pending = false;

  Future<void> _confirm() async {
    if (_pending) return;
    setState(() => _pending = true);
    final outcome = await widget.onConfirm();
    if (!mounted) return;
    if (outcome == _Outcome.stay) {
      setState(() => _pending = false);
    } else {
      Navigator.of(context).pop(outcome);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_pending,
    child: Dialog(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 320.w),
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: true,
          label: widget.title,
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 6.w),
                LtrText(
                  widget.subtitle,
                  style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
                ),
                SizedBox(height: 16.w),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 10.w,
                  children: [
                    _DialogButton(
                      label: 'Cancel'.tr(),
                      filled: false,
                      onTap: _pending
                          ? null
                          : () => Navigator.of(context).pop(_Outcome.close),
                    ),
                    _DialogButton(
                      label: 'Confirm'.tr(),
                      filled: true,
                      loading: _pending,
                      onTap: _confirm,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final bool filled;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: Material(
        color: filled
            ? (enabled ? AppColors.primary : AppColors.primaryDisabled)
            : AppColors.background,
        shape: StadiumBorder(
          side: filled ? BorderSide.none : const BorderSide(color: _outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Container(
            height: 38,
            padding: EdgeInsets.symmetric(horizontal: filled ? 20.w : 18.w),
            alignment: Alignment.center,
            child: loading
                ? SizedBox.square(
                    dimension: 16.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: filled ? AppColors.onPrimary : AppColors.primary,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
                      color: filled ? AppColors.onPrimary : AppColors.ink,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
