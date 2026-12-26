-- 04_payment_history.sql
-- Default rates by 90-day late payment history.
-- Reads: borrowers_clean (utilization outliers and 96/98 late-code rows excluded)

USE credit_project;

-- Any 90-day late vs none
SELECT CASE WHEN times_90_late = 0 THEN 'none' ELSE 'any' END AS late_group,
       COUNT(*) AS n,
       SUM(serious_dlq_2yrs) AS defaults,
       ROUND(AVG(serious_dlq_2yrs) * 100, 1) AS default_rate_pct
FROM borrowers_clean
WHERE util_outlier = 0 AND late_code_flag = 0
GROUP BY late_group;

-- Utilization band by number of 90-day lates
SELECT
  CASE
    WHEN revolving_util <= 0.3 THEN '1. 0-30%'
    WHEN revolving_util <= 0.6 THEN '2. 30-60%'
    WHEN revolving_util <= 1   THEN '3. 60-100%'
    ELSE '4. Over limit'
  END AS util_band,
  CASE
    WHEN times_90_late = 0 THEN '0 x 90 days late'
    WHEN times_90_late = 1 THEN '1 x 90 days late'
    ELSE '2 or more x 90 days late'
  END AS late_band,
  COUNT(*) AS n,
  ROUND(AVG(serious_dlq_2yrs) * 100, 1) AS default_rate_pct
FROM borrowers_clean
WHERE util_outlier = 0 AND late_code_flag = 0
GROUP BY util_band, late_band
ORDER BY util_band, late_band;
