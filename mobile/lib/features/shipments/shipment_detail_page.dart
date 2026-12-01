import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import 'data/shipment_models.dart';
import 'data/shipment_providers.dart';
import 'data/shipments_repository.dart';
import 'widgets/shipment_detail_sections.dart';
import 'widgets/signed_in_gate.dart';

/// Shipping order details (the website's `shipments/[id]`, mobile layout):
/// tracking and address, parcels, summary, and the Payment card with Pay only
/// while the shipment waits for payment.
class ShipmentDetailPage extends StatelessWidget {
  const ShipmentDetailPage({super.key, required this.shipmentId});

  final String shipmentId;

  @override
  Widget build(BuildContext context) => SignedInGate(
    location: ShipmentDetailRoute(id: shipmentId).location,
    placeholder: const _Frame(child: _DetailSkeleton()),
    builder: (session) => _ShipmentDetail(
      key: ValueKey((shipmentId, session)),
      shipmentId: shipmentId,
    ),
  );
}

class _ShipmentDetail extends ConsumerStatefulWidget {
  const _ShipmentDetail({super.key, required this.shipmentId});

  final String shipmentId;

  @override
  ConsumerState<_ShipmentDetail> createState() => _ShipmentDetailState();
}

class _ShipmentDetailState extends ConsumerState<_ShipmentDetail> {
  bool _paying = false;

  Future<void> _pay(ShipmentDetailView shipment) async {
    if (!shipment.payable || _paying) return;
    setState(() => _paying = true);
    try {
      final checkout = await ref
          .read(shipmentsRepositoryProvider)
          .createCheckout(shipment.id);
      if (!mounted) return;
      await ShipmentCheckoutRoute(id: checkout.id).push<void>(context);
      // The checkout may have been paid: read the shipment again.
      if (mounted) ref.invalidate(shipmentDetailProvider(widget.shipmentId));
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        LoginRoute(from: ShipmentDetailRoute(id: widget.shipmentId).location)
            .go(context);
        return;
      }
      ref.read(toasterProvider).error(failure.message);
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(shipmentDetailProvider(widget.shipmentId));
    return _Frame(
      child: detail.when(
        skipLoadingOnRefresh: false,
        loading: () => const _DetailSkeleton(),
        error: (error, _) => _DetailError(
          failure: error is ApiFailure ? error : null,
          onRetry: () =>
              ref.invalidate(shipmentDetailProvider(widget.shipmentId)),
        ),
        data: (shipment) => _DetailBody(
          shipment: shipment,
          paying: _paying,
          onPay: () => unawaited(_pay(shipment)),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({
    required this.shipment,
    required this.paying,
    required this.onPay,
  });

  final ShipmentDetailView shipment;
  final bool paying;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTracking = (shipment.trackingNumber ?? '').isNotEmpty;
    final tracking = hasTracking
        ? ref.watch(shipmentTrackingProvider(shipment.id))
        : null;
    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 36.w),
      children: [
        ShipmentTrackingSection(
          shipment: shipment,
          events: tracking?.value ?? const [],
          eventsLoading: tracking?.isLoading ?? false,
        ),
        if (shipment.parcels.isNotEmpty) ...[
          SizedBox(height: 14.w),
          ShipmentParcelsSection(parcels: shipment.parcels),
        ],
        SizedBox(height: 14.w),
        ShipmentSummarySection(shipment: shipment),
        if (shipment.payable) ...[
          SizedBox(height: 14.w),
          ShipmentPaymentSection(
            shipment: shipment,
            paying: paying,
            onPay: paying ? null : onPay,
          ),
        ],
      ],
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.failure, required this.onRetry});

  final ApiFailure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final missing =
        failure is ServerFailure &&
        (failure! as ServerFailure).statusCode == 404;
    final padding = EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 36.w);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: missing
          ? Padding(
              padding: EdgeInsets.all(16.w),
              child: Text(
                'No data'.tr(),
                style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
              ),
            )
          : ErrorState(failure: failure, onRetry: onRetry),
    );
    return missing
        ? ListView(padding: padding, children: [panel])
        : Padding(padding: padding, child: panel);
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.pageBackground,
    body: Column(
      children: [
        AppHeader(
          title: 'Shipping order details'.tr(),
          onBack: () =>
              popOrGo(context, const ForwardingRoute(tab: '1').location),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card(List<Widget> children) => Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: children,
      ),
    );
    // One "label … value" line of the summary card.
    Widget field(double label, double value) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SkeletonBox(width: label, height: 13, radius: 6),
        SkeletonBox(width: value, height: 13, radius: 6),
      ],
    );
    return Semantics(
      label: 'Loading'.tr(),
      liveRegion: true,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 36.w),
        children: [
          // Tracking number, then the address box.
          card([
            const SkeletonBox(width: 190, height: 14, radius: 7),
            const Divider(height: 1, color: AppColors.divider),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  SkeletonBox(width: 18, height: 18, radius: 9),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      SkeletonBox(width: 150, height: 14, radius: 7),
                      SkeletonBox(width: 120, height: 12, radius: 6),
                      SkeletonBox(width: 170, height: 12, radius: 6),
                      SkeletonBox(width: 110, height: 12, radius: 6),
                    ],
                  ),
                ],
              ),
            ),
          ]),
          SizedBox(height: 14.w),
          // A parcel: number, goods line, weight / dimension, cargo chip.
          card(const [
            SkeletonBox(width: 128, height: 14, radius: 7),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                SkeletonBox(width: 64, height: 64, radius: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    SkeletonBox(width: 180, height: 14, radius: 7),
                    SkeletonBox(width: 120, height: 14, radius: 7),
                    SkeletonBox(width: 70, height: 11, radius: 6),
                  ],
                ),
              ],
            ),
            Row(
              spacing: 40,
              children: [
                SkeletonBox(width: 110, height: 12, radius: 6),
                SkeletonBox(width: 90, height: 12, radius: 6),
              ],
            ),
            SkeletonBox(width: 72, height: 22, radius: 4),
          ]),
          SizedBox(height: 14.w),
          // The summary: label … value lines.
          card([
            field(90, 100),
            field(84, 140),
            field(110, 150),
            field(56, 40),
            field(90, 30),
          ]),
        ],
      ),
    );
  }
}
