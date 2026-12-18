import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../application/appearance.dart';

/// Covers the app until the phone's own check passes, when app lock is on:
/// at a cold start, and after the app spent [Appearance.lockAfterMinutes] in
/// the background. While the settings load the app is covered too, so a
/// locked app never flashes its content.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child, this.now = DateTime.now});

  final Widget child;

  /// The clock (tests pass their own).
  final DateTime Function() now;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _coldStartChecked = false;
  bool _asking = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Appearance? get _settings => ref.read(appearanceProvider).value;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = _settings;
    if (settings == null || !settings.lock) return;
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        // The system prompt itself sends the app to the background briefly.
        if (!_asking) _leftAt ??= widget.now();
      case AppLifecycleState.resumed:
        final left = _leftAt;
        _leftAt = null;
        if (left != null &&
            widget.now().difference(left) >=
                Duration(minutes: settings.lockAfterMinutes)) {
          _lock();
        }
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  void _lock() {
    if (_locked) return;
    setState(() => _locked = true);
    _unlock();
  }

  Future<void> _unlock() async {
    if (_asking) return;
    _asking = true;
    final reason = AppLocalizations.of(context).controlLockReason;
    final ok = await ref.read(deviceAuthenticatorProvider).authenticate(reason);
    _asking = false;
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearanceProvider);
    final settings = appearance.value;
    if (!_coldStartChecked && !appearance.isLoading) {
      _coldStartChecked = true;
      if (settings?.lock ?? false) {
        _locked = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
      }
    }
    final covered = _locked || appearance.isLoading;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(excluding: covered, child: widget.child),
        if (covered) _LockCover(showUnlock: _locked, onUnlock: _unlock),
      ],
    );
  }
}

class _LockCover extends StatelessWidget {
  const _LockCover({required this.showUnlock, required this.onUnlock});

  final bool showUnlock;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final l10n = AppLocalizations.of(context);
    return Material(
      color: p.background,
      child: !showUnlock
          ? const SizedBox.expand()
          : SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(DsSpacing.l),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 48,
                        color: p.accent,
                      ),
                      const SizedBox(height: DsSpacing.m),
                      Text(
                        l10n.controlLockTitle,
                        style: DsTheme.display(context, size: 24),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: DsSpacing.l),
                      FilledButton.icon(
                        onPressed: onUnlock,
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: Text(l10n.controlLockUnlock),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
