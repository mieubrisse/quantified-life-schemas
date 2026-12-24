-- The caffeine Kevin logs, one row per drink (or pill, or food) that had some: when, how much and in which app.
-- Written by quantified-life-caffeine-pull (roles/quantified_life in mieubrisse/dotfiles, Linear KEV-2263) from the
-- nutrition-log data type of the Google Health API: he taps a drink into an app on his phone, the app writes it to
-- Health Connect, and the Google Health app uploads that. Any entry with caffeine in it is here, whatever app it
-- came from. A food entry without caffeine is not stored at all.
--
-- Reading it:
--   removed_at       leave out rows that have one: WHERE removed_at IS NULL. They are entries he deleted, or
--                    changed in a way that gave them a new id, so counting them counts a drink twice.
--   no row           is not a day without caffeine. He logs by hand, so it is that, or a drink he forgot, or a
--                    phone that has not synced yet, and nothing here tells them apart. Say "none logged", and do not
--                    average the empty days in as zeros.
--   a midnight time  may be a drink logged without a time: some apps that log food by the day send 00:00
-- Google's field reference: https://developers.google.com/health/data-types/nutrition
CREATE TABLE IF NOT EXISTS google_health_caffeine (
    data_point_name TEXT        PRIMARY KEY,           -- "name", Google's id for the entry
    taken_at        TIMESTAMPTZ NOT NULL,              -- nutritionLog.interval.startTime
    taken_at_local  TIMESTAMP   NOT NULL,              -- the same moment on his own clock that day
    caffeine_mg     REAL        NOT NULL,              -- the CAFFEINE nutrient, which Google keeps in grams
    drink           TEXT,                              -- nutritionLog.foodDisplayName, NULL when the app gave no name
    source_app      TEXT,                              -- the Android package that wrote it, NULL when Google names none
    payload         JSONB       NOT NULL,              -- the whole data point
    pulled_at       TIMESTAMPTZ NOT NULL DEFAULT now(), -- when this version of the payload was first seen
    removed_at      TIMESTAMPTZ                        -- when a pull first found the entry gone from Google
);

CREATE INDEX IF NOT EXISTS google_health_caffeine_taken_at_idx ON google_health_caffeine (taken_at);
