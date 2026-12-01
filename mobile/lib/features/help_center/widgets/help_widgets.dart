import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/error_state.dart';
import '../data/help_content.dart';
import 'help_icons.dart';

const helpPink = Color(0xFFFFF3F1);

void helpBack(BuildContext context, GoRouteData fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    fallback.go(context);
  }
}

class HelpScaffold extends ConsumerWidget {
  const HelpScaffold({super.key, required this.header, required this.content});

  final Widget Function(HelpContent?) header;
  final Widget Function(HelpContent) content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(helpContentProvider);
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          header(data.value),
          Expanded(
            child: data.when(
              data: content,
              loading: () => const SizedBox.shrink(),
              error: (_, _) => Center(
                child: ErrorState(
                  onRetry: () => ref.invalidate(helpContentProvider),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HelpTopicCard extends StatelessWidget {
  const HelpTopicCard({
    super.key,
    required this.category,
    this.horizontal = false,
    this.banner = false,
    this.onTap,
  });

  final HelpCategory category;
  final bool horizontal;
  final bool banner;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final svg = helpTopicIcons[category.id];
    final size = (banner ? 44 : 40).w;
    final icon = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: helpPink,
        borderRadius: BorderRadius.circular((banner ? 14 : 12).w),
      ),
      child: svg != null
          ? SvgPicture.string(svg, width: (banner ? 26 : 24).w)
          : Image.asset(category.iconAsset, width: 24.w),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          topicName(category),
          style: TextStyle(
            fontSize: (banner ? 15 : 13.5).sp,
            fontWeight: banner ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        SizedBox(height: (banner ? 2 : 3).w),
        Text(
          topicDescription(category),
          style: TextStyle(
            fontSize: (banner ? 11.5 : 11).sp,
            height: 1.4,
            color: AppColors.subtle,
          ),
        ),
      ],
    );
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.w),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: horizontal
              ? Row(
                  children: [
                    icon,
                    SizedBox(width: 12.w),
                    Expanded(child: text),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    icon,
                    SizedBox(height: 10.w),
                    text,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Category text comes from the site data, with literal keys for the app
/// translation checker. A newly synced category can display its source copy.
String topicName(HelpCategory category) => switch (category.name) {
  'Getting started' => 'Getting started'.tr(),
  'Fill & buy' => 'Fill & buy'.tr(),
  'Payment & fees' => 'Payment & fees'.tr(),
  'Forwarding & shipping' => 'Forwarding & shipping'.tr(),
  'Customs & duties' => 'Customs & duties'.tr(),
  'Orders & tracking' => 'Orders & tracking'.tr(),
  'Returns & refunds' => 'Returns & refunds'.tr(),
  _ => category.name,
};

String topicDescription(HelpCategory category) =>
    switch (category.description) {
      'Learn how to proxy shop and forward items' =>
        'Learn how to proxy shop and forward items'.tr(),
      'Place shopping orders & request purchasing' =>
        'Place shopping orders & request purchasing'.tr(),
      'Exchange rates, payment methods & topups' =>
        'Exchange rates, payment methods & topups'.tr(),
      'Consolidation, packing & international routes' =>
        'Consolidation, packing & international routes'.tr(),
      'Tax declaration, duties & restricted items' =>
        'Tax declaration, duties & restricted items'.tr(),
      'Order storage time, photos & parcel status' =>
        'Order storage time, photos & parcel status'.tr(),
      'After-sales returns, disputes & refunds' =>
        'After-sales returns, disputes & refunds'.tr(),
      _ => category.description,
    };

class HelpArticleRow extends StatelessWidget {
  const HelpArticleRow({
    super.key,
    required this.article,
    required this.divider,
    this.category,
    this.query = '',
  });

  final HelpArticle article;
  final HelpCategory? category;
  final bool divider;
  final String query;

  @override
  Widget build(BuildContext context) {
    final showBadge = category != null;
    final style = TextStyle(
      color: showBadge ? AppColors.ink : AppColors.inkSoft,
      fontSize: (showBadge ? 13.5 : 13).sp,
      fontWeight: showBadge ? FontWeight.w500 : FontWeight.w400,
      height: 1.45,
    );
    final title = article.listTitle;
    final matches = query.isEmpty
        ? <RegExpMatch>[]
        : RegExp(RegExp.escape(query), caseSensitive: false).allMatches(title);
    var end = 0;
    final spans = <TextSpan>[];
    for (final match in matches) {
      spans.add(TextSpan(text: title.substring(end, match.start)));
      spans.add(
        TextSpan(
          text: match[0],
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      end = match.end;
    }
    spans.add(TextSpan(text: title.substring(end)));
    return InkWell(
      onTap: () =>
          unawaited(HelpArticleRoute(slug: article.slug).push<void>(context)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: EdgeInsets.symmetric(vertical: (showBadge ? 14 : 13).w),
        decoration: divider
            ? const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.borderHairline),
                ),
              )
            : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(style: style, children: spans),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                  ),
                  if (category case final category?) ...[
                    SizedBox(height: 4.w),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(6.w),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.w,
                        ),
                        child: Text(
                          topicName(category),
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            color: AppColors.subtle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 12.w),
            SvgPicture.string(
              helpChevronSvg,
              width: 16.w,
              matchTextDirection: true,
            ),
          ],
        ),
      ),
    );
  }
}

class HelpPillButton extends StatelessWidget {
  const HelpPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.outlined = false,
    this.height = 44,
    this.radius = 22,
    this.fontSize = 13.5,
    this.padding = 12,
  });

  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final bool outlined;
  final double height;
  final double radius;
  final double fontSize;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.primary : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius.w),
        side: outlined
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            padding: EdgeInsets.symmetric(horizontal: padding.w, vertical: 3.w),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: filled ? Colors.white : AppColors.primary,
                  fontSize: fontSize.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
