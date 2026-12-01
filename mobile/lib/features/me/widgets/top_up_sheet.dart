import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/currency/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../core/ui/toaster.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../data/me_entries.dart';
import 'me_icons.dart';

const _fieldBackground = Color(0xFFF3F3F5);

/// Canvas "Top Up" sheet: currency, a custom amount and Recharge.
Future<int?> showTopUpSheet(
  BuildContext context, {
  required String currency,
  ({int minor, String currency})? shortfall,
}) {
  return showAppBottomSheet<int>(
    context,
    builder: (context) => TopUpSheet(currency: currency, shortfall: shortfall),
  );
}

class TopUpSheet extends ConsumerStatefulWidget {
  const TopUpSheet({super.key, required this.currency, this.shortfall});

  /// The wallet's currency code.
  final String currency;
  final ({int minor, String currency})? shortfall;

  @override
  ConsumerState<TopUpSheet> createState() => _TopUpSheetState();
}

class _TopUpSheetState extends ConsumerState<TopUpSheet> {
  late final _controller = TextEditingController(
    text: switch (widget.shortfall) {
      (minor: final minor, currency: final currency)
          when currency == widget.currency =>
        formatMinor(minor),
      _ => null,
    },
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _recharge() {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    // The website's RechargeDialog: a positive amount with at most two
    // decimals, otherwise this toast.
    final amount = parseTopUpAmount(_controller.text);
    if (amount == null) {
      ref.read(toasterProvider).info('Please enter a recharge amount'.tr());
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    final shortfall = widget.shortfall;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 0, 16.w, 12.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Top Up'.tr(),
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Close'.tr(),
                excludeSemantics: true,
                onTap: () => Navigator.of(context).maybePop(),
                child: GestureDetector(
                  key: const ValueKey('top-up-close'),
                  onTap: () => Navigator.of(context).maybePop(),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: SvgPicture.string(closeSvg, width: 18, height: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.w),
          Container(
            height: 54,
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            decoration: BoxDecoration(
              color: _fieldBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Text(
                  widget.currency,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    onSubmitted: (_) => _recharge(),
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: 'Custom recharge amount'.tr(),
                      hintStyle: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.placeholder,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (shortfall != null)
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(2.w, 8.w, 2.w, 0),
              child: Text(
                'Still needed for this order: {amount}'.tr(
                  namedArgs: {
                    'amount':
                        '${shortfall.currency} ${formatMinor(shortfall.minor)}',
                  },
                ),
                style: TextStyle(color: AppColors.subtle, fontSize: 11.sp),
              ),
            ),
          SizedBox(height: 18.w),
          Semantics(
            button: true,
            label: 'Recharge'.tr(),
            excludeSemantics: true,
            onTap: _recharge,
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _recharge,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  child: Text(
                    'Recharge'.tr(),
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
        ],
      ),
    );
  }
}
