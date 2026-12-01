import 'dart:async';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/env.dart';
import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/idempotency.dart';
import '../../core/currency/money.dart';
import '../../core/session/session_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_header.dart';
import '../cart/cart_badge_provider.dart';
import '../cart/data/cart_controller.dart';
import '../checkout/data/checkout_draft.dart';
import '../search/data/search_image.dart';
import 'data/fill_buy_repository.dart';
import 'data/manual_order.dart';
import 'widgets/fill_buy_fields.dart';
import 'widgets/fill_buy_footer.dart';
import 'widgets/fill_buy_steps.dart';

/// Query flag the product page sends when it cannot recognise a product (the
/// site's `UNRECOGNIZED_PRODUCT_NOTICE`).
const unrecognizedProductNotice = 'unrecognized-product';

enum _Mode { cart, order }

/// Fill & Buy: a manual purchase order for a product link the catalogue does
/// not know (the site's `/fill-and-buy`). Open to guests; Add to Cart and
/// Submit need a session.
class FillBuyPage extends ConsumerStatefulWidget {
  const FillBuyPage({super.key, this.notice});

  final String? notice;

  @override
  ConsumerState<FillBuyPage> createState() => _FillBuyPageState();
}

class _SpecRow {
  final key = TextEditingController();
  final value = TextEditingController();

  void dispose() {
    key.dispose();
    value.dispose();
  }
}

class _FillBuyPageState extends ConsumerState<FillBuyPage> {
  final _link = TextEditingController();
  final _name = TextEditingController();
  final _seller = TextEditingController();
  final _notes = TextEditingController();
  final _price = TextEditingController();
  final _shipping = TextEditingController();
  final _specs = [_SpecRow()];

  String? _platform;
  int _quantity = 1;
  bool _agreed = false;
  int _attention = 0;
  _Mode? _busy;
  bool _uploading = false;
  Uint8List? _imageBytes;
  String? _imageId;

  /// The idempotency ID of the last attempt of each action: a retry of the
  /// same body keeps it (the site's `attempts`).
  final _attempts = <_Mode, ({String body, String id})>{};

  @override
  void initState() {
    super.initState();
    if (widget.notice == unrecognizedProductNotice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(toasterProvider)
            .error('Unable to recognize this product'.tr());
      });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _link,
      _name,
      _seller,
      _notes,
      _price,
      _shipping,
    ]) {
      controller.dispose();
    }
    for (final row in _specs) {
      row.dispose();
    }
    super.dispose();
  }

  Uri? get _url => safeHttpsUrl(_link.text);
  String? get _inferred {
    final url = _url;
    return url == null ? null : inferManualPlatform(url.host);
  }

  String? get _chosen => _inferred ?? _platform;

  int get _total => manualTotalCents(
    unitPriceCents: parseManualAmount(_price.text),
    quantity: _quantity,
    shippingCents: parseManualAmount(
      _shipping.text.trim().isEmpty ? '0' : _shipping.text,
      allowZero: true,
    ),
  );

  void _toLogin() => unawaited(
    LoginRoute(from: const FillAndBuyRoute().location).push<void>(context),
  );

  Future<void> _pickPlatform() async {
    FocusScope.of(context).unfocus();
    final id = await showAppBottomSheet<String>(
      context,
      builder: (context) => FillBuyPlatformSheet(
        options: [for (final p in manualPlatforms) (id: p.id, label: p.label)],
        selected: _platform,
      ),
    );
    if (id != null && mounted) setState(() => _platform = id);
  }

  Future<void> _pickImage() async {
    if (_uploading) return;
    final toaster = ref.read(toasterProvider);
    final picker = ref.read(fillBuyImagePickerProvider);
    final compressor = ref.read(searchImageCompressorProvider);
    final repository = ref.read(fillBuyRepositoryProvider);
    setState(() => _uploading = true);
    try {
      final path = await picker();
      if (path == null || !mounted) return;
      final bytes = await compressForSearchUpload(compressor, path);
      final id = await repository.uploadImage(bytes);
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageId = id;
      });
      toaster.success('Upload successful'.tr());
    } on UnauthorizedFailure {
      if (mounted) _toLogin();
    } on Object {
      if (mounted) toaster.error('Upload failed'.tr());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// The site's `submit` validation, in its order. Returns the form (without
  /// its final ID) or null after a toast.
  ManualOrderForm? _validate(_Mode mode) {
    final toaster = ref.read(toasterProvider);
    void fail(String message) => toaster.error(message);

    final raw = _link.text.trim();
    final url = _url;
    if (url == null || url.toString().length > maxLinkLength) {
      fail(
        raw.isNotEmpty
            ? 'Enter a valid HTTPS product link'.tr()
            : 'Please enter the product link'.tr(),
      );
      return null;
    }
    final platform = _chosen;
    if (platform == null) {
      fail('Please select the product platform'.tr());
      return null;
    }
    final name = _name.text.trim();
    final seller = _seller.text.trim();
    if (name.isEmpty) {
      fail('Please enter the product name'.tr());
      return null;
    }
    if (seller.isEmpty) {
      fail('Please enter the seller name'.tr());
      return null;
    }
    final unit = parseManualAmount(_price.text);
    if (unit == null || unit > maxManualAmountCents) {
      fail('Please enter a valid unit price'.tr());
      return null;
    }
    final shipping = parseManualAmount(
      _shipping.text.trim().isEmpty ? '0' : _shipping.text,
      allowZero: true,
    );
    if (shipping == null || shipping > maxManualAmountCents) {
      fail('Please enter a valid domestic shipping amount'.tr());
      return null;
    }
    if (mode == _Mode.order && !_agreed) {
      setState(() => _attention++);
      fail('Please agree to the terms'.tr());
      return null;
    }
    final specification = joinSpecifications([
      for (final row in _specs) (key: row.key.text, value: row.value.text),
    ]);
    if (specification.length > maxSpecificationLength) {
      fail('Specifications must be 500 characters or fewer'.tr());
      return null;
    }
    Uri? image;
    final imageId = _imageId;
    if (imageId != null) {
      image = safeHttpsUrl(
        uploadedImageUrl(ref.read(appEnvironmentProvider), imageId),
      );
      if (image == null || image.toString().length > maxLinkLength) {
        fail('The product image must have an HTTPS link'.tr());
        return null;
      }
    }
    return ManualOrderForm(
      id: '',
      sourcePlatform: platform,
      sellerName: seller,
      domesticShippingCents: shipping,
      remark: _notes.text.trim(),
      items: [
        ManualOrderItem(
          productUrl: url.toString(),
          name: name,
          specification: specification,
          unitPriceCents: unit,
          quantity: _quantity,
          imageUrl: image?.toString(),
        ),
      ],
    );
  }

  Future<void> _submit(_Mode mode) async {
    if (_busy != null) return;
    FocusScope.of(context).unfocus();
    final session = ref.read(sessionProvider);
    if (session is! SignedIn) {
      _toLogin();
      return;
    }
    final fields = _validate(mode);
    if (fields == null) return;
    final previous = _attempts[mode];
    final id = previous?.body == fields.body
        ? previous!.id
        : IdempotencyKey().value;
    _attempts[mode] = (body: fields.body, id: id);
    final form = fields.withId(id);

    setState(() => _busy = mode);
    try {
      if (mode == _Mode.cart) {
        await _addToCart(form, session);
      } else {
        _checkout(form);
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _addToCart(ManualOrderForm form, SessionState session) async {
    final toaster = ref.read(toasterProvider);
    final container = ProviderScope.containerOf(context);
    try {
      await ref.read(fillBuyRepositoryProvider).addToCart(form);
      _attempts.remove(_Mode.cart);
      if (container.read(sessionProvider) != session) return;
      container
        ..invalidate(cartItemCountProvider)
        // The Cart tab stays alive in the shell; show the new entry there too.
        ..invalidate(cartControllerProvider);
      toaster.success('Added to cart'.tr());
    } on UnauthorizedFailure {
      if (mounted) _toLogin();
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      toaster.error(
        failure is ServerFailure
            ? failure.messageWithFallback(
                'Failed to add to cart Please try again'.tr(),
              )
            : failure.message,
      );
    }
  }

  /// The site's `startManualPurchaseCheckout`: an existing draft of the same
  /// form keeps its notes and attempt; otherwise a new one is saved.
  void _checkout(ManualOrderForm form) {
    final store = ref.read(checkoutDraftStoreProvider.notifier);
    final current = ref.read(checkoutDraftStoreProvider);
    final draft = current?.manual?.id == form.id
        ? current!
        : CheckoutDraft.manual(form);
    store.save(draft);
    unawaited(CheckoutRoute(draft: draft.id).push<void>(context));
  }

  void _addSpec() => setState(() => _specs.add(_SpecRow()));

  void _removeSpec(_SpecRow row) {
    setState(() {
      if (_specs.length > 1) {
        _specs.remove(row);
        row.dispose();
      } else {
        row.key.clear();
        row.value.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final inferred = _inferred;
    final busy = _busy != null;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Column(
        children: [
          AppHeader(
            title: 'Fill&buy'.tr(),
            onBack: () => popOrGo(context, '/'),
          ),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsetsDirectional.fromSTEB(16.w, 12.w, 16.w, 20.w),
              children: [
                const FillBuySteps(),
                SizedBox(height: 12.w),
                FillBuySection(
                  title: 'Product Details'.tr(),
                  hint: '(* required)'.tr(),
                  children: [
                    FillBuyLabeled(
                      label: 'Product Link'.tr(),
                      required: true,
                      child: FillBuyTextField(
                        controller: _link,
                        hint: 'Input the product link here'.tr(),
                        minLines: 2,
                        maxLength: maxLinkLength,
                        keyboardType: TextInputType.url,
                        onChanged: (_) => setState(() => _platform = null),
                      ),
                    ),
                    FillBuyLabeled(
                      label: 'Platform'.tr(),
                      required: true,
                      child: inferred != null
                          ? FillBuyInferredPlatform(
                              label: manualPlatformLabel(inferred)!,
                            )
                          : FillBuyPlatformButton(
                              label: manualPlatformLabel(_platform),
                              onPressed: () => unawaited(_pickPlatform()),
                            ),
                    ),
                    FillBuyLabeled(
                      label: 'Product Name'.tr(),
                      required: true,
                      child: FillBuyTextField(
                        controller: _name,
                        hint: 'Input the product name here'.tr(),
                        maxLength: 500,
                      ),
                    ),
                    FillBuyLabeled(
                      label: 'Seller'.tr(),
                      required: true,
                      child: FillBuyTextField(
                        controller: _seller,
                        hint: 'Seller'.tr(),
                        maxLength: 200,
                      ),
                    ),
                    FillBuyLabeled(
                      label: 'Specifications'.tr(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8.w,
                        children: [
                          for (final row in _specs)
                            FillBuySpecRow(
                              key: ObjectKey(row),
                              keyController: row.key,
                              valueController: row.value,
                              onDelete: () => _removeSpec(row),
                            ),
                          FillBuyAddSpecButton(onPressed: _addSpec),
                        ],
                      ),
                    ),
                    FillBuyLabeled(
                      label: 'Product image'.tr(),
                      child: FillBuyImageSlot(
                        bytes: _imageBytes,
                        uploading: _uploading,
                        onAdd: () => unawaited(_pickImage()),
                        onRemove: () => setState(() {
                          _imageBytes = null;
                          _imageId = null;
                        }),
                      ),
                    ),
                    FillBuyLabeled(
                      label: 'Notes'.tr(),
                      child: FillBuyTextField(
                        controller: _notes,
                        hint: 'Notes'.tr(),
                        minLines: 3,
                        maxLength: 1000,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.w),
                FillBuySection(
                  title: 'Fee'.tr(),
                  children: [
                    FillBuyLabeled(
                      label: 'Unit Price(CNY)'.tr(),
                      required: true,
                      child: FillBuyTextField(
                        controller: _price,
                        hint: 'Enter unit price in CNY, eg 9900'.tr(),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Quantity'.tr(),
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        FillBuyStepper(
                          value: _quantity,
                          min: 1,
                          max: maxManualQuantity,
                          onChanged: (value) =>
                              setState(() => _quantity = value),
                        ),
                      ],
                    ),
                    FillBuyLabeled(
                      label: 'Domestic Shipping'.tr(),
                      required: true,
                      child: FillBuyTextField(
                        controller: _shipping,
                        hint: '0',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    _FeeStatement(),
                    _FreightLine(),
                  ],
                ),
              ],
            ),
          ),
          FillBuyFooter(
            agreed: _agreed,
            attention: _attention,
            total: formatMinor(_total),
            busyCart: _busy == _Mode.cart,
            busy: busy,
            onAgree: () => setState(() {
              _agreed = !_agreed;
              if (_agreed) _attention = 0;
            }),
            onCart: () => unawaited(_submit(_Mode.cart)),
            onSubmit: () => unawaited(_submit(_Mode.order)),
          ),
        ],
      ),
    );
  }
}

class _FeeStatement extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(12.w),
    decoration: BoxDecoration(
      color: AppColors.pageBackground,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6.w,
      children: [
        Text(
          'Fee Statement'.tr(),
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.captionStrong,
          ),
        ),
        Text(
          'On this page, you are submitting third-party products (JD, Pinduoduo, and Dewu (POIZON)). We can only help you contact the seller in the link for product consultation, purchase for you, and arrange third-party logistics delivery services. We cannot distinguish the quality or authenticity of goods. Please note this before purchasing.'
              .tr(),
          style: TextStyle(
            fontSize: 11.5.sp,
            height: 1.6,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}

class _FreightLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 8.w,
    children: [
      Expanded(
        child: Text(
          'International shipping is charged separately'.tr(),
          style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
        ),
      ),
      InkWell(
        onTap: () =>
            unawaited(const FreightEstimatorRoute().push<void>(context)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '${'Freight Estimator'.tr()} ›',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    ],
  );
}
