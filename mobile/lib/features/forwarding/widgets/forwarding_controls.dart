import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../core/ui/toaster.dart';
import 'forwarding_icons.dart';

/// Copies [text] and tells the customer ([success] / [failure] are the
/// already translated toasts of the website page the copy button is on).
Future<void> copyForwardingText(
  WidgetRef ref,
  String text, {
  required String success,
  required String failure,
}) async {
  final toaster = ref.read(toasterProvider);
  try {
    await Clipboard.setData(ClipboardData(text: text));
    toaster.success(success);
  } on Object {
    toaster.error(failure);
  }
}

/// The 24x24 copy button next to a number.
class CopyIconButton extends StatelessWidget {
  const CopyIconButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = '#9CA3AF',
    this.side = 24,
  });

  final String label;
  final VoidCallback onTap;
  final String color;
  final double side;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: InkResponse(
      onTap: onTap,
      radius: 18,
      child: SizedBox.square(
        dimension: side.w,
        child: Center(
          child: SvgPicture.string(
            forwardingCopySvg(color),
            width: 16.w,
            height: 16.w,
          ),
        ),
      ),
    ),
  );
}

/// The round check circle of a selectable parcel (20 px, primary when on).
class RoundCheck extends StatelessWidget {
  const RoundCheck({
    super.key,
    required this.selected,
    required this.onTap,
    required this.label,
    this.enabled = true,
  });

  final bool selected;
  final VoidCallback? onTap;
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    enabled: enabled,
    inMutuallyExclusiveGroup: false,
    label: label,
    excludeSemantics: true,
    onTap: enabled ? onTap : null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: SizedBox.square(
        dimension: 28.w,
        child: Center(
          child: Container(
            width: 20.w,
            height: 20.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : AppColors.background,
              border: selected
                  ? null
                  : Border.all(color: const Color(0xFFC4C8CE), width: 2),
            ),
            alignment: Alignment.center,
            child: selected
                ? SvgPicture.string(
                    forwardingCheckSvg,
                    width: 12.w,
                    height: 12.w,
                  )
                : null,
          ),
        ),
      ),
    ),
  );
}

/// The rounded white card of a list row; the whole card is one tap target
/// when [onTap] is given.
class ForwardingCard extends StatelessWidget {
  const ForwardingCard({
    super.key,
    required this.child,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    child: Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(16.w), child: child),
      ),
    ),
  );
}

/// `x1`, `11.5 / #6B7078`: unit labels stay left-to-right.
class LtrText extends StatelessWidget {
  const LtrText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: style, textDirection: TextDirection.ltr);
}
