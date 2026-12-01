import '../../shared/widgets/payment_skeleton.dart';

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/idempotency.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/in_app_browser.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../me/widgets/top_up_sheet.dart';
import '../payment/data/purchase_payment_repository.dart' show safePaymentUrl;
import '../payment/widgets/cashier_controls.dart';
import '../wallet/top_up/top_up_data.dart';
import 'data/shipment_format.dart';
import 'data/shipment_models.dart';
import 'data/shipments_repository.dart';
import 'shipment_refresh.dart';
import 'widgets/shipment_pay_widgets.dart';
import 'widgets/signed_in_gate.dart';

/// Pay shipping (the website's `shipments/checkout/[id]`): the checkout's
/// amount and the wallet / Stripe methods.
class ShipmentCheckoutPage extends StatelessWidget {
  const ShipmentCheckoutPage({super.key, required this.checkoutId});

  final String checkoutId;

  @override
  Widget build(BuildContext context) => SignedInGate(
    location: ShipmentCheckoutRoute(id: checkoutId).location,
    placeholder: const _CheckoutFrame(
      body: PaymentSkeleton(header: ShipmentAmountCardSkeleton()),
    ),
    builder: (session) =>
        _Cashier(key: ValueKey((checkoutId, session)), checkoutId: checkoutId),
  );
}

/// Where the Stripe card payment stands. The server reports no session for a
/// shipment checkout, so the checkout itself is polled until it is paid.
enum _CardPhase { choose, browser, polling, unresolved }

class _Cashier extends ConsumerStatefulWidget {
  const _Cashier({super.key, required this.checkoutId});

  final String checkoutId;

  @override
  ConsumerState<_Cashier> createState() => _CashierState();
}

class _CashierState extends ConsumerState<_Cashier>
    with WidgetsBindingObserver {
  ShipmentCheckout? _checkout;
  bool _stripeEnabled = false;
  bool _notFound = false;
  PurchasePayMethod? _method;
  bool _loading = true;
  bool _busy = false;
  ApiFailure? _loadError;

  /// A payment was started from this page, so a paid checkout found by a
  /// re-read is the customer's own payment.
  bool _attempted = false;

  /// One key for the wallet payment of this checkout: a retry after a lost
  /// response returns the first result instead of paying twice.
  String? _walletKey;

  _CardPhase _cardPhase = _CardPhase.choose;
  ApiFailure? _statusError;
  Timer? _pollTimer;
  int _polls = 0;
  bool _browserCoveredApp = false;

  String get _id => widget.checkoutId;
  ShipmentsRepository get _repository => ref.read(shipmentsRepositoryProvider);
  Toaster get _toaster => ref.read(toasterProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cardPhase != _CardPhase.browser || !mounted) return;
    if (state != AppLifecycleState.resumed) {
      _browserCoveredApp = true;
    } else if (_browserCoveredApp) {
      _startPolling();
    }
  }

  void _goToLogin() =>
      LoginRoute(from: ShipmentCheckoutRoute(id: _id).location).go(context);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _notFound = false;
    });
    try {
      final checkout = await _repository.checkout(_id);
      if (!mounted) return;
      if (_attempted && checkout.isPaid) {
        _finish(toast: true);
        return;
      }
      var stripe = false;
      if (checkout.isPayable) stripe = await _repository.stripeEnabled();
      if (!mounted) return;
      _checkout = checkout;
      _stripeEnabled = stripe;
      if (!stripe && _method == PurchasePayMethod.stripe) _method = null;
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
      } else if (failure is ServerFailure && failure.statusCode == 404) {
        _checkout = null;
        _notFound = true;
      } else {
        _loadError = failure;
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Paid: refresh what the payment changed and go to the parcel list. `go`
  /// drops the cashier from the stack, so Back cannot return to it.
  void _finish({bool toast = false}) {
    invalidateShipmentCaches(ref);
    if (toast) _toaster.success('Payment successful'.tr());
    // Paid shipments wait for dispatch: the Pending Shipment tab.
    const ForwardingRoute(tab: '3').go(context);
  }

  Future<void> _openTopUp(ShipmentCheckout checkout) async {
    final amount = await showTopUpSheet(
      context,
      currency: checkout.currency,
      shortfall: (minor: checkout.amountNeededFen, currency: checkout.currency),
    );
    if (amount == null || !mounted) return;
    final refresh = await TopUpMethodRoute(
      amount: topUpAmountQuery(amount),
      checkout: _id,
    ).push<bool>(context);
    if (refresh == true && mounted) await _load();
  }

  Future<void> _confirm(ShipmentCheckout checkout) async {
    if (_busy || _loading || _cardPhase != _CardPhase.choose) return;
    if (!checkout.isPayable) return;
    final method = _method;
    if (method == null) {
      _toaster.error('Please select a payment method'.tr());
      return;
    }
    if (!checkout.expiresAt.isAfter(DateTime.now())) {
      _toaster.error('Checkout expired'.tr());
      await _load();
      return;
    }
    if (method == PurchasePayMethod.balance && checkout.amountNeededFen > 0) {
      _toaster.error(
        'Insufficient wallet balance'.tr(
          namedArgs: {
            'amount': formatShipmentAmount(
              checkout.amountNeededFen,
              checkout.currency,
            ),
          },
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (method == PurchasePayMethod.balance) {
        await _payWithWallet();
      } else {
        await _payWithStripe();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _payWithWallet() async {
    _attempted = true;
    try {
      final result = await _repository.payCheckout(
        _id,
        _walletKey ??= IdempotencyKey().value,
      );
      if (!mounted) return;
      if (result.isPaid) {
        _finish(toast: true);
        return;
      }
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
        return;
      }
      _toaster.error(failure.message);
    }
    // Like the website: whatever happened, read the checkout again. A lost
    // response may have followed a committed debit; the re-read finds it paid.
    await _load();
  }

  Future<void> _payWithStripe() async {
    try {
      final url = safePaymentUrl(await _repository.startStripe(_id));
      if (!mounted) return;
      if (url == null) {
        _toaster.error('Payment failed'.tr());
        return;
      }
      _attempted = true;
      _browserCoveredApp = false;
      setState(() => _cardPhase = _CardPhase.browser);
      await ref.read(paymentBrowserProvider)(url);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
        return;
      }
      _toaster.error(failure.message);
      await _load();
    } on Object {
      if (!mounted) return;
      setState(() => _cardPhase = _CardPhase.choose);
      _toaster.error('Payment failed'.tr());
    }
  }

  void _startPolling() {
    if (_cardPhase == _CardPhase.polling) return;
    _polls = 0;
    setState(() => _cardPhase = _CardPhase.polling);
    unawaited(_pollStatus());
  }

  Future<void> _pollStatus() async {
    if (!mounted) return;
    _polls++;
    try {
      final checkout = await _repository.checkout(_id);
      if (!mounted) return;
      _checkout = checkout;
      if (checkout.isPaid) {
        _finish(toast: true);
      } else if (checkout.isClosed) {
        // Expired or cancelled while the card page was open.
        _toaster.error('Payment failed'.tr());
        setState(() => _cardPhase = _CardPhase.choose);
      } else if (_polls == 15) {
        _showUnresolved();
      } else {
        _pollTimer = Timer(
          const Duration(seconds: 2),
          () => unawaited(_pollStatus()),
        );
      }
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
      } else {
        _showUnresolved(failure);
      }
    }
  }

  void _showUnresolved([ApiFailure? failure]) => setState(() {
    _statusError = failure;
    _cardPhase = _CardPhase.unresolved;
  });

  @override
  Widget build(BuildContext context) {
    final checkout = _checkout;
    Widget body;
    Widget? footer;

    if (_cardPhase == _CardPhase.browser || _cardPhase == _CardPhase.polling) {
      body = const PaymentProcessing();
    } else if (_cardPhase == _CardPhase.unresolved) {
      body = ShipmentPayMessage(
        message:
            _statusError?.message ??
            'Card payment is awaiting confirmation'.tr(),
        action: 'Try again'.tr(),
        onAction: _busy ? null : _startPolling,
      );
    } else if (_loading) {
      body = const PaymentSkeleton(header: ShipmentAmountCardSkeleton());
    } else if (_loadError case final ApiFailure error) {
      body = ErrorState(failure: error, onRetry: () => unawaited(_load()));
    } else if (_notFound || checkout == null) {
      body = ShipmentPayMessage(message: 'Order not found'.tr());
    } else if (!checkout.isPayable) {
      body = _ClosedCheckout(checkout: checkout);
    } else {
      body = ShipmentMethods(
        header: ShipmentAmountCard(
          totalFen: checkout.totalFen,
          currency: checkout.currency,
          orderNumber: _orderNumber(checkout),
        ),
        balanceFen: checkout.walletBalanceFen,
        currency: checkout.currency,
        shortfallFen: checkout.amountNeededFen,
        stripeEnabled: _stripeEnabled,
        method: _method,
        onSelect: _busy ? null : (method) => setState(() => _method = method),
        onTopUp: _busy ? null : () => unawaited(_openTopUp(checkout)),
      );
      footer = ShipmentPayFooter(
        busy: _busy,
        onConfirm: () => unawaited(_confirm(checkout)),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: _CheckoutFrame(
        body: body,
        footer: footer,
        onBack: () {
          if (!_busy) popOrGo(context, const ForwardingRoute().location);
        },
      ),
    );
  }
}

/// The website's order number line: the distinct `SHP-` labels, or `-`.
String _orderNumber(ShipmentCheckout checkout) {
  final labels = {
    for (final item in checkout.items)
      if (item.label.trim().isNotEmpty) item.label.trim(),
  };
  return labels.isEmpty ? '-' : labels.join(', ');
}

class _ClosedCheckout extends StatelessWidget {
  const _ClosedCheckout({required this.checkout});

  final ShipmentCheckout checkout;

  @override
  Widget build(BuildContext context) {
    final paid = checkout.isPaid;
    final single = checkout.items.length == 1 ? checkout.items.single : null;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      children: [
        ShipmentAmountCard(
          totalFen: checkout.totalFen,
          currency: checkout.currency,
          orderNumber: _orderNumber(checkout),
        ),
        ShipmentPayMessage(
          message: paid
              ? 'Payment successful'.tr()
              : checkout.status == 'EXPIRED'
              ? 'Checkout expired'.tr()
              : 'Payment failed'.tr(),
          action: paid ? 'View Order'.tr() : null,
          onAction: paid
              ? () => single == null
                    ? const ForwardingRoute(tab: '3').go(context)
                    : ShipmentDetailRoute(id: single.id).go(context)
              : null,
        ),
      ],
    );
  }
}

class _CheckoutFrame extends StatelessWidget {
  const _CheckoutFrame({required this.body, this.footer, this.onBack});

  final Widget body;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.pageBackground,
    body: Column(
      children: [
        AppHeader(title: 'Pay shipping'.tr(), onBack: onBack),
        Expanded(
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: footer == null,
            child: body,
          ),
        ),
        ?footer,
      ],
    ),
  );
}
