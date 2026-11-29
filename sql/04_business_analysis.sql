/* =====================================================================
   04_business_analysis.sql      (Q01 - Q20)
   Purpose : Core business queries. Run 03_data_cleaning.sql first.

   -----------------------------------------------------------------
   METRIC DEFINITIONS (identical in Python notebooks, Excel and Power BI)
   -----------------------------------------------------------------
   Valid order      : order_status NOT IN ('canceled','unavailable')
                      AND the order has at least one row in order_items.
                      (flag: is_valid_order = 1)
   Revenue          : SUM(order_items.price) over valid orders.
                      Freight is reported separately (Revenue + Freight = GMV).
   Orders (KPI)     : COUNT of valid orders.
   AOV              : Revenue / Orders (valid orders).
   Customers        : DISTINCT customer_unique_id among valid orders.
   Repeat customer  : customer_unique_id with 2+ valid orders.
   Delivered order  : order_status = 'delivered' AND delivered date is not NULL.
   Late order       : delivered order whose delivered DATE > estimated DATE.
   Delivery days    : (delivered_customer - purchase) in days (fractional).
   Delay days       : delivered DATE - estimated DATE, in whole days (>0 = late).
   Review score     : each order's reviews are averaged FIRST (1 row per order),
                      then averaged across orders. Avoids multi-review fan-out.

   -----------------------------------------------------------------
   WHY THE VIEWS BELOW MATTER (duplicate-counting protection)
   -----------------------------------------------------------------
   order_items, order_payments and order_reviews are all ONE-TO-MANY from
   orders. Joining them side-by-side multiplies rows (an order with 3 items
   and 2 payments becomes 6 rows) and inflates SUMs. So each child table is
   first aggregated to ONE ROW PER ORDER in its own view, and only then
   joined. Item-level analysis (products/categories) uses vw_item_detail,
   which has one row per order item and never joins payments/reviews rows.
   ===================================================================== */

USE OlistEcommerce;
GO

/* ---------- Analytical views ---------- */

CREATE OR ALTER VIEW dbo.vw_order_items_agg AS
SELECT order_id,
       COUNT(*)           AS items_count,
       SUM(price)         AS revenue,
       SUM(freight_value) AS freight
FROM dbo.order_items
GROUP BY order_id;
GO

CREATE OR ALTER VIEW dbo.vw_order_payments_agg AS
WITH ranked AS (
    SELECT order_id, payment_type, payment_installments, payment_value, payment_sequential,
           ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY payment_value DESC, payment_sequential) AS rn
    FROM dbo.order_payments
)
SELECT p.order_id,
       SUM(p.payment_value)                                   AS total_payment,
       MAX(p.payment_installments)                            AS max_installments,
       COUNT(*)                                               AS payment_count,
       MAX(CASE WHEN r.rn = 1 THEN r.payment_type END)        AS primary_payment_type  -- type of the largest payment
FROM dbo.order_payments p
JOIN ranked r ON r.order_id = p.order_id AND r.payment_sequential = p.payment_sequential
GROUP BY p.order_id;
GO

CREATE OR ALTER VIEW dbo.vw_order_reviews_agg AS
SELECT order_id,
       AVG(CAST(review_score AS FLOAT)) AS avg_review_score,
       COUNT(*)                         AS review_count
FROM dbo.order_reviews
GROUP BY order_id;
GO

-- ONE ROW PER ORDER. Safe base for every order-level KPI.
CREATE OR ALTER VIEW dbo.vw_order_summary AS
SELECT o.order_id,
       o.customer_id,
       c.customer_unique_id,
       c.customer_state,
       c.customer_city,
       o.order_status,
       o.order_purchase_timestamp                                   AS purchase_ts,
       CAST(o.order_purchase_timestamp AS DATE)                     AS purchase_date,
       DATEFROMPARTS(YEAR(o.order_purchase_timestamp), MONTH(o.order_purchase_timestamp), 1) AS order_month,
       YEAR(o.order_purchase_timestamp)                             AS order_year,
       o.order_delivered_customer_date                              AS delivered_ts,
       o.order_estimated_delivery_date                              AS estimated_ts,
       COALESCE(ia.items_count, 0)                                  AS items_count,
       COALESCE(ia.revenue, 0)                                      AS revenue,
       COALESCE(ia.freight, 0)                                      AS freight,
       pa.total_payment,
       pa.max_installments,
       pa.primary_payment_type,
       ra.avg_review_score,
       CASE WHEN o.order_status NOT IN ('canceled', 'unavailable')
             AND COALESCE(ia.items_count, 0) > 0 THEN 1 ELSE 0 END  AS is_valid_order,
       CASE WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL THEN 1 ELSE 0 END AS is_delivered,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN DATEDIFF(SECOND, o.order_purchase_timestamp, o.order_delivered_customer_date) / 86400.0 END AS delivery_days,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
             AND o.order_estimated_delivery_date IS NOT NULL
            THEN DATEDIFF(DAY, o.order_estimated_delivery_date, o.order_delivered_customer_date) END AS delay_days,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
             AND o.order_estimated_delivery_date IS NOT NULL
            THEN CASE WHEN CAST(o.order_delivered_customer_date AS DATE) > CAST(o.order_estimated_delivery_date AS DATE)
                      THEN 1 ELSE 0 END END                          AS is_late
FROM dbo.orders o
JOIN dbo.customers c                     ON c.customer_id = o.customer_id
LEFT JOIN dbo.vw_order_items_agg ia      ON ia.order_id   = o.order_id
LEFT JOIN dbo.vw_order_payments_agg pa   ON pa.order_id   = o.order_id
LEFT JOIN dbo.vw_order_reviews_agg ra    ON ra.order_id   = o.order_id;
GO

-- ONE ROW PER ORDER ITEM (for product / category / seller analysis).
CREATE OR ALTER VIEW dbo.vw_item_detail AS
SELECT i.order_id,
       i.order_item_id,
       i.product_id,
       i.seller_id,
       i.price,
       i.freight_value,
       s.order_month,
       s.order_year,
       s.customer_unique_id,
       s.customer_state,
       s.is_valid_order,
       s.is_late,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
FROM dbo.order_items i
JOIN dbo.vw_order_summary s                ON s.order_id = i.order_id      -- many items -> 1 order row: safe
JOIN dbo.products p                        ON p.product_id = i.product_id  -- 1:1
LEFT JOIN dbo.product_category_translation t ON t.product_category_name = p.product_category_name; -- 1:1
GO

/* =====================  Q01 - Q20  ===================== */

-- Q01. Total orders: all statuses vs valid orders (KPI definition).
SELECT COUNT(*)                                       AS total_orders_all_statuses,
       SUM(is_valid_order)                            AS valid_orders_kpi,
       COUNT(*) - SUM(is_valid_order)                 AS excluded_orders
FROM dbo.vw_order_summary;

-- Q02. Total customers: real people (customer_unique_id) vs per-order ids (customer_id).
SELECT COUNT(DISTINCT customer_id)                                              AS customer_ids_all_orders,
       COUNT(DISTINCT customer_unique_id)                                       AS unique_customers_all_orders,
       COUNT(DISTINCT CASE WHEN is_valid_order = 1 THEN customer_unique_id END) AS unique_customers_valid_orders_kpi
FROM dbo.vw_order_summary;

-- Q03. Total revenue (item price), freight and GMV for valid orders.
SELECT CAST(SUM(revenue) AS DECIMAL(14, 2))             AS total_revenue,
       CAST(SUM(freight) AS DECIMAL(14, 2))             AS total_freight,
       CAST(SUM(revenue + freight) AS DECIMAL(14, 2))   AS gmv_incl_freight
FROM dbo.vw_order_summary
WHERE is_valid_order = 1;

-- Q04. Average order value (AOV) = revenue / valid orders.
SELECT CAST(SUM(revenue) / COUNT(*) AS DECIMAL(10, 2)) AS avg_order_value,
       CAST(AVG(revenue + freight) AS DECIMAL(10, 2))  AS avg_order_value_incl_freight,
       CAST(AVG(CAST(items_count AS FLOAT)) AS DECIMAL(10, 2)) AS avg_items_per_order
FROM dbo.vw_order_summary
WHERE is_valid_order = 1;

-- Q05. Monthly sales trend.
SELECT order_month,
       COUNT(*)                                                AS orders,
       CAST(SUM(revenue) AS DECIMAL(14, 2))                    AS revenue,
       CAST(SUM(revenue) / COUNT(*) AS DECIMAL(10, 2))         AS aov
FROM dbo.vw_order_summary
WHERE is_valid_order = 1
GROUP BY order_month
ORDER BY order_month;

-- Q06. Yearly sales trend. (The first and last year in the data may be PARTIAL years: see V14.)
SELECT order_year,
       COUNT(*)                                        AS orders,
       CAST(SUM(revenue) AS DECIMAL(14, 2))            AS revenue,
       COUNT(DISTINCT order_month)                     AS months_with_sales,
       CAST(SUM(revenue) / COUNT(*) AS DECIMAL(10, 2)) AS aov
FROM dbo.vw_order_summary
WHERE is_valid_order = 1
GROUP BY order_year
ORDER BY order_year;

-- Q07. Top 10 products by revenue (with units and distinct orders).
SELECT TOP (10)
       product_id,
       MAX(category)                          AS category,
       COUNT(*)                               AS units_sold,
       COUNT(DISTINCT order_id)               AS orders,
       CAST(SUM(price) AS DECIMAL(12, 2))     AS revenue,
       CAST(AVG(price) AS DECIMAL(10, 2))     AS avg_price
FROM dbo.vw_item_detail
WHERE is_valid_order = 1
GROUP BY product_id
ORDER BY revenue DESC;

-- Q08. Top 10 categories by revenue.
SELECT TOP (10)
       category,
       COUNT(*)                               AS units_sold,
       COUNT(DISTINCT order_id)               AS orders,
       CAST(SUM(price) AS DECIMAL(12, 2))     AS revenue,
       CAST(AVG(price) AS DECIMAL(10, 2))     AS avg_price
FROM dbo.vw_item_detail
WHERE is_valid_order = 1
GROUP BY category
ORDER BY revenue DESC;

-- Q09. Top 10 customers (real people) by total spend.
SELECT TOP (10)
       customer_unique_id,
       COUNT(*)                               AS orders,
       CAST(SUM(revenue) AS DECIMAL(12, 2))   AS total_spent,
       MIN(purchase_date)                     AS first_order,
       MAX(purchase_date)                     AS last_order
FROM dbo.vw_order_summary
WHERE is_valid_order = 1
GROUP BY customer_unique_id
ORDER BY total_spent DESC;

-- Q10. Repeat customer analysis: headline % and the distribution of orders per customer.
WITH cust AS (
    SELECT customer_unique_id, COUNT(*) AS orders
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
    GROUP BY customer_unique_id
)
SELECT COUNT(*)                                                      AS customers,
       SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END)                   AS repeat_customers,
       CAST(100.0 * SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5, 2)) AS repeat_customer_pct
FROM cust;

WITH cust AS (
    SELECT customer_unique_id, COUNT(*) AS orders
    FROM dbo.vw_order_summary
    WHERE is_valid_order = 1
    GROUP BY customer_unique_id
)
SELECT orders AS orders_per_customer, COUNT(*) AS customers
FROM cust
GROUP BY orders
ORDER BY orders;

-- Q11. State-wise sales (customer state): orders, revenue, share of revenue.
SELECT customer_state,
       COUNT(*)                                                               AS orders,
       CAST(SUM(revenue) AS DECIMAL(14, 2))                                   AS revenue,
       CAST(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER () AS DECIMAL(5, 2)) AS revenue_share_pct,
       CAST(SUM(revenue) / COUNT(*) AS DECIMAL(10, 2))                        AS aov
FROM dbo.vw_order_summary
WHERE is_valid_order = 1
GROUP BY customer_state
ORDER BY revenue DESC;

-- Q12. City-wise sales: top 15 cities. COLLATE ..._CI_AI merges accent/case variants of the same city.
SELECT TOP (15)
       customer_city COLLATE Latin1_General_100_CI_AI AS city,
       MAX(customer_state)                            AS state,
       COUNT(*)                                       AS orders,
       CAST(SUM(revenue) AS DECIMAL(14, 2))           AS revenue
FROM dbo.vw_order_summary
WHERE is_valid_order = 1
GROUP BY customer_city COLLATE Latin1_General_100_CI_AI
ORDER BY revenue DESC;

-- Q13. Payment method analysis. Payments table is the source (one order can use several methods),
--      so we count DISTINCT orders per method and sum payment_value.
SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)                        AS orders_using_method,
       COUNT(*)                                          AS payment_rows,
       CAST(SUM(p.payment_value) AS DECIMAL(14, 2))      AS payment_value_total,
       CAST(100.0 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER () AS DECIMAL(5, 2)) AS value_share_pct,
       CAST(AVG(p.payment_value) AS DECIMAL(10, 2))      AS avg_payment_value
FROM dbo.order_payments p
JOIN dbo.vw_order_summary s ON s.order_id = p.order_id AND s.is_valid_order = 1
GROUP BY p.payment_type
ORDER BY payment_value_total DESC;

-- Q14. Installment analysis (credit card is the only method that normally has installments > 1).
SELECT p.payment_installments,
       COUNT(*)                                       AS payments,
       CAST(AVG(p.payment_value) AS DECIMAL(10, 2))   AS avg_payment_value,
       CAST(SUM(p.payment_value) AS DECIMAL(14, 2))   AS payment_value_total
FROM dbo.order_payments p
JOIN dbo.vw_order_summary s ON s.order_id = p.order_id AND s.is_valid_order = 1
WHERE p.payment_type = 'credit_card'
GROUP BY p.payment_installments
ORDER BY p.payment_installments;

-- Q15. Order status analysis (all statuses).
SELECT order_status,
       COUNT(*)                                                   AS orders,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(6, 3)) AS pct_of_orders
FROM dbo.vw_order_summary
GROUP BY order_status
ORDER BY orders DESC;

-- Q16. Cancelled orders: count, share of all orders, value of items on them, by month.
SELECT order_month,
       COUNT(*)                                                    AS all_orders,
       SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END)  AS canceled_orders,
       CAST(100.0 * SUM(CASE WHEN order_status = 'canceled' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5, 2)) AS canceled_pct,
       CAST(SUM(CASE WHEN order_status = 'canceled' THEN revenue ELSE 0 END) AS DECIMAL(14, 2)) AS canceled_item_value
FROM dbo.vw_order_summary
GROUP BY order_month
ORDER BY order_month;

-- Q17. Delivery performance summary (delivered orders only).
SELECT COUNT(*)                                               AS delivered_orders,
       CAST(AVG(delivery_days) AS DECIMAL(6, 2))              AS avg_delivery_days,
       CAST(MIN(delivery_days) AS DECIMAL(6, 2))              AS min_delivery_days,
       CAST(MAX(delivery_days) AS DECIMAL(7, 2))              AS max_delivery_days,
       SUM(CASE WHEN is_late = 1 THEN 1 ELSE 0 END)          AS late_orders,
       SUM(CASE WHEN is_late = 0 THEN 1 ELSE 0 END)          AS on_time_orders
FROM dbo.vw_order_summary
WHERE is_delivered = 1 AND is_late IS NOT NULL;

-- Q18. Late delivery percentage, overall and by state.
SELECT CAST(100.0 * SUM(CAST(is_late AS INT)) / COUNT(*) AS DECIMAL(5, 2)) AS late_delivery_pct
FROM dbo.vw_order_summary
WHERE is_delivered = 1 AND is_late IS NOT NULL;

SELECT customer_state,
       COUNT(*)                                                                  AS delivered_orders,
       CAST(100.0 * SUM(CAST(is_late AS INT)) / COUNT(*) AS DECIMAL(5, 2))       AS late_pct,
       CAST(AVG(delivery_days) AS DECIMAL(6, 2))                                 AS avg_delivery_days
FROM dbo.vw_order_summary
WHERE is_delivered = 1 AND is_late IS NOT NULL
GROUP BY customer_state
HAVING COUNT(*) >= 100               -- ignore states with too few orders for a stable percentage
ORDER BY late_pct DESC;

-- Q19. Average delivery time: by year-month of purchase, and promised vs actual.
SELECT order_month,
       COUNT(*)                                                          AS delivered_orders,
       CAST(AVG(delivery_days) AS DECIMAL(6, 2))                         AS avg_delivery_days,
       CAST(AVG(DATEDIFF(SECOND, purchase_ts, estimated_ts) / 86400.0) AS DECIMAL(6, 2)) AS avg_promised_days
FROM dbo.vw_order_summary
WHERE is_delivered = 1 AND estimated_ts IS NOT NULL
GROUP BY order_month
ORDER BY order_month;

-- Q20. Customer review analysis: score distribution (order-level average, rounded to a whole star).
SELECT ROUND(avg_review_score, 0)                                              AS score_rounded,
       COUNT(*)                                                                AS orders,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5, 2))         AS pct_of_reviewed_orders
FROM dbo.vw_order_summary
WHERE is_valid_order = 1 AND avg_review_score IS NOT NULL
GROUP BY ROUND(avg_review_score, 0)
ORDER BY score_rounded;

SELECT CAST(AVG(avg_review_score) AS DECIMAL(4, 3)) AS avg_review_score_kpi,
       COUNT(*)                                     AS reviewed_orders
FROM dbo.vw_order_summary
WHERE is_valid_order = 1 AND avg_review_score IS NOT NULL;
GO
