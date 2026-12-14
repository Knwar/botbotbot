-- 001: the phase-1 schema (spec §3).
--
-- Conventions: timestamps are INTEGER milliseconds since the Unix epoch;
-- JSON columns are TEXT checked with json_valid; token and code hashes are
-- 32-byte SHA-256 BLOBs; enums are CHECK constraints. Tables are STRICT.

CREATE TABLE devices (
  id               TEXT    PRIMARY KEY,
  name             TEXT    NOT NULL,
  platform         TEXT    NOT NULL,
  scopes           TEXT    NOT NULL,                 -- csv of chat,approve,admin
  token_hash       BLOB    NOT NULL UNIQUE CHECK (length(token_hash) = 32),
  prev_token_hash  BLOB    NULL CHECK (prev_token_hash IS NULL OR length(prev_token_hash) = 32),
  prev_valid_until INTEGER NULL,                     -- rotation grace (§4)
  created_at       INTEGER NOT NULL,
  last_seen_at     INTEGER NULL,
  rotated_at       INTEGER NULL,
  revoked_at       INTEGER NULL,
  CHECK (scopes GLOB '[a-z]*' AND scopes NOT GLOB '*[^a-z,]*')
) STRICT;
CREATE INDEX devices_prev_token_hash ON devices(prev_token_hash) WHERE prev_token_hash IS NOT NULL;

CREATE TABLE pairing_codes (
  code_hash  BLOB    PRIMARY KEY CHECK (length(code_hash) = 32),
  scopes     TEXT    NOT NULL,
  expires_at INTEGER NOT NULL,
  used_at    INTEGER NULL
) STRICT;

CREATE TABLE bots (
  id           TEXT    PRIMARY KEY,                  -- = profile name, 'default' for root
  display_name TEXT    NULL,
  color        TEXT    NULL,
  avatar       TEXT    NULL,
  hidden       INTEGER NOT NULL DEFAULT 0 CHECK (hidden IN (0, 1))
) STRICT;

CREATE TABLE runs (
  run_id                 TEXT    NOT NULL,           -- real Hermes run id, or 'chat:<session>:<turn uuid>'
  hermes_run_id          TEXT    NULL,               -- null when Hermes gave none; never synthetic
  bot_id                 TEXT    NOT NULL,
  session_id             TEXT    NULL,
  origin                 TEXT    NOT NULL CHECK (origin IN ('run', 'chat')),
  status                 TEXT    NOT NULL
                         CHECK (status IN ('running', 'waiting', 'completed', 'failed', 'stopped', 'lost')),
  created_by_device      TEXT    NULL REFERENCES devices(id),
  idempotency_key        TEXT    NULL UNIQUE,
  correlation_id         TEXT    NULL,
  upstream_last_event_id TEXT    NULL,
  created_at             INTEGER NOT NULL,
  ended_at               INTEGER NULL,
  PRIMARY KEY (bot_id, run_id)
) STRICT;
CREATE INDEX runs_hermes_run_id ON runs(hermes_run_id) WHERE hermes_run_id IS NOT NULL;
CREATE INDEX runs_open ON runs(status) WHERE status IN ('running', 'waiting');

CREATE TABLE events (
  seq        INTEGER PRIMARY KEY AUTOINCREMENT,      -- the SSE id on /events
  bot_id     TEXT    NOT NULL,
  run_id     TEXT    NULL,
  kind       TEXT    NOT NULL,
  payload    TEXT    NOT NULL CHECK (json_valid(payload)),
  created_at INTEGER NOT NULL
) STRICT;
CREATE INDEX events_created_at ON events(created_at);   -- retention prune
CREATE INDEX events_run ON events(bot_id, run_id);

CREATE TABLE inbox_items (
  id                   TEXT    PRIMARY KEY,
  bot_id               TEXT    NOT NULL,
  run_id               TEXT    NULL,
  kind                 TEXT    NOT NULL CHECK (kind IN ('approval', 'clarify', 'failure')),
  prompt_id            TEXT    NULL,
  execution_generation INTEGER NULL,
  summary              TEXT    NOT NULL,
  payload              TEXT    NOT NULL CHECK (json_valid(payload)),
  risk                 TEXT    NOT NULL DEFAULT 'low' CHECK (risk IN ('low', 'high')),
  answer_route         TEXT    NULL CHECK (answer_route IS NULL OR json_valid(answer_route)),  -- §6; null = unanswerable
  status               TEXT    NOT NULL
                       CHECK (status IN ('pending', 'unanswerable', 'resolved', 'dismissed', 'expired', 'superseded')),
  created_at           INTEGER NOT NULL,
  expires_at           INTEGER NULL,
  resolved_at          INTEGER NULL,
  resolved_by_device   TEXT    NULL REFERENCES devices(id),   -- null when answered outside the companion
  resolution           TEXT    NULL CHECK (resolution IS NULL OR json_valid(resolution)),
  UNIQUE (run_id, kind, prompt_id)                            -- de-duplication by run
) STRICT;
CREATE INDEX inbox_items_open ON inbox_items(status, expires_at) WHERE status IN ('pending', 'unanswerable');

CREATE TABLE push_registrations (
  device_id    TEXT    PRIMARY KEY REFERENCES devices(id) ON DELETE CASCADE,
  provider     TEXT    NOT NULL CHECK (provider IN ('unifiedpush', 'none')),
  endpoint     TEXT    NULL,
  webpush_keys TEXT    NULL CHECK (webpush_keys IS NULL OR json_valid(webpush_keys)),
  updated_at   INTEGER NOT NULL
) STRICT;

CREATE TABLE action_tokens (
  token_hash    BLOB    PRIMARY KEY CHECK (length(token_hash) = 32),
  device_id     TEXT    NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
  inbox_item_id TEXT    NOT NULL REFERENCES inbox_items(id) ON DELETE CASCADE,
  choice        TEXT    NOT NULL CHECK (choice IN ('once', 'deny')),
  expires_at    INTEGER NOT NULL,
  used_at       INTEGER NULL
) STRICT;
CREATE INDEX action_tokens_device ON action_tokens(device_id);
CREATE INDEX action_tokens_item ON action_tokens(inbox_item_id);

-- Delivery latency metric; no foreign keys so it outlives what it measured.
CREATE TABLE push_log (
  msg_id        TEXT    PRIMARY KEY,
  device_id     TEXT    NOT NULL,
  inbox_item_id TEXT    NULL,
  sent_at       INTEGER NOT NULL,
  acked_at      INTEGER NULL
) STRICT;

-- Approvals, device and policy changes. Never pruned in phase 1.
CREATE TABLE audit_log (
  id        INTEGER PRIMARY KEY AUTOINCREMENT,
  at        INTEGER NOT NULL,
  device_id TEXT    NULL,
  action    TEXT    NOT NULL,
  target    TEXT    NULL,
  detail    TEXT    NULL CHECK (detail IS NULL OR json_valid(detail))
) STRICT;
CREATE INDEX audit_log_at ON audit_log(at);
