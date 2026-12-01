import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../../../shared/widgets/error_state.dart';
import '../data/address_display.dart';
import '../data/addresses.dart';
import 'address_icons.dart';

Future<String?> showAddressPicker(
  BuildContext context, {
  required bool country,
  required String selected,
}) => showAppBottomSheet<String>(
  context,
  maxHeight: 600,
  showHandle: false,
  builder: (_) => _AddressPickerSheet(country: country, selected: selected),
);

class _AddressPickerSheet extends ConsumerStatefulWidget {
  const _AddressPickerSheet({required this.country, required this.selected});

  final bool country;
  final String selected;

  @override
  ConsumerState<_AddressPickerSheet> createState() =>
      _AddressPickerSheetState();
}

class _AddressPickerSheetState extends ConsumerState<_AddressPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final destinations = ref.watch(addressDestinationsProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8, 16.w, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36.w,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9DCE2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          SizedBox(height: 10.w),
          Padding(
            padding: EdgeInsets.fromLTRB(4.w, 4.w, 4.w, 8.w),
            child: Text(
              widget.country ? 'Country / Region'.tr() : 'Code'.tr(),
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          if (widget.country) ...[
            _CountrySearch(
              onChanged: (value) {
                setState(() => _query = value.toLowerCase());
              },
            ),
            SizedBox(height: 6.w),
          ],
          Expanded(
            child: destinations.when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: AppSpinner()),
              error: (error, _) => SingleChildScrollView(
                child: ErrorState(
                  compact: true,
                  failure: error as ApiFailure,
                  onRetry: () => ref.invalidate(addressDestinationsProvider),
                ),
              ),
              data: (countries) {
                final codes = {
                  for (final country in countries)
                    if (country.dial.isNotEmpty) country.dial,
                }.toList()..sort();
                final options = widget.country
                    ? [
                        for (final country in countries)
                          if (country.name.toLowerCase().contains(_query))
                            (value: country.code, label: country.name),
                      ]
                    : [for (final code in codes) (value: code, label: code)];
                if (options.isEmpty && widget.country) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.w),
                    child: Text(
                      'No results'.tr(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: AppColors.subtle,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final selected = option.value == widget.selected;
                    final primary = Theme.of(context).colorScheme.primary;
                    return Semantics(
                      checked: selected,
                      inMutuallyExclusiveGroup: true,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.borderHairline),
                          ),
                        ),
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(option.value),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 50),
                            padding: EdgeInsets.symmetric(horizontal: 4.w),
                            child: Row(
                              spacing: 10.w,
                              children: [
                                if (widget.country)
                                  ExcludeSemantics(
                                    child: SizedBox(
                                      width: 28.w,
                                      child: Text(
                                        countryFlagEmoji(option.value),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 20.sp,
                                          height: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    option.label,
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      color: selected ? primary : AppColors.ink,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  SvgPicture.string(
                                    addressCheckIcon,
                                    width: 18.w,
                                    height: 18.w,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CountrySearch extends StatelessWidget {
  const _CountrySearch({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF3F3F5),
    borderRadius: BorderRadius.circular(20),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      child: Row(
        spacing: 8.w,
        children: [
          SvgPicture.string(addressSearchIcon, width: 16.w, height: 16.w),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
              decoration: InputDecoration(
                constraints: const BoxConstraints(minHeight: 40),
                hintText: 'Search country'.tr(),
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
