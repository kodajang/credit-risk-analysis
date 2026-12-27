# Consumer Credit Risk Analysis: Default Rates by Utilization, Debt Ratio, and Payment History

A SQL analysis of a public consumer credit dataset, showing which borrower characteristics are associated with serious delinquency over a two-year window.

**Tools:** MySQL (Workbench), SQL (CTEs, window functions, CASE bands). Python (pandas, matplotlib) charts are planned.

**Data:** [Give Me Some Credit](https://www.kaggle.com/c/GiveMeSomeCredit) (Kaggle), `cs-training` file, 150,000 borrowers. Public data only. No real applicant or employer data is used anywhere in this project.

---

## Question

Which borrower characteristics are most associated with serious delinquency, and how do they interact?

I focused on three signals a credit analyst would look at:
- **Revolving utilization:** total balance on credit cards and personal lines of credit (excluding real estate and installment debt such as car loans) divided by the sum of credit limits
- **Debt ratio:** monthly debt payments, alimony, and living costs divided by monthly gross income. This is broader than a mortgage TDS, which counts only debt payments
- **Payment history:** the count of times a borrower was 90 or more days past due

The outcome is `SeriousDlqin2yrs`: whether the borrower experienced a 90-days-past-due delinquency or worse.

## Key findings

The analysis populations differ slightly by table, so each one is stated:

| Analysis | Borrowers | Exclusions |
|---|---|---|
| Utilization bands, and utilization by debt ratio | 149,758 | 1 row with age under 18; 241 utilization outliers |
| Debt ratio bands | 149,999 | 1 row with age under 18 |
| Payment history | 149,489 | The above, plus 269 rows with placeholder late-payment codes |

The overall default rate is **6.68%** (10,009 of 149,758 borrowers) for the utilization analysis, and also 6.68% across all 149,999 cleaned rows used for the debt ratio table. For the payment-history analysis it is about 6.6% (9,862 of 149,489).

### 1. Utilization is strongly associated with default

| Utilization band | Borrowers | Default rate | Lift vs. baseline | Share of all defaults |
|---|---|---|---|---|
| 0-30% | 92,882 | 2.2% | 0.3x | 20.6% |
| 30-60% | 21,887 | 6.7% | 1.0x | 14.6% |
| 60-100% | 31,909 | 16.5% | 2.5x | 52.6% |
| Over limit | 3,080 | 39.6% | 5.9x | 12.2% |

Borrowers at 60% utilization or higher are about 23% of the sample but account for about 65% of defaults.

### 2. Payment history shows the largest separation

Borrowers with any 90-day late payment were about 5.4% of the analysis sample (8,061 of 149,489) but accounted for about 34% of defaults (3,318 of 9,862). Their default rate was 41.2%, against 4.6% for borrowers with no late history (141,428 borrowers).

Default rate by utilization band and number of 90-day late payments (borrower counts in parentheses):

| Utilization | 0 lates | 1 late | 2+ lates |
|---|---|---|---|
| 0-30% | 1.8% (91,336) | 19.2% (1,254) | 46.2% (292) |
| 30-60% | 5.5% (20,987) | 29.2% (674) | 48.7% (226) |
| 60-100% | 11.4% (27,030) | 37.7% (2,812) | 54.3% (1,798) |
| Over limit | 29.9% (2,075) | 52.8% (498) | 66.3% (507) |

Within the lowest utilization band, default rates rise from 1.8% with no 90-day lates to 46.2% with two or more. The data dictionary gives no time window for the 90+ day count, so this measure may overlap with the outcome. Read this result as an association, not a forecast.

### 3. Debt ratio adds limited information

| Debt ratio band | Borrowers | Default rate |
|---|---|---|
| Income unknown | 29,731 | 5.6% |
| Under 36% | 72,239 | 5.8% |
| 36-43% | 12,530 | 6.8% |
| 44-100% | 28,266 | 9.1% |
| Over 100% | 7,233 | 10.1% |

Debt ratio separates risk far less than utilization or payment history. In the utilization by debt ratio view, it adds signal mainly at low utilization (1.9% to 4.6% across debt bands in the 0-30% utilization band) and little at high utilization.

### Interpretation

In this data, behavior (utilization and payment history) separates risk more than capacity (debt ratio), though the timing of the late-payment measure is unclear. This is observational data, so the findings describe associations, not causes. High utilization may be a symptom of stress that has already begun.

## Data cleaning

Decisions are documented so the analysis can be reproduced and challenged.

| Issue | Count | Decision |
|---|---|---|
| Age under 18 | 1 | Excluded |
| Age over 90 | 489 | Kept (plausible) |
| Utilization above 10 (implausible ratio) | 241 | Flagged (`util_outlier`) and excluded from utilization analysis |
| Utilization between 1 and 10 | 3,080 in analysis | Kept as an "Over limit" band |
| Missing monthly income | 29,731 | Kept as a separate "Income unknown" group, not imputed |
| Debt ratio when income is missing | 27,904 with ratio above 1 | Set to NULL (`debt_ratio_clean`), since the value did not behave like a ratio |
| Late-payment counts of 96 or 98 in all three late columns | 269 | Flagged (`late_code_flag`) and excluded from the payment-history analysis. Not documented in the data dictionary; the identical value across all three columns suggests a placeholder code. All 269 fall in the 60-100% utilization band. Excluding them moved the "any 90-day late" default rate from 41.6% to 41.2% |
| Windows-style line endings in the CSV | all rows | A stray carriage return was left on the last column (`dependents`) after import; it is stripped in `02_clean_data.sql` |

## How to reproduce

1. Download `cs-training.csv` from the Kaggle competition page (review its terms; the data is not included in this repo).
2. Run `SQL/01_create_tables.sql` to create the database and the raw table.
3. Load the CSV into `loans_raw` (the import wizard in your MySQL client, or `LOAD DATA LOCAL INFILE` with the header row skipped).
4. Run `SQL/02_clean_data.sql`. Expected checks: 150,000 rows in `loans_raw`; 149,999 in `borrowers_clean`; 241 utilization outliers; 269 late-code rows.
5. Run `SQL/03` through `SQL/05` to produce the tables above.

## Method

1. Imported the CSV into a raw MySQL table, keeping text columns (`monthly_income`, `dependents`) as `VARCHAR` to absorb "NA" values.
2. Built a cleaned table with `CAST(NULLIF(..., 'NA') ...)`, an outlier flag, a cleaned debt ratio, and a late-code flag.
3. Created bands with `CASE WHEN`, then calculated default rates with `GROUP BY`.
4. Used CTEs and window functions to compute lift and share of defaults.

Example (lift and share of defaults by utilization band):

```sql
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
```

## Limitations

- **Observational data:** associations only, with no causal claims.
- **Debt ratio definition:** a general measure that includes alimony and living costs, not a mortgage TDS, so it does not test regulatory limits such as 44% TDS.
- **Timing:** the data dictionary specifies a two-year window for the 30-59 and 60-89 day counts but not for the 90+ day count, so that measure may overlap with the outcome.
- **Small cells:** some two-way cells have fewer than 300 borrowers, so differences between them should not be over-read.
- **Single dataset:** results may not generalize to other lenders, products, or time periods.

## Repository structure

```
credit-risk-analysis/
├── README.md
├── SQL/
│   ├── 01_create_tables.sql      database and raw table (safe to re-run)
│   ├── 02_clean_data.sql         typed and cleaned tables, flags, sanity checks
│   ├── 03_utilization_bands.sql  default rate, lift, share of defaults
│   ├── 04_payment_history.sql    any-late vs none; utilization by late payments
│   └── 05_two_way_tables.sql     debt ratio bands; utilization by debt ratio
└── charts/                       (planned)
```

## Next steps

- Build charts in Python (default rate by utilization band, heatmap of utilization by payment history).
- Add age and income analysis.
- Compare a simple scorecard-style summary against these bands.

## About

Built by Simon Jang as part of a self-directed program in credit risk analytics. All data is public; no employer or customer data was used.
