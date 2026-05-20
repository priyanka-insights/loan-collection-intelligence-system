-- ============================================================
-- FINSERVE CAPITAL — PORTFOLIO ANALYSIS
-- Analyst: [Your Name]
-- Date: May 2026
-- Tool: MySQL Workbench
-- Database: FinServe Capital (Synthetic Dataset)
-- ============================================================


-- ============================================================
-- Q1. What is the overall stress level across the portfolio?
-- ============================================================

SELECT
    aging_bucket,
    COUNT(*)                                            AS total_accounts,
    ROUND(SUM(emi_amount_due - amount_paid), 2)         AS total_overdue_amt,
    ROUND(AVG(emi_amount_due - amount_paid), 2)         AS avg_overdue_per_account,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2)   AS pct_accounts,
    ROUND(
        SUM(emi_amount_due - amount_paid) * 100.0
        / SUM(SUM(emi_amount_due - amount_paid)) OVER()
    , 2)                                                AS pct_overdue_amount
FROM payments
WHERE aging_bucket IS NOT NULL
GROUP BY aging_bucket
ORDER BY FIELD(aging_bucket, 'Current','SMA-0','SMA-1','SMA-2','NPA');

-- Note: Current bucket shows ~239 avg overdue — likely due to partial
-- payments or timing mismatch in the dataset.


-- ============================================================
-- Q2. Which loan type has the highest NPA rate?
-- ============================================================

-- Initial attempt used SUM(CASE WHEN) but payment rows were
-- inflating the count. Switched to COUNT(DISTINCT loan_id)
-- to get accurate per-loan NPA rate.

SELECT
    l.loan_type,
    COUNT(DISTINCT l.loan_id)                                             AS total_loans,
    ROUND(AVG(l.loan_amount), 0)                                          AS avg_loan_amount,
    ROUND(AVG(l.credit_score), 0)                                         AS avg_credit_score,
    COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA'
          THEN l.loan_id END)                                             AS npa_accounts,
    COUNT(DISTINCT CASE WHEN p.aging_bucket = 'SMA-2'
          THEN l.loan_id END)                                             AS sma2_accounts,
    ROUND(
        COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA' THEN l.loan_id END)
        * 100.0 / COUNT(DISTINCT l.loan_id)
    , 2)                                                                  AS npa_rate_pct,
    ROUND(SUM(GREATEST(p.emi_amount_due - p.amount_paid, 0)), 2)          AS total_overdue_amt
FROM loans l
JOIN payments p ON l.loan_id = p.loan_id
WHERE l.loan_type IS NOT NULL
GROUP BY l.loan_type
ORDER BY npa_rate_pct DESC;

-- Finding: All loan types show similar NPA rates (77-80%).
-- Credit scores are also nearly identical across types (673-677).
-- Suggests underwriting is not differentiating risk effectively.


-- ============================================================
-- Q3. Which disbursement cohort (month) performed the worst?
-- ============================================================

-- MAX(aging_bucket) gives wrong results due to alphabetical sort.
-- Assigned numeric ranks to buckets, took MAX(), then mapped back
-- to bucket labels for accurate worst-bucket identification.

WITH loan_worst AS (
    SELECT
        l.loan_id,
        DATE_FORMAT(l.disbursement_date, '%Y-%m')   AS disbursement_month,
        MAX(CASE p.aging_bucket
            WHEN 'NPA'     THEN 5
            WHEN 'SMA-2'   THEN 4
            WHEN 'SMA-1'   THEN 3
            WHEN 'SMA-0'   THEN 2
            WHEN 'Current' THEN 1
            ELSE 0
        END)                                        AS worst_rank
    FROM loans l
    JOIN payments p ON l.loan_id = p.loan_id
    GROUP BY l.loan_id, disbursement_month
)
SELECT
    disbursement_month,
    COUNT(*)                                                      AS total_loans,
    SUM(CASE WHEN worst_rank = 5 THEN 1 ELSE 0 END)              AS npa_count,
    SUM(CASE WHEN worst_rank = 4 THEN 1 ELSE 0 END)              AS sma2_count,
    SUM(CASE WHEN worst_rank >= 3 THEN 1 ELSE 0 END)             AS stressed_count,
    ROUND(
        SUM(CASE WHEN worst_rank = 5 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*)
    , 2)                                                          AS npa_rate_pct
FROM loan_worst
GROUP BY disbursement_month
ORDER BY disbursement_month;

-- Worst batch: Mar 2023 (83.33% NPA rate)
-- Best batch: Nov 2022 (75.69% NPA rate)
-- NPA ranges 75-83% across all cohorts — no single outlier month.


-- ============================================================
-- Q4. Where is NPA geographically concentrated?
-- ============================================================

SELECT
    l.city,
    l.state,
    COUNT(DISTINCT l.loan_id)                                            AS total_loans,
    COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA'
          THEN l.loan_id END)                                            AS npa_accounts,
    ROUND(
        COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA' THEN l.loan_id END)
        * 100.0 / COUNT(DISTINCT l.loan_id)
    , 2)                                                                 AS npa_rate_pct,
    ROUND(SUM(CASE WHEN p.aging_bucket = 'NPA'
        THEN GREATEST(p.emi_amount_due - p.amount_paid, 0) ELSE 0 END)
    , 2)                                                                 AS npa_overdue_amt
FROM loans l
JOIN payments p ON l.loan_id = p.loan_id
GROUP BY l.city, l.state
ORDER BY npa_overdue_amt DESC
LIMIT 15;

-- Hyderabad ranks #1 in total overdue (89L+).
-- Patna has the 2nd highest NPA rate (81.43%) — a notable tier-2 city finding.
-- Both metro and tier-2 cities show equally high stress levels.


-- ============================================================
-- Q5. Which branch is performing best and worst?
-- ============================================================

SELECT
    l.branch_code,
    COUNT(DISTINCT l.loan_id)                                            AS total_loans,
    ROUND(
        SUM(p.amount_paid) * 100.0 / NULLIF(SUM(p.emi_amount_due), 0)
    , 2)                                                                 AS collection_efficiency_pct,
    COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA'
          THEN l.loan_id END)                                            AS npa_accounts,
    ROUND(
        COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA' THEN l.loan_id END)
        * 100.0 / COUNT(DISTINCT l.loan_id)
    , 2)                                                                 AS npa_rate_pct,
    RANK() OVER (
        ORDER BY SUM(p.amount_paid) / NULLIF(SUM(p.emi_amount_due), 0) DESC
    )                                                                    AS branch_rank
FROM loans l
JOIN payments p ON l.loan_id = p.loan_id
GROUP BY l.branch_code
ORDER BY collection_efficiency_pct DESC;

-- All branches fall within a narrow 85.17-85.75% efficiency range.
-- BR010 ranks #1 in collections but has the highest NPA rate (81%).
-- BR008 ranks #4 but has the lowest NPA rate (75%) — best portfolio quality.


-- ============================================================
-- Q6. Which agents are actually recovering money?
-- ============================================================

-- Recovery credited only if payment came within 30 days of the PTP call.
-- An open-ended window would inflate recovery numbers and hide poor performers.

WITH agent_calls AS (
    SELECT
        agent_name,
        COUNT(*)                                          AS total_calls,
        COUNT(DISTINCT loan_id)                           AS unique_accounts,
        COUNT(CASE WHEN call_outcome = 'PTP' THEN 1 END)  AS ptp_count,
        ROUND(SUM(ptp_amount), 2)                         AS total_ptp_promised
    FROM agents
    WHERE loan_id_flag = 'Available'
    GROUP BY agent_name
),
agent_recovery AS (
    SELECT
        a.agent_name,
        ROUND(SUM(p.amount_paid), 2)    AS actual_recovered
    FROM agents a
    JOIN payments p ON a.loan_id = p.loan_id
    WHERE a.call_outcome = 'PTP'
      AND p.payment_date BETWEEN a.call_date
          AND DATE_ADD(a.call_date, INTERVAL 30 DAY)
    GROUP BY a.agent_name
)
SELECT
    ac.agent_name,
    ac.total_calls,
    ac.unique_accounts,
    ac.ptp_count,
    COALESCE(ar.actual_recovered, 0)                        AS actual_recovered,
    ac.total_ptp_promised,
    ROUND(
        COALESCE(ar.actual_recovered, 0) * 100.0
        / NULLIF(ac.total_ptp_promised, 0)
    , 2)                                                    AS ptp_fulfillment_pct,
    RANK() OVER (
        ORDER BY COALESCE(ar.actual_recovered, 0) DESC
    )                                                       AS recovery_rank
FROM agent_calls ac
LEFT JOIN agent_recovery ar ON ac.agent_name = ar.agent_name
ORDER BY actual_recovered DESC;

-- Amit Verma ranks #1 (13.3L recovered) without having the most calls.
-- Ravi Kumar and Kavita Nair are bottom 2 — high volume, low conversion.
-- PTP fulfillment is only 10-15% across all agents — a collections quality concern.


-- ============================================================
-- Q7. Are agents getting genuine PTPs or just logging calls?
-- ============================================================

-- Used 90% threshold (amount_paid >= emi_due * 0.90) to account
-- for partial payments — a common real-world collections scenario.

SELECT
    a.agent_name,
    COUNT(CASE WHEN a.call_outcome = 'PTP' THEN 1 END)     AS ptp_given,
    COUNT(CASE WHEN a.call_outcome = 'PTP'
               AND p.amount_paid >= p.emi_amount_due * 0.90
               AND p.payment_date BETWEEN a.call_date
                   AND DATE_ADD(a.call_date, INTERVAL 30 DAY)
          THEN 1 END)                                       AS ptp_honored,
    ROUND(
        COUNT(CASE WHEN a.call_outcome = 'PTP'
                   AND p.amount_paid >= p.emi_amount_due * 0.90
                   AND p.payment_date BETWEEN a.call_date
                       AND DATE_ADD(a.call_date, INTERVAL 30 DAY)
              THEN 1 END) * 100.0
        / NULLIF(COUNT(CASE WHEN a.call_outcome = 'PTP' THEN 1 END), 0)
    , 2)                                                    AS ptp_honor_rate_pct
FROM agents a
JOIN payments p ON a.loan_id = p.loan_id
  AND a.loan_id_flag = 'Available'
GROUP BY a.agent_name
ORDER BY ptp_honor_rate_pct DESC;

-- Honor rate is only 2.5-3% across all agents — extremely low.
-- Anjali Singh is best (3.05%), Kavita Nair is worst (2.50%).
-- Most PTPs are not being honored within the 30-day window.


-- ============================================================
-- Q8. How are accounts moving between buckets month over month?
-- ============================================================

-- Used LAG() window function to pull each loan's previous bucket.
-- Compared with current bucket to identify migration direction.

WITH monthly_buckets AS (
    SELECT
        loan_id,
        aging_bucket,
        LAG(aging_bucket) OVER (
            PARTITION BY loan_id
            ORDER BY due_date
        )                   AS prev_bucket
    FROM payments
    WHERE aging_bucket IS NOT NULL
)
SELECT
    prev_bucket     AS from_bucket,
    aging_bucket    AS to_bucket,
    COUNT(*)        AS accounts_moved
FROM monthly_buckets
WHERE prev_bucket IS NOT NULL
  AND prev_bucket != aging_bucket
GROUP BY prev_bucket, aging_bucket
ORDER BY accounts_moved DESC;

-- Largest movement: SMA-0 -> Current (9,013) — recovery is happening.
-- But Current -> SMA-0 (8,896) is nearly equal — loans are bouncing back.
-- Direct Current -> NPA (3,680) is concerning — SMA stages being skipped.


-- ============================================================
-- Q9. Which accounts are at risk of slipping into NPA?
--     (Collections priority list)
-- ============================================================

SELECT
    p.loan_id,
    l.borrower_name,
    l.loan_type,
    l.branch_code,
    p.aging_bucket,
    p.days_overdue,
    ROUND(p.emi_amount_due - p.amount_paid, 2)  AS overdue_amount,
    l.credit_score,
    CASE
        WHEN p.days_overdue BETWEEN 60 AND 89   THEN 'CRITICAL'
        WHEN p.days_overdue BETWEEN 30 AND 59   THEN 'HIGH'
        WHEN p.days_overdue BETWEEN 1  AND 29   THEN 'MEDIUM'
    END                                          AS risk_flag
FROM payments p
JOIN loans l ON p.loan_id = l.loan_id
WHERE p.aging_bucket IN ('SMA-1', 'SMA-2')
  AND p.days_overdue BETWEEN 1 AND 89
ORDER BY p.days_overdue DESC;

-- CRITICAL accounts (60-89 days) need immediate collections outreach.
-- overdue_amount shows 0 for several accounts — possible data quality issue
-- where days_overdue and payment amounts are not in sync.


-- ============================================================
-- Q10. Does credit score actually predict default risk?
-- ============================================================

SELECT
    CASE
        WHEN l.credit_score >= 750               THEN 'Excellent (750+)'
        WHEN l.credit_score BETWEEN 700 AND 749  THEN 'Good (700-749)'
        WHEN l.credit_score BETWEEN 650 AND 699  THEN 'Fair (650-699)'
        WHEN l.credit_score BETWEEN 600 AND 649  THEN 'Poor (600-649)'
        ELSE                                          'Very Poor (<600)'
    END                                               AS score_band,
    COUNT(DISTINCT l.loan_id)                         AS total_loans,
    COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA'
          THEN l.loan_id END)                         AS npa_accounts,
    ROUND(
        COUNT(DISTINCT CASE WHEN p.aging_bucket = 'NPA' THEN l.loan_id END)
        * 100.0 / COUNT(DISTINCT l.loan_id)
    , 2)                                              AS npa_rate_pct,
    ROUND(AVG(l.loan_amount), 0)                      AS avg_loan_amount
FROM loans l
JOIN payments p ON l.loan_id = p.loan_id
GROUP BY score_band
ORDER BY MIN(l.credit_score) DESC;

-- KEY FINDING: Excellent (750+) NPA = 79.12% vs Very Poor (<600) NPA = 80.14%.
-- Only a 1% difference across all bands — credit score is not predicting default.
-- The underwriting model needs to be re-evaluated.


-- ============================================================
-- Q11. Which payment mode is most used and most reliable?
-- ============================================================

SELECT
    payment_mode,
    COUNT(*)                                            AS total_payments,
    ROUND(SUM(amount_paid), 2)                          AS total_collected,
    ROUND(AVG(amount_paid), 2)                          AS avg_payment,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2)  AS pct_payments,
    ROUND(
        SUM(amount_paid) * 100.0
        / SUM(SUM(amount_paid)) OVER()
    , 2)                                                AS pct_amount
FROM payments
WHERE payment_mode IS NOT NULL
  AND amount_paid > 0
GROUP BY payment_mode
ORDER BY total_collected DESC;

-- All four modes (Cheque, NEFT, Cash, UPI) are nearly equal (~25% each).
-- No single dominant payment channel.
-- Average payment amount is consistent across modes (13,255 - 13,373).
-- No behavioral difference observed based on payment method.