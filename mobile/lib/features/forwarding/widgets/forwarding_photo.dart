import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../../product/widgets/image_preview.dart';
import '../data/forwarding_repository.dart';

final _internalPhoto = RegExp(r'^/api/photos/([^/?#]+)$');

String? _internalPhotoId(String url) =>
    _internalPhoto.firstMatch(url)?.group(1);

bool _isRemote(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
}

/// A warehouse, QC or packing photo: the remote picture HioBuy sent, or a
/// photo kept by this API (`/api/photos/{id}`, read with the session).
class ForwardingPhoto extends ConsumerWidget {
  const ForwardingPhoto({
    super.key,
    required this.url,
    required this.side,
    this.radius = 4,
    this.onTap,
  });

  final String? url;
  final double side;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = this.url;
    final internal = url == null ? null : _internalPhotoId(url);
    final Widget image;
    if (internal != null) {
      final bytes = ref.watch(forwardingPhotoProvider(internal)).value;
      image = bytes == null
          ? const ColoredBox(color: AppColors.placeholderSurface)
          : Image.memory(
              bytes,
              fit: BoxFit.cover,
              cacheWidth: (side * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: AppColors.placeholderSurface),
            );
    } else {
      image = AppNetworkImage(
        url: url != null && _isRemote(url) ? url : null,
        width: side,
        height: side,
      );
    }
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius > 0 ? radius - 1 : 0),
        child: SizedBox.square(dimension: side - 2, child: image),
      ),
    );
    if (onTap == null) return tile;
    return Semantics(
      button: true,
      label: 'Preview'.tr(),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: tile,
      ),
    );
  }
}

/// Opens photo [index] of [urls] full screen (pinch to zoom, swipe between
/// the remote ones); a photo kept by this API opens on its own.
Future<void> previewForwardingPhotos(
  BuildContext context,
  WidgetRef ref,
  List<String> urls,
  int index,
) async {
  if (index < 0 || index >= urls.length) return;
  final tapped = urls[index];
  if (_isRemote(tapped)) {
    final remote = [
      for (final url in urls)
        if (_isRemote(url)) url,
    ];
    return showImagePreview(
      context,
      images: remote,
      initialIndex: remote.indexOf(tapped),
      hero: false,
    );
  }
  final id = _internalPhotoId(tapped);
  if (id == null) return;
  try {
    final bytes = await ref.read(forwardingPhotoProvider(id).future);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: AppColors.placeholderSurface),
          ),
        ),
      ),
    );
  } on Object {
    // The thumbnail already shows the placeholder; nothing to enlarge.
  }
}
