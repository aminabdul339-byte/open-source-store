import 'package:flutter/widgets.dart';

/// Rebuilds everything under it from scratch (a fresh `ProviderScope`, so
/// dio, session, router and caches all reset and the router starts at `/`).
/// Used by the debug-only environment switcher.
class RestartHost extends StatefulWidget {
  const RestartHost({super.key, required this.builder, this.notify});

  /// Builds the app; called again on every restart.
  final WidgetBuilder builder;

  /// Shows the message passed to [RestartHost.restart], once the new tree is
  /// up. Defaults to nothing (the app wires its toast).
  final void Function(String message)? notify;

  /// Restarts the nearest [RestartHost], then shows [message].
  static void restart(BuildContext context, {String? message}) {
    final state = context.findAncestorStateOfType<_RestartHostState>();
    assert(state != null, 'No RestartHost above this context');
    state?._restart(message);
  }

  @override
  State<RestartHost> createState() => _RestartHostState();
}

class _RestartHostState extends State<RestartHost> {
  int _generation = 0;

  void _restart(String? message) {
    setState(() => _generation++);
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.notify?.call(message),
      );
    }
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: ValueKey(_generation),
    child: Builder(builder: widget.builder),
  );
}
