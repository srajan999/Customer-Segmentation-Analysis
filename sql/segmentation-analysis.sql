-- ============================================================
-- E-COMMERCE CUSTOMER SEGMENTATION & CLV — SQL ANALYSIS
-- Techniques: CTEs, window functions (NTILE, LAG, RANK), 
-- cohort analysis, RFM scoring, CLV projection
-- ============================================================

-- ------------------------------------------------------------
-- 1. BASE ORDER TABLE: join orders + payments + customer info
--    (excludes cancelled orders — they generated no revenue)
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_valid_orders;
CREATE VIEW vw_valid_orders AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    c.state,
    c.acquisition_channel,
    p.payment_value AS order_value
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN payments p ON o.order_id = p.order_id
WHERE o.order_status = 'Delivered';

-- ------------------------------------------------------------
-- 2. RFM BASE METRICS per customer
--    Recency = days since last order (relative to analysis date)
--    Frequency = number of distinct orders
--    Monetary = total spend
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_rfm_base;
CREATE VIEW vw_rfm_base AS
WITH analysis_date AS (
    SELECT MAX(order_date) AS max_date FROM vw_valid_orders
)
SELECT
    v.customer_id,
    CAST(JULIANDAY((SELECT max_date FROM analysis_date)) - JULIANDAY(MAX(v.order_date)) AS INTEGER) AS recency_days,
    COUNT(DISTINCT v.order_id) AS frequency,
    ROUND(SUM(v.order_value), 2) AS monetary,
    ROUND(AVG(v.order_value), 2) AS avg_order_value,
    MIN(v.order_date) AS first_order_date,
    MAX(v.order_date) AS last_order_date
FROM vw_valid_orders v
GROUP BY v.customer_id;

-- ------------------------------------------------------------
-- 3. RFM SCORING using NTILE(4) window function
--    Note: recency is scored INVERSE (lower days = higher score)
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_rfm_scored;
CREATE VIEW vw_rfm_scored AS
SELECT
    customer_id,
    recency_days,
    frequency,
    monetary,
    avg_order_value,
    first_order_date,
    last_order_date,
    (5 - NTILE(4) OVER (ORDER BY recency_days)) + 1 AS r_score,   -- 1(worst)-4(best)
    NTILE(4) OVER (ORDER BY frequency)                 AS f_score,
    NTILE(4) OVER (ORDER BY monetary)                  AS m_score
FROM vw_rfm_base;

-- ------------------------------------------------------------
-- 4. SEGMENT ASSIGNMENT — business-rule labeling on top of RFM scores
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_customer_segments;
CREATE VIEW vw_customer_segments AS
SELECT
    *,
    (r_score + f_score + m_score) AS rfm_total,
    CASE
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 2                  THEN 'Loyal Customers'
        WHEN r_score >= 3 AND f_score = 1                   THEN 'Recent / New Customers'
        WHEN r_score = 2 AND f_score >= 2                   THEN 'At Risk'
        WHEN r_score <= 2 AND m_score >= 3                   THEN 'Cannot Lose Them (high value, fading)'
        WHEN r_score = 1 AND f_score <= 2                   THEN 'Lost'
        ELSE 'Needs Attention'
    END AS segment
FROM vw_rfm_scored;

-- ------------------------------------------------------------
-- 5. COHORT ANALYSIS — monthly acquisition cohorts + retention
--    Uses window functions to compute months-since-first-purchase
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_cohort_base;
CREATE VIEW vw_cohort_base AS
WITH customer_orders AS (
    SELECT
        customer_id,
        order_date,
        strftime('%Y-%m', order_date) AS order_month,
        MIN(strftime('%Y-%m', order_date)) OVER (PARTITION BY customer_id) AS cohort_month
    FROM vw_valid_orders
)
SELECT
    customer_id,
    cohort_month,
    order_month,
    -- months since first purchase, computed from year-month strings
    (CAST(strftime('%Y', order_month || '-01') AS INTEGER) - CAST(strftime('%Y', cohort_month || '-01') AS INTEGER)) * 12
    + (CAST(strftime('%m', order_month || '-01') AS INTEGER) - CAST(strftime('%m', cohort_month || '-01') AS INTEGER)) AS month_index
FROM customer_orders;

DROP VIEW IF EXISTS vw_cohort_retention;
CREATE VIEW vw_cohort_retention AS
SELECT
    cohort_month,
    month_index,
    COUNT(DISTINCT customer_id) AS active_customers
FROM vw_cohort_base
GROUP BY cohort_month, month_index;

-- ------------------------------------------------------------
-- 6. CLV — historical (actual) + simple predictive projection
--    Predictive CLV = avg_order_value * purchase_frequency_rate * expected_lifespan_months
--    purchase_frequency_rate = orders / active_months (tenure)
--    expected_lifespan estimated from overall repeat-customer average tenure
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_clv;
CREATE VIEW vw_clv AS
WITH tenure AS (
    SELECT
        customer_id,
        first_order_date,
        last_order_date,
        MAX(1, CAST(JULIANDAY(last_order_date) - JULIANDAY(first_order_date) AS INTEGER) / 30.0) AS tenure_months
    FROM vw_rfm_base
),
avg_lifespan AS (
    SELECT AVG(tenure_months) AS avg_tenure_months FROM tenure WHERE tenure_months > 1
)
SELECT
    r.customer_id,
    r.monetary AS historical_clv,
    r.frequency,
    r.avg_order_value,
    t.tenure_months,
    ROUND(r.avg_order_value * (r.frequency / MAX(t.tenure_months,1.0)) * (SELECT avg_tenure_months FROM avg_lifespan), 2) AS predicted_clv_12mo_style
FROM vw_rfm_base r
JOIN tenure t ON r.customer_id = t.customer_id;

-- ------------------------------------------------------------
-- 7. SUMMARY: Segment-level revenue contribution (headline finding)
-- ------------------------------------------------------------
SELECT
    segment,
    COUNT(*) AS num_customers,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM vw_customer_segments), 1) AS pct_of_customers,
    ROUND(SUM(monetary), 2) AS total_revenue,
    ROUND(100.0 * SUM(monetary) / (SELECT SUM(monetary) FROM vw_customer_segments), 1) AS pct_of_revenue,
    ROUND(AVG(monetary), 2) AS avg_revenue_per_customer
FROM vw_customer_segments
GROUP BY segment
ORDER BY total_revenue DESC;
