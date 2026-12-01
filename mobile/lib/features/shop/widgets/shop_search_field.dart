import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';

const _fieldBorder = Color(0xFFD7D7D7);

const _glass =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round">'
    '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.6-3.6"/></svg>';

/// In-shop search: a 44-high pill with the "Product Name" field and the red
/// Search button. The keyboard's search action and the button both submit.
class ShopSearchField extends StatelessWidget {
  const ShopSearchField({
    super.key,
    required this.controller,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      margin: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 0),
      padding: EdgeInsetsDirectional.only(start: 16.w, end: 3.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _fieldBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSubmit(),
              // The API takes up to 120 characters.
              inputFormatters: [LengthLimitingTextInputFormatter(120)],
              style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Product Name'.tr(),
                hintStyle: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.placeholder,
                ),
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Semantics(
            button: true,
            label: 'Search'.tr(),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSubmit,
              child: Container(
                height: 36,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.string(_glass, width: 15.w, height: 15.w),
                    SizedBox(width: 6.w),
                    Text(
                      'Search'.tr(),
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onPrimary,
                      ),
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
}
