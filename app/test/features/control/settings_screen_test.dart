import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/repositories/settings_repository.dart';
import 'package:botbotbot/features/settings/application/appearance.dart';
import 'package:botbotbot/features/settings/presentation/app_lock_gate.dart';
import 'package:botbotbot/features/settings/presentation/settings_screen.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import 'control_support.dart';
import '../../../test_support/push_fakes.dart';

/// The phone's lock, faked: [available], and what [authenticate] answers.
class FakeAuthenticator implements DeviceAuthenticator {
  FakeAuthenticator({this.isAvailable = true, this.pass = true});

  bool isAvailable;
  bool pass;
  int asked = 0;

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return pass;
  }
}

FakeCompanion companion({Map<String, Answer> more = const {}}) =>
    FakeCompanion({
      'GET /machine': (_) => machineJson(
        platforms: [
          {'name': 'telegram', 'state': 'connected'},
        ],
      ),
      'GET /bots': (_) => bots,
      'GET /models': (_) => {
        'default': {
          'provider': 'anthropic',
          'model': 'claude-sonnet',
          'providerName': 'Anthropic',
          'bots': ['default'],
        },
        'scheduled': {'mode': 'default'},
        'providers': <Object>[],
        'botsOnOtherModel': <Object>[],
      },
      'GET /skills': (_) => [
        for (final n in ['a', 'b', 'c'])
          {
            'name': n,
            'description': '',
            'category': null,
            'provenance': null,
            'enabledFor': n == 'c' ? <String>[] : ['default'],
            'installedFor': ['default'],
          },
      ],
      'GET /mcp-servers': (_) => [
        {
          'name': 'github',
          'transport': 'stdio',
          'description': null,
          'enabledFor': ['default'],
          'installedFor': ['default'],
          'tools': null,
        },
      ],
      'GET /keys': (_) => [
        for (final (n, set) in [('A', true), ('B', true), ('C', false)])
          {
            'name': n,
            'isSet': set,
            'description': '',
            'provider': null,
            'url': null,
            'advanced': false,
          },
      ],
      ...more,
    });

Future<AppDatabase> pumpSettings(
  WidgetTester tester, {
  FakeCompanion? c,
  DeviceAuthenticator? auth,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await pumpControl(
    tester,
    const SettingsScreen(),
    companion: c ?? companion(),
    overrides: [
      flavorProvider.overrideWithValue(Flavor.foss),
      pushServiceProvider.overrideWithValue(fakePushService()),
      appDatabaseProvider.overrideWithValue(db),
      deviceAuthenticatorProvider.overrideWithValue(
        auth ?? FakeAuthenticator(),
      ),
    ],
  );
  return db;
}

void main() {
  testWidgets('shows the machine and live values for each row', (tester) async {
    await pumpSettings(tester);

    expect(find.text('mac-mini'), findsOneWidget);
    expect(find.text('Online · gateway running'), findsOneWidget);
    expect(find.text('Switch'), findsOneWidget);
    expect(find.text('claude-sonnet'), findsOneWidget);
    expect(find.text('2 skills on'), findsOneWidget);
    expect(find.text('telegram, github'), findsOneWidget);
    expect(find.text('2 stored'), findsOneWidget);
    expect(find.text('6 jobs'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Free software (F-Droid)'), 200);
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('https://m1.test'), findsOneWidget);
  });

  testWidgets('rows open their screens', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(find.text('route:/settings/machine'), findsOneWidget);
  });

  for (final (key, route) in [
    ('settings-webhooks', '/settings/webhooks'),
    ('settings-library', '/library'),
    ('settings-usage', '/usage'),
  ]) {
    testWidgets('$key opens $route', (tester) async {
      await pumpSettings(tester);

      await tester.scrollUntilVisible(find.byKey(ValueKey(key)), 200);
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(find.text('route:$route'), findsOneWidget);
    });
  }

  testWidgets('API keys opens Models at the keys', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('API keys'));
    await tester.pumpAndSettle();
    expect(find.text('route:/settings/models?section=keys'), findsOneWidget);
  });

  testWidgets('memory asks whose, then opens that bot', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Memory'));
    await tester.pumpAndSettle();
    expect(find.text('Whose memory?'), findsOneWidget);
    await tester.tap(find.text('Scout'));
    await tester.pumpAndSettle();
    expect(find.text('route:/bots/scout/profile'), findsOneWidget);
  });

  testWidgets('the appearance sheet saves the theme and the lock', (
    tester,
  ) async {
    final auth = FakeAuthenticator();
    final db = await pumpSettings(tester, auth: auth);

    await tester.scrollUntilVisible(find.text('Appearance and app lock'), 200);
    await tester.ensureVisible(find.text('Appearance and app lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance and app lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    await tester.tap(dsSwitch('Lock the app'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 min'));
    await tester.pumpAndSettle();

    expect(auth.asked, 1);
    expect(switchOn(tester, 'Lock the app'), isTrue);
    final settings = SettingsRepository(db);
    expect(await settings.read(AppearanceNotifier.themeKey), 'light');
    expect(await settings.read(AppearanceNotifier.lockKey), 'on');
    expect(await settings.read(AppearanceNotifier.lockAfterKey), '5');
  });

  testWidgets('the appearance sheet saves the accent and pure black', (
    tester,
  ) async {
    final db = await pumpSettings(tester);

    await tester.scrollUntilVisible(find.text('Appearance and app lock'), 200);
    await tester.ensureVisible(find.text('Appearance and app lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance and app lock'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Teal'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('accent-teal')));
    await tester.pumpAndSettle();
    await tester.tap(dsSwitch('Pure black'));
    await tester.pumpAndSettle();

    expect(switchOn(tester, 'Pure black'), isTrue);
    final settings = SettingsRepository(db);
    expect(await settings.read(AppearanceNotifier.accentKey), 'teal');
    expect(await settings.read(AppearanceNotifier.blackKey), 'on');
  });

  test(
    'the accent and pure black are read back, unknown ones ignored',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settings = SettingsRepository(db);
      await settings.write(AppearanceNotifier.accentKey, 'coral');
      await settings.write(AppearanceNotifier.blackKey, 'on');
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      final look = await container.read(appearanceProvider.future);
      expect(look.accent, DsAccent.coral);
      expect(look.black, isTrue);

      await settings.write(AppearanceNotifier.accentKey, 'neon');
      container.invalidate(appearanceProvider);
      expect(
        (await container.read(appearanceProvider.future)).accent,
        DsAccent.gold,
      );
    },
  );

  testWidgets('the lock stays off when the phone has none', (tester) async {
    final auth = FakeAuthenticator(isAvailable: false);
    final db = await pumpSettings(tester, auth: auth);

    await tester.scrollUntilVisible(find.text('Appearance and app lock'), 200);
    await tester.ensureVisible(find.text('Appearance and app lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance and app lock'));
    await tester.pumpAndSettle();
    await tester.tap(dsSwitch('Lock the app'));
    await tester.pumpAndSettle();

    expect(find.text('Set a screen lock on this phone first.'), findsOneWidget);
    expect(switchOn(tester, 'Lock the app'), isFalse);
    expect(auth.asked, 0);
    expect(
      await SettingsRepository(db).read(AppearanceNotifier.lockKey),
      isNull,
    );
  });

  testWidgets('an offline machine says so; the app rows still work', (
    tester,
  ) async {
    Never offline(RequestOptions o) => throw connectionError(o);
    await pumpSettings(
      tester,
      c: FakeCompanion({
        'GET /machine': offline,
        'GET /models': offline,
        'GET /skills': offline,
        'GET /mcp-servers': offline,
        'GET /keys': offline,
        'GET /bots': offline,
      }),
    );

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('m1.test'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Free software (F-Droid)'), 200);
    expect(find.text('Off'), findsOneWidget);
  });

  group('app lock', () {
    Future<(AppDatabase, FakeAuthenticator)> pumpGate(
      WidgetTester tester, {
      required bool lock,
      int after = 0,
      bool pass = true,
      DateTime Function()? now,
    }) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settings = SettingsRepository(db);
      await settings.write(AppearanceNotifier.lockKey, lock ? 'on' : 'off');
      await settings.write(AppearanceNotifier.lockAfterKey, '$after');
      final auth = FakeAuthenticator(pass: pass);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            deviceAuthenticatorProvider.overrideWithValue(auth),
          ],
          child: MaterialApp(
            theme: DsTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) =>
                AppLockGate(now: now ?? DateTime.now, child: child!),
            home: const Scaffold(body: Text('inside')), // the app
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (db, auth);
    }

    bool locked(WidgetTester tester) =>
        find.text('botbotbot is locked').evaluate().isNotEmpty;

    testWidgets('off: the app opens without asking', (tester) async {
      final (_, auth) = await pumpGate(tester, lock: false);
      expect(locked(tester), isFalse);
      expect(auth.asked, 0);
    });

    testWidgets('on: a cold start asks, and passing opens the app', (
      tester,
    ) async {
      final (_, auth) = await pumpGate(tester, lock: true);
      expect(auth.asked, 1);
      expect(locked(tester), isFalse);
      expect(find.text('inside'), findsOneWidget);
    });

    testWidgets('a failed check keeps it locked until Unlock passes', (
      tester,
    ) async {
      final (_, auth) = await pumpGate(tester, lock: true, pass: false);
      expect(locked(tester), isTrue);

      auth.pass = true;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(auth.asked, 2);
      expect(locked(tester), isFalse);
    });

    testWidgets('locks again after the set time in the background', (
      tester,
    ) async {
      var clock = DateTime(2026, 12, 18, 9);
      final (_, auth) = await pumpGate(
        tester,
        lock: true,
        after: 5,
        now: () => clock,
      );
      expect(auth.asked, 1);
      auth.pass = false;

      // Two minutes away: still open.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock = clock.add(const Duration(minutes: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(locked(tester), isFalse);
      expect(auth.asked, 1);

      // Six minutes away: locked.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock = clock.add(const Duration(minutes: 6));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(locked(tester), isTrue);
      expect(auth.asked, 2);
    });
  });
}
