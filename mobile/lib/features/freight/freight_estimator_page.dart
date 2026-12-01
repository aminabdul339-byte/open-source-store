import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/shipping_estimates/models/calculator_options.dart';
import '../../gen/shipping_estimates/models/estimate.dart';
import '../../shared/widgets/app_header.dart';
import 'data/freight_logic.dart';
import 'data/freight_repository.dart';
import 'widgets/destination_sheet.dart';
import 'widgets/freight_form.dart';
import 'widgets/freight_results.dart';
import 'widgets/line_sheet.dart';

enum _Phase { idle, searching, done, failed }

/// Shipping Estimation (Home "Freight Estimator" banner). Open to guests: the
/// three calculator endpoints are public. The server prices every line; the
/// app only lists, sorts and displays what it returns.
class FreightEstimatorPage extends ConsumerStatefulWidget {
  const FreightEstimatorPage({super.key});

  @override
  ConsumerState<FreightEstimatorPage> createState() =>
      _FreightEstimatorPageState();
}

class _FreightEstimatorPageState extends ConsumerState<FreightEstimatorPage> {
  final _weight = TextEditingController();
  final _length = TextEditingController();
  final _width = TextEditingController();
  final _height = TextEditingController();
  final _scroll = ScrollController();
  final _resultsKey = GlobalKey();

  String _country = '';
  String _attribute = '';
  _Phase _phase = _Phase.idle;
  Estimate? _estimate;

  /// The destination the shown results were made for (the line sheet asks
  /// for details of that one, even when the form changed since).
  String _resultCountry = '';
  String _failureMessage = '';
  bool _ascending = true;

  /// Invalidates the answer of a search that Reset overtook.
  int _search = 0;

  @override
  void dispose() {
    for (final controller in [_weight, _length, _width, _height]) {
      controller.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  CalculatorOptions? get _options => ref.read(freightOptionsProvider).value;

  Future<void> _pickCountry() async {
    final options = _options;
    if (options == null) return;
    FocusScope.of(context).unfocus();
    final seen = <String>{};
    final countries = [
      for (final country in options.countries)
        if (country.code.isNotEmpty &&
            country.name.isNotEmpty &&
            seen.add(country.code))
          country,
    ];
    final code = await showDestinationSheet(
      context,
      countries: countries,
      selected: _country,
    );
    if (code == null || !mounted) return;
    setState(() => _country = code);
  }

  void _reset() {
    FocusScope.of(context).unfocus();
    _search++;
    for (final controller in [_weight, _length, _width, _height]) {
      controller.clear();
    }
    setState(() {
      _country = '';
      _attribute = '';
      _phase = _Phase.idle;
      _estimate = null;
      _resultCountry = '';
      _ascending = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _estimateNow() async {
    if (_phase == _Phase.searching) return;
    if (_options?.connected != true) return;
    FocusScope.of(context).unfocus();
    final input = parseFreightInput(
      countryCode: _country,
      attribute: _attribute,
      weight: _weight.text,
      length: _length.text,
      width: _width.text,
      height: _height.text,
    );
    final issue = input.issue;
    if (issue != null) {
      ref.read(toasterProvider).error(issue.message);
      return;
    }
    final seq = ++_search;
    final country = _country;
    setState(() {
      _phase = _Phase.searching;
      _estimate = null;
    });
    _revealResults();
    try {
      final estimate = await ref.read(freightEstimateProvider)(input.request!);
      if (!mounted || seq != _search) return;
      setState(() {
        _estimate = estimate;
        _resultCountry = country;
        _phase = _Phase.done;
      });
    } on Object catch (error) {
      if (!mounted || seq != _search) return;
      final failure = mapApiError(error);
      if (_isValidation(failure)) {
        // The server's own validation message, as returned.
        ref.read(toasterProvider).error(failure.message);
        setState(() => _phase = _Phase.idle);
        return;
      }
      setState(() {
        _failureMessage = failure.messageWithFallback(
          'The service is temporarily unavailable Please try again'.tr(),
        );
        _phase = _Phase.failed;
      });
    }
    _revealResults();
  }

  bool _isValidation(ApiFailure failure) =>
      failure is ServerFailure &&
      (failure.code == 'VALIDATION_ERROR' ||
          failure.statusCode == 400 ||
          failure.statusCode == 422);

  /// Scrolls the results (or their skeleton) into view once laid out.
  void _revealResults() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _resultsKey.currentContext;
      if (!mounted || target == null) return;
      final reduce = MediaQuery.disableAnimationsOf(context);
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: reduce ? Duration.zero : const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  void _openLine(String code, String name, String eta, String price) {
    unawaited(
      showFreightLineSheet(
        context,
        code: code,
        country: _resultCountry,
        name: name,
        eta: eta,
        price: price,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(freightOptionsProvider);
    final connected = options.value?.connected == true;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(title: 'Shipping Estimation'.tr()),
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(16.w, 12.w, 16.w, 20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12.w,
                children: [
                  ...options.when<List<Widget>>(
                    skipLoadingOnRefresh: options.hasValue,
                    skipError: options.isRefreshing,
                    loading: () => _form(null),
                    error: (error, _) => [
                      FreightFailure(
                        message: (error as ApiFailure).messageWithFallback(
                          'The service is temporarily unavailable Please try again'
                              .tr(),
                        ),
                        onRetry: () => ref.invalidate(freightOptionsProvider),
                      ),
                    ],
                    data: _form,
                  ),
                  if (_phase != _Phase.idle)
                    KeyedSubtree(key: _resultsKey, child: _results()),
                ],
              ),
            ),
          ),
          _BottomBar(
            searching: _phase == _Phase.searching,
            canEstimate: connected,
            onReset: _reset,
            onEstimate: _estimateNow,
          ),
        ],
      ),
    );
  }

  List<Widget> _form(CalculatorOptions? options) {
    final message = options?.message?.trim() ?? '';
    final blocked =
        options != null &&
        (!options.connected ||
            (message.isNotEmpty &&
                (options.countries.isEmpty || options.attributes.isEmpty)));
    final countryName = options?.countries
        .where((country) => country.code == _country)
        .map((country) => country.name)
        .firstOrNull;
    return [
      if (blocked)
        FreightNotice(
          message: message.isNotEmpty
              ? message
              : 'Shipping estimates are not available right now. Please try again later.'
                    .tr(),
        ),
      DestinationCard(
        countryCode: _country,
        countryName: countryName ?? '',
        onTap: _pickCountry,
      ),
      ParcelCard(
        attributes: options?.attributes,
        attribute: _attribute,
        onAttribute: (code) => setState(() => _attribute = code),
        weight: _weight,
        length: _length,
        width: _width,
        height: _height,
      ),
    ];
  }

  Widget _results() {
    switch (_phase) {
      case _Phase.idle:
        return const SizedBox.shrink();
      case _Phase.searching:
        return const FreightResultsSkeleton();
      case _Phase.failed:
        return FreightFailure(message: _failureMessage, onRetry: _estimateNow);
      case _Phase.done:
        final estimate = _estimate!;
        if (estimate.quotes.isEmpty) return const FreightEmpty();
        final label = ref.watch(freightPriceLabelProvider);
        return FreightResults(
          quotes: estimate.quotes,
          disclaimer: estimate.disclaimer,
          ascending: _ascending,
          onToggleSort: () => setState(() => _ascending = !_ascending),
          priceLabel: label,
          onOpen: (quote) => _openLine(
            quote.code,
            quote.name,
            quote.eta?.trim() ?? '',
            label(quote.priceUsdFen),
          ),
        );
    }
  }
}

/// Reset and Search (canvas: 110 px | rest, radius 14, 48 high). While
/// searching the Search button shows only the spinner.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.searching,
    required this.canEstimate,
    required this.onReset,
    required this.onEstimate,
  });

  final bool searching;
  final bool canEstimate;
  final VoidCallback onReset;
  final VoidCallback onEstimate;

  @override
  Widget build(BuildContext context) {
    final enabled = canEstimate && !searching;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: 26.w),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 0),
          child: Row(
            spacing: 12.w,
            children: [
              SizedBox(
                width: 110.w,
                child: Semantics(
                  button: true,
                  label: 'Reset'.tr(),
                  excludeSemantics: true,
                  onTap: onReset,
                  child: Material(
                    color: AppColors.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFD9E1EC)),
                    ),
                    child: InkWell(
                      customBorder: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onTap: onReset,
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        child: Text(
                          'Reset'.tr(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF667085),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  enabled: enabled,
                  label: searching ? 'Searching'.tr() : 'Search'.tr(),
                  excludeSemantics: true,
                  onTap: enabled ? onEstimate : null,
                  child: Material(
                    color: enabled
                        ? AppColors.primary
                        : AppColors.primaryDisabled,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: enabled ? onEstimate : null,
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        child: searching
                            ? SizedBox.square(
                                dimension: 18.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : Text(
                                'Search'.tr(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
