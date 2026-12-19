import 'dart:typed_data';

import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:botbotbot/core/flavor/flavor.dart';
import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/core/push/push_payload.dart';
import 'package:botbotbot/core/push/push_providers.dart';
import 'package:botbotbot/core/push/push_service.dart';
import 'package:botbotbot/core/push/push_transport.dart';
import 'package:botbotbot/features/settings/presentation/push_setup_screen.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Notifier implements PushNotifier {
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> showTest() async {}
  @override
  Future<void> showHermes(HermesPushMessage push) async {}
  @override
  Future<void> showOutcome(
    NotificationPayload target,
    ActionChoice? choice,
    ActionResult result,
  ) async {}
}

class _Transport implements PushTransport {
  _Transport(this.installed);
  final List<String> installed;
  PushTransportEvents? events;

  @override
  Future<bool> init(PushTransportEvents e) async {
    events = e;
    return false;
  }

  @override
  Future<List<String>> distributors() async => installed;
  @override
  Future<String?> currentDistributor() async => null;
  @override
  Future<void> saveDistributor(String d) async {}
  @override
  Future<void> register() async =>
      events!.onEndpoint(const PushEndpointInfo('https://ntfy.example/upabc'));
  @override
  Future<void> unregister() async {}
}

class _Api implements PushApi {
  final testIds = <String>[];
  @override
  Future<void> register(String endpoint, {webpushKeys}) async {}
  @override
  Future<String> sendTest() async => 'test1';
  @override
  Future<void> unregister() async {}
}

Widget _app(PushService service, {Flavor flavor = Flavor.foss}) =>
    ProviderScope(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        pushServiceProvider.overrideWithValue(service),
      ],
      child: const MaterialApp(
        localizationsDelegates: [AppLocalizations.delegate],
        supportedLocales: AppLocalizations.supportedLocales,
        home: PushSetupScreen(),
      ),
    );

void main() {
  testWidgets('walks the checklist to a received test notification', (
    tester,
  ) async {
    final transport = _Transport(['io.heckel.ntfy']);
    final service = PushService(
      transport: transport,
      api: _Api.new,
      notifier: _Notifier(),
      // Stands in for opening a sealed Hermes push.
      hermes: (bytes) async => String.fromCharCodes(bytes) == 'test:test1'
          ? const HermesPushMessage(
              kind: HermesPushKind.test,
              address: 'https://h.example.com',
              bot: 'default',
              opened: true,
              requestId: 'test1',
            )
          : null,
    );
    await tester.pumpWidget(_app(service));
    await tester.pump();
    await tester.pump();
    expect(find.text('Found: io.heckel.ntfy'), findsOneWidget);
    expect(find.text('Send test'), findsNothing);

    await service.start();
    await tester.tap(find.text('Turn on'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Turned on'), findsOneWidget);

    await tester.tap(find.text('Send test'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting for it to arrive...'), findsOneWidget);

    transport.events!.onMessage(Uint8List.fromList('test:test1'.codeUnits));
    await tester.pump();
    await tester.pump();
    expect(find.text('Test notification received'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('says so when no ntfy app is installed', (tester) async {
    final service = PushService(
      transport: _Transport([]),
      api: () => null,
      notifier: _Notifier(),
    );
    await tester.pumpWidget(_app(service));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('No ntfy app found'), findsOneWidget);
    expect(find.text('Turn on'), findsNothing);
    expect(find.text('Do this later'), findsOneWidget);
  });

  testWidgets('the store build has no push yet', (tester) async {
    final service = PushService(
      transport: _Transport([]),
      api: () => null,
      notifier: _Notifier(),
    );
    await tester.pumpWidget(_app(service, flavor: Flavor.store));
    expect(find.textContaining('not available'), findsOneWidget);
  });
}
