import 'package:flutter/widgets.dart';

/// Rebuilds everything below it when [locale] changes.
///
/// `'…'.tr()` reads the current translations without depending on the
/// widget tree, so pages that are already built (including the cached tab
/// branches and const widgets) would keep the old language. Marking every
/// descendant dirty refreshes their text while keeping navigation and state.
class LocaleRebuild extends StatefulWidget {
  const LocaleRebuild({super.key, required this.locale, required this.child});

  final Locale locale;
  final Widget child;

  @override
  State<LocaleRebuild> createState() => _LocaleRebuildState();
}

class _LocaleRebuildState extends State<LocaleRebuild> {
  @override
  void didUpdateWidget(LocaleRebuild oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) {
      void mark(Element element) {
        element
          ..markNeedsBuild()
          ..visitChildren(mark);
      }

      (context as Element).visitChildren(mark);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
