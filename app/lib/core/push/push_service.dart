import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../hermes/push/hermes_push_message.dart';
import 'push_api.dart';
import 'push_payload.dart';
import 'push_transport.dart';

/// Shows a push as a system notification. The wording is the app's own and is
/// generic: nothing from the item (its command, its question) reaches the lock
/// screen (spec §7).
abstract interface class PushNotifier {
  /// An approval, clarify or failure push. An approval with tokens gets the
  /// Allow once and Deny buttons.
  Future<void> showItem(PushPayload push);

  /// Asks for the notification permission (Android 13+).
  Future<void> requestPermission();

  /// The test push of the onboarding checklist.
  Future<void> showTest();

  /// A push from a Hermes machine, its sealed preview opened: the bot's
  /// picture, grouped per bot and chat, with Allow once and Deny on an
  /// approval and Answer on a question that takes text.
  Future<void> showHermes(HermesPushMessage push);

  /// Replaces the notification of an item with what its button press came to
  /// ([choice] null: a typed answer to a question).
  Future<void> showOutcome(
    NotificationPayload target,
    ActionChoice? choice,
    ActionResult result,
  );
}

enum PushStep { idle, working, done, failed }

enum TestPush { idle, sending, waiting, received, timedOut, failed }

/// What the push setup screen shows.
@immutable
class PushSetupState {
  const PushSetupState({
    this.distributors,
    this.distributor,
    this.registration = PushStep.idle,
    this.test = TestPush.idle,
  });

  /// Installed distributors; null until looked up.
  final List<String>? distributors;
  final String? distributor;
  final PushStep registration;
  final TestPush test;

  bool get noDistributor => distributors != null && distributors!.isEmpty;

  PushSetupState copyWith({
    List<String>? distributors,
    String? distributor,
    PushStep? registration,
    TestPush? test,
  }) => PushSetupState(
    distributors: distributors ?? this.distributors,
    distributor: distributor ?? this.distributor,
    registration: registration ?? this.registration,
    test: test ?? this.test,
  );
}

/// UnifiedPush registration, the test push and incoming pushes (spec §7, §8).
///
/// The same class runs in the app and in the background isolate the
/// distributor starts for a push; only the app shows [state] to anyone.
class PushService extends ChangeNotifier implements PushTransportEvents {
  PushService({
    required this._transport,
    required this._api,
    required this._notifier,
    this._hermes,
    this._testTimeout = const Duration(seconds: 30),
  });

  final PushTransport _transport;
  final PushApi? Function() _api;
  final PushNotifier _notifier;

  /// Opens a push from a Hermes machine (through our relay); null when the
  /// bytes are not one, or no bot's pairing on this phone matches.
  final Future<HermesPushMessage?> Function(List<int> bytes)? _hermes;
  final Duration _testTimeout;

  PushSetupState _state = const PushSetupState();
  PushSetupState get state => _state;

  String? _testMsgId;
  final _testsSeen = <String>{};
  Timer? _testTimer;
  bool _started = false;

  void _set(PushSetupState s) {
    _state = s;
    notifyListeners();
  }

  /// Wires the transport. When a distributor was chosen before, registers
  /// again (an endpoint can change; the companion keeps the latest).
  ///
  /// The background isolate passes [register] false: it only listens.
  Future<void> start({bool register = true}) async {
    if (_started) return;
    _started = true;
    final chosen = await _transport.init(this);
    if (chosen && register) {
      _set(_state.copyWith(distributor: await _transport.currentDistributor()));
      await _transport.register();
    }
  }

  /// Looks up the distributors installed on the phone.
  Future<void> refreshDistributors() async {
    final list = await _transport.distributors();
    _set(
      _state.copyWith(
        distributors: list,
        distributor:
            _state.distributor ?? await _transport.currentDistributor(),
      ),
    );
  }

  /// Chooses [distributor] and asks it for an endpoint.
  Future<void> turnOn(String distributor) async {
    _set(
      _state.copyWith(distributor: distributor, registration: PushStep.working),
    );
    try {
      await _notifier.requestPermission();
      await _transport.saveDistributor(distributor);
      await _transport.register();
    } on Object {
      _set(_state.copyWith(registration: PushStep.failed));
    }
  }

  /// The active machine changed: [previous] stops pushing to this phone, and
  /// the new one gets its endpoint when push is on. Pushes carry no machine,
  /// so only the active machine pushes (an approval's buttons and a tap go to
  /// it).
  Future<void> moveTo({PushApi? previous}) async {
    try {
      await previous?.unregister();
    } on Object {
      // Unreachable: it stops when the distributor reports the endpoint gone.
    }
    if (await _transport.currentDistributor() != null) {
      await _transport.register();
    }
  }

  Future<void> turnOff() async {
    await _transport.unregister();
    try {
      await _api()?.unregister();
    } on Object {
      // The companion stops pushing when the distributor says it is gone.
    }
    _set(const PushSetupState());
  }

  /// `POST /push/test`, then waits for the push to arrive.
  Future<void> sendTest() async {
    final api = _api();
    if (api == null) return _set(_state.copyWith(test: TestPush.failed));
    _testTimer?.cancel();
    _testMsgId = null;
    _set(_state.copyWith(test: TestPush.sending));
    try {
      final id = await api.sendTest();
      _testMsgId = id;
      if (_testsSeen.contains(id)) return _testArrived();
      _set(_state.copyWith(test: TestPush.waiting));
      _testTimer = Timer(_testTimeout, () {
        if (_state.test == TestPush.waiting) {
          _set(_state.copyWith(test: TestPush.timedOut));
        }
      });
    } on Object {
      _set(_state.copyWith(test: TestPush.failed));
    }
  }

  void _testArrived() {
    _testTimer?.cancel();
    _set(_state.copyWith(test: TestPush.received));
  }

  // ---------------------------------------------------------------------------
  // PushTransportEvents

  @override
  void onEndpoint(PushEndpointInfo endpoint) {
    unawaited(_register(endpoint));
  }

  Future<void> _register(PushEndpointInfo endpoint) async {
    final api = _api();
    if (api == null) return;
    _set(_state.copyWith(registration: PushStep.working));
    try {
      await api.register(endpoint.url, webpushKeys: endpoint.keys);
      _set(_state.copyWith(registration: PushStep.done));
    } on Object {
      _set(_state.copyWith(registration: PushStep.failed));
    }
  }

  @override
  void onRegistrationFailed(String reason) =>
      _set(_state.copyWith(registration: PushStep.failed));

  @override
  void onUnregistered() => _set(const PushSetupState());

  @override
  void onMessage(Uint8List content) {
    unawaited(handleMessage(content));
  }

  /// A push arrived. Unreadable or unknown ones are dropped.
  Future<void> handleMessage(List<int> content) async {
    final push = PushPayload.tryParse(content);
    if (push == null) return _handleHermes(content);
    // Tell the companion first, so a failing notification still counts as
    // delivered; its latency is what the exit test measures.
    unawaited(_ack(push.msgId));
    if (push.kind == PushKind.test) {
      _testsSeen.add(push.msgId);
      await _notifier.showTest();
      if (push.msgId == _testMsgId) _testArrived();
      return;
    }
    await _notifier.showItem(push);
  }

  Future<void> _handleHermes(List<int> content) async {
    final open = _hermes;
    if (open == null) return;
    final HermesPushMessage? m;
    try {
      m = await open(content);
    } on Object {
      return;
    }
    if (m == null) return;
    if (m.kind == HermesPushKind.test) {
      final id = m.requestId;
      if (id != null) _testsSeen.add(id);
      await _notifier.showTest();
      if (id != null && id == _testMsgId) _testArrived();
      return;
    }
    await _notifier.showHermes(m);
  }

  Future<void> _ack(String msgId) async {
    try {
      await _api()?.ack(msgId);
    } on Object {
      // Best effort; the push itself is what matters.
    }
  }

  @override
  void dispose() {
    _testTimer?.cancel();
    super.dispose();
  }
}
