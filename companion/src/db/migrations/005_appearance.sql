-- 005: how each bot looks in the app, shared by every paired phone.
--
-- bot_appearance: the bot's picture (a generated one from avatar_seed, or a
--   photo when avatar_image is set; the seed is kept so "Remove photo" goes
--   back to the same generated picture) and its conversation background
--   (JSON: {kind, preset?, imageId?, dim?, blur?}; NULL = none).
-- chat_backgrounds: a side chat's own background, over the bot's.
-- appearance_images: photos uploaded for the above; the bytes are files in
--   <DATA_DIR>/appearance/<id>. Replaced and unused ones are deleted.
CREATE TABLE bot_appearance (
  bot_id       TEXT    PRIMARY KEY,
  avatar_seed  TEXT    NOT NULL,
  avatar_image TEXT    NULL,
  background   TEXT    NULL CHECK (background IS NULL OR json_valid(background)),
  updated_at   INTEGER NOT NULL
) STRICT;

CREATE TABLE chat_backgrounds (
  bot_id     TEXT    NOT NULL,
  session_id TEXT    NOT NULL,
  background TEXT    NOT NULL CHECK (json_valid(background)),
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (bot_id, session_id)
) STRICT;

CREATE TABLE appearance_images (
  id         TEXT    PRIMARY KEY,
  bot_id     TEXT    NOT NULL,
  type       TEXT    NOT NULL,
  size       INTEGER NOT NULL,
  created_at INTEGER NOT NULL
) STRICT;
CREATE INDEX appearance_images_bot ON appearance_images(bot_id, created_at);
