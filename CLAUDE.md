This project contains the schemas for the Quantified Life Postgres database. It runs on Kevin's factory box, created by `roles/quantified_life` in mieubrisse/dotfiles, which pins each file here by commit and SHA-256. It moved there from Railway on 2026-11-30 (Linear KEV-1050); Railway's copy is archived as a dump on the box.

The `.sql` files in this directory represent the schemas of the tables in the Postgres database.

To read his metrics, use the view `metric_values` (`metric_values.sql`): one row per value, in the same columns whatever recorded it. The table `metrics` (`metrics.sql`) defines each metric and its unit. The role applies the files in the order its `vars/main.yml` lists them, and two things about that order matter: `metrics.sql` before `health_readings.sql`, `eyes.sql`, `blood.sql` and `factory_metric_days.sql`, and `metric_values.sql` last.

This repo is public, so only definitions of tables and views belong here. A value, target, period, note or lab test's name of his is a row in the database, written there and never here.
