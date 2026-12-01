import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_header.dart';
import 'data/help_content.dart';
import 'widgets/help_icons.dart';
import 'widgets/help_search_field.dart';
import 'widgets/help_widgets.dart';

class HelpSearchPage extends StatelessWidget {
  const HelpSearchPage({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    // Category links use the site's category_id parameter on the existing
    // search route, which only has a typed parameter for keyword searches.
    final params = GoRouterState.of(context).uri.queryParameters;
    final categoryId = params['category_id']?.trim();
    final keyword = (params['keyword'] ?? query).trim();

    HelpCategory? categoryOf(HelpContent? data) => data?.categories.values
        .where((category) => category.id.toString() == categoryId)
        .firstOrNull;

    return HelpScaffold(
      header: (data) {
        final category = categoryOf(data);
        if (category != null) {
          return AppHeader(
            title: topicName(category),
            onBack: () => helpBack(context, const HelpCenterRoute()),
          );
        }
        return _SearchHeader(keyword: keyword);
      },
      content: (data) {
        final category = categoryOf(data);
        final results = data.search(keyword, categoryId: categoryId);
        return SafeArea(
          top: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 32.w),
            children: [
              if (category != null) ...[
                HelpTopicCard(
                  category: category,
                  horizontal: true,
                  banner: true,
                ),
                SizedBox(height: 12.w),
              ],
              if (results.isEmpty)
                const _NoResults()
              else ...[
                Padding(
                  padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 8.w),
                  child: Text(
                    _countLabel(results.length, keyword, category != null),
                    style: TextStyle(color: AppColors.subtle, fontSize: 12.sp),
                  ),
                ),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.w),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Column(
                      children: [
                        for (var i = 0; i < results.length; i++)
                          HelpArticleRow(
                            article: results[i],
                            category: data.categories[results[i].categoryId]!,
                            query: keyword,
                            divider: i < results.length - 1,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _countLabel(int count, String keyword, bool isCategory) {
    final number = {'count': '$count'};
    if (isCategory || keyword.isEmpty) {
      return (count == 1 ? '{count} article' : '{count} articles').tr(
        namedArgs: number,
      );
    }
    return (count == 1
            ? '{count} result for “{query}”'
            : '{count} results for “{query}”')
        .tr(namedArgs: {...number, 'query': keyword});
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({required this.keyword});

  final String keyword;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.borderHairline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(4.w, 0, 12.w, 8.w),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Back'.tr(),
                child: InkResponse(
                  onTap: () => helpBack(context, const HelpCenterRoute()),
                  radius: 24,
                  child: SizedBox(
                    width: 40.w,
                    height: 44,
                    child: Center(
                      child: SvgPicture.string(
                        helpBackSvg,
                        width: 22.w,
                        matchTextDirection: true,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 4.w),
              Expanded(
                child: HelpSearchField(
                  key: ValueKey(keyword),
                  initialQuery: keyword,
                  onSearch: (value) {
                    if (value != keyword) {
                      HelpSearchRoute(q: value).replace(context);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 64.w, 24.w, 0),
      child: Column(
        children: [
          SvgPicture.string(helpNoResultsSvg, width: 120.w, height: 120.w),
          SizedBox(height: 18.w),
          Text(
            'No articles found'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6.w),
          Text(
            'Try another keyword or browse topics from the Help Center'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp,
              height: 1.5,
              color: AppColors.subtle,
            ),
          ),
          SizedBox(height: 20.w),
          HelpPillButton(
            label: 'Browse topics'.tr(),
            onPressed: () => const HelpCenterRoute().go(context),
            height: 42,
            radius: 21,
            padding: 22,
            outlined: true,
          ),
        ],
      ),
    );
  }
}
