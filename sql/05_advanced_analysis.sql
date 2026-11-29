/* =====================================================================
   05_advanced_analysis.sql      (Q21 - Q32)
   Purpose : Window functions, CTEs, segmentation, cohorts, and
             "what needs improvement" analysis.
   Needs   : the views created in 04_business_analysis.sql.
   Metric definitions: see the header of 04_business_analysis.sql.
   ===================================================================== */

USE OlistEcommerce;
GO

-- Q21. Product category ranking. RANK leaves gaps after ties, DENSE_RANK does not.
WITH cat AS (
    SELECT category,
           SUM(price)               AS revenue,
           COUNT(*)                 AS units,
           COUNT(DISTINCT order_id) AS orders
    FROM dbo.vw_item_detail
    WHERE is_valid_order = 1
    GROUP BY category
)
SELECT RANK()       OVER (ORDER BY revenue DESC) AS revenue_rank,
       RANK()       OVER (ORDER BY units   DESC) AS units_rank,
       category,
       CAST(revenue AS DECIMAL(14, 2))           AS revenue,
       units,
       orders
FROM cat
ORDER BY revenue_rank;

-- Q22. Revenue contribution % per category + cumulative % (Pareto / 80-20 view).
WITH cat AS (
    SELECT category, SUM(price) AS revenue
    FROM dbo.vw_item_detail
    WHERE is_valid_order = 1
    GROUP BY category
)
SELECT category,
       CAST(revenue AS DECIMAL(14, 2)) AS revenue,
       CAST(100.0 * revenue / SUM(revenue) OVER () AS DECIMAL(6, 3)) AS contribution_pct,
       CAST(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC ROWS UNBOUNDED PRECEDING)
                  / SUM(revenue) OVER () AS DECIMAL(6, 2))            AS cumulative_pct
FROM cat
ORDER BY revenue DESC;

-- Q23. Month-over-month (MoM) revenue growth with LAG.
WITH m AS (
    SELECT order_month, SUM(revenue) AS revenue, COUNT(*) AS orders
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
    GROUP BY order_month
)
SELECT order_month,
       CAST(revenue AS DECIMAL(14, 2))                              AS revenue,
       CAST(LAG(revenue) OVER (ORDER BY order_month) AS DECIMAL(14, 2)) AS prev_month_revenue,
       CAST(100.0 * (revenue - LAG(revenue) OVER (ORDER BY order_month))
                  / NULLIF(LAG(revenue) OVER (ORDER BY order_month), 0) AS DECIMAL(12, 2)) AS mom_growth_pct,
       orders
FROM m
ORDER BY order_month;

-- Q24. Running (cumulative) revenue total: overall and restarting each year.
WITH m AS (
    SELECT order_month, YEAR(order_month) AS yr, SUM(revenue) AS revenue
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
    GROUP BY order_month
)
SELECT order_month,
       CAST(revenue AS DECIMAL(14, 2)) AS revenue,
       CAST(SUM(revenue) OVER (ORDER BY order_month ROWS UNBOUNDED PRECEDING) AS DECIMAL(14, 2))                AS running_total,
       CAST(SUM(revenue) OVER (PARTITION BY yr ORDER BY order_month ROWS UNBOUNDED PRECEDING) AS DECIMAL(14, 2)) AS running_total_ytd
FROM m
ORDER BY order_month;

-- Q25a. Customer segmentation by purchase behaviour (rule-based, easy to explain).
WITH cust AS (
    SELECT customer_unique_id, COUNT(*) AS orders, SUM(revenue) AS revenue
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
    GROUP BY customer_unique_id
),
seg AS (
    SELECT *,
           CASE WHEN orders = 1 THEN 'One-time buyer'
                WHEN orders = 2 THEN 'Repeat buyer (2 orders)'
                ELSE 'Loyal buyer (3+ orders)' END AS segment
    FROM cust
)
SELECT segment,
       COUNT(*)                                                           AS customers,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5, 2))    AS pct_customers,
       CAST(SUM(revenue) AS DECIMAL(14, 2))                               AS revenue,
       CAST(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER () AS DECIMAL(5, 2)) AS pct_revenue,
       CAST(AVG(revenue) AS DECIMAL(10, 2))                               AS avg_spend_per_customer
FROM seg
GROUP BY segment
ORDER BY MIN(orders);

-- Q25b. RFM scoring with NTILE. Recency is measured against the LAST purchase date in the data
--       (a fixed reference date makes the result reproducible).
WITH ref AS (SELECT MAX(purchase_date) AS ref_date FROM dbo.vw_order_summary WHERE is_valid_order = 1),
cust AS (
    SELECT s.customer_unique_id,
           DATEDIFF(DAY, MAX(s.purchase_date), (SELECT ref_date FROM ref)) AS recency_days,
           COUNT(*)        AS frequency,
           SUM(s.revenue)  AS monetary
    FROM dbo.vw_order_summary s
    WHERE s.is_valid_order = 1
    GROUP BY s.customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,   -- 4 = most recent
           NTILE(4) OVER (ORDER BY monetary)          AS m_score    -- 4 = highest spend
    FROM cust
)
-- Frequency is almost always 1 in this dataset, so NTILE on it is meaningless; use the raw count.
SELECT CASE WHEN r_score = 4 AND m_score >= 3 THEN 'Recent high spenders'
            WHEN r_score >= 3                  THEN 'Recent customers'
            WHEN m_score = 4                   THEN 'Lapsed high spenders'
            ELSE 'Lapsed / low value' END      AS rfm_segment,
       COUNT(*)                                AS customers,
       CAST(AVG(CAST(recency_days AS FLOAT)) AS DECIMAL(8, 1)) AS avg_recency_days,
       CAST(AVG(monetary) AS DECIMAL(10, 2))   AS avg_monetary,
       CAST(AVG(CAST(frequency AS FLOAT)) AS DECIMAL(5, 3))    AS avg_orders
FROM scored
GROUP BY CASE WHEN r_score = 4 AND m_score >= 3 THEN 'Recent high spenders'
              WHEN r_score >= 3                  THEN 'Recent customers'
              WHEN m_score = 4                   THEN 'Lapsed high spenders'
              ELSE 'Lapsed / low value' END
ORDER BY customers DESC;

-- Q26. Delivery delay buckets vs customer review score.
WITH d AS (
    SELECT avg_review_score, delay_days,
           CASE WHEN delay_days <= -8 THEN '1) Early by 8+ days'
                WHEN delay_days <  0  THEN '2) Early by 1-7 days'
                WHEN delay_days =  0  THEN '3) On estimated date'
                WHEN delay_days <= 3  THEN '4) Late 1-3 days'
                WHEN delay_days <= 7  THEN '5) Late 4-7 days'
                ELSE                       '6) Late 8+ days' END AS delay_bucket
    FROM dbo.vw_order_summary
    WHERE is_delivered = 1 AND delay_days IS NOT NULL AND avg_review_score IS NOT NULL
)
SELECT delay_bucket,
       COUNT(*)                                          AS reviewed_orders,
       CAST(AVG(avg_review_score) AS DECIMAL(4, 2))      AS avg_review_score,
       CAST(100.0 * SUM(CASE WHEN avg_review_score <= 2 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5, 2)) AS pct_low_scores_1_2
FROM d
GROUP BY delay_bucket
ORDER BY delay_bucket;

-- Q27. New vs repeat orders per month (an order is "repeat" if it is the customer's 2nd+ valid order).
WITH o AS (
    SELECT order_month, customer_unique_id, revenue,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts, order_id) AS order_seq
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
)
SELECT order_month,
       SUM(CASE WHEN order_seq = 1 THEN 1 ELSE 0 END)                     AS new_customer_orders,
       SUM(CASE WHEN order_seq > 1 THEN 1 ELSE 0 END)                     AS repeat_customer_orders,
       CAST(100.0 * SUM(CASE WHEN order_seq > 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5, 2)) AS repeat_order_pct,
       CAST(SUM(CASE WHEN order_seq > 1 THEN revenue ELSE 0 END) AS DECIMAL(14, 2)) AS repeat_revenue
FROM o
GROUP BY order_month
ORDER BY order_month;

-- Q28. Cohort retention: customers grouped by the month of their FIRST order; how many buy again N months later.
WITH o AS (
    SELECT customer_unique_id, order_month,
           MIN(order_month) OVER (PARTITION BY customer_unique_id) AS cohort_month
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
),
c AS (
    SELECT cohort_month,
           DATEDIFF(MONTH, cohort_month, order_month) AS months_since_first,
           COUNT(DISTINCT customer_unique_id)         AS active_customers
    FROM o
    GROUP BY cohort_month, DATEDIFF(MONTH, cohort_month, order_month)
)
SELECT c.cohort_month,
       c.months_since_first,
       c.active_customers,
       CAST(100.0 * c.active_customers / base.active_customers AS DECIMAL(6, 2)) AS retention_pct
FROM c
JOIN c AS base ON base.cohort_month = c.cohort_month AND base.months_since_first = 0
WHERE c.months_since_first BETWEEN 0 AND 6
ORDER BY c.cohort_month, c.months_since_first;

-- Q29. Categories that need improvement: enough volume, but weak reviews and/or high late rate.
--      Reviews are taken at ORDER level: one row per (category, order) to avoid multi-item double weighting.
WITH cat_orders AS (
    SELECT DISTINCT d.category, d.order_id
    FROM dbo.vw_item_detail d
    WHERE d.is_valid_order = 1
),
cat_stats AS (
    SELECT co.category,
           COUNT(*)                                              AS orders,
           AVG(s.avg_review_score)                               AS avg_review,
           AVG(CASE WHEN s.is_late IS NOT NULL THEN CAST(s.is_late AS FLOAT) END) AS late_rate
    FROM cat_orders co
    JOIN dbo.vw_order_summary s ON s.order_id = co.order_id
    GROUP BY co.category
    HAVING COUNT(*) >= 200            -- minimum volume so averages are meaningful (adjustable)
)
SELECT TOP (15)
       category,
       orders,
       CAST(avg_review AS DECIMAL(4, 2))       AS avg_review_score,
       CAST(100.0 * late_rate AS DECIMAL(5, 2)) AS late_pct,
       RANK() OVER (ORDER BY avg_review ASC)   AS worst_review_rank
FROM cat_stats
ORDER BY avg_review ASC;

-- Q30. Seller performance: revenue, units, late rate; HAVING keeps sellers with a meaningful number of orders.
SELECT TOP (15)
       d.seller_id,
       COUNT(DISTINCT d.order_id)                                      AS orders,
       CAST(SUM(d.price) AS DECIMAL(12, 2))                            AS revenue,
       CAST(100.0 * AVG(CASE WHEN d.is_late IS NOT NULL THEN CAST(d.is_late AS FLOAT) END) AS DECIMAL(5, 2)) AS late_pct
FROM dbo.vw_item_detail d
WHERE d.is_valid_order = 1
GROUP BY d.seller_id
HAVING COUNT(DISTINCT d.order_id) >= 30
ORDER BY revenue DESC;

-- Q31. Does review score differ between customers who later came back and those who did not?
--      (measured association only; it does not prove that good reviews CAUSE repeat purchases)
WITH o AS (
    SELECT customer_unique_id, avg_review_score,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchase_ts, order_id) AS seq,
           COUNT(*)     OVER (PARTITION BY customer_unique_id)                                AS total_orders
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
)
SELECT CASE WHEN total_orders > 1 THEN 'Came back (2+ orders)' ELSE 'One order only' END AS customer_type,
       COUNT(*)                                       AS customers,
       CAST(AVG(avg_review_score) AS DECIMAL(4, 3))   AS avg_first_order_review
FROM o
WHERE seq = 1 AND avg_review_score IS NOT NULL
GROUP BY CASE WHEN total_orders > 1 THEN 'Came back (2+ orders)' ELSE 'One order only' END;

-- Q32. Metric-consistency check: revenue computed three different ways must agree.
SELECT (SELECT SUM(revenue)  FROM dbo.vw_order_summary WHERE is_valid_order = 1) AS revenue_from_order_view,
       (SELECT SUM(price)    FROM dbo.vw_item_detail   WHERE is_valid_order = 1) AS revenue_from_item_view,
       (SELECT SUM(i.price)  FROM dbo.order_items i
         JOIN dbo.orders o ON o.order_id = i.order_id
        WHERE o.order_status NOT IN ('canceled', 'unavailable'))                  AS revenue_from_raw_tables;
GO
