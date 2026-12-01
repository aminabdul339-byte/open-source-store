import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import 'help_icons.dart';
import 'help_widgets.dart';

class HelpSearchField extends StatefulWidget {
  const HelpSearchField({
    super.key,
    this.initialQuery = '',
    this.onHero = false,
    required this.onSearch,
  });

  final String initialQuery;
  final bool onHero;
  final ValueChanged<String> onSearch;

  @override
  State<HelpSearchField> createState() => _HelpSearchFieldState();
}

class _HelpSearchFieldState extends State<HelpSearchField> {
  late final _controller = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.onSearch(query);
  }

  @override
  Widget build(BuildContext context) {
    final onHero = widget.onHero;
    final hint = 'Search help articles'.tr();
    final input = Container(
      height: onHero ? 46 : 40,
      padding: EdgeInsetsDirectional.only(start: 14.w, end: 6.w),
      decoration: BoxDecoration(
        color: onHero ? Colors.white : const Color(0xFFF3F3F5),
        borderRadius: BorderRadius.circular((onHero ? 23 : 20).w),
        boxShadow: onHero
            ? const [
                BoxShadow(
                  color: Color(0x2E780A00),
                  offset: Offset(0, 8),
                  blurRadius: 20,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          SvgPicture.string(helpSearchSvg, width: (onHero ? 18 : 17).w),
          SizedBox(width: 8.w),
          Expanded(
            child: Semantics(
              label: hint,
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                style: TextStyle(fontSize: 13.5.sp, color: AppColors.ink),
                decoration: InputDecoration(
                  isCollapsed: true,
                  isDense: true,
                  hintText: hint,
                  hintStyle: const TextStyle(color: AppColors.subtle),
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          if (onHero) ...[
            SizedBox(width: 8.w),
            HelpPillButton(
              label: 'Search'.tr(),
              onPressed: _submit,
              height: 34,
              radius: 17,
              padding: 14,
              filled: true,
              fontSize: 12.5,
            ),
          ] else
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : Semantics(
                      button: true,
                      label: 'Clear search'.tr(),
                      child: InkWell(
                        onTap: _controller.clear,
                        borderRadius: BorderRadius.circular(14.w),
                        child: SizedBox(
                          width: 28.w,
                          height: 40,
                          child: Center(
                            child: SvgPicture.string(helpClearSvg, width: 16.w),
                          ),
                        ),
                      ),
                    ),
            ),
        ],
      ),
    );
    return onHero
        ? input
        : Row(
            children: [
              Expanded(child: input),
              Padding(
                padding: EdgeInsetsDirectional.only(start: 4.w),
                child: HelpPillButton(
                  label: 'Search'.tr(),
                  onPressed: _submit,
                  height: 40,
                  padding: 4,
                  fontSize: 14,
                ),
              ),
            ],
          );
  }
}
