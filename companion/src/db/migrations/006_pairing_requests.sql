-- 006: people asking a bot for access on a messaging platform (Telegram,
-- WhatsApp, ...).
--
-- Hermes keeps pending pairing requests in each profile's pairing store and
-- has no event for a new one; the companion polls them and records each here,
-- so a request is pushed to the phones once, and a request the user turned
-- down stays out of Needs you (Hermes has no per-request deny: an unapproved
-- request simply expires after an hour).
--
-- status: pending (waiting on the user), approved, denied (by the user, in
-- the app), gone (Hermes no longer lists it: expired, or answered elsewhere).
CREATE TABLE pairing_requests (
  bot_id           TEXT    NOT NULL,
  platform         TEXT    NOT NULL,
  request_id       TEXT    NOT NULL,
  user_id          TEXT    NOT NULL,
  user_name        TEXT    NOT NULL DEFAULT '',
  first_seen_at    INTEGER NOT NULL,
  last_seen_at     INTEGER NOT NULL,
  status           TEXT    NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'denied', 'gone')),
  closed_at        INTEGER NULL,
  closed_by_device TEXT    NULL,
  PRIMARY KEY (bot_id, platform, request_id)
) STRICT;
CREATE INDEX pairing_requests_open ON pairing_requests(status, first_seen_at) WHERE status = 'pending';
