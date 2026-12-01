import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/api.dart';
import '../../shared/list/paged_list_view.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../me/data/me_entries.dart' show formatBadgeCount;
import '../me/data/me_summary.dart';
import 'data/forwarding_models.dart';
import 'data/forwarding_repository.dart';
import 'widgets/forwarding_controls.dart';
import 'widgets/forwarding_skeletons.dart';
import 'widgets/parcel_card.dart';
import 'widgets/shipment_card.dart';
import 'widgets/tracking_sheet.dart';

/// Me -> Forwarding: the website's Warehouse page (received parcels to
/// combine) and Parcel page (shipments by status) as tabs of one page. [tab]
/// is `warehouse` (default), `all` or the website's shipments `status` `1`…`5`.
class ForwardingPage extends ConsumerStatefulWidget {
  const ForwardingPage({super.key, this.tab});

  final String? tab;

  @override
  ConsumerState<ForwardingPage> createState() => _ForwardingPageState();
}

class _ForwardingPageState extends ConsumerState<ForwardingPage> {
  late ForwardingTab _tab = ForwardingTab.fromParam(widget.tab);
  final _selected = <String>{};
  String? _payingId;
  final _tabKeys = {for (final tab in ForwardingTab.values) tab: GlobalKey()};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealTab());
  }

  @override
  void didUpdateWidget(ForwardingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tab != oldWidget.tab) {
      _tab = ForwardingTab.fromParam(widget.tab);
    }
  }

  void _revealTab() {
    final context = _tabKeys[_tab]?.currentContext;
    if (context != null) {
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignment: 0.5,
          duration: Duration.zero,
        ),
      );
    }
  }

  void _selectTab(ForwardingTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealTab());
  }

  /// Back from a page that may have changed the parcels or shipments: read
  /// the list and the Me counts again.
  Future<void> _refresh() async {
    ref.invalidate(meNavCountsProvider);
    try {
      await ref.read(forwardingListProvider(_tab).notifier).refresh();
    } on ApiFailure catch (failure) {
      if (mounted) ref.read(toasterProvider).error(failure.message);
    }
  }

  Future<void> _afterReturn() async {
    if (!mounted || ref.read(sessionProvider) is! SignedIn) return;
    await _refresh();
  }

  Future<void> _openParcel(Package parcel) async {
    await WarehouseParcelRoute(id: parcel.id).push<void>(context);
    await _afterReturn();
  }

  Future<void> _openShipment(Shipment$Response shipment) async {
    await ShipmentDetailRoute(id: shipment.id).push<void>(context);
    await _afterReturn();
  }

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  Future<void> _submit(List<Package> selected) async {
    if (selected.isEmpty) {
      ref.read(toasterProvider).info('Please select at least one parcel'.tr());
      return;
    }
    await NewShipmentRoute(ids: selected.map((parcel) => parcel.id).join(','))
        .push<void>(context);
    await _afterReturn();
  }

  /// Pay: a checkout is created for the shipment, then the Pay page opens on
  /// it (as the website does).
  Future<void> _pay(Shipment$Response shipment) async {
    if (_payingId != null) return;
    setState(() => _payingId = shipment.id);
    final String checkoutId;
    try {
      checkoutId = await ref
          .read(forwardingRepositoryProvider)
          .createCheckout(shipment.id);
    } on ApiFailure catch (failure) {
      if (mounted) {
        ref.read(toasterProvider).error(failure.message);
        setState(() => _payingId = null);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _payingId = null);
    await ShipmentCheckoutRoute(id: checkoutId).push<void>(context);
    await _afterReturn();
  }

  void _track(Shipment$Response shipment) => unawaited(
    showAppBottomSheet<void>(
      context,
      builder: (_) => ForwardingTrackingSheet(
        shipmentId: shipment.id,
        trackingNumber: shipment.trackingNumber ?? '',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final signedIn = ref.watch(sessionProvider) is SignedIn;
    final tab = _tab;
    final paging = signedIn ? ref.watch(forwardingListProvider(tab)) : null;
    final loaded = paging?.items ?? const <ForwardingItem>[];
    final parcels = [
      for (final item in loaded)
        if (item is ParcelItem) item.parcel,
    ];
    final eligible = [
      for (final parcel in parcels)
        if (parcel.eligible) parcel,
    ];
    final selected = [
      for (final parcel in eligible)
        if (_selected.contains(parcel.id)) parcel,
    ];
    // The bar is on the Warehouse tab once the first page loaded with
    // parcels: not while loading, after a failure (the website: `!loading &&
    // !error`) or for an empty warehouse, where there is nothing to submit.
    final showBar =
        tab.isWarehouse &&
        paging != null &&
        paging.pages.isNotEmpty &&
        paging.error == null &&
        parcels.isNotEmpty;
    // Received parcels and unpaid shipments from `/api/nav` (also Me's
    // badges); nothing until it answers, nothing on a failure.
    final nav = ref.watch(meNavCountsProvider);
    final counts = nav.hasError ? null : nav.value;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Forwarding'.tr(),
            showDivider: false,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const MeRoute().go(context);
              }
            },
          ),
          _TabStrip(
            selected: tab,
            keys: _tabKeys,
            counts: counts,
            onSelect: _selectTab,
          ),
          if (paging != null)
            Expanded(
              child: PagedListView<ForwardingItem>(
                key: ValueKey(tab),
                state: paging,
                fetchNextPage: () => unawaited(
                  ref
                      .read(forwardingListProvider(tab).notifier)
                      .fetchNextPage(),
                ),
                onRefresh: _refresh,
                padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 24.w),
                separatorBuilder: (_, _) =>
                    SizedBox(height: (tab.isWarehouse ? 10 : 14).w),
                shrinkWrapFirstPageIndicators: true,
                firstLoadBuilder: (_) => tab.isWarehouse
                    ? const WarehouseSkeleton()
                    : const ShipmentsSkeleton(),
                emptyBuilder: (_) => tab.isWarehouse
                    ? const _WarehouseEmpty()
                    : EmptyState(
                        illustration: EmptyIllustration.shipments,
                        caption: 'No shipments'.tr(),
                      ),
                itemBuilder: (context, item, _) => switch (item) {
                  ParcelItem(:final parcel) => ParcelCard(
                    key: ValueKey(parcel.id),
                    parcel: parcel,
                    selected: _selected.contains(parcel.id),
                    onToggle: () => _toggle(parcel.id),
                    onOpen: () => unawaited(_openParcel(parcel)),
                  ),
                  ShipmentItem(:final shipment) => ShipmentCard(
                    key: ValueKey(shipment.id),
                    shipment: shipment,
                    paying: _payingId == shipment.id,
                    payDisabled: _payingId != null,
                    onOpen: () => unawaited(_openShipment(shipment)),
                    onTrack: () => _track(shipment),
                    onPay: () => unawaited(_pay(shipment)),
                  ),
                },
              ),
            )
          else
            const Spacer(),
          if (showBar)
            _SelectionBar(
              eligibleCount: eligible.length,
              selected: selected,
              onToggleAll: () => setState(() {
                final all =
                    eligible.isNotEmpty && selected.length == eligible.length;
                _selected
                  ..removeWhere((id) => eligible.any((p) => p.id == id))
                  ..addAll(all ? const [] : eligible.map((p) => p.id));
              }),
              onSubmit: () => unawaited(_submit(selected)),
            ),
        ],
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip({
    required this.selected,
    required this.keys,
    required this.counts,
    required this.onSelect,
  });

  final ForwardingTab selected;
  final Map<ForwardingTab, GlobalKey> keys;
  final ({int warehouseParcels, int unpaidShipments})? counts;
  final ValueChanged<ForwardingTab> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(bottom: BorderSide(color: AppColors.borderHairline)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Row(
        children: [
          for (final tab in ForwardingTab.values)
            Padding(
              key: keys[tab],
              padding: EdgeInsetsDirectional.only(
                start: tab == ForwardingTab.processing ? 10.w : 0,
              ),
              child: _Tab(
                key: ValueKey('forwarding-tab-${tab.param}'),
                tab: tab,
                selected: tab == selected,
                count: switch (tab) {
                  ForwardingTab.warehouse => counts?.warehouseParcels,
                  ForwardingTab.pendingPayment => counts?.unpaidShipments,
                  _ => null,
                },
                onTap: () => onSelect(tab),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A Forwarding tab. [count]: Warehouse shows its received parcels as a
/// grey pill (information); Pending payment its unpaid shipments as a red
/// dot (action needed), like Pending Payment on Purchase Orders.
class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.tab,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final ForwardingTab tab;
  final bool selected;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = this.count ?? 0;
    final label = Text(
      tab.label,
      maxLines: 1,
      style: TextStyle(
        fontSize: 13.5.sp,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? AppColors.primary : AppColors.muted,
      ),
    );
    final Widget content;
    if (count <= 0) {
      content = label;
    } else if (tab == ForwardingTab.pendingPayment) {
      content = Stack(
        clipBehavior: Clip.none,
        children: [
          label,
          PositionedDirectional(
            top: -9,
            end: -14,
            child: _CountDot(label: formatBadgeCount(count)),
          ),
        ],
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5.w,
        children: [
          label,
          _CountPill(label: formatBadgeCount(count)),
        ],
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: 46,
              padding: EdgeInsets.symmetric(horizontal: 13.w),
              alignment: Alignment.center,
              child: content,
            ),
            Container(
              width: 22,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountDot extends StatelessWidget {
  const _CountDot({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
    padding: const EdgeInsets.symmetric(horizontal: 4),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFEF4444),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 10.5.sp,
        height: 1,
        fontWeight: FontWeight.w600,
        color: AppColors.onPrimary,
      ),
      textDirection: TextDirection.ltr,
    ),
  );
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 18),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.borderHairline,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.muted,
      ),
      textDirection: TextDirection.ltr,
    ),
  );
}

/// The Warehouse tab with no parcels.
class _WarehouseEmpty extends StatelessWidget {
  const _WarehouseEmpty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(8.w, 56.w, 8.w, 0),
    child: Column(
      children: [
        ExcludeSemantics(
          child: SvgPicture.asset(
            EmptyIllustration.warehouse.assetPath,
            width: 176.w,
            theme: SvgTheme(
              currentColor: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        SizedBox(height: 14.w),
        Text(
          'No parcels'.tr(),
          style: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
        ),
        SizedBox(height: 12.w),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 300.w),
          child: Text(
            'After the order is placed successfully, the seller will send the items to the warehouse. Once the warehouse receives the items, you can view and manage them on this page.'
                .tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.sp,
              height: 1.6,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    ),
  );
}

/// ALL, the total weight and `submit(n)` under the Warehouse list.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.eligibleCount,
    required this.selected,
    required this.onToggleAll,
    required this.onSubmit,
  });

  final int eligibleCount;
  final List<Package> selected;
  final VoidCallback onToggleAll;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final all = eligibleCount > 0 && selected.length == eligibleCount;
    // Server weights, summed for display only (as the website does).
    final grams = selected.fold<int>(
      0,
      (sum, parcel) => sum + (parcel.weightGrams ?? 0),
    );
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        16.w,
        10,
        16.w,
        10 + (bottom > 18 ? bottom : 18),
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.borderHairline)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        spacing: 10.w,
        children: [
          Opacity(
            opacity: eligibleCount > 0 ? 1 : 0.4,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: eligibleCount > 0 ? onToggleAll : null,
              child: SizedBox(
                height: 44,
                child: Row(
                  spacing: 4.w,
                  children: [
                    RoundCheck(
                      selected: all,
                      enabled: eligibleCount > 0,
                      onTap: onToggleAll,
                      label: 'ALL'.tr(),
                    ),
                    Text(
                      'ALL'.tr(),
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: AppColors.captionStrong,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${'Total weight:'.tr()} ',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: AppColors.textSecondary,
                ),
                children: [
                  TextSpan(
                    text: formatKg(grams),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.orange,
                    ),
                  ),
                  const TextSpan(
                    text: ' KG',
                    style: TextStyle(color: AppColors.orange),
                  ),
                ],
              ),
              textAlign: TextAlign.end,
              textDirection: TextDirection.ltr,
            ),
          ),
          Semantics(
            button: true,
            label: 'submit({count})'.tr(
              namedArgs: {'count': '${selected.length}'},
            ),
            excludeSemantics: true,
            onTap: onSubmit,
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onSubmit,
                child: Container(
                  height: 44,
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  alignment: Alignment.center,
                  child: Text(
                    'submit({count})'.tr(
                      namedArgs: {'count': '${selected.length}'},
                    ),
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
