-- Kevin's sleep sessions: the night's main sleep and any naps (is_main_sleep).
--
-- TO COUNT, LIST OR AVERAGE NIGHTS, READ THE VIEW sleep_summary_deduplicated, at the end of this file. It has
-- these columns and each session once. The table holds 45 Fitbit sessions two or three times.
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
--   efficiency_pct     computed as 100 * (minutesInSleepPeriod - wake_minutes) / minutesInSleepPeriod, or
--                      from Google's minutesAsleep in a session without stages. Google sends no efficiency.
--                      Worked out the same way from their stages, the Fitbit rows match their own stored
--                      number exactly in 1,088 of the 1,284 rows with stages and within 3 points in 1,280.
--   sleep_date         the local date the session ended on, as Fitbit's was in 1,390 of 1,397 rows.
--
-- What counts as awake is the same in both (Linear KEV-2408): the AWAKE stages, and every short waking within
-- light or REM sleep. Fitbit counted those wakings as awake. Google's own minutesAwake and minutes per stage
-- leave them as sleep and list them apart, as shortAwakenings, so the pull moves them, from light_minutes and
-- rem_minutes to wake_minutes. Google still serves the Fitbit nights, and in all 413 compared from 2025-07-01
-- to 2026-09-22 this gives each of Fitbit's four minute columns to within a minute.
--
-- WHAT NOT TO COMPARE: minutes awake, asleep or in a stage, or efficiency, on nights up to 2026-11-02 with
-- the same on later nights. From 2026-09-23 on Google scored his nights otherwise than Fitbit did. In the 42
-- staged nights compared from then to 2026-11-02, counted as above, Google has more minutes awake in 41 and
-- fewer in none, though never over 15 more. So a small step up in time awake, and down in time asleep, at
-- 2026-11-03 is the change of source and not his sleep. Compare nights within one side of it.
--
-- In a session without stages (deep_minutes is NULL) wake_minutes says little: Fitbit's rows hold 0 in 93 of
-- 102, which is no count rather than a night without waking. Leave those out of anything about time awake.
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

-- sleep_summary with each session once: what to read for nights, totals and averages (Linear KEV-2242).
--
-- Why the table has doubles: n8n asked Fitbit for the last 20 days again every 12 hours and upserted on
-- (start_time, end_time). A session whose start or end Fitbit had changed since the last pull no longer matched its
-- stored row, so it went in as a second one and the first stayed. That left 48 outdated rows, on dates from
-- 2025-08-28 to 2026-09-29, of two kinds:
--   cut short   Pulled before the whole sleep had reached Fitbit. It shares its start (one nap: its end) with the
--               longer row that came later.
--   redrawn     Every night from 2026-05-04 to 2026-05-24, one 20-day pull's worth, is stored in two forms whose
--               starts and ends both differ, so Fitbit had evidently changed how it draws sleep. The later form's
--               light_30d_avg_minutes is higher than that of the older row it overlaps, or the older row has none,
--               which is what tells the two apart.
-- The view leaves the outdated row out and keeps Fitbit's last version. Checked on 2026-12-25 against the Google
-- Health API, which still serves those nights: in all 45 the row kept is the one Google has, and none left out is.
--
-- The outdated rows stay in the table, because Fitbit's API is gone and nothing could fetch them again. Google's
-- rows need no such care: quantified-life-sleep-pull replaces a session that Google has redrawn.
CREATE OR REPLACE VIEW sleep_summary_deduplicated AS
SELECT *
FROM sleep_summary AS session
WHERE NOT EXISTS (
    SELECT
    FROM sleep_summary AS other
    WHERE other.start_time < session.end_time AND other.end_time > session.start_time
      AND (
          -- Cut short
          (other.start_time = session.start_time AND other.end_time > session.end_time)
          OR (other.end_time = session.end_time AND other.start_time < session.start_time)
          -- Redrawn
          OR (session.sleep_date BETWEEN '2026-05-04' AND '2026-05-24'
              AND other.light_30d_avg_minutes > coalesce(session.light_30d_avg_minutes, 0))
      )
);
