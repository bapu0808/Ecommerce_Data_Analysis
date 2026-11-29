/* =====================================================================
   03_data_cleaning.sql
   Purpose : (A) bulk-load the 9 raw CSVs into staging,
             (B) convert + load into typed dbo tables,
             (C) run data-quality validation queries (V01 ... V14).

   BEFORE YOU RUN
     1. Put the 9 original CSV files in ONE folder that the SQL Server
        service account can read (e.g. C:\Olist\raw\).
        Local SQL Server cannot read from your Downloads/OneDrive folder
        unless permissions allow it - copy the files to a simple path.
     2. Edit @DataPath below (keep the trailing backslash).
     Alternative if BULK INSERT is blocked: SSMS > right-click database >
     Tasks > Import Flat File..., and import each CSV into the matching
     stg.<table>. Everything from PART B onwards is unchanged.

   CLEANING PRINCIPLES (match the Python notebook 02_data_cleaning)
     * Raw files are never modified.
     * Empty text -> NULL (NULLIF/LTRIM/RTRIM). Missing values are NOT filled
       with guesses: e.g. no delivery date on a not-yet-delivered order is a
       legitimate NULL, and a product without a category stays NULL.
     * Dates/numbers use TRY_CONVERT. Rows that fail conversion are reported
       (V02) rather than silently dropped.
     * Only EXACT duplicate rows are removed (reviews, geolocation).
   ===================================================================== */

USE OlistEcommerce;
GO
SET NOCOUNT ON;
GO

/* =====================  PART A : LOAD STAGING  ===================== */
DECLARE @DataPath NVARCHAR(400) = N'C:\Olist\raw\';   -- <<< EDIT ME
DECLARE @sql      NVARCHAR(MAX);

TRUNCATE TABLE stg.customers;
TRUNCATE TABLE stg.sellers;
TRUNCATE TABLE stg.product_category_translation;
TRUNCATE TABLE stg.products;
TRUNCATE TABLE stg.orders;
TRUNCATE TABLE stg.order_items;
TRUNCATE TABLE stg.order_payments;
TRUNCATE TABLE stg.order_reviews;
TRUNCATE TABLE stg.geolocation;

-- FORMAT='CSV' + FIELDQUOTE handles commas and line-breaks inside quoted review comments.
-- CODEPAGE 65001 = UTF-8 (Portuguese accents).
SET @sql = N'BULK INSERT stg.customers FROM ''' + @DataPath + N'olist_customers_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.sellers FROM ''' + @DataPath + N'olist_sellers_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.product_category_translation FROM ''' + @DataPath + N'product_category_name_translation.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.products FROM ''' + @DataPath + N'olist_products_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.orders FROM ''' + @DataPath + N'olist_orders_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.order_items FROM ''' + @DataPath + N'olist_order_items_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.order_payments FROM ''' + @DataPath + N'olist_order_payments_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.order_reviews FROM ''' + @DataPath + N'olist_order_reviews_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;
SET @sql = N'BULK INSERT stg.geolocation FROM ''' + @DataPath + N'olist_geolocation_dataset.csv'' WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDQUOTE=''"'', CODEPAGE=''65001'', TABLOCK);';
EXEC sys.sp_executesql @sql;

PRINT 'PART A complete: staging loaded.';
GO

/* =====================  PART B : STAGING -> TYPED TABLES  ===================== */
-- Clear typed tables (children first) so the script can be re-run.
DELETE FROM dbo.order_reviews;
DELETE FROM dbo.order_payments;
DELETE FROM dbo.order_items;
DELETE FROM dbo.orders;
DELETE FROM dbo.products;
DELETE FROM dbo.product_category_translation;
DELETE FROM dbo.sellers;
DELETE FROM dbo.customers;
DELETE FROM dbo.geolocation;
DBCC CHECKIDENT ('dbo.order_reviews', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.geolocation',   RESEED, 0) WITH NO_INFOMSGS;
GO

-- Zip prefixes are 5-digit codes. Keep them as text and left-pad with zeros.
INSERT INTO dbo.customers (customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
SELECT LTRIM(RTRIM(customer_id)),
       LTRIM(RTRIM(customer_unique_id)),
       RIGHT('00000' + NULLIF(LTRIM(RTRIM(customer_zip_code_prefix)), ''), 5),
       LOWER(NULLIF(LTRIM(RTRIM(customer_city)), '')),
       UPPER(NULLIF(LTRIM(RTRIM(customer_state)), ''))
FROM stg.customers;

INSERT INTO dbo.sellers (seller_id, seller_zip_code_prefix, seller_city, seller_state)
SELECT LTRIM(RTRIM(seller_id)),
       RIGHT('00000' + NULLIF(LTRIM(RTRIM(seller_zip_code_prefix)), ''), 5),
       LOWER(NULLIF(LTRIM(RTRIM(seller_city)), '')),
       UPPER(NULLIF(LTRIM(RTRIM(seller_state)), ''))
FROM stg.sellers;

INSERT INTO dbo.product_category_translation (product_category_name, product_category_name_english)
SELECT LTRIM(RTRIM(product_category_name)),
       NULLIF(LTRIM(RTRIM(product_category_name_english)), '')
FROM stg.product_category_translation
WHERE NULLIF(LTRIM(RTRIM(product_category_name)), '') IS NOT NULL;

INSERT INTO dbo.products (product_id, product_category_name, product_name_length, product_description_length,
                          product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm)
SELECT LTRIM(RTRIM(product_id)),
       NULLIF(LTRIM(RTRIM(product_category_name)), ''),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_name_lenght)), ''))),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_description_lenght)), ''))),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_photos_qty)), ''))),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_weight_g)), ''))),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_length_cm)), ''))),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_height_cm)), ''))),
       TRY_CONVERT(INT, TRY_CONVERT(FLOAT, NULLIF(LTRIM(RTRIM(product_width_cm)), '')))
FROM stg.products;

INSERT INTO dbo.orders (order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at,
                        order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date)
SELECT LTRIM(RTRIM(order_id)),
       LTRIM(RTRIM(customer_id)),
       LOWER(LTRIM(RTRIM(order_status))),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(order_purchase_timestamp)), '')),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(order_approved_at)), '')),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(order_delivered_carrier_date)), '')),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(order_delivered_customer_date)), '')),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(order_estimated_delivery_date)), ''))
FROM stg.orders;

INSERT INTO dbo.order_items (order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value)
SELECT LTRIM(RTRIM(order_id)),
       TRY_CONVERT(INT, order_item_id),
       LTRIM(RTRIM(product_id)),
       LTRIM(RTRIM(seller_id)),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(shipping_limit_date)), '')),
       TRY_CONVERT(DECIMAL(10, 2), price),
       TRY_CONVERT(DECIMAL(10, 2), freight_value)
FROM stg.order_items;

INSERT INTO dbo.order_payments (order_id, payment_sequential, payment_type, payment_installments, payment_value)
SELECT LTRIM(RTRIM(order_id)),
       TRY_CONVERT(INT, payment_sequential),
       LOWER(LTRIM(RTRIM(payment_type))),
       TRY_CONVERT(INT, payment_installments),
       TRY_CONVERT(DECIMAL(10, 2), payment_value)
FROM stg.order_payments;

-- Reviews: only EXACT duplicate rows are collapsed (DISTINCT). Different reviews are kept.
INSERT INTO dbo.order_reviews (review_id, order_id, review_score, review_comment_title, review_comment_message,
                               review_creation_date, review_answer_timestamp)
SELECT DISTINCT
       LTRIM(RTRIM(review_id)),
       LTRIM(RTRIM(order_id)),
       TRY_CONVERT(TINYINT, review_score),
       NULLIF(LTRIM(RTRIM(review_comment_title)), ''),
       NULLIF(LTRIM(RTRIM(review_comment_message)), ''),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(review_creation_date)), '')),
       TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(review_answer_timestamp)), ''))
FROM stg.order_reviews;

-- Geolocation: exact duplicates are very common in the source; DISTINCT shrinks the table.
INSERT INTO dbo.geolocation (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state)
SELECT DISTINCT
       RIGHT('00000' + LTRIM(RTRIM(geolocation_zip_code_prefix)), 5),
       TRY_CONVERT(FLOAT, geolocation_lat),
       TRY_CONVERT(FLOAT, geolocation_lng),
       LOWER(NULLIF(LTRIM(RTRIM(geolocation_city)), '')),
       UPPER(NULLIF(LTRIM(RTRIM(geolocation_state)), ''))
FROM stg.geolocation;
GO

PRINT 'PART B complete: typed tables loaded. If an INSERT failed with a PK/FK error,';
PRINT 'that IS a data-quality finding - inspect the offending keys with the V-queries below.';
GO

/* =====================  PART C : VALIDATION QUERIES  ===================== */

-- V01. Row counts: staging vs typed table. Differences must be explained
--      (reviews/geolocation lose only exact duplicates).
SELECT 'customers' AS tbl, (SELECT COUNT(*) FROM stg.customers) AS staging_rows, (SELECT COUNT(*) FROM dbo.customers) AS typed_rows
UNION ALL SELECT 'sellers',        (SELECT COUNT(*) FROM stg.sellers),        (SELECT COUNT(*) FROM dbo.sellers)
UNION ALL SELECT 'translation',    (SELECT COUNT(*) FROM stg.product_category_translation), (SELECT COUNT(*) FROM dbo.product_category_translation)
UNION ALL SELECT 'products',       (SELECT COUNT(*) FROM stg.products),       (SELECT COUNT(*) FROM dbo.products)
UNION ALL SELECT 'orders',         (SELECT COUNT(*) FROM stg.orders),         (SELECT COUNT(*) FROM dbo.orders)
UNION ALL SELECT 'order_items',    (SELECT COUNT(*) FROM stg.order_items),    (SELECT COUNT(*) FROM dbo.order_items)
UNION ALL SELECT 'order_payments', (SELECT COUNT(*) FROM stg.order_payments), (SELECT COUNT(*) FROM dbo.order_payments)
UNION ALL SELECT 'order_reviews',  (SELECT COUNT(*) FROM stg.order_reviews),  (SELECT COUNT(*) FROM dbo.order_reviews)
UNION ALL SELECT 'geolocation',    (SELECT COUNT(*) FROM stg.geolocation),    (SELECT COUNT(*) FROM dbo.geolocation);

-- V02. Values that were present in staging but became NULL after conversion (= failed conversions).
SELECT 'orders.order_purchase_timestamp' AS column_checked, COUNT(*) AS failed_conversions
FROM stg.orders WHERE NULLIF(LTRIM(RTRIM(order_purchase_timestamp)), '') IS NOT NULL
  AND TRY_CONVERT(DATETIME2(0), order_purchase_timestamp) IS NULL
UNION ALL
SELECT 'order_items.price', COUNT(*) FROM stg.order_items
WHERE NULLIF(LTRIM(RTRIM(price)), '') IS NOT NULL AND TRY_CONVERT(DECIMAL(10,2), price) IS NULL
UNION ALL
SELECT 'order_payments.payment_value', COUNT(*) FROM stg.order_payments
WHERE NULLIF(LTRIM(RTRIM(payment_value)), '') IS NOT NULL AND TRY_CONVERT(DECIMAL(10,2), payment_value) IS NULL
UNION ALL
SELECT 'order_reviews.review_score', COUNT(*) FROM stg.order_reviews
WHERE NULLIF(LTRIM(RTRIM(review_score)), '') IS NOT NULL AND TRY_CONVERT(TINYINT, review_score) IS NULL;

-- V03. Missing values per important column (NULL is only a problem when the business meaning says so).
SELECT 'products.product_category_name' AS column_checked, COUNT(*) AS null_rows FROM dbo.products WHERE product_category_name IS NULL
UNION ALL SELECT 'products.product_weight_g', COUNT(*) FROM dbo.products WHERE product_weight_g IS NULL
UNION ALL SELECT 'orders.order_approved_at', COUNT(*) FROM dbo.orders WHERE order_approved_at IS NULL
UNION ALL SELECT 'orders.order_delivered_carrier_date', COUNT(*) FROM dbo.orders WHERE order_delivered_carrier_date IS NULL
UNION ALL SELECT 'orders.order_delivered_customer_date', COUNT(*) FROM dbo.orders WHERE order_delivered_customer_date IS NULL
UNION ALL SELECT 'order_reviews.review_comment_message', COUNT(*) FROM dbo.order_reviews WHERE review_comment_message IS NULL;

-- V04. Missing delivery date by order status: explains WHY dates are NULL (not-yet-delivered, cancelled...).
SELECT order_status,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_delivered_customer_date IS NULL THEN 1 ELSE 0 END) AS no_customer_delivery_date
FROM dbo.orders
GROUP BY order_status
ORDER BY orders DESC;

-- V05. Delivered orders with NO delivery date (a real inconsistency to report, not to "fix" silently).
SELECT COUNT(*) AS delivered_without_delivery_date
FROM dbo.orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- V06. Impossible date order: delivered before it was purchased.
SELECT COUNT(*) AS delivered_before_purchase
FROM dbo.orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- V07. Orphan checks (expect 0). FK constraints already block most, so these double-check.
SELECT 'order_items without order'   AS check_name, COUNT(*) AS violations FROM dbo.order_items i LEFT JOIN dbo.orders o ON o.order_id = i.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'payments without order', COUNT(*) FROM dbo.order_payments p LEFT JOIN dbo.orders o ON o.order_id = p.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'reviews without order',  COUNT(*) FROM dbo.order_reviews r LEFT JOIN dbo.orders o ON o.order_id = r.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'orders without customer', COUNT(*) FROM dbo.orders o LEFT JOIN dbo.customers c ON c.customer_id = o.customer_id WHERE c.customer_id IS NULL;

-- V08. Orders that have NO items / NO payment / NO review (legitimate gaps; they affect KPI definitions).
SELECT 'orders without items'    AS gap, COUNT(*) AS orders FROM dbo.orders o WHERE NOT EXISTS (SELECT 1 FROM dbo.order_items i WHERE i.order_id = o.order_id)
UNION ALL SELECT 'orders without payments', COUNT(*) FROM dbo.orders o WHERE NOT EXISTS (SELECT 1 FROM dbo.order_payments p WHERE p.order_id = o.order_id)
UNION ALL SELECT 'orders without reviews',  COUNT(*) FROM dbo.orders o WHERE NOT EXISTS (SELECT 1 FROM dbo.order_reviews r WHERE r.order_id = o.order_id);

-- V09. Product categories that exist in products but NOT in the translation table.
SELECT p.product_category_name, COUNT(*) AS products
FROM dbo.products p
LEFT JOIN dbo.product_category_translation t ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL AND t.product_category_name IS NULL
GROUP BY p.product_category_name;

-- V10. Orders with more than one review (why reviews must be aggregated to order level before joining).
SELECT review_count, COUNT(*) AS orders
FROM (SELECT order_id, COUNT(*) AS review_count FROM dbo.order_reviews GROUP BY order_id) x
GROUP BY review_count
ORDER BY review_count;

-- V11. review_id values appearing on more than one row (justifies the surrogate key).
SELECT COUNT(*) AS review_ids_used_more_than_once
FROM (SELECT review_id FROM dbo.order_reviews GROUP BY review_id HAVING COUNT(*) > 1) x;

-- V12. Do payments reconcile to items + freight? (grouped by size of difference)
WITH i AS (SELECT order_id, SUM(price + freight_value) AS item_total FROM dbo.order_items GROUP BY order_id),
     p AS (SELECT order_id, SUM(payment_value) AS paid FROM dbo.order_payments GROUP BY order_id)
SELECT CASE WHEN ABS(i.item_total - p.paid) <= 0.01 THEN 'match (<= 0.01)'
            WHEN ABS(i.item_total - p.paid) <= 1    THEN 'small diff (<= 1)'
            ELSE 'larger diff (> 1)' END AS reconciliation,
       COUNT(*) AS orders
FROM i JOIN p ON p.order_id = i.order_id
GROUP BY CASE WHEN ABS(i.item_total - p.paid) <= 0.01 THEN 'match (<= 0.01)'
              WHEN ABS(i.item_total - p.paid) <= 1    THEN 'small diff (<= 1)'
              ELSE 'larger diff (> 1)' END;

-- V13. Payment anomalies: zero-value payments, zero installments, 'not_defined' type.
SELECT SUM(CASE WHEN payment_value = 0 THEN 1 ELSE 0 END)            AS zero_value_payments,
       SUM(CASE WHEN payment_installments = 0 THEN 1 ELSE 0 END)     AS zero_installments,
       SUM(CASE WHEN payment_type = 'not_defined' THEN 1 ELSE 0 END) AS not_defined_type
FROM dbo.order_payments;

-- V14. Date range covered by the data (needed to judge partial years/months in trend analysis).
SELECT MIN(order_purchase_timestamp) AS first_purchase, MAX(order_purchase_timestamp) AS last_purchase FROM dbo.orders;
GO
