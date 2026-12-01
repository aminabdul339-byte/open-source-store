import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/router.dart';
import '../../../core/currency/currency_provider.dart';
import '../../../core/currency/exchange_rates.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/platform_logo.dart';
import '../../messages/open_messages.dart';
import '../../messages/unread_message_count.dart';
import '../../settings/language_currency_sheet.dart';
import '../../settings/language_options.dart';

const _chevronDown =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="2.6" stroke-linecap="round">'
    '<path d="m6 9 6 6 6-6"/></svg>';
const _bell =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M5.6 9.4a6.4 6.4 0 0 1 12.8 0c0 5.4 2.2 7.2 2.2 7.2H3.4s2.2-1.8 '
    '2.2-7.2z" fill="#222222"/>'
    '<path d="M9.8 19.4a2.4 2.4 0 0 0 4.4 0" fill="none" stroke="#FF6A00" '
    'stroke-width="2" stroke-linecap="round"/></svg>';
const _searchGlass =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="2.2" stroke-linecap="round">'
    '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.6-3.6"/></svg>';
const _camera =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#333333" stroke-width="1.8" stroke-linejoin="round">'
    '<path d="M4 8.2a1.6 1.6 0 0 1 1.6-1.6h2.2l1.4-2.2h5.6l1.4 2.2h2.2A1.6 1.6 '
    '0 0 1 20 8.2v9.6a1.6 1.6 0 0 1-1.6 1.6H5.6A1.6 1.6 0 0 1 4 17.8z"/>'
    '<circle cx="12" cy="12.8" r="3.4"/></svg>';

/// Fixed Home header: logo, Language & Currency pill, messages bell, the
/// display-only search bar and the "Shop from" platforms. White, with 22px
/// bottom corners; the page scrolls under it.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        // The canvas leaves 50 above the content (status bar + 3).
        padding: EdgeInsets.fromLTRB(
          16.w,
          MediaQuery.paddingOf(context).top + 3,
          16.w,
          12.w,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TopRow(),
            SizedBox(height: 10.w),
            const _SearchBar(),
            SizedBox(height: 10.w),
            const _ShopFrom(),
          ],
        ),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          // Brand logo (assets/brand), 26 high.
          Image.asset(
            'assets/brand/hiobuy-logo.png',
            height: 26,
            semanticLabel: 'HioBuy',
          ),
          const Spacer(),
          const LanguageCurrencyPill(),
          SizedBox(width: 6.w),
          const _Bell(),
        ],
      ),
    );
  }
}

/// Pill with the flag, short language and currency code; opens the Language &
/// Currency sheet.
class LanguageCurrencyPill extends ConsumerWidget {
  const LanguageCurrencyPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = languageFor(ref.watch(localeProvider));
    final code =
        ref.watch(displayCurrencyProvider)?.code ?? ref.watch(currencyProvider);
    return Semantics(
      button: true,
      label: ['Language & Currency'.tr(), language.name, ?code].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showLanguageCurrencySheet(context),
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              height: 32,
              padding: EdgeInsetsDirectional.only(start: 10.w, end: 9.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.ruleSubtle),
                color: AppColors.background,
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(language.flag, style: TextStyle(fontSize: 14.sp)),
                    SizedBox(width: 5.w),
                    Text(language.shortLabel),
                    if (code != null) ...[
                      SizedBox(width: 5.w),
                      Container(
                        width: 1,
                        height: 12,
                        color: AppColors.sheetHandle,
                      ),
                      SizedBox(width: 5.w),
                      Text(code),
                    ],
                    SizedBox(width: 5.w),
                    SvgPicture.string(_chevronDown, width: 11.w, height: 11.w),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bell extends ConsumerWidget {
  const _Bell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadMessageCountProvider).value ?? 0;
    return Semantics(
      button: true,
      label: unread > 0
          ? 'Messages, {count} unread'.tr(namedArgs: {'count': '$unread'})
          : 'Messages'.tr(),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openMessagesFrom(context),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SvgPicture.string(_bell, width: 25.w, height: 25.w),
              if (unread > 0)
                PositionedDirectional(
                  top: 6,
                  end: 2,
                  child: Container(
                    constraints: BoxConstraints(minWidth: 17.w),
                    height: 17,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.background, width: 2),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Display-only search bar: the text area opens Search, the camera opens image
/// search, the red button opens Search.
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    void openSearch() => const SearchRoute().push<void>(context);
    return Container(
      height: 46,
      padding: EdgeInsetsDirectional.only(start: 14.w, end: 4.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Enter product name/link'.tr(),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: openSearch,
                child: Row(
                  children: [
                    SvgPicture.string(_searchGlass, width: 18.w, height: 18.w),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Enter product name/link'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: const Color(0xFFB0B5BD),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Semantics(
            button: true,
            label: 'Upload image to search'.tr(),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => const SearchImageRoute().push<void>(context),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: SvgPicture.string(_camera, width: 22.w, height: 22.w),
                ),
              ),
            ),
          ),
          SizedBox(width: 2.w),
          Semantics(
            button: true,
            label: 'Search'.tr(),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: openSearch,
              child: Container(
                height: 36,
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'Search'.tr(),
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopFrom extends StatelessWidget {
  const _ShopFrom();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${'Shop from'.tr()}: Taobao, 1688, Weidian',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 2.w),
        child: Row(
          children: [
            Text(
              'Shop from'.tr(),
              style: TextStyle(fontSize: 12.sp, color: AppColors.subtle),
            ),
            SizedBox(width: 10.w),
            const PlatformLogo(platform: 'taobao', size: 20),
            SizedBox(width: 10.w),
            const PlatformLogo(platform: '1688', size: 20),
            SizedBox(width: 10.w),
            const PlatformLogo(platform: 'weidian', size: 20),
          ],
        ),
      ),
    );
  }
}
