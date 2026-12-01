import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:jiyun_app_client/core/theme/app_colors.dart';
import 'package:jiyun_app_client/core/theme/app_theme.dart';
import 'package:jiyun_app_client/core/theme/scale.dart';

import '../support/test_app.dart';

/// Canvas phone widths the design system is checked at.
const goldenWidths = [320.0, 390.0, 430.0];

/// LTR (English) and RTL (Arabic) renderings.
const goldenLocales = {'en': TextDirection.ltr, 'ar': TextDirection.rtl};

class GoldenCase {
  const GoldenCase(this.name, this.child, {this.textScale = 1});

  final String name;
  final Widget Function() child;
  final double textScale;
}

/// One golden image per (width, locale), each holding every [cases] entry as
/// a labelled scenario. Files: `ci/<suite>_w<width>_<locale>.png`.
void goldenSuite(
  String suite,
  List<GoldenCase> cases, {
  double? scenarioHeight,
  int columns = 1,
  List<double> widths = goldenWidths,
  Map<String, TextDirection> locales = goldenLocales,

  /// Decode asset images (logos) before the picture is taken.
  bool precacheAssetImages = false,
}) {
  for (final width in widths) {
    for (final entry in locales.entries) {
      final locale = entry.key;
      goldenTest(
        '$suite @${width.toInt()} $locale',
        fileName: '${suite}_w${width.toInt()}_$locale',
        constraints: BoxConstraints(maxWidth: (width + 32) * columns),
        pumpBeforeTest: precacheAssetImages
            ? precacheImages
            : onlyPumpAndSettle,
        builder: () {
          // Static state read by `.w` / `.sp` and `.tr()`; set per test run.
          Scale.factor = Scale.factorFor(width);
          loadL10n(locale);
          return GoldenTestGroup(
            columns: columns,
            children: [
              for (final c in cases)
                GoldenTestScenario(
                  name: c.textScale == 1 ? c.name : '${c.name} x${c.textScale}',
                  child: _Frame(
                    width: width,
                    height: scenarioHeight,
                    direction: entry.value,
                    textScale: c.textScale,
                    child: c.child(),
                  ),
                ),
            ],
          );
        },
      );
    }
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.width,
    required this.direction,
    required this.textScale,
    required this.child,
    this.height,
  });

  final double width;
  final double? height;
  final TextDirection direction;
  final double textScale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: direction,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          size: Size(width, 800),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: Theme(
          data: AppTheme.light(),
          child: Material(
            color: AppColors.pageBackground,
            child: SizedBox(width: width, height: height, child: child),
          ),
        ),
      ),
    );
  }
}
