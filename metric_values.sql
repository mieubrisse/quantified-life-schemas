-- metric_values: Kevin's sleep, heart, activity, body, training, caffeine, eye and one-off readings, his blood results, and
-- the daily numbers of his agent factory, one row per value, in the same columns whatever recorded it (Linear KEV-2924).
-- His screen time is not in it. Read this for any question about a metric, or about two from different sources. Go to a
-- source's own table only for what is not here, such as the stage timeline of a night or the sets of a workout.
--
-- It is a plain view, worked out as it is read, so it cannot lag its tables. Apply it after every other file.
--
--   metric      defined in metrics, with its unit and how many days a value covers
--   date        his local day. A night is on the day he woke up. For the factory, the day in São Paulo.
--   moment      when it was measured or taken, or when the night began. NULL when only the day is known, and for a
--               figure over a day, training included
--   value       the number, in the metric's unit. NULL when the result is words
--   comparator  '<' or '>' when value is a limit and not a measurement: '<' and 30 is "under 30"
--   value_text  the result as given, where it is no number. Beside a limit, the words the lab put with it.
--   flag        a mark he put on this value, such as red or yellow
--   note        what was said about this value
--   is_partial  the value covers a day that may not be over, so it will still grow. Leave it out of an average.
--   source      what recorded it. Where that changes within one metric, the two sides may not compare: sources_compare
--               in metrics says, and see below.
--   source_row  the row it comes from: the table, then its key
--
-- WHAT GIVES A WRONG ANSWER
--   no row      is a day nobody measured. It is never a zero, and for caffeine not a day without any.
--   sleep       source changes from fitbit to google_health at 2026-11-03, and the two score a night otherwise. Compare
--               minutes awake, asleep and in a stage, and efficiency, within one side. Time in bed compares across it.
--   moment      is NULL on the fitbit nights, whose clock times are wrong (Linear KEV-2403)
--   fitnotes    training he logged before Hevy, without a time of day or kind of set, so it has no workout_minutes and no
--               working_sets
--   caffeine    is the sum of that day's caffeine_drink rows. Read one or the other.
--   eyes        one visit can give a metric several rows, and `note` then opens with which reading each is. Read the
--               whole note: it is where a figure he does not trust says so.
--   blood       many results are limits or words, so look at comparator and value_text before counting or averaging. date
--               is the one his Sheet gives the draw, which can hold the results of a second visit some days later.
--               blood_draws has the conditions of each draw.
--   factory     finished days only. Many of its metrics cover the 7 or 28 days to a date, as span_days in metrics says, so
--               the values of neighbouring dates share days. A note gives the definition a value was counted by where the
--               metric's has changed since: read both before comparing across that.
--
-- THIS REPO IS PUBLIC. A source whose metric names would tell something about his health, as the names of lab tests do,
-- gives them from its own table, and they are never spelled out here.
CREATE OR REPLACE VIEW metric_values AS
WITH today AS (
    -- The earliest day it can still be where he is, which the database does not know: this zone is a safe guess
    SELECT (now() AT TIME ZONE 'America/Los_Angeles')::date AS date
),
workout_days AS (
    SELECT
        date,
        is_fitnotes_import,
        count(*) AS workouts,
        sum(extract(epoch FROM ended_at - started_at) / 60) AS minutes
    FROM hevy_workouts
    GROUP BY date, is_fitnotes_import
),
set_days AS (
    -- An exercise is picked by its template, since Hevy can rename it. A lift counts from one full repetition up.
    SELECT
        date,
        is_fitnotes_import,
        count(*) FILTER (WHERE set_type <> 'warmup' AND reps > 0) AS working_sets,
        sum(duration_seconds) FILTER (
            WHERE exercise_template_id = '38d57963-c1f4-47d5-a141-8091e31b9df2'
        ) / 60.0 AS bouldering_minutes,
        max(weight_kg) FILTER (WHERE exercise_template_id = 'D04AC939' AND reps > 0) AS squat,
        max(weight_kg) FILTER (WHERE exercise_template_id = '79D0BB3A' AND reps > 0) AS bench_press,
        max(weight_kg) FILTER (WHERE exercise_template_id = 'C6272009' AND reps > 0) AS deadlift,
        max(weight_kg) FILTER (WHERE exercise_template_id = '7B8D84E8' AND reps > 0) AS overhead_press
    FROM hevy_workout_sets
    JOIN hevy_workouts USING (workout_id)
    GROUP BY date, is_fitnotes_import
),
cardio_days AS (
    -- Counted as cardio-minutes.py in mieubrisse/dotfiles counts it: the same exercises, in whole minutes, and only ten
    -- minutes or more of one, since less is a warm-up
    SELECT date, is_fitnotes_import, sum(minutes) AS cardio_minutes
    FROM (
        SELECT date, is_fitnotes_import, round(sum(duration_seconds) / 60.0) AS minutes
        FROM hevy_workout_sets
        JOIN hevy_workouts USING (workout_id)
        WHERE exercise_template_id IN (
            '213AB238', -- spinning
            'D8F7F851', -- cycling
            'AC1BB830', -- running
            'B60A678F', -- swimming
            '0222DB42', -- rowing machine
            '4377A52C', -- stair machine, by steps
            '4377A52B', -- stair machine, by floors
            '3303376C', -- elliptical trainer
            '243710DE', -- treadmill
            '43573BB8'  -- air bike
        )
        GROUP BY date, is_fitnotes_import, workout_id, exercise_index
    ) AS bout
    WHERE minutes >= 10
    GROUP BY date, is_fitnotes_import
)

-- Sleep: the main sleep of each night, each once
SELECT
    figure.metric,
    night.sleep_date AS date,
    CASE WHEN night.sleep_date >= '2026-11-03' THEN night.start_time END AS moment,
    figure.value::numeric AS value,
    NULL::text AS comparator,
    NULL::text AS value_text,
    NULL::text AS flag,
    NULL::text AS note,
    false AS is_partial,
    CASE WHEN night.sleep_date >= '2026-11-03' THEN 'google_health' ELSE 'fitbit' END AS source,
    'sleep_summary ' || (night.start_time AT TIME ZONE 'UTC') || ' UTC' AS source_row
FROM sleep_summary_deduplicated AS night
CROSS JOIN LATERAL (VALUES
    ('time_in_bed', night.duration_ms / 60000.0),
    ('sleep_efficiency', night.efficiency_pct),
    -- NULL in a session without stages, and so is its time awake, which the table holds as a 0 that is no count
    ('time_asleep', night.deep_minutes + night.light_minutes + night.rem_minutes),
    ('deep_sleep', night.deep_minutes),
    ('light_sleep', night.light_minutes),
    ('rem_sleep', night.rem_minutes),
    ('time_awake_in_bed', CASE WHEN night.deep_minutes IS NOT NULL THEN night.wake_minutes END)
) AS figure (metric, value)
WHERE night.is_main_sleep AND figure.value IS NOT NULL

UNION ALL

-- Heart, breathing and activity, a row a day
SELECT
    figure.metric, day.date, NULL, figure.value::numeric, NULL, NULL, NULL, NULL,
    figure.is_over_the_day AND day.date >= today.date,
    'google_health',
    'google_health_daily ' || day.date
FROM google_health_daily AS day
CROSS JOIN today
CROSS JOIN LATERAL (VALUES
    ('resting_heart_rate', day.resting_heart_rate_bpm, false),
    ('heart_rate_avg', day.heart_rate_avg_bpm, true),
    ('heart_rate_min', day.heart_rate_min_bpm, true),
    ('heart_rate_max', day.heart_rate_max_bpm, true),
    ('heart_rate_variability', day.hrv_rmssd_ms, false),
    ('heart_rate_variability_deep_sleep', day.hrv_deep_sleep_rmssd_ms, false),
    ('breathing_rate', day.breaths_per_minute, false),
    ('oxygen_saturation_avg', day.oxygen_saturation_avg_pct, false),
    ('oxygen_saturation_low', day.oxygen_saturation_low_pct, false),
    ('oxygen_saturation_high', day.oxygen_saturation_high_pct, false),
    ('skin_temperature', day.skin_temperature_c, false),
    ('skin_temperature_baseline', day.skin_temperature_baseline_c, false),
    ('steps', day.steps, true),
    ('distance_moved', day.distance_m, true),
    ('active_energy', day.active_energy_kcal, true),
    ('total_energy', day.total_energy_kcal, true),
    ('light_activity', day.light_activity_minutes, true),
    ('moderate_activity', day.moderate_activity_minutes, true),
    ('vigorous_activity', day.vigorous_activity_minutes, true),
    ('sedentary_time', day.sedentary_minutes, true),
    ('heart_zone_light', day.heart_zone_light_minutes, true),
    ('heart_zone_moderate', day.heart_zone_moderate_minutes, true),
    ('heart_zone_vigorous', day.heart_zone_vigorous_minutes, true),
    ('heart_zone_peak', day.heart_zone_peak_minutes, true),
    ('heart_zone_moderate_from', day.heart_zone_moderate_from_bpm, false),
    ('heart_zone_vigorous_from', day.heart_zone_vigorous_from_bpm, false),
    ('heart_zone_peak_from', day.heart_zone_peak_from_bpm, false)
) AS figure (metric, value, is_over_the_day)
-- Google sends NaN for a baseline it has not worked out yet, which is no value
WHERE figure.value IS NOT NULL AND figure.value <> 'NaN'

UNION ALL

-- Caffeine, drink by drink. Some apps send a drink logged without a time as one at midnight.
SELECT
    'caffeine_drink', taken_at_local::date, CASE WHEN taken_at_local::time <> '00:00' THEN taken_at END,
    caffeine_mg::numeric, NULL, NULL, NULL, drink, false, 'google_health',
    'google_health_caffeine ' || data_point_name
FROM google_health_caffeine
WHERE removed_at IS NULL

UNION ALL

-- and the same by the day
SELECT
    'caffeine', taken_at_local::date, NULL, sum(caffeine_mg::numeric), NULL, NULL, NULL, NULL,
    taken_at_local::date >= min(today.date), 'google_health',
    'google_health_caffeine ' || string_agg(data_point_name, ', ' ORDER BY taken_at, data_point_name)
FROM google_health_caffeine
CROSS JOIN today
WHERE removed_at IS NULL
GROUP BY taken_at_local::date

UNION ALL

-- Weight and body measurements
SELECT
    figure.metric, body.date, NULL, figure.value, NULL, NULL, NULL, NULL, false, 'hevy',
    'hevy_body_measurements ' || body.date
FROM hevy_body_measurements AS body
CROSS JOIN LATERAL (VALUES
    ('weight', body.weight_kg),
    ('lean_mass', body.lean_mass_kg),
    ('body_fat', body.fat_percent),
    ('neck', body.neck_cm),
    ('shoulders', body.shoulder_cm),
    ('chest', body.chest_cm),
    ('abdomen', body.abdomen_cm),
    ('waist', body.waist_cm),
    ('hips', body.hips_cm),
    ('left_bicep', body.left_bicep_cm),
    ('right_bicep', body.right_bicep_cm),
    ('left_forearm', body.left_forearm_cm),
    ('right_forearm', body.right_forearm_cm),
    ('left_thigh', body.left_thigh_cm),
    ('right_thigh', body.right_thigh_cm),
    ('left_calf', body.left_calf_cm),
    ('right_calf', body.right_calf_cm)
) AS figure (metric, value)
WHERE figure.value IS NOT NULL

UNION ALL

-- Training, by the day
SELECT
    figure.metric, workout_days.date, NULL, figure.value::numeric, NULL, NULL, NULL, NULL,
    workout_days.date >= today.date,
    CASE WHEN is_fitnotes_import THEN 'fitnotes' ELSE 'hevy' END,
    'hevy_workouts ' || workout_days.date
FROM workout_days
LEFT JOIN set_days USING (date, is_fitnotes_import)
LEFT JOIN cardio_days USING (date, is_fitnotes_import)
CROSS JOIN today
CROSS JOIN LATERAL (VALUES
    ('workouts', workouts),
    ('workout_minutes', CASE WHEN NOT is_fitnotes_import THEN minutes END),
    ('working_sets', CASE WHEN NOT is_fitnotes_import THEN nullif(working_sets, 0) END),
    ('cardio_minutes', cardio_minutes),
    ('bouldering_minutes', bouldering_minutes),
    ('squat_heaviest_set', squat),
    ('bench_press_heaviest_set', bench_press),
    ('deadlift_heaviest_set', deadlift),
    ('overhead_press_heaviest_set', overhead_press)
) AS figure (metric, value)
WHERE figure.value IS NOT NULL

UNION ALL

-- One-off readings, those copied out of a file included
SELECT
    metric, taken_on, taken_at, value, NULL, NULL, NULL, note, false,
    CASE WHEN reading LIKE 'file:%' THEN split_part(substr(reading, 6), '#', 1) ELSE 'dictated' END,
    'health_readings ' || reading || ' ' || metric
FROM health_readings

UNION ALL

-- Eye exams. The names of the metrics are in the table.
SELECT
    reading.metric, visit.date, visit.moment, reading.value, NULL, reading.value_text, reading.flag,
    nullif(concat_ws(E'\n', reading.label, reading.cell_note, visit.note, 'Device: ' || visit.device), ''),
    false, reading.source,
    'eye_measurements ' || reading.sheet_row || ' ' || reading.metric || ' ' || reading.position
FROM eye_measurements AS reading
JOIN eye_visits AS visit USING (sheet_row)
WHERE reading.value IS NOT NULL OR reading.value_text IS NOT NULL

UNION ALL

-- and the acuity tests he takes himself
SELECT
    metric, date, tested_at, value, NULL, NULL, NULL, note, false, 'man_vs_myopia',
    'eye_acuity_tests ' || metric || ' ' || (tested_at AT TIME ZONE 'UTC') || ' UTC'
FROM eye_acuity_tests

UNION ALL

-- Blood results. The names of the metrics are in the table.
SELECT
    metric, drawn_on, NULL, value, comparator, value_text, flag, note, false, 'bloodwork_sheet',
    'blood_results ' || metric || ' ' || drawn_on
FROM blood_results
WHERE value IS NOT NULL OR value_text IS NOT NULL

UNION ALL

-- The factory's numbers. The names of the metrics are in the table.
SELECT
    metric, date, NULL, value, NULL, NULL, NULL, 'Counted by an earlier definition: ' || earlier_definition, false,
    'factory_metrics', 'factory_metric_days ' || metric || ' ' || date
FROM factory_metric_days;
