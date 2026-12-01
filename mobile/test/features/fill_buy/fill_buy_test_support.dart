import 'dart:async';
import 'dart:typed_data';

import 'package:jiyun_app_client/features/fill_buy/data/fill_buy_repository.dart';
import 'package:jiyun_app_client/features/fill_buy/data/manual_order.dart';

class FakeFillBuyRepository implements FillBuyRepository {
  final carts = <ManualOrderForm>[];
  final uploads = <Uint8List>[];
  Completer<void>? gate;
  void Function()? onCart;
  Object? cartError;
  Object? uploadError;

  @override
  Future<void> addToCart(ManualOrderForm form) async {
    carts.add(form);
    await gate?.future;
    final error = cartError;
    if (error != null) {
      onCart?.call();
      throw error;
    }
  }

  @override
  Future<String> uploadImage(Uint8List bytes) async {
    uploads.add(bytes);
    final error = uploadError;
    if (error != null) throw error;
    return '20261127T140000000Z_12345678-1234-4234-8234-000000000001.jpg';
  }
}
