import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/idempotency.dart';
import '../../../core/currency/money.dart';
import '../../../core/session/session_provider.dart';
import '../../../gen/api.dart';
import '../../fill_buy/data/manual_order.dart';

part 'checkout_draft.g.dart';

const maxRemarkLength = 1000;
const maxItemPhotos = 5;
const maxOrderPhotos = 20;

typedef CheckoutAmounts = ({
  int goodsCents,
  int shippingCents,
  // Null when the amount is not quoted (a manual order has no service fee).
  int? serviceCents,
  int totalCents,
});

typedef CheckoutItem = ({
  String title,
  String sku,
  String spec,
  String? image,
  String? productId,
  String? externalUrl,
});

class CheckoutLine {
  const CheckoutLine({
    required this.title,
    required this.sku,
    required this.quantity,
    required this.goodsCents,
    this.item,
    this.cartEntryId,
  });

  final String title;
  final String sku;
  final int quantity;
  final int goodsCents;
  final CheckoutItem? item;

  /// From the matching standard selection in the cart preview.
  final String? cartEntryId;
}

typedef CheckoutShop = ({
  String key,
  String? name,
  String platform,
  CheckoutAmounts amounts,
  List<CheckoutLine> lines,
});

typedef CheckoutRemark = ({String text, List<String> photoIds});

class CheckoutQuote {
  const CheckoutQuote({
    required this.id,
    required this.expiresAt,
    required this.currency,
    required this.totalCents,
    required this.shops,
  });

  final String id;

  /// Null when the quote does not expire (a manual order's declared amounts).
  final DateTime? expiresAt;
  final String currency;
  final int totalCents;
  final List<CheckoutShop> shops;

  String format(int cents) => '$currency ${formatMinor(cents)}';

  // The site's unit price is display-only: the quoted goods subtotal / qty.
  String unitPrice(CheckoutLine line) => format(
    roundHalfUp(
      BigInt.from(line.goodsCents),
      BigInt.from(line.quantity),
    ).toInt(),
  );
}

/// The site's `declaredAmounts` quote of a manual order: what the customer
/// typed, in CNY, with no service fee and no expiry.
CheckoutQuote manualCheckoutQuote(ManualOrderForm form) => CheckoutQuote(
  id: form.id,
  expiresAt: null,
  currency: 'CNY',
  totalCents: form.totalCents,
  shops: [
    (
      key: 'manual',
      name: form.sellerName,
      platform: form.sourcePlatform,
      amounts: (
        goodsCents: form.goodsCents,
        shippingCents: form.domesticShippingCents,
        serviceCents: null,
        totalCents: form.totalCents,
      ),
      lines: [
        for (final (index, item) in form.items.indexed)
          CheckoutLine(
            title: item.name,
            sku: item.specification,
            quantity: item.quantity,
            goodsCents: item.unitPriceCents * item.quantity,
            item: (
              title: item.name,
              sku: index.toString(),
              spec: item.specification,
              image: item.imageUrl,
              productId: null,
              externalUrl: item.productUrl,
            ),
          ),
      ],
    ),
  ],
);

/// Local draft keyed by the same UUID sent as the create request's body ID.
/// The APIs use this ID for replay and recovery after a lost response.
class CheckoutDraft {
  CheckoutDraft({
    required this.quote,
    required this.source,
    required this.grouped,
  }) : id = IdempotencyKey().value,
       manual = null;

  CheckoutDraft._manual(ManualOrderForm form)
    : id = form.id,
      quote = manualCheckoutQuote(form),
      source = '/fill-and-buy',
      grouped = false,
      manual = form;

  /// The site's `startManualPurchaseCheckout`: the draft of the Fill & Buy
  /// form, keyed by the form's own ID (the order's ID once created).
  factory CheckoutDraft.manual(ManualOrderForm form) {
    final draft = CheckoutDraft._manual(form);
    final lines = draft.quote.shops.single.lines;
    for (final (index, line) in lines.indexed) {
      final text = form.remarkOf(index);
      if (text.isNotEmpty) {
        draft.remarks[line] = (text: text, photoIds: const []);
      }
    }
    return draft;
  }

  final String id;
  final CheckoutQuote quote;
  final String source;
  final bool grouped;
  final remarks = <CheckoutLine, CheckoutRemark>{};

  /// The Fill & Buy form this draft creates an order from, or null for a
  /// quoted draft. Its notes are edited at checkout until the first attempt.
  ManualOrderForm? manual;

  /// Stores [note] on a manual draft's [line] (the form carries only its
  /// text: the manual order has no photo attachments).
  void saveManualNote(CheckoutLine line, CheckoutRemark note) {
    final form = manual;
    if (form == null) return;
    remarks[line] = note;
    final index = quote.shops.single.lines.indexOf(line);
    if (index >= 0) manual = form.withLineRemark(index, note.text);
  }

  // Once sent, keep the same options for an idempotent retry until the
  // server definitively rejects the request.
  bool attempted = false;
}

@Riverpod(keepAlive: true)
class CheckoutDraftStore extends _$CheckoutDraftStore {
  @override
  CheckoutDraft? build() {
    ref.watch(sessionProvider);
    return null;
  }

  void save(CheckoutDraft draft) => state = draft;
}

final _remarkUploadId = RegExp(
  r'^(?:tmp_)?\d{8}T\d{9}Z_[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(?:png|jpg)$',
  caseSensitive: false,
);

({String text, List<String> photoIds})? _remarkOptions(CheckoutRemark? note) {
  if (note == null) return null;
  final text = note.text.trim();
  final photos = note.photoIds
      .where(_remarkUploadId.hasMatch)
      .take(maxItemPhotos)
      .toList();
  if (text.isEmpty && photos.isEmpty) return null;
  return (
    text: text.length > maxRemarkLength
        ? text.substring(0, maxRemarkLength)
        : text,
    photoIds: photos,
  );
}

/// The site's cartCheckoutRemarks. Each preview group becomes its own
/// order. Manual forms retain their original remarks.
List<CheckoutCartRequestRemarksItem>? cartCheckoutRemarks(CheckoutDraft draft) {
  final items = <CheckoutCartRequestRemarksItem>[];
  for (final shop in draft.quote.shops) {
    var photos = 0;
    for (final line in shop.lines) {
      final id = line.cartEntryId;
      if (id == null) continue;
      final options = _remarkOptions(draft.remarks[line]);
      if (options == null) continue;
      photos += options.photoIds.length;
      if (photos > maxOrderPhotos) return null;
      items.add(
        CheckoutCartRequestRemarksItem(
          id: id,
          type: CheckoutCartRequestRemarksItemType.standard,
          remark: options.text,
          attachmentUploadIds: options.photoIds,
        ),
      );
    }
  }
  return items;
}

/// The site's purchaseOrderRemarkItems. Null means the order limit was
/// exceeded.
List<CreatePurchaseOrderRequestItemsItem>? purchaseOrderRemarkItems(
  CheckoutDraft draft,
) {
  final items = <CreatePurchaseOrderRequestItemsItem>[];
  var photos = 0;
  for (final line in draft.quote.shops.expand((shop) => shop.lines)) {
    final item = line.item;
    final productId = item?.productId;
    if (item == null || productId == null || productId.isEmpty) continue;
    final options = _remarkOptions(draft.remarks[line]);
    if (options == null) continue;
    photos += options.photoIds.length;
    if (photos > maxOrderPhotos) return null;
    items.add(
      CreatePurchaseOrderRequestItemsItem(
        productId: productId,
        skuId: item.sku,
        remark: options.text,
        attachmentUploadIds: options.photoIds,
      ),
    );
  }
  return items;
}

final _uploadedImagePath = RegExp(r'^/api/uploads/images/([^/?#]+)$');

/// The upload ID when [url] is one of the customer's own uploaded images
/// (readable only with the session), else null.
String? uploadedImageId(String? url) {
  final path = Uri.tryParse(url ?? '')?.path;
  final match = path == null ? null : _uploadedImagePath.firstMatch(path);
  return match == null ? null : Uri.decodeComponent(match.group(1)!);
}

/// Match the display metadata to the quote line, using the site's matching
/// rules. Cart candidates are scoped to the entries in each server group.
CheckoutItem? checkoutItemForLine(
  List<CheckoutItem> items,
  String sku,
  String title,
) {
  final skuMatches = items.where((item) => item.sku == sku).toList();
  final titleMatches = items.where((item) => item.title == title).toList();
  return skuMatches.where((item) => item.title == title).firstOrNull ??
      (skuMatches.length == 1 ? skuMatches.single : null) ??
      (titleMatches.length == 1 ? titleMatches.single : null) ??
      (items.length == 1 ? items.single : null);
}
