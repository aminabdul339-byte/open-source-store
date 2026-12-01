import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../core/ui/toaster.dart';
import '../../../shared/widgets/app_spinner.dart';
import '../../search/data/search_image.dart';
import '../data/checkout_draft.dart';
import '../data/checkout_repository.dart';
import 'checkout_icons.dart';
import 'checkout_photo.dart';

class ProductRemarkSheet extends ConsumerStatefulWidget {
  const ProductRemarkSheet({
    super.key,
    required this.line,
    required this.initial,
    this.readOnly = false,
    this.allowPhotos = true,
  });

  final CheckoutLine line;
  final CheckoutRemark? initial;
  final bool readOnly;

  /// False for a manual order, which carries a text note only.
  final bool allowPhotos;

  @override
  ConsumerState<ProductRemarkSheet> createState() => _ProductRemarkSheetState();
}

// The website's maxlength counts UTF-16 code units. Truncate at a whole
// character so the input and submitted remark use the same 1000-unit limit.
class _RemarkLengthFormatter extends TextInputFormatter {
  const _RemarkLengthFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.length <= maxRemarkLength || !newValue.composing.isCollapsed) {
      return newValue;
    }
    final result = _limitRemark(text);
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }
}

String _limitRemark(String text) {
  if (text.length <= maxRemarkLength) return text;
  var remaining = maxRemarkLength;
  final truncated = StringBuffer();
  for (final character in text.characters) {
    remaining -= character.length;
    if (remaining < 0) break;
    truncated.write(character);
  }
  return truncated.toString();
}

class _ProductRemarkSheetState extends ConsumerState<ProductRemarkSheet> {
  late final _text = TextEditingController(text: widget.initial?.text);
  late final _photos = [...?widget.initial?.photoIds];
  bool _uploading = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_uploading || _photos.length >= maxItemPhotos) return;
    final picker = ref.read(checkoutPhotoPickerProvider);
    final compressor = ref.read(searchImageCompressorProvider);
    final repository = ref.read(checkoutRepositoryProvider);
    final toaster = ref.read(toasterProvider);
    setState(() => _uploading = true);
    try {
      final paths = await picker();
      if (!mounted || paths.isEmpty) return;
      if (_photos.length + paths.length > maxItemPhotos) {
        toaster.error(
          'Cannot upload more than {limit} files'.tr(
            namedArgs: {'limit': '$maxItemPhotos'},
          ),
        );
        return;
      }
      for (final path in paths) {
        try {
          final bytes = await compressForSearchUpload(compressor, path);
          if (!mounted) return;
          final id = await repository.uploadPhoto(bytes);
          if (!mounted) return;
          setState(() => _photos.add(id));
          toaster.success('Upload successful'.tr());
        } on ApiFailure catch (failure) {
          if (!mounted || failure is UnauthorizedFailure) return;
          toaster.error(failure.message);
        } on Object {
          if (!mounted) return;
          toaster.error('Upload failed'.tr());
        }
      }
    } on PlatformException {
      if (mounted) toaster.error('Upload failed'.tr());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _confirm() => Navigator.of(context).pop((
    text: _limitRemark(_text.text.trim()),
    photoIds: List<String>.unmodifiable(_photos),
  ));

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final side = 64.w;
    final muted = TextStyle(fontSize: 10.5.sp, color: const Color(0xFF9CA3AF));
    final readOnly = widget.readOnly;
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(16.w, 8.w, 16.w, 12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36.w,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.sheetHandle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          SizedBox(height: 12.w),
          Text(
            'Product Remark'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 12.w),
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: AppColors.refreshHeader,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              spacing: 10.w,
              children: [
                CheckoutItemImage(url: line.item?.image, side: 40.w, radius: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        line.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.sp),
                      ),
                      Text(
                        line.item?.spec ?? line.sku,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.faint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.w),
          Semantics(
            label: 'Product Remark'.tr(),
            child: SizedBox(
              height: 110,
              child: Stack(
                children: [
                  TextField(
                    controller: _text,
                    readOnly: readOnly,
                    expands: true,
                    maxLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    inputFormatters: const [_RemarkLengthFormatter()],
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.ink,
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'Please enter your requirements for this product'
                              .tr(),
                      hintStyle: TextStyle(
                        fontSize: 13.sp,
                        color: AppColors.faint,
                      ),
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: EdgeInsetsDirectional.fromSTEB(
                        12.w,
                        10.w,
                        12.w,
                        22.w,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 8.w,
                    end: 10.w,
                    child: IgnorePointer(
                      child: ValueListenableBuilder(
                        valueListenable: _text,
                        builder: (context, value, child) => Text(
                          '${value.text.length}/$maxRemarkLength',
                          style: muted,
                          textDirection: TextDirection.ltr,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.allowPhotos) ...[
            SizedBox(height: 12.w),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.w,
              children: [
                for (final id in _photos)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CheckoutPhoto(
                        id: id,
                        side: side,
                        radius: 10,
                        canPreview: true,
                      ),
                      if (!readOnly)
                        PositionedDirectional(
                          top: -6,
                          end: -6,
                          child: Semantics(
                            label: 'Remove photo'.tr(),
                            button: true,
                            child: InkWell(
                              onTap: _uploading
                                  ? null
                                  : () => setState(() => _photos.remove(id)),
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 18.w,
                                height: 18.w,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: Color(0x99000000),
                                  shape: BoxShape.circle,
                                ),
                                child: SvgPicture.string(
                                  checkoutRemoveSvg,
                                  width: 9.w,
                                  height: 9.w,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                if (!readOnly && _photos.length < maxItemPhotos)
                  Semantics(
                    button: true,
                    enabled: !_uploading,
                    excludeSemantics: true,
                    label: 'Add photo'.tr(),
                    onTap: _uploading ? null : _pick,
                    child: Opacity(
                      opacity: _uploading ? 0.5 : 1,
                      child: InkWell(
                        onTap: _uploading ? null : _pick,
                        borderRadius: BorderRadius.circular(10),
                        child: CustomPaint(
                          painter: const _DashedPhotoBorder(),
                          child: SizedBox.square(
                            dimension: side,
                            child: Center(
                              child: _uploading
                                  ? const AppSpinner(size: 20)
                                  : SvgPicture.string(
                                      checkoutCameraSvg,
                                      width: 20.w,
                                      height: 20.w,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 6.w),
            Text('Up to 5 photos per item, 20 per order.'.tr(), style: muted),
          ],
          SizedBox(height: 16.w),
          Row(
            spacing: 10.w,
            children: [
              Expanded(
                child: _SheetAction(
                  label: 'Cancel'.tr(),
                  onPressed: () => Navigator.of(context).pop(),
                  primary: false,
                ),
              ),
              if (!readOnly)
                Expanded(
                  child: _SheetAction(
                    label: 'Confirm'.tr(),
                    onPressed: _uploading ? null : _confirm,
                    primary: true,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.label,
    required this.onPressed,
    required this.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 46),
      backgroundColor: primary ? AppColors.primary : const Color(0xFFF3F3F5),
      foregroundColor: primary ? AppColors.background : AppColors.inkSoft,
      textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
    ),
    child: Text(label),
  );
}

class _DashedPhotoBorder extends CustomPainter {
  const _DashedPhotoBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    canvas.drawRRect(outline, Paint()..color = AppColors.refreshHeader);
    final path = Path()..addRRect(outline.deflate(0.75));
    final border = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (final metric in path.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 6) {
        canvas.drawPath(metric.extractPath(start, start + 3), border);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPhotoBorder oldDelegate) => false;
}
