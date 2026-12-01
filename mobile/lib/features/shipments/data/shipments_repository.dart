import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/api/dio_provider.dart';
import '../../../gen/api.dart';
import '../../addresses/data/address_display.dart';
import 'shipment_models.dart';

/// The shipping calls of Combine packages, Pay shipping and Shipping order
/// details, reduced to the fields those pages show. Tests replace it.
class ShipmentsRepository {
  const ShipmentsRepository(this._api);

  final Api _api;

  /// A warehouse parcel by its internal ID; null when it does not exist.
  Future<ShipmentParcel?> parcel(String id) async {
    try {
      final data = (await guardApi(() => _api.packages.getPackage(id: id)))
          .data;
      return ShipmentParcel(
        id: data.id,
        number: data.domesticTrackingNumber,
        eligible: data.eligible,
        weightGrams: data.weightGrams,
        lengthMm: data.lengthMm,
        widthMm: data.widthMm,
        heightMm: data.heightMm,
        goods: [
          for (final item in data.goodsItems)
            ParcelGoods(
              name: item.name,
              quantity: item.quantity,
              imageUrl: item.imageUrl,
            ),
        ],
        attributes: data.cargoAttributes,
      );
    } on ServerFailure catch (failure) {
      if (failure.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<ShippingQuote> quote(List<String> packageIds, String addressId) async {
    final data = (await guardApi(
      () => _api.shipments.createShippingQuote(
        body: CreateShippingQuoteRequest(
          packageIds: packageIds,
          addressId: addressId,
        ),
      ),
    )).data;
    return ShippingQuote(
      quoteId: data.quoteId,
      expiresAt: data.expiresAt,
      routes: [
        for (final route in data.routes)
          QuoteRoute(
            code: route.routeCode,
            name: route.routeName,
            currency: route.currency,
            minFen: route.estimatedMinFen,
            maxFen: route.estimatedMaxFen,
            daysMin: route.daysMin,
            daysMax: route.daysMax,
          ),
      ],
      failureMessage: data.failure?.message,
    );
  }

  /// Creates the shipment; the same [key] returns the first result, so a retry
  /// after a lost response never creates a second shipment. Returns the new
  /// shipment's ID.
  Future<String> createShipment({
    required String addressId,
    required List<String> packageIds,
    required String quoteId,
    required String routeCode,
    required String key,
  }) async {
    final response = await guardApi(
      () => _api.shipments.createShipment(
        idempotencyKey: key,
        body: CreateShipmentRequest(
          addressId: addressId,
          packageIds: packageIds,
          quoteId: quoteId,
          routeCode: routeCode,
          packingInstruction: CreateShipmentRequestPackingInstruction
              .keepOriginalSellerPackaging,
        ),
      ),
    );
    return response.data.id;
  }

  Future<ShipmentDetailView> shipment(String id) async {
    final data = (await guardApi(() => _api.shipments.getShipment(id: id)))
        .data;
    final destination = data.destination;
    return ShipmentDetailView(
      id: data.id,
      number: data.publicId,
      status: data.status,
      createdAt: data.createdAt,
      totalFen: data.amountFen,
      currency:
          data.shippingMethod?.currency ?? data.charges?.firstOrNull?.currency,
      trackingNumber: data.trackingNumber,
      methodName: data.shippingMethod?.routeName,
      weightGrams: data.finalWeightGrams,
      lengthMm: data.finalLengthMm,
      widthMm: data.finalWidthMm,
      heightMm: data.finalHeightMm,
      destination: destination == null
          ? null
          : ShipmentDestination(
              name: destination.name,
              phone: destination.phone.replaceFirst(RegExp(r'^\+'), ''),
              lines: formatAddressLines(
                Address$Response(
                  id: '',
                  name: destination.name,
                  firstName: '',
                  lastName: '',
                  phoneCode: '',
                  phone: destination.phone,
                  countryCode: destination.countryCode,
                  state: destination.state,
                  city: destination.city,
                  postalCode: destination.postalCode,
                  addressLine1: destination.addressLine1,
                  countryName: destination.countryName,
                  email: null,
                  company: null,
                  regionCode: null,
                  // The website passes `district: null` here.
                  district: null,
                  addressLine2: destination.addressLine2,
                  isDefault: false,
                ),
              ),
            ),
      parcels: [
        for (final parcel in data.packages)
          ShipmentDetailParcel(
            number: parcel.domesticTrackingNumber ?? parcel.publicId,
            weightGrams: parcel.weightGrams,
            lengthMm: parcel.lengthMm,
            widthMm: parcel.widthMm,
            heightMm: parcel.heightMm,
            attributes: parcel.cargoAttributes,
            // Lines first, the legacy goods list when there are none.
            goods: parcel.items.isNotEmpty
                ? [
                    for (final line in parcel.items)
                      ParcelGoods(
                        name: line.name,
                        quantity: line.quantity ?? 0,
                        imageUrl: line.imageUrl,
                        spec: line.variantLabel ?? '',
                      ),
                  ]
                : [
                    for (final item in parcel.goodsItems)
                      ParcelGoods(
                        name: item.name,
                        quantity: item.quantity,
                        imageUrl: item.imageUrl,
                      ),
                  ],
            photoUrls: [for (final photo in parcel.photos) photo.url],
          ),
      ],
      boxes: [
        for (final carton in data.cartons)
          ShipmentBox(
            id: carton.id,
            code: carton.code,
            weightGrams: carton.weightGrams,
            lengthMm: carton.lengthMm,
            widthMm: carton.widthMm,
            heightMm: carton.heightMm,
          ),
      ],
    );
  }

  Future<List<TrackingEvent>> tracking(String id) async {
    final data = (await guardApi(
      () => _api.shipments.getCarrierTracking(id: id),
    )).data;
    return [
      for (final event in data.events)
        TrackingEvent(
          at: event.at,
          title: event.title,
          location: event.location,
        ),
    ];
  }

  /// `POST /api/checkout` for one shipment (the website's `startCheckout`).
  Future<ShipmentCheckout> createCheckout(String shipmentId) async {
    final data = (await guardApi(
      () => _api.payments.createCheckout(
        body: CreateCheckoutRequest(shipmentIds: [shipmentId]),
      ),
    )).data;
    return _checkout(data);
  }

  Future<ShipmentCheckout> checkout(String id) async =>
      _checkout((await guardApi(() => _api.payments.getCheckout(id: id))).data);

  /// Wallet payment. The server applies it once per [key].
  Future<ShipmentCheckout> payCheckout(String id, String key) async =>
      _checkout(
        (await guardApi(
          () => _api.payments.payCheckout(id: id, idempotencyKey: key),
        )).data,
      );

  /// The Stripe page URL of the checkout.
  Future<String?> startStripe(String id) async {
    // TODO(B6): pass app return links when they are available.
    final response = await guardApi(
      () => _api.payments.createStripeCheckout(id: id),
    );
    return response.data.url;
  }

  Future<bool> stripeEnabled() async =>
      (await guardApi(() => _api.payments.getPaymentOptions())).data.stripe;

  ShipmentCheckout _checkout(Checkout data) => ShipmentCheckout(
    id: data.id,
    status: data.status,
    currency: data.currency,
    totalFen: data.totalFen,
    walletBalanceFen: data.walletBalanceFen,
    amountNeededFen: data.amountNeededFen,
    expiresAt: data.expiresAt,
    items: [for (final item in data.items) (id: item.id, label: item.label)],
  );
}

final shipmentsRepositoryProvider = Provider<ShipmentsRepository>(
  (ref) => ShipmentsRepository(ref.watch(apiProvider)),
);
