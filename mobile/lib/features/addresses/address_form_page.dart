import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_failure.dart';
import '../../core/api/dio_provider.dart';
import '../../core/l10n/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../core/ui/toaster.dart';
import '../../gen/addresses/models/address_response.dart';
import '../../gen/addresses/models/save_address_request.dart';
import '../../gen/addresses/models/save_address_request_company.dart';
import '../../gen/addresses/models/save_address_request_email.dart';
import '../../gen/addresses/models/update_address_request.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/skeleton_box.dart';
import 'data/addresses.dart';
import 'widgets/address_fields.dart';
import 'widgets/address_picker_sheet.dart';

class AddressFormPage extends ConsumerStatefulWidget {
  const AddressFormPage({super.key, this.addressId});

  /// Null adds a new address.
  final String? addressId;

  @override
  ConsumerState<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends ConsumerState<AddressFormPage> {
  bool _checkingCachedMiss = false;
  bool _closingMissingAddress = false;

  @override
  void initState() {
    super.initState();
    final id = widget.addressId;
    if (id == null) return;
    final cached = ref.read(addressesProvider);
    // A deep link may refer to an address added since the list was opened.
    if (!cached.isLoading &&
        !cached.hasError &&
        cached.value?.any((address) => address.id == id) == false) {
      _checkingCachedMiss = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.invalidate(addressesProvider);
        setState(() => _checkingCachedMiss = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    final addresses = ref.watch(addressesProvider);
    final id = widget.addressId;
    if (!_checkingCachedMiss && !addresses.hasError && !addresses.isLoading) {
      final items = addresses.requireValue;
      final existing = items.where((address) => address.id == id).firstOrNull;
      if (id == null || existing != null) {
        return _AddressForm(existing: existing, firstAddress: items.isEmpty);
      }
      if (!_closingMissingAddress) {
        _closingMissingAddress = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.read(toasterProvider).error('Address not found.'.tr());
          _closeForm(context);
        });
      }
    }
    return _FormFrame(
      editing: id != null,
      onBack: () => _closeForm(context),
      body: addresses.hasError
          ? ErrorState(
              failure: addresses.error as ApiFailure,
              onRetry: () => ref.invalidate(addressesProvider),
            )
          : ListView(
              padding: EdgeInsets.all(16.w),
              children: [
                AddressSection(
                  title: 'Recipient Info'.tr(),
                  children: const [
                    SkeletonBox(height: 44, radius: 12),
                    SkeletonBox(height: 44, radius: 12),
                  ],
                ),
              ],
            ),
    );
  }
}

void _closeForm(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    const AddressesRoute().go(context);
  }
}

class _AddressForm extends ConsumerStatefulWidget {
  const _AddressForm({required this.existing, required this.firstAddress});

  final Address$Response? existing;
  final bool firstAddress;

  @override
  ConsumerState<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<_AddressForm> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _state;
  late final TextEditingController _city;
  late final TextEditingController _street;
  late final TextEditingController _line2;
  late final TextEditingController _postalCode;
  late final TextEditingController _phone;
  late String _countryCode;
  late String _phoneCode;
  late bool _isDefault;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final address = widget.existing;
    final names = address?.name.trim().split(RegExp(r'\s+')) ?? const [''];
    final firstName = address?.firstName ?? '';
    final lastName = address?.lastName ?? '';
    var state = address?.state ?? '';
    var city = address?.city ?? '';
    if (state.isEmpty && city.contains(',')) {
      final parts = city.split(',').map((part) => part.trim()).toList();
      state = parts.first;
      final remainder = parts.skip(1).join(', ').trim();
      if (remainder.isNotEmpty) city = remainder;
    }
    _firstName = TextEditingController(
      text: firstName.isEmpty ? names.first : firstName,
    );
    _lastName = TextEditingController(
      text: lastName.isEmpty ? names.skip(1).join(' ') : lastName,
    );
    _state = TextEditingController(text: state);
    _city = TextEditingController(text: city);
    _street = TextEditingController(text: address?.addressLine1);
    _line2 = TextEditingController(text: address?.addressLine2);
    _postalCode = TextEditingController(text: address?.postalCode);
    _phone = TextEditingController(text: address?.phone);
    _countryCode = address?.countryCode ?? '';
    _phoneCode = _apiPhoneCode(address?.phoneCode ?? '');
    _isDefault = address?.isDefault ?? false;
  }

  @override
  void dispose() {
    for (final controller in [
      _firstName,
      _lastName,
      _state,
      _city,
      _street,
      _line2,
      _postalCode,
      _phone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCountry() async {
    FocusScope.of(context).unfocus();
    final code = await showAddressPicker(
      context,
      country: true,
      selected: _countryCode,
    );
    if (code == null || !mounted) return;
    final countries = ref.read(addressDestinationsProvider).requireValue;
    final selected = countries.firstWhere((country) => country.code == code);
    setState(() {
      _countryCode = code;
      if (_phoneCode.isEmpty) _phoneCode = selected.dial;
    });
  }

  Future<void> _pickCode() async {
    FocusScope.of(context).unfocus();
    final code = await showAddressPicker(
      context,
      country: false,
      selected: _phoneCode,
    );
    if (code == null || !mounted) return;
    setState(() => _phoneCode = code);
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final existing = widget.existing;
    final toaster = ref.read(toasterProvider);
    try {
      final countries = _countryCode.isEmpty
          ? null
          : await ref.read(addressDestinationsProvider.future);
      if (!mounted) return;
      final country = countries
          ?.where((item) => item.code == _countryCode)
          .firstOrNull;
      final email = existing?.email;
      final company = existing?.company;
      final body = SaveAddressRequest(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        phoneCode: _apiPhoneCode(_phoneCode),
        phone: _phone.text,
        countryCode: country?.code ?? '',
        regionCode: country?.regions.firstOrNull?.code ?? '',
        state: _state.text.trim(),
        city: _city.text,
        postalCode: _postalCode.text,
        addressLine1: _street.text,
        addressLine2: _line2.text.trim(),
        district: existing?.district,
        email: email == null ? null : SaveAddressRequestEmail.fromJson(email),
        company: company == null
            ? null
            : SaveAddressRequestCompany.fromJson(company),
        isDefault: _isDefault || widget.firstAddress,
      );
      final client = ref.read(apiProvider).addresses;
      if (existing == null) {
        await guardApi(() => client.saveAddress(body: body));
      } else {
        await guardApi(
          () => client.updateAddress(
            id: existing.id,
            body: UpdateAddressRequest.fromJson(body.toJson()),
          ),
        );
      }
      if (!mounted) return;
      toaster.success(
        existing == null
            ? 'Address added successfully'.tr()
            : 'Address updated successfully'.tr(),
      );
      ref.invalidate(addressesProvider);
      _closeForm(context);
    } on ApiFailure catch (failure) {
      if (mounted) {
        toaster.error(
          failure.messageWithFallback(
            'Failed to update address, please try again'.tr(),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final countries = ref.watch(addressDestinationsProvider).value;
    final country = countries
        ?.where((item) => item.code == _countryCode)
        .firstOrNull;
    final editing = widget.existing != null;
    return PopScope(
      canPop: !_saving,
      child: _FormFrame(
        editing: editing,
        onBack: () {
          if (!_saving) _closeForm(context);
        },
        footer: AddressFormFooter(
          saveLabel: editing ? 'Save Changes'.tr() : 'Confirm'.tr(),
          saving: _saving,
          onSave: _save,
        ),
        body: AbsorbPointer(
          absorbing: _saving,
          child: AutofillGroup(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 12.w, 16.w, 16.w),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                AddressSection(
                  title: 'Recipient Info'.tr(),
                  children: [
                    AddressFieldGroup(
                      label: 'First Name'.tr(),
                      requiredMark: true,
                      child: AddressTextInput(
                        controller: _firstName,
                        hint: 'Please enter your first name'.tr(),
                        maxLength: 40,
                        autofillHint: AutofillHints.givenName,
                      ),
                    ),
                    AddressFieldGroup(
                      label: 'Last Name'.tr(),
                      requiredMark: true,
                      child: AddressTextInput(
                        controller: _lastName,
                        hint: 'Please enter your last name'.tr(),
                        maxLength: 40,
                        autofillHint: AutofillHints.familyName,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.w),
                AddressSection(
                  title: 'Shipping Location'.tr(),
                  children: [
                    AddressFieldGroup(
                      label: 'country / region'.tr(),
                      requiredMark: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8.w,
                        children: [
                          AddressPickerField(
                            value:
                                country?.name ??
                                widget.existing?.countryName ??
                                '',
                            placeholder: 'Country'.tr(),
                            onPressed: _pickCountry,
                          ),
                          AddressTextInput(
                            controller: _state,
                            hint: 'Province/State'.tr(),
                          ),
                          AddressTextInput(
                            controller: _city,
                            hint: 'City'.tr(),
                          ),
                        ],
                      ),
                    ),
                    AddressFieldGroup(
                      label: 'Address'.tr(),
                      requiredMark: true,
                      child: AddressTextInput(
                        controller: _street,
                        hint: 'Please enter your address'.tr(),
                      ),
                    ),
                    AddressFieldGroup(
                      label: 'Address line 2'.tr(),
                      child: AddressTextInput(
                        controller: _line2,
                        hint: 'Apartment, suite, unit, floor (optional)'.tr(),
                        maxLength: 160,
                        autofillHint: AutofillHints.streetAddressLine2,
                      ),
                    ),
                    AddressFieldGroup(
                      label: 'post code'.tr(),
                      child: AddressTextInput(
                        controller: _postalCode,
                        hint: 'Please enter your postal code'.tr(),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.w),
                AddressSection(
                  title: 'Contact Details'.tr(),
                  children: [
                    AddressFieldGroup(
                      label: 'contact number'.tr(),
                      requiredMark: true,
                      child: Row(
                        spacing: 8.w,
                        children: [
                          SizedBox(
                            width: 110.w,
                            child: AddressPickerField(
                              value: _phoneCode,
                              placeholder: 'Code'.tr(),
                              onPressed: _pickCode,
                            ),
                          ),
                          Expanded(
                            child: AddressTextInput(
                              controller: _phone,
                              hint: 'Please enter your contact number'.tr(),
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.w),
                AddressDefaultSwitch(
                  value: _isDefault,
                  label: 'Set as default address'.tr(),
                  description: 'Use this address for future orders'.tr(),
                  onChanged: (value) => setState(() => _isDefault = value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _apiPhoneCode(String value) {
  final code = value.trim();
  if (code.isEmpty || code.startsWith('+')) return code;
  return '+${code.startsWith('00') ? code.substring(2) : code}';
}

class _FormFrame extends StatelessWidget {
  const _FormFrame({
    required this.editing,
    required this.onBack,
    required this.body,
    this.footer,
  });

  final bool editing;
  final VoidCallback onBack;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.pageBackground,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppHeader(
          title: editing ? 'Edit Address'.tr() : 'Add New Address'.tr(),
          onBack: onBack,
        ),
        Expanded(child: body),
      ],
    ),
    bottomNavigationBar: footer,
  );
}
