import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/session/session_provider.dart';
import 'shipment_models.dart';
import 'shipments_repository.dart';

/// `GET /api/shipments/:id`, read again when the session changes.
final shipmentDetailProvider = FutureProvider.autoDispose
    .family<ShipmentDetailView, String>((ref, id) {
      ref.watch(sessionProvider);
      return ref.watch(shipmentsRepositoryProvider).shipment(id);
    }, retry: noRetry);

/// `GET /api/shipments/:id/tracking`, newest event first. Like the website, a
/// failed read shows no timeline instead of an error.
final shipmentTrackingProvider = FutureProvider.autoDispose
    .family<List<TrackingEvent>, String>((ref, id) async {
      ref.watch(sessionProvider);
      try {
        return await ref.watch(shipmentsRepositoryProvider).tracking(id);
      } on ApiFailure {
        return const [];
      }
    }, retry: noRetry);
