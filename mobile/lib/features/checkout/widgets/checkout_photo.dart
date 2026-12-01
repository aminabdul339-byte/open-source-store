import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_network_image.dart';
import '../data/checkout_draft.dart';
import '../data/checkout_repository.dart';

class CheckoutPhoto extends ConsumerWidget {
  const CheckoutPhoto({
    super.key,
    required this.id,
    required this.side,
    required this.radius,
    this.canPreview = false,
  });

  final String id;
  final double side;
  final double radius;
  final bool canPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(checkoutPhotoProvider(id)).value;
    const fallback = ColoredBox(color: AppColors.placeholderSurface);
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: side,
        child: bytes == null
            ? fallback
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: (side * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
    if (bytes == null || !canPreview) return thumb;
    return Semantics(
      button: true,
      label: 'Preview'.tr(),
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: InteractiveViewer(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
          ),
        ),
        child: thumb,
      ),
    );
  }
}

/// A line's product image. The customer's own uploaded images (a manual
/// order's product image) need the session to be read, so they go through
/// [CheckoutPhoto]; any other URL is a public image.
class CheckoutItemImage extends StatelessWidget {
  const CheckoutItemImage({
    super.key,
    required this.url,
    required this.side,
    required this.radius,
  });

  final String? url;
  final double side;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final id = uploadedImageId(url);
    return id == null
        ? AppNetworkImage(url: url, width: side, height: side, radius: radius)
        : CheckoutPhoto(id: id, side: side, radius: radius);
  }
}
