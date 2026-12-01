import 'package:uuid/uuid.dart';

/// Value for the `Idempotency-Key` header (accepted by shipment creation and
/// checkout payment).
///
/// Create one per logical user action, keep it for as long as that action may
/// be retried (timeouts, double taps, connection errors) and send the same
/// [value] each time; the server then returns the first result instead of
/// charging or creating twice. A new action (new form, new payment attempt
/// after a definitive failure) gets a new key.
final class IdempotencyKey {
  IdempotencyKey() : value = const Uuid().v4();

  static const headerName = 'Idempotency-Key';

  final String value;

  /// For raw Dio calls; generated clients take [value] as `idempotencyKey`.
  Map<String, String> get header => {headerName: value};

  @override
  String toString() => 'IdempotencyKey($value)';
}
