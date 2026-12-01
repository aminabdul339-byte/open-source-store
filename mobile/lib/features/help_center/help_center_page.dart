import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_header.dart';
import 'data/help_content.dart';
import 'help_links.dart';
import 'widgets/help_icons.dart';
import 'widgets/help_search_field.dart';
import 'widgets/help_widgets.dart';

/// Customer-service chat link for the "Live chat" button. Empty until the
/// operator has a channel (the website has none either); the button then does
/// nothing.
const liveChatUrl = '';

class HelpCenterPage extends ConsumerWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HelpScaffold(
      header: (_) => AppHeader(
        title: 'Help center'.tr(),
        onBack: () => helpBack(context, const MeRoute()),
      ),
      content: (content) {
        final categories = content.categories.values.toList();
        return SafeArea(
          top: false,
          child: ListView(
            padding: EdgeInsets.only(bottom: 32.w),
            children: [
              const _HelpHero(),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 22.w, 16.w, 12.w),
                child: _SectionTitle('Browse by topic'.tr()),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: _Topics(categories: categories),
              ),
              _HomeCard(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.w),
                child: _PopularQuestions(articles: content.popular.toList()),
              ),
              _HomeCard(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.w),
                child: const _SupportPanel(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HelpHero extends StatelessWidget {
  const _HelpHero();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment(-1, -.7),
        end: Alignment(1, .7),
        colors: [Color(0xFFFF8A1F), Color(0xFFF24B12), AppColors.primary],
        stops: [0, .45, 1],
      ),
    ),
    child: Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          right: -50.w,
          top: -60.w,
          child: SvgPicture.string(helpHeroSvg, width: 200.w, height: 200.w),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 22.w, 16.w, 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, how can we help?'.tr(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.22.w,
                ),
              ),
              SizedBox(height: 6.w),
              Text(
                'Search answers about purchasing, warehouse storage, customs and global delivery'
                    .tr(),
                style: TextStyle(
                  color: const Color(0xE0FFFFFF),
                  fontSize: 12.5.sp,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 16.w),
              HelpSearchField(
                onHero: true,
                onSearch: (query) => openHelpSearch(context, query: query),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Topics extends StatelessWidget {
  const _Topics({required this.categories});

  final List<HelpCategory> categories;

  @override
  Widget build(BuildContext context) {
    Widget card(HelpCategory category, {bool horizontal = false}) =>
        HelpTopicCard(
          category: category,
          horizontal: horizontal,
          onTap: () => openHelpSearch(context, categoryId: '${category.id}'),
        );
    return Column(
      children: [
        for (var i = 0; i < categories.length; i += 2) ...[
          if (i > 0) SizedBox(height: 10.w),
          if (i + 1 < categories.length)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: card(categories[i])),
                  SizedBox(width: 10.w),
                  Expanded(child: card(categories[i + 1])),
                ],
              ),
            )
          else
            card(categories[i], horizontal: true),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
    ),
  );
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(16.w, 16.w, 16.w, 0),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.w),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class _PopularQuestions extends StatelessWidget {
  const _PopularQuestions({required this.articles});

  final List<HelpArticle> articles;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(height: 10.w),
      _SectionTitle('Popular questions'.tr()),
      SizedBox(height: 4.w),
      for (var i = 0; i < articles.length; i++)
        HelpArticleRow(article: articles[i], divider: i < articles.length - 1),
    ],
  );
}

class _SupportPanel extends ConsumerWidget {
  const _SupportPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: helpPink,
              borderRadius: BorderRadius.circular(14.w),
            ),
            child: SvgPicture.string(helpSupportSvg, width: 26.w),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Still need help?'.tr(),
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2.w),
                Text(
                  'Our advisors help with order tracking, customs, returns and weight updates'
                      .tr(),
                  style: TextStyle(
                    color: AppColors.subtle,
                    fontSize: 11.5.sp,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: 12.w),
      Row(
        children: [
          Expanded(
            child: HelpPillButton(
              label: 'Live chat'.tr(),
              onPressed: liveChatUrl.isEmpty
                  ? () {}
                  : () => unawaited(openHelpLink(context, ref, liveChatUrl)),
              filled: true,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: HelpPillButton(
              label: 'Email support'.tr(),
              onPressed: () => unawaited(
                openHelpLink(context, ref, 'mailto:support@example.com'),
              ),
              outlined: true,
            ),
          ),
        ],
      ),
    ],
  );
}
