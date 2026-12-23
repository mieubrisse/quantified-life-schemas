-- Kevin's Google Health data beyond sleep, one row per day: heart rate, heart rate variability, breathing,
-- oxygen, skin temperature and activity, as his watch and phone recorded them. Written by
-- quantified-life-health-daily-pull (roles/quantified_life in mieubrisse/dotfiles, Linear KEV-842) from
-- 2022-12-29, the first day Google has, which is the first day of sleep_summary too. Sleep is there, not here.
--
-- Reading it:
--   NULL             Google has no value for that day: usually the watch was not worn or, for a recent day, has
--                    not synced yet. A zero is a real zero. Each column has its own missing days, so average it
--                    over the days it has. total_energy_kcal is an estimate that is there for every day, and so
--                    are the three heart_zone_*_from_bpm bounds, watch worn or not.
--   today's row      has last night's values once the watch has synced; its day totals are partial until the day
--                    ends. Google may still change the last days after a sync.
--   a travel day     is as long as his local day was, so its minutes add up to more than 24 hours after a flight west
--   112 days empty   the watch recorded nothing from 2024-03-03 to 2024-06-22
--   oxygen           comes and goes: under a quarter of the days have it, with gaps of months
--   skin temperature starts on 2025-02-01, and active_energy_kcal on 2026-05-07
--   workouts         are not here. Hevy is the record of Kevin's training; the heart zone minutes cover the
--                    whole day, training included.
-- Google's field reference: https://developers.google.com/health/data-types
CREATE TABLE IF NOT EXISTS google_health_daily (
    -- Kevin's local day. The night's values are on the day he woke up. Oxygen alone is dated by Google in UTC,
    -- which is the same day unless he woke while the UTC date was another one.
    date                          DATE        PRIMARY KEY,

    -- the whole day
    resting_heart_rate_bpm        SMALLINT,   -- daily-resting-heart-rate
    heart_rate_avg_bpm            REAL,       -- heart-rate
    heart_rate_min_bpm            SMALLINT,
    heart_rate_max_bpm            SMALLINT,

    -- the night: Google works these out from a main sleep of three hours or more
    hrv_rmssd_ms                  REAL,       -- daily-heart-rate-variability, averaged over the night
    hrv_deep_sleep_rmssd_ms       REAL,       -- the same over deep sleep only
    breaths_per_minute            REAL,       -- daily-respiratory-rate
    oxygen_saturation_avg_pct     REAL,       -- daily-oxygen-saturation
    oxygen_saturation_low_pct     REAL,
    oxygen_saturation_high_pct    REAL,
    skin_temperature_c            REAL,       -- daily-sleep-temperature-derivations
    skin_temperature_baseline_c   REAL,       -- his own baseline, which Google works out from recent nights

    -- activity
    steps                         INTEGER,    -- steps
    distance_m                    INTEGER,    -- distance
    active_energy_kcal            REAL,       -- active-energy-burned
    total_energy_kcal             REAL,       -- total-calories
    light_activity_minutes        INTEGER,    -- active-minutes, by how hard he was moving
    moderate_activity_minutes     INTEGER,
    vigorous_activity_minutes     INTEGER,
    sedentary_minutes             INTEGER,    -- sedentary-period

    -- minutes with his heart rate in each of Google's zones, and where that day's zones began. Google works the
    -- bounds out afresh each day.
    heart_zone_light_minutes      INTEGER,    -- time-in-heart-rate-zone
    heart_zone_moderate_minutes   INTEGER,
    heart_zone_vigorous_minutes   INTEGER,
    heart_zone_peak_minutes       INTEGER,
    heart_zone_moderate_from_bpm  SMALLINT,   -- daily-heart-rate-zones
    heart_zone_vigorous_from_bpm  SMALLINT,
    heart_zone_peak_from_bpm      SMALLINT,

    payload                       JSONB       NOT NULL,              -- each data type's answer as Google sent it
    pulled_at                     TIMESTAMPTZ NOT NULL DEFAULT now() -- when this version of the row was first seen
);
