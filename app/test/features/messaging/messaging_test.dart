import 'package:botbotbot/features/messaging/application/messaging_providers.dart';
import 'package:botbotbot/features/messaging/domain/platform_copy.dart';
import 'package:botbotbot/features/messaging/presentation/bot_access_screen.dart';
import 'package:botbotbot/features/messaging/presentation/messaging_widgets.dart';
import 'package:botbotbot/features/messaging/presentation/platform_screen.dart';
import 'package:botbotbot/features/messaging/presentation/qr_code.dart';
import 'package:botbotbot/features/messaging/presentation/telegram_setup_screen.dart';
import 'package:botbotbot/features/messaging/presentation/whatsapp_setup_screen.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart';

Map<String, Object?> field(
  String key, {
  String? label,
  bool required = false,
  bool secret = false,
  bool list = false,
  bool advanced = false,
  bool set = false,
  String? value,
}) => {
  'key': key,
  'label': label ?? key,
  'description': '',
  'help': '',
  'url': null,
  'required': required,
  'secret': secret,
  'list': list,
  'advanced': advanced,
  'set': set,
  'value': value,
};

Map<String, Object?> platform(
  String id,
  String name, {
  bool enabled = false,
  bool configured = false,
  String state = 'not_configured',
  String? error,
  List<Map<String, Object?>> fields = const [],
  String? whatsappMode,
}) => {
  'id': id,
  'name': name,
  'description': 'Hermes says: $name',
  'docsUrl': null,
  'enabled': enabled,
  'configured': configured,
  'state': state,
  'errorMessage': error,
  'gatewayRunning': true,
  'fields': fields,
  'whatsappMode': whatsappMode,
};

Map<String, Object?> telegram({
  bool on = true,
  String state = 'connected',
  String? allowed = '111,222',
}) => platform(
  'telegram',
  'Telegram',
  enabled: on,
  configured: on,
  state: state,
  fields: [
    field(
      'TELEGRAM_BOT_TOKEN',
      label: 'Bot token',
      required: true,
      secret: true,
      set: on,
    ),
    field(
      'TELEGRAM_ALLOWED_USERS',
      label: 'Allowed users',
      list: true,
      set: allowed != null,
      value: allowed,
    ),
    field('TELEGRAM_HOME_CHANNEL', label: 'Home channel', advanced: true),
  ],
);

Map<String, Object?> messaging({
  List<Map<String, Object?>>? platforms,
  List<Map<String, Object?>> available = const [],
}) => {
  'gatewayRunning': true,
  'platforms':
      platforms ??
      [
        telegram(),
        platform(
          'discord',
          'Discord',
          fields: [field('DISCORD_BOT_TOKEN', secret: true, required: true)],
        ),
      ],
  'available': available,
};

Map<String, Object?> saved({bool restart = false, String? state}) => {
  'restartNeeded': restart,
  'state': state ?? (restart ? 'pending_restart' : 'connected'),
  'detail': null,
};

Map<String, Object?> request(
  String id, {
  String botId = 'default',
  String platform = 'telegram',
  String? name = 'Ana',
}) => {
  'botId': botId,
  'platform': platform,
  'requestId': id,
  'userId': '5550$id',
  'userName': name,
  'firstSeenAt': '2026-12-18T10:00:00Z',
};

/// A first page with an "open" button that pushes [screen], so screens
/// that close themselves have somewhere to go back to.
Widget launcher(Widget screen) => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => screen)),
        child: const Text('open'),
      ),
    ),
  ),
);

Future<void> open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// Lets fake HTTP answers land without waiting for spinners to stop.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

api.MessagingPlatform parsed(Map<String, Object?> json) =>
    api.MessagingPlatform.fromJson(json);

void main() {
  group('platform words', () {
    test('status follows what Hermes reports', () {
      expect(statusOf(parsed(telegram())), PlatformStatus.connected);
      expect(
        statusOf(parsed(telegram(state: 'pending_restart'))),
        PlatformStatus.restart,
      );
      expect(
        statusOf(parsed(telegram(state: 'retrying'))),
        PlatformStatus.connecting,
      );
      expect(statusOf(parsed(telegram(state: 'fatal'))), PlatformStatus.error);
      expect(statusOf(parsed(telegram(on: false))), PlatformStatus.off);
      expect(
        statusOf(parsed(telegram(state: 'gateway_stopped'))),
        PlatformStatus.stopped,
      );
      expect(
        statusOf(parsed(platform('x', 'X', enabled: true))),
        PlatformStatus.setup,
      );
    });

    test('a platform counts as connected once on or set up', () {
      expect(isConnected(parsed(telegram())), isTrue);
      expect(isConnected(parsed(platform('discord', 'Discord'))), isFalse);
      // Off, but with a token saved: still the bot's, not offered as new.
      expect(
        isConnected(
          parsed(
            platform('discord', 'Discord', fields: [field('T', set: true)]),
          ),
        ),
        isTrue,
      );
    });

    test('names and lists', () {
      expect(platformName('whatsapp'), 'WhatsApp');
      expect(platformName('google_chat'), 'Google Chat');
      expect(platformName('telegram', [parsed(telegram())]), 'Telegram');
      expect(splitList(' 1, 2,,3 '), ['1', '2', '3']);
      expect(splitList(null), isEmpty);
    });

    test('a restart is pending when saved here or Hermes says so', () {
      final m = api.Messaging.fromJson(messaging());
      expect(restartPending(const {}, 'default', m), isFalse);
      expect(restartPending(const {'default'}, 'default', m), isTrue);
      expect(restartPending(const {'scout'}, 'default', m), isFalse);
      final waiting = api.Messaging.fromJson(
        messaging(platforms: [telegram(state: 'pending_restart')]),
      );
      expect(restartPending(const {}, 'default', waiting), isTrue);
    });
  });

  group('bot profile Messaging section', () {
    testWidgets('lists the connected platforms with status and who asks', (
      tester,
    ) async {
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) => messaging(),
        'GET /pairing-requests': (_) => [
          request('r1'),
          request('r2', botId: 'scout'),
        ],
      });
      await pumpControl(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: MessagingSection(botId: 'default'),
          ),
        ),
        companion: c,
      );

      expect(
        find.byKey(const ValueKey('messaging-platform-telegram')),
        findsOneWidget,
      );
      expect(find.text('Connected'), findsOneWidget);
      // Discord is not set up: it is offered under Add, not listed.
      expect(
        find.byKey(const ValueKey('messaging-platform-discord')),
        findsNothing,
      );
      expect(find.text('1 asking'), findsOneWidget);
      expect(find.byKey(const ValueKey('messaging-restart')), findsNothing);
    });

    testWidgets('nothing connected says what it is for', (tester) async {
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) =>
            messaging(platforms: [platform('discord', 'Discord')]),
        'GET /pairing-requests': (_) => [],
      });
      await pumpControl(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: MessagingSection(botId: 'default'),
          ),
        ),
        companion: c,
      );

      expect(
        find.textContaining('Let people message this bot'),
        findsOneWidget,
      );
      expect(find.text('Add a platform'), findsOneWidget);
    });

    testWidgets('a change waiting on a restart offers Restart to apply', (
      tester,
    ) async {
      var state = 'pending_restart';
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) =>
            messaging(platforms: [telegram(state: state)]),
        'GET /pairing-requests': (_) => [],
        'POST /machine/gateway/restart': (_) => {'accepted': true},
      });
      await pumpControl(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: MessagingSection(botId: 'default'),
          ),
        ),
        companion: c,
      );

      expect(find.byKey(const ValueKey('messaging-restart')), findsOneWidget);
      state = 'connected';
      await tester.tap(find.byKey(const ValueKey('messaging-restart-now')));
      await tester.pumpAndSettle();
      // It asks first.
      expect(c.callsTo('POST /machine/gateway/restart'), isEmpty);
      await tester.tap(find.text('Restart'));
      await tester.pumpAndSettle();

      expect(c.callsTo('POST /machine/gateway/restart'), hasLength(1));
      expect(c.callsTo('GET /bots/default/messaging'), hasLength(2));
      expect(find.byKey(const ValueKey('messaging-restart')), findsNothing);
    });

    testWidgets('could not load says so, with a retry', (tester) async {
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) => problem(502, 'hermes_down'),
        'GET /pairing-requests': (_) => [],
      });
      await pumpControl(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: MessagingSection(botId: 'default'),
          ),
        ),
        companion: c,
      );

      expect(find.text('Could not load this bot\u2019s platforms.'), findsOne);
      c.routes['GET /bots/default/messaging'] = (_) => messaging();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Telegram'), findsOneWidget);
    });
  });

  group('platform screen', () {
    late FakeCompanion c;
    late Map<String, Object?> current;

    setUp(() {
      current = messaging();
      c = FakeCompanion({
        'GET /bots/default/messaging': (_) => current,
        'GET /pairing-requests': (_) => [],
        'PUT /bots/default/messaging/telegram': (_) => saved(),
        'PUT /bots/default/messaging/discord': (_) => saved(),
      });
    });

    Future<void> pumpPlatform(WidgetTester tester, String id) async {
      await pumpControl(
        tester,
        launcher(PlatformScreen(botId: 'default', platformId: id)),
        companion: c,
      );
      await open(tester);
    }

    testWidgets('a saved secret is never shown; only what is typed is sent', (
      tester,
    ) async {
      await pumpPlatform(tester, 'telegram');

      final token = find.byKey(const ValueKey('field-TELEGRAM_BOT_TOKEN'));
      expect(tester.widget<TextField>(token).obscureText, isTrue);
      expect(tester.widget<TextField>(token).controller!.text, isEmpty);
      expect(find.text('Saved \u2014 type to replace it'), findsOneWidget);
      expect(find.text('Bot token (required)'), findsOneWidget);
      // Advanced settings wait behind "More settings".
      expect(find.text('More settings'), findsOneWidget);

      FilledButton save() => tester.widget<FilledButton>(
        find.byKey(const ValueKey('platform-save')),
      );
      expect(save().onPressed, isNull);

      await tester.enterText(token, ' 123:abc ');
      await tester.pump();
      await tester.tap(find.byTooltip('Show'));
      await tester.pump();
      expect(tester.widget<TextField>(token).obscureText, isFalse);

      await tester.ensureVisible(find.byKey(const ValueKey('platform-save')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('platform-save')));
      await tester.pumpAndSettle();

      final sent = c.callsTo('PUT /bots/default/messaging/telegram');
      expect(sent, hasLength(1));
      final body = sent.single.body! as Map;
      expect(body['values'], {'TELEGRAM_BOT_TOKEN': '123:abc'});
      expect(body['clear'] ?? <Object?>[], isEmpty);
      // Already on: Save does not touch the switch.
      expect(body['enabled'], isNull);
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.widget<TextField>(token).controller!.text, isEmpty);
    });

    testWidgets('editing the allowlist sends the new list; empty clears it', (
      tester,
    ) async {
      await pumpPlatform(tester, 'telegram');

      expect(find.byKey(const ValueKey('allow-111')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('allow-add-field')),
        '333',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('allow-add')));
      await tester.pump();
      await tester.tap(find.byTooltip('Remove 111'));
      await tester.pump();
      // What Hermes has after this save.
      current = messaging(platforms: [telegram(allowed: '222')]);

      await tester.ensureVisible(find.byKey(const ValueKey('platform-save')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('platform-save')));
      await tester.pumpAndSettle();
      var body =
          c.callsTo('PUT /bots/default/messaging/telegram').last.body! as Map;
      expect(body['values'], {'TELEGRAM_ALLOWED_USERS': '222,333'});

      await tester.ensureVisible(find.byTooltip('Remove 222'));
      await tester.pump();
      await tester.tap(find.byTooltip('Remove 222'));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('platform-save')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('platform-save')));
      await tester.pumpAndSettle();
      body =
          c.callsTo('PUT /bots/default/messaging/telegram').last.body! as Map;
      expect(body['clear'], ['TELEGRAM_ALLOWED_USERS']);
    });

    testWidgets('setting up a new platform turns it on', (tester) async {
      await pumpPlatform(tester, 'discord');

      expect(find.text('Needs setup'), findsNothing); // off until set up
      expect(find.text('Off'), findsOneWidget);
      expect(find.byKey(const ValueKey('platform-remove')), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('field-DISCORD_BOT_TOKEN')),
        'tok',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('platform-save')));
      await tester.pumpAndSettle();

      final body =
          c.callsTo('PUT /bots/default/messaging/discord').single.body! as Map;
      expect(body['enabled'], isTrue);
      expect(body['values'], {'DISCORD_BOT_TOKEN': 'tok'});
    });

    testWidgets('a save Hermes could not apply live offers a restart', (
      tester,
    ) async {
      c.routes['PUT /bots/default/messaging/telegram'] = (_) =>
          saved(restart: true);
      await pumpPlatform(tester, 'telegram');

      await tester.tap(find.byKey(const ValueKey('platform-enabled')));
      await tester.pumpAndSettle();

      final body =
          c.callsTo('PUT /bots/default/messaging/telegram').single.body! as Map;
      expect(body['enabled'], isFalse);
      expect(body['values'] ?? <String, Object?>{}, isEmpty);
      expect(find.text('Saved. Restart the gateway to apply it.'), findsOne);
      expect(find.byKey(const ValueKey('messaging-restart')), findsOneWidget);
    });

    testWidgets('Test shows what Hermes found', (tester) async {
      c.routes['POST /bots/default/messaging/telegram/test'] = (_) => {
        'ok': true,
        'state': 'connected',
        'message': 'Connected as @scout_bot',
        'posture': 'allowlist',
      };
      await pumpPlatform(tester, 'telegram');

      await tester.tap(find.byKey(const ValueKey('platform-test')));
      await tester.pumpAndSettle();
      expect(find.text('Connected as @scout_bot'), findsOneWidget);
    });

    testWidgets('Remove asks, then removes and goes back', (tester) async {
      c.routes['DELETE /bots/default/messaging/telegram'] = (_) => saved();
      await pumpPlatform(tester, 'telegram');

      await tester.ensureVisible(find.byKey(const ValueKey('platform-remove')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('platform-remove')));
      await tester.pumpAndSettle();
      expect(find.text('Remove Telegram?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();

      expect(
        c.callsTo('DELETE /bots/default/messaging/telegram'),
        hasLength(1),
      );
      expect(find.text('Telegram removed'), findsOneWidget);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('a platform Hermes no longer lists says so', (tester) async {
      await pumpPlatform(tester, 'irc');
      expect(
        find.text('This platform is not available any more.'),
        findsOneWidget,
      );
    });
  });

  group('add a platform', () {
    testWidgets('offers the platforms not set up and installs from catalog', (
      tester,
    ) async {
      var installed = false;
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) => messaging(
          platforms: [
            telegram(),
            platform('discord', 'Discord'),
            if (installed)
              platform(
                'irc',
                'IRC',
                fields: [field('IRC_SERVER', required: true)],
              ),
          ],
          available: [
            if (!installed)
              {
                'name': 'irc',
                'title': 'IRC',
                'summary': 'Internet Relay Chat',
                'badge': null,
                'blockedReason': null,
              },
            {
              'name': 'line',
              'title': 'LINE',
              'summary': 'LINE Messaging',
              'badge': null,
              'blockedReason': 'Needs a newer Hermes',
            },
          ],
        ),
        'GET /pairing-requests': (_) => [],
        'POST /bots/default/messaging/catalog/irc/install': (_) {
          installed = true;
          return {
            'ok': true,
            'platforms': ['irc'],
            'error': null,
          };
        },
      });
      await pumpControl(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: MessagingSection(botId: 'default'),
          ),
        ),
        companion: c,
      );

      await tester.tap(find.byKey(const ValueKey('messaging-add')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('add-discord')), findsOneWidget);
      expect(find.byKey(const ValueKey('add-telegram')), findsNothing);
      expect(find.text('Needs a newer Hermes'), findsOneWidget);

      final line = find.descendant(
        of: find.byKey(const ValueKey('catalog-line')),
        matching: find.byType(TextButton),
      );
      expect(tester.widget<TextButton>(line).onPressed, isNull);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('catalog-irc')),
          matching: find.text('Install'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        c.callsTo('POST /bots/default/messaging/catalog/irc/install'),
        hasLength(1),
      );
      // Straight on to setting it up.
      expect(find.text('IRC_SERVER (required)'), findsOneWidget);
    });

    testWidgets('picking a platform opens its settings', (tester) async {
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) => messaging(),
        'GET /pairing-requests': (_) => [],
      });
      await pumpControl(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: MessagingSection(botId: 'default'),
          ),
        ),
        companion: c,
      );

      await tester.tap(find.byKey(const ValueKey('messaging-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add-discord')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('field-DISCORD_BOT_TOKEN')),
        findsOneWidget,
      );
    });
  });

  group('guided setup', () {
    testWidgets('Telegram: open the link, wait, choose who, save', (
      tester,
    ) async {
      final opened = <Uri>[];
      var status = 'waiting';
      final c = FakeCompanion({
        'GET /bots': (_) => bots,
        'GET /bots/default/messaging': (_) => messaging(),
        'POST /bots/default/messaging/telegram/setup': (_) => {
          'setupId': 'tg1',
          'deepLink': 'https://t.me/newbot/x',
          'qrPayload': 'tg://qr',
          'suggestedUsername': 'hermes_bot',
          'expiresAt': null,
        },
        'GET /bots/default/messaging/telegram/setup/tg1': (_) => {
          'status': status,
          'botUsername': status == 'ready' ? 'hermes_bot' : null,
          'ownerUserId': status == 'ready' ? '4242' : null,
          'expiresAt': null,
        },
        'POST /bots/default/messaging/telegram/setup/tg1/apply': (_) => {
          'restartNeeded': false,
          'botUsername': 'hermes_bot',
        },
      });
      await pumpControl(
        tester,
        launcher(const TelegramSetupScreen(botId: 'default')),
        companion: c,
        overrides: [
          openLinkProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
          qrCodeBuilderProvider.overrideWithValue(
            (data, size) => Text('qr:$data'),
          ),
        ],
      );
      await open(tester);

      // The bot's own name is offered for Telegram.
      expect(find.text('Hermes'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('telegram-start')));
      await settle(tester);
      final start = c
          .callsTo('POST /bots/default/messaging/telegram/setup')
          .single;
      expect((start.body! as Map)['botName'], 'Hermes');

      expect(find.text('qr:tg://qr'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('telegram-open')));
      await settle(tester);
      expect(opened, [Uri.parse('https://t.me/newbot/x')]);

      await tester.pump(TelegramSetupScreen.pollEvery);
      await settle(tester);
      expect(
        c.callsTo('GET /bots/default/messaging/telegram/setup/tg1'),
        hasLength(1),
      );
      expect(find.byKey(const ValueKey('telegram-ready')), findsNothing);

      status = 'ready';
      await tester.pump(TelegramSetupScreen.pollEvery);
      await settle(tester);
      expect(find.text('Telegram made @hermes_bot.'), findsOneWidget);
      // The person who confirmed is allowed already.
      expect(find.byKey(const ValueKey('allow-4242')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('telegram-apply')));
      await tester.pumpAndSettle();
      final apply = c
          .callsTo('POST /bots/default/messaging/telegram/setup/tg1/apply')
          .single;
      expect((apply.body! as Map)['allowedUserIds'], ['4242']);
      expect(find.text('Telegram is connected (@hermes_bot).'), findsOne);
      expect(find.text('open'), findsOneWidget);
      // Finished: nothing left to cancel.
      expect(
        c.callsTo('DELETE /bots/default/messaging/telegram/setup/tg1'),
        isEmpty,
      );
    });

    testWidgets('Telegram: leaving mid-way cancels the setup', (tester) async {
      final c = FakeCompanion({
        'GET /bots': (_) => bots,
        'POST /bots/default/messaging/telegram/setup': (_) => {
          'setupId': 'tg1',
          'deepLink': 'https://t.me/newbot/x',
          'qrPayload': 'tg://qr',
          'suggestedUsername': null,
          'expiresAt': null,
        },
        'DELETE /bots/default/messaging/telegram/setup/tg1': (_) => noContent(),
      });
      await pumpControl(
        tester,
        launcher(const TelegramSetupScreen(botId: 'default')),
        companion: c,
        overrides: [
          qrCodeBuilderProvider.overrideWithValue(
            (data, size) => Text('qr:$data'),
          ),
        ],
      );
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('telegram-start')));
      await settle(tester);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        c.callsTo('DELETE /bots/default/messaging/telegram/setup/tg1'),
        hasLength(1),
      );
    });

    testWidgets('WhatsApp: show the QR code, wait for the link, save', (
      tester,
    ) async {
      var status = 'waiting';
      final c = FakeCompanion({
        'GET /bots/default/messaging': (_) => messaging(),
        'POST /bots/default/messaging/whatsapp/setup': (_) => {
          'setupId': 'wa1',
          'status': 'starting',
          'qrPayload': null,
          'expiresAt': null,
          'mode': 'self-chat',
          'accountName': null,
          'accountPhone': null,
          'error': null,
        },
        'GET /bots/default/messaging/whatsapp/setup/wa1': (_) => {
          'setupId': 'wa1',
          'status': status,
          'qrPayload': '2@abc',
          'expiresAt': null,
          'mode': 'self-chat',
          'accountName': status == 'connected' ? 'Ana' : null,
          'accountPhone': status == 'connected' ? '15550001' : null,
          'error': null,
        },
        'POST /bots/default/messaging/whatsapp/setup/wa1/apply': (_) => {
          'restartNeeded': true,
          'botUsername': null,
        },
      });
      await pumpControl(
        tester,
        launcher(const WhatsAppSetupScreen(botId: 'default')),
        companion: c,
        overrides: [
          qrCodeBuilderProvider.overrideWithValue(
            (data, size) => Text('qr:$data'),
          ),
        ],
      );
      await open(tester);

      await tester.tap(find.text('My number'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('whatsapp-start')));
      await settle(tester);
      expect(
        (c.callsTo('POST /bots/default/messaging/whatsapp/setup').single.body!
            as Map)['mode'],
        'self-chat',
      );
      expect(find.text('Starting WhatsApp on your machine\u2026'), findsOne);

      await tester.pump(WhatsAppSetupScreen.pollEvery);
      await settle(tester);
      expect(find.text('qr:2@abc'), findsOneWidget);

      status = 'connected';
      await tester.pump(WhatsAppSetupScreen.pollEvery);
      await settle(tester);
      expect(find.text('Linked: Ana \u00b7 +15550001'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('whatsapp-apply')));
      await tester.pumpAndSettle();
      expect(
        (c
                .callsTo(
                  'POST /bots/default/messaging/whatsapp/setup/wa1/apply',
                )
                .single
                .body!
            as Map)['mode'],
        'self-chat',
      );
      expect(find.text('WhatsApp is connected.'), findsOneWidget);
    });

    testWidgets('WhatsApp: a failed link says why and starts again', (
      tester,
    ) async {
      final c = FakeCompanion({
        'POST /bots/default/messaging/whatsapp/setup': (_) => {
          'setupId': 'wa1',
          'status': 'error',
          'qrPayload': null,
          'expiresAt': null,
          'mode': 'bot',
          'accountName': null,
          'accountPhone': null,
          'error': 'The WhatsApp bridge could not start.',
        },
      });
      await pumpControl(
        tester,
        const WhatsAppSetupScreen(botId: 'default'),
        companion: c,
      );

      await tester.tap(find.byKey(const ValueKey('whatsapp-start')));
      await tester.pumpAndSettle();
      expect(find.text('WhatsApp could not link'), findsOneWidget);
      expect(find.text('The WhatsApp bridge could not start.'), findsOne);
      await tester.tap(find.byKey(const ValueKey('whatsapp-again')));
      await tester.pumpAndSettle();
      expect(
        c.callsTo('POST /bots/default/messaging/whatsapp/setup'),
        hasLength(2),
      );
    });
  });

  group('who can message', () {
    late FakeCompanion c;
    late List<Map<String, Object?>> pending;

    setUp(() {
      pending = [request('r1')];
      c = FakeCompanion({
        'GET /bots/default/messaging': (_) => messaging(),
        'GET /pairing-requests': (_) => pending,
        'GET /bots/default/messaging/access': (_) => {
          'pending': pending,
          'approved': [
            {
              'platform': 'telegram',
              'userId': '777',
              'userName': 'Ben',
              'approvedAt': '2026-12-01T10:00:00Z',
            },
          ],
        },
        'POST /bots/default/messaging/access/approve': (_) {
          pending = [];
          return noContent();
        },
        'POST /bots/default/messaging/access/deny': (_) {
          pending = [];
          return noContent();
        },
        'POST /bots/default/messaging/access/revoke': (_) => noContent(),
      });
    });

    testWidgets('approve lets them in and the list updates', (tester) async {
      await pumpControl(
        tester,
        const BotAccessScreen(botId: 'default'),
        companion: c,
      );

      expect(find.text('Ana wants to message on Telegram'), findsOneWidget);
      expect(find.text('Ben'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pairing-approve-r1')));
      await tester.pumpAndSettle();

      final body =
          c.callsTo('POST /bots/default/messaging/access/approve').single.body!
              as Map;
      expect(body, {'platform': 'telegram', 'requestId': 'r1'});
      expect(find.text('Ana can message the bot now'), findsOneWidget);
      expect(find.text('No one is waiting.'), findsOneWidget);
    });

    testWidgets('deny turns them away', (tester) async {
      await pumpControl(
        tester,
        const BotAccessScreen(botId: 'default'),
        companion: c,
      );

      await tester.tap(find.byKey(const ValueKey('pairing-deny-r1')));
      await tester.pumpAndSettle();
      expect(
        c.callsTo('POST /bots/default/messaging/access/deny'),
        hasLength(1),
      );
      expect(find.text('Ana was not let in'), findsOneWidget);
    });

    testWidgets('an expired request says so', (tester) async {
      c.routes['POST /bots/default/messaging/access/approve'] = (_) =>
          problem(410, 'expired');
      await pumpControl(
        tester,
        const BotAccessScreen(botId: 'default'),
        companion: c,
      );

      await tester.tap(find.byKey(const ValueKey('pairing-approve-r1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('That request expired.'), findsOneWidget);
    });

    testWidgets('revoke asks, then takes access away', (tester) async {
      await pumpControl(
        tester,
        const BotAccessScreen(botId: 'default'),
        companion: c,
      );

      await tester.tap(find.byKey(const ValueKey('revoke-telegram-777')));
      await tester.pumpAndSettle();
      expect(find.text('Revoke Ben?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
      await tester.pumpAndSettle();

      final body =
          c.callsTo('POST /bots/default/messaging/access/revoke').single.body!
              as Map;
      expect(body, {'platform': 'telegram', 'userId': '777'});
      expect(find.text('Ben can no longer message the bot'), findsOneWidget);
    });
  });
}
