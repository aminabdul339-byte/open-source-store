import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../help_center/help_links.dart';
import 'data/agreement_content.dart';

const _red = Color(0xFFCF0C02);
const _body = Color(0xFF374151);

/// Title shown while an agreement slug loads (the website's `/blog/<slug>`).
String agreementTitle(String slug) => switch (slug) {
  'registration-agreement' => 'Registration Agreement'.tr(),
  'user-statement' => 'User Statement'.tr(),
  'purchasing-agent-disclaimer' => 'Purchasing Agent Disclaimer'.tr(),
  'prohibited-items' => 'Prohibited Items'.tr(),
  _ => '',
};

/// Reader for a bundled website article (`src/content/blog/<slug>.json`).
class AgreementPage extends ConsumerWidget {
  const AgreementPage({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final article = ref.watch(agreementArticleProvider(slug));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeader(title: article.value?.title ?? agreementTitle(slug)),
          Expanded(
            child: article.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => Center(
                child: ErrorState(
                  onRetry: () => ref.invalidate(agreementArticleProvider(slug)),
                ),
              ),
              data: (data) => data == null
                  ? Center(
                      child: Text(
                        'Article not found'.tr(),
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : _Body(
                      html: data.html,
                      onTapUrl: (url) => openHelpLink(context, ref, url),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.html, required this.onTapUrl});

  final String html;
  final Future<bool> Function(String) onTapUrl;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 40.w),
        child: HtmlWidget(
          html,
          buildAsync: false,
          factoryBuilder: _MarkerFactory.new,
          onTapUrl: onTapUrl,
          // The canvas `dir=auto`: the text decides its own direction.
          textStyle: TextStyle(color: _body, fontSize: 14.sp, height: 1.7),
          customStylesBuilder: (element) => switch (element.localName) {
            'h2' => {
              'font-size': '${16.sp}px',
              'line-height': '1.4',
              'font-weight': '700',
              'color': '#111827',
              'margin': '${22.w}px 0 ${8.w}px',
            },
            'h3' => {
              'font-size': '${15.sp}px',
              'line-height': '1.4',
              'font-weight': '700',
              'color': '#111827',
              'margin': '${16.w}px 0 ${6.w}px',
            },
            'p' => {'margin': '0 0 ${12.w}px'},
            'ul' ||
            'ol' => {'margin': '0 0 ${12.w}px', 'padding-left': '${20.w}px'},
            'li' => {'margin': '0 0 ${6.w}px'},
            'a' => {'color': '#CF0C02', 'text-decoration': 'underline'},
            _ => null,
          },
        ),
      ),
    );
  }
}

/// Tints the list markers (bullets and numbers) red like the canvas.
class _MarkerFactory extends WidgetFactory {
  @override
  Widget? buildListMarker(
    BuildTree tree,
    InheritedProperties resolved,
    String listStyleType,
    int index,
  ) {
    final text = getListMarkerText(listStyleType, index);
    final style = resolved.prepareTextStyle().copyWith(color: _red);
    if (text.isNotEmpty) {
      return buildText(tree, resolved, TextSpan(style: style, text: text));
    }
    return switch (listStyleType) {
      'circle' => HtmlListMarker.circle(style),
      'none' => null,
      'square' => HtmlListMarker.square(style),
      _ => HtmlListMarker.disc(style),
    };
  }
}
