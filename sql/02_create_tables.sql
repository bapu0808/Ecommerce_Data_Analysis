/* =====================================================================
   02_create_tables.sql
   Purpose : Create (a) staging tables that mirror the 9 CSV files as text,
             (b) typed tables in dbo with primary keys, foreign keys and
             CHECK constraints, (c) supporting indexes.
   Run     : after 01_create_database.sql. Safe to re-run (drops first).

   RELATIONSHIPS (grain = what one row means)
     customers(customer_id)             1 --- * orders(customer_id)
     orders(order_id)                   1 --- * order_items(order_id)
     orders(order_id)                   1 --- * order_payments(order_id)
     orders(order_id)                   1 --- * order_reviews(order_id)
     products(product_id)               1 --- * order_items(product_id)
     sellers(seller_id)                 1 --- * order_items(seller_id)
     category_translation(name)         1 --- * products(category_name)   (NOT enforced, see below)

   DESIGN DECISIONS (documented on purpose - interviewers ask about these)
   * customer_id is generated PER ORDER in Olist. The real person is
     customer_unique_id. Counting customers by customer_id overstates them.
   * order_reviews: review_id is not guaranteed unique in the source, so a
     surrogate identity key is used instead of forcing a PK that could fail.
   * geolocation: many rows per zip prefix, so no natural key -> surrogate key.
     customers/sellers zip prefixes therefore have NO foreign key to it.
   * products -> translation FK is NOT enforced: some product categories may
     be missing from the translation file. 03_data_cleaning.sql reports this
     and the views use COALESCE(english, portuguese, 'unknown').
   ===================================================================== */

USE OlistEcommerce;
GO

/* ---------- 0. Drop in dependency order (child -> parent) ---------- */
DROP TABLE IF EXISTS dbo.order_reviews;
DROP TABLE IF EXISTS dbo.order_payments;
DROP TABLE IF EXISTS dbo.order_items;
DROP TABLE IF EXISTS dbo.orders;
DROP TABLE IF EXISTS dbo.products;
DROP TABLE IF EXISTS dbo.product_category_translation;
DROP TABLE IF EXISTS dbo.sellers;
DROP TABLE IF EXISTS dbo.customers;
DROP TABLE IF EXISTS dbo.geolocation;

DROP TABLE IF EXISTS stg.customers;
DROP TABLE IF EXISTS stg.sellers;
DROP TABLE IF EXISTS stg.product_category_translation;
DROP TABLE IF EXISTS stg.products;
DROP TABLE IF EXISTS stg.orders;
DROP TABLE IF EXISTS stg.order_items;
DROP TABLE IF EXISTS stg.order_payments;
DROP TABLE IF EXISTS stg.order_reviews;
DROP TABLE IF EXISTS stg.geolocation;
GO

/* ---------- 1. STAGING TABLES (text only, same column order as CSVs) ---------- */
CREATE TABLE stg.customers (
    customer_id              NVARCHAR(100),
    customer_unique_id       NVARCHAR(100),
    customer_zip_code_prefix NVARCHAR(100),
    customer_city            NVARCHAR(200),
    customer_state           NVARCHAR(100)
);

CREATE TABLE stg.sellers (
    seller_id              NVARCHAR(100),
    seller_zip_code_prefix NVARCHAR(100),
    seller_city            NVARCHAR(200),
    seller_state           NVARCHAR(100)
);

CREATE TABLE stg.product_category_translation (
    product_category_name         NVARCHAR(200),
    product_category_name_english NVARCHAR(200)
);

CREATE TABLE stg.products (
    product_id                 NVARCHAR(100),
    product_category_name      NVARCHAR(200),
    product_name_lenght        NVARCHAR(100),   -- sic: misspelled in the source file
    product_description_lenght NVARCHAR(100),   -- sic
    product_photos_qty         NVARCHAR(100),
    product_weight_g           NVARCHAR(100),
    product_length_cm          NVARCHAR(100),
    product_height_cm          NVARCHAR(100),
    product_width_cm           NVARCHAR(100)
);

CREATE TABLE stg.orders (
    order_id                      NVARCHAR(100),
    customer_id                   NVARCHAR(100),
    order_status                  NVARCHAR(100),
    order_purchase_timestamp      NVARCHAR(100),
    order_approved_at             NVARCHAR(100),
    order_delivered_carrier_date  NVARCHAR(100),
    order_delivered_customer_date NVARCHAR(100),
    order_estimated_delivery_date NVARCHAR(100)
);

CREATE TABLE stg.order_items (
    order_id            NVARCHAR(100),
    order_item_id       NVARCHAR(100),
    product_id          NVARCHAR(100),
    seller_id           NVARCHAR(100),
    shipping_limit_date NVARCHAR(100),
    price               NVARCHAR(100),
    freight_value       NVARCHAR(100)
);

CREATE TABLE stg.order_payments (
    order_id             NVARCHAR(100),
    payment_sequential   NVARCHAR(100),
    payment_type         NVARCHAR(100),
    payment_installments NVARCHAR(100),
    payment_value        NVARCHAR(100)
);

CREATE TABLE stg.order_reviews (
    review_id               NVARCHAR(100),
    order_id                NVARCHAR(100),
    review_score            NVARCHAR(100),
    review_comment_title    NVARCHAR(MAX),
    review_comment_message  NVARCHAR(MAX),
    review_creation_date    NVARCHAR(100),
    review_answer_timestamp NVARCHAR(100)
);

CREATE TABLE stg.geolocation (
    geolocation_zip_code_prefix NVARCHAR(100),
    geolocation_lat             NVARCHAR(100),
    geolocation_lng             NVARCHAR(100),
    geolocation_city            NVARCHAR(200),
    geolocation_state           NVARCHAR(100)
);
GO

/* ---------- 2. TYPED TABLES (dbo) ---------- */
CREATE TABLE dbo.customers (
    customer_id              CHAR(32)      NOT NULL,
    customer_unique_id       CHAR(32)      NOT NULL,
    customer_zip_code_prefix CHAR(5)       NULL,
    customer_city            NVARCHAR(100) NULL,
    customer_state           CHAR(2)       NULL,
    CONSTRAINT PK_customers PRIMARY KEY (customer_id)
);

CREATE TABLE dbo.sellers (
    seller_id              CHAR(32)      NOT NULL,
    seller_zip_code_prefix CHAR(5)       NULL,
    seller_city            NVARCHAR(100) NULL,
    seller_state           CHAR(2)       NULL,
    CONSTRAINT PK_sellers PRIMARY KEY (seller_id)
);

CREATE TABLE dbo.product_category_translation (
    product_category_name         NVARCHAR(100) NOT NULL,
    product_category_name_english NVARCHAR(100) NULL,
    CONSTRAINT PK_category_translation PRIMARY KEY (product_category_name)
);

CREATE TABLE dbo.products (
    product_id                 CHAR(32)      NOT NULL,
    product_category_name      NVARCHAR(100) NULL,   -- NULL = category not provided (kept NULL, not guessed)
    product_name_length        INT           NULL,   -- typo 'lenght' corrected
    product_description_length INT           NULL,
    product_photos_qty         INT           NULL,
    product_weight_g           INT           NULL,
    product_length_cm          INT           NULL,
    product_height_cm          INT           NULL,
    product_width_cm           INT           NULL,
    CONSTRAINT PK_products PRIMARY KEY (product_id)
);

CREATE TABLE dbo.orders (
    order_id                      CHAR(32)     NOT NULL,
    customer_id                   CHAR(32)     NOT NULL,
    order_status                  VARCHAR(20)  NOT NULL,
    order_purchase_timestamp      DATETIME2(0) NOT NULL,
    order_approved_at             DATETIME2(0) NULL,
    order_delivered_carrier_date  DATETIME2(0) NULL,
    order_delivered_customer_date DATETIME2(0) NULL,
    order_estimated_delivery_date DATETIME2(0) NULL,
    CONSTRAINT PK_orders PRIMARY KEY (order_id),
    CONSTRAINT FK_orders_customers FOREIGN KEY (customer_id) REFERENCES dbo.customers (customer_id)
);

CREATE TABLE dbo.order_items (
    order_id            CHAR(32)       NOT NULL,
    order_item_id       INT            NOT NULL,   -- 1,2,3... line number inside the order
    product_id          CHAR(32)       NOT NULL,
    seller_id           CHAR(32)       NOT NULL,
    shipping_limit_date DATETIME2(0)   NULL,
    price               DECIMAL(10, 2) NOT NULL,
    freight_value       DECIMAL(10, 2) NOT NULL,
    CONSTRAINT PK_order_items PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT FK_items_orders   FOREIGN KEY (order_id)   REFERENCES dbo.orders (order_id),
    CONSTRAINT FK_items_products FOREIGN KEY (product_id) REFERENCES dbo.products (product_id),
    CONSTRAINT FK_items_sellers  FOREIGN KEY (seller_id)  REFERENCES dbo.sellers (seller_id),
    CONSTRAINT CK_items_price    CHECK (price >= 0 AND freight_value >= 0)
);

CREATE TABLE dbo.order_payments (
    order_id             CHAR(32)       NOT NULL,
    payment_sequential   INT            NOT NULL,
    payment_type         VARCHAR(30)    NOT NULL,
    payment_installments INT            NOT NULL,
    payment_value        DECIMAL(10, 2) NOT NULL,
    CONSTRAINT PK_order_payments PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT FK_payments_orders FOREIGN KEY (order_id) REFERENCES dbo.orders (order_id)
);

CREATE TABLE dbo.order_reviews (
    review_row_id           INT IDENTITY(1, 1) NOT NULL,  -- surrogate key (review_id is not reliably unique)
    review_id               CHAR(32)      NOT NULL,
    order_id                CHAR(32)      NOT NULL,
    review_score            TINYINT       NOT NULL,
    review_comment_title    NVARCHAR(MAX) NULL,
    review_comment_message  NVARCHAR(MAX) NULL,
    review_creation_date    DATETIME2(0)  NULL,
    review_answer_timestamp DATETIME2(0)  NULL,
    CONSTRAINT PK_order_reviews PRIMARY KEY (review_row_id),
    CONSTRAINT FK_reviews_orders FOREIGN KEY (order_id) REFERENCES dbo.orders (order_id),
    CONSTRAINT CK_review_score CHECK (review_score BETWEEN 1 AND 5)
);

CREATE TABLE dbo.geolocation (
    geo_row_id                  INT IDENTITY(1, 1) NOT NULL,  -- surrogate key (no natural key exists)
    geolocation_zip_code_prefix CHAR(5)       NOT NULL,
    geolocation_lat             FLOAT         NULL,
    geolocation_lng             FLOAT         NULL,
    geolocation_city            NVARCHAR(100) NULL,
    geolocation_state           CHAR(2)       NULL,
    CONSTRAINT PK_geolocation PRIMARY KEY (geo_row_id)
);
GO

/* ---------- 3. INDEXES that speed up the analytical joins ---------- */
CREATE INDEX IX_orders_customer   ON dbo.orders (customer_id);
CREATE INDEX IX_orders_purchase   ON dbo.orders (order_purchase_timestamp) INCLUDE (order_status);
CREATE INDEX IX_items_product     ON dbo.order_items (product_id);
CREATE INDEX IX_items_seller      ON dbo.order_items (seller_id);
CREATE INDEX IX_reviews_order     ON dbo.order_reviews (order_id);
CREATE INDEX IX_customers_unique  ON dbo.customers (customer_unique_id);
CREATE INDEX IX_geo_zip           ON dbo.geolocation (geolocation_zip_code_prefix);
GO

PRINT 'Staging + typed tables created.';
GO
