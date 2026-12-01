import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/external_actions.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_network_image.dart';
import '../../shared/widgets/platform_logo.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import 'data/share_link.dart';
import 'widgets/product_icons.dart';

/// What the share sheet shows and shares.
class ProductShare {
  const ProductShare({
    required this.title,
    required this.url,
    required this.channel,
    this.imageUrl,
    this.priceLine,
  });

  final String title;

  /// The website's product URL (with `invite_id` when signed in).
  final String url;
  final String channel;
  final String? imageUrl;

  /// `CNY 89 ≈ $12.36`.
  final String? priceLine;

  String get text => productShareText(title, url);
}

/// Share sheet (canvas ShareSheet): product preview, then WhatsApp, X,
/// Facebook, Telegram (their web share links), Copy link and More (the system
/// share sheet).
Future<void> showShareSheet(BuildContext context, ProductShare share) {
  return showAppBottomSheet<void>(
    context,
    builder: (context) => ShareSheet(share: share),
  );
}

class ShareSheet extends ConsumerWidget {
  const ShareSheet({super.key, required this.share});

  final ProductShare share;

  Future<void> _open(BuildContext context, WidgetRef ref, Uri uri) async {
    final toaster = ref.read(toasterProvider);
    final opener = ref.read(externalUrlOpenerProvider);
    Navigator.of(context).pop();
    var opened = false;
    try {
      opened = await opener(uri);
    } on Object {
      opened = false;
    }
    if (!opened) toaster.error('Something went wrong'.tr());
  }

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final toaster = ref.read(toasterProvider);
    Navigator.of(context).pop();
    await Clipboard.setData(ClipboardData(text: share.url));
    toaster.success('Link copied'.tr());
  }

  Future<void> _more(BuildContext context, WidgetRef ref) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final shareText = ref.read(systemShareProvider);
    final toaster = ref.read(toasterProvider);
    Navigator.of(context).pop();
    try {
      await shareText(share.text, origin: origin);
    } on Object {
      toaster.error('Something went wrong'.tr());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = share.title.trim();
    final text = share.text;
    final cut = productShareTitle(share.title);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Share to'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 14.w),
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: AppColors.refreshHeader,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64.w,
                  height: 64.w,
                  child: AppNetworkImage(url: share.imageUrl, radius: 10),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: SizedBox(
                    height: 64.w,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.sp,
                            height: 1.4,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        if (share.priceLine != null)
                          Row(
                            children: [
                              PlatformLogo(
                                platform: share.channel,
                                size: 14,
                                radius: 3,
                              ),
                              SizedBox(width: 4.w),
                              Flexible(
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    share.priceLine!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: 20.w, bottom: 22.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Target(
                  key: const Key('share-whatsapp'),
                  label: 'WhatsApp',
                  background: const Color(0xFF25D366),
                  icon: svgIcon(whatsAppSvg, size: 28.w),
                  onTap: () =>
                      unawaited(_open(context, ref, whatsAppShareUri(text))),
                ),
                _Target(
                  key: const Key('share-x'),
                  label: 'X',
                  background: Colors.black,
                  icon: svgIcon(xSvg, size: 22.w),
                  onTap: () => unawaited(
                    _open(context, ref, xShareUri(text: cut, url: share.url)),
                  ),
                ),
                _Target(
                  key: const Key('share-facebook'),
                  label: 'Facebook',
                  background: const Color(0xFF1877F2),
                  icon: svgIcon(facebookSvg, size: 26.w),
                  onTap: () => unawaited(
                    _open(context, ref, facebookShareUri(share.url)),
                  ),
                ),
                _Target(
                  key: const Key('share-telegram'),
                  label: 'Telegram',
                  background: const Color(0xFF229ED9),
                  icon: svgIcon(telegramSvg, size: 26.w),
                  onTap: () => unawaited(
                    _open(
                      context,
                      ref,
                      telegramShareUri(url: share.url, text: cut),
                    ),
                  ),
                ),
                _Target(
                  key: const Key('share-copy'),
                  label: 'Copy link'.tr(),
                  background: const Color(0xFFF2F3F5),
                  icon: svgIcon(copyLinkSvg, size: 22.w),
                  onTap: () => unawaited(_copy(context, ref)),
                ),
                _Target(
                  key: const Key('share-more'),
                  label: 'More'.tr(),
                  background: const Color(0xFFF2F3F5),
                  icon: svgIcon(moreDotsSvg, size: 22.w),
                  onTap: () => unawaited(_more(context, ref)),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            excludeSemantics: true,
            label: 'Cancel'.tr(),
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F3F5),
                  borderRadius: BorderRadius.circular(23),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Cancel'.tr(),
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSoft,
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

class _Target extends StatelessWidget {
  const _Target({
    super.key,
    required this.label,
    required this.background,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Color background;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 56.w,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50.w,
                height: 50.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: background,
                ),
                alignment: Alignment.center,
                child: icon,
              ),
              SizedBox(height: 7.w),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: const Color(0xFF4A4F57),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
