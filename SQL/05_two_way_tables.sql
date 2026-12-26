-- 05_two_way_tables.sql
-- Debt ratio bands, and utilization by debt ratio.
-- Reads: borrowers_clean

USE credit_project;

-- Default rate by debt ratio band (all cleaned rows; income-missing rows grouped separately)
SELECT
  CASE
    WHEN debt_ratio_clean IS NULL THEN '0. Income unknown'
    WHEN debt_ratio_clean < 0.36 THEN '1. Under 36%'
    WHEN debt_ratio_clean < 0.44 THEN '2. 36-43%'
    WHEN debt_ratio_clean <= 1   THEN '3. 44-100%'
    ELSE '4. Over 100%'
  END AS debt_band,
  COUNT(*) AS num_borrowers,
  ROUND(AVG(serious_dlq_2yrs) * 100, 1) AS default_rate_pct
FROM borrowers_clean
GROUP BY debt_band
ORDER BY debt_band;

-- Utilization band by debt ratio band (utilization outliers excluded)
WITH banded AS (
  SELECT serious_dlq_2yrs AS dflt,
    CASE
      WHEN revolving_util <= 0.3 THEN '1. 0-30%'
      WHEN revolving_util <= 0.6 THEN '2. 30-60%'
      WHEN revolving_util <= 1   THEN '3. 60-100%'
      ELSE '4. Over limit'
    END AS util_band,
    CASE
      WHEN debt_ratio_clean IS NULL THEN '0. Income unknown'
      WHEN debt_ratio_clean < 0.36 THEN '1. Under 36%'
      WHEN debt_ratio_clean < 0.44 THEN '2. 36-43%'
      WHEN debt_ratio_clean <= 1   THEN '3. 44-100%'
      ELSE '4. Over 100%'
    END AS debt_band
  FROM borrowers_clean
  WHERE util_outlier = 0
)
SELECT util_band, debt_band, COUNT(*) AS n, ROUND(AVG(dflt) * 100, 1) AS default_rate_pct
FROM banded
GROUP BY util_band, debt_band
ORDER BY util_band, debt_band;

-- Overall default rate across all cleaned rows (baseline for the debt ratio table; expected 6.68)
SELECT ROUND(AVG(serious_dlq_2yrs) * 100, 2) FROM borrowers_clean;
