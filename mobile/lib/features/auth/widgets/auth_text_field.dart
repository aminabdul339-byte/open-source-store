import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';

const _eyeIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#6B7078" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M2.062 12.348a1 1 0 0 1 0-.696 10.75 '
    '10.75 0 0 1 19.876 0 1 1 0 0 1 0 .696 10.75 10.75 0 0 1-19.876 0"/>'
    '<circle cx="12" cy="12" r="3"/></svg>';

const _eyeOffIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#6B7078" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M10.733 5.076a10.744 10.744 0 0 1 '
    '11.205 6.575 1 1 0 0 1 0 .696 10.747 10.747 0 0 1-1.444 2.49"/>'
    '<path d="M14.084 14.158a3 3 0 0 1-4.242-4.242"/>'
    '<path d="M17.479 17.499a10.75 10.75 0 0 1-15.417-5.151 1 1 0 0 1 0-.696 '
    '10.75 10.75 0 0 1 4.446-5.143"/><path d="m2 2 20 20"/></svg>';

/// Canvas text input (`.inp`): 48 high, radius 10, 1px #E2E4F0 border, red
/// ring on focus. [obscure] adds the eye toggle. Email / password fields stay
/// left-to-right even in RTL layouts ([ltr]).
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.ltr = true,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final bool ltr;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final VoidCallback? onSubmitted;
  final bool enabled;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  final _focus = FocusNode();
  bool _focused = false;
  bool _hidden = true;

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
    final hideText = widget.obscure && _hidden;
    final field = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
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
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: 14.w,
                end: widget.obscure ? 0 : 14.w,
              ),
              child: Center(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  obscureText: hideText,
                  // Passwords and emails: no suggestions or auto-correction.
                  autocorrect: !(widget.obscure || widget.ltr),
                  enableSuggestions: !(widget.obscure || widget.ltr),
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  autofillHints: widget.autofillHints,
                  textCapitalization: widget.textCapitalization,
                  maxLength: widget.maxLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  onSubmitted: (_) => widget.onSubmitted?.call(),
                  cursorColor: AppColors.primary,
                  style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    counterText: '',
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontSize: 14.sp,
                      color: AppColors.placeholder,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.obscure)
            Padding(
              padding: EdgeInsetsDirectional.only(end: 8.w),
              child: Semantics(
                button: true,
                label: (_hidden ? 'Show password' : 'Hide password').tr(),
                excludeSemantics: true,
                child: InkResponse(
                  onTap: () => setState(() => _hidden = !_hidden),
                  radius: 22,
                  child: SizedBox(
                    width: 40.w,
                    height: 40,
                    child: Center(
                      child: SvgPicture.string(
                        _hidden ? _eyeOffIcon : _eyeIcon,
                        width: 20.w,
                        height: 20.w,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (!widget.ltr) return field;
    return Directionality(textDirection: TextDirection.ltr, child: field);
  }
}
