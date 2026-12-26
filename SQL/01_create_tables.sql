-- 01_create_tables.sql
-- Creates the project database and the raw landing table.
-- Data: Give Me Some Credit (Kaggle), cs-training.csv, loaded into loans_raw
--       with the MySQL Workbench Table Data Import Wizard.
-- Safe to re-run: uses IF NOT EXISTS and never drops loans_raw, so imported data is kept.

CREATE DATABASE IF NOT EXISTS credit_project;
USE credit_project;

CREATE TABLE IF NOT EXISTS loans_raw (
  row_id INT,
  serious_dlq_2yrs TINYINT,
  revolving_util DOUBLE,
  age INT,
  past_due_30_59 INT,
  debt_ratio DOUBLE,
  monthly_income VARCHAR(20),   -- VARCHAR because the file contains the text "NA"
  open_credit_lines INT,
  times_90_late INT,
  real_estate_loans INT,
  past_due_60_89 INT,
  dependents VARCHAR(20)        -- same reason
);

-- After running this file, import cs-training.csv into loans_raw, then run 02_clean_data.sql.
