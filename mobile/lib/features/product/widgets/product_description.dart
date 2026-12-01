import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

import '../../../core/theme/scale.dart';
import '../data/description_html.dart';
import '../data/product_detail.dart';
import 'product_icons.dart';

const _rule = Color(0xFFE5E7EB);
const _text = Color(0xFF666666);

/// Specification (collapsed) and Production Details (open), each shown only
/// when the product has it, as on the website.
class ProductDescription extends StatefulWidget {
  const ProductDescription({
    super.key,
    required this.specs,
    required this.descriptionHtml,
  });

  final List<ProductSpec> specs;
  final String descriptionHtml;

  @override
  State<ProductDescription> createState() => _ProductDescriptionState();
}

class _ProductDescriptionState extends State<ProductDescription> {
  bool _specOpen = false;
  bool _detailsOpen = true;

  @override
  Widget build(BuildContext context) {
    final hasSpecs = widget.specs.isNotEmpty;
    final html = widget.descriptionHtml.trim();
    if (!hasSpecs && html.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 0),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: 14.sp, color: _text),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasSpecs) ...[
              _SectionHeader(
                title: 'Specification'.tr(),
                open: _specOpen,
                onTap: () => setState(() => _specOpen = !_specOpen),
              ),
              if (_specOpen)
                Container(
                  padding: EdgeInsets.symmetric(vertical: 12.w),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: _rule)),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final half = (constraints.maxWidth - 8.w) / 2;
                      return Wrap(
                        spacing: 8.w,
                        runSpacing: 6.w,
                        children: [
                          for (final spec in widget.specs)
                            SizedBox(
                              width: half,
                              child: Text(
                                '${spec.name} : ${spec.value}',
                                style: TextStyle(fontSize: 13.sp),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
            ],
            if (html.isNotEmpty) ...[
              _SectionHeader(
                title: 'Production Details'.tr(),
                open: _detailsOpen,
                onTap: () => setState(() => _detailsOpen = !_detailsOpen),
              ),
              if (_detailsOpen)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.w),
                  child: HtmlWidget(
                    sanitizeProductDescription(html),
                    textStyle: TextStyle(fontSize: 13.sp, height: 1.5),
                    customStylesBuilder: (element) =>
                        switch (element.localName) {
                          'img' => {
                            'max-width': '100%',
                            'height': 'auto',
                            'display': 'block',
                          },
                          'table' => {'max-width': '100%'},
                          _ => null,
                        },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.open,
    required this.onTap,
  });

  final String title;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: open,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _rule)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: _text,
                ),
              ),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: svgIcon(chevronDownSvg, size: 16.w),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
