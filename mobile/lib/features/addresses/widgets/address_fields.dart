import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import 'address_icons.dart';

const _fieldBorder = Color(0xFFD9E1EC);
const _fieldText = Color(0xFF344054);
const _placeholder = Color(0xFFB8C1CC);

class AddressSection extends StatelessWidget {
  const AddressSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16.w),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16.w,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 12.sp,
            letterSpacing: 0.72.w,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF8A94A6),
          ),
        ),
        ...children,
      ],
    ),
  );
}

class AddressFieldGroup extends StatelessWidget {
  const AddressFieldGroup({
    super.key,
    required this.label,
    required this.child,
    this.requiredMark = false,
  });

  final String label;
  final Widget child;
  final bool requiredMark;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8.w,
    children: [
      Text.rich(
        TextSpan(
          children: [
            if (requiredMark)
              TextSpan(
                text: '* ',
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            TextSpan(text: label),
          ],
        ),
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1F2937),
        ),
      ),
      child,
    ],
  );
}

class AddressTextInput extends StatelessWidget {
  const AddressTextInput({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLength,
    this.autofillHint,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hint;
  final int? maxLength;
  final String? autofillHint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.w),
      borderSide: const BorderSide(color: _fieldBorder),
    );
    return TextField(
      controller: controller,
      style: TextStyle(fontSize: 14.sp, color: _fieldText),
      keyboardType: keyboardType,
      maxLength: maxLength,
      buildCounter: (
        _, {
        required currentLength,
        required isFocused,
        maxLength,
      }) => null,
      autofillHints: [?autofillHint],
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        constraints: const BoxConstraints(minHeight: 44),
        hintText: hint,
        hintStyle: TextStyle(fontSize: 14.sp, color: _placeholder),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10),
        filled: true,
        fillColor: AppColors.background,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

class AddressPickerField extends StatelessWidget {
  const AddressPickerField({
    super.key,
    required this.value,
    required this.placeholder,
    required this.onPressed,
  });

  final String value;
  final String placeholder;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: value.isEmpty ? _placeholder : _fieldText,
      backgroundColor: AppColors.background,
      side: const BorderSide(color: _fieldBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.w)),
      textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w400),
    ),
    child: Row(
      spacing: 4.w,
      children: [
        Expanded(
          child: Text(
            value.isEmpty ? placeholder : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SvgPicture.string(addressDropdownIcon, width: 14.w, height: 14.w),
      ],
    ),
  );
}

class AddressDefaultSwitch extends StatelessWidget {
  const AddressDefaultSwitch({
    super.key,
    required this.value,
    required this.label,
    required this.description,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final String description;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.background,
    borderRadius: BorderRadius.circular(16.w),
    child: Semantics(
      label: label,
      hint: description,
      toggled: value,
      onTap: () => onChanged(!value),
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(16.w),
          onTap: () => onChanged(!value),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
            child: Row(
              spacing: 12.w,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475467),
                        ),
                      ),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFF98A2B3),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 44.w,
                  height: 26,
                  padding: EdgeInsets.all(2.w),
                  alignment: value
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  decoration: BoxDecoration(
                    color: value
                        ? Theme.of(context).colorScheme.primary
                        : const Color(0xFFD0D5DD),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Container(
                    width: 22.w,
                    height: 22.w,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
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

class AddressFormFooter extends StatelessWidget {
  const AddressFormFooter({
    super.key,
    required this.saveLabel,
    this.onSave,
    this.saving = false,
  });

  final String saveLabel;
  final VoidCallback? onSave;

  /// While saving: disabled look, a white spinner, the label kept in layout.
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14.w),
    );
    final textStyle = TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
      ),
      child: SafeArea(
        minimum: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 26),
        child: FilledButton(
          onPressed: saving ? null : onSave,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            backgroundColor: primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: primary.withValues(alpha: 0.5),
            disabledForegroundColor: Colors.white,
            shape: shape,
            textStyle: textStyle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Visibility(
                visible: !saving,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Text(saveLabel, textAlign: TextAlign.center),
              ),
              if (saving)
                SizedBox.square(
                  dimension: 18.w,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onPrimary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
