import '../hermes_backend.dart';
import '../integrations/hermes_json.dart';
import 'platforms.dart';

/// Guided setups: Telegram's QR flow and WhatsApp's QR pairing. Hermes keeps
/// each setup in its own memory under its pairing ID, for every profile
/// alike, and expires it within minutes. The phone remembers which bot
/// started each (in this machine's cache, for the app's life), so a setup is
/// only followed or finished for the bot that started it. After the app
/// restarts, a setup in progress is started again.

final _setupId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
const _slow = Duration(seconds: 45);

String _ownerKey(String setupId) => 'messaging.setup.$setupId';

void _own(HermesContext ctx, String setupId, String bot, String kind) =>
    ctx.cache.put(_ownerKey(setupId), (bot: bot, kind: kind), now: ctx.now);

/// The setup's ID, when [bot] started it as [kind]; else 404 `setup_not_found`.
String _check(HermesContext ctx, HermesRequest req, String kind) {
  final setupId = req.param('setupId');
  final owner = _setupId.hasMatch(setupId)
      ? ctx.cache.peek<({String bot, String kind})>(_ownerKey(setupId))
      : null;
  if (owner == null || owner.bot != req.param('id') || owner.kind != kind) {
    throw const HermesProblem(
      404,
      'setup_not_found',
      'no such setup for this bot; start again',
    );
  }
  return setupId;
}

void _drop(HermesContext ctx, String setupId) =>
    ctx.cache.remove(_ownerKey(setupId));

/// `POST /bots/{id}/messaging/telegram/setup`.
Future<HermesResponse> startTelegramSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  var name = req.body is Map ? field(req.jsonBody, 'botName') : '';
  if (name.length > 64) name = name.substring(0, 64);
  final res = obj(
    await ctx.rest.post(
      '/api/messaging/telegram/onboarding/start',
      bot: bot,
      body: name.isEmpty ? const <String, Object?>{} : {'bot_name': name},
      timeout: const Duration(seconds: 30),
    ),
  );
  final setupId = str(res['pairing_id']);
  if (setupId == null || !_setupId.hasMatch(setupId)) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not start the Telegram setup',
    );
  }
  _own(ctx, setupId, bot, 'telegram');
  return HermesResponse.json({
    'setupId': setupId,
    'deepLink': str(res['deep_link']) ?? '',
    'qrPayload': str(res['qr_payload']) ?? str(res['deep_link']) ?? '',
    'suggestedUsername': text(res['suggested_username']),
    'expiresAt': str(res['expires_at']),
  }, status: 201);
}

/// `GET /bots/{id}/messaging/telegram/setup/{setupId}`.
Future<HermesResponse> getTelegramSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final setupId = _check(ctx, req, 'telegram');
  final Obj res;
  try {
    res = obj(
      await ctx.rest.get(
        '/api/messaging/telegram/onboarding/$setupId',
        bot: req.param('id'),
        timeout: const Duration(seconds: 30),
      ),
    );
  } on Object catch (e) {
    if (!isGone(e)) rethrow;
    _drop(ctx, setupId);
    return const HermesResponse.json({
      'status': 'expired',
      'botUsername': null,
      'ownerUserId': null,
      'expiresAt': null,
    });
  }
  return HermesResponse.json({
    'status': str(res['status']) == 'ready' ? 'ready' : 'waiting',
    'botUsername': str(res['bot_username']),
    'ownerUserId': str(res['owner_user_id']),
    'expiresAt': str(res['expires_at']),
  });
}

/// `POST /bots/{id}/messaging/telegram/setup/{setupId}/apply`.
Future<HermesResponse> applyTelegramSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final setupId = _check(ctx, req, 'telegram');
  final bot = req.param('id');
  final ids = {
    for (final x in strings(req.jsonBody['allowedUserIds']))
      if (x.trim().isNotEmpty) x.trim(),
  }.toList();
  if (ids.isEmpty || ids.any((x) => !RegExp(r'^\d{1,20}$').hasMatch(x))) {
    throw invalid('Telegram user IDs are numbers; add at least one');
  }
  final res = obj(
    await ctx.rest.post(
      '/api/messaging/telegram/onboarding/$setupId/apply',
      bot: bot,
      body: {'allowed_user_ids': ids, 'profile': bot},
      timeout: _slow,
    ),
  );
  _drop(ctx, setupId);
  return HermesResponse.json({
    'restartNeeded': isTrue(res['needs_restart']),
    'botUsername': str(res['bot_username']),
  });
}

Future<HermesResponse> _cancel(
  HermesContext ctx,
  HermesRequest req,
  String kind,
) async {
  final setupId = _check(ctx, req, kind);
  await ctx.rest.delete(
    '/api/messaging/$kind/onboarding/$setupId',
    bot: req.param('id'),
  );
  _drop(ctx, setupId);
  return const HermesResponse.noContent();
}

/// `DELETE /bots/{id}/messaging/telegram/setup/{setupId}`.
Future<HermesResponse> cancelTelegramSetup(
  HermesContext ctx,
  HermesRequest req,
) => _cancel(ctx, req, 'telegram');

/// `DELETE /bots/{id}/messaging/whatsapp/setup/{setupId}`.
Future<HermesResponse> cancelWhatsAppSetup(
  HermesContext ctx,
  HermesRequest req,
) => _cancel(ctx, req, 'whatsapp');

Map<String, Object?> _whatsapp(Obj res) => {
  'setupId': str(res['pairing_id']) ?? '',
  'status': str(res['status']) ?? 'starting',
  'qrPayload': str(res['qr_payload']),
  'expiresAt': str(res['expires_at']),
  'mode': str(res['mode']),
  'accountName': str(res['account_name']),
  'accountPhone': str(res['account_phone']),
  'error': redact(str(res['error'])),
};

/// `POST /bots/{id}/messaging/whatsapp/setup`.
Future<HermesResponse> startWhatsAppSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final input = req.body is Map ? req.jsonBody : const <String, Object?>{};
  final res = obj(
    await ctx.rest.post(
      '/api/messaging/whatsapp/onboarding/start',
      bot: bot,
      body: {
        'mode': str(input['mode']) ?? 'bot',
        'allowed_users': str(input['allowedUsers']) ?? '',
        'profile': bot,
        'reset_session': isTrue(input['reset']),
      },
      timeout: _slow,
    ),
  );
  final out = _whatsapp(res);
  final setupId = out['setupId']! as String;
  if (!_setupId.hasMatch(setupId)) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not start the WhatsApp setup',
    );
  }
  _own(ctx, setupId, bot, 'whatsapp');
  return HermesResponse.json(out, status: 201);
}

/// `GET /bots/{id}/messaging/whatsapp/setup/{setupId}`.
Future<HermesResponse> getWhatsAppSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final setupId = _check(ctx, req, 'whatsapp');
  try {
    return HermesResponse.json(
      _whatsapp(
        obj(
          await ctx.rest.get(
            '/api/messaging/whatsapp/onboarding/$setupId',
            bot: req.param('id'),
          ),
        ),
      ),
    );
  } on Object catch (e) {
    if (!isGone(e)) rethrow;
    _drop(ctx, setupId);
    return HermesResponse.json({
      'setupId': setupId,
      'status': 'expired',
      'qrPayload': null,
      'expiresAt': null,
      'mode': null,
      'accountName': null,
      'accountPhone': null,
      'error': null,
    });
  }
}

/// `POST /bots/{id}/messaging/whatsapp/setup/{setupId}/apply`.
Future<HermesResponse> applyWhatsAppSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final setupId = _check(ctx, req, 'whatsapp');
  final bot = req.param('id');
  final input = req.body is Map ? req.jsonBody : const <String, Object?>{};
  final res = obj(
    await ctx.rest.post(
      '/api/messaging/whatsapp/onboarding/$setupId/apply',
      bot: bot,
      body: {
        'profile': bot,
        'mode': ?str(input['mode']),
        'allowed_users': ?str(input['allowedUsers']),
      },
      timeout: _slow,
    ),
  );
  _drop(ctx, setupId);
  return HermesResponse.json({
    'restartNeeded': isTrue(res['needs_restart']),
    'botUsername': null,
  });
}
