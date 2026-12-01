import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../gen/shipping_estimates/models/calculator_options_attributes_item.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../addresses/data/address_display.dart';
import 'freight_icons.dart';

const _labelColor = Color(0xFF8A94A6);
const _fieldLabel = Color(0xFF1F2937);
const _typeChipHeight = 36.0;

/// White rounded card of the form (canvas: radius 16, padding 16).
class FreightCard extends StatelessWidget {
  const FreightCard({super.key, required this.gap, required this.children});

  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap.w,
        children: children,
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 12.sp,
      fontWeight: FontWeight.w700,
      letterSpacing: 12 * 0.06,
      color: _labelColor,
    ),
  );
}

/// "Estimates are not available" notice (canvas `unavailable`), showing the
/// server's message.
class FreightNotice extends StatelessWidget {
  const FreightNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7EC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10.w,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: ExcludeSemantics(
                child: SvgPicture.string(
                  freightInfoIcon,
                  width: 18.w,
                  height: 18.w,
                ),
              ),
            ),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 13.sp,
                  height: 1.5,
                  color: const Color(0xFF7C4A12),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The Destination card: one field opening the destination sheet.
class DestinationCard extends StatelessWidget {
  const DestinationCard({
    super.key,
    required this.countryCode,
    required this.countryName,
    required this.onTap,
  });

  final String countryCode;
  final String countryName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chosen = countryName.isNotEmpty;
    final flag = chosen ? countryFlagEmoji(countryCode) : '';
    return FreightCard(
      gap: 12,
      children: [
        _SectionLabel('Destination'.tr()),
        Semantics(
          button: true,
          label: 'Select destination country'.tr(),
          value: chosen ? countryName : null,
          excludeSemantics: true,
          onTap: onTap,
          child: Material(
            color: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: chosen ? AppColors.border : const Color(0xFFD9E1EC),
                width: 1.5,
              ),
            ),
            child: InkWell(
              customBorder: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: Row(
                  spacing: 10.w,
                  children: [
                    Expanded(
                      child: Text(
                        chosen
                            ? (flag.isEmpty
                                  ? countryName
                                  : '$flag $countryName')
                            : 'Select destination'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                          color: chosen
                              ? AppColors.text
                              : const Color(0xFFB8C1CC),
                        ),
                      ),
                    ),
                    SvgPicture.string(
                      freightChevronDownIcon,
                      width: 14.w,
                      height: 14.w,
                      matchTextDirection: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The Parcel card: product type, weight and the optional size.
class ParcelCard extends StatelessWidget {
  const ParcelCard({
    super.key,
    required this.attributes,
    required this.attribute,
    required this.onAttribute,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
  });

  /// Null until the options load.
  final List<CalculatorOptionsAttributesItem>? attributes;
  final String attribute;
  final ValueChanged<String> onAttribute;
  final TextEditingController weight;
  final TextEditingController length;
  final TextEditingController width;
  final TextEditingController height;

  @override
  Widget build(BuildContext context) => FreightCard(
    gap: 16,
    children: [
      _SectionLabel('Parcel'.tr()),
      _Field(
        label: 'Product Type'.tr(),
        required: true,
        child: Semantics(
          container: true,
          label: 'Product Type'.tr(),
          child: Wrap(
            spacing: 8.w,
            runSpacing: 8.w,
            children: [
              if (attributes case final items?)
                for (final item in items)
                  _TypeChip(
                    label: item.name,
                    selected: item.code == attribute,
                    onTap: () => onAttribute(item.code),
                  )
              else
                for (final width in const [106.0, 124.0, 110.0])
                  SkeletonBox(
                    width: width,
                    height: _typeChipHeight,
                    radius: _typeChipHeight / 2,
                  ),
            ],
          ),
        ),
      ),
      _Field(
        label: 'Weight'.tr(),
        required: true,
        child: UnitField(
          controller: weight,
          hint: 'Enter weight'.tr(),
          unit: 'kg',
          semanticLabel: 'Weight'.tr(),
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 8.w,
            children: [
              Text(
                'Size'.tr(),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _fieldLabel,
                ),
              ),
              Expanded(
                child: Text(
                  'Optional · all three or none'.tr(),
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11.5.sp, color: AppColors.subtle),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.w),
          Row(
            spacing: 8.w,
            children: [
              Expanded(
                child: UnitField(
                  controller: length,
                  hint: 'Length'.tr(),
                  unit: 'cm',
                  small: true,
                  semanticLabel: '${'Length'.tr()} (cm)',
                ),
              ),
              Expanded(
                child: UnitField(
                  controller: width,
                  hint: 'Width'.tr(),
                  unit: 'cm',
                  small: true,
                  semanticLabel: '${'Width'.tr()} (cm)',
                ),
              ),
              Expanded(
                child: UnitField(
                  controller: height,
                  hint: 'Height'.tr(),
                  unit: 'cm',
                  small: true,
                  semanticLabel: '${'Height'.tr()} (cm)',
                ),
              ),
            ],
          ),
          SizedBox(height: 8.w),
          Text(
            'Large, light parcels may be charged by volume weight.'.tr(),
            style: TextStyle(
              fontSize: 11.5.sp,
              height: 1.5,
              color: AppColors.subtle,
            ),
          ),
        ],
      ),
    ],
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final bool required;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.only(bottom: 8.w),
        child: Text.rich(
          TextSpan(
            children: [
              if (required)
                const TextSpan(
                  text: '* ',
                  style: TextStyle(color: AppColors.primary),
                ),
              TextSpan(text: label),
            ],
          ),
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w700,
            color: _fieldLabel,
          ),
        ),
      ),
      child,
    ],
  );
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    checked: selected,
    inMutuallyExclusiveGroup: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: selected ? const Color(0xFFFFF1F0) : AppColors.background,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: _typeChipHeight),
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.captionStrong,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A number field with its unit at the end (canvas `.unit`: 46 high, radius
/// 12, red focus ring), decimal keyboard.
class UnitField extends StatefulWidget {
  const UnitField({
    super.key,
    required this.controller,
    required this.hint,
    required this.unit,
    required this.semanticLabel,
    this.small = false,
  });

  final TextEditingController controller;
  final String hint;
  final String unit;
  final String semanticLabel;

  /// The size row: 12px unit.
  final bool small;

  @override
  State<UnitField> createState() => _UnitFieldState();
}

class _UnitFieldState extends State<UnitField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focused ? AppColors.primary : const Color(0xFFD9E1EC),
        ),
        boxShadow: focused
            ? const [BoxShadow(color: Color(0x1FCF0C02), spreadRadius: 3)]
            : null,
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: 14.w,
          end: (widget.small ? 12 : 14).w,
        ),
        child: Row(
          spacing: 6.w,
          children: [
            Expanded(
              child: Semantics(
                label: widget.semanticLabel,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  textInputAction: TextInputAction.next,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w400,
                      color: AppColors.placeholder,
                    ),
                    constraints: const BoxConstraints(minHeight: 44),
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: Text(
                widget.unit,
                style: TextStyle(
                  fontSize: (widget.small ? 12 : 13).sp,
                  color: AppColors.subtle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
