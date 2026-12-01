import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_header.dart';
import 'data/help_content.dart';
import 'help_links.dart';
import 'widgets/help_widgets.dart';

class HelpArticlePage extends ConsumerWidget {
  const HelpArticlePage({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HelpScaffold(
      header: (_) => AppHeader(
        title: 'Help center'.tr(),
        onBack: () => helpBack(context, const HelpCenterRoute()),
      ),
      content: (content) {
        final article = content.articleBySlug(slug);
        if (article == null) {
          return Center(
            child: Text(
              'Article not found'.tr(),
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
            ),
          );
        }
        return _Article(
          article: article,
          onTapUrl: (url) => openHelpLink(context, ref, url, content: content),
        );
      },
    );
  }
}

class _Article extends StatelessWidget {
  const _Article({required this.article, required this.onTapUrl});

  final HelpArticle article;
  final Future<bool> Function(String) onTapUrl;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(top: 12.w, bottom: 24.w),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.w),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    article.title,
                    style: TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 24.sp,
                      height: 1.2,
                      letterSpacing: -.72.w,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(height: 24.w),
                HtmlWidget(
                  article.html,
                  buildAsync: false,
                  onTapUrl: onTapUrl,
                  textStyle: TextStyle(
                    color: AppColors.inkSoft,
                    fontSize: 16.sp,
                    height: 1.7,
                  ),
                  customStylesBuilder: (element) => switch (element.localName) {
                    'h2' => {
                      'font-size': '${24.sp}px',
                      'line-height': '1.25',
                      'font-weight': '700',
                      'margin':
                          '${element.previousElementSibling == null ? 0 : 32.w}px 0 ${12.w}px',
                    },
                    'h3' => {
                      'font-size': '${20.sp}px',
                      'font-weight': '700',
                      'margin': '${24.w}px 0 ${8.w}px',
                    },
                    'p' => {'margin': '${12.w}px 0'},
                    'ul' || 'ol' => {
                      'margin': '${12.w}px 0',
                      'padding-left': '${24.w}px',
                    },
                    'li' => {'margin': '${5.6.w}px 0'},
                    'img' => {'max-width': '100%', 'height': 'auto'},
                    'a' => {'color': '#CF0C02', 'text-decoration': 'underline'},
                    _ => null,
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
