import 'dart:math';

import 'package:dio/dio.dart';

import '../backend/hermes_backend.dart';
import '../backend/tasks/hermes_json.dart';
import '../backend/tasks/tasks_handlers.dart' show knownBots;
import '../hermes_errors.dart';
import '../rest/hermes_rest.dart';
import 'push_pairing_store.dart';
import 'push_relay_settings.dart';
import 'sealed_preview.dart';

/// The connector's dashboard routes (`hermes-mobile-app-connector` 2.0.3).
const connectorApi = '/api/plugins/hermes-mobile-app-connector';

/// The key under which tests put a fake relay transport in
/// [HermesContext.cache] (`ctx.cache.put(relayAdapterKey, adapter)`).
const relayAdapterKey = 'push.relayAdapter';

/// Push for one Hermes machine, done the way Hermes's own mobile app does
/// it, with our relay in place of Nous's:
///
/// 1. pair each bot with the connector (`POST …/pair?profile=<bot>` with the
///    relay as Hermes reaches it). A bot another phone paired already keeps
///    its install key: the connector hands the same key to every phone.
/// 2. register this phone's UnifiedPush endpoint with the relay
///    (`POST /register`, the install key and the endpoint).
///
/// The connector has no list of phones, so the app never unpairs a bot (that
/// would stop pushes on every phone of the bot). Removing this phone only
/// unregisters its endpoint; the relay knows how many are left.
class PushRegistrar {
  PushRegistrar(
    this.ctx, {
    PushPairingStore? store,
    PushRelaySettingsStore? settings,
  }) : store = store ?? PushPairingStore(),
       settings = settings ?? PushRelaySettingsStore();

  final HermesContext ctx;
  final PushPairingStore store;
  final PushRelaySettingsStore settings;

  String get address => ctx.address;

  Dio _relay(PushRelaySettings s) {
    final dio = Dio(
      BaseOptions(
        baseUrl: s.phoneRelay,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          if (s.registerToken != null)
            'authorization': 'Bearer ${s.registerToken}',
        },
      ),
    );
    final adapter = ctx.cache.peek<HttpClientAdapter>(relayAdapterKey);
    if (adapter != null) dio.httpClientAdapter = adapter;
    return dio;
  }

  /// The bots the connector serves (`GET …/setup`); null when the connector
  /// is not installed or not ready.
  Future<List<String>?> connectorBots() async {
    final Object? r;
    try {
      r = await ctx.rest.get('$connectorApi/setup');
    } on HermesHttpError catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
    final setup = obj(r);
    if (str(setup['state']) != 'ready') return null;
    final bots = [
      for (final p
          in setup['profiles'] is List ? setup['profiles']! as List : const [])
        if (p is String) p,
    ];
    return bots.isEmpty ? [defaultBotId] : bots;
  }

  /// Pairs [bot] with the connector, reusing its pairing when it has one.
  /// Null when the bot sends its pushes to another relay (paired by another
  /// app, or set by the operator): this app leaves that pairing alone.
  Future<PushPairing?> pairBot(String bot, PushRelaySettings s) async {
    final status = obj(await ctx.rest.get('$connectorApi/pair', bot: bot));
    final current = str(status['relay_url']);
    if (status['paired'] == true &&
        current != null &&
        current != s.hermesRelay) {
      return null;
    }
    final r = obj(
      await ctx.rest.post(
        '$connectorApi/pair',
        bot: bot,
        body: {'relay_url': s.hermesRelay},
      ),
    );
    final key = str(r['install_key']);
    final preview = str(r['preview_key']);
    if (key == null || preview == null) {
      throw const HermesProtocolError('pairing gave no keys');
    }
    if ((str(r['relay_url']) ?? s.hermesRelay) != s.hermesRelay) return null;
    return PushPairing(
      address: address,
      bot: bot,
      installKey: key,
      installId: str(r['install_id']) ?? SealedPreview.installIdOf(key),
      previewKey: preview,
    );
  }

  /// Pairs every bot and registers [endpoint] for each with the relay. A
  /// changed endpoint (or relay) replaces the one registered before. Throws
  /// [HermesProblem] 409 `push_unavailable` when no bot can push here.
  Future<List<PushPairing>> register(String endpoint) async {
    final s = await settings.read(address);
    final bots = await connectorBots();
    if (bots == null) {
      throw const HermesProblem(
        409,
        'push_unavailable',
        "Hermes's mobile connector is not installed or not ready",
      );
    }
    final known = await knownBots(ctx);
    final before = {for (final p in await store.of(address)) p.bot: p};
    final relay = _relay(s);
    final done = <PushPairing>[];
    try {
      for (final bot in bots.where(known.contains)) {
        final p = await pairBot(bot, s);
        if (p == null) continue;
        final old = before[bot];
        if (old?.endpoint != null &&
            (old!.endpoint != endpoint ||
                old.relay != s.phoneRelay ||
                old.installKey != p.installKey)) {
          await _unregister(relay, old);
        }
        await relay.post<Object?>(
          '/register',
          data: {'install_key': p.installKey, 'endpoint': endpoint},
        );
        final registered = p.withRegistration(
          relay: s.phoneRelay,
          endpoint: endpoint,
        );
        await store.put(registered);
        done.add(registered);
      }
      // Bots that are gone, or now push elsewhere.
      for (final old in before.values) {
        if (done.any((p) => p.bot == old.bot)) continue;
        await _unregister(relay, old);
        await store.remove(address, bot: old.bot);
      }
    } finally {
      relay.close();
    }
    if (done.isEmpty) {
      throw const HermesProblem(
        409,
        'push_unavailable',
        'no bot on this Hermes can send notifications to this relay',
      );
    }
    return done;
  }

  /// Takes this phone's endpoint off the relay for every bot of the machine
  /// and forgets the pairings here. Best effort: an unreachable relay drops
  /// the endpoint when ntfy says it is gone.
  Future<void> unregister() async {
    final s = await settings.read(address);
    final relay = _relay(s);
    try {
      for (final p in await store.of(address)) {
        await _unregister(relay, p);
      }
    } finally {
      relay.close();
    }
    await store.remove(address);
  }

  Future<void> _unregister(Dio relay, PushPairing p) async {
    final endpoint = p.endpoint;
    if (endpoint == null) return;
    try {
      // The answer's `endpoints` counts the phones still registered for the
      // bot. The bot stays paired either way (see the class comment).
      await relay.post<Object?>(
        '${p.relay ?? ''}/unregister',
        data: {'install_key': p.installKey, 'endpoint': endpoint},
      );
    } on DioException {
      // Unreachable: the endpoint goes when ntfy reports it gone.
    }
  }

  /// Sends a test notification through the relay to every phone of one bot,
  /// sealed with the bot's keys as Hermes seals its own: it checks the relay,
  /// ntfy and this phone, and that the preview opens. Returns its id.
  Future<String> sendTest() async {
    final pairings =
        [
          for (final p in await store.of(address))
            if (p.endpoint != null) p,
        ]..sort(
          (a, b) =>
              a.bot == defaultBotId ? -1 : (b.bot == defaultBotId ? 1 : 0),
        );
    if (pairings.isEmpty) {
      throw const HermesProblem(
        409,
        'push_not_registered',
        'this phone is not registered for notifications',
      );
    }
    final p = pairings.first;
    final id = [
      for (var i = 0; i < 16; i++)
        Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final data = SealedPreview.seal(
      plaintext: {
        'title': 'Test',
        'subtitle': '',
        'body': 'Test notification',
        'thread_id': '',
        'hermes': {'profile': p.bot, 'kind': 'test', 'request_id': id},
        'issued_at': ctx.now().millisecondsSinceEpoch ~/ 1000,
      },
      previewKey: p.previewKey,
      installId: p.installId,
    );
    final s = await settings.read(address);
    final relay = _relay(s);
    try {
      final r = await relay.post<Object?>(
        '/notify',
        data: {
          'title': 'Hermes Agent',
          'body': 'New activity. Open Hermes Agent to view.',
          'kind': 'system',
          'hermes': {
            'sealed': {'v': 1, 'data': data},
          },
        },
        options: Options(headers: {'authorization': 'Bearer ${p.installKey}'}),
      );
      if (obj(r.data)['status'] == 'failed') {
        throw const HermesProblem(
          502,
          'push_failed',
          'the relay could not reach this phone',
        );
      }
    } on DioException catch (e) {
      throw HermesProblem(
        e.response?.statusCode == 404 ? 409 : 502,
        e.response?.statusCode == 404 ? 'push_not_registered' : 'push_failed',
        'the relay answered ${e.response?.statusCode ?? 'nothing'}',
      );
    } finally {
      relay.close();
    }
    return id;
  }
}

/// What `GET /capabilities` says about push on this machine: `unifiedpush`
/// when Hermes's mobile connector is ready, and the ntfy server the phone's
/// distributor should use. Kept for [pushCapabilityMaxAge].
Future<({List<String> push, String? ntfyUrl})> pushCapability(
  HermesContext ctx,
) => ctx.cache.get('push.capability', pushCapabilityMaxAge, () async {
  final ready = await PushRegistrar(ctx).connectorBots().catchError(
    (Object _) => null,
    test: (e) => e is HermesException && e is! HermesSignedOut,
  );
  final s = await PushRelaySettingsStore().read(ctx.address);
  return (
    push: ready == null ? const <String>[] : const ['unifiedpush'],
    ntfyUrl: ready == null ? null : s.ntfy,
  );
});

const pushCapabilityMaxAge = Duration(minutes: 5);
