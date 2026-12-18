-- 004: the management side of the app (chat-first redesign).
--
-- bots.role: the short line under a bot's name ("Research analyst").
-- task_prefs: what the app adds to a Hermes cron job (a "task"): where its
--   results go, when to notify, and the side conversation in its thread.
-- task_runs: each run of a task, collected from Hermes (the run collector).
-- scheduler_pauses: jobs the "scheduler off" switch paused, so turning it back
--   on resumes those and leaves jobs the user paused alone.
-- config_revisions: config.yaml as it was before each save made through the
--   app, secrets masked (Hermes keeps no history of its own).
ALTER TABLE bots ADD COLUMN role TEXT NULL;

CREATE TABLE task_prefs (
  bot_id          TEXT    NOT NULL,
  job_id          TEXT    NOT NULL,
  report_to       TEXT    NOT NULL DEFAULT 'thread' CHECK (report_to IN ('thread', 'chat')),
  notify          TEXT    NOT NULL DEFAULT 'changes' CHECK (notify IN ('changes', 'always', 'never')),
  prompt          TEXT    NULL,          -- the user's words, before the companion's notify suffix
  chat_session_id TEXT    NULL,          -- the follow-up conversation in the task's thread
  created_at      INTEGER NOT NULL,
  PRIMARY KEY (bot_id, job_id)
) STRICT;

CREATE TABLE task_runs (
  bot_id      TEXT    NOT NULL,
  job_id      TEXT    NOT NULL,
  session_id  TEXT    NOT NULL,
  status      TEXT    NOT NULL CHECK (status IN ('running', 'done', 'failed', 'silent')),
  started_at  INTEGER NOT NULL,
  ended_at    INTEGER NULL,
  summary     TEXT    NULL,
  error       TEXT    NULL,
  notified_at INTEGER NULL,
  PRIMARY KEY (bot_id, job_id, session_id)
) STRICT;
CREATE INDEX task_runs_recent ON task_runs(started_at DESC);

CREATE TABLE scheduler_pauses (
  bot_id    TEXT    NOT NULL,
  job_id    TEXT    NOT NULL,
  paused_at INTEGER NOT NULL,
  PRIMARY KEY (bot_id, job_id)
) STRICT;

CREATE TABLE config_revisions (
  id        INTEGER PRIMARY KEY AUTOINCREMENT,
  profile   TEXT    NOT NULL,
  yaml      TEXT    NOT NULL,
  saved_at  INTEGER NOT NULL,
  device_id TEXT    NULL
) STRICT;
CREATE INDEX config_revisions_profile ON config_revisions(profile, saved_at DESC);
