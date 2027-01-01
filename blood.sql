-- Kevin's blood results, a copy of the Google Sheet he keeps them in (Linear KEV-2925). quantified-life-bloodwork-load
-- (roles/quantified_life in mieubrisse/dotfiles) empties both tables and fills them again every night, so a correction is
-- made in the Sheet and never here. It also fills blood_draws, and writes the row each of these metrics has in metrics.
-- Read results from the view metric_values.
--
-- THIS REPO IS PUBLIC. The names of his lab tests are rows in these tables and never written here.

-- Where the Sheet has each metric
CREATE TABLE IF NOT EXISTS blood_metrics (
    metric    TEXT    PRIMARY KEY REFERENCES metrics (metric),
    panel     TEXT,                                 -- the group of tests the Sheet puts it under
    sheet_row INTEGER NOT NULL UNIQUE               -- its row there, which gives the order he keeps them in
);

-- A row per cell of the Sheet that holds a result or a note
CREATE TABLE IF NOT EXISTS blood_results (
    metric     TEXT    NOT NULL REFERENCES blood_metrics (metric),
    drawn_on   DATE    NOT NULL REFERENCES blood_draws (drawn_on),
    value      NUMERIC,                             -- the number, or the bound where the lab gave only a limit
    comparator TEXT    CHECK (comparator IN ('<', '>')), -- '<' where value is a limit: the lab said "under value"
    value_text TEXT,                                -- a result in words, or the words the lab put beside a limit
    flag       TEXT,                                -- the colour he gave the cell: red, yellow, or another as #RRGGBB
    note       TEXT,                                -- the note on the cell
    -- An empty cell with a note is no result, and metric_values leaves it out. It is pending where it waits for a result, or
    -- for word on whether there is one. Otherwise he marked it as one the draw has no result for.
    is_pending BOOLEAN NOT NULL,
    PRIMARY KEY (metric, drawn_on),
    CHECK (comparator IS NULL OR value IS NOT NULL),
    CHECK (value IS NOT NULL OR value_text IS NOT NULL OR note IS NOT NULL),
    CHECK (NOT is_pending OR (value IS NULL AND value_text IS NULL))
);
