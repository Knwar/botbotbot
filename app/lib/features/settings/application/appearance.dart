import 'package:design_system/design_system.dart' show DsAccent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../../data/providers.dart';
import '../../../data/repositories/settings_repository.dart';

/// The look of the app and its lock, kept in the local settings table.
class Appearance {
  const Appearance({
    this.theme = ThemeMode.dark,
    this.accent = DsAccent.gold,
    this.black = false,
    this.lock = false,
    this.lockAfterMinutes = 0,
  });

  /// The app is designed dark first, so dark is the default.
  final ThemeMode theme;

  /// The colour of buttons, links and the selected tab.
  final DsAccent accent;

  /// Dark mode on a true black screen.
  final bool black;

  /// Ask for the fingerprint, face or device code on opening the app.
  final bool lock;

  /// How long the app may stay in the background before it locks again;
  /// 0 locks it each time it leaves the screen.
  final int lockAfterMinutes;

  /// The choices offered for [lockAfterMinutes].
  static const lockAfterChoices = [0, 1, 5, 15];

  Appearance copyWith({
    ThemeMode? theme,
    DsAccent? accent,
    bool? black,
    bool? lock,
    int? lockAfterMinutes,
  }) => Appearance(
    theme: theme ?? this.theme,
    accent: accent ?? this.accent,
    black: black ?? this.black,
    lock: lock ?? this.lock,
    lockAfterMinutes: lockAfterMinutes ?? this.lockAfterMinutes,
  );
}

/// Reads and writes [Appearance]. Fails (and the app keeps the defaults)
/// when the database is not open.
class AppearanceNotifier extends AsyncNotifier<Appearance> {
  static const themeKey = 'app.theme';
  static const accentKey = 'app.accent';
  static const blackKey = 'app.black';
  static const lockKey = 'app.lock';
  static const lockAfterKey = 'app.lockAfterMinutes';

  SettingsRepository get _settings =>
      SettingsRepository(ref.read(appDatabaseProvider));

  @override
  Future<Appearance> build() async {
    final settings = SettingsRepository(ref.watch(appDatabaseProvider));
    final theme = await settings.read(themeKey);
    final accent = await settings.read(accentKey);
    final black = await settings.read(blackKey);
    final lock = await settings.read(lockKey);
    final after = int.tryParse(await settings.read(lockAfterKey) ?? '');
    return Appearance(
      theme:
          ThemeMode.values.where((m) => m.name == theme).firstOrNull ??
          ThemeMode.dark,
      accent:
          DsAccent.values.where((a) => a.name == accent).firstOrNull ??
          DsAccent.gold,
      black: black == 'on',
      lock: lock == 'on',
      lockAfterMinutes: Appearance.lockAfterChoices.contains(after)
          ? after!
          : 0,
    );
  }

  Future<void> setTheme(ThemeMode mode) async {
    await _settings.write(themeKey, mode.name);
    state = AsyncData(
      (state.value ?? const Appearance()).copyWith(theme: mode),
    );
  }

  Future<void> setAccent(DsAccent accent) async {
    await _settings.write(accentKey, accent.name);
    state = AsyncData(
      (state.value ?? const Appearance()).copyWith(accent: accent),
    );
  }

  Future<void> setBlack(bool on) async {
    await _settings.write(blackKey, on ? 'on' : 'off');
    state = AsyncData((state.value ?? const Appearance()).copyWith(black: on));
  }

  Future<void> setLock(bool on) async {
    await _settings.write(lockKey, on ? 'on' : 'off');
    state = AsyncData((state.value ?? const Appearance()).copyWith(lock: on));
  }

  Future<void> setLockAfter(int minutes) async {
    await _settings.write(lockAfterKey, '$minutes');
    state = AsyncData(
      (state.value ?? const Appearance()).copyWith(lockAfterMinutes: minutes),
    );
  }
}

final appearanceProvider =
    AsyncNotifierProvider<AppearanceNotifier, Appearance>(
      AppearanceNotifier.new,
    );

/// The phone's own check (fingerprint, face, or its PIN or pattern).
abstract interface class DeviceAuthenticator {
  /// Whether the phone has any lock the app can ask for.
  Future<bool> available();

  /// Asks for it; true when the user passed. [reason] is shown in the
  /// system prompt.
  Future<bool> authenticate(String reason);
}

/// [DeviceAuthenticator] on `package:local_auth`. Biometrics or the device
/// credential, whichever the phone offers.
class LocalDeviceAuthenticator implements DeviceAuthenticator {
  final _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on Object {
      return false;
    }
  }
}

final deviceAuthenticatorProvider = Provider<DeviceAuthenticator>(
  (ref) => LocalDeviceAuthenticator(),
);

/// The theme the app uses: dark until the settings say otherwise.
final appearanceThemeProvider = Provider<ThemeMode>(
  (ref) => ref.watch(appearanceProvider).value?.theme ?? ThemeMode.dark,
);
