import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/no_retry.dart';
import '../../../core/currency/money.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/payments/models/bank_account.dart';
import '../../../gen/payments/models/payment_options.dart';
import '../../../gen/wallet/models/create_stripe_topup_request.dart';

final topUpOptionsProvider = FutureProvider<PaymentOptions>(
  isAutoDispose: true,
  retry: noRetry,
  (ref) async {
    ref.watch(sessionProvider);
    final api = ref.watch(apiProvider);
    return (await guardApi(api.payments.getPaymentOptions)).data;
  },
);

final transferProofPickerProvider = Provider<Future<XFile?> Function()>(
  (ref) =>
      () => ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      ),
);

String topUpAmountQuery(int amount) =>
    formatMinor(amount).replaceFirst(RegExp(r'\.00$|(?<=\.\d)0$'), '');

List<BankAccount> topUpBanks(PaymentOptions options) =>
    options.bank ? options.bankAccounts : const [];

bool isTopUpAmountAllowed(int amount, PaymentOptions options) =>
    amount >= options.minTopupFen && amount <= options.maxTopupFen;

Future<String?> startStripeTopUp(WidgetRef ref, int amount) async {
  final wallet = ref.read(apiProvider).wallet;
  final response = await guardApi(
    () => wallet.createStripeTopup(
      // TODO(B6): pass app return links when available.
      body: CreateStripeTopupRequest(amountFen: amount),
    ),
  );
  return response.data.url;
}

Future<void> submitBankTopUp(
  WidgetRef ref, {
  required int amount,
  required String bankId,
  required String account,
  required String remark,
  required Uint8List proofBytes,
  required String proofFilename,
  required String mimeType,
}) async {
  final wallet = ref.read(apiProvider).wallet;
  final note = remark.trim();
  await guardApi(() async {
    final file = MultipartFile.fromBytes(
      proofBytes,
      filename: proofFilename,
      contentType: DioMediaType.parse(mimeType),
    );
    await wallet.createBankTransfer(
      amountFen: amount,
      bankAccountId: bankId,
      reference: account.trim(),
      proofNote: note.isEmpty ? null : note,
      proof: file,
    );
  });
}

const maxTransferProofMb = 5;

enum TransferProofError { format, filename, size }

String? transferProofMimeType(String filename, String? mimeType) =>
    mimeType ??
    switch (filename.split('.').last.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      _ => null,
    };

TransferProofError? validateTransferProof(
  String filename,
  String? mimeType,
  int bytes,
) {
  if (mimeType != 'image/jpeg' && mimeType != 'image/png') {
    return TransferProofError.format;
  }
  if (filename.contains(',')) return TransferProofError.filename;
  if (bytes > maxTransferProofMb * 1024 * 1024) return TransferProofError.size;
  return null;
}
