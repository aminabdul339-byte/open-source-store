import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/currency/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../data/me_summary.dart';
import 'me_icons.dart';

const _tileBackground = Color(0xFFFFF1E8);
const _cardEnd = Color(0xFFFFF4EC);

/// Customer wallet balance with a Top Up button. Tapping the card opens the
/// transaction history (M3); a failed balance shows a retry instead of an
/// amount.
class MeWalletCard extends StatelessWidget {
  const MeWalletCard({
    super.key,
    required this.wallet,
    required this.onOpen,
    required this.onTopUp,
    required this.onRetry,
  });

  final AsyncValue<MeWallet?> wallet;
  final VoidCallback onOpen;
  final VoidCallback onTopUp;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final data = wallet.value;
    final failed = data == null && wallet.hasError && !wallet.isLoading;
    final Widget amount;
    if (data != null) {
      amount = Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            data.currency,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              formatMinor(data.balanceMinor),
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.24,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      );
    } else if (failed) {
      amount = GestureDetector(
        onTap: onRetry,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            'Try again'.tr(),
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    } else {
      // Nothing known yet (first load for this account): 0.00 in the
      // amount's style, no currency guessed. The value replaces it.
      amount = Text(
        formatMinor(0),
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontSize: 24.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.24,
          color: AppColors.ink,
        ),
      );
    }
    final canTopUp = data != null;
    return Semantics(
      button: true,
      label: 'Wallet balance'.tr(),
      container: true,
      // The shadow sits outside the Material: ink is clipped to the
      // Material's rectangle, which cut the blur into square grey corners.
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F1E140A),
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment(-0.7, -1),
                end: Alignment(0.7, 1),
                colors: [AppColors.background, AppColors.background, _cardEnd],
                stops: [0, 0.55, 1],
              ),
            ),
            child: InkWell(
              onTap: onOpen,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(16.w, 14, 14.w, 14),
                child: Row(
                  children: [
                    Container(
                      width: 44.w,
                      height: 44.w,
                      decoration: BoxDecoration(
                        color: _tileBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: SvgPicture.string(
                        walletSvg,
                        width: 26.w,
                        height: 26.w,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'Wallet balance'.tr(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5.sp,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                              SizedBox(width: 2.w),
                              SvgPicture.string(
                                walletChevronSvg,
                                width: 12,
                                height: 12,
                                matchTextDirection: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          amount,
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    _TopUpButton(onTap: canTopUp ? onTopUp : null),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopUpButton extends StatelessWidget {
  const _TopUpButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'Top Up'.tr(),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: onTap == null ? AppColors.primaryDisabled : AppColors.primary,
        borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 34,
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            alignment: Alignment.center,
            child: Text(
              'Top Up'.tr(),
              maxLines: 1,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
