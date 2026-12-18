import 'dart:convert';
import 'dart:io';

import 'package:botbotbot/data/attachments/attachment.dart';
import 'package:botbotbot/data/attachments/attachment_files.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'support/fakes.dart';

/// Files and photos sent with a message: kept on the phone, uploaded or
/// sent inline when the outbox sends the message, and read back from
/// Hermes's transcript.
void main() {
  late Directory tmp;
  late AttachmentFiles files;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('attachments-test-');
    files = AttachmentFiles(() async => Directory('${tmp.path}/store'));
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  File write(String name, List<int> bytes) =>
      File('${tmp.path}/$name')..writeAsBytesSync(bytes);

  List<int> png(int w, int h) => img.encodePng(img.Image(width: w, height: h));

  group('text references', () {
    test('files are named after the text, and read back from it', () {
      const files = [
        ChatAttachment(
          kind: AttachmentKind.file,
          name: 'report.pdf',
          remotePath: '/opt/data/uploads/web-0123456789abcdef-report.pdf',
        ),
      ];
      final text = textWithFiles('Summarise this', files);
      expect(
        text,
        'Summarise this\n\n'
        'Attached: @file:`/opt/data/uploads/web-0123456789abcdef-report.pdf`',
      );
      final back = splitFileReferences(text);
      expect(back.text, 'Summarise this');
      expect(back.paths, ['/opt/data/uploads/web-0123456789abcdef-report.pdf']);
      expect(nameFromMachinePath(back.paths.single), 'report.pdf');
      // A file alone: no text before it.
      expect(splitFileReferences(textWithFiles('', files)).text, '');
      // Text that only mentions @file: stays text.
      expect(splitFileReferences('see @file:`x`').paths, isEmpty);
    });

    test('a stored list survives JSON; unreadable JSON is no attachments', () {
      const a = ChatAttachment(
        kind: AttachmentKind.image,
        name: 'p.jpg',
        mime: 'image/jpeg',
        size: 3,
        localPath: '/x/p.jpg',
      );
      final stored = ChatAttachment.encodeList([a]);
      expect(ChatAttachment.decodeList(stored), [a]);
      expect(ChatAttachment.encodeList(const []), isNull);
      expect(ChatAttachment.decodeList('{oops'), isEmpty);
      expect(ChatAttachment.decodeList(null), isEmpty);
    });
  });

  group('AttachmentFiles.import', () {
    test('a small photo is kept as it is', () async {
      final a = await files.import(write('cat.png', png(40, 30)).path);
      expect(a.kind, AttachmentKind.image);
      expect(a.mime, 'image/png');
      expect(a.name, 'cat.png');
      expect(File(a.localPath!).existsSync(), isTrue);
    });

    test(
      'a big photo is scaled to 2048 on its longest side, as JPEG',
      () async {
        final a = await files.import(write('wide.png', png(3000, 1000)).path);
        expect(a.kind, AttachmentKind.image);
        expect(a.mime, 'image/jpeg');
        expect(a.name, 'wide.jpg');
        final out = img.decodeImage(File(a.localPath!).readAsBytesSync())!;
        expect(out.width, 2048);
        expect(out.height, 683);
      },
    );

    test('anything else is a file; over 16 MiB is refused', () async {
      final pdf = await files.import(write('r.pdf', utf8.encode('%PDF')).path);
      expect(pdf.kind, AttachmentKind.file);
      expect(pdf.mime, 'application/pdf');
      expect(pdf.size, 4);
      final big = File('${tmp.path}/big.bin');
      final raf = big.openSync(mode: FileMode.write)
        ..truncateSync(AttachmentLimits.fileBytes + 1);
      raf.closeSync();
      await expectLater(
        files.import(big.path),
        throwsA(isA<AttachmentTooLarge>()),
      );
      await expectLater(
        files.import('${tmp.path}/missing.txt'),
        throwsA(isA<AttachmentUnreadable>()),
      );
    });

    test('a transcript image is stored once per content', () async {
      final url = 'data:image/png;base64,${base64Encode(png(4, 4))}';
      final a = await files.saveDataImage(url);
      final b = await files.saveDataImage(url, index: 1);
      expect(a!.localPath, b!.localPath);
      expect(b.name, 'image-2.png');
      expect(await files.saveDataImage('data:text/plain;base64,aGk='), isNull);
    });
  });

  group('sending', () {
    late AppDatabase db;
    late FakeGateway gateway;
    late SyncEngine engine;

    setUp(() async {
      db = memoryDatabase();
      gateway = FakeGateway();
      engine = SyncEngine(
        db: db,
        gateway: gateway,
        serverId: 's1',
        clock: FakeClock().call,
        files: files,
      );
      await engine.servers.addServer('s1', 'https://c.example.ts.net');
    });
    tearDown(() async {
      await engine.disconnect();
      await settle();
      await db.close();
    });

    Future<List<ChatAttachment>> picked() async => [
      await files.import(write('cat.png', png(8, 8)).path),
      await files.import(write('notes.txt', utf8.encode('hello')).path),
    ];

    test('uploads the file, names it in the text and sends the photo inline; '
        'the message keeps both', () async {
      final atts = await picked();
      gateway.chatRunKey = 'run_1';
      await engine.connect();
      final localId = await engine.send(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'What are these?',
        attachments: atts,
      );
      await settle();

      expect(gateway.uploads, [(name: 'notes.txt', size: 5)]);
      final path = '/opt/data/uploads/web-0000000000000001-notes.txt';
      expect(
        gateway.calls,
        contains('message:What are these?\n\nAttached: @file:`$path`'),
      );
      expect(gateway.sentImages.single, hasLength(1));
      expect(
        gateway.sentImages.single.single,
        startsWith('data:image/png;base64,'),
      );
      final m = (await engine.messages.session('chat'))
          .singleWhere((m) => m.localId == localId);
      expect(m.content, 'What are these?');
      expect(m.status, isNot(MessageStatus.sending));
      final stored = ChatAttachment.decodeList(m.attachments);
      expect(stored.map((a) => a.name), ['cat.png', 'notes.txt']);
      expect(stored.last.remotePath, path);
    });

    test(
      'a retry after the send failed does not upload the file again',
      () async {
        final atts = await picked();
        gateway.failNext('message', [const TransientError()]);
        engine.online = true;
        await engine.messages.send(
          serverId: 's1',
          botId: 'scout',
          sessionId: 'chat',
          content: '',
          attachments: atts,
        );
        await engine.drain();
        expect(gateway.uploads, hasLength(1));
        final entry = (await engine.outbox.queuedKind(OutboxKind.message))
            .single;
        expect(
          ChatAttachment.decodeList(decodePayload(entry)['attachments'])
              .last
              .remotePath,
          isNotNull,
        );
        // Due again: sent without a second upload.
        await engine.outbox.markRetry(entry, DateTime.utc(2000));
        await engine.drain();
        expect(gateway.uploads, hasLength(1));
        expect(
          gateway.calls.where((c) => c.startsWith('message:')),
          hasLength(2),
        );
      },
    );

    test('a file that went away fails the message', () async {
      final atts = await picked();
      File(atts.last.localPath!).deleteSync();
      engine.online = true;
      await engine.messages.send(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'x',
        attachments: atts,
      );
      await engine.drain();
      final m = (await engine.messages.session('chat')).single;
      expect(m.status, MessageStatus.failed);
      expect(gateway.calls.where((c) => c.startsWith('message:')), isEmpty);
    });

    test('a queued message keeps its attachments until it is sent', () async {
      final atts = await picked();
      await engine.queue.setPaused('chat', true);
      await engine.enqueue(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'later',
        attachments: atts,
      );
      final q = (await engine.queue.next('chat'))!;
      expect(ChatAttachment.decodeList(q.attachments), atts);
      await engine.resumeQueue('chat');
      final m = (await engine.messages.session('chat')).single;
      expect(ChatAttachment.decodeList(m.attachments), atts);
    });

    test('under runs, the photo goes in the run input', () async {
      await (db.update(db.servers)).write(
        const ServersCompanion(chatTransport: Value(ChatTransport.runs)),
      );
      final atts = await picked();
      engine.online = true;
      await engine.messages.send(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'look',
        attachments: [atts.first],
      );
      await engine.drain();
      expect(gateway.calls, contains('run:look'));
      expect(gateway.sentImages.single, hasLength(1));
    });

    test(
      'a chat turn that failed while nobody read its stream shows failed',
      () async {
        await engine.chat.begin(
          runId: 'chat:chat:u1',
          botId: 'scout',
          sessionId: 'chat',
          viaStream: true,
        );
        await engine.handleCompanionEvent(
          const CompanionEventMessage(
            seq: 3,
            kind: 'run.failed',
            payload: {'runId': 'chat:chat:u1', 'reason': 'error'},
          ),
        );
        final reply = (await engine.messages.session('chat')).single;
        expect(reply.id, ChatRepository.assistantId('chat:chat:u1'));
        expect(reply.status, MessageStatus.failed);
      },
    );
  });

  group('transcript', () {
    late AppDatabase db;
    late MessagesRepository messages;

    setUp(() {
      db = memoryDatabase();
      messages = MessagesRepository(
        db,
        OutboxStore(db),
        clock: FakeClock().call,
        files: files,
      );
    });
    tearDown(() => db.close());

    test('a user row of text and image parts, naming a file, comes in with '
        'its attachments', () async {
      final image = 'data:image/png;base64,${base64Encode(png(4, 4))}';
      final rows = TranscriptRow.listFromJson({
        'data': [
          {
            'role': 'user',
            'timestamp': 1765000000,
            'content': [
              {
                'type': 'text',
                'text': 'What is this?\n\nAttached: @file:`/opt/data/uploads/web-0123456789abcdef-a.pdf`',
              },
              {
                'type': 'image_url',
                'image_url': {'url': image},
              },
            ],
          },
          {
            'role': 'user',
            'timestamp': 1765000100,
            'content': [
              {
                'type': 'image_url',
                'image_url': {'url': 'https://x.test/p.png'},
              },
            ],
          },
        ],
      });
      expect(rows.first.content, 'What is this?');
      expect(rows.first.images, [image]);
      expect(rows.first.files, [
        '/opt/data/uploads/web-0123456789abcdef-a.pdf',
      ]);

      final r = await messages.mergeTranscript('chat', rows);
      expect(r.added, 2);
      final thread = await messages.session('chat')
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final first = ChatAttachment.decodeList(thread.first.attachments);
      expect(thread.first.content, 'What is this?');
      expect(first.map((a) => a.kind), [
        AttachmentKind.image,
        AttachmentKind.file,
      ]);
      expect(File(first.first.localPath!).existsSync(), isTrue);
      expect(first.last.name, 'a.pdf');
      expect(first.last.remotePath, endsWith('a.pdf'));
      final second = ChatAttachment.decodeList(thread.last.attachments);
      expect(thread.last.content, '');
      expect(second.single.url, 'https://x.test/p.png');

      // Read again: nothing doubles.
      expect((await messages.mergeTranscript('chat', rows)).added, 0);
    });

    test(
      "the phone's own message with attachments is not brought in twice",
      () async {
        final localId = await messages.send(
          serverId: 's1',
          botId: 'scout',
          sessionId: 'chat',
          content: 'Look',
          attachments: const [
            ChatAttachment(kind: AttachmentKind.image, name: 'p.jpg'),
          ],
        );
        await messages.setStatus(localId, MessageStatus.sent);
        final rows = TranscriptRow.listFromJson({
          'data': [
            {
              'role': 'user',
              'timestamp': FakeClock().now.millisecondsSinceEpoch / 1000 + 1,
              'content': [
                {'type': 'text', 'text': 'Look'},
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,AAAA'},
                },
              ],
            },
          ],
        });
        expect((await messages.mergeTranscript('chat', rows)).added, 0);
      },
    );
  });
}
