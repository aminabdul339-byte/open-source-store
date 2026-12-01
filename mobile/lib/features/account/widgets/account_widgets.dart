import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_header.dart';

/// Canvas disabled colour of the footer button.
const _disabledButton = Color(0xFFD1D5DB);

/// Header, scrolling body and an optional pinned [footer] (Settings,
/// Change Password and Change Email canvases).
class AccountScaffold extends StatelessWidget {
  const AccountScaffold({
    super.key,
    required this.title,
    required this.children,
    this.footer,
    this.padding,
    this.spacing = 0,
  });

  final String title;
  final List<Widget> children;
  final Widget? footer;
  final EdgeInsetsGeometry? padding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(title: title),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: padding ?? EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing,
                children: children,
              ),
            ),
          ),
          ?footer,
        ],
      ),
    );
  }
}

/// White card with 12 radius and 16 padding holding the form fields.
class AccountFormCard extends StatelessWidget {
  const AccountFormCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16.w,
      children: children,
    ),
  );
}

/// Intro line under the header (12 / 1.5, #64748B).
class AccountHint extends StatelessWidget {
  const AccountHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12.sp,
      height: 1.5,
      color: const Color(0xFF64748B),
    ),
  );
}

/// Label above a field: 14, with the red `*` for required ones.
class AccountField extends StatelessWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.child,
    this.markColor = AppColors.primary,
  });

  final String label;
  final Widget child;

  /// Colour of the `*`; the canvas uses pure red on the email fields.
  final Color markColor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8.w,
    children: [
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '* ',
              style: TextStyle(color: markColor),
            ),
            TextSpan(text: label),
          ],
        ),
        style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
      ),
      child,
    ],
  );
}

/// Canvas `.inp` as used here: 44 high, radius 8, 1px #E2E4F0 border and a
/// red ring on focus. Text stays left-to-right (passwords, emails, codes).
class AccountInput extends StatefulWidget {
  const AccountInput({
    super.key,
    required this.controller,
    this.hint = '',
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.bare = false,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  /// No border / radius: the field sits inside another bordered row (the
  /// verification-code input).
  final bool bare;

  @override
  State<AccountInput> createState() => _AccountInputState();
}

class _AccountInputState extends State<AccountInput> {
  final _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus != _focused) {
        setState(() => _focused = _focus.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      obscureText: widget.obscure,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      cursorColor: AppColors.primary,
      style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintText: widget.hint,
        hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.placeholder),
      ),
    );
    final content = Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        child: Align(alignment: Alignment.centerLeft, child: field),
      ),
    );
    if (widget.bare) return SizedBox(height: 44, child: content);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _focused ? AppColors.primary : AppColors.border,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
      child: content,
    );
  }
}

/// Pinned white bar with the full-width pill button (44 high, radius 22).
/// [onPressed] null renders the grey disabled state.
class AccountFooterButton extends StatelessWidget {
  const AccountFooterButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16.w,
          14,
          16.w,
          bottom > 0 ? bottom : 14,
        ),
        child: Semantics(
          button: true,
          enabled: enabled,
          label: label,
          excludeSemantics: true,
          onTap: onPressed,
          child: Material(
            color: enabled ? AppColors.primary : _disabledButton,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                height: 44,
                width: double.infinity,
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Code input with the "Get verification code" / countdown action on its
/// right, inside one bordered row.
class AccountCodeRow extends StatelessWidget {
  const AccountCodeRow({
    super.key,
    required this.controller,
    required this.countdown,
    required this.sending,
    required this.disabled,
    required this.onChanged,
    required this.onGetCode,
  });

  final TextEditingController controller;
  final int countdown;
  final bool sending;
  final bool disabled;
  final VoidCallback onChanged;
  final VoidCallback onGetCode;

  @override
  Widget build(BuildContext context) {
    final locked = countdown > 0 || sending || disabled;
    final label = sending
        ? 'Sending'.tr()
        : countdown > 0
        ? '{seconds}s'.tr(namedArgs: {'seconds': '$countdown'})
        : 'Get verification code'.tr();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: AccountInput(
              controller: controller,
              hint: 'Please enter the verification code'.tr(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onChanged: (_) => onChanged(),
              bare: true,
            ),
          ),
          Container(width: 1, height: 32, color: AppColors.border),
          Semantics(
            button: true,
            enabled: !locked,
            excludeSemantics: true,
            label: label,
            onTap: locked ? null : onGetCode,
            child: InkWell(
              onTap: locked ? null : onGetCode,
              child: Container(
                height: 44,
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                alignment: Alignment.center,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: locked ? const Color(0xFFB0B5BD) : AppColors.primary,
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
