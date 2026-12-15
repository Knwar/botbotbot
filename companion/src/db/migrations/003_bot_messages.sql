-- 003: messages Hermes sends on its own (scheduled jobs, reminders), delivered
-- through the companion's delivery port and shown in the bot's chat.
--
-- `id` is the app's cursor (GET /messages?after=). `attached_at` is set once
-- the message went to Hermes as context with the user's next chat turn, so
-- Hermes knows what "the second point" refers to.
CREATE TABLE bot_messages (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  bot_id      TEXT    NOT NULL,
  body        TEXT    NOT NULL CHECK (length(body) > 0),
  created_at  INTEGER NOT NULL,
  attached_at INTEGER NULL
) STRICT;
CREATE INDEX bot_messages_unattached ON bot_messages(bot_id, created_at) WHERE attached_at IS NULL;
CREATE INDEX bot_messages_created_at ON bot_messages(created_at);   -- retention prune
