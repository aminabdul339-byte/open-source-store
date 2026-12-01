import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../me/data/me_summary.dart';

/// After a shipment is created or paid: the wallet and the Me counts (the
/// website's "Parcel" badge) are stale.
void invalidateShipmentCaches(WidgetRef ref) {
  ref.invalidate(meWalletProvider);
  ref.invalidate(meNavCountsProvider);
}
