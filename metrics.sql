-- What each metric in this database is, and what a value of it is read against: targets, periods and blood draws
-- (Linear KEV-2924). The values themselves come out of the view metric_values.
--
-- THIS REPO IS PUBLIC. What any of these tables holds is written into the database and never here. The definitions of
-- the metrics that metric_values names itself are applied from roles/quantified_life/files/metric-definitions.sql in
-- mieubrisse/dotfiles.

-- The catalog was called health_metrics from 2026-12-29 until this file, and held only one-off readings. Renamed in
-- place, so that health_readings keeps pointing at it. A definition written meanwhile gets placeholders.
DO $$
BEGIN
    IF to_regclass('health_metrics') IS NOT NULL THEN
        CREATE TABLE metric_areas (area TEXT PRIMARY KEY, label TEXT NOT NULL, position INTEGER NOT NULL);
        INSERT INTO metric_areas VALUES ('body', 'Body', 40);
        ALTER TABLE health_metrics RENAME TO metrics;
        ALTER INDEX health_metrics_pkey RENAME TO metrics_pkey;
        ALTER TABLE metrics RENAME CONSTRAINT health_metrics_metric_check TO metrics_metric_check;
        ALTER TABLE metrics
            ADD COLUMN label TEXT,
            ADD COLUMN area TEXT REFERENCES metric_areas (area),
            ADD COLUMN span_days INTEGER CHECK (span_days >= 0),
            ADD COLUMN note TEXT;
        UPDATE metrics SET label = metric, area = 'body', span_days = 0;
        ALTER TABLE metrics
            ALTER COLUMN label SET NOT NULL,
            ALTER COLUMN area SET NOT NULL,
            ALTER COLUMN span_days SET NOT NULL;
    END IF;
END
$$;

-- What a metric is about, such as sleep. A new area is a row, never a change to this file.
CREATE TABLE IF NOT EXISTS metric_areas (
    area     TEXT    PRIMARY KEY,
    label    TEXT    NOT NULL,                      -- as a page would show it
    position INTEGER NOT NULL                       -- the order to show the areas in
);

-- Every metric, defined once. A value of a metric that is not here is refused by the tables that refer to it, and
-- turns the hevy-load check red where metric_values names it.
CREATE TABLE IF NOT EXISTS metrics (
    metric      TEXT    PRIMARY KEY CHECK (metric ~ '^[a-z][a-z0-9_]*$'), -- such as blood_pressure_systolic
    unit        TEXT    NOT NULL,                   -- the one unit its values are stored in
    description TEXT    NOT NULL,                   -- what is measured, in a sentence, and what it must not be read as
    label       TEXT    NOT NULL,                   -- as a page would show it
    area        TEXT    NOT NULL REFERENCES metric_areas (area),
    -- How many days one value covers: 0 a moment, such as a weighing; 1 one day or its night; 7 the seven days that
    -- end on its date. Two metrics with different spans do not say the same thing about a date.
    span_days   INTEGER NOT NULL CHECK (span_days >= 0),
    note        TEXT                                -- a lasting remark about the metric, as opposed to one value of it
);

-- What a page or a query needs to draw a metric it has never heard of (Linear KEV-2926)
--
--   combine          how the values of a week or a month make one figure. 'average' is over the days that have one.
--                    'total' is for what has a row only on days he did or logged some, so a week's figure is their sum.
--                    'highest' is for a best, such as the heaviest set.
--   sources_compare  false where two sources do not measure it alike, so that a change of source within it is not a change
--                    in him: no average and no trend goes across that.
ALTER TABLE metrics
    ADD COLUMN IF NOT EXISTS combine TEXT NOT NULL DEFAULT 'average' CHECK (combine IN ('average', 'total', 'highest')),
    ADD COLUMN IF NOT EXISTS sources_compare BOOLEAN NOT NULL DEFAULT true;

-- The levels he aims for. A lab's own reference range is not one: it stays in the note of the result it came with.
CREATE TABLE IF NOT EXISTS metric_targets (
    metric    TEXT    NOT NULL REFERENCES metrics (metric),
    direction TEXT    NOT NULL CHECK (direction IN ('at least', 'at most')),
    bound     NUMERIC NOT NULL,                     -- in the metric's unit
    set_by    TEXT    NOT NULL,                     -- whose number it is. One metric can have targets from several
    source    TEXT    NOT NULL,                     -- where that is written
    set_on    DATE,                                 -- when it was set, NULL when nobody recorded it
    PRIMARY KEY (metric, direction, set_by)
);
-- For a target that comes from a note in his bloodwork Sheet: the words there that say it, exactly. The nightly load of
-- that Sheet reports when the note no longer holds them, so that a target he changed there is changed here (Linear KEV-2925)
ALTER TABLE metric_targets ADD COLUMN IF NOT EXISTS sheet_quote TEXT;

-- Stretches of his life that metrics are read against, such as a stay in another city. One label can have several.
CREATE TABLE IF NOT EXISTS periods (
    label      TEXT NOT NULL,
    started_on DATE NOT NULL,
    ended_on   DATE CHECK (ended_on >= started_on), -- its last day, NULL while it goes on
    note       TEXT,
    source     TEXT NOT NULL,                       -- where the dates come from
    PRIMARY KEY (label, started_on)
);

-- His blood draws. The results are values, in metric_values; here is what is true of the draw as a whole. The load of his
-- bloodwork Sheet fills it (blood.sql). One draw can hold the results of a second visit some days later.
CREATE TABLE IF NOT EXISTS blood_draws (
    drawn_on    DATE    PRIMARY KEY,
    has_results BOOLEAN NOT NULL,                   -- false while a draw has been made and its results are not in
    note        TEXT,                               -- the conditions of the draw
    source      TEXT    NOT NULL
);
