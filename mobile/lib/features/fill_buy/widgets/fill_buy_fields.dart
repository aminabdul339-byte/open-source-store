import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../../checkout/widgets/checkout_icons.dart';
import '../../shipments/widgets/dashed_box.dart';

const _fieldBorder = Color(0xFFD9E1EC);
const _labelColor = Color(0xFF1F2937);

String _svg(String body, {String stroke = '#98A2B3', double width = 2.4}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="$stroke" stroke-width="$width" stroke-linecap="round" '
    'stroke-linejoin="round">$body</svg>';

/// A white card with a small-caps heading (canvas section).
class FillBuySection extends StatelessWidget {
  const FillBuySection({
    super.key,
    required this.title,
    required this.children,
    this.hint,
  });

  final String title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16.w,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontSize: 12.sp,
                  letterSpacing: 0.72,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF8A94A6),
                ),
              ),
            ),
            if (hint != null)
              Text(
                hint!,
                style: TextStyle(fontSize: 11.sp, color: AppColors.subtle),
              ),
          ],
        ),
        ...children,
      ],
    ),
  );
}

/// A bold label over [child]; [required] adds the red asterisk.
class FillBuyLabeled extends StatelessWidget {
  const FillBuyLabeled({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final Widget child;
  final bool required;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8.w,
    children: [
      Text.rich(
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
          color: _labelColor,
        ),
      ),
      child,
    ],
  );
}

/// Canvas `.fld`: 44 high (taller when multi-line), 12 radius, red focus.
class FillBuyTextField extends StatelessWidget {
  const FillBuyTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.maxLength,
    this.minLines = 1,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final int minLines;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _fieldBorder),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      minLines: minLines,
      maxLines: minLines == 1 ? 1 : minLines + 2,
      keyboardType:
          keyboardType ?? (minLines > 1 ? TextInputType.multiline : null),
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      ],
      style: TextStyle(
        fontSize: 14.sp,
        height: minLines > 1 ? 1.5 : null,
        color: AppColors.ink,
      ),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        constraints: const BoxConstraints(minHeight: 44),
        hintText: hint,
        hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.placeholder),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14.w,
          vertical: minLines > 1 ? 11 : 10,
        ),
        filled: true,
        fillColor: AppColors.background,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}

/// The platform read from the link: green check, label, "from the link".
class FillBuyInferredPlatform extends StatelessWidget {
  const FillBuyInferredPlatform({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 44),
    padding: EdgeInsets.symmetric(horizontal: 14.w),
    decoration: BoxDecoration(
      color: AppColors.pageBackground,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      spacing: 8.w,
      children: [
        SvgPicture.string(
          _svg('<path d="m5 12 5 5 9-10"/>', stroke: '#067647'),
          width: 16.w,
          height: 16.w,
        ),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ),
        Flexible(
          child: Text(
            '· ${'from the link'.tr()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.sp, color: AppColors.subtle),
          ),
        ),
      ],
    ),
  );
}

/// The button that opens the platform sheet.
class FillBuyPlatformButton extends StatelessWidget {
  const FillBuyPlatformButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  /// The chosen platform, or null for the placeholder.
  final String? label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: AppColors.background,
      side: const BorderSide(color: _fieldBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w400),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label ?? 'Please select'.tr(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: label == null ? const Color(0xFFB8C1CC) : AppColors.text,
            ),
          ),
        ),
        SvgPicture.string(
          _svg('<path d="m6 9 6 6 6-6"/>'),
          width: 14.w,
          height: 14.w,
        ),
      ],
    ),
  );
}

/// Pick-one sheet of the platforms.
class FillBuyPlatformSheet extends StatelessWidget {
  const FillBuyPlatformSheet({
    super.key,
    required this.options,
    required this.selected,
  });

  final List<({String id, String label})> options;
  final String? selected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(16.w, 0, 16.w, 12.w),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(4.w, 4.w, 4.w, 8.w),
          child: Text(
            'Platform'.tr(),
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        for (final option in options)
          Semantics(
            checked: option.id == selected,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              onTap: () => Navigator.of(context).pop(option.id),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderHairline),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option.label,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: option.id == selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: option.id == selected
                              ? AppColors.primary
                              : AppColors.ink,
                        ),
                      ),
                    ),
                    if (option.id == selected)
                      SvgPicture.string(
                        _svg(
                          '<path d="m5 12 5 5 9-10"/>',
                          stroke: '#CF0C02',
                          width: 3,
                        ),
                        width: 18.w,
                        height: 18.w,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// One specification row: name, value, delete.
class FillBuySpecRow extends StatelessWidget {
  const FillBuySpecRow({
    super.key,
    required this.keyController,
    required this.valueController,
    required this.onDelete,
  });

  final TextEditingController keyController;
  final TextEditingController valueController;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8.w,
    children: [
      Expanded(
        child: FillBuyTextField(controller: keyController, hint: 'color'.tr()),
      ),
      Expanded(
        child: FillBuyTextField(controller: valueController, hint: 'red'.tr()),
      ),
      Semantics(
        button: true,
        label: 'delete'.tr(),
        excludeSemantics: true,
        child: InkWell(
          onTap: onDelete,
          customBorder: const CircleBorder(),
          child: Container(
            width: 36.w,
            height: 36.w,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.pageBackground,
              shape: BoxShape.circle,
            ),
            child: SvgPicture.string(
              _svg(
                '<path d="M3 6h18"/><path d="M8 6V4h8v2"/><path d="M19 6l-1 14H6L5 6"/>',
                stroke: '#6B7078',
                width: 2,
              ),
              width: 16.w,
              height: 16.w,
            ),
          ),
        ),
      ),
    ],
  );
}

class FillBuyAddSpecButton extends StatelessWidget {
  const FillBuyAddSpecButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Add specification'.tr(),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(17),
        child: DashedBox(
          color: _fieldBorder,
          radius: 17,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: SizedBox(
            height: 34,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6.w,
              children: [
                SvgPicture.string(
                  _svg('<path d="M12 5v14M5 12h14"/>', stroke: '#374151'),
                  width: 14.w,
                  height: 14.w,
                ),
                Text(
                  'Add specification'.tr(),
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.captionStrong,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The product image slot: add button, spinner while uploading, thumbnail.
class FillBuyImageSlot extends StatelessWidget {
  const FillBuyImageSlot({
    super.key,
    required this.bytes,
    required this.uploading,
    required this.onAdd,
    required this.onRemove,
  });

  final Uint8List? bytes;
  final bool uploading;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final side = 76.w;
    final image = bytes;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: image == null
          ? Semantics(
              button: true,
              enabled: !uploading,
              label: 'Add photo'.tr(),
              excludeSemantics: true,
              onTap: uploading ? null : onAdd,
              child: Opacity(
                opacity: uploading ? 0.5 : 1,
                child: InkWell(
                  onTap: uploading ? null : onAdd,
                  borderRadius: BorderRadius.circular(10),
                  child: DashedBox(
                    color: _fieldBorder,
                    radius: 10,
                    child: Container(
                      width: side,
                      height: side,
                      alignment: Alignment.center,
                      child: uploading
                          ? const AppSpinner(size: 22)
                          : SvgPicture.string(
                              _svg(
                                '<path d="M12 5v14M5 12h14"/>',
                                stroke: '#8A8F98',
                                width: 2,
                              ),
                              width: 22.w,
                              height: 22.w,
                            ),
                    ),
                  ),
                ),
              ),
            )
          : Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    image,
                    width: side,
                    height: side,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => SizedBox.square(
                      dimension: side,
                      child: const ColoredBox(
                        color: AppColors.placeholderSurface,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: -6,
                  end: -6,
                  child: Semantics(
                    button: true,
                    label: 'Remove image'.tr(),
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: onRemove,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0x99000000),
                          shape: BoxShape.circle,
                        ),
                        child: SvgPicture.string(
                          checkoutRemoveSvg,
                          width: 9,
                          height: 9,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Quantity stepper: minus, number, plus.
class FillBuyStepper extends StatelessWidget {
  const FillBuyStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, String glyph, int next, bool enabled) =>
        Semantics(
          button: true,
          enabled: enabled,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            onTap: enabled ? () => onChanged(next) : null,
            child: SizedBox(
              width: 40.w,
              height: 36,
              child: Center(
                child: Text(
                  glyph,
                  style: TextStyle(
                    fontSize: 18.sp,
                    color: enabled ? AppColors.ink : const Color(0xFFC4C8CE),
                  ),
                ),
              ),
            ),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: _fieldBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button('Decrease quantity'.tr(), '−', value - 1, value > min),
            Container(
              width: 44.w,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                border: Border.symmetric(
                  vertical: BorderSide(color: _fieldBorder),
                ),
              ),
              child: Text(
                '$value',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
              ),
            ),
            button('Increase quantity'.tr(), '+', value + 1, value < max),
          ],
        ),
      ),
    );
  }
}
