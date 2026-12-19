// Drift schema v1 (spec §8 "Drift schema v1").
//
// Screens read these tables through repository streams only. Any change here
// needs a schemaVersion bump, a migration step and a new schema dump:
//   dart run drift_dev make-migrations
import 'package:drift/drift.dart';

/// A machine this phone uses (its Hermes Web Access address).
class Servers extends Table {
  TextColumn get id => text()();
  TextColumn get baseUrl => text()();
  TextColumn get companionVersion => text().nullable()();
  IntColumn get apiVersion => integer().nullable()();

  /// `chat_stream` | `runs` | `chat_stream_degraded` (from `/capabilities`).
  TextColumn get chatTransport => text().nullable()();
  TextColumn get ntfyUrl => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Bots extends Table {
  TextColumn get id => text()();
  TextColumn get serverId => text()();
  TextColumn get name => text()();
  TextColumn get color => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get botId => text()();
  TextColumn get title => text().nullable()();
  BoolColumn get isMain => boolean().withDefault(const Constant(false))();

  /// A side chat's place in its bot's list (v3): pinned ones first;
  /// archived ones only in the Archived view.
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// When the chat was last used, as Hermes says (v3).
  DateTimeColumn get lastActive => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text()();

  /// `user` | `assistant` | `system`.
  TextColumn get role => text()();
  TextColumn get content => text()();

  /// `sending` | `sent` | `failed` | `streaming` | `done`.
  TextColumn get status => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// Set on messages written on this device, before the server knows them.
  TextColumn get localId => text().nullable().unique()();
  TextColumn get runId => text().nullable()();

  /// What the message carries besides text (v4): JSON, a list of
  /// `ChatAttachment`s; null when nothing.
  TextColumn get attachments => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Runs extends Table {
  TextColumn get runId => text()();
  TextColumn get botId => text()();
  TextColumn get sessionId => text().nullable()();

  /// `running` | `waiting` | `completed` | `failed` | `stopped` | `lost` (§3).
  TextColumn get status => text()();
  TextColumn get title => text().nullable()();

  /// The run stream's last per-run seq, sent back as `Last-Event-ID`.
  IntColumn get lastEventId => integer().nullable()();
  BoolColumn get isChatTurn => boolean().withDefault(const Constant(false))();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();

  /// Set when a snapshot replaced missed steps (§5 "App merge rule"), so the
  /// RunCard shows "Some steps happened while you were away". Not in the
  /// spec's column list; added because the merge rule needs it stored.
  BoolColumn get stepsTruncated =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {runId};
}

@DataClassName('RunStep')
class RunSteps extends Table {
  TextColumn get runId => text()();

  /// The per-run seq from the run stream; steps are de-duplicated by it.
  IntColumn get seq => integer()();
  TextColumn get kind => text()();
  TextColumn get label => text()();
  DateTimeColumn get at => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {runId, seq};
}

@DataClassName('InboxItem')
class InboxItems extends Table {
  TextColumn get id => text()();
  TextColumn get botId => text()();
  TextColumn get runId => text().nullable()();

  /// The session the request was raised in, and Hermes's prompt ID (spec §8):
  /// inline cards match a thread by run + prompt, the session as fallback.
  TextColumn get sessionId => text().nullable()();
  TextColumn get promptId => text().nullable()();

  /// `approval` | `clarify` | `failure`.
  TextColumn get kind => text()();
  TextColumn get summary => text()();

  /// JSON.
  TextColumn get payload => text()();

  /// `low` | `high`.
  TextColumn get risk => text()();

  /// `pending` | `unanswerable` | `resolved` | `dismissed` | `expired` |
  /// `superseded` (§3).
  TextColumn get status => text()();
  BoolColumn get answerable => boolean()();
  DateTimeColumn get expiresAt => dateTime().nullable()();

  /// JSON, or null.
  TextColumn get resolution => text().nullable()();

  /// Set by the push handler on ack, or by background sync once it posted a
  /// local notification. Either way no further local notification is posted.
  BoolColumn get notifiedLocally =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('OutboxEntry')
class Outbox extends Table {
  /// Insertion order is replay order.
  IntColumn get id => integer().autoIncrement()();

  /// `message` | `run_create` | `resolve` | `stop`.
  TextColumn get kind => text()();

  /// JSON.
  TextColumn get payload => text()();
  TextColumn get idempotencyKey => text().unique()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();

  /// `pending` | `busy` | `failed`. Sent entries are deleted.
  TextColumn get state => text().withDefault(const Constant('pending'))();
}

@DataClassName('Setting')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Messages written while the bot was busy, sent one by one when its reply
/// ends (v3). Each becomes an ordinary message (and outbox entry) then.
@DataClassName('QueuedMessage')
class QueuedMessages extends Table {
  /// Insertion order is send order.
  IntColumn get id => integer().autoIncrement()();
  TextColumn get serverId => text()();
  TextColumn get botId => text()();
  TextColumn get sessionId => text()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// Its attachments (v4), as `Messages.attachments`.
  TextColumn get attachments => text().nullable()();
}
