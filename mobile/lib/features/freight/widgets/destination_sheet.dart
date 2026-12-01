import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/shipping_estimates/models/country.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../addresses/data/address_display.dart';
import 'freight_icons.dart';

/// The destination sheet: searchable countries with flags. Resolves to the
/// picked country code, or null when dismissed.
Future<String?> showDestinationSheet(
  BuildContext context, {
  required List<Country> countries,
  required String selected,
}) => showAppBottomSheet<String>(
  context,
  maxHeight: 600,
  showHandle: false,
  builder: (_) => _DestinationSheet(countries: countries, selected: selected),
);

class _DestinationSheet extends StatefulWidget {
  const _DestinationSheet({required this.countries, required this.selected});

  final List<Country> countries;
  final String selected;

  @override
  State<_DestinationSheet> createState() => _DestinationSheetState();
}

class _DestinationSheetState extends State<_DestinationSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final options = [
      for (final country in widget.countries)
        if (query.isEmpty || country.name.toLowerCase().contains(query))
          country,
    ];
    final primary = Theme.of(context).colorScheme.primary;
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
            child: Semantics(
              header: true,
              child: Text(
                'Select destination'.tr(),
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          Material(
            color: const Color(0xFFF3F3F5),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              child: Row(
                spacing: 8.w,
                children: [
                  ExcludeSemantics(
                    child: SvgPicture.string(
                      freightSearchIcon,
                      width: 16.w,
                      height: 16.w,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                      decoration: InputDecoration(
                        constraints: const BoxConstraints(minHeight: 40),
                        hintText: 'Search by country name'.tr(),
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 6.w),
          Expanded(
            child: options.isEmpty
                ? Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 24.w,
                      ),
                      child: Text(
                        'No matching countries'.tr(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.subtle,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final country = options[index];
                      final selected = country.code == widget.selected;
                      return Semantics(
                        checked: selected,
                        inMutuallyExclusiveGroup: true,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.borderHairline,
                              ),
                            ),
                          ),
                          child: InkWell(
                            onTap: () =>
                                Navigator.of(context).pop(country.code),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 50),
                              padding: EdgeInsets.symmetric(horizontal: 4.w),
                              child: Row(
                                spacing: 10.w,
                                children: [
                                  ExcludeSemantics(
                                    child: SizedBox(
                                      width: 28.w,
                                      child: Text(
                                        countryFlagEmoji(country.code),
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
                                      country.name,
                                      style: TextStyle(
                                        fontSize: 15.sp,
                                        color: selected
                                            ? primary
                                            : AppColors.ink,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    SvgPicture.string(
                                      freightCheckIcon,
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
                  ),
          ),
        ],
      ),
    );
  }
}
