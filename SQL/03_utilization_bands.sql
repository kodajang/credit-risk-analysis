-- 03_utilization_bands.sql
-- Default rate, lift, and share of defaults by revolving utilization band.
-- Reads: borrowers_clean (utilization outliers excluded)

USE credit_project;

-- Default rate by utilization band
SELECT
  CASE
    WHEN revolving_util <= 0.3 THEN '1. 0-30%'
    WHEN revolving_util <= 0.6 THEN '2. 30-60%'
    WHEN revolving_util <= 1   THEN '3. 60-100%'
    ELSE '4. Over limit'
  END AS util_band,
  COUNT(*) AS num_borrowers,
  ROUND(AVG(serious_dlq_2yrs) * 100, 1) AS default_rate_pct
FROM borrowers_clean
WHERE util_outlier = 0
GROUP BY util_band
ORDER BY util_band;

-- Lift vs. baseline and share of all defaults
WITH banded AS (
  SELECT serious_dlq_2yrs AS dflt,
    CASE
      WHEN revolving_util <= 0.3 THEN '1. 0-30%'
      WHEN revolving_util <= 0.6 THEN '2. 30-60%'
      WHEN revolving_util <= 1   THEN '3. 60-100%'
      ELSE '4. Over limit'
    END AS util_band
  FROM borrowers_clean
  WHERE util_outlier = 0
),
agg AS (
  SELECT util_band, COUNT(*) AS n, SUM(dflt) AS num_defaults, AVG(dflt) AS rate
  FROM banded
  GROUP BY util_band
)
SELECT util_band, n, num_defaults,
  ROUND(rate * 100, 1) AS default_rate_pct,
  ROUND(rate / (SUM(num_defaults) OVER () / SUM(n) OVER ()), 1) AS lift,
  ROUND(num_defaults / SUM(num_defaults) OVER () * 100, 1) AS pct_of_all_defaults
FROM agg
ORDER BY util_band;
