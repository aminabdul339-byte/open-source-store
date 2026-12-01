import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../shared/list/paged_list_view.dart';
import '../../shared/widgets/app_header.dart';
import '../me/data/me_entries.dart';
import '../me/data/me_summary.dart';
import 'data/purchase_order_models.dart';
import 'data/purchase_order_status.dart';
import 'data/purchase_orders.dart';
import 'widgets/purchase_order_card.dart';
import 'widgets/purchase_order_icons.dart';

/// Me -> Purchase Orders (member-center/purchase-orders): order-number
/// search, the status tabs and, on ALL, the Filter list.
class PurchaseOrdersPage extends ConsumerStatefulWidget {
  const PurchaseOrdersPage({super.key, this.status});

  /// The `status` query: one of the tabs, or a Filter status on ALL.
  final String? status;

  @override
  ConsumerState<PurchaseOrdersPage> createState() => _PurchaseOrdersPageState();
}

class _PurchaseOrdersPageState extends ConsumerState<PurchaseOrdersPage> {
  late PurchaseOrderTab _tab;
  String _filter = '';
  String _keyword = '';
  bool _filterOpen = false;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _apply(widget.status);
  }

  @override
  void didUpdateWidget(PurchaseOrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status != oldWidget.status) _apply(widget.status);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply(String? status) {
    _tab = PurchaseOrderTab.fromStatus(status);
    _filter =
        _tab == PurchaseOrderTab.all && isPurchaseOrderFilter(status ?? '')
        ? status!
        : '';
    _filterOpen = false;
  }

  PurchaseOrderQuery get _query => PurchaseOrderQuery(
    status: _tab == PurchaseOrderTab.all ? _filter : _tab.status,
    keyword: _keyword,
  );

  void _selectTab(PurchaseOrderTab tab) => setState(() {
    _tab = tab;
    _filter = '';
    _filterOpen = false;
  });

  void _submitSearch() => setState(() {
    _keyword = _search.text.trim();
    _filterOpen = false;
  });

  void _selectFilter(String status) => setState(() {
    _filter = status;
    _filterOpen = false;
  });

  Future<void> _refresh(PurchaseOrders notifier) async {
    ref.invalidate(mePurchaseOrderCountsProvider);
    try {
      await notifier.refresh();
    } on ApiFailure catch (failure) {
      if (mounted) ref.read(toasterProvider).error(failure.message);
    }
  }

  void _openDetail(PurchaseOrder order) =>
      unawaited(PurchaseOrderDetailRoute(id: order.id).push<void>(context));

  Future<void> _pay(PurchaseOrder order) async {
    await PurchasePaymentRoute(orderId: order.id).push<void>(context);
    // Back from the cashier (an unpaid order, or one paid in the meantime):
    // read the list and the counts again.
    if (!mounted || ref.read(sessionProvider) is! SignedIn) return;
    ref.invalidate(mePurchaseOrderCountsProvider);
    await _refresh(ref.read(purchaseOrdersProvider(_query).notifier));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final signedIn = ref.watch(sessionProvider) is SignedIn;
    final query = _query;
    final paging = signedIn ? ref.watch(purchaseOrdersProvider(query)) : null;
    final counts = signedIn
        ? ref.watch(mePurchaseOrderCountsProvider).value
        : null;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Purchase Order'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const MeRoute().go(context);
              }
            },
          ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    ColoredBox(
                      color: AppColors.background,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SearchRow(
                            controller: _search,
                            onSubmit: _submitSearch,
                            showFilter: _tab == PurchaseOrderTab.all,
                            filterActive: _filterOpen,
                            onFilter: () =>
                                setState(() => _filterOpen = !_filterOpen),
                          ),
                          _TabBar(
                            selected: _tab,
                            counts: counts,
                            onSelect: _selectTab,
                          ),
                        ],
                      ),
                    ),
                    if (paging != null)
                      Expanded(
                        child: PagedListView<PurchaseOrder>(
                          key: ValueKey(query),
                          state: paging,
                          fetchNextPage: () => unawaited(
                            ref
                                .read(purchaseOrdersProvider(query).notifier)
                                .fetchNextPage(),
                          ),
                          onRefresh: () => _refresh(
                            ref.read(purchaseOrdersProvider(query).notifier),
                          ),
                          padding: EdgeInsetsDirectional.fromSTEB(
                            16.w,
                            12.w,
                            16.w,
                            24.w,
                          ),
                          separatorBuilder: (_, _) => SizedBox(height: 12.w),
                          shrinkWrapFirstPageIndicators: true,
                          firstLoadBuilder: (_) =>
                              const PurchaseOrdersSkeleton(),
                          emptyCaption: 'No purchase orders'.tr(),
                          itemBuilder: (context, order, _) => PurchaseOrderCard(
                            order: order,
                            onDetails: () => _openDetail(order),
                            onPay: () => unawaited(_pay(order)),
                          ),
                        ),
                      ),
                  ],
                ),
                if (_filterOpen && _tab == PurchaseOrderTab.all)
                  _FilterPanel(
                    selected: _filter,
                    onSelect: _selectFilter,
                    onDismiss: () => setState(() => _filterOpen = false),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.controller,
    required this.onSubmit,
    required this.showFilter,
    required this.filterActive,
    required this.onFilter,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final bool showFilter;
  final bool filterActive;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(8.w, 8.w, 8.w, 0),
    child: Row(
      spacing: 8.w,
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              spacing: 8.w,
              children: [
                SvgPicture.string(orderSearchSvg, width: 16.w, height: 16.w),
                Expanded(
                  child: TextField(
                    controller: controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => onSubmit(),
                    // The API takes up to 120 characters.
                    inputFormatters: [LengthLimitingTextInputFormatter(120)],
                    style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                    cursorColor: AppColors.primary,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'Order Number'.tr(),
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.placeholder,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showFilter)
          Semantics(
            button: true,
            expanded: filterActive,
            child: InkWell(
              onTap: onFilter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 40),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w),
                  child: Center(
                    child: Text(
                      'Filter'.tr(),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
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

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.selected,
    required this.counts,
    required this.onSelect,
  });

  final PurchaseOrderTab selected;
  final ({int awaitingPayment, int after})? counts;
  final ValueChanged<PurchaseOrderTab> onSelect;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    padding: EdgeInsets.fromLTRB(8.w, 8.w, 8.w, 0),
    child: Row(
      spacing: 8.w,
      children: [
        for (final tab in PurchaseOrderTab.values)
          _Tab(
            tab: tab,
            selected: tab == selected,
            count: switch (tab) {
              PurchaseOrderTab.awaitingPayment => counts?.awaitingPayment,
              PurchaseOrderTab.after => counts?.after,
              _ => null,
            },
            onTap: () => onSelect(tab),
          ),
      ],
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final PurchaseOrderTab tab;
  final bool selected;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = this.count ?? 0;
    final color = selected ? AppColors.primary : const Color(0xFF6B7280);
    final label = Text(
      tab.label,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: selected ? AppColors.primary : Colors.transparent,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8),
            child: tab == PurchaseOrderTab.awaitingPayment
                ? Stack(
                    clipBehavior: Clip.none,
                    children: [
                      label,
                      if (count > 0)
                        PositionedDirectional(
                          top: -10,
                          end: -16,
                          child: _CountDot(label: formatBadgeCount(count)),
                        ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      label,
                      if (tab.hasBadge && count > 0) ...[
                        SizedBox(width: 6.w),
                        _CountPill(label: '$count'),
                      ],
                    ],
                  ),
          ),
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
    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
    padding: const EdgeInsets.symmetric(horizontal: 4),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFEF4444),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12.sp,
        height: 1,
        fontWeight: FontWeight.w500,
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
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 12.sp, color: AppColors.onPrimary),
      textDirection: TextDirection.ltr,
    ),
  );
}

/// The Filter list: All and the twelve statuses, under the Filter button.
class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.selected,
    required this.onSelect,
    required this.onDismiss,
  });

  final String selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final options = [
      (status: '', label: 'All'.tr()),
      ...purchaseOrderFilters(),
    ];
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
            ),
          ),
          PositionedDirectional(
            top: 52,
            end: 8.w,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (MediaQuery.sizeOf(context).width - 16.w)
                    .clamp(0, 320.w)
                    .toDouble(),
                maxHeight: 256,
              ),
              child: SizedBox(
                width: 320.w,
                child: Material(
                  color: AppColors.background,
                  elevation: 8,
                  shadowColor: const Color(0x1F000000),
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final option in options)
                          _FilterOption(
                            label: option.label,
                            selected: option.status == selected,
                            onTap: () => onSelect(option.status),
                          ),
                      ],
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

class _FilterOption extends StatelessWidget {
  const _FilterOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: ColoredBox(
        color: selected ? const Color(0xFFFDECEB) : AppColors.background,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected ? AppColors.primary : AppColors.captionStrong,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
