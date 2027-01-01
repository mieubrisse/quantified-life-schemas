-- The daily numbers of Kevin's agent factory, a row per metric and finished day, kept for good (Linear KEV-3019). The file
-- they come from, and the page that shows it, reach back 30 days. The hourly collector (roles/factory_metrics in
-- mieubrisse/dotfiles) writes this table and the factory's rows of metrics, and nothing else does.
--
--   date   a day in São Paulo, wherever he was. His sleep and activity are on his local days, which differ while he travels.
--   value  the day's number. A day without data has no row, which is not a zero.
--
-- A day that is still in the file's 30 is corrected here when it is recounted there. An older one stays as last counted.
CREATE TABLE IF NOT EXISTS factory_metric_days (
    metric             TEXT    NOT NULL REFERENCES metrics (metric),
    date               DATE    NOT NULL,
    value              NUMERIC NOT NULL,
    -- NULL when the value was counted the way the metric's description in metrics says. Otherwise the description it was
    -- counted by, which has changed since. Where this changes within a metric the two sides may not compare: read both.
    earlier_definition TEXT,
    PRIMARY KEY (metric, date)
);
