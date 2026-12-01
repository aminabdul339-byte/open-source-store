import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/dio_provider.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/list/refresh_header.dart';
import '../../shared/widgets/app_confirm_dialog.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import 'data/addresses.dart';
import 'widgets/address_card.dart';
import 'widgets/address_icons.dart';

class AddressesPage extends ConsumerStatefulWidget {
  const AddressesPage({super.key});

  @override
  ConsumerState<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends ConsumerState<AddressesPage> {
  bool _deleting = false;

  Future<void> _refresh() async {
    try {
      ref.invalidate(addressesProvider);
      await ref.read(addressesProvider.future);
    } on ApiFailure {
      // The provider exposes the failure to the list and its retry button.
    }
  }

  Future<void> _delete(String id) async {
    if (_deleting) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Are you sure you want to delete this address?'.tr(),
      message: 'This action cannot be undone'.tr(),
      confirmLabel: 'Delete'.tr(),
    );
    if (!mounted || !confirmed || _deleting) return;

    setState(() => _deleting = true);
    try {
      final client = ref.read(apiProvider).addresses;
      await guardApi(() => client.deleteAddress(id: id));
      if (!mounted) return;
      ref.read(toasterProvider).success('Address deleted successfully'.tr());
      await _refresh();
    } on ApiFailure catch (failure) {
      if (mounted) {
        ref
            .read(toasterProvider)
            .error(
              failure.messageWithFallback(
                'Failed to delete address, please try again'.tr(),
              ),
            );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final addresses = ref.watch(addressesProvider);
    final primary = Theme.of(context).colorScheme.primary;
    final addEnabled = !addresses.hasError && !_deleting;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Shipping Address'.tr(),
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const MeRoute().go(context);
              }
            },
          ),
          Expanded(
            child: CustomScrollView(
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
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(12.w, 12.w, 12.w, 16.w),
                  sliver: addresses.when(
                    loading: () =>
                        const SliverToBoxAdapter(child: AddressCardsSkeleton()),
                    error: (error, _) => SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorState(
                        onRetry: _refresh,
                        failure: error is ApiFailure ? error : null,
                      ),
                    ),
                    data: (items) => items.isEmpty
                        ? SliverToBoxAdapter(
                            child: EmptyState(
                              illustration: EmptyIllustration.addresses,
                              caption: 'No saved addresses'.tr(),
                            ),
                          )
                        : SliverList.separated(
                            itemCount: items.length,
                            separatorBuilder: (_, _) => SizedBox(height: 12.w),
                            itemBuilder: (context, index) {
                              final address = items[index];
                              return AddressCard(
                                key: ValueKey(address.id),
                                address: address,
                                onEdit: _deleting
                                    ? null
                                    : () =>
                                          AddressFormRoute(id: address.id)
                                              .push<void>(context),
                                onDelete: _deleting
                                    ? null
                                    : () => _delete(address.id),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: addresses.hasValue
          ? ColoredBox(
              color: AppColors.background,
              child: SafeArea(
                minimum: EdgeInsets.fromLTRB(8.w, 12.w, 8.w, 24),
                child: FilledButton(
                  onPressed: addEnabled
                      ? () => const AddressFormRoute().push<void>(context)
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: primary,
                    disabledBackgroundColor: primary.withValues(alpha: 0.5),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    textStyle: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8.w,
                    children: [
                      SvgPicture.string(
                        addressAddIcon,
                        width: 20.w,
                        height: 20.w,
                      ),
                      Flexible(
                        child: Text(
                          'Add shipping address'.tr(),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
