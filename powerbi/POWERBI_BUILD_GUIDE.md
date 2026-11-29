# Power BI Dashboard Build & Verification Guide

**Project:** E-Commerce Sales & Customer Behavior Analysis (Olist)  
**Target File:** `powerbi/Ecommerce_Sales_Dashboard.pbix`  
**Dataset Grain:** Star schema in `data/processed/` (~100K orders, 2016 - 2018)  
**Palette:** Corporate Blue/Navy (`#1F3A5F`), Teal (`#2A9D8F`), Amber (`#E9C46A`), Coral/Red (`#E76F51`), Neutral Light (`#F4F6F8`), Font: Segoe UI.

---

## 1. Ground-Truth Metric Validation Targets
When building the dashboard in Power BI Desktop, every visual and KPI card must match the validated ground truth from SQL and Python (`reports/kpi_summary.csv`):

| KPI Metric | Target Value | DAX Measure / Formula |
|---|---|---|
| **Total Revenue** | **R$ 13,494,400.74** | `CALCULATE(SUM(fact_orders[revenue]), fact_orders[is_valid_order] = 1)` |
| **Total Orders (Valid)** | **98,199** | `CALCULATE(DISTINCTCOUNT(fact_orders[order_id]), fact_orders[is_valid_order] = 1)` |
| **Total Orders (All)** | **99,441** | `DISTINCTCOUNT(fact_orders[order_id])` |
| **Average Order Value (AOV)** | **R$ 137.42** | `DIVIDE([Total Revenue], [Total Orders])` |
| **Total Unique Customers** | **94,983** | `CALCULATE(DISTINCTCOUNT(fact_orders[customer_unique_id]), fact_orders[is_valid_order] = 1)` |
| **Average Review Score** | **4.117 / 5.00** | `AVERAGE(fact_orders[avg_review_score])` |
| **Late Delivery Rate** | **6.77%** | `DIVIDE([Late Orders], CALCULATE([Total Orders], NOT ISBLANK(fact_orders[is_late])))` |
| **Average Delivery Days** | **12.56 days** | `CALCULATE(AVERAGE(fact_orders[delivery_days]), fact_orders[is_delivered] = 1)` |
| **Repeat Customers** | **2,887** | `CALCULATE(DISTINCTCOUNT(customer_summary[customer_unique_id]), customer_summary[is_repeat_customer] = 1)` |
| **Repeat Customer Rate** | **3.04%** | `DIVIDE([Repeat Customers], DISTINCTCOUNT(customer_summary[customer_unique_id]))` |
| **Gross Merchandise Value (GMV)** | **R$ 15,735,527.03** | `[Total Revenue] + [Total Freight]` (Freight: R$ 2,241,126.29) |

---

## 2. Data Loading & Star Schema Modeling

### Step 1: Ingest Cleaned Data
In Power BI Desktop: **Get Data > Text/CSV**, and import the tables from `data/processed/`:
1. `fact_orders.csv` (Order grain: 99,441 rows)
2. `fact_order_items.csv` (Item grain: 112,650 rows)
3. `fact_payments.csv` (Payment grain: 103,886 rows)
4. `fact_reviews.csv` (Review grain: 99,224 rows)
5. `dim_customers.csv` (Customer ID grain: 99,441 rows)
6. `dim_products.csv` (Product grain: 32,951 rows)
7. `dim_sellers.csv` (Seller grain: 3,095 rows)
8. `dim_geolocation.csv` (Collapsed ZIP code grain: 19,015 rows)
9. `dim_date.csv` (Calendar table: 2016-01-01 to 2018-12-31)
10. `customer_summary.csv` (Unique individual grain: 94,983 rows)

### Step 2: Establish One-to-Many Relationships
In **Model View**, set up single-direction (1-to-many, Dimension -> Fact) relationships:
```mermaid
graph TD
    dim_date[dim_date: date] -->|1:N| fact_orders[fact_orders: purchase_date]
    dim_customers[dim_customers: customer_id] -->|1:N| fact_orders[fact_orders: customer_id]
    fact_orders[fact_orders: order_id] -->|1:N| fact_order_items[fact_order_items: order_id]
    fact_orders[fact_orders: order_id] -->|1:N| fact_payments[fact_payments: order_id]
    fact_orders[fact_orders: order_id] -->|1:N| fact_reviews[fact_reviews: order_id]
    dim_products[dim_products: product_id] -->|1:N| fact_order_items[fact_order_items: product_id]
    dim_sellers[dim_sellers: seller_id] -->|1:N| fact_order_items[fact_order_items: seller_id]
    customer_summary[customer_summary: customer_unique_id] -.->|1:N Inactive| fact_orders[fact_orders: customer_unique_id]
```
> [!IMPORTANT]
> - Never relate `dim_customers` on `customer_unique_id` (a person can have multiple orders with different `customer_id`s).
> - Never use bi-directional cross-filtering.
> - Aggregate one-to-many children (`items`, `payments`, `reviews`) at their own grain to avoid cartesian fan-out.

---

## 3. DAX Measures Configuration
Create a dedicated measures table called `_Measures` (**Home > Enter Data > Name: `_Measures`**).
Copy all measures from [`powerbi/dax_measures.dax`](file:///C:/Users/Injamam/OneDrive/Desktop/Ecommerce_Data_Analysis_/powerbi/dax_measures.dax).

---

## 4. Five-Page Dashboard Specifications & Visual Layout

### Page 1: Executive Overview
*Goal:* Provide executive leadership with top-level KPIs, growth trajectories, and operational status.
- **Header:** Title, Date Range Slicer (2016-2018), State Filter.
- **Top Cards (6x):** Total Revenue (`R$ 13.49M`), Total Orders (`98,199`), AOV (`R$ 137.42`), Total Customers (`94,983`), Avg Review Score (`4.12`), Late Delivery Rate (`6.77%`).
- **Main Line Chart:** Monthly Revenue Trend (`dim_date[year_month]` vs `[Total Revenue]`).
- **Bar Chart (Top Categories):** Top 10 Categories by Revenue (`dim_products[category]` vs `[Total Revenue]`).
- **Bar/Map (State Revenue):** Revenue by Customer State (`customer_state` vs `[Total Revenue]`).
- **Donut Chart:** Fulfillment Status Breakdown (`order_status` vs `[Total Orders (All)]`).
- *Preview:* See `screenshots/dashboard_overview.png`.

### Page 2: Sales Analysis
*Goal:* Unpack revenue dynamics, seasonality, MoM expansion, and category Pareto contribution.
- **Top Cards (3x):** Total GMV (`R$ 15.74M`), Like-for-Like Growth (`+138.3%`), Top 5 Category Concentration (`39.8%`).
- **Column & Line Combo:** Monthly Revenue & Month-over-Month Growth (`[Revenue MoM %]`).
- **Bar Chart:** Yearly Revenue Comparison (`2016`: R$ 0.04M, `2017`: R$ 6.11M, `2018`: R$ 7.34M).
- **Pareto Treemap / Bar:** Top 15 Categories by Revenue with Cumulative Share % line (showing 18 categories generate 80% of revenue).
- *Preview:* See `screenshots/sales_analysis.png`.

### Page 3: Customer Behavior & Segmentation
*Goal:* Reveal customer acquisition vs retention, purchasing frequency, and lifetime segment tiers.
- **Top Cards (3x):** Repeat Customers (`2,887`), Repeat Customer Rate (`3.04%`), Repeat Revenue Share (`5.56% / R$ 750,468`).
- **Stacked Column Chart:** Monthly Orders by Customer Type (`New Customers` vs `Repeat Customers`).
- **Donut Chart:** Customer Segmentation (`One-time buyer`: 96.96%, `Repeat buyer`: 2.79%, `Loyal buyer`: 0.25%).
- **Horizontal Bar:** Geographic Customer Distribution across top 12 Brazilian states.
- *Preview:* See `screenshots/customer_analysis.png`.

### Page 4: Product & Category Performance
*Goal:* Evaluate product pricing power, volume drivers, and customer satisfaction by category.
- **Top Cards (3x):** Total Items Sold (`110,197`), Average Item Price (`R$ 120.65`), Active Categories (`74`).
- **Bubble Scatter Chart:** Category Volume (X) vs Average Item Price (Y) with bubble size representing Total Revenue.
- **Bar Chart:** Top 8 Categories by Units Sold (`bed_bath_table`: 11,097; `health_beauty`: 9,634; `sports_leisure`: 8,590).
- **Benchmark Bar Chart:** Category Satisfaction Index — Lowest 6 Rated Categories (e.g. `office_furniture`: 3.62) vs Highest 6 Rated Categories (e.g. `books_general_interest`: 4.45) against Catalog Average (4.12).
- *Preview:* See `screenshots/product_analysis.png`.

### Page 5: Payment Methods & Delivery Performance
*Goal:* Quantify payment installment adoption and isolate the exact relationship between logistics delay and customer reviews.
- **Top Cards (3x):** Avg Delivery Transit (`12.56 Days`), Promised Delivery SLA (`23.74 Days`), Review Penalty (`-2.02 Stars` drop for late orders).
- **Bar Chart:** Payment Method Total Value (`credit_card`: R$ 12.54M / 78.5%; `boleto`: R$ 2.87M / 18.0%; `voucher`: R$ 0.38M; `debit_card`: R$ 0.22M).
- **Column Chart:** Credit Card Installment Distribution (66.9% of CC transactions use 2+ installments; peak at 10x financing).
- **Key Diagnostic Chart:** Average Review Score by Delivery Delay Bucket (`Early 8+ days`: 4.34 stars; `Early 1-7 days`: 4.25; `On time`: 4.14; `Late 1-3 days`: 2.85; `Late 4-7 days`: 2.37; `Late 8+ days`: 1.76).
- **State Late Rate Bar:** Late Delivery Rate % by State with National Benchmark (`6.77%`).
- *Preview:* See `screenshots/payment_delivery_analysis.png`.

---

## 5. Saving and Verifying `.pbix`
1. After configuring all 5 pages according to the specs above, select **File > Save As** and save as:
   `c:\Users\Injamam\OneDrive\Desktop\Ecommerce_Data_Analysis_\powerbi\Ecommerce_Sales_Dashboard.pbix`
2. Verify that all cards and totals match Section 1 of this guide.
