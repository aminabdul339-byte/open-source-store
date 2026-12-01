import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';

const _storeIcon =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#6B7078" stroke-width="2.2" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="M3.5 9 5 4h14l1.5 5"/>'
    '<path d="M3.5 9a2.8 2.8 0 0 0 5.6 0 2.8 2.8 0 0 0 5.8 0 2.8 2.8 0 0 0 '
    '5.6 0"/><path d="M5 11.5V20h14v-8.5M10 20v-4.5h4V20"/></svg>';

/// Marketplace logo chip (18x18, radius 5). Unknown platforms get a store
/// icon on a grey chip.
class PlatformLogo extends StatelessWidget {
  const PlatformLogo({
    super.key,
    required this.platform,
    this.size = 18,
    this.radius = 5,
  });

  /// `taobao`, `weidian`, `1688` (any case) or anything else / null.
  final String? platform;
  final double size;

  /// Corner radius in logical pixels.
  final double radius;

  static const _assets = {
    'taobao': 'assets/platforms/taobao.png',
    'weidian': 'assets/platforms/weidian.png',
    '1688': 'assets/platforms/1688.png',
  };

  @override
  Widget build(BuildContext context) {
    final key = platform?.toLowerCase();
    final asset = _assets[key];
    final side = size.w;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: side,
          height: side,
          child: asset != null
              ? Transform.scale(
                  scale: key == 'weidian' ? 1.12 : 1,
                  child: Image.asset(asset, width: side, height: side),
                )
              : ColoredBox(
                  color: AppColors.placeholderSurface,
                  child: Center(
                    child: SvgPicture.string(
                      _storeIcon,
                      width: side * 13 / 18,
                      height: side * 13 / 18,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
