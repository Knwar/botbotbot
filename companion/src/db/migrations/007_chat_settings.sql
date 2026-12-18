-- 007: per-chat model and reasoning effort.
--
-- chat_settings: what the user picked for one chat (a Hermes session) of a
--   bot. NULL model / reasoning_effort means "same as the bot". `locked` is
--   set once the companion asked Hermes to lock the session's model
--   (POST /api/sessions/{sid}/model): Hermes keeps that lock and has no way to
--   lift it, so going back to "same as the bot" locks the bot's model instead.
CREATE TABLE chat_settings (
  bot_id           TEXT    NOT NULL,
  session_id       TEXT    NOT NULL,
  provider         TEXT    NULL,
  model            TEXT    NULL,
  reasoning_effort TEXT    NULL,
  locked           INTEGER NOT NULL DEFAULT 0 CHECK (locked IN (0, 1)),
  updated_at       INTEGER NOT NULL,
  PRIMARY KEY (bot_id, session_id)
) STRICT;
