-- 02_clean_data.sql
-- Builds typed and cleaned tables from loans_raw.
-- Reads: loans_raw   Creates: borrowers, borrowers_clean
-- Safe to re-run: derived tables are dropped and rebuilt; loans_raw is never touched.

USE credit_project;

-- Step 1: typed table ("NA" text becomes NULL)
DROP TABLE IF EXISTS borrowers;
CREATE TABLE borrowers AS
SELECT row_id, serious_dlq_2yrs, revolving_util, age, past_due_30_59, debt_ratio,
  CAST(NULLIF(monthly_income, 'NA') AS DECIMAL(12,2)) AS monthly_income,
  open_credit_lines, times_90_late, real_estate_loans, past_due_60_89,
  CAST(NULLIF(TRIM(TRAILING CHAR(13) FROM dependents), 'NA') AS UNSIGNED) AS dependents  -- strips a stray carriage return if the CSV has Windows line endings
FROM loans_raw;

-- Step 2: cleaned table with flag columns
--   age under 18        -> excluded
--   util_outlier        -> utilization above 10 (implausible ratio)
--   debt_ratio_clean    -> debt ratio set to NULL when income is missing
--   late_code_flag      -> 96/98 placeholder-looking codes in the late-payment columns
DROP TABLE IF EXISTS borrowers_clean;
CREATE TABLE borrowers_clean AS
SELECT *,
  CASE WHEN revolving_util > 10 THEN 1 ELSE 0 END AS util_outlier,
  CASE WHEN monthly_income IS NULL THEN NULL ELSE debt_ratio END AS debt_ratio_clean,
  CASE WHEN times_90_late >= 96 OR past_due_30_59 >= 96 OR past_due_60_89 >= 96
       THEN 1 ELSE 0 END AS late_code_flag
FROM borrowers
WHERE age >= 18;

-- Sanity checks (expected values in comments)
SELECT COUNT(*) AS total_rows FROM loans_raw;                                   -- 150,000
SELECT COUNT(*) AS rows_after_cleaning FROM borrowers_clean;                     -- 149,999
SELECT SUM(util_outlier) AS util_outliers, SUM(late_code_flag) AS late_codes
FROM borrowers_clean;                                                            -- 241 and 269
SELECT COUNT(*) - COUNT(monthly_income) AS missing_income FROM borrowers_clean;
SELECT ROUND(AVG(serious_dlq_2yrs) * 100, 2) AS overall_default_rate_pct FROM borrowers_clean;

-- Placeholder-code check: identical 96/98 values across all three late columns
SELECT times_90_late, past_due_30_59, past_due_60_89, COUNT(*) AS n
FROM borrowers_clean
WHERE times_90_late >= 96 OR past_due_30_59 >= 96 OR past_due_60_89 >= 96
GROUP BY times_90_late, past_due_30_59, past_due_60_89
ORDER BY n DESC;
