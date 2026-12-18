-- 008: an existing Hermes (HERMES_MODE=remote, docs/design/existing-hermes.md).
--
-- hermes_auth: how the companion is signed in to Hermes's Web Access listener.
--   One row. `sealed` is the credential (session token, or access + refresh
--   token) sealed with the key in <DATA_DIR>/secret.key, never plaintext.
-- hermes_consents: changes to an existing Hermes the user allowed in the app
--   (e.g. writing local model servers to every bot). Absent = not allowed.
CREATE TABLE hermes_auth (
  id         INTEGER PRIMARY KEY CHECK (id = 1),
  kind       TEXT    NOT NULL CHECK (kind IN ('token', 'password', 'browser')),
  sealed     TEXT    NOT NULL,
  user_name  TEXT    NULL,
  provider   TEXT    NULL,
  expires_at INTEGER NULL,
  updated_at INTEGER NOT NULL
) STRICT;

CREATE TABLE hermes_consents (
  name       TEXT    PRIMARY KEY,
  granted_at INTEGER NOT NULL,
  device_id  TEXT    NULL
) STRICT;
