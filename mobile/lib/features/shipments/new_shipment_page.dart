import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/router.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/idempotency.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/addresses/models/address_response.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../addresses/data/addresses.dart';
import 'data/shipment_format.dart';
import 'data/shipment_models.dart';
import 'data/shipments_repository.dart';
import 'shipment_refresh.dart';
import 'widgets/address_section.dart';
import 'widgets/address_select_sheet.dart';
import 'widgets/parcel_widgets.dart';
import 'widgets/shipping_type_section.dart';
import 'widgets/signed_in_gate.dart';

/// Combine packages (the website's `shipments/new`): the address, the parcels
/// picked on the Warehouse tab, a server quote's routes, and Submit.
class NewShipmentPage extends StatelessWidget {
  const NewShipmentPage({super.key, required this.packageIds});

  /// Comma-separated package IDs.
  final String packageIds;

  @override
  Widget build(BuildContext context) => SignedInGate(
    location: NewShipmentRoute(ids: packageIds).location,
    placeholder: const _Frame(body: _ShipmentLoading()),
    builder: (session) => _NewShipment(
      key: ValueKey((packageIds, session)),
      packageIds: packageIds,
    ),
  );
}

List<String> parsePackageIds(String value) => {
  for (final id in value.split(','))
    if (id.trim().isNotEmpty) id.trim(),
}.toList();

class _NewShipment extends ConsumerStatefulWidget {
  const _NewShipment({super.key, required this.packageIds});

  final String packageIds;

  @override
  ConsumerState<_NewShipment> createState() => _NewShipmentState();
}

class _NewShipmentState extends ConsumerState<_NewShipment> {
  late final List<String> _ids = parsePackageIds(widget.packageIds);

  List<ShipmentParcel>? _parcels;
  ApiFailure? _parcelError;
  bool _parcelLoadFinished = false;

  String? _chosenAddressId;

  /// The routes of the last quote and the one the customer picked.
  List<ChosenRoute> _routes = const [];
  ChosenRoute? _route;
  String? _quoteReason;
  ApiFailure? _quoteFailure;

  /// The address the routes were quoted for, and the one being quoted.
  String? _quotedFor;
  String? _quotingFor;
  int _quoteToken = 0;

  bool _submitting = false;
  ({String body, String key})? _attempt;

  ShipmentsRepository get _repository => ref.read(shipmentsRepositoryProvider);
  Toaster get _toaster => ref.read(toasterProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_loadParcels());
  }

  void _goToLogin() =>
      LoginRoute(from: NewShipmentRoute(ids: widget.packageIds).location)
          .go(context);

  Future<void> _loadParcels() async {
    setState(() {
      _parcels = null;
      _parcelError = null;
    });
    try {
      final found = await Future.wait(_ids.map(_repository.parcel));
      if (!mounted) return;
      setState(() {
        _parcels = found.nonNulls.toList();
        _parcelLoadFinished = true;
      });
      _syncQuote();
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
      } else {
        setState(() {
          _parcelError = failure;
          _parcelLoadFinished = true;
        });
      }
    }
  }

  /// The chosen address, else the default one, else the first (the website's
  /// `selectedAddress`).
  Address$Response? _selectedAddress(List<Address$Response> list) =>
      list.where((a) => a.id == _chosenAddressId).firstOrNull ??
      list.where((a) => a.isDefault).firstOrNull ??
      list.firstOrNull;

  /// The website quotes only when every parcel is eligible.
  bool get _canQuote {
    final parcels = _parcels;
    return parcels != null &&
        parcels.isNotEmpty &&
        parcels.every((parcel) => parcel.eligible);
  }

  void _syncQuote() {
    if (!mounted || !_canQuote) return;
    final list = ref.read(addressesProvider).value;
    final address = list == null ? null : _selectedAddress(list);
    if (address == null) return;
    if (_quotedFor == address.id || _quotingFor == address.id) return;
    unawaited(_requestQuote(address.id));
  }

  void _resetQuote() {
    _quoteToken++;
    setState(() {
      _routes = const [];
      _route = null;
      _quotedFor = null;
      _quotingFor = null;
      _quoteReason = null;
      _quoteFailure = null;
    });
  }

  Future<void> _requestQuote(String addressId) async {
    final token = ++_quoteToken;
    _quotingFor = addressId;
    try {
      final quote = await _repository.quote([
        for (final parcel in _parcels!) parcel.id,
      ], addressId);
      if (!mounted || token != _quoteToken) return;
      final quoteId = quote.quoteId;
      final reason = quote.failureMessage;
      final noRouteReason = reason != null && reason.trim().isNotEmpty
          ? reason
          : null;
      final routes = quoteId == null || noRouteReason != null
          ? <ChosenRoute>[]
          : [
              for (final route in quote.routes)
                ChosenRoute(
                  route: route,
                  quoteId: quoteId,
                  addressId: addressId,
                  expiresAt: quote.expiresAt,
                ),
            ];
      setState(() {
        _routes = routes;
        _route = routes.firstOrNull;
        _quotedFor = addressId;
        _quotingFor = null;
        _quoteReason = noRouteReason;
        _quoteFailure = null;
      });
    } on ApiFailure catch (failure) {
      if (!mounted || token != _quoteToken) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
        return;
      }
      setState(() {
        _routes = const [];
        _route = null;
        _quotedFor = addressId;
        _quotingFor = null;
        _quoteReason = null;
        _quoteFailure = failure;
      });
    }
  }

  Future<void> _openAddressSheet(Address$Response? selected) async {
    final result = await showAddressSelectSheet(
      context,
      selectedId: selected?.id,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case AddressPicked(:final id):
        // The website drops the chosen route when the address changes.
        if (id != selected?.id) {
          setState(() => _chosenAddressId = id);
          _resetQuote();
          _syncQuote();
        }
      case AddressEditRequested(:final id):
        await _openAddressForm(id);
      case AddressAddRequested():
        await _openAddressForm(null);
    }
  }

  /// The address form; a saved address becomes the chosen one, like the
  /// website's `addressApplyAddress`.
  Future<void> _openAddressForm(String? id) async {
    final before = {
      for (final a in ref.read(addressesProvider).value ?? const []) a.id,
    };
    await AddressFormRoute(id: id).push<void>(context);
    if (!mounted) return;
    ref.invalidate(addressesProvider);
    final List<Address$Response> list;
    try {
      list = await ref.read(addressesProvider.future);
    } on ApiFailure {
      return;
    }
    if (!mounted) return;
    final added = list.where((a) => !before.contains(a.id)).firstOrNull;
    setState(() => _chosenAddressId = added?.id ?? id ?? _chosenAddressId);
    // The address may have changed under the same ID: quote again.
    _resetQuote();
    _syncQuote();
  }

  Future<void> _submit(Address$Response? address) async {
    if (_submitting) return;
    final route = _route;
    if (address == null) {
      _toaster.error('Please select a shipping address'.tr());
      return;
    }
    final parcels = _parcels;
    if (parcels == null || parcels.isEmpty) {
      _toaster.error('Please select at least one parcel'.tr());
      return;
    }
    if (route == null) {
      _toaster.error('Please select a shipping channel'.tr());
      return;
    }
    if (!_canQuote) {
      _toaster.error('Please select at least one parcel'.tr());
      return;
    }
    final expires = route.expiresAt;
    if (route.addressId != address.id ||
        (expires != null && !expires.isAfter(DateTime.now()))) {
      _resetQuote();
      _toaster.error('Checkout expired'.tr());
      _syncQuote();
      return;
    }
    final packageIds = [for (final parcel in parcels) parcel.id];
    // One key per distinct request: a retry after a timeout sends the same
    // key, so the server returns the first shipment instead of making two.
    final body = [
      address.id,
      packageIds.join(','),
      route.quoteId,
      route.route.code,
    ].join('|');
    if (_attempt?.body != body) {
      _attempt = (body: body, key: IdempotencyKey().value);
    }
    setState(() => _submitting = true);
    try {
      await _repository.createShipment(
        addressId: address.id,
        packageIds: packageIds,
        quoteId: route.quoteId,
        routeCode: route.route.code,
        key: _attempt!.key,
      );
      if (!mounted) return;
      _toaster.success('Created successfully'.tr());
      invalidateShipmentCaches(ref);
      // Like the website: on to the parcel list (the new shipment is being
      // consolidated: Processing), and Back must not return to this form.
      const ForwardingRoute(tab: '1').go(context);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      if (failure is UnauthorizedFailure) {
        _goToLogin();
        return;
      }
      _toaster.error(failure.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(addressesProvider, (_, next) {
      if (next.hasValue) _syncQuote();
    });
    final addresses = ref.watch(addressesProvider);
    final list = addresses.value;
    final addressError = addresses.error;
    final address = list == null ? null : _selectedAddress(list);
    final firstLoading =
        !_parcelLoadFinished || (list == null && addresses.isLoading);
    final quoteLoading =
        address != null && _canQuote && _quotedFor != address.id;
    final canSubmit = !quoteLoading && _route != null;

    return PopScope(
      canPop: !_submitting,
      child: _Frame(
        onBack: () {
          if (!_submitting) popOrGo(context, const ForwardingRoute().location);
        },
        body: firstLoading
            ? const _ShipmentLoading()
            : _ShipmentSections(
                children: [
                  if (list == null && addresses.hasError)
                    Material(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14.w),
                      child: ErrorState(
                        compact: true,
                        failure: addressError is ApiFailure
                            ? addressError
                            : null,
                        onRetry: () => ref.invalidate(addressesProvider),
                      ),
                    )
                  else
                    ShippingAddressSection(
                      address: address,
                      onChange: () => unawaited(_openAddressSheet(address)),
                      onAdd: () => unawaited(_openAddressForm(null)),
                      onEdit: () => unawaited(_openAddressForm(address?.id)),
                    ),
                  _ParcelsSection(
                    parcels: _parcels,
                    error: _parcelError,
                    onRetry: () => unawaited(_loadParcels()),
                  ),
                  if (address != null)
                    ShippingTypeSection(
                      loading: quoteLoading,
                      routes: _routes,
                      selected: _route,
                      reason: _quoteReason,
                      failure: _quoteFailure,
                      onSelect: (route) => setState(() => _route = route),
                      onRetry: () {
                        if (_quoteFailure == null) return;
                        _resetQuote();
                        _syncQuote();
                      },
                    ),
                ],
              ),
        submit: firstLoading
            ? null
            : _SubmitBar(
                enabled: canSubmit,
                busy: _submitting,
                onSubmit: canSubmit ? () => unawaited(_submit(address)) : null,
              ),
      ),
    );
  }
}

class _ShipmentSections extends StatelessWidget {
  const _ShipmentSections({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: EdgeInsets.fromLTRB(16.w, 12.w, 16.w, 20.w),
    itemCount: children.length,
    separatorBuilder: (_, _) => SizedBox(height: 12.w),
    itemBuilder: (_, index) => children[index],
  );
}

class _ShipmentLoading extends StatelessWidget {
  const _ShipmentLoading();

  @override
  Widget build(BuildContext context) => const _ShipmentSections(
    children: [ShippingAddressSection.loading(), _ParcelsSection.loading()],
  );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.body, this.submit, this.onBack});

  final Widget body;
  final Widget? submit;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.pageBackground,
    body: Column(
      children: [
        AppHeader(title: 'Combine packages'.tr(), onBack: onBack),
        Expanded(child: body),
        ?submit,
      ],
    ),
  );
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar({
    required this.enabled,
    required this.busy,
    required this.onSubmit,
  });

  final bool enabled;
  final bool busy;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(top: BorderSide(color: AppColors.borderHairline)),
      boxShadow: [
        BoxShadow(
          color: Color(0x0D000000),
          offset: Offset(0, -4),
          blurRadius: 16,
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 28),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.w, 16.w, 0),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Opacity(
            opacity: enabled && !busy ? 1 : 0.5,
            child: Semantics(
              button: true,
              enabled: enabled && !busy,
              label: 'Submit'.tr(),
              excludeSemantics: true,
              onTap: busy ? null : onSubmit,
              child: Material(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: busy ? null : onSubmit,
                  child: Container(
                    height: 44,
                    constraints: BoxConstraints(minWidth: 96.w),
                    padding: EdgeInsets.symmetric(horizontal: 30.w),
                    alignment: Alignment.center,
                    child: busy
                        ? SizedBox.square(
                            dimension: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : Text(
                            'Submit'.tr(),
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onPrimary,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ParcelsSection extends StatelessWidget {
  const _ParcelsSection({
    required this.parcels,
    required this.error,
    required this.onRetry,
  });

  const _ParcelsSection.loading()
    : parcels = null,
      error = null,
      onRetry = null;

  final List<ShipmentParcel>? parcels;
  final ApiFailure? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final parcels = this.parcels;
    final loading = error == null && parcels == null;
    final totalWeight =
        parcels != null &&
            parcels.isNotEmpty &&
            parcels.every((parcel) => parcel.weightGrams != null)
        ? formatParcelWeight(
            parcels.fold<int>(0, (sum, parcel) => sum + parcel.weightGrams!),
          )
        : null;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16.w, 16.w, 16.w, 4.w),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14.w),
      ),
      child: Semantics(
        liveRegion: loading,
        label: loading ? 'Loading'.tr() : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (loading)
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: 64, height: 16),
                  SkeletonBox(width: 118, height: 13),
                ],
              )
            else
              Row(
                spacing: 8.w,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8.w,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Parcels'.tr(),
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (parcels != null)
                          Container(
                            constraints: BoxConstraints(
                              minWidth: 20.w,
                              minHeight: 20.w,
                            ),
                            padding: EdgeInsets.symmetric(horizontal: 6.w),
                            decoration: BoxDecoration(
                              color: AppColors.borderHairline,
                              borderRadius: BorderRadius.circular(10.w),
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Text(
                                '${parcels.length}',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (totalWeight != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 170.w),
                      child: Wrap(
                        spacing: 4.w,
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Total weight:'.tr(),
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12.sp,
                            ),
                          ),
                          Text(
                            totalWeight,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            SizedBox(height: 4.w),
            if (error case final ApiFailure failure)
              ErrorState(compact: true, failure: failure, onRetry: onRetry!)
            else if (loading)
              const _ParcelRows(
                children: [
                  _ParcelSkeletonRow(),
                  _ParcelSkeletonRow(),
                  _ParcelSkeletonRow(),
                ],
              )
            else if (parcels!.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 40.w),
                child: Text(
                  'No parcel data'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
                ),
              )
            else
              _ParcelRows(
                children: [
                  for (final parcel in parcels) _ParcelRow(parcel: parcel),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ParcelRows extends StatelessWidget {
  const _ParcelRows({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, row) in children.indexed) ...[
        if (index > 0)
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.borderHairline,
          ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12.w),
          child: row,
        ),
      ],
    ],
  );
}

class _ParcelRow extends StatelessWidget {
  const _ParcelRow({required this.parcel});

  final ShipmentParcel parcel;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12.w,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6.w,
          children: [
            Text(
              parcel.number.isEmpty ? '—' : parcel.number,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.text,
              ),
            ),
            if (parcel.attributes.isNotEmpty)
              ParcelAttributes(attributes: parcel.attributes, compact: true),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.only(top: 1.w),
        child: Text(
          formatParcelWeight(parcel.weightGrams),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
      ),
    ],
  );
}

class _ParcelSkeletonRow extends StatelessWidget {
  const _ParcelSkeletonRow();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12.w,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8.w,
          children: [
            const SkeletonBox(width: 150, height: 14),
            SkeletonBox(width: 78, height: 18.w, radius: 4.w),
          ],
        ),
      ),
      const SkeletonBox(width: 56, height: 14),
    ],
  );
}
