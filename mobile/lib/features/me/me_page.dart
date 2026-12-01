import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../gen/account/models/me.dart';
import '../../shared/list/refresh_header.dart';
import '../auth/data/me_provider.dart';
import '../dev/environment_switcher.dart';
import '../wallet/top_up/top_up_data.dart';
import 'data/me_entries.dart';
import 'data/me_summary.dart';
import 'widgets/me_header.dart';
import 'widgets/me_icons.dart';
import 'widgets/me_sections.dart';
import 'widgets/top_up_sheet.dart';
import 'widgets/wallet_card.dart';

/// Forwarding entries per row (canvas: 3).
const _forwardingColumns = 3;

/// The Me tab with profile and compact settings headers, the wallet card,
/// and the Purchase Orders / Forwarding / Services cards.
class MePage extends ConsumerStatefulWidget {
  const MePage({super.key});

  @override
  ConsumerState<MePage> createState() => _MePageState();
}

class _MePageState extends ConsumerState<MePage> {
  final _scrollController = ScrollController();
  final _fullHeaderKey = GlobalKey();
  final _compactHeaderKey = GlobalKey();
  double? _fullHeaderHeight;
  double? _compactHeaderHeight;
  bool _showCompactHeader = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateCompactHeader);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _updateCompactHeader() {
    if (!mounted || !_scrollController.hasClients) return;
    if (ref.read(sessionProvider) is SignedIn) {
      // Keep the last layout sizes if a header is unavailable while scrolling.
      _fullHeaderHeight =
          _fullHeaderKey.currentContext?.size?.height ?? _fullHeaderHeight;
      _compactHeaderHeight =
          _compactHeaderKey.currentContext?.size?.height ??
          _compactHeaderHeight;
    } else {
      _fullHeaderHeight = null;
      _compactHeaderHeight = null;
    }
    final fullHeight = _fullHeaderHeight;
    final compactHeight = _compactHeaderHeight;
    final offset = _scrollController.offset;
    // The full header has scrolled above the bottom of the compact bar.
    final show =
        fullHeight != null &&
        compactHeight != null &&
        offset > 0 &&
        offset >= fullHeight - compactHeight;
    if (show != _showCompactHeader) {
      setState(() => _showCompactHeader = show);
    }
  }

  void _updateCompactHeaderAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateCompactHeader());
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final signedIn = session is SignedIn;
    final signedOut = session is SignedOut;

    final counts = ref.watch(meCountsProvider);
    final profile = signedIn
        ? ref.watch(meProfileProvider)
        : const AsyncLoading<Me?>();

    void openAccount() => unawaited(const AccountRoute().push<void>(context));

    /// Forwarding on the tab of [tab] (null: the Warehouse tab); guests sign
    /// in.
    void openForwarding(String? tab) {
      if (signedOut) {
        unawaited(const LoginRoute(from: '/me').push<void>(context));
      } else {
        unawaited(ForwardingRoute(tab: tab).push<void>(context));
      }
    }

    /// Purchase Orders on the tab of [status] (null: ALL); guests sign in.
    void openOrders(String? status) {
      if (signedOut) {
        unawaited(const LoginRoute(from: '/me').push<void>(context));
      } else {
        unawaited(PurchaseOrdersRoute(status: status).push<void>(context));
      }
    }

    final purchaseTiles = [
      for (final entry in PurchaseEntry.values)
        MeTile(
          icon: purchaseIcons[entry.index],
          label: entry.label,
          onTap: () => openOrders(entry.status),
          count: signedIn ? entry.count(counts) : null,
        ),
    ];
    final forwardingTiles = [
      for (final entry in ForwardingEntry.values)
        MeTile(
          icon: forwardingIcons[entry.index],
          label: entry.label,
          onTap: () => openForwarding(entry.tab),
          count: signedIn ? entry.count(counts) : null,
        ),
    ];
    void openService(ServiceEntry entry) {
      final route = switch (entry) {
        ServiceEntry.addresses => const AddressesRoute(),
        ServiceEntry.favorites => const FavoritesRoute(),
        ServiceEntry.history => const BrowsingHistoryRoute(),
        ServiceEntry.helpCenter => const HelpCenterRoute(),
        ServiceEntry.freightEstimator => const FreightEstimatorRoute(),
        ServiceEntry.fillAndBuy => const FillAndBuyRoute(),
      };
      // The router sends guests to sign in for the member pages.
      unawaited(route.push<void>(context));
    }

    final serviceTiles = [
      for (final entry in ServiceEntry.values)
        MeTile(
          icon: serviceIcons[entry.index],
          label: entry.label,
          onTap: () => openService(entry),
        ),
    ];

    final cards = <Widget>[
      MeSectionCard(
        title: 'Purchase Orders'.tr(),
        onViewAll: () => openOrders(null),
        tiles: purchaseTiles,
      ),
      MeSectionCard(
        title: 'Forwarding'.tr(),
        onViewAll: () => openForwarding(null),
        columns: _forwardingColumns,
        tiles: forwardingTiles,
      ),
      MeSectionCard(title: 'Services'.tr(), tiles: serviceTiles),
    ];

    final scrollView = CustomScrollView(
      controller: _scrollController,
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
        SliverToBoxAdapter(
          child: switch (session) {
            SignedOut() => MeGuestHeader(
              onLogin: () => unawaited(const LoginRoute().push<void>(context)),
              onSignUp: () =>
                  unawaited(const RegisterRoute().push<void>(context)),
            ),
            _ => _SignedInTop(
              signedIn: signedIn,
              profile: profile,
              headerKey: _fullHeaderKey,
              onSettings: openAccount,
            ),
          },
        ),
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 12, 16.w, 24),
          sliver: SliverList.separated(
            // Logout lives on My account (the settings gear).
            itemCount: cards.length,
            separatorBuilder: (_, _) => SizedBox(height: 12.w),
            itemBuilder: (context, index) => cards[index],
          ),
        ),
        // Debug / profile builds only (const-folded away in release).
        if (!kReleaseMode) const SliverToBoxAdapter(child: EnvironmentFooter()),
      ],
    );

    _updateCompactHeaderAfterLayout();
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _updateCompactHeaderAfterLayout();
          return false;
        },
        child: Stack(
          children: [
            scrollView,
            if (signedIn)
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: IgnorePointer(
                  ignoring: !_showCompactHeader,
                  child: ExcludeSemantics(
                    excluding: !_showCompactHeader,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: _showCompactHeader ? 1 : 0),
                      duration: const Duration(milliseconds: 150),
                      builder: (context, opacity, child) => Offstage(
                        offstage: opacity == 0,
                        child: Opacity(opacity: opacity, child: child),
                      ),
                      child: SizeChangedLayoutNotifier(
                        child: MeCompactHeader(
                          key: _compactHeaderKey,
                          // Keeps the name while a pull-to-refresh reloads it.
                          name: profile.value?.name,
                          onSettings: openAccount,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    if (ref.read(sessionProvider) is! SignedIn) return;
    ref
      ..invalidate(meProvider)
      ..invalidate(meWalletProvider)
      ..invalidate(meNavCountsProvider)
      ..invalidate(mePurchaseOrderCountsProvider);
    // The pull indicator stays until every request answered; a failure shows
    // in its own place.
    await Future.wait([
      for (final future in [
        ref.read(meProvider.future),
        ref.read(meWalletProvider.future),
        ref.read(meNavCountsProvider.future),
        ref.read(mePurchaseOrderCountsProvider.future),
      ])
        future.then<void>((_) {}, onError: (_) {}),
    ]);
  }
}

/// Header, profile and the wallet card overlapping its bottom edge.
class _SignedInTop extends ConsumerWidget {
  const _SignedInTop({
    required this.signedIn,
    required this.profile,
    required this.headerKey,
    required this.onSettings,
  });

  /// False while the session is still restoring: skeletons, no requests.
  final bool signedIn;
  final AsyncValue<Me?> profile;
  final GlobalKey headerKey;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = signedIn
        ? ref.watch(meWalletDisplayProvider)
        : const AsyncLoading<MeWallet?>();
    return Column(
      children: [
        SizeChangedLayoutNotifier(
          child: MeHeaderFrame(
            key: headerKey,
            actions: MeHeaderActions(onSettings: onSettings),
            child: MeProfile(
              profile: profile,
              onRetry: () => ref.invalidate(meProvider),
            ),
          ),
        ),
        MeWalletOverlap(
          child: MeWalletCard(
            wallet: wallet,
            onOpen: () =>
                unawaited(const WalletTransactionsRoute().push<void>(context)),
            onTopUp: () async {
              final currency = wallet.value?.currency;
              if (currency == null) return;
              final amount = await showTopUpSheet(context, currency: currency);
              if (amount != null && context.mounted) {
                unawaited(
                  TopUpMethodRoute(amount: topUpAmountQuery(amount))
                      .push<bool>(context),
                );
              }
            },
            onRetry: () => ref.invalidate(meWalletProvider),
          ),
        ),
      ],
    );
  }
}
