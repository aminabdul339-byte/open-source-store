import 'dart:async';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/router.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/dio_provider.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/external_actions.dart';
import '../../core/ui/toaster.dart';
import '../../gen/workspace/models/wallet_transaction.dart';
import '../../shared/list/paged_list_view.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import 'data/wallet_transactions.dart';
import 'widgets/wallet_transaction_row.dart';

class WalletTransactionsPage extends ConsumerStatefulWidget {
  const WalletTransactionsPage({super.key, this.topUpPending = false});

  final bool topUpPending;

  @override
  ConsumerState<WalletTransactionsPage> createState() =>
      _WalletTransactionsPageState();
}

class _WalletTransactionsPageState
    extends ConsumerState<WalletTransactionsPage> {
  String? _busyReceiptId;

  Future<void> _refresh(WalletTransactions notifier) async {
    try {
      await notifier.refresh();
    } on ApiFailure catch (failure) {
      if (mounted) ref.read(toasterProvider).error(failure.message);
    }
  }

  Future<void> _openReceipt(String id, Rect origin) async {
    if (_busyReceiptId != null) return;
    setState(() => _busyReceiptId = id);
    try {
      final bytes = await ref
          .read(apiProvider)
          .files
          .downloadWalletReceipt(id: id);
      if (!mounted) return;
      final file = XFile.fromData(
        Uint8List.fromList(bytes),
        mimeType: 'application/pdf',
      );
      await ref.read(systemFileShareProvider)(
        file,
        fileName: 'wallet-receipt-${Uri.encodeComponent(id)}.pdf',
        origin: origin,
      );
    } on Object catch (error) {
      if (mounted) ref.read(toasterProvider).error(mapApiError(error).message);
    } finally {
      if (mounted) setState(() => _busyReceiptId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final signedIn = ref.watch(sessionProvider) is SignedIn;
    final paging = signedIn ? ref.watch(walletTransactionsProvider) : null;
    final count =
        paging?.pages.fold(0, (count, page) => count + page.length) ?? 0;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Transaction History'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const MeRoute().go(context);
              }
            },
          ),
          if (paging != null)
            Expanded(
              child: PagedListView<WalletTransaction>(
                state: paging,
                fetchNextPage: () => unawaited(
                  ref.read(walletTransactionsProvider.notifier).fetchNextPage(),
                ),
                onRefresh: () =>
                    _refresh(ref.read(walletTransactionsProvider.notifier)),
                leadingSliver: widget.topUpPending
                    ? const SliverToBoxAdapter(child: _PendingBanner())
                    : null,
                shrinkWrapFirstPageIndicators: true,
                firstLoadBuilder: (_) => const WalletTransactionsSkeleton(),
                emptyBuilder: (_) => DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12.w),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 40),
                    child: EmptyState(
                      illustration: EmptyIllustration.wallet,
                      caption: 'No wallet transactions'.tr(),
                    ),
                  ),
                ),
                itemBuilder: (_, transaction, index) => WalletTransactionRow(
                  transaction: transaction,
                  first: index == 0,
                  last: index == count - 1,
                  receiptBusy: transaction.id == _busyReceiptId,
                  onReceipt: (origin) =>
                      unawaited(_openReceipt(transaction.id, origin)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PendingBanner extends StatelessWidget {
  const _PendingBanner();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(12.w, 12.w, 12.w, 0),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7EC),
        borderRadius: BorderRadius.circular(12.w),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10),
        child: Semantics(
          liveRegion: true,
          child: Text(
            'Card top-up is awaiting confirmation'.tr(),
            style: TextStyle(fontSize: 13.sp, color: const Color(0xFF7C4A12)),
          ),
        ),
      ),
    ),
  );
}

class WalletTransactionsSkeleton extends StatelessWidget {
  const WalletTransactionsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12.w),
    child: ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          for (var i = 0; i < 6; i++)
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Row(
                  children: [
                    SkeletonBox(width: 40, height: 40.w, radius: 20.w),
                    SizedBox(width: 12.w),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 96, height: 14),
                          SizedBox(height: 8),
                          SkeletonBox(width: 128, height: 11),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    const SkeletonBox(width: 64, height: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
