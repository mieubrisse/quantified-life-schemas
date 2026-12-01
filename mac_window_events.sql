-- The Mac's active-window time: ActivityWatch window events clipped to the periods Kevin was not AFK
-- (Linear KEV-1053). Sent by load-screentime-data.sh in mieubrisse/activitywatch-screentime-webhook-loader
-- and written by the receiver's /windows endpoint (roles/quantified_life in mieubrisse/dotfiles).
--
-- Each row is one event of ActivityWatch's canonical active-window query, exactly as it returns it:
--   filter_period_intersect(flood(window events), not-AFK events of flood(AFK events))
-- which is the query activitywatch/hours-report.py in dotfiles uses, so sum(duration_s) over a period
-- reproduces that script's hours. Rows can overlap slightly (0.15% of the time from 2026-11-20 to 11-30)
-- and a timestamp can repeat; de-overlap if you need each second counted exactly once.
--
-- app and title are ActivityWatch's raw strings: untruncated and unnormalised, because classifiers key
-- caches on them. Titles are private: never copy them into git, fixtures, logs or alert bodies.
CREATE TABLE IF NOT EXISTS mac_window_events (
    id         BIGINT           GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ts         TIMESTAMPTZ      NOT NULL,                             -- the event's start
    duration_s DOUBLE PRECISION NOT NULL CHECK (duration_s >= 0),     -- fractional: ~1,300 events a day
    app        TEXT             NOT NULL,
    title      TEXT             NOT NULL
);

-- The receiver replaces a time range per POST and readers query by day, both by ts
CREATE INDEX IF NOT EXISTS mac_window_events_ts_idx ON mac_window_events (ts);
