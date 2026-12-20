/* =====================================================================
   03_data_cleaning.sql   (MySQL 8.0+)
   Purpose : (A) load the 9 raw CSVs into staging, (B) convert + load into
             typed tables, (C) data-quality validation queries V01 ... V14.

   BEFORE YOU RUN  (read all 4 points)
     1. Put the 9 original CSV files in ONE simple folder, e.g. C:\Olist\raw\
        Edit the path in Part A: find/replace  C:/Olist/raw/  with your folder
        (use FORWARD slashes, keep the trailing slash). MySQL does not allow a
        variable in LOAD DATA, so the path is written in each statement.
     2. LOCAL INFILE must be enabled on BOTH server and client:
          server (run once as root):   SET GLOBAL local_infile = 1;
          mysql command line:          mysql --local-infile=1 -u root -p
          MySQL Workbench: Edit Connection > Advanced > "Others" box, add
                           OPT_LOCAL_INFILE=1   (then reconnect)
        Error 3948 / 2068 = this setting is off.
     3. Alternative if LOAD DATA is blocked: Workbench > right-click a stg_ table
        > "Table Data Import Wizard" and import each CSV into the matching
        stg_ table. Then run Part B onwards.
     4. Workbench runs the script statement by statement; result tables appear
        in separate tabs. Stop and read the message if any statement errors.

   CLEANING PRINCIPLES (same as Python notebook 02_data_cleaning)
     * Raw files are never modified.
     * Empty text -> NULL. Missing values are NOT filled with guesses.
     * Numbers/dates use a safe pattern (REGEXP / STR_TO_DATE) that gives NULL
       when conversion fails; failures are counted in V02, not silently dropped.
     * Only EXACT duplicate rows are removed (reviews, geolocation).
   ===================================================================== */

USE olist_ecommerce;
SET SQL_SAFE_UPDATES = 0;   -- allow the small clean-up UPDATEs in Part A

/* =====================  PART A : LOAD STAGING  ===================== */
TRUNCATE TABLE stg_customers;
TRUNCATE TABLE stg_sellers;
TRUNCATE TABLE stg_product_category_translation;
TRUNCATE TABLE stg_products;
TRUNCATE TABLE stg_orders;
TRUNCATE TABLE stg_order_items;
TRUNCATE TABLE stg_order_payments;
TRUNCATE TABLE stg_order_reviews;
TRUNCATE TABLE stg_geolocation;

set global local_infile = 1;
show global variables like 'local_infile';

-- OPTIONALLY ENCLOSED BY '"' + ESCAPED BY '"' handles commas, doubled quotes and
-- line-breaks inside quoted review comments. utf8mb4 keeps Portuguese accents.
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_customers_dataset.csv'
INTO TABLE stg_customers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_sellers_dataset.csv'
INTO TABLE stg_sellers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/product_category_name_translation.csv'
INTO TABLE stg_product_category_translation CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_products_dataset.csv'
INTO TABLE stg_products CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_orders_dataset.csv'
INTO TABLE stg_orders CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_order_items_dataset.csv'
INTO TABLE stg_order_items CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_order_payments_dataset.csv'
INTO TABLE stg_order_payments CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_order_reviews_dataset.csv'
INTO TABLE stg_order_reviews CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'C:/Olist/raw/olist_geolocation_dataset.csv'
INTO TABLE stg_geolocation CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES;

-- If the CSV files use Windows line endings (\r\n), a stray \r sticks to the LAST column. Remove it.
UPDATE stg_customers SET customer_state = REPLACE(customer_state, '\r', '') WHERE customer_state LIKE '%\r%';
UPDATE stg_sellers SET seller_state = REPLACE(seller_state, '\r', '') WHERE seller_state LIKE '%\r%';
UPDATE stg_product_category_translation SET product_category_name_english = REPLACE(product_category_name_english, '\r', '') WHERE product_category_name_english LIKE '%\r%';
UPDATE stg_products SET product_width_cm = REPLACE(product_width_cm, '\r', '') WHERE product_width_cm LIKE '%\r%';
UPDATE stg_orders SET order_estimated_delivery_date = REPLACE(order_estimated_delivery_date, '\r', '') WHERE order_estimated_delivery_date LIKE '%\r%';
UPDATE stg_order_items SET freight_value = REPLACE(freight_value, '\r', '') WHERE freight_value LIKE '%\r%';
UPDATE stg_order_payments SET payment_value = REPLACE(payment_value, '\r', '') WHERE payment_value LIKE '%\r%';
UPDATE stg_order_reviews SET review_answer_timestamp = REPLACE(review_answer_timestamp, '\r', '') WHERE review_answer_timestamp LIKE '%\r%';
UPDATE stg_geolocation SET geolocation_state = REPLACE(geolocation_state, '\r', '') WHERE geolocation_state LIKE '%\r%';

SELECT 'PART A complete: staging loaded.' AS status;

/* =====================  PART B : STAGING -> TYPED TABLES  ===================== */
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE order_reviews;      -- TRUNCATE also resets AUTO_INCREMENT
TRUNCATE TABLE order_payments;
TRUNCATE TABLE order_items;
TRUNCATE TABLE orders;
TRUNCATE TABLE products;
TRUNCATE TABLE product_category_translation;
TRUNCATE TABLE sellers;
TRUNCATE TABLE customers;
TRUNCATE TABLE geolocation;
SET FOREIGN_KEY_CHECKS = 1;

-- Zip prefixes are 5-digit codes: keep as text and left-pad with zeros (LPAD).
INSERT INTO customers (customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
SELECT TRIM(customer_id),
       TRIM(customer_unique_id),
       LPAD(NULLIF(TRIM(customer_zip_code_prefix), ''), 5, '0'),
       LOWER(NULLIF(TRIM(customer_city), '')),
       UPPER(NULLIF(TRIM(customer_state), ''))
FROM stg_customers;

INSERT INTO sellers (seller_id, seller_zip_code_prefix, seller_city, seller_state)
SELECT TRIM(seller_id),
       LPAD(NULLIF(TRIM(seller_zip_code_prefix), ''), 5, '0'),
       LOWER(NULLIF(TRIM(seller_city), '')),
       UPPER(NULLIF(TRIM(seller_state), ''))
FROM stg_sellers;

INSERT INTO product_category_translation (product_category_name, product_category_name_english)
SELECT TRIM(product_category_name),
       NULLIF(TRIM(product_category_name_english), '')
FROM stg_product_category_translation
WHERE NULLIF(TRIM(product_category_name), '') IS NOT NULL;

INSERT INTO products (product_id, product_category_name, product_name_length, product_description_length,
                      product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm)
SELECT TRIM(product_id),
       NULLIF(TRIM(product_category_name), ''),
       CASE WHEN TRIM(product_name_lenght) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_name_lenght) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(product_description_lenght) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_description_lenght) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(product_photos_qty) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_photos_qty) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(product_weight_g) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_weight_g) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(product_length_cm) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_length_cm) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(product_height_cm) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_height_cm) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(product_width_cm) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(product_width_cm) AS DECIMAL(14,2)) AS SIGNED) END
FROM stg_products;

INSERT INTO orders (order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at,
                    order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date)
SELECT TRIM(order_id),
       TRIM(customer_id),
       LOWER(TRIM(order_status)),
       STR_TO_DATE(NULLIF(TRIM(order_purchase_timestamp), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_approved_at), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_delivered_carrier_date), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_delivered_customer_date), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_estimated_delivery_date), ''), '%Y-%m-%d %H:%i:%s')
FROM stg_orders;

INSERT INTO order_items (order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value)
SELECT TRIM(order_id),
       CASE WHEN TRIM(order_item_id) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(order_item_id) AS DECIMAL(14,2)) AS SIGNED) END,
       TRIM(product_id),
       TRIM(seller_id),
       STR_TO_DATE(NULLIF(TRIM(shipping_limit_date), ''), '%Y-%m-%d %H:%i:%s'),
       CASE WHEN TRIM(price) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(price) AS DECIMAL(12,2)) END,
       CASE WHEN TRIM(freight_value) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(freight_value) AS DECIMAL(12,2)) END
FROM stg_order_items;

INSERT INTO order_payments (order_id, payment_sequential, payment_type, payment_installments, payment_value)
SELECT TRIM(order_id),
       CASE WHEN TRIM(payment_sequential) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(payment_sequential) AS DECIMAL(14,2)) AS SIGNED) END,
       LOWER(TRIM(payment_type)),
       CASE WHEN TRIM(payment_installments) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(payment_installments) AS DECIMAL(14,2)) AS SIGNED) END,
       CASE WHEN TRIM(payment_value) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(payment_value) AS DECIMAL(12,2)) END
FROM stg_order_payments;

-- Reviews: only EXACT duplicate rows are collapsed (DISTINCT). Different reviews are kept.
INSERT INTO order_reviews (review_id, order_id, review_score, review_comment_title, review_comment_message,
                           review_creation_date, review_answer_timestamp)
SELECT DISTINCT
       TRIM(review_id),
       TRIM(order_id),
       CASE WHEN TRIM(review_score) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(review_score) AS DECIMAL(14,2)) AS SIGNED) END,
       NULLIF(TRIM(review_comment_title), ''),
       NULLIF(TRIM(review_comment_message), ''),
       STR_TO_DATE(NULLIF(TRIM(review_creation_date), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(review_answer_timestamp), ''), '%Y-%m-%d %H:%i:%s')
FROM stg_order_reviews;

-- Geolocation: exact duplicates are very common in the source; DISTINCT shrinks the table.
INSERT INTO geolocation (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state)
SELECT DISTINCT
       LPAD(TRIM(geolocation_zip_code_prefix), 5, '0'),
       CASE WHEN TRIM(geolocation_lat) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(geolocation_lat) AS DOUBLE) END,
       CASE WHEN TRIM(geolocation_lng) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(geolocation_lng) AS DOUBLE) END,
       LOWER(NULLIF(TRIM(geolocation_city), '')),
       UPPER(NULLIF(TRIM(geolocation_state), ''))
FROM stg_geolocation;

SELECT 'PART B complete: typed tables loaded.' AS status,
       'If an INSERT failed with a PK/FK/NOT NULL error, that IS a data-quality finding - inspect the keys with the V-queries.' AS note;

/* =====================  PART C : VALIDATION QUERIES  ===================== */

-- V01. Row counts: staging vs typed table. Differences must be explained
--      (reviews/geolocation lose only exact duplicates).
SELECT 'customers' AS tbl, (SELECT COUNT(*) FROM stg_customers) AS staging_rows, (SELECT COUNT(*) FROM customers) AS typed_rows
UNION ALL SELECT 'sellers',        (SELECT COUNT(*) FROM stg_sellers),        (SELECT COUNT(*) FROM sellers)
UNION ALL SELECT 'translation',    (SELECT COUNT(*) FROM stg_product_category_translation), (SELECT COUNT(*) FROM product_category_translation)
UNION ALL SELECT 'products',       (SELECT COUNT(*) FROM stg_products),       (SELECT COUNT(*) FROM products)
UNION ALL SELECT 'orders',         (SELECT COUNT(*) FROM stg_orders),         (SELECT COUNT(*) FROM orders)
UNION ALL SELECT 'order_items',    (SELECT COUNT(*) FROM stg_order_items),    (SELECT COUNT(*) FROM order_items)
UNION ALL SELECT 'order_payments', (SELECT COUNT(*) FROM stg_order_payments), (SELECT COUNT(*) FROM order_payments)
UNION ALL SELECT 'order_reviews',  (SELECT COUNT(*) FROM stg_order_reviews),  (SELECT COUNT(*) FROM order_reviews)
UNION ALL SELECT 'geolocation',    (SELECT COUNT(*) FROM stg_geolocation),    (SELECT COUNT(*) FROM geolocation);

-- V02. Values present in staging that became NULL after conversion (= failed conversions). Expect 0.
SELECT 'orders.order_purchase_timestamp' AS column_checked, COUNT(*) AS failed_conversions
FROM stg_orders WHERE NULLIF(TRIM(order_purchase_timestamp), '') IS NOT NULL
  AND STR_TO_DATE(NULLIF(TRIM(order_purchase_timestamp), ''), '%Y-%m-%d %H:%i:%s') IS NULL
UNION ALL
SELECT 'order_items.price', COUNT(*) FROM stg_order_items
WHERE NULLIF(TRIM(price), '') IS NOT NULL AND (CASE WHEN TRIM(price) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(price) AS DECIMAL(12,2)) END) IS NULL
UNION ALL
SELECT 'order_payments.payment_value', COUNT(*) FROM stg_order_payments
WHERE NULLIF(TRIM(payment_value), '') IS NOT NULL AND (CASE WHEN TRIM(payment_value) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(TRIM(payment_value) AS DECIMAL(12,2)) END) IS NULL
UNION ALL
SELECT 'order_reviews.review_score', COUNT(*) FROM stg_order_reviews
WHERE NULLIF(TRIM(review_score), '') IS NOT NULL AND (CASE WHEN TRIM(review_score) REGEXP '^-?[0-9]+([.][0-9]+)?$' THEN CAST(CAST(TRIM(review_score) AS DECIMAL(14,2)) AS SIGNED) END) IS NULL;

-- V03. Missing values per important column (NULL is only a problem when the business meaning says so).
SELECT 'products.product_category_name' AS column_checked, COUNT(*) AS null_rows FROM products WHERE product_category_name IS NULL
UNION ALL SELECT 'products.product_weight_g', COUNT(*) FROM products WHERE product_weight_g IS NULL
UNION ALL SELECT 'orders.order_approved_at', COUNT(*) FROM orders WHERE order_approved_at IS NULL
UNION ALL SELECT 'orders.order_delivered_carrier_date', COUNT(*) FROM orders WHERE order_delivered_carrier_date IS NULL
UNION ALL SELECT 'orders.order_delivered_customer_date', COUNT(*) FROM orders WHERE order_delivered_customer_date IS NULL
UNION ALL SELECT 'order_reviews.review_comment_message', COUNT(*) FROM order_reviews WHERE review_comment_message IS NULL;

-- V04. Missing delivery date by order status: explains WHY dates are NULL (not yet delivered, cancelled...).
SELECT order_status,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS no_customer_delivery_date
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- V05. Delivered orders with NO delivery date (a real inconsistency to report, not to "fix" silently).
SELECT COUNT(*) AS delivered_without_delivery_date
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- V06. Impossible date order: delivered before it was purchased.
SELECT COUNT(*) AS delivered_before_purchase
FROM orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- V07. Orphan checks (expect 0). FK constraints already block most, so these double-check.
SELECT 'order_items without order' AS check_name, COUNT(*) AS violations FROM order_items i LEFT JOIN orders o ON o.order_id = i.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'payments without order', COUNT(*) FROM order_payments p LEFT JOIN orders o ON o.order_id = p.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'reviews without order',  COUNT(*) FROM order_reviews r LEFT JOIN orders o ON o.order_id = r.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'orders without customer', COUNT(*) FROM orders o LEFT JOIN customers c ON c.customer_id = o.customer_id WHERE c.customer_id IS NULL;

-- V08. Orders that have NO items / NO payment / NO review (legitimate gaps; they affect KPI definitions).
SELECT 'orders without items' AS gap, COUNT(*) AS orders FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.order_id)
UNION ALL SELECT 'orders without payments', COUNT(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_payments p WHERE p.order_id = o.order_id)
UNION ALL SELECT 'orders without reviews',  COUNT(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_reviews r WHERE r.order_id = o.order_id);

-- V09. Product categories present in products but NOT in the translation table.
SELECT p.product_category_name, COUNT(*) AS products
FROM products p
LEFT JOIN product_category_translation t ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL AND t.product_category_name IS NULL
GROUP BY p.product_category_name;

-- V10. Orders with more than one review (why reviews must be aggregated to order level before joining).
SELECT review_count, COUNT(*) AS orders
FROM (SELECT order_id, COUNT(*) AS review_count FROM order_reviews GROUP BY order_id) x
GROUP BY review_count
ORDER BY review_count;

-- V11. review_id values appearing on more than one row (justifies the surrogate key).
SELECT COUNT(*) AS review_ids_used_more_than_once
FROM (SELECT review_id FROM order_reviews GROUP BY review_id HAVING COUNT(*) > 1) x;

-- V12. Do payments reconcile to items + freight? (grouped by size of difference)
WITH i AS (SELECT order_id, SUM(price + freight_value) AS item_total FROM order_items GROUP BY order_id),
     p AS (SELECT order_id, SUM(payment_value) AS paid FROM order_payments GROUP BY order_id),
     r AS (SELECT CASE WHEN ABS(i.item_total - p.paid) <= 0.01 THEN 'match (<= 0.01)'
                       WHEN ABS(i.item_total - p.paid) <= 1    THEN 'small diff (<= 1)'
                       ELSE 'larger diff (> 1)' END AS reconciliation
           FROM i JOIN p ON p.order_id = i.order_id)
SELECT reconciliation, COUNT(*) AS orders
FROM r
GROUP BY reconciliation;

-- V13. Payment anomalies: zero-value payments, zero installments, 'not_defined' type.
SELECT SUM(CASE WHEN payment_value = 0 THEN 1 ELSE 0 END)            AS zero_value_payments,
       SUM(CASE WHEN payment_installments = 0 THEN 1 ELSE 0 END)     AS zero_installments,
       SUM(CASE WHEN payment_type = 'not_defined' THEN 1 ELSE 0 END) AS not_defined_type
FROM order_payments;

-- V14. Date range covered by the data (needed to judge partial years/months in trend analysis).
SELECT MIN(order_purchase_timestamp) AS first_purchase, MAX(order_purchase_timestamp) AS last_purchase FROM orders;
