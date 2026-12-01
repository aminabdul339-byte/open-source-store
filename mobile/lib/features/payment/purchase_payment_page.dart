import '../../shared/widgets/payment_skeleton.dart';

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/idempotency.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/in_app_browser.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_button_size.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/secondary_button.dart';
import '../me/data/me_summary.dart';
import '../me/widgets/top_up_sheet.dart';
import '../purchase_orders/data/purchase_orders.dart';
import '../wallet/top_up/top_up_data.dart';
import 'data/purchase_payment_repository.dart';
import 'widgets/cashier_controls.dart';

class PurchasePaymentPage extends ConsumerWidget {
  const PurchasePaymentPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session is SignedIn) {
      return _Cashier(
        key: ValueKey((orderId, session)),
        orderId: orderId,
        session: session,
      );
    }
    if (session is SignedOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && ref.read(sessionProvider) is SignedOut) {
          LoginRoute(from: PurchasePaymentRoute(orderId: orderId).location)
              .go(context);
        }
      });
    }
    return const _CashierFrame(body: PaymentSkeleton());
  }
}

enum _CardPhase { choose, browser, polling, unresolved, review }

class _Cashier extends ConsumerStatefulWidget {
  const _Cashier({super.key, required this.orderId, required this.session});

  final String orderId;
  final SignedIn session;

  @override
  ConsumerState<_Cashier> createState() => _CashierState();
}

class _CashierState extends ConsumerState<_Cashier>
    with WidgetsBindingObserver {
  PurchasePaymentOrder? _order;
  MeWallet? _wallet;
  bool _stripeEnabled = false;
  PurchasePayMethod? _method;
  bool _loading = true;
  bool _busy = false;
  ApiFailure? _loadError;
  String? _walletBillToCheck;

  _CardPhase _cardPhase = _CardPhase.choose;
  String? _attemptId;
  CardPayment? _cardPayment;
  ApiFailure? _statusError;
  Timer? _pollTimer;
  int _polls = 0;
  bool _browserCoveredApp = false;

  String get _orderId => widget.orderId;
  PurchaseBill? get _bill => _order?.bill;
  bool get _isCurrent =>
      mounted && identical(ref.read(sessionProvider), widget.session);
  PurchasePaymentRepository get _repository =>
      ref.read(purchasePaymentRepositoryProvider);
  Toaster get _toaster => ref.read(toasterProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isCurrent) unawaited(_load());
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
    if (_cardPhase != _CardPhase.browser || !_isCurrent) return;
    if (state != AppLifecycleState.resumed) {
      _browserCoveredApp = true;
    } else if (_browserCoveredApp) {
      // Custom Tabs completes launch on presentation. Only a foreground
      // transition starts the status checks.
      _startPolling();
    }
  }

  void _goToLogin() =>
      LoginRoute(from: PurchasePaymentRoute(orderId: _orderId).location)
          .go(context);

  Future<void> _load({bool checkLatestCard = true}) async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      if (_orderId.isEmpty) return;
      final repository = _repository;
      final order = await repository.order(_orderId);
      if (!_isCurrent) return;
      final bill = order.bill;
      if (_walletBillToCheck != null &&
          bill?.id == _walletBillToCheck &&
          bill?.status == 'paid') {
        _finish(paid: true, toast: true);
        return;
      }
      _walletBillToCheck = null;
      _order = order;
      if (order.stage != 'awaiting_payment' || bill?.status != 'issued') return;

      final resources = await Future.wait<Object?>([
        ref.refresh(meWalletProvider.future),
        repository.stripeEnabled(),
        if (checkLatestCard) repository.latestStripe(_orderId),
      ]);
      if (!_isCurrent) return;
      _wallet = resources[0] as MeWallet;
      _stripeEnabled = resources[1]! as bool;
      if (!_stripeEnabled && _method == PurchasePayMethod.stripe) {
        _method = null;
      }
      if (!checkLatestCard) return;
      final latest = resources[2] as CardPayment?;
      if (latest?.status == 'review') {
        _showReview();
      } else if (latest != null && latest.status == 'pending') {
        _cardPayment = latest;
        _attemptId = latest.id;
        if (latest.sessionId != null) _startPolling();
      }
    } on ApiFailure catch (failure) {
      if (!_isCurrent) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
      } else {
        _loadError = failure;
      }
    } finally {
      if (_isCurrent) setState(() => _loading = false);
    }
  }

  void _finish({required bool paid, bool toast = false}) {
    if (paid) {
      ref.invalidate(meWalletProvider);
      ref.invalidate(meNavCountsProvider);
      ref.invalidate(mePurchaseOrderCountsProvider);
      ref.invalidate(purchaseOrdersProvider);
      ref.invalidate(purchaseOrderDetailProvider);
      if (toast) _toaster.success('Payment successful'.tr());
    }
    PurchasePaymentResultRoute(orderId: _orderId, $extra: paid).go(context);
  }

  Future<void> _openTopUp(PurchaseBill bill, MeWallet wallet) async {
    final amount = await showTopUpSheet(
      context,
      currency: wallet.currency,
      shortfall: (
        minor: walletShortfall(bill, wallet.currency, wallet.balanceMinor),
        currency: bill.currency,
      ),
    );
    if (amount == null || !mounted || !_isCurrent) return;
    final refresh = await TopUpMethodRoute(
      amount: topUpAmountQuery(amount),
      purchase: _orderId,
    ).push<bool>(context);
    if (refresh == true && _isCurrent) await _load();
  }

  Future<void> _confirm(PurchaseBill bill, MeWallet wallet) async {
    if (_busy || _loading || _cardPhase != _CardPhase.choose) return;
    final method = _method;
    if (method == null) {
      _toaster.error('Please select a payment method'.tr());
      return;
    }
    if (method == PurchasePayMethod.balance) {
      final shortfall = walletShortfall(
        bill,
        wallet.currency,
        wallet.balanceMinor,
      );
      if (shortfall > 0 || bill.currency != wallet.currency) {
        _toaster.error(
          'Insufficient wallet balance'.tr(
            namedArgs: {
              'amount': formatPaymentAmount(shortfall, bill.currency),
            },
          ),
        );
        return;
      }
    } else if (bill.dueCents <= 0) {
      _toaster.error('Payment failed'.tr());
      return;
    }

    setState(() => _busy = true);
    try {
      if (method == PurchasePayMethod.balance) {
        await _payWithWallet(bill);
      } else {
        await _payWithStripe(bill);
      }
    } finally {
      if (_isCurrent) setState(() => _busy = false);
    }
  }

  Future<void> _payWithWallet(PurchaseBill bill) async {
    try {
      final paid = await _repository.payWithWallet(_orderId, bill.id);
      if (!_isCurrent) return;
      if (paid) {
        _finish(paid: true, toast: true);
        return;
      }
    } on ApiFailure catch (failure) {
      if (!_isCurrent) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
        return;
      }
      _toaster.error(failure.message);
      // A lost response may have followed a committed debit. Re-read the
      // bill before allowing another confirmation, even if the read fails.
      if (failure is ServerFailure &&
          (failure.statusCode ?? 500) < 500 &&
          failure.statusCode != 408) {
        return;
      }
    }
    _walletBillToCheck = bill.id;
    await _load(checkLatestCard: false);
  }

  Future<void> _payWithStripe(PurchaseBill bill) async {
    try {
      final id = _attemptId ??= IdempotencyKey().value;
      final payment = await _repository.startStripe(_orderId, bill, id);
      if (!_isCurrent) return;
      _cardPayment = payment;
      _attemptId = payment.id;
      if (_applyCardStatus(payment, successfulToast: true)) return;
      final url = safePaymentUrl(payment.url);
      if (url == null) {
        _toaster.error('Payment failed'.tr());
        return;
      }
      _browserCoveredApp = false;
      setState(() => _cardPhase = _CardPhase.browser);
      await ref.read(paymentBrowserProvider)(url);
    } on Object catch (error) {
      if (!_isCurrent) return;
      if (_cardPhase == _CardPhase.browser) {
        setState(() => _cardPhase = _CardPhase.choose);
        _toaster.error('Payment failed'.tr());
        return;
      }
      final failure = mapApiError(error);
      switch (failure) {
        case UnauthorizedFailure():
          _goToLogin();
        case ServerFailure(code: 'PAYMENT_REVIEW'):
          _showReview();
        case ServerFailure(
          code: 'PAYMENT_PENDING',
          details: final Map<String, Object?> details,
        ):
          final paymentId = details['paymentId'];
          if (paymentId is String) _attemptId = paymentId;
          _toaster.error(failure.message);
        case ServerFailure(code: 'PAYMENT_REJECTED'):
          _attemptId = null;
          _toaster.error(failure.message);
        default:
          _toaster.error(failure.message);
      }
    }
  }

  void _showReview() {
    if (_cardPhase != _CardPhase.review) {
      _toaster.info('Card payment is under review'.tr());
    }
    setState(() => _cardPhase = _CardPhase.review);
  }

  /// Returns false only while Stripe still reports an active attempt.
  bool _applyCardStatus(
    CardPayment payment, {
    bool successfulToast = false,
    bool requestedCancellation = false,
  }) {
    switch (payment.status) {
      case 'paid':
        _finish(paid: true, toast: successfulToast);
      case 'review':
        _showReview();
      case 'expired' when requestedCancellation:
        // Stripe confirmed the hold is gone. The same bill can be paid again.
        setState(() {
          _attemptId = null;
          _cardPayment = null;
          _cardPhase = _CardPhase.choose;
        });
      case 'expired':
        _finish(paid: false);
      case 'pending':
        return false;
      default:
        _showUnresolved(const UnknownFailure());
    }
    return true;
  }

  void _startPolling() {
    if (_cardPhase == _CardPhase.polling) return;
    _polls = 0;
    setState(() => _cardPhase = _CardPhase.polling);
    unawaited(_pollStatus());
  }

  Future<void> _pollStatus() async {
    if (!_isCurrent) return;
    _polls++;
    try {
      final payment = await _repository.stripeStatus(
        _orderId,
        _cardPayment!.id,
      );
      if (!_isCurrent) return;
      _cardPayment = payment;
      if (_applyCardStatus(payment)) return;
      if (_polls == 15) {
        _showUnresolved();
      } else {
        _pollTimer = Timer(
          const Duration(seconds: 2),
          () => unawaited(_pollStatus()),
        );
      }
    } on ApiFailure catch (failure) {
      if (!_isCurrent) return;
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

  Future<void> _cancelStripe() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final payment = await _repository.cancelStripe(
        _orderId,
        _cardPayment!.id,
      );
      if (!_isCurrent) return;
      _cardPayment = payment;
      if (!_applyCardStatus(payment, requestedCancellation: true)) {
        _startPolling();
      }
    } on ApiFailure catch (failure) {
      if (!_isCurrent) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
      } else {
        _toaster.error(failure.message);
      }
    } finally {
      if (_isCurrent) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bill = _bill;
    final wallet = _wallet;
    Widget body;
    Widget? footer;

    if (_cardPhase == _CardPhase.browser || _cardPhase == _CardPhase.polling) {
      body = const PaymentProcessing();
    } else if (_cardPhase == _CardPhase.unresolved) {
      body = _PaymentMessage(
        message:
            _statusError?.message ??
            'Card payment is awaiting confirmation'.tr(),
        action: 'Try again'.tr(),
        onAction: _busy ? null : _startPolling,
        onCancel: _busy || _cardPayment?.sessionId == null
            ? null
            : () => unawaited(_cancelStripe()),
      );
    } else if (_loading) {
      body = const PaymentSkeleton();
    } else if (_loadError case final ApiFailure error) {
      body = ErrorState(failure: error, onRetry: () => unawaited(_load()));
    } else if (_order?.stage != 'awaiting_payment' ||
        bill == null ||
        bill.status != 'issued' ||
        wallet == null) {
      final paid = bill?.status == 'paid';
      body = _PaymentMessage(
        message: paid ? 'Payment successful'.tr() : 'Order not found'.tr(),
        action: paid ? 'View Order'.tr() : 'Pending Payment'.tr(),
        onAction: paid
            ? () => _finish(paid: true)
            : () =>
                  const PurchaseOrdersRoute(status: 'awaiting_payment')
                      .go(context),
      );
    } else {
      body = CashierMethods(
        wallet: wallet,
        shortfall: walletShortfall(bill, wallet.currency, wallet.balanceMinor),
        stripeEnabled: _stripeEnabled,
        method: _method,
        onSelect: _busy ? null : (method) => setState(() => _method = method),
        onTopUp: _busy ? null : () => _openTopUp(bill, wallet),
      );
      footer = PaymentFooter(
        bill: bill,
        selected: _method != null,
        busy: _busy,
        onConfirm: _cardPhase == _CardPhase.review
            ? null
            : () => unawaited(_confirm(bill, wallet)),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: _CashierFrame(
        body: body,
        footer: footer,
        onBack: () {
          if (!_busy) popOrGo(context, const CartRoute().location);
        },
      ),
    );
  }
}

class _CashierFrame extends StatelessWidget {
  const _CashierFrame({required this.body, this.footer, this.onBack});

  final Widget body;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.pageBackground,
    body: Column(
      children: [
        AppHeader(title: 'Payment'.tr(), onBack: onBack),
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

class _PaymentMessage extends StatelessWidget {
  const _PaymentMessage({
    required this.message,
    required this.action,
    required this.onAction,
    this.onCancel,
  });

  final String message;
  final String action;
  final VoidCallback? onAction;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 48),
    child: Column(
      spacing: 12.w,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
        ),
        SecondaryButton(
          label: action,
          size: AppButtonSize.small,
          expand: false,
          onPressed: onAction,
        ),
        if (onCancel != null)
          SecondaryButton(
            label: 'Cancel'.tr(),
            size: AppButtonSize.small,
            expand: false,
            onPressed: onCancel,
          ),
      ],
    ),
  );
}
