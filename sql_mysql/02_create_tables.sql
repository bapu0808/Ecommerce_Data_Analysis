/* =====================================================================
   02_create_tables.sql   (MySQL 8.0+)
   Purpose : (a) staging tables (text) mirroring the 9 CSV files,
             (b) typed tables with primary keys, foreign keys, CHECKs,
             (c) indexes.  Safe to re-run (drops first).

   RELATIONSHIPS (grain = what one row means)
     customers(customer_id)       1 --- * orders(customer_id)
     orders(order_id)             1 --- * order_items(order_id)
     orders(order_id)             1 --- * order_payments(order_id)
     orders(order_id)             1 --- * order_reviews(order_id)
     products(product_id)         1 --- * order_items(product_id)
     sellers(seller_id)           1 --- * order_items(seller_id)
     product_category_translation 1 --- * products   (NOT enforced - some categories are missing)

   DESIGN DECISIONS
   * customer_id is generated PER ORDER; the real person is customer_unique_id.
   * order_reviews / geolocation use a surrogate AUTO_INCREMENT key
     (review_id is not reliably unique; geolocation has no natural key).
   ===================================================================== */

USE olist_ecommerce;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS order_reviews, order_payments, order_items, orders, products,
                     product_category_translation, sellers, customers, geolocation;
DROP TABLE IF EXISTS stg_customers, stg_sellers, stg_product_category_translation, stg_products,
                     stg_orders, stg_order_items, stg_order_payments, stg_order_reviews, stg_geolocation;
SET FOREIGN_KEY_CHECKS = 1;

/* ---------- 1. STAGING TABLES (text only, same column order as the CSVs) ---------- */
CREATE TABLE stg_customers (
    customer_id VARCHAR(100), customer_unique_id VARCHAR(100), customer_zip_code_prefix VARCHAR(100),
    customer_city VARCHAR(200), customer_state VARCHAR(100)
);
CREATE TABLE stg_sellers (
    seller_id VARCHAR(100), seller_zip_code_prefix VARCHAR(100), seller_city VARCHAR(200), seller_state VARCHAR(100)
);
CREATE TABLE stg_product_category_translation (
    product_category_name VARCHAR(200), product_category_name_english VARCHAR(200)
);
CREATE TABLE stg_products (
    product_id VARCHAR(100), product_category_name VARCHAR(200),
    product_name_lenght VARCHAR(100),          -- sic: misspelled in the source file
    product_description_lenght VARCHAR(100),   -- sic
    product_photos_qty VARCHAR(100), product_weight_g VARCHAR(100), product_length_cm VARCHAR(100),
    product_height_cm VARCHAR(100), product_width_cm VARCHAR(100)
);
CREATE TABLE stg_orders (
    order_id VARCHAR(100), customer_id VARCHAR(100), order_status VARCHAR(100),
    order_purchase_timestamp VARCHAR(100), order_approved_at VARCHAR(100),
    order_delivered_carrier_date VARCHAR(100), order_delivered_customer_date VARCHAR(100),
    order_estimated_delivery_date VARCHAR(100)
);
CREATE TABLE stg_order_items (
    order_id VARCHAR(100), order_item_id VARCHAR(100), product_id VARCHAR(100), seller_id VARCHAR(100),
    shipping_limit_date VARCHAR(100), price VARCHAR(100), freight_value VARCHAR(100)
);
CREATE TABLE stg_order_payments (
    order_id VARCHAR(100), payment_sequential VARCHAR(100), payment_type VARCHAR(100),
    payment_installments VARCHAR(100), payment_value VARCHAR(100)
);
CREATE TABLE stg_order_reviews (
    review_id VARCHAR(100), order_id VARCHAR(100), review_score VARCHAR(100),
    review_comment_title TEXT, review_comment_message TEXT,
    review_creation_date VARCHAR(100), review_answer_timestamp VARCHAR(100)
);
CREATE TABLE stg_geolocation (
    geolocation_zip_code_prefix VARCHAR(100), geolocation_lat VARCHAR(100), geolocation_lng VARCHAR(100),
    geolocation_city VARCHAR(200), geolocation_state VARCHAR(100)
);

/* ---------- 2. TYPED TABLES ---------- */
CREATE TABLE customers (
    customer_id              CHAR(32)     NOT NULL,
    customer_unique_id       CHAR(32)     NOT NULL,
    customer_zip_code_prefix CHAR(5)      NULL,
    customer_city            VARCHAR(100) NULL,
    customer_state           CHAR(2)      NULL,
    PRIMARY KEY (customer_id)
);

CREATE TABLE sellers (
    seller_id              CHAR(32)     NOT NULL,
    seller_zip_code_prefix CHAR(5)      NULL,
    seller_city            VARCHAR(100) NULL,
    seller_state           CHAR(2)      NULL,
    PRIMARY KEY (seller_id)
);

CREATE TABLE product_category_translation (
    product_category_name         VARCHAR(100) NOT NULL,
    product_category_name_english VARCHAR(100) NULL,
    PRIMARY KEY (product_category_name)
);

CREATE TABLE products (
    product_id                 CHAR(32)     NOT NULL,
    product_category_name      VARCHAR(100) NULL,   -- NULL = category not provided (kept NULL, not guessed)
    product_name_length        INT NULL,            -- typo 'lenght' corrected
    product_description_length INT NULL,
    product_photos_qty         INT NULL,
    product_weight_g           INT NULL,
    product_length_cm          INT NULL,
    product_height_cm          INT NULL,
    product_width_cm           INT NULL,
    PRIMARY KEY (product_id)
);

CREATE TABLE orders (
    order_id                      CHAR(32)    NOT NULL,
    customer_id                   CHAR(32)    NOT NULL,
    order_status                  VARCHAR(20) NOT NULL,
    order_purchase_timestamp      DATETIME    NOT NULL,
    order_approved_at             DATETIME    NULL,
    order_delivered_carrier_date  DATETIME    NULL,
    order_delivered_customer_date DATETIME    NULL,
    order_estimated_delivery_date DATETIME    NULL,
    PRIMARY KEY (order_id),
    CONSTRAINT FK_orders_customers FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

CREATE TABLE order_items (
    order_id            CHAR(32)       NOT NULL,
    order_item_id       INT            NOT NULL,   -- 1,2,3... line number inside the order
    product_id          CHAR(32)       NOT NULL,
    seller_id           CHAR(32)       NOT NULL,
    shipping_limit_date DATETIME       NULL,
    price               DECIMAL(10, 2) NOT NULL,
    freight_value       DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT FK_items_orders   FOREIGN KEY (order_id)   REFERENCES orders (order_id),
    CONSTRAINT FK_items_products FOREIGN KEY (product_id) REFERENCES products (product_id),
    CONSTRAINT FK_items_sellers  FOREIGN KEY (seller_id)  REFERENCES sellers (seller_id),
    CONSTRAINT CK_items_price    CHECK (price >= 0 AND freight_value >= 0)
);

CREATE TABLE order_payments (
    order_id             CHAR(32)       NOT NULL,
    payment_sequential   INT            NOT NULL,
    payment_type         VARCHAR(30)    NOT NULL,
    payment_installments INT            NOT NULL,
    payment_value        DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT FK_payments_orders FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

CREATE TABLE order_reviews (
    review_row_id           INT AUTO_INCREMENT NOT NULL,   -- surrogate key
    review_id               CHAR(32)   NOT NULL,
    order_id                CHAR(32)   NOT NULL,
    review_score            TINYINT    NOT NULL,
    review_comment_title    TEXT       NULL,
    review_comment_message  TEXT       NULL,
    review_creation_date    DATETIME   NULL,
    review_answer_timestamp DATETIME   NULL,
    PRIMARY KEY (review_row_id),
    CONSTRAINT FK_reviews_orders FOREIGN KEY (order_id) REFERENCES orders (order_id),
    CONSTRAINT CK_review_score CHECK (review_score BETWEEN 1 AND 5)
);

CREATE TABLE geolocation (
    geo_row_id                  INT AUTO_INCREMENT NOT NULL,   -- surrogate key
    geolocation_zip_code_prefix CHAR(5)      NOT NULL,
    geolocation_lat             DOUBLE       NULL,
    geolocation_lng             DOUBLE       NULL,
    geolocation_city            VARCHAR(100) NULL,
    geolocation_state           CHAR(2)      NULL,
    PRIMARY KEY (geo_row_id)
);

/* ---------- 3. INDEXES for the analytical joins ---------- */
CREATE INDEX IX_orders_customer  ON orders (customer_id);
CREATE INDEX IX_orders_purchase  ON orders (order_purchase_timestamp, order_status);
CREATE INDEX IX_items_product    ON order_items (product_id);
CREATE INDEX IX_items_seller     ON order_items (seller_id);
CREATE INDEX IX_reviews_order    ON order_reviews (order_id);
CREATE INDEX IX_customers_unique ON customers (customer_unique_id);
CREATE INDEX IX_geo_zip          ON geolocation (geolocation_zip_code_prefix);

SELECT 'Staging + typed tables created.' AS status;
