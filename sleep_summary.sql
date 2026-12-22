-- Kevin's sleep sessions, one row per session: the night's main sleep and any naps (is_main_sleep).
--
-- Two sources, in one table so that a reader needs only this one:
--   up to 2026-11-02  Fitbit's API, pulled by n8n until Fitbit shut it down: 1,397 sessions from
--                     2022-12-29, loaded on the factory box from the 2026-11-30 Railway snapshot
--                     (Linear KEV-1229). Each column's comment names Fitbit's field.
--   after that        the Google Health API, which replaced it, pulled by quantified-life-sleep-pull
--                     (roles/quantified_life in mieubrisse/dotfiles, Linear KEV-355). Each session is
--                     also kept whole in google_health_sleep_sessions, stage timeline included.
-- The DDL is the Railway table's, constraint names included.
--
-- What differs in the rows from Google:
--   *_30d_avg_minutes  always NULL. Fitbit sent these averages and Google does not; compute one with
--                      avg() over the 30 days you want.
--   efficiency_pct     computed as 100 * minutesAsleep / minutesInSleepPeriod. Google sends no efficiency.
--                      Worked out the same way from their stages, the Fitbit rows match their own stored
--                      number exactly in 1,088 of the 1,284 rows with stages and within 3 points in 1,280.
--   sleep_date         the local date the session ended on, as Fitbit's was in 1,390 of 1,397 rows.
CREATE TABLE IF NOT EXISTS sleep_summary (
    -- calendar bucket + absolute timestamps
    start_time             TIMESTAMPTZ NOT NULL,          --  "startTime"
    end_time               TIMESTAMPTZ NOT NULL,          --  "endTime"

    sleep_date             DATE        NOT NULL,          --  "date"

    duration_ms            INTEGER     NOT NULL CHECK (duration_ms >= 0),     -- "durationMs"

    -- overall quality
    efficiency_pct         SMALLINT    NOT NULL CHECK (efficiency_pct BETWEEN 0 AND 100),  -- "efficiencyPct"
    is_main_sleep          BOOLEAN     NOT NULL,

    -- we can get NULL here for naps (non-main sleep)
    deep_minutes           SMALLINT    CHECK (deep_minutes  >= 0),  -- "deepMinutes"
    deep_30d_avg_minutes   SMALLINT    CHECK (deep_30d_avg_minutes >= 0),  -- "deep30dAvgMinutes"

    -- we can get NULL here for naps (non-main sleep)
    light_minutes          SMALLINT    CHECK (light_minutes >= 0),  -- "lightMinutes"
    light_30d_avg_minutes  SMALLINT    CHECK (light_30d_avg_minutes >= 0), -- "light30dAvgMinutes"

    -- we can get NULL here for naps (non-main sleep)
    rem_minutes            SMALLINT    CHECK (rem_minutes  >= 0),   -- "remMinutes"
    rem_30d_avg_minutes    SMALLINT    CHECK (rem_30d_avg_minutes  >= 0), -- "rem30dAvgMinutes"

    wake_minutes           SMALLINT    NOT NULL CHECK (wake_minutes >= 0),   -- "wakeMinutes"
    wake_30d_avg_minutes   SMALLINT             CHECK (wake_30d_avg_minutes >= 0), -- "wake30dAvgMinutes"

    PRIMARY KEY (start_time, end_time)
);

CREATE INDEX IF NOT EXISTS idx_sleep_summary_start_time ON sleep_summary (start_time);
CREATE INDEX IF NOT EXISTS idx_sleep_summary_end_time ON sleep_summary (end_time);
