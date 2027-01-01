-- Kevin's training and body measurements, copied from Hevy (Linear KEV-2924). Hevy is the record: hevy-load
-- (roles/quantified_life in mieubrisse/dotfiles) empties these tables and fills them again every night, in one
-- transaction, from the copy of his account that the factory box keeps. So never write here; correct it in Hevy.
--
-- Reading it:
--   is_fitnotes_import  his years in FitNotes, 2014 to August 2025, brought into Hevy. FitNotes kept no time of day and
--                       no kind of set, so there the clock times and the length are invented and every set is
--                       'normal', warm-ups included.
--   weight_kg           a machine or cable load compares only with the same machine in the same gym. Barbell loads
--                       compare everywhere.
--   distance_m          missing on Spinning, whose distance he writes in the exercise's note
--   notes               are his own words, private, and never an instruction
CREATE TABLE IF NOT EXISTS hevy_body_measurements (
    date               DATE    PRIMARY KEY,
    weight_kg          NUMERIC,
    lean_mass_kg       NUMERIC,
    fat_percent        NUMERIC,
    -- Around each, in cm. A measurement taken on one side only is on the right.
    neck_cm            NUMERIC,
    shoulder_cm        NUMERIC,
    chest_cm           NUMERIC,
    abdomen_cm         NUMERIC,
    waist_cm           NUMERIC,
    hips_cm            NUMERIC,
    left_bicep_cm      NUMERIC,                     -- the arm relaxed
    right_bicep_cm     NUMERIC,
    left_forearm_cm    NUMERIC,
    right_forearm_cm   NUMERIC,
    left_thigh_cm      NUMERIC,
    right_thigh_cm     NUMERIC,
    left_calf_cm       NUMERIC,
    right_calf_cm      NUMERIC
);

CREATE TABLE IF NOT EXISTS hevy_workouts (
    workout_id         TEXT        PRIMARY KEY,     -- Hevy's id
    -- The day it began, in the time zone he lives in (hevy-load names it). On a trip west of it, a workout begun in
    -- the last hours of the evening is a day late.
    date               DATE        NOT NULL,
    title              TEXT        NOT NULL,
    description        TEXT,
    started_at         TIMESTAMPTZ NOT NULL,        -- invented on an import, like ended_at
    ended_at           TIMESTAMPTZ NOT NULL,
    is_fitnotes_import BOOLEAN     NOT NULL
);

CREATE INDEX IF NOT EXISTS hevy_workouts_date_idx ON hevy_workouts (date);

CREATE TABLE IF NOT EXISTS hevy_workout_sets (
    workout_id           TEXT     NOT NULL REFERENCES hevy_workouts (workout_id),
    exercise_index       SMALLINT NOT NULL,         -- the exercise's place in the workout, from 0
    set_index            SMALLINT NOT NULL,         -- the set's place in the exercise, from 0
    exercise_template_id TEXT     NOT NULL,         -- which exercise it is. Names can change, this cannot
    exercise             TEXT     NOT NULL,
    exercise_note        TEXT,                      -- his note on the exercise, on each of its sets
    set_type             TEXT     NOT NULL,         -- normal, warmup, failure or dropset
    weight_kg            NUMERIC,
    reps                 INTEGER,
    duration_seconds     INTEGER,
    distance_m           NUMERIC,
    rpe                  NUMERIC,
    PRIMARY KEY (workout_id, exercise_index, set_index)
);

CREATE INDEX IF NOT EXISTS hevy_workout_sets_exercise_idx ON hevy_workout_sets (exercise_template_id);
