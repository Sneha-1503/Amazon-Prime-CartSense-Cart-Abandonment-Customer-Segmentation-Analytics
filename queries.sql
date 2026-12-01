-- Amazon Prime Cart Abandonment | October 2025 training dataset
-- Import cleaned_sessions.csv as cart_sessions in DB Browser for SQLite, using
-- the first row for column names. The queries also work if CSV columns import
-- as text. Blank numeric fields are read as NULL by the view below.

-- @setup_drop
DROP VIEW IF EXISTS temp.session_metrics;
-- @setup
CREATE TEMP VIEW session_metrics AS
WITH typed AS (
    SELECT Session_ID, Prime_Member_Status AS prime_status,
           Device_Type AS device, Traffic_Source AS source, Drop_off_Stage AS stage,
           CAST(Items_in_Cart AS INTEGER) AS items,
           CAST(NULLIF(TRIM(Session_Duration_Mins), '') AS REAL) AS duration,
           CAST(NULLIF(TRIM(Total_Cart_Value), '') AS REAL) AS cart_value,
           CASE Drop_off_Stage WHEN 'Homepage' THEN 1 WHEN 'Product Page' THEN 2
                WHEN 'Cart' THEN 3 WHEN 'Checkout' THEN 4
                WHEN 'Payment' THEN 5 WHEN 'Success' THEN 6 END AS stage_order
    FROM cart_sessions
    WHERE Session_Date BETWEEN '2025-10-01' AND '2025-10-31'
), flags AS (
    SELECT *,
           CASE WHEN items > 0 THEN 1 ELSE 0 END AS is_cart,
           CASE WHEN items > 0 AND stage <> 'Success' THEN 1 ELSE 0 END AS abandoned,
           CASE WHEN items <= 20 AND cart_value BETWEEN 0 AND 1000 THEN cart_value END AS eligible_value,
           CASE WHEN duration <= 180 THEN duration END AS eligible_duration
    FROM typed
)
SELECT *,
       CASE WHEN items = 0 THEN 'Browsers'
            WHEN stage = 'Success' THEN 'Purchasers'
            WHEN eligible_value IS NULL THEN 'Unclassified Abandoners'
            WHEN eligible_value < 50 THEN 'Low-Value Abandoners'
            WHEN eligible_value < 150 THEN 'Mid-Value Abandoners'
            ELSE 'High-Value Abandoners' END AS segment
FROM flags;

-- @kpis
-- Stage-level drop-off rates are shown separately in the funnel query.
WITH totals AS (
    SELECT COUNT(*) AS sessions, SUM(stage = 'Success') AS purchases,
           SUM(is_cart) AS carts, SUM(abandoned) AS abandoned_carts,
           SUM(stage IN ('Checkout','Payment')) AS late_losses,
           SUM(stage_order >= 4) AS checkout_reached
    FROM session_metrics
)
SELECT sessions, purchases, carts, abandoned_carts,
       1.0 * purchases / sessions AS conversion_rate,
       1.0 * abandoned_carts / carts AS abandonment_rate,
       1.0 * late_losses / checkout_reached AS checkout_payment_abandonment,
       (SELECT AVG(eligible_value) FROM session_metrics WHERE abandoned = 1) AS avg_abandoned_value,
       (SELECT ROUND(SUM(eligible_value), 2) FROM session_metrics WHERE abandoned = 1) AS revenue_at_risk,
       (SELECT AVG(1.0 * abandoned) FROM session_metrics WHERE is_cart = 1 AND prime_status = 'Non-Prime')
       - (SELECT AVG(1.0 * abandoned) FROM session_metrics WHERE is_cart = 1 AND prime_status = 'Prime') AS nonprime_gap,
       (SELECT AVG(eligible_duration) FROM session_metrics WHERE stage = 'Success') AS avg_purchase_mins,
       (SELECT AVG(eligible_duration) FROM session_metrics WHERE abandoned = 1) AS avg_abandoned_mins,
       (SELECT COUNT(eligible_value) FROM session_metrics WHERE abandoned = 1) AS eligible_abandoned_carts
FROM totals;

-- @funnel
-- Success is an outcome and has no drop-off rate.
WITH stages(n, label) AS (
    VALUES(1,'Homepage'), (2,'Product Page'), (3,'Cart'),
          (4,'Checkout'), (5,'Payment'), (6,'Success')
), counts AS (
    SELECT n, label, COUNT(CASE WHEN stage_order = n THEN 1 END) AS ends,
           COUNT(CASE WHEN stage_order >= n THEN 1 END) AS reached
    FROM stages CROSS JOIN session_metrics
    GROUP BY n, label
)
SELECT label, ends, reached,
       CASE WHEN n < 6 THEN 1.0 * ends / reached END AS drop_off_rate,
       1.0 * reached / COALESCE((SELECT prev.reached FROM counts prev WHERE prev.n = counts.n - 1),reached) AS kept
FROM counts ORDER BY n;

-- @groups
-- All cart groups use cart sessions as the denominator. Includes Unknown.
WITH grouped AS (
    SELECT 'Prime status' AS dimension, prime_status AS label, abandoned FROM session_metrics WHERE is_cart = 1
    UNION ALL SELECT 'Device', device, abandoned FROM session_metrics WHERE is_cart = 1
    UNION ALL SELECT 'Traffic source', source, abandoned FROM session_metrics WHERE is_cart = 1
)
SELECT dimension, label, COUNT(*) AS carts, SUM(abandoned) AS abandoned_carts,
       AVG(1.0 * abandoned) AS abandonment_rate
FROM grouped GROUP BY dimension, label ORDER BY dimension, label;

-- @device
SELECT device, prime_status, COUNT(*) AS carts, SUM(abandoned) AS abandoned_carts,
       AVG(1.0 * abandoned) AS abandonment_rate
FROM session_metrics WHERE is_cart = 1
GROUP BY device, prime_status ORDER BY device, prime_status;

-- @source
-- Keep all abandoned carts in the count. Use eligible value for USD metrics.
SELECT source, COUNT(*) AS abandoned_carts, COUNT(eligible_value) AS valued_carts,
       ROUND(SUM(eligible_value), 2) AS revenue_at_risk,
       AVG(eligible_value) AS avg_abandoned_cart,
       ROUND(SUM(CASE WHEN segment = 'Low-Value Abandoners' THEN eligible_value ELSE 0 END),2) AS low_value,
       ROUND(SUM(CASE WHEN segment = 'Mid-Value Abandoners' THEN eligible_value ELSE 0 END),2) AS mid_value,
       ROUND(SUM(CASE WHEN segment = 'High-Value Abandoners' THEN eligible_value ELSE 0 END),2) AS high_value
FROM session_metrics WHERE abandoned = 1
GROUP BY source ORDER BY revenue_at_risk DESC;

-- @segments
-- The additional category retains abandoners whose value is unavailable or flagged.
SELECT segment, COUNT(*) AS sessions, COUNT(eligible_value) AS valued_sessions,
       COALESCE(ROUND(SUM(eligible_value),2),0) AS eligible_total_value,
       COALESCE(ROUND(SUM(CASE WHEN abandoned = 1 THEN eligible_value END),2),0) AS revenue_at_risk
FROM session_metrics GROUP BY segment ORDER BY sessions DESC;
