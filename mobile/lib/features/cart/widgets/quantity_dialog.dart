import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/primary_button.dart';

const _cancelBackground = Color(0xFFF3F3F5);
const _invalidBorder = Color(0xFFF0A39E);
const _minQuantity = 1;

/// The number [text] stands for when it is a valid quantity (1 to [max]).
int? parseQuantityInput(String text, {required int max}) {
  if (!RegExp(r'^[0-9]+$').hasMatch(text)) return null;
  final value = int.tryParse(text);
  if (value == null || value < _minQuantity || value > max) {
    return null;
  }
  return value;
}

/// Canvas "Quantity" dialog: one numeric input, Cancel / Confirm. [max] is
/// the line's limit (stock, at most 999 like the website); anything above it
/// disables Confirm. Resolves to the typed quantity, or null when cancelled.
Future<int?> showQuantityDialog(
  BuildContext context, {
  required int initial,
  required int max,
}) {
  return showDialog<int>(
    context: context,
    barrierColor: AppColors.scrimDialog,
    builder: (context) => _QuantityDialog(initial: initial, max: max),
  );
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.initial, required this.max});

  final int initial;
  final int max;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.initial}',
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _value => parseQuantityInput(_controller.text, max: widget.max);

  void _confirm() {
    final value = _value;
    if (value != null) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final valid = _value != null;
    return Dialog(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      // The canvas puts the dialog 200 from the top: the keyboard never
      // covers it.
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.fromLTRB(32.w, 200, 32.w, 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: 'Quantity'.tr(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 22.w, 20.w, 18.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Quantity'.tr(),
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              SizedBox(height: 16.w),
              SizedBox(
                height: 50,
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter('${widget.max}'.length),
                  ],
                  onSubmitted: (_) => _confirm(),
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                  decoration: InputDecoration(
                    contentPadding: EdgeInsets.zero,
                    enabledBorder: _border(valid),
                    focusedBorder: _border(valid),
                  ),
                ),
              ),
              if (!valid) ...[
                SizedBox(height: 10.w),
                Text(
                  'Enter a number from 1 to {max}'.tr(
                    namedArgs: {'max': '${widget.max}'},
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5.sp, color: AppColors.primary),
                ),
              ],
              SizedBox(height: 16.w),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Cancel'.tr(),
                      excludeSemantics: true,
                      child: Material(
                        color: _cancelBackground,
                        borderRadius: BorderRadius.circular(22),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: SizedBox(
                            height: 44,
                            child: Center(
                              child: Text(
                                'Cancel'.tr(),
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Confirm'.tr(),
                      onPressed: valid ? _confirm : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(bool valid) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(
      width: 2,
      color: valid ? AppColors.primary : _invalidBorder,
    ),
  );
}
