import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/env.dart';
import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/api.dart';
import 'manual_order.dart';

part 'fill_buy_repository.g.dart';

/// The calls of the Fill & Buy form. Failures are `ApiFailure`s. Tests
/// replace this class with a fake.
class FillBuyRepository {
  const FillBuyRepository(this._api);

  final Api _api;

  /// `POST /api/cart/manual-items` (the site's
  /// `addProcurementManualCartItem`). The form's [ManualOrderForm.id] is the
  /// idempotency key: the same body with the same ID returns the first result.
  Future<void> addToCart(ManualOrderForm form) async {
    await guardApi(
      () => _api.cart.addManualCart(
        body: AddManualCartRequest(
          id: form.id,
          sourcePlatform: AddManualCartRequestSourcePlatform.fromJson(
            form.sourcePlatform,
          ),
          sellerName: form.sellerName,
          domesticShippingCents: form.domesticShippingCents,
          remark: form.remark,
          items: [
            for (final item in form.items)
              AddManualCartRequestItemsItem(
                productUrl: item.productUrl,
                name: item.name,
                specification: item.specification,
                unitPriceCents: item.unitPriceCents,
                quantity: item.quantity,
                imageUrl: item.imageUrl,
                remark: item.remark,
              ),
          ],
        ),
      ),
    );
  }

  /// `POST /api/uploads/images` without `temporary`: the product image is
  /// kept with the cart entry or order, so it must not expire after a day.
  /// Returns the upload ID.
  Future<String> uploadImage(Uint8List bytes) async {
    final response = await guardApi(
      () => _api.uploads.uploadClientImage(
        file: MultipartFile.fromBytes(
          bytes,
          filename: 'product.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      ),
    );
    return response.data.id;
  }
}

/// The link the form stores for an uploaded image: the site's
/// `procurementUploadedImageSrc` on the site's origin (it must be HTTPS).
String uploadedImageUrl(AppEnvironment environment, String id) =>
    '${environment.siteOrigin}/api/uploads/images/${Uri.encodeComponent(id)}';

@Riverpod(keepAlive: true)
FillBuyRepository fillBuyRepository(Ref ref) =>
    FillBuyRepository(ref.watch(apiProvider));

/// Picks the product image from the gallery; the file path, or null when the
/// customer cancels. A provider so tests can answer without the plugin.
@riverpod
Future<String?> Function() fillBuyImagePicker(Ref ref) => () async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    requestFullMetadata: false,
  );
  return file?.path;
};
