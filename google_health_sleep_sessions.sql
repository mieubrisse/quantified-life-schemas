-- Kevin's sleep sessions exactly as the Google Health API returned them, one row per session, written by
-- quantified-life-sleep-pull (roles/quantified_life in mieubrisse/dotfiles, Linear KEV-355) from
-- users/me/dataTypes/sleep/dataPoints:reconcile. sleep_summary is the table to query for nights and
-- totals; this one is for what that leaves out: the stage timeline (payload->'sleep'->'stages'), short
-- awakenings, and any field nobody has needed yet. It starts where the Google pull did, 2026-11-02.
--
-- A session is here from the moment Google lists it, and in sleep_summary once Google has worked out its
-- summary. Google's field reference: https://developers.google.com/health/data-types/sleep
CREATE TABLE IF NOT EXISTS google_health_sleep_sessions (
    data_point_name TEXT        PRIMARY KEY,           -- "dataPointName", Google's id for the session
    start_time      TIMESTAMPTZ NOT NULL,              -- sleep.interval.startTime
    end_time        TIMESTAMPTZ NOT NULL,              -- sleep.interval.endTime
    payload         JSONB       NOT NULL,              -- the whole data point
    pulled_at       TIMESTAMPTZ NOT NULL DEFAULT now() -- when this version of the payload was first seen
);

-- The pull re-reads the last days by end time, and replaces the sessions Google has since redrawn
CREATE INDEX IF NOT EXISTS google_health_sleep_sessions_end_time_idx ON google_health_sleep_sessions (end_time);
