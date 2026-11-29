/* =====================================================================
   01_create_database.sql
   Project : E-Commerce Sales & Customer Behavior Analysis (Olist)
   Engine  : Microsoft SQL Server 2017 or later
             (2017+ is needed for BULK INSERT ... FORMAT = 'CSV')
   Purpose : Create the database and the 'stg' (staging) schema.

   CONCEPT - why a staging schema?
   Raw CSV files are loaded as plain text into 'stg' tables first, so the
   import can never fail because of a bad date or number. The typed,
   constrained tables in 'dbo' are then filled from staging in
   03_data_cleaning.sql, where every conversion is validated.

   NOTE: Status of this script: written for SQL Server, NOT executed in the
   environment where it was authored (no SQL Server available there).
   Run it in SSMS / Azure Data Studio and fix any environment-specific issue.
   ===================================================================== */

IF DB_ID(N'OlistEcommerce') IS NULL
BEGIN
    CREATE DATABASE OlistEcommerce;
END
GO

USE OlistEcommerce;
GO

IF SCHEMA_ID(N'stg') IS NULL
    EXEC (N'CREATE SCHEMA stg');
GO

PRINT 'Database OlistEcommerce and schema stg are ready.';
GO
