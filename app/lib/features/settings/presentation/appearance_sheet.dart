import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../application/appearance.dart';
import 'control_widgets.dart';

/// Opens [AppearanceSheet].
Future<void> showAppearanceSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => const AppearanceSheet(),
);

/// Appearance and app lock: the theme (system, dark, light), and whether
/// opening the app asks for the phone's own lock, and after how long in the
/// background.
class AppearanceSheet extends ConsumerWidget {
  const AppearanceSheet({super.key});

  Future<void> _setLock(BuildContext context, WidgetRef ref, bool on) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(appearanceProvider.notifier);
    try {
      if (on) {
        // Turning it on proves the lock works here first, so the user
        // cannot lock themselves out.
        final auth = ref.read(deviceAuthenticatorProvider);
        if (!await auth.available()) {
          if (context.mounted) {
            showControlDone(context, l10n.controlLockUnavailable);
          }
          return;
        }
        if (!await auth.authenticate(l10n.controlLockReason)) return;
      }
      await notifier.setLock(on);
    } on Object catch (e) {
      if (context.mounted) showControlError(context, e);
    }
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() change,
  ) async {
    try {
      await change();
    } on Object catch (e) {
      if (context.mounted) showControlError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appearanceProvider).value ?? const Appearance();
    final notifier = ref.read(appearanceProvider.notifier);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.controlSettingsAppearance,
              style: DsTheme.display(
                context,
                size: 20,
                weight: FontWeight.w600,
              ),
            ),
            DsSectionLabel(l10n.controlThemeLabel),
            DsSegmented<ThemeMode>(
              segments: [
                for (final m in const [
                  ThemeMode.system,
                  ThemeMode.dark,
                  ThemeMode.light,
                ])
                  DsSegment(m, l10n.controlTheme(m.name)),
              ],
              selected: settings.theme,
              onChanged: (m) => _run(context, () => notifier.setTheme(m)),
            ),
            DsSectionLabel(l10n.controlAccentLabel),
            AccentPicker(
              selected: settings.accent,
              onChanged: (a) => _run(context, () => notifier.setAccent(a)),
            ),
            ControlRow(
              title: l10n.controlBlackTitle,
              subtitle: l10n.controlBlackSubtitle,
              trailing: DsSwitch(
                key: const ValueKey('appearance-black'),
                value: settings.black,
                label: l10n.controlBlackTitle,
                onChanged: settings.theme == ThemeMode.light
                    ? null
                    : (on) => _run(context, () => notifier.setBlack(on)),
              ),
            ),
            DsSectionLabel(l10n.controlLockSection),
            ControlRow(
              title: l10n.controlLockTitleSetting,
              subtitle: l10n.controlLockSubtitle,
              trailing: DsSwitch(
                value: settings.lock,
                label: l10n.controlLockTitleSetting,
                onChanged: (on) => _setLock(context, ref, on),
              ),
            ),
            const SizedBox(height: DsSpacing.m),
            Text(
              l10n.controlLockAfter,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: DsPalette.of(context).textMuted,
              ),
            ),
            const SizedBox(height: DsSpacing.s),
            DsSegmented<int>(
              segments: [
                for (final m in Appearance.lockAfterChoices)
                  DsSegment(m, l10n.controlLockAfterMinutes(m)),
              ],
              selected: settings.lockAfterMinutes,
              onChanged: settings.lock
                  ? (m) => _run(context, () => notifier.setLockAfter(m))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// The accent colours, as circles in this screen's brightness.
class AccentPicker extends StatelessWidget {
  const AccentPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final DsAccent selected;
  final ValueChanged<DsAccent> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Wrap(
      children: [
        for (final a in DsAccent.values)
          Semantics(
            button: true,
            selected: a == selected,
            label: l10n.controlAccent(a.name),
            child: InkResponse(
              key: ValueKey('accent-${a.name}'),
              onTap: () => onChanged(a),
              radius: 24,
              child: SizedBox.square(
                dimension: 48,
                child: Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: p.isDark ? a.dark : a.light,
                      shape: BoxShape.circle,
                      boxShadow: a == selected
                          ? [
                              BoxShadow(color: p.text, spreadRadius: 5),
                              BoxShadow(color: p.background, spreadRadius: 3),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
