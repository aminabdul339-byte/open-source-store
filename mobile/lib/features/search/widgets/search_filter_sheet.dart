import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_button.dart';
import '../data/search_query.dart';

// l10n-keys: "Service Guarantee", "Service Quality"
String _groupTitle(SearchFilterGroup group) => group.title.tr();

// l10n-keys: "Ships Today", "Curated", "Selection 1688", "Ships in 24 hrs", "Ships in 48 hrs", "7-Day No Reason Return", "Certified Factory"
String _optionLabel(SearchFilterOption option) => option.label.tr();

/// Opens the Filter sheet; resolves to the chosen [SearchRefinements]
/// (Confirm; Reset returns the defaults), or null when dismissed.
Future<SearchRefinements?> showSearchFilterSheet(
  BuildContext context,
  SearchRefinements current,
) => showAppBottomSheet<SearchRefinements>(
  context,
  showHandle: false,
  topRadius: 22,
  maxHeight: 640,
  builder: (_) => SearchFilterSheet(initial: current),
);

/// Filter sheet (canvas SearchImage): price range with High to low / Low to
/// High, the website's filter groups, Reset and Confirm. Edits are kept in
/// the sheet and applied on Confirm.
class SearchFilterSheet extends StatefulWidget {
  const SearchFilterSheet({super.key, required this.initial});

  final SearchRefinements initial;

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late final TextEditingController _min = TextEditingController(
    text: widget.initial.priceStart,
  );
  late final TextEditingController _max = TextEditingController(
    text: widget.initial.priceEnd,
  );
  late SearchSort _sort = widget.initial.sort;
  late Set<String> _filters = {...widget.initial.filters};

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _toggleSort(SearchSort sort) => setState(() => _sort = sort);

  void _toggleFilter(String value) => setState(() {
    _filters = _filters.contains(value)
        ? ({..._filters}..remove(value))
        : {..._filters, value};
  });

  void _confirm() => Navigator.of(context).pop(
    SearchRefinements(
      sort: _sort,
      priceStart: _min.text.trim(),
      priceEnd: _max.text.trim(),
      filters: _filters,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 16.w, 16.w, 12.w),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.borderHairline)),
          ),
          child: Text(
            'Filter'.tr(),
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Label('Price'.tr()),
                SizedBox(height: 8.w),
                Row(
                  children: [
                    Expanded(
                      child: _PriceField(
                        controller: _min,
                        hint: 'Minimum Price'.tr(),
                      ),
                    ),
                    SizedBox(
                      width: 12.w,
                      child: const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFD6DCE3),
                      ),
                    ),
                    Expanded(
                      child: _PriceField(
                        controller: _max,
                        hint: 'Maximum Price'.tr(),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.w),
                Row(
                  children: [
                    Expanded(
                      child: _SortButton(
                        label: 'High to low'.tr(),
                        selected: _sort == SearchSort.priceDesc,
                        onTap: () => _toggleSort(SearchSort.priceDesc),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _SortButton(
                        label: 'Low to High'.tr(),
                        selected: _sort == SearchSort.priceAsc,
                        onTap: () => _toggleSort(SearchSort.priceAsc),
                      ),
                    ),
                  ],
                ),
                for (final group in searchFilterGroups) ...[
                  SizedBox(height: 18.w),
                  _Label(_groupTitle(group)),
                  SizedBox(height: 8.w),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.w,
                    children: [
                      for (final option in group.options)
                        _Chip(
                          label: _optionLabel(option),
                          selected: _filters.contains(option.value),
                          onTap: () => _toggleFilter(option.value),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 8.w, 16.w, 0),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borderHairline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Reset'.tr(),
                  onPressed: () =>
                      Navigator.of(context).pop(SearchRefinements.none),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: PrimaryButton(
                  label: 'Confirm'.tr(),
                  onPressed: _confirm,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 13.sp, color: const Color(0xFF666666)),
  );
}

class _PriceField extends StatelessWidget {
  const _PriceField({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          LengthLimitingTextInputFormatter(10),
        ],
        cursorColor: AppColors.primary,
        style: TextStyle(fontSize: 13.sp, color: AppColors.ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13.sp, color: AppColors.subtle),
          isDense: true,
          filled: true,
          fillColor: const Color(0xFFF3F3F5),
          contentPadding: EdgeInsets.symmetric(horizontal: 12.w),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : const Color(0xFFF0F0F0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.onPrimary : AppColors.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFFF1EF) : AppColors.background,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE6E8EB),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: selected ? AppColors.primary : const Color(0xFF4A4F57),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
