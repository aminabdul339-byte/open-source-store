import 'package:flutter/material.dart';

import '../../../core/theme/scale.dart';

const historyColumns = 4;
const historyThumbnailGap = 8;
const historyThumbnailRadius = 8;
const historyDayGap = 20;

EdgeInsets get historyDatePadding => EdgeInsets.only(top: 4.w, bottom: 8.w);

TextStyle get historyDateStyle => TextStyle(
  color: const Color(0xFF1A1A1A),
  fontSize: 14.sp,
  fontWeight: FontWeight.w700,
);
