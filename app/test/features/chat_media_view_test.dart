import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:botbotbot/data/attachments/attachment.dart';
import 'package:botbotbot/data/attachments/attachment_files.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/providers.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/chat/application/chat_providers.dart';
import 'package:botbotbot/features/chat/application/media.dart';
import 'package:botbotbot/features/chat/presentation/chat_view.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../core/support/fake_adapter.dart' show jsonBody;
import '../data/support/fakes.dart';
import 'tasks/task_test_support.dart' show FakeCompanion;

const _serverId = 'http://x.test';

const _target = ChatTarget(
  serverId: _serverId,
  botId: 'scout',
  botName: 'Scout',
  sessionId: 's1',
);

class _Picker implements MediaPicker {
  List<PickedFile> photoList = const [];
  List<PickedFile> fileList = const [];
  var opened = <String>[];

  @override
  Future<List<PickedFile>> photos() async {
    opened.add('photos');
    return photoList;
  }

  @override
  Future<PickedFile?> camera() async {
    opened.add('camera');
    return photoList.firstOrNull;
  }

  @override
  Future<List<PickedFile>> files() async {
    opened.add('files');
    return fileList;
  }
}

class _Recorder implements VoiceRecorder {
  var allowed = true;
  final calls = <String>[];

  @override
  Future<bool> start() async {
    calls.add('start');
    return allowed;
  }

  @override
  Future<Recording?> stop() async {
    calls.add('stop');
    return (
      bytes: Uint8List.fromList(utf8.encode('fake audio')),
      mimeType: 'audio/mp4',
    );
  }

  @override
  Future<void> cancel() async => calls.add('cancel');
}

class _Speaker implements AudioPlayback {
  final played = <(String, String)>[];
  var stops = 0;
  Completer<void>? _playing;

  /// Plays until stopped.
  @override
  Future<void> play(Uint8List bytes, String mimeType) {
    played.add((utf8.decode(bytes), mimeType));
    return (_playing = Completer<void>()).future;
  }

  @override
  Future<void> stop() async {
    stops++;
    final p = _playing;
    _playing = null;
    if (p != null && !p.isCompleted) p.complete();
  }
}

Map<String, Object?> _voice({
  bool stt = true,
  String? sttReason,
  bool tts = true,
  String? ttsReason,
}) => {
  'speechToText': {'available': stt, 'reason': sttReason},
  'readAloud': {'available': tts, 'reason': ttsReason},
};

/// Attachments, voice input and Read aloud in a chat.
void main() {
  late Directory tmp;
  late AppDatabase db;
  late FakeGateway gateway;
  late SyncEngine engine;
  late _Picker picker;
  late _Recorder recorder;
  late _Speaker speaker;
  late Map<String, Object?> voice;
  late FakeCompanion companion;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('media');
    db = memoryDatabase();
    gateway = FakeGateway();
    engine = SyncEngine(
      db: db,
      gateway: gateway,
      serverId: _serverId,
      files: AttachmentFiles(() async => Directory('${tmp.path}/store')),
    );
    picker = _Picker();
    recorder = _Recorder();
    speaker = _Speaker();
    voice = _voice();
    companion = FakeCompanion({
      'GET /bots/scout/voice': (_) => voice,
      'POST /bots/scout/voice/transcribe': (_) => {'text': 'hello from voice'},
      'POST /bots/scout/voice/speak': (_) => {
        'audio': base64Encode(utf8.encode('spoken')),
        'mimeType': 'audio/mpeg',
      },
    });
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> pump(
    WidgetTester tester, {
    Map<String, String> unavailable = const {},
  }) async {
    await tester.runAsync(
      () => engine.servers.addServer(_serverId, 'http://x.test'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          syncEngineProvider.overrideWithValue(engine),
          gatewayProvider.overrideWithValue(gateway),
          capabilitiesProvider.overrideWith(
            (ref) async => CapabilitiesDto(
              apiVersion: 1,
              companionVersion: '1.0.0',
              chatTransport: ChatTransport.chatStream,
              hermesUnavailable: unavailable,
            ),
          ),
          companion.override,
          mediaPickerProvider.overrideWithValue(picker),
          voiceRecorderProvider.overrideWithValue(recorder),
          audioPlaybackProvider.overrideWithValue(speaker),
        ],
        child: MaterialApp(
          theme: DsTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: ChatView(target: _target)),
        ),
      ),
    );
    await settle(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  }

  PickedFile write(String name, List<int> bytes) {
    final f = File('${tmp.path}/$name')..writeAsBytesSync(bytes);
    return (path: f.path, name: name);
  }

  List<int> png(int w, int h) => img.encodePng(img.Image(width: w, height: h));

  Future<void> attach(WidgetTester tester, String source) async {
    await tester.tap(find.byKey(const ValueKey('composer-attach')));
    await settle(tester);
    await tester.tap(find.byKey(ValueKey('attach-$source')));
    // Copying in (photos on another isolate) is real I/O.
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
  }

  Future<List<Map<String, Object?>>> outboxPayloads(WidgetTester tester) async {
    final entries = await tester.runAsync(() => engine.outbox.watchAll().first);
    return [
      for (final e in entries!) jsonDecode(e.payload) as Map<String, Object?>,
    ];
  }

  List<RequestOptions> sent(String route) => companion.sent(route);

  group('attachments', () {
    testWidgets('a file is picked, shown before sending, and sent with the '
        'message; the bubble keeps it', (tester) async {
      picker.fileList = [write('notes.txt', utf8.encode('hello'))];
      await pump(tester);

      await attach(tester, 'file');
      expect(picker.opened, ['files']);
      expect(find.byKey(const ValueKey('pending-attachments')), findsOneWidget);
      expect(find.text('notes.txt'), findsOneWidget);
      // With only an attachment, Send replaces the mic.
      expect(find.byTooltip('Voice input'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Read this');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);

      expect(find.byKey(const ValueKey('pending-attachments')), findsNothing);
      final payload = (await outboxPayloads(tester)).single;
      expect(payload['content'], 'Read this');
      final atts = ChatAttachment.decodeList(payload['attachments']);
      expect(atts.single.name, 'notes.txt');
      expect(atts.single.kind, AttachmentKind.file);
      // The bubble shows the text and the file.
      expect(find.text('Read this'), findsOneWidget);
      expect(find.text('notes.txt'), findsOneWidget);
    });

    testWidgets('a photo shows as a thumbnail and can be removed before '
        'sending; its copy goes', (tester) async {
      picker.photoList = [write('cat.png', png(8, 8))];
      await pump(tester);

      await attach(tester, 'photos');
      expect(find.byTooltip('Remove cat.png'), findsOneWidget);
      final stored = Directory('${tmp.path}/store').listSync();
      expect(stored, hasLength(1));

      await tester.tap(find.byTooltip('Remove cat.png'));
      await settle(tester);
      expect(find.byKey(const ValueKey('pending-attachments')), findsNothing);
      expect(Directory('${tmp.path}/store').listSync(), isEmpty);
      expect(find.byTooltip('Voice input'), findsOneWidget);
    });

    testWidgets('a photo alone is sent (no text)', (tester) async {
      picker.photoList = [write('cat.png', png(8, 8))];
      await pump(tester);
      await attach(tester, 'camera');
      expect(picker.opened, ['camera']);

      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);

      final payload = (await outboxPayloads(tester)).single;
      expect(payload['content'], '');
      expect(
        ChatAttachment.decodeList(payload['attachments']).single.isImage,
        isTrue,
      );
    });

    testWidgets('a file over the limit is refused, saying why', (tester) async {
      final big = File('${tmp.path}/big.bin');
      final raf = big.openSync(mode: FileMode.write)
        ..truncateSync(AttachmentLimits.fileBytes + 1);
      raf.closeSync();
      picker.fileList = [(path: big.path, name: 'big.bin')];
      await pump(tester);

      await attach(tester, 'file');
      expect(
        find.text('big.bin is too big to send (the limit is 16 MB).'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('pending-attachments')), findsNothing);
    });

    testWidgets('no more than a message can carry', (tester) async {
      picker.fileList = [
        for (var i = 0; i < AttachmentLimits.maxPerMessage + 1; i++)
          write('f$i.txt', utf8.encode('$i')),
      ];
      await pump(tester);

      await attach(tester, 'file');
      expect(
        find.text('A message can carry 6 attachments at most.'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(find.byType(ChatView)))
          .removeCurrentSnackBar();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('composer-send')));
      await settle(tester);
      final atts = ChatAttachment.decodeList(
        (await outboxPayloads(tester)).single['attachments'],
      );
      expect(atts.map((a) => a.name), [for (var i = 0; i < 6; i++) 'f$i.txt']);
    });

    testWidgets('a queued message shows its attachments and cannot be a '
        'redirect', (tester) async {
      await tester.runAsync(
        () => db
            .into(db.messages)
            .insert(
              MessagesCompanion.insert(
                id: 'a:run_1',
                sessionId: 's1',
                role: 'assistant',
                content: 'Working on it',
                status: MessageStatus.streaming,
                createdAt: DateTime.now(),
                runId: const Value('run_1'),
              ),
            ),
      );
      final id = await tester.runAsync(
        () => engine.queue.add(
          serverId: _serverId,
          botId: 'scout',
          sessionId: 's1',
          content: 'and this',
          attachments: [
            const ChatAttachment(kind: AttachmentKind.file, name: 'a.txt'),
          ],
        ),
      );
      await pump(tester);

      expect(find.text('1 attachment'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('queued-menu-${id!}')));
      await settle(tester);
      expect(find.byKey(const ValueKey('queued-edit')), findsOneWidget);
      expect(find.byKey(const ValueKey('queued-redirect')), findsNothing);
    });
  });

  group('voice input', () {
    testWidgets('the mic records, and what was said lands in the composer '
        'to read over (not sent)', (tester) async {
      await pump(tester);

      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);
      expect(recorder.calls, ['start']);
      expect(find.byKey(const ValueKey('voice-bar')), findsOneWidget);
      expect(find.text('Recording 0:00'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Recording 0:02'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('voice-done')));
      await settle(tester);

      expect(recorder.calls, ['start', 'stop']);
      final body = FakeCompanion.body(
        sent('POST /bots/scout/voice/transcribe').single,
      );
      expect(body['mimeType'], 'audio/mp4');
      expect(utf8.decode(base64Decode(body['audio']! as String)), 'fake audio');
      expect(find.byKey(const ValueKey('voice-bar')), findsNothing);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'hello from voice');
      expect(await outboxPayloads(tester), isEmpty);
    });

    testWidgets('cancel throws the recording away', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('voice-cancel')));
      await settle(tester);

      expect(recorder.calls, ['start', 'cancel']);
      expect(sent('POST /bots/scout/voice/transcribe'), isEmpty);
      expect(find.byTooltip('Voice input'), findsOneWidget);
    });

    testWidgets('without speech to text on the machine, says how to set it '
        'up instead of recording', (tester) async {
      voice = _voice(stt: false, sttReason: 'not_set_up');
      await pump(tester);

      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);

      expect(recorder.calls, isEmpty);
      expect(find.text('Speech to text is not set up'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-setup-keys')), findsOneWidget);
    });

    testWidgets('turned off: points at the config', (tester) async {
      voice = _voice(stt: false, sttReason: 'off');
      await pump(tester);

      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);

      expect(find.text('Speech to text is off'), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-setup-keys')), findsNothing);
      expect(find.byKey(const ValueKey('voice-setup-config')), findsOneWidget);
    });

    testWidgets('a denied microphone is explained', (tester) async {
      recorder.allowed = false;
      await pump(tester);

      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);

      expect(
        find.text(
          'Allow the microphone for botbotbot in system settings to talk to '
          'your bot.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('voice-bar')), findsNothing);
    });

    testWidgets('silence says so; a refusal shows Hermes\'s words', (
      tester,
    ) async {
      companion.routes['POST /bots/scout/voice/transcribe'] = (_) => {
        'text': '',
      };
      await pump(tester);
      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('voice-done')));
      await settle(tester);
      expect(
        find.text(
          "Didn't catch anything. Try again a little closer to the phone.",
        ),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(find.byType(ChatView)))
          .removeCurrentSnackBar();
      await tester.pump();

      companion.routes['POST /bots/scout/voice/transcribe'] = (_) => jsonBody(
        400,
        {'code': 'hermes_rejected', 'detail': 'Groq rejected the key'},
      );
      await tester.tap(find.byTooltip('Voice input'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('voice-done')));
      await settle(tester);
      expect(find.text('Groq rejected the key'), findsOneWidget);
    });
  });

  group('read aloud', () {
    Future<void> reply(WidgetTester tester) => tester.runAsync(
      () => db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'a:run_1',
              sessionId: 's1',
              role: 'assistant',
              content: 'The **answer** is 42.',
              status: MessageStatus.done,
              createdAt: DateTime.now(),
              runId: const Value('run_1'),
            ),
          ),
    );

    testWidgets('reads a reply as plain text, and stops', (tester) async {
      await reply(tester);
      await pump(tester);

      await tester.tap(find.byKey(const ValueKey('read-aloud-a:run_1')));
      await settle(tester);

      final body = FakeCompanion.body(
        sent('POST /bots/scout/voice/speak').single,
      );
      expect(body['text'], 'The answer is 42.');
      expect(speaker.played, [('spoken', 'audio/mpeg')]);
      expect(find.byTooltip('Stop reading'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('read-aloud-a:run_1')));
      await settle(tester);
      expect(speaker.stops, greaterThan(0));
      expect(find.byTooltip('Read aloud'), findsOneWidget);
    });

    testWidgets('a Hermes without voice settings offers no voice at all', (
      tester,
    ) async {
      await reply(tester);
      await pump(tester, unavailable: {'voice': 'not signed in to Hermes'});

      expect(find.byKey(const ValueKey('read-aloud-a:run_1')), findsNothing);
      expect(find.byKey(const ValueKey('composer-mic')), findsNothing);
      expect(find.byKey(const ValueKey('composer-send')), findsOneWidget);
    });

    testWidgets('without a voice on the machine, says how to set one up', (
      tester,
    ) async {
      voice = _voice(tts: false, ttsReason: 'not_set_up');
      await reply(tester);
      await pump(tester);

      await tester.tap(find.byKey(const ValueKey('read-aloud-a:run_1')));
      await settle(tester);

      expect(sent('POST /bots/scout/voice/speak'), isEmpty);
      expect(find.text('Read aloud is not set up'), findsOneWidget);
    });
  });
}
