import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/env.dart';
import '../../app/restart.dart';
import '../../core/prefs/prefs.dart';
import '../../core/session/session_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/scale.dart';
import '../../shared/widgets/app_bottom_sheet.dart';

// Developer tooling: English literals on purpose (never shown to customers,
// not part of assets/l10n). Callers must guard with `!kReleaseMode` so the
// whole file is tree-shaken from release builds.

/// Whether the switcher is offered. `!kReleaseMode`; a provider so tests can
/// simulate a release build.
final devToolsEnabledProvider = Provider<bool>((ref) => !kReleaseMode);

/// `v1.0.0+1`, from the platform package info (null when unavailable).
final appVersionLabelProvider = FutureProvider<String?>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return 'v${info.version}+${info.buildNumber}';
  } on Object {
    return null; // Developer line only: never fail the page over it.
  }
});

String _authority(String url) => Uri.tryParse(url)?.authority ?? url;

/// The muted `local · 127.0.0.1:8787 · v1.0.0+1` line at the bottom of the Me
/// tab; tapping it opens the environment sheet.
class EnvironmentFooter extends ConsumerWidget {
  const EnvironmentFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kReleaseMode || !ref.watch(devToolsEnabledProvider)) {
      return const SizedBox.shrink();
    }
    final env = ref.watch(appEnvironmentProvider);
    final version = ref.watch(appVersionLabelProvider).value;
    final label = [env.name, _authority(env.apiBaseUrl), ?version].join(' · ');
    return Semantics(
      button: true,
      label: 'Environment: $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => showEnvironmentSheet(context, ref),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16),
          child: Center(
            child: Text(
              label,
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lists the environments (current one checked). Picking another saves it and
/// restarts the app in-process; `RestartHost` must be above [context].
Future<void> showEnvironmentSheet(BuildContext context, WidgetRef ref) {
  final current = ref.read(appEnvironmentProvider);
  final prefs = ref.read(prefsProvider);
  final sessionStore = ref.read(sessionStoreProvider);
  final presets = environmentPresets(
    android: defaultTargetPlatform == TargetPlatform.android,
  );
  return showAppBottomSheet<void>(
    context,
    builder: (sheetContext) => _EnvironmentSheet(
      current: current,
      presets: presets,
      onSelect: (preset) async {
        await sessionStore.clearProfileForEnvironmentSwitch();
        await prefs.setString(PrefKeys.environment, preset.name);
        if (!sheetContext.mounted || !context.mounted) return;
        Navigator.of(sheetContext).pop();
        RestartHost.restart(
          context,
          message:
              'Switched to ${preset.name} (${_authority(preset.apiBaseUrl)})',
        );
      },
    ),
  );
}

class _EnvironmentSheet extends StatelessWidget {
  const _EnvironmentSheet({
    required this.current,
    required this.presets,
    required this.onSelect,
  });

  final AppEnvironment current;
  final List<EnvPreset> presets;
  final Future<void> Function(EnvPreset preset) onSelect;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final p in presets)
        (
          preset: p,
          name: p.name,
          url: p.apiBaseUrl,
          selected: p.name == current.name,
        ),
      // A one-off API_BASE_URL / SITE_ORIGIN target is not a preset.
      if (!presets.any((p) => p.name == current.name))
        (
          preset: null,
          name: current.name,
          url: current.apiBaseUrl,
          selected: true,
        ),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'API environment',
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            current.isLocked
                ? 'Locked: ${current.lockedReason} Rebuild without it to '
                      'switch here.'
                : 'Switching restarts the app. Each environment keeps its own '
                      'session.',
            style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          for (final row in rows)
            ListTile(
              key: ValueKey('env-${row.name}'),
              contentPadding: EdgeInsets.zero,
              enabled: !current.isLocked && row.preset != null,
              title: Text(row.name),
              subtitle: Text(
                '${row.url}/api',
                textDirection: TextDirection.ltr,
              ),
              trailing: row.selected
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: current.isLocked || row.preset == null || row.selected
                  ? null
                  : () => onSelect(row.preset!),
            ),
        ],
      ),
    );
  }
}
