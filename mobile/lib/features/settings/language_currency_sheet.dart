import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/api/api_failure.dart';
import '../../core/currency/currency_provider.dart';
import '../../core/currency/exchange_rates.dart';
import '../../core/l10n/locale_actions.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import 'language_options.dart';

/// The Language & Currency sheet: two rows with the current values; each opens
/// its list inside the same sheet (back arrow returns), and picking applies
/// right away and returns to the two rows. Opened from the Home pill (and later
/// from Me).
Future<void> showLanguageCurrencySheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context,
      builder: (_) => const LanguageCurrencySheet(),
    );

/// Pages of [LanguageCurrencySheet].
enum LanguageCurrencyPage { menu, language, currency }

const _chevronLeft =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#222222" stroke-width="2.3" stroke-linecap="round" '
    'stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>';
const _chevronRight =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#B4B8BF" stroke-width="2.2" stroke-linecap="round">'
    '<path d="m9 6 6 6-6 6"/></svg>';
const _close =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#8A8F98" stroke-width="2.4" stroke-linecap="round">'
    '<path d="M6 6l12 12M18 6 6 18"/></svg>';
const _globe =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="#CF0C02" stroke-width="1.9" stroke-linecap="round">'
    '<circle cx="12" cy="12" r="9"/>'
    '<path d="M3 12h18M12 3c2.5 2.6 3.7 5.6 3.7 9s-1.2 6.4-3.7 9M12 3C9.5 5.6 '
    '8.3 8.6 8.3 12s1.2 6.4 3.7 9"/></svg>';
const _check =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<circle cx="12" cy="12" r="10" fill="#CF0C02"/>'
    '<path d="m7.5 12.2 3 3 6-6.2" fill="none" stroke="#FFFFFF" '
    'stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>';

class LanguageCurrencySheet extends ConsumerStatefulWidget {
  const LanguageCurrencySheet({
    super.key,
    @visibleForTesting this.initialPage = LanguageCurrencyPage.menu,
  });

  final LanguageCurrencyPage initialPage;

  @override
  ConsumerState<LanguageCurrencySheet> createState() =>
      _LanguageCurrencySheetState();
}

class _LanguageCurrencySheetState extends ConsumerState<LanguageCurrencySheet> {
  late LanguageCurrencyPage _page = widget.initialPage;

  void _show(LanguageCurrencyPage page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final inList = _page != LanguageCurrencyPage.menu;
    final title = switch (_page) {
      LanguageCurrencyPage.menu => 'Language & Currency'.tr(),
      LanguageCurrencyPage.language => 'Language'.tr(),
      LanguageCurrencyPage.currency => 'Currency'.tr(),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: inList ? 6.w : 20.w,
            end: 8.w,
            bottom: 6.w,
          ),
          child: Row(
            children: [
              if (inList)
                _IconButton(
                  label: 'Back'.tr(),
                  svg: _chevronLeft,
                  iconSize: 20,
                  onTap: () => _show(LanguageCurrencyPage.menu),
                ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              _IconButton(
                label: 'Close'.tr(),
                svg: _close,
                iconSize: 18,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
        Flexible(
          child: switch (_page) {
            LanguageCurrencyPage.menu => _Menu(
              onLanguage: () => _show(LanguageCurrencyPage.language),
              onCurrency: () => _show(LanguageCurrencyPage.currency),
            ),
            LanguageCurrencyPage.language => _LanguageList(
              onPicked: () => _show(LanguageCurrencyPage.menu),
            ),
            LanguageCurrencyPage.currency => _CurrencyList(
              onPicked: () => _show(LanguageCurrencyPage.menu),
            ),
          },
        ),
      ],
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.label,
    required this.svg,
    required this.iconSize,
    required this.onTap,
  });

  final String label;
  final String svg;
  final double iconSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      radius: 24,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: SvgPicture.string(
            svg,
            width: iconSize.w,
            height: iconSize.w,
            matchTextDirection: true,
          ),
        ),
      ),
    ),
  );
}

class _Menu extends ConsumerWidget {
  const _Menu({required this.onLanguage, required this.onCurrency});

  final VoidCallback onLanguage;
  final VoidCallback onCurrency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = languageFor(ref.watch(localeProvider));
    final currency = ref.watch(displayCurrencyProvider);
    final code = currency?.code ?? ref.watch(currencyProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 4.w, 16.w, 4.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MenuRow(
            tile: SvgPicture.string(_globe, width: 20.w, height: 20.w),
            title: 'Language'.tr(),
            value: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(language.flag, style: TextStyle(fontSize: 15.sp)),
                SizedBox(width: 6.w),
                Flexible(child: _value(language.name)),
              ],
            ),
            onTap: onLanguage,
          ),
          SizedBox(height: 10.w),
          _MenuRow(
            tile: Text(
              currency?.symbol ?? '',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            title: 'Currency'.tr(),
            value: _value(code ?? ''),
            onTap: onCurrency,
          ),
        ],
      ),
    );
  }

  Widget _value(String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.tile,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final Widget tile;
  final String title;
  final Widget value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7F7F9),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.w),
            child: Row(
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: tile,
                ),
                SizedBox(width: 12.w),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: value,
                  ),
                ),
                SizedBox(width: 6.w),
                SvgPicture.string(
                  _chevronRight,
                  width: 16.w,
                  height: 16.w,
                  matchTextDirection: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageList extends ConsumerWidget {
  const _LanguageList({required this.onPicked});

  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    return _OptionList(
      children: [
        for (final language in appLanguages)
          _OptionRow(
            selected: language.code == current,
            badge: Text(language.flag, style: TextStyle(fontSize: 20.sp)),
            badgeColor: const Color(0xFFF4F5F7),
            title: language.name,
            titleWeight: language.code == current
                ? FontWeight.w600
                : FontWeight.w500,
            onTap: () async {
              await ref.changeAppLocale(context, language.locale);
              if (context.mounted) onPicked();
            },
          ),
      ],
    );
  }
}

class _CurrencyList extends ConsumerWidget {
  const _CurrencyList({required this.onPicked});

  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(exchangeRatesProvider);
    final current = ref.watch(displayCurrencyProvider)?.code;
    return rates.when(
      loading: () => const _CurrencySkeleton(),
      error: (error, _) => SingleChildScrollView(
        child: ErrorState(
          compact: true,
          failure: error is ApiFailure ? error : null,
          onRetry: () => ref.invalidate(exchangeRatesProvider),
        ),
      ),
      data: (data) => data.currencies.isEmpty
          ? Padding(
              padding: EdgeInsets.all(24.w),
              child: Center(
                child: Text(
                  'No data'.tr(),
                  style: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
                ),
              ),
            )
          : _OptionList(
              children: [
                for (final rate in data.currencies)
                  _OptionRow(
                    selected: rate.code == current,
                    badge: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          rate.symbol,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: rate.code == current
                                ? AppColors.onPrimary
                                : const Color(0xFFC2410C),
                          ),
                        ),
                      ),
                    ),
                    badgeColor: rate.code == current
                        ? AppColors.primary
                        : const Color(0xFFFFF1E8),
                    title: rate.code,
                    titleWeight: FontWeight.w600,
                    onTap: () async {
                      await ref.read(currencyProvider.notifier).set(rate.code);
                      if (context.mounted) onPicked();
                    },
                  ),
              ],
            ),
    );
  }
}

class _OptionList extends StatelessWidget {
  const _OptionList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    padding: EdgeInsets.symmetric(horizontal: 12.w),
    children: children,
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.selected,
    required this.badge,
    required this.badgeColor,
    required this.title,
    required this.titleWeight,
    required this.onTap,
  });

  final bool selected;
  final Widget badge;
  final Color badgeColor;
  final String title;
  final FontWeight titleWeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? const Color(0xFFFFF5F3) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.w),
              child: Row(
                children: [
                  Container(
                    width: 32.w,
                    height: 32.w,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    child: badge,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: titleWeight,
                        color: selected ? AppColors.primary : AppColors.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    SvgPicture.string(_check, width: 20.w, height: 20.w),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrencySkeleton extends StatelessWidget {
  const _CurrencySkeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.w),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10.w),
            child: Row(
              children: [
                SkeletonBox(width: 32, height: 32.w, radius: 16),
                SizedBox(width: 12.w),
                SkeletonBox(width: 80, height: 12),
              ],
            ),
          ),
      ],
    ),
  );
}
