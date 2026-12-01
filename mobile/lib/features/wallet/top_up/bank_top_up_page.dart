import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/navigation.dart';
import '../../../app/router.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../core/ui/toaster.dart';
import '../../../gen/payments/models/bank_account.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../me/data/me_entries.dart';
import '../../payment/data/purchase_payment_repository.dart';
import '../../product/widgets/image_preview.dart';
import 'top_up_data.dart';
import 'top_up_footer.dart';

class BankTopUpPage extends ConsumerStatefulWidget {
  const BankTopUpPage({
    super.key,
    required this.amount,
    required this.bankAccountId,
    this.purchase,
    this.checkout,
  });

  final String amount;
  final String bankAccountId;
  final String? purchase;
  final String? checkout;

  @override
  ConsumerState<BankTopUpPage> createState() => _BankTopUpPageState();
}

class _BankTopUpPageState extends ConsumerState<BankTopUpPage> {
  final _account = TextEditingController();
  final _remark = TextEditingController();
  ({XFile file, String mimeType, Uint8List bytes})? _proof;
  Future<void>? _proofPreview;
  bool _tried = false;
  bool _picking = false;
  bool _submitting = false;

  bool get _busy => _submitting || _picking;

  @override
  void dispose() {
    _account.dispose();
    _remark.dispose();
    super.dispose();
  }

  void _back() {
    if (_busy) return;
    popOrGo(
      context,
      TopUpMethodRoute(
        amount: widget.amount,
        purchase: widget.purchase,
        checkout: widget.checkout,
      ).location,
    );
  }

  Future<void> _pick() async {
    if (_busy || _proof != null) return;
    final toaster = ref.read(toasterProvider);
    setState(() => _picking = true);
    try {
      final file = await ref.read(transferProofPickerProvider)();
      if (!mounted || file == null) return;
      final mimeType = transferProofMimeType(file.name, file.mimeType);
      final length = await file.length();
      if (!mounted) return;
      switch (validateTransferProof(file.name, mimeType, length)) {
        case TransferProofError.format:
          toaster.error(
            'Invalid file format Please upload {formats} image files'.tr(
              namedArgs: {'formats': 'PNG/JPG/JPEG'},
            ),
          );
        case TransferProofError.filename:
          toaster.error('Invalid file name Cannot contain commas'.tr());
        case TransferProofError.size:
          toaster.error(
            'Image size cannot exceed {maxMb}MB'.tr(
              namedArgs: {'maxMb': '$maxTransferProofMb'},
            ),
          );
        case null:
          final bytes = await file.readAsBytes();
          if (mounted) _proof = (file: file, mimeType: mimeType!, bytes: bytes);
      }
    } on Object {
      if (mounted) toaster.error('Something went wrong'.tr());
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _previewProof() async {
    final proof = _proof;
    if (proof == null || _proofPreview != null) return;
    final preview = showImagePreview(
      context,
      localImages: [proof.bytes],
      initialIndex: 0,
      hero: false,
    );
    _proofPreview = preview;
    try {
      await preview;
    } finally {
      _proofPreview = null;
    }
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) ref.read(toasterProvider).success('Copied successfully'.tr());
  }

  Future<void> _submit(int amount, BankAccount bank, String amountLabel) async {
    if (_busy) return;
    final toaster = ref.read(toasterProvider);
    final proof = _proof;
    if (_account.text.trim().isEmpty || proof == null) {
      setState(() => _tried = true);
      toaster.error(
        _account.text.trim().isEmpty
            ? 'Please enter account'.tr()
            : 'Please upload image(s)'.tr(),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await submitBankTopUp(
        ref,
        amount: amount,
        bankId: bank.id,
        account: _account.text,
        remark: _remark.text,
        proofBytes: proof.bytes,
        proofFilename: proof.file.name,
        mimeType: proof.mimeType,
      );
      // The viewer sits above this route. Wait for it to close before
      // returning the submitted amount to the payment-method page.
      if (_proofPreview case final preview?) await preview;
      if (!mounted) return;
      final router = GoRouter.of(context);
      if (router.canPop()) {
        router.pop(amountLabel);
      } else {
        TopUpSubmittedRoute(
          purchase: widget.purchase,
          checkout: widget.checkout,
          $extra: amountLabel,
        ).go(context);
      }
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      toaster.error(failure.messageWithFallback('Failed to submit'.tr()));
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = parseTopUpAmount(widget.amount);
    final state = amount == null ? null : ref.watch(topUpOptionsProvider);
    final options = state?.asData?.value;
    final bank = options == null
        ? null
        : topUpBanks(options)
              .where((bank) => bank.id == widget.bankAccountId)
              .firstOrNull;
    final allowed =
        amount != null &&
        options != null &&
        isTopUpAmountAllowed(amount, options);
    final amountLabel = allowed && bank != null
        ? formatPaymentAmount(amount, options.currency)
        : null;

    final Widget body;
    if (state?.isLoading == true) {
      body = const Center(child: AppSpinner());
    } else if (state?.hasError == true) {
      body = ErrorState(
        failure: state!.error as ApiFailure?,
        onRetry: () => ref.invalidate(topUpOptionsProvider),
      );
    } else if (!allowed) {
      body = Padding(
        padding: EdgeInsets.all(16.w),
        child: Text('Invalid recharge amount'.tr()),
      );
    } else if (bank == null) {
      body = Padding(
        padding: EdgeInsets.all(16.w),
        child: Text('Unsupported payment method'.tr()),
      );
    } else {
      body = ListView(
        padding: EdgeInsets.fromLTRB(16.w, 14.w, 16.w, 20.w),
        children: [
          _TransferCard(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4.w,
              children: [
                Text(
                  'Actual Payable:'.tr(),
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  amountLabel!,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 24.sp,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.w),
          _BankDetails(bank: bank, onCopy: _copy),
          if (bank.instructions.isNotEmpty) ...[
            SizedBox(height: 12.w),
            _TransferCard(
              color: const Color(0xFFFFF7EC),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.w),
              child: DefaultTextStyle(
                style: TextStyle(
                  fontFamily: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.fontFamily,
                  fontSize: 12.sp,
                  height: 1.6,
                  color: const Color(0xFF7C4A12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2.w,
                  children: [
                    Text(
                      'Notice:'.tr(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(bank.instructions),
                  ],
                ),
              ),
            ),
          ],
          SizedBox(height: 12.w),
          _TransferCard(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14.w,
              children: [
                _FormField(
                  label: 'Account'.tr(),
                  required: true,
                  child: _TransferInput(
                    controller: _account,
                    hint: 'Please enter account'.tr(),
                    enabled: !_submitting,
                    invalid: _tried && _account.text.trim().isEmpty,
                    onChanged: (_) {
                      if (_tried) setState(() {});
                    },
                  ),
                ),
                _FormField(
                  label: 'Remark'.tr(),
                  child: _TransferInput(
                    controller: _remark,
                    hint: 'Please enter remark'.tr(),
                    enabled: !_submitting,
                    multiline: true,
                  ),
                ),
                _FormField(
                  label: 'Upload Image(s)'.tr(),
                  required: true,
                  child: _ProofField(
                    bytes: _proof?.bytes,
                    invalid: _tried && _proof == null,
                    onPick: _busy ? null : _pick,
                    onPreview: _previewProof,
                    onRemove: _busy
                        ? null
                        : () => setState(() => _proof = null),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: Column(
          children: [
            AppHeader(
              title: bank?.label ?? 'Bank transfer'.tr(),
              onBack: _back,
            ),
            Expanded(child: body),
          ],
        ),
        bottomNavigationBar: amountLabel == null
            ? null
            : TopUpFooter(
                child: PrimaryButton(
                  label: 'Submit'.tr(),
                  size: AppButtonSize.transfer,
                  loading: _submitting,
                  onPressed: _picking
                      ? null
                      : () => _submit(amount!, bank!, amountLabel),
                ),
              ),
      ),
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({
    required this.padding,
    required this.child,
    this.color = AppColors.background,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16.w),
    ),
    child: child,
  );
}

class _BankDetails extends StatelessWidget {
  const _BankDetails({required this.bank, required this.onCopy});

  final BankAccount bank;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Bank transfer'.tr(), '${bank.bankName} · ${bank.currency}'),
      ('Payee'.tr(), bank.accountHolder),
      ('Account'.tr(), bank.accountNumber),
      ('SWIFT', bank.swift),
      ('Country'.tr(), bank.country),
    ].where((row) => row.$2.isNotEmpty).toList();
    return _TransferCard(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.w),
      child: Column(
        children: [
          for (var index = 0; index < rows.length; index++)
            Container(
              decoration: index == rows.length - 1
                  ? null
                  : const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.borderHairline),
                      ),
                    ),
              padding: EdgeInsets.symmetric(vertical: 10.w),
              child: Row(
                spacing: 10.w,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2.w,
                      children: [
                        Text(
                          rows[index].$1,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.subtle,
                          ),
                        ),
                        Text(
                          rows[index].$2,
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Tooltip(
                    message: 'Copy {label}'.tr(
                      namedArgs: {'label': rows[index].$1},
                    ),
                    child: Material(
                      color: const Color(0xFFFFF3F1),
                      borderRadius: BorderRadius.circular(10.w),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onCopy(rows[index].$2),
                        child: SizedBox.square(
                          dimension: 36.w,
                          child: Center(
                            child: SvgPicture.string(
                              _copySvg,
                              width: 16.w,
                              height: 16.w,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.label,
    required this.child,
    this.required = false,
  });

  final String label;
  final Widget child;
  final bool required;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6.w,
    children: [
      Text.rich(
        TextSpan(
          text: label,
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.primary),
              ),
          ],
        ),
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
      ),
      child,
    ],
  );
}

class _TransferInput extends StatelessWidget {
  const _TransferInput({
    required this.controller,
    required this.hint,
    required this.enabled,
    this.invalid = false,
    this.multiline = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final bool invalid;
  final bool multiline;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.w),
      borderSide: BorderSide(
        color: invalid ? AppColors.primary : AppColors.divider,
      ),
    );
    return SizedBox(
      height: multiline ? 84 : 44,
      child: TextField(
        controller: controller,
        enabled: enabled,
        minLines: null,
        maxLines: multiline ? null : 1,
        expands: multiline,
        onChanged: onChanged,
        textAlignVertical: multiline
            ? TextAlignVertical.top
            : TextAlignVertical.center,
        style: TextStyle(fontSize: 13.5.sp, color: AppColors.text),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13.5.sp, color: AppColors.subtle),
          isDense: true,
          filled: true,
          fillColor: AppColors.background,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 12.w,
            vertical: 10.w,
          ),
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: border,
        ),
      ),
    );
  }
}

class _ProofField extends StatelessWidget {
  const _ProofField({
    required this.bytes,
    required this.invalid,
    required this.onPick,
    required this.onPreview,
    required this.onRemove,
  });

  final Uint8List? bytes;
  final bool invalid;
  final VoidCallback? onPick;
  final VoidCallback onPreview;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.refreshHeader,
      borderRadius: BorderRadius.circular(12.w),
    ),
    child: CustomPaint(
      foregroundPainter: TransferProofBorder(
        color: invalid ? AppColors.primary : AppColors.divider,
        radius: 12.w,
      ),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Row(
          spacing: 12.w,
          children: [
            if (bytes case final imageBytes?)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Semantics(
                    button: true,
                    label: 'Preview image'.tr(),
                    onTap: onPreview,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onPreview,
                      child: SizedBox.square(
                        dimension: 72.w,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10.w),
                          child: Image.memory(
                            imageBytes,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => DecoratedBox(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment(-0.34, -0.94),
                                  end: Alignment(0.34, 0.94),
                                  colors: [
                                    Color(0xFFE8F0FB),
                                    Color(0xFFCFDDF3),
                                  ],
                                ),
                              ),
                              child: Center(
                                child: SvgPicture.string(
                                  _receiptSvg,
                                  width: 30.w,
                                  height: 30.w,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: -6.w,
                    top: -6.w,
                    child: Tooltip(
                      message: 'Remove image'.tr(),
                      child: Material(
                        shape: const CircleBorder(),
                        color: const Color(0x99000000),
                        clipBehavior: Clip.antiAlias,
                        child: AbsorbPointer(
                          absorbing: onRemove == null,
                          child: InkWell(
                            onTap: onRemove,
                            child: SizedBox.square(
                              dimension: 20.w,
                              child: Center(
                                child: SvgPicture.string(
                                  _removeSvg,
                                  width: 9.w,
                                  height: 9.w,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              Tooltip(
                message: 'Upload transfer receipt'.tr(),
                child: Material(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10.w),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onPick,
                    child: SizedBox.square(
                      dimension: 72.w,
                      child: Center(
                        child: SvgPicture.string(
                          _addSvg,
                          width: 24.w,
                          height: 24.w,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Text(
                "${'Transfer receipt, 1 image'.tr()}\nPNG / JPG",
                style: TextStyle(
                  fontSize: 11.sp,
                  height: 1.5,
                  color: AppColors.subtle,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class TransferProofBorder extends CustomPainter {
  const TransferProofBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(stroke / 2),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke;
    for (final metric in path.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 8) {
        canvas.drawPath(
          metric.extractPath(offset, math.min(offset + 4, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(TransferProofBorder oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

const _copySvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#CF0C02" stroke-width="2" stroke-linejoin="round">'
    '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15V6a2 2 0 0 1 2-2h8"/></svg>';
const _receiptSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#5B7BB5" stroke-width="1.6">'
    '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M8.5 8h7M8.5 11.5h7M8.5 15h4"/></svg>';
const _removeSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="3.4" stroke-linecap="round">'
    '<path d="M6 6l12 12M18 6 6 18"/></svg>';
const _addSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#8A8F98" stroke-width="2" stroke-linecap="round">'
    '<path d="M12 5v14M5 12h14"/></svg>';
