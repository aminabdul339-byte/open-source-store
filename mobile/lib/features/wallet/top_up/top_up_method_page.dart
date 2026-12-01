import '../../../shared/widgets/payment_skeleton.dart';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/router.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../core/ui/in_app_browser.dart';
import '../../../core/ui/toaster.dart';
import '../../../gen/payments/models/bank_account.dart';
import '../../../gen/payments/models/payment_options.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../me/data/me_entries.dart';
import '../../me/data/me_summary.dart';
import '../../payment/data/purchase_payment_repository.dart';
import 'top_up_data.dart';
import 'top_up_footer.dart';
import 'top_up_navigation.dart';

class TopUpMethodPage extends ConsumerStatefulWidget {
  const TopUpMethodPage({
    super.key,
    required this.amount,
    this.purchase,
    this.checkout,
  });

  final String amount;
  final String? purchase;

  /// The shipment checkout the top-up started from; leaving returns to it.
  final String? checkout;

  @override
  ConsumerState<TopUpMethodPage> createState() => _TopUpMethodPageState();
}

class _TopUpMethodPageState extends ConsumerState<TopUpMethodPage>
    with WidgetsBindingObserver {
  String? _selectedBank;
  bool _busy = false;
  bool _openingBrowser = false;
  bool _browserOpened = false;
  bool _browserCoveredApp = false;
  bool _browserReturned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_openingBrowser) return;
    if (state != AppLifecycleState.resumed) {
      _browserCoveredApp = true;
    } else if (_browserCoveredApp) {
      _browserReturned = true;
      if (_browserOpened) _finishStripe();
    }
  }

  void _finishStripe() {
    _openingBrowser = false;
    ref.invalidate(meWalletProvider);
    leaveTopUp(
      context,
      purchase: widget.purchase,
      checkout: widget.checkout,
      refresh: true,
    );
  }

  Future<void> _pay(
    int amount,
    PaymentOptions options,
    BankAccount? bank,
  ) async {
    if (_busy) return;
    final toaster = ref.read(toasterProvider);
    if (!isTopUpAmountAllowed(amount, options)) {
      toaster.error('Invalid recharge amount'.tr());
      return;
    }
    setState(() => _busy = true);

    if (bank != null) {
      final submitted = await BankTopUpRoute(
        amount: widget.amount,
        bankAccountId: bank.id,
        purchase: widget.purchase,
        checkout: widget.checkout,
      ).push<String>(context);
      if (!mounted) return;
      if (submitted != null) {
        await TopUpSubmittedRoute(
          purchase: widget.purchase,
          checkout: widget.checkout,
          $extra: submitted,
        ).push<void>(context);
        if (mounted) {
          leaveTopUp(
            context,
            purchase: widget.purchase,
            checkout: widget.checkout,
            refresh: true,
          );
        }
      } else {
        setState(() => _busy = false);
      }
      return;
    }

    try {
      final url = safePaymentUrl(await startStripeTopUp(ref, amount));
      if (!mounted) return;
      if (url == null) {
        toaster.error('Payment failed'.tr());
        setState(() => _busy = false);
        return;
      }
      _openingBrowser = true;
      _browserOpened = false;
      _browserCoveredApp = false;
      _browserReturned = false;
      // The launch future completes on presentation. Resume only refreshes
      // the wallet, since dismissal cannot identify a payment outcome.
      await ref.read(paymentBrowserProvider)(url);
      if (!mounted) return;
      _browserOpened = true;
      if (_browserReturned) _finishStripe();
    } on Object catch (error) {
      if (!mounted) return;
      _openingBrowser = false;
      toaster.error(
        error is ApiFailure ? error.message : 'Payment failed'.tr(),
      );
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = parseTopUpAmount(widget.amount);
    final state = amount == null ? null : ref.watch(topUpOptionsProvider);
    final options = state?.isLoading == true ? null : state?.asData?.value;
    final banks = options == null ? const <BankAccount>[] : topUpBanks(options);
    final bank =
        banks.where((bank) => bank.id == _selectedBank).firstOrNull ??
        (options?.cardTopup == true ? null : banks.firstOrNull);
    final hasMethod = bank != null || options?.cardTopup == true;
    final showFooter = amount != null && options != null && hasMethod;
    final Widget body;

    if (amount == null) {
      body = Padding(
        padding: EdgeInsets.all(16.w),
        child: Text(
          widget.amount.isEmpty
              ? 'Missing recharge amount, please click Top UP on the wallet page to select the amount'
                    .tr()
              : 'Invalid recharge amount'.tr(),
        ),
      );
    } else if (state!.isLoading) {
      body = const PaymentSkeleton();
    } else if (state.hasError) {
      body = ErrorState(
        failure: state.error as ApiFailure?,
        onRetry: () => ref.invalidate(topUpOptionsProvider),
      );
    } else if (!hasMethod) {
      body = Padding(
        padding: EdgeInsets.all(16.w),
        child: Text('Unsupported payment method'.tr()),
      );
    } else {
      body = ListView(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.w),
        children: [
          if (options!.cardTopup) ...[
            _MethodHeading('Online Payment'.tr()),
            _MethodCard(
              title: 'Stripe',
              stripe: true,
              selected: bank == null,
              onTap: _busy ? null : () => setState(() => _selectedBank = null),
            ),
            if (banks.isNotEmpty) SizedBox(height: 22.w),
          ],
          if (banks.isNotEmpty) ...[
            _MethodHeading('Transfer'.tr()),
            for (final account in banks)
              Padding(
                padding: EdgeInsets.only(bottom: 10.w),
                child: _MethodCard(
                  title: account.label,
                  selected: bank?.id == account.id,
                  onTap: _busy
                      ? null
                      : () => setState(() => _selectedBank = account.id),
                ),
              ),
          ],
        ],
      );
    }

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: Column(
          children: [
            AppHeader(
              title: 'Top Up'.tr(),
              onBack: () {
                if (!_busy) {
                  leaveTopUp(
                    context,
                    purchase: widget.purchase,
                    checkout: widget.checkout,
                  );
                }
              },
            ),
            Expanded(
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                bottom: !showFooter,
                child: body,
              ),
            ),
          ],
        ),
        bottomNavigationBar: showFooter
            ? _MethodFooter(
                amount: formatPaymentAmount(amount, options.currency),
                busy: _busy,
                onPay: () => _pay(amount, options, bank),
              )
            : null,
      ),
    );
  }
}

class _MethodHeading extends StatelessWidget {
  const _MethodHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 10.w),
    child: Text(
      title,
      style: TextStyle(
        fontSize: 15.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    ),
  );
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.title,
    required this.selected,
    required this.onTap,
    this.stripe = false,
  });

  final String title;
  final bool selected;
  final VoidCallback? onTap;
  final bool stripe;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: true,
    child: Material(
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14.w),
        side: BorderSide(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 74),
          child: Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              spacing: 12.w,
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.w),
                    color: stripe
                        ? const Color(0xFF635BFF)
                        : const Color(0xFFF1F4F9),
                  ),
                  child: SvgPicture.string(
                    stripe ? _stripeSvg : _bankSvg,
                    width: stripe ? 22.w : 24.w,
                    height: stripe ? 22.w : 24.w,
                  ),
                ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
                Container(
                  width: 20.w,
                  height: 20.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.primary : Colors.white,
                    border: selected
                        ? null
                        : Border.all(color: const Color(0xFFC4C8CE), width: 2),
                  ),
                  child: selected
                      ? SvgPicture.string(_checkSvg, width: 12.w, height: 12.w)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MethodFooter extends StatelessWidget {
  const _MethodFooter({
    required this.amount,
    required this.busy,
    required this.onPay,
  });

  final String amount;
  final bool busy;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) => TopUpFooter(
    forMethod: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6.w,
          children: [
            Text(
              'Actual Payable:'.tr(),
              style: TextStyle(fontSize: 12.sp, color: AppColors.faint),
            ),
            Text(
              amount,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFCF1322),
              ),
            ),
          ],
        ),
        SizedBox(height: 2.w),
        Text(
          "${'Recharge Amount'.tr()} $amount",
          style: TextStyle(fontSize: 11.5.sp, color: const Color(0xFF666666)),
        ),
        SizedBox(height: 12.w),
        PrimaryButton(
          label: 'Pay Now'.tr(),
          size: AppButtonSize.topUp,
          loading: busy,
          onPressed: onPay,
        ),
      ],
    ),
  );
}

const _stripeSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M13.976 9.15c-2.172-.806-3.356-1.426-3.356-2.409 0-.831.683-1.305 1.901-1.305 2.227 0 4.515.858 6.09 1.631l.89-5.494C18.252.975 15.697 0 12.165 0 9.667 0 7.589.654 6.104 1.872 4.56 3.147 3.757 4.992 3.757 7.218c0 4.039 2.467 5.760 6.476 7.219 2.585.92 3.445 1.574 3.445 2.583 0 .98-.84 1.545-2.354 1.545-1.875 0-4.965-.921-6.99-2.109l-.9 5.555C5.175 22.99 8.385 24 11.714 24c2.641 0 4.843-.624 6.328-1.813 1.664-1.305 2.525-3.236 2.525-5.732 0-4.128-2.524-5.851-6.594-7.305h.003z" fill="#FFFFFF"/></svg>';
const _bankSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#374151" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">'
    '<path d="M3 10 12 4l9 6"/><path d="M5 10v8M9.5 10v8M14.5 10v8M19 10v8M3 20h18"/></svg>';
const _checkSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round">'
    '<path d="m5 12 5 5 9-10"/></svg>';
