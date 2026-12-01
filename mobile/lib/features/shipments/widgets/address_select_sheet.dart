import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/addresses/models/address_response.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../addresses/data/addresses.dart';
import 'address_section.dart';
import 'shipment_icons.dart';
import 'shipment_radio_mark.dart';

sealed class AddressSheetResult {
  const AddressSheetResult();
}

final class AddressPicked extends AddressSheetResult {
  const AddressPicked(this.id);

  final String id;
}

final class AddressEditRequested extends AddressSheetResult {
  const AddressEditRequested(this.id);

  final String id;
}

final class AddressAddRequested extends AddressSheetResult {
  const AddressAddRequested();
}

Future<AddressSheetResult?> showAddressSelectSheet(
  BuildContext context, {
  required String? selectedId,
}) => showAppBottomSheet<AddressSheetResult>(
  context,
  showHandle: false,
  maxHeight: MediaQuery.sizeOf(context).height * .8,
  builder: (_) => _AddressSelectSheet(selectedId: selectedId),
);

class _AddressSelectSheet extends ConsumerWidget {
  const _AddressSelectSheet({required this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(52.w, 8.w, 52.w, 10.w),
              child: Column(
                spacing: 10.w,
                children: [
                  Container(
                    width: 36.w,
                    height: 4.w,
                    decoration: BoxDecoration(
                      color: AppColors.sheetHandle,
                      borderRadius: BorderRadius.circular(2.w),
                    ),
                  ),
                  Text(
                    'Shipping address'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              end: 6.w,
              bottom: 0,
              child: IconButton(
                tooltip: 'Close'.tr(),
                onPressed: Navigator.of(context).pop,
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                visualDensity: VisualDensity.standard,
                icon: SvgPicture.string(
                  closeSheetSvg,
                  width: 18.w,
                  height: 18.w,
                ),
              ),
            ),
          ],
        ),
        Flexible(
          child: ColoredBox(
            color: AppColors.pageBackground,
            child: addresses.when(
              skipLoadingOnRefresh: false,
              loading: () => const _SheetSkeleton(),
              error: (error, _) => SingleChildScrollView(
                child: ErrorState(
                  compact: true,
                  failure: error is ApiFailure ? error : null,
                  onRetry: () => ref.invalidate(addressesProvider),
                ),
              ),
              data: (items) => items.isEmpty
                  ? const SingleChildScrollView(child: _EmptyAddresses())
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 12.w,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => SizedBox(height: 10.w),
                      itemBuilder: (context, index) {
                        final address = items[index];
                        return _AddressOption(
                          address: address,
                          selected: address.id == selectedId,
                          onSelect: () =>
                              Navigator.of(context)
                                  .pop(AddressPicked(address.id)),
                          onEdit: () =>
                              Navigator.of(context)
                                  .pop(AddressEditRequested(address.id)),
                        );
                      },
                    ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16.w, 12.w, 16.w, 14.w),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borderHairline)),
          ),
          child: FilledButton.icon(
            onPressed: () =>
                Navigator.of(context).pop(const AddressAddRequested()),
            icon: SvgPicture.string(
              plusSvg('#FFFFFF'),
              width: 16.w,
              height: 16.w,
            ),
            label: Text('Add new address'.tr()),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              minimumSize: Size.fromHeight(46.w.clamp(44.0, 46.0)),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyAddresses extends StatelessWidget {
  const _EmptyAddresses();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: const BoxConstraints(minHeight: 300),
    padding: EdgeInsets.fromLTRB(24.w, 24.w, 24.w, 32.w),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88.w,
          height: 88.w,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.background,
            shape: BoxShape.circle,
          ),
          child: SvgPicture.string(
            emptyAddressMapSvg,
            width: 44.w,
            height: 44.w,
          ),
        ),
        SizedBox(height: 16.w),
        Text(
          'No saved addresses'.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        SizedBox(height: 6.w),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 240.w),
          child: Text(
            "Add a shipping address and we'll use it for this shipment.".tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp,
              height: 1.5,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SheetSkeleton extends StatelessWidget {
  const _SheetSkeleton();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.w),
    child: Semantics(
      label: 'Loading'.tr(),
      liveRegion: true,
      child: Column(
        spacing: 10.w,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 2; i++)
            Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12.w),
                border: Border.all(color: const Color(0xFFECEDF0)),
              ),
              child: Row(
                spacing: 12.w,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 20, height: 20.w, radius: 10.w),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        SkeletonBox(width: 164, height: 14),
                        SkeletonBox(width: 225, height: 12),
                      ],
                    ),
                  ),
                  SizedBox(width: 34.w),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _AddressOption extends StatelessWidget {
  const _AddressOption({
    required this.address,
    required this.selected,
    required this.onSelect,
    required this.onEdit,
  });

  final Address$Response address;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final incomplete = !isShippingAddressComplete(address);
    return Material(
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.w),
        side: BorderSide(
          width: selected ? 1.5 : 1,
          color: selected ? AppColors.primary : const Color(0xFFECEDF0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: AlignmentDirectional.centerEnd,
        children: [
          Semantics(
            checked: selected,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              onTap: onSelect,
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(14.w, 14.w, 52.w, 14.w),
                child: Row(
                  spacing: 12.w,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 2.w),
                      child: ShipmentRadioMark(selected: selected),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4.w,
                        children: [
                          ShippingAddressSummary(
                            address: address,
                            inSheet: true,
                          ),
                          if (address.isDefault || incomplete)
                            Wrap(
                              spacing: 6.w,
                              runSpacing: 4.w,
                              children: [
                                if (address.isDefault)
                                  _AddressTag(
                                    label: 'Default'.tr(),
                                    incomplete: false,
                                  ),
                                if (incomplete)
                                  _AddressTag(
                                    label: 'Incomplete'.tr(),
                                    incomplete: true,
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.only(end: 4.w),
            child: IconButton(
              tooltip: 'Edit Address'.tr(),
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              visualDensity: VisualDensity.standard,
              onPressed: onEdit,
              icon: SvgPicture.string(pencilGraySvg, width: 17.w, height: 17.w),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressTag extends StatelessWidget {
  const _AddressTag({required this.label, required this.incomplete});

  final String label;
  final bool incomplete;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 5.w),
    decoration: BoxDecoration(
      color: incomplete ? addressWarningBackground : null,
      borderRadius: BorderRadius.circular(4.w),
      border: incomplete ? null : Border.all(color: AppColors.primary),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 10.sp,
        height: incomplete ? 1.7 : 1.5,
        color: incomplete ? addressWarningInk : AppColors.primary,
      ),
    ),
  );
}
