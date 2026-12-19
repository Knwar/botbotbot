import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';
import 'files_handler.dart' show decodeBase64;

// Voice: speech to text for the composer and Read aloud, with Hermes's own
// `/api/audio/*` (per profile: the bot's providers and keys).

/// Recordings the app may send.
const audioMaxBytes = 10 * 1024 * 1024;

const _slow = Duration(minutes: 2);

const _ready = {'available': true, 'reason': null};

/// One direction of Hermes's voice-config answer: `direct` is a cloud
/// provider with a key; `relay` is the machine doing it, and its `reason`
/// tells "not set up" apart.
Future<Map<String, Object?>> _direction(
  Object? raw,
  Future<String?> Function() auto,
) async {
  final o = jsonMap(raw);
  if (o['mode'] == 'direct') return _ready;
  final reason = o['reason'] is String ? o['reason']! as String : '';
  if (reason == 'stt disabled') return {'available': false, 'reason': 'off'};
  if (reason == 'no credentials' || reason.startsWith('no deepinfra')) {
    return {'available': false, 'reason': 'not_set_up'};
  }
  if (reason == 'command/plugin provider' ||
      reason == 'voice.client_direct disabled') {
    final resolved = await auto();
    if (resolved == 'none') return {'available': false, 'reason': 'not_set_up'};
    if (resolved == 'disabled') return {'available': false, 'reason': 'off'};
  }
  if (reason == 'resolution error') {
    return {'available': true, 'reason': 'unknown'};
  }
  return _ready;
}

/// `GET /bots/{id}/voice`.
Future<HermesResponse> getBotVoice(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final cfg = jsonMap(await ctx.rest.get('/api/audio/voice-config', bot: bot));
  Future<String?> sttAuto() async {
    try {
      final r = jsonMap(
        await ctx.rest.get('/api/tools/toolsets/stt/config', bot: bot),
      );
      return r['stt_auto_provider'] is String
          ? r['stt_auto_provider']! as String
          : null;
    } on HermesException {
      return null;
    }
  }

  return HermesResponse.json({
    'speechToText': await _direction(cfg['stt'], sttAuto),
    'readAloud': await _direction(cfg['tts'], () async => null),
  });
}

/// `POST /bots/{id}/voice/transcribe` `{audio, mimeType}` → `{text}`.
Future<HermesResponse> transcribeBotVoice(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final body = req.jsonBody;
  final bytes = decodeBase64(body['audio'], 'the recording');
  if (bytes.isEmpty) {
    throw const HermesProblem(400, 'audio_empty', 'the recording is empty');
  }
  if (bytes.length > audioMaxBytes) {
    throw const HermesProblem(
      413,
      'audio_too_large',
      'Recordings over 10 MB cannot be transcribed',
    );
  }
  final mime = body['mimeType'] is String
      ? body['mimeType']! as String
      : 'audio/mp4';
  final clean = (body['audio']! as String).replaceAll(RegExp(r'\s+'), '');
  final r = jsonMap(
    await ctx.rest.post(
      '/api/audio/transcribe',
      bot: bot,
      body: {'data_url': 'data:$mime;base64,$clean', 'mime_type': mime},
      timeout: _slow,
    ),
  );
  return HermesResponse.json({
    'text': (r['transcript'] is String ? r['transcript']! as String : '')
        .trim(),
  });
}

final _dataUrl = RegExp(
  r'^data:([^;,]+)(?:;[^,]*)?;base64,(.*)$',
  dotAll: true,
);

/// `POST /bots/{id}/voice/speak` `{text}` → `{audio, mimeType}`.
Future<HermesResponse> speakBotVoice(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final text = req.jsonBody['text'];
  if (text is! String || text.trim().isEmpty) {
    throw const HermesProblem(400, 'validation_failed', 'text is required');
  }
  final r = jsonMap(
    await ctx.rest.post(
      '/api/audio/speak',
      bot: bot,
      body: {'text': text},
      timeout: _slow,
    ),
  );
  final m = _dataUrl.firstMatch(
    r['data_url'] is String ? r['data_url']! as String : '',
  );
  if (m == null) {
    throw const HermesProblem(
      502,
      'hermes_bad_response',
      'Hermes sent no audio',
    );
  }
  return HermesResponse.json({
    'audio': m.group(2) ?? '',
    'mimeType': r['mime_type'] is String
        ? r['mime_type']
        : m.group(1) ?? 'audio/mpeg',
  });
}
