/* =====================================================================
   01_create_database.sql   (MySQL 8.0+ version)
   Project : E-Commerce Sales & Customer Behavior Analysis (Olist)
   Purpose : Create the database. MySQL has no separate "schema inside a
             database", so staging tables are simply prefixed  stg_  .

   CONCEPT - why staging tables?
   Raw CSV files are loaded as plain text into stg_* tables first, so the
   import can never fail because of a bad date or number. The typed,
   constrained tables are then filled from staging in 03_data_cleaning.sql.

   NOTE: ported from the SQL Server (T-SQL) scripts in ../sql/. Written for
   MySQL 8.0.16+ (CTEs, window functions, enforced CHECK constraints).
   NOT yet executed by the author - see ../RUN_ME_FIRST.md for what to report back.
   ===================================================================== */

CREATE DATABASE IF NOT EXISTS olist_ecommerce
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_0900_ai_ci;   -- case + accent insensitive (so 'São Paulo' = 'sao paulo')

USE olist_ecommerce;

SELECT VERSION() AS mysql_version, 'Database olist_ecommerce is ready.' AS status;
