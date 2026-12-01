import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/api.dart';
import 'cart_models.dart';

part 'cart_repository.g.dart';

/// The cart calls of the Cart tab. Failures are `ApiFailure`s. Tests replace
/// this class with a fake.
class CartRepository {
  const CartRepository(this._api);

  final Api _api;

  /// `GET /api/cart`.
  Future<List<CartGroup>> load(String language) async {
    final response = await guardApi(() => _api.cart.getCart());
    return parseCartGroups(response.data.toJson(), language);
  }

  /// `PATCH /api/cart/items/:id` (the website's `updateProcurementCartItem`);
  /// returns the updated line with its new version.
  Future<StandardEntry> updateQuantity(
    StandardEntry entry,
    int quantity,
    String language,
  ) async {
    final response = await guardApi(
      () => _api.cart.updateCartItem(
        id: entry.id,
        body: UpdateCartItemRequest(quantity: quantity, version: entry.version),
      ),
    );
    return parseStandardEntry(response.data.toJson(), language);
  }

  /// `DELETE /api/cart/items/:id`.
  Future<void> remove(StandardEntry entry) async {
    await guardApi(() => _api.cart.removeCartItem(id: entry.id));
  }

  /// `PUT /api/cart/manual-items/:id` with the whole [form] (the website's
  /// `updateProcurementManualCartItem`).
  Future<ManualEntry> updateManual(
    ManualEntry entry,
    Map<String, Object?> form,
  ) async {
    final response = await guardApi(
      () => _api.cart.updateManualCart(
        id: entry.id,
        body: UpdateManualCartRequest(
          version: entry.version,
          form: UpdateManualCartRequestForm.fromJson(form),
        ),
      ),
    );
    return parseManualEntry(response.data.toJson());
  }

  /// `DELETE /api/cart/manual-items/:id`.
  Future<void> removeManual(ManualEntry entry) async {
    await guardApi(
      () => _api.cart.removeManualCart(
        id: entry.id,
        body: RemoveManualCartRequest(version: entry.version),
      ),
    );
  }
}

@Riverpod(keepAlive: true)
CartRepository cartRepository(Ref ref) =>
    CartRepository(ref.watch(apiProvider));
