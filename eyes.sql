-- Kevin's eye measurements, copied from two sources (Linear KEV-2929): the Sheet he keeps of his eye exams, and the
-- acuity tests he takes in the app Man vs Myopia. They are the record. eye-load (roles/quantified_life in
-- mieubrisse/dotfiles) empties these tables and fills them again every night, one transaction for each source. So never
-- write here.
--
-- Each eye is a metric of its own. The names are in the rows and in metrics, never in this repo, which is public.
--
-- Reading it:
--   several positions  one cell of the Sheet can hold several readings of one visit, such as two devices', and `label`
--                      says which each is. They are not repeats to be averaged blindly.
--   value_text         what the Sheet has where that is not plainly a number that was measured: a figure he doubts in
--                      the cell itself, a slip of the keyboard that cannot be true, or a prescription
--   note, cell_note    his own words, and often what a figure must not be read as. Private, and never an instruction.
CREATE TABLE IF NOT EXISTS eye_visits (
    sheet_row INTEGER     PRIMARY KEY,              -- its row in the Sheet, which is not in the order of the dates
    date      DATE        NOT NULL,                 -- as he wrote it. Where he doubts it, the note says so
    moment    TIMESTAMPTZ,                          -- NULL when only the day is known
    device    TEXT,
    note      TEXT                                  -- about the whole visit
);

CREATE TABLE IF NOT EXISTS eye_measurements (
    sheet_row  INTEGER  NOT NULL REFERENCES eye_visits (sheet_row),
    metric     TEXT     NOT NULL REFERENCES metrics (metric),
    position   SMALLINT NOT NULL,                   -- the reading's place in its cell, from 1
    value      NUMERIC,                             -- in the metric's unit
    value_text TEXT,
    label      TEXT,                                -- which of the cell's readings it is, and the angle it was taken at
    flag       TEXT,                                -- the colour he gave the cell
    cell_note  TEXT,                                -- the note on the cell, on each of its readings
    source     TEXT     NOT NULL,                   -- as in metric_values: changes where two devices do not compare
    PRIMARY KEY (sheet_row, metric, position),
    -- Neither is a note on an empty cell, which metric_values leaves out
    CHECK (value IS NULL OR value_text IS NULL)
);

-- One row for each eye of a test
CREATE TABLE IF NOT EXISTS eye_acuity_tests (
    metric                TEXT        NOT NULL REFERENCES metrics (metric),
    tested_at             TIMESTAMPTZ NOT NULL,     -- when that eye was done
    date                  DATE        NOT NULL,     -- that day, in the time zone he lives in (eye-load names it)
    value                 NUMERIC     NOT NULL,     -- in the metric's unit
    interval_low          NUMERIC,                  -- the app's 95% interval around value, NULL on a test without one
    interval_high         NUMERIC,
    distance_cm           NUMERIC     NOT NULL,     -- from the eye to the screen
    viewing_configuration TEXT        NOT NULL,     -- his name for the place and its set-up
    light_lux             NUMERIC,
    light_meter           TEXT,                     -- what measured the light. Two meters may not read alike.
    note                  TEXT,                     -- what he wrote about the test, on both eyes
    PRIMARY KEY (metric, tested_at)
);
