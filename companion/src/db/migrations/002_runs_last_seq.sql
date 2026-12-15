-- 002: the RunHub's per-run sequence number survives a restart (spec §5).
-- The run seq is the SSE id on the app's run stream; after a restart the ring
-- continues above it, so ids the app already holds are never reused.
ALTER TABLE runs ADD COLUMN last_seq INTEGER NOT NULL DEFAULT 0 CHECK (last_seq >= 0);
