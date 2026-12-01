import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_confirm_dialog.dart';
import '../../shared/widgets/platform_logo.dart';
import 'data/search_history.dart';
import 'data/search_link.dart';
import 'widgets/search_header.dart';
import 'widgets/search_icons.dart';

/// Search page (canvas SearchEntry): focused input, clear, camera, Search;
/// history chips, or the how-to card while there is no history. A keyword
/// opens the results, a pasted product link opens that product.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.initialText});

  /// Prefill (the term the results were showing).
  final String? initialText;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText ?? '',
  )..addListener(_onChanged);
  final FocusNode _focus = FocusNode();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  /// The Search button, the keyboard's search key and a history chip.
  void _submit(String input) {
    final intent = classifySearchInput(input);
    if (intent is EmptySearch) {
      ref
          .read(toasterProvider)
          .info('Please enter a product name or link'.tr());
      return;
    }
    // Like the website, links are remembered too.
    unawaited(ref.read(searchHistoryProvider.notifier).add(input));
    switch (intent) {
      case KeywordSearch(:final keyword):
        SearchResultsRoute(keyword: keyword).pushReplacement(context);
      case ProductLinkSearch(:final channel, :final itemId):
        ProductRoute(channel: channel, id: itemId).pushReplacement(context);
      case ShortProductLinkSearch(:final channel, :final link):
        ProductRoute(channel: channel, id: link).pushReplacement(context);
      case EmptySearch():
        break;
    }
  }

  Future<void> _askClearHistory() async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Clear search history?'.tr(),
      message: 'Your recent searches on this device will be removed.'.tr(),
      confirmLabel: 'Clear'.tr(),
    );
    if (confirmed) await ref.read(searchHistoryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(searchHistoryProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          SearchHeader(
            startInset: 4,
            pill: SearchPill(
              children: [
                SvgPicture.string(searchGlassIcon, width: 17.w, height: 17.w),
                SizedBox(width: 6.w),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submit,
                    cursorColor: AppColors.primary,
                    style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                    decoration: InputDecoration.collapsed(
                      hintText: 'Enter product name/link'.tr(),
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.subtle,
                      ),
                    ),
                  ),
                ),
                if (_hasText) ...[
                  SizedBox(width: 6.w),
                  Semantics(
                    button: true,
                    label: 'Clear'.tr(),
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _controller.clear,
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: Center(
                          child: SvgPicture.string(
                            searchClearIcon,
                            width: 16.w,
                            height: 16.w,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                SizedBox(width: 6.w),
                SearchCameraButton(
                  onTap: () => const SearchImageRoute().push<void>(context),
                ),
                SizedBox(width: 6.w),
                SearchSubmitButton(onTap: () => _submit(_controller.text)),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsetsDirectional.fromSTEB(16.w, 10.w, 16.w, 16.w),
              child: history.isEmpty
                  ? const _HowTo()
                  : _History(
                      terms: history,
                      onTap: _submit,
                      onClear: _askClearHistory,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({
    required this.terms,
    required this.onTap,
    required this.onClear,
  });

  final List<String> terms;
  final ValueChanged<String> onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Search history'.tr(),
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Clear search history'.tr(),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClear,
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: SvgPicture.string(
                        searchTrashIcon,
                        width: 18.w,
                        height: 18.w,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 6.w),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 8.w,
            runSpacing: 8.w,
            children: [
              for (final term in terms)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                  child: Semantics(
                    button: true,
                    excludeSemantics: true,
                    label: term,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(term),
                      child: Container(
                        height: 32,
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            term,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown while there is no history: the three platforms and a one-line
/// how-to.
class _HowTo extends StatelessWidget {
  const _HowTo();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final platform in ['taobao', '1688', 'weidian']) ...[
                PlatformLogo(platform: platform, size: 22, radius: 6),
                SizedBox(width: 8.w),
              ],
            ],
          ),
          SizedBox(height: 12.w),
          Text(
            'Search by product name, paste a product link from Taobao, 1688 or Weidian, or tap the camera to search by image.'
                .tr(),
            style: TextStyle(
              fontSize: 13.sp,
              height: 1.55,
              color: const Color(0xFF4A4F57),
            ),
          ),
        ],
      ),
    );
  }
}
