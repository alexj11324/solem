CREATE TABLE IF NOT EXISTS device_tokens (
  token TEXT PRIMARY KEY,
  environment TEXT NOT NULL DEFAULT 'production',
  locale TEXT,
  timezone TEXT,
  app_version TEXT,
  os_version TEXT,
  is_pro INTEGER NOT NULL DEFAULT 0,
  completed_sessions INTEGER NOT NULL DEFAULT 0,
  marketing_opt_in INTEGER NOT NULL DEFAULT 0,
  first_seen_at TEXT NOT NULL,
  last_seen_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_device_tokens_env_last_seen
  ON device_tokens (environment, last_seen_at);

CREATE INDEX IF NOT EXISTS idx_device_tokens_pro_sessions
  ON device_tokens (is_pro, completed_sessions);

CREATE VIEW IF NOT EXISTS promotional_recipients AS
SELECT token, environment, locale, timezone, app_version, is_pro, completed_sessions, last_seen_at
FROM device_tokens
WHERE marketing_opt_in = 1;
