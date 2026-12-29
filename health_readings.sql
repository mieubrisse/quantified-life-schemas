-- Kevin's one-off health readings: a blood pressure at a clinic, a temperature, whatever somebody measured once and no
-- device or lab sends in by itself (Linear KEV-2699). Written by his agents when he dictates a reading.
-- /health-information-architecture in mieubrisse/dotfiles ("One-off readings") says which readings belong here and
-- which already have another home, and has the commands.
--
-- One row per value, with the metric named in a column, so that a new kind of reading needs no new table or column.
-- The price of that layout is that nothing in it stops one metric from being written under two names or in two units,
-- so every metric is defined once in health_metrics, and a reading of an undefined one is refused.
--
-- Reading it:
--   reading   is shared by the values of one measurement. A blood pressure is two rows, systolic and diastolic, and a
--             pulse taken with it is a third.
--   no row    says nothing about his health, only that nobody measured or nobody wrote it down
CREATE TABLE IF NOT EXISTS health_metrics (
    metric      TEXT PRIMARY KEY CHECK (metric ~ '^[a-z][a-z0-9_]*$'), -- such as blood_pressure_systolic
    unit        TEXT NOT NULL,                                         -- the one unit its values are stored in
    description TEXT NOT NULL                                          -- what is measured, in a sentence
);

CREATE TABLE IF NOT EXISTS health_readings (
    reading     TEXT        NOT NULL,               -- where it was recorded: todoist:<task id>, or t3:<thread id>. A
                                                    -- second measurement from the same place adds #2, a third #3
    metric      TEXT        NOT NULL REFERENCES health_metrics (metric),
    value       NUMERIC     NOT NULL,               -- in the metric's unit
    taken_on    DATE        NOT NULL,               -- his local date when it was taken
    taken_at    TIMESTAMPTZ,                        -- the moment, NULL when only the day is known
    note        TEXT,                               -- what he said about it: where, by whom, in what state
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (reading, metric)                   -- so that recording one capture twice is refused
);

CREATE INDEX IF NOT EXISTS health_readings_metric_taken_on_idx ON health_readings (metric, taken_on);
