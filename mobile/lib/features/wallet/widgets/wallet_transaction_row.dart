import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/workspace/models/wallet_transaction.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../data/wallet_transaction_display.dart';

const _credit = Color(0xFF00A046);
const _debit = Color(0xFFCF1322);

const _iconStart =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke-width="2" stroke-linecap="round"';
const _topUpSvg =
    '$_iconStart stroke="#00A046"><path d="M12 5v14M5 12h14"/></svg>';
const _refundSvg =
    '$_iconStart stroke="#1677FF" stroke-linejoin="round">'
    '<path d="M3 12a9 9 0 0 1 15-6.7L21 8"/><path d="M21 3v5h-5"/>'
    '<path d="M21 12a9 9 0 0 1-15 6.7L3 16"/><path d="M8 16H3v5"/></svg>';

String _bagSvg(String stroke) =>
    '$_iconStart stroke="$stroke" stroke-linejoin="round">'
    '<path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/>'
    '<path d="M3 6h18"/><path d="M16 10a4 4 0 0 1-8 0"/></svg>';

final _transactionDate = DateFormat('yyyy-MM-dd HH:mm:ss', 'en');

class WalletTransactionRow extends StatelessWidget {
  const WalletTransactionRow({
    super.key,
    required this.transaction,
    required this.first,
    required this.last,
    required this.receiptBusy,
    required this.onReceipt,
  });

  final WalletTransaction transaction;
  final bool first;
  final bool last;
  final bool receiptBusy;
  final void Function(Rect origin) onReceipt;

  @override
  Widget build(BuildContext context) {
    final kind = WalletTransactionKind.fromType(transaction.type);
    final (svg, background) = switch (kind) {
      WalletTransactionKind.topUp => (_topUpSvg, const Color(0xFFE6F7ED)),
      WalletTransactionKind.refund => (_refundSvg, const Color(0xFFE6F4FF)),
      WalletTransactionKind.purchase || WalletTransactionKind.shipment => (
        _bagSvg('#CF1322'),
        const Color(0xFFFEECEC),
      ),
      WalletTransactionKind.other => (
        _bagSvg('#999999'),
        const Color(0xFFF5F5F5),
      ),
    };
    final reference = transaction.referenceId;
    final minor = transaction.amountFen;
    final detailStyle = TextStyle(fontSize: 12.sp, color: AppColors.faint);
    final radius = Radius.circular(12.w);

    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: first ? radius : Radius.zero,
        bottom: last ? radius : Radius.zero,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: background,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: ExcludeSemantics(
                    child: SvgPicture.string(svg, width: 20.w, height: 20.w),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kind.label(transaction.type),
                        style: TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _transactionDate.format(
                          transaction.createdAt.toLocal(),
                        ),
                        style: detailStyle,
                        textDirection: TextDirection.ltr,
                      ),
                      Text(
                        reference == null || reference.isEmpty
                            ? '-'
                            : reference,
                        style: detailStyle,
                        textDirection: TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatWalletTransactionAmount(
                          minor,
                          transaction.currency,
                        ),
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: minor >= 0 ? _credit : _debit,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (kind == WalletTransactionKind.topUp && minor > 0)
                        _ReceiptLink(busy: receiptBusy, onTap: onReceipt),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptLink extends StatelessWidget {
  const _ReceiptLink({required this.busy, required this.onTap});

  final bool busy;
  final void Function(Rect origin) onTap;

  @override
  Widget build(BuildContext context) {
    final label = 'Payment receipt'.tr();
    void share() {
      final box = context.findRenderObject()! as RenderBox;
      onTap(box.localToGlobal(Offset.zero) & box.size);
    }

    return Semantics(
      link: true,
      enabled: !busy,
      liveRegion: busy,
      label: label,
      excludeSemantics: true,
      onTap: busy ? null : share,
      child: Opacity(
        opacity: busy ? 0.5 : 1,
        child: InkWell(
          onTap: busy ? null : share,
          child: busy
              ? const AppSpinner(size: 16)
              : Text(
                  label,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColors.primary,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primary,
                  ),
                ),
        ),
      ),
    );
  }
}
