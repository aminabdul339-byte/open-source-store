// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_transactions.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(WalletTransactions)
final walletTransactionsProvider = WalletTransactionsProvider._();

final class WalletTransactionsProvider
    extends
        $NotifierProvider<
          WalletTransactions,
          PagingState<int, WalletTransaction>
        > {
  WalletTransactionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'walletTransactionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$walletTransactionsHash();

  @$internal
  @override
  WalletTransactions create() => WalletTransactions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PagingState<int, WalletTransaction> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PagingState<int, WalletTransaction>>(
        value,
      ),
    );
  }
}

String _$walletTransactionsHash() =>
    r'edcd5f1dbc657df2dc374c8e491dea51a8f6f095';

abstract class _$WalletTransactions
    extends $Notifier<PagingState<int, WalletTransaction>> {
  PagingState<int, WalletTransaction> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              PagingState<int, WalletTransaction>,
              PagingState<int, WalletTransaction>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                PagingState<int, WalletTransaction>,
                PagingState<int, WalletTransaction>
              >,
              PagingState<int, WalletTransaction>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
