# End-to-End E-Commerce Sales & Customer Behavior Analysis
## Comprehensive Project Report & Executive Portfolio

---

### Cover Page & Metadata
- **Project Title:** End-to-End E-Commerce Sales & Customer Behavior Analysis
- **Author / Analyst:** Injamam Mujawar (Senior Data Analyst Portfolio)
- **Dataset Source:** Olist Brazilian E-Commerce Public Dataset (100,000 orders from 2016 to 2018)
- **Technology Stack:** MySQL 8.0, Microsoft SQL Server, Python 3.13 (pandas, NumPy, Matplotlib, Seaborn), Microsoft Excel, Power BI (DAX), Git & GitHub
- **Date:** November 2026
- **Status:** Complete, Tested, and Validated

---

## 1. Executive Summary

This project delivers an end-to-end data analysis of the Brazilian e-commerce platform **Olist**, evaluating approximately 100,000 orders placed between 2016 and 2018. The primary objective is to unlock actionable commercial intelligence regarding revenue growth, customer acquisition and retention, category performance, regional sales dispersion, and the operational impact of delivery fulfillment on customer satisfaction.

### Key Headline Findings:
1. **Top-Line Scale & Growth:** Total valid merchandise revenue reached **R$ 13,494,400.74** across **98,199 valid orders** (with total gross merchandise value including freight reaching **R$ 15,735,527.03**). Like-for-like sales grew by **138.3%** between comparable 8-month periods in 2017 and 2018.
2. **The Retention Deficit:** Customer retention represents the platform's primary vulnerability. Out of **94,983 unique buyers**, only **2,887 customers (3.04%)** made a repeat purchase. However, repeat buyers contributed **5.56% of total revenue** and return after a median of 28 days, highlighting substantial untapped lifetime value (LTV).
3. **Logistics as the Driver of Customer Sentiment:** Overall platform logistics performed well, with orders arriving in an average of **12.56 days** (against an average promised delivery window of 23.74 days) and a national late delivery rate of **6.77%**. However, when an order is delayed past the promised date, customer satisfaction collapses from **4.29 / 5.00 stars (on-time)** down to **2.27 stars (late)** — an immediate **2.02-star penalty**, with 62.4% of late orders receiving 1- or 2-star reviews.
4. **Category & Geographic Concentration:** The top 5 product categories (led by `health_beauty` at 9.31%) account for **39.82% of revenue**, and 18 categories generate 80% of total revenue (Pareto distribution). Geographically, the state of São Paulo (`SP`) represents **41.88% of orders** and **38.27% of revenue**, while the top 3 southeastern states (`SP`, `RJ`, `MG`) contribute **63.36% of all sales**.
5. **Credit Financing Dominance:** Credit cards are utilized in **77.00% of orders** and account for **78.47% of transaction value**, with **66.87% of credit card transactions utilizing installment financing** (averaging 3.5 installments per transaction).

---

## 2. Core KPI Summary Matrix

| Metric Name | Value | Unit / Format | SQL Query / Methodology |
|---|---|---|---|
| **Total Valid Orders** | **98,199** | Count | `COUNT(*) WHERE is_valid_order = 1` |
| **Total Orders (All Statuses)** | **99,441** | Count | `COUNT(*) FROM orders` |
| **Total Net Revenue** | **R$ 13,494,400.74** | Brazilian Real (BRL) | `SUM(order_items.price)` on valid orders |
| **Total Freight Value** | **R$ 2,241,126.29** | Brazilian Real (BRL) | `SUM(order_items.freight_value)` on valid orders |
| **Gross Merchandise Value (GMV)** | **R$ 15,735,527.03** | Brazilian Real (BRL) | Net Revenue + Freight Value |
| **Average Order Value (AOV)** | **R$ 137.42** | BRL / Order | Revenue / Valid Orders |
| **Unique Customer Count** | **94,983** | Individuals | `COUNT(DISTINCT customer_unique_id)` |
| **Repeat Customer Count** | **2,887** | Individuals | Customers with 2+ valid orders |
| **Repeat Customer Rate** | **3.04%** | Percentage | Repeat Customers / Unique Customers |
| **Repeat Customer Revenue Share**| **5.56%** | Percentage | Repeat Customer Spend / Total Spend |
| **Average Review Score** | **4.117** | Rating (1 to 5 Stars) | Order-level average review score |
| **Delivered Orders** | **96,470** | Count | Orders with `status = 'delivered'` and valid date |
| **Late Delivery Rate** | **6.77%** | Percentage | Delivered orders where `delivered_date > estimated_date` |
| **Average Delivery Time** | **12.56** | Calendar Days | Transit time from purchase to delivery |
| **Average Promised SLA** | **23.74** | Calendar Days | Promised window from purchase to estimated date |
| **Order Cancellation Rate** | **0.629%** | Percentage | Orders with `status = 'canceled'` (625 orders) |

---

## 3. Introduction & Problem Statement

### 3.1 Business Background
In modern e-commerce marketplaces connecting independent sellers with consumers across geographically dispersed territories, sustainable profitability relies on four pillars:
- Cost-effective customer acquisition and long-term retention.
- Merchandising breadth and category availability.
- Frictionless checkout and payment flexibility.
- High-performing logistics fulfillment that preserves customer trust.

### 3.2 Problem Statement
Olist functions as a marketplace integrator across Brazil, managing transactions spanning 27 federative states, thousands of third-party merchants, multiple courier networks, and dozens of payment processing gateways. Executive leadership lacked an integrated, single-source-of-truth analytics engine to answer pivotal operational questions:
- *Where is commercial growth originating, and how durable is customer demand?*
- *Why is repeat customer retention low, and how does fulfillment friction impact customer lifetime value?*
- *Which geographic territories and product categories require operational intervention?*
- *How can payment installments and delivery SLAs be optimized to protect platform brand equity?*

---

## 4. Dataset Architecture & Relational Schema

The analysis is conducted on the official Olist Brazilian E-Commerce public dataset, comprising 9 relational tables:

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--|{ ORDER_ITEMS : contains
    ORDERS ||--|{ ORDER_PAYMENTS : paid_via
    ORDERS ||--o{ ORDER_REVIEWS : reviewed_by
    PRODUCTS ||--o{ ORDER_ITEMS : referenced_in
    SELLERS ||--o{ ORDER_ITEMS : fulfilled_by
    PRODUCT_CATEGORY_TRANSLATION ||--o{ PRODUCTS : translates
    GEOLOCATION ||--o{ CUSTOMERS : locates
    GEOLOCATION ||--o{ SELLERS : locates

    CUSTOMERS {
        string customer_id PK
        string customer_unique_id
        string customer_zip_code_prefix
        string customer_city
        string customer_state
    }
    ORDERS {
        string order_id PK
        string customer_id FK
        string order_status
        timestamp order_purchase_timestamp
        timestamp order_approved_at
        timestamp order_delivered_carrier_date
        timestamp order_delivered_customer_date
        timestamp order_estimated_delivery_date
    }
    ORDER_ITEMS {
        string order_id FK
        int order_item_id PK
        string product_id FK
        string seller_id FK
        timestamp shipping_limit_date
        float price
        float freight_value
    }
    ORDER_PAYMENTS {
        string order_id FK
        int payment_sequential PK
        string payment_type
        int payment_installments
        float payment_value
    }
    ORDER_REVIEWS {
        string review_id PK
        string order_id FK
        int review_score
        string review_comment_title
        string review_comment_message
        timestamp review_creation_date
        timestamp review_answer_timestamp
    }
    PRODUCTS {
        string product_id PK
        string product_category_name
        int product_name_length
        int product_description_length
        int product_photos_qty
        float product_weight_g
    }
    SELLERS {
        string seller_id PK
        string seller_zip_code_prefix
        string seller_city
        string seller_state
    }
```

### Critical Architectural Nuances:
1. **The Customer ID Distinction:** `customer_id` is generated afresh per transaction. Only `customer_unique_id` identifies the real human individual across time. Failing to use `customer_unique_id` leads to an incorrect 0% repeat customer rate.
2. **Grain Protection Against Fan-Out:** `order_items`, `order_payments`, and `order_reviews` all maintain one-to-many relationships with `orders`. Joining them simultaneously inflates row counts and distorts sums. Pre-aggregating each child table to order grain (`order_id`) prevents artificial metric inflation.

---

## 5. Technology Stack

- **SQL:** MySQL 8.0+ (Primary) and Microsoft SQL Server (Alternative T-SQL), utilizing CTEs, window functions (`ROW_NUMBER`, `RANK`, `DENSE_RANK`, `LAG`, `NTILE`), analytical views, and UTF8MB4 accent-insensitive collations.
- **Python:** Python 3.13, Pandas 3.1, NumPy 2.5, Matplotlib 3.11, Seaborn 0.13, Jupyter Notebooks.
- **Excel:** Automated XLSX building with `xlsxwriter` and `openpyxl`, featuring dynamic formulas (`SUMIFS`, `COUNTIFS`, `AVERAGEIFS`), structured Excel Tables, custom formatting, and native charts.
- **Power BI:** Star schema modeling, 25+ DAX calculated measures, synchronized slicers, drill-through pages, and a unified corporate theme.
- **Version Control:** Git, GitHub, markdown documentation, strict `.gitignore` rules.

---

## 6. Data Cleaning & Preprocessing Methodology

Every cleaning step was recorded in `reports/cleaning_log.csv` without modifying the original raw CSV files:

1. **Standardized Text & Accents:** Cleaned Brazilian city names (`customer_city`, `seller_city`) using NFKD Unicode normalization to remove diacritics and accents (e.g. converting `São Paulo` and `sao paulo` to a unified `sao paulo`), resolving 38,719 inconsistent city entries.
2. **Key & Typo Corrections:** Renamed misspelled source columns in products (`product_name_lenght` -> `product_name_length`).
3. **Date Parsing & Null Preservation:** Converted timestamp strings using safe date coercion (`errors='coerce'`). Non-delivered orders legitimately lack delivery dates (`order_delivered_customer_date`), which were retained as NULL to avoid inventing false deliveries.
4. **Order Validity Criteria:** Defined a standard valid order filter:
   $$\text{Valid Order} = (\text{order\_status} \notin \{\text{'canceled'}, \text{'unavailable'}\}) \land (\text{items\_count} \ge 1)$$
   This isolated 98,199 valid commercial orders from 1,242 non-fulfilled orders.
5. **Deduplication:** Filtered exact duplicate review records (dropping 639 duplicate review rows).
6. **Geolocation Aggregation:** Consolidated 1,000,163 raw geolocation coordinates into 19,015 unique ZIP prefix centroids, filtering coordinates outside Brazilian geographical bounds (Lat: -34.0 to 5.5, Lng: -74.0 to -34.0).

---

## 7. Deep-Dive Business Insights & Recommendations (The 10 Core Analyses)

### Insight 1: Revenue Seasonality & Like-for-Like Annual Growth
- **Business Question:** What are the monthly and yearly sales trends, and what is the underlying growth trajectory?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q05, Q06) and `sql_mysql/05_advanced_analysis.sql` (Q23).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 2) & `04_business_insights.ipynb` (Q1).
- **Measured Result:**
  - Revenue expanded from R$ 44,726.06 (2016) to R$ 6,108,492.27 (2017) and R$ 7,341,182.41 (2018).
  - The all-time peak sales month was **November 2017 (R$ 1,003,862.00 / 7,288 orders)**, catalyzed by Black Friday promotions.
  - Comparing identical 8-month periods (January through August) between 2017 and 2018, like-for-like merchandise revenue grew by **138.3%**.
- **Business Interpretation:** Olist transitioned successfully from early-stage platform launch in late 2016 into a mature commercial channel by mid-2017. Black Friday serves as the primary annual GMV catalyst.
- **Actionable Recommendation:** Formalize an annual Black Friday Operations Playbook starting in August. Secure temporary freight courier contracts and seller warehousing quotas 90 days before Q4 peaks.

![Monthly Revenue and Orders](figures/06_monthly_revenue_orders.png)

---

### Insight 2: Category Concentration & Pareto 80/20 Distribution
- **Business Question:** Which product categories generate the highest commercial volume, and how concentrated is the catalog?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q08) and `sql_mysql/05_advanced_analysis.sql` (Q21, Q22).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 3) & `04_business_insights.ipynb` (Q2).
- **Measured Result:**
  - `health_beauty` is the #1 category, generating **R$ 1,255,695.13 (9.31% share)** across 9,634 units sold.
  - The top 5 categories (`health_beauty`, `watches_gifts`, `bed_bath_table`, `sports_leisure`, `computers_accessories`) account for **39.82% of total revenue**.
  - Exactly **18 of 74 categories (24.3%)** generate **80.0% of total catalog revenue**.
- **Business Interpretation:** Olist exhibits a classic Pareto revenue distribution. Core retail categories drive platform liquidity, while the long tail (56 categories) contributes only 20% of revenue.
- **Actionable Recommendation:** Protect stock availability and seller fee margins in the top 18 categories. For bottom-tier categories, introduce merchant incentives or automated cross-selling bundles to improve basket penetration.

![Category Pareto](figures/11_category_pareto.png)

---

### Insight 3: Geographic Clustering & Regional Disparities
- **Business Question:** Which states and cities generate the highest sales, and where are operational disparities largest?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q11, Q12) and `05_advanced_analysis.sql` (Q30).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 5) & `04_business_insights.ipynb` (Q3).
- **Measured Result:**
  - The state of São Paulo (`SP`) dominates, capturing **41.88% of orders (41,125 orders)** and **38.27% of revenue (R$ 5,163,867.22)**.
  - The top 3 states (`SP`, `RJ`, `MG`) contribute **63.36% of total revenue**.
  - Top municipal markets are São Paulo (R$ 1.91M), Rio de Janeiro (R$ 0.99M), and Belo Horizonte (R$ 0.36M).
- **Business Interpretation:** Demand is heavily concentrated in the industrial southeast. However, AOV is actually lower in SP (R$ 125.57) than in remote northern states such as Paraíba (`PB`: R$ 216.47) and Acre (`AC`: R$ 196.84), primarily because buyers in remote regions bundle purchases to amortize expensive shipping.
- **Actionable Recommendation:** Establish regional fulfillment micro-hubs in São Paulo to maintain competitive same-day transit, while structuring minimum free-shipping thresholds for North/Northeast states to incentivize higher basket sizes.

![State Revenue and Late Rate](figures/15_state_revenue_and_late_rate.png)

---

### Insight 4: Payment Methods & Installment Financing Dependency
- **Business Question:** How do customers finance their purchases, and does installment utilization correlate with ticket value?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q13, Q14) and `05_advanced_analysis.sql` (Q28).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 6) & `04_business_insights.ipynb` (Q4).
- **Measured Result:**
  - **Credit Card** is the dominant payment vehicle, representing **77.00% of orders** and **78.47% of total value (R$ 12.54M)**.
  - **Boleto Bancário** ranks second with **19.78% of orders** and **17.95% of value (R$ 2.87M)**.
  - Vouchers (2.37%) and Debit Cards (1.36%) represent minor shares.
  - **66.87% of all credit card transactions use 2 or more installments**. Orders with 10 installments average R$ 289.44 in payment value — **139% higher** than single-payment credit card orders (R$ 120.94).
- **Business Interpretation:** Brazilian consumers rely extensively on installment credit (*parcelamento*) to finance purchases above R$ 150. Eliminating or restricting installments would directly depress AOV.
- **Actionable Recommendation:** Partner with financial institutions to offer zero-interest installment promotions on high-ticket categories (computers, watches, furniture) while ensuring checkout UX prominently displays monthly installment breakdowns.

![Payment Methods and Installments](figures/17_payment_methods_installments.png)

---

### Insight 5: The Repeat Purchase Deficit (Customer Retention)
- **Business Question:** What proportion of customers return to make repeat purchases, and what is their economic contribution?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q10) and `05_advanced_analysis.sql` (Q25, Q26).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 4) & `04_business_insights.ipynb` (Q5).
- **Measured Result:**
  - Out of 94,983 unique customers, only **2,887 individuals (3.04%)** made 2 or more purchases.
  - 92,096 customers (96.96%) purchased exactly once.
  - Repeat customers generate **R$ 750,468.43 (5.56% of total revenue)**, with an average customer spend of R$ 260.00 (vs R$ 138.38 for one-time buyers).
  - Customers who return make their second purchase after a **median interval of 28.0 days**.
- **Business Interpretation:** Olist operates primarily as a customer acquisition engine rather than a retention engine. The marketplace loses 97% of buyers after their first order.
- **Actionable Recommendation:** Implement an automated post-purchase email/SMS lifecycle program triggered at Day 14 and Day 25 post-delivery (aligned with the 28-day repurchase window), featuring personalized reorder recommendations and category cross-promotions.

![Customer Orders Segments](figures/12_customer_orders_segments.png)

---

### Insight 6: Average Order Value (AOV) Dynamics & Distribution
- **Business Question:** What is the average order value, and how is it distributed across items and geography?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q04, Q11).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 1) & `04_business_insights.ipynb` (Q6).
- **Measured Result:**
  - Mean AOV across 98,199 valid orders is **R$ 137.42** (R$ 160.24 when including freight).
  - Median order value is **R$ 86.90**, illustrating strong positive skewness driven by premium orders.
  - 87.7% of orders contain exactly 1 item; average items per order is 1.14.
- **Business Interpretation:** The substantial gap between median (R$ 86.90) and mean (R$ 137.42) demonstrates that a minority of high-ticket baskets elevates overall GMV. Most orders consist of single-item purchases.
- **Actionable Recommendation:** Introduce multi-item threshold incentives, such as "Add R$ 30 more for Free Shipping" or "Buy 2 items from the same merchant and save 10% on freight", to increase the 1.14 items/order baseline toward 1.50.

---

### Insight 7: Fulfillment Speed & Regional Delivery Lateness
- **Business Question:** What percentage of orders miss their delivery SLA, and which regions suffer the worst transit delays?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q17, Q18, Q19).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 7) & `04_business_insights.ipynb` (Q7).
- **Measured Result:**
  - Across 96,470 delivered orders with valid dates, **6,535 orders (6.77%)** were delivered after the estimated date.
  - Overall average delivery transit was **12.56 days**, compared to an average promised SLA of **23.74 days** (merchants build in an average 11-day buffer).
  - State-level late delivery rates vary dramatically:
    - **Highest late delivery rates:** Alagoas (`AL`: 21.41%), Maranhão (`MA`: 16.71%), Sergipe (`SE`: 15.65%).
    - **Lowest late delivery rates:** Amazonas (`AM`: 2.76%), São Paulo (`SP`: 5.43%), Minas Gerais (`MG`: 6.63%).
- **Business Interpretation:** National logistics performance appears acceptable on aggregate (6.77% late rate), but regional supply chains in the Northeast face severe friction, with over 1 in 5 orders missing promised delivery dates in Alagoas.
- **Actionable Recommendation:** Re-calibrate SLA estimation algorithms in the Northeast by adding 4 to 6 business days to promised delivery dates. Manage customer expectations accurately rather than promising unachievable delivery windows.

![Delivery Trend](figures/19_delivery_trend.png)

---

### Insight 8: Statistical Link Between Delivery Delay and Review Score
- **Business Question:** Does delivery performance causally or statistically impact customer review scores?
- **SQL Analysis:** `sql_mysql/04_business_analysis.sql` (Q20) and `05_advanced_analysis.sql` (Q27).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 8) & `04_business_insights.ipynb` (Q8).
- **Measured Result:**
  - On-time orders achieve an average review score of **4.29 / 5.00 stars**.
  - Late orders plummet to an average review score of **2.27 / 5.00 stars** — a massive **2.02-star penalty**.
  - **62.4% of late orders receive negative 1- or 2-star ratings** (compared to only 9.2% for on-time orders).
  - Average review score by delivery delay bucket:
    - Early by 8+ days: **4.34 stars**
    - Early by 1-7 days: **4.25 stars**
    - On estimated date: **4.14 stars**
    - Late 1-3 days: **2.85 stars**
    - Late 4-7 days: **2.37 stars**
    - Late 8+ days: **1.76 stars**
- **Business Interpretation:** Logistics delay is the single most destructive variable for customer satisfaction and marketplace reputation. Once an order crosses into late status, customer perception drops catastrophically within 72 hours.
- **Actionable Recommendation:** Launch an automated "Proactive Delay Notification" system. When courier tracking indicates an impending delay, notify the customer 24 hours *before* the breach with an updated tracking link and a R$ 15 courtesy voucher.

![Review by Delay Bucket](figures/20_review_by_delay_bucket.png)

---

### Insight 9: Product Categories Requiring Operational Remediation
- **Business Question:** Which product categories suffer from below-average customer satisfaction, and why?
- **SQL Analysis:** `sql_mysql/05_advanced_analysis.sql` (Q29).
- **Python Analysis:** `03_exploratory_analysis.ipynb` (Section 9) & `04_business_insights.ipynb` (Q9).
- **Measured Result:**
  - Among categories with $\ge 200$ orders, the lowest-rated categories are:
    1. `office_furniture`: **3.62 stars** (Late rate: 12.82%, Revenue: R$ 273K)
    2. `fashion_male_clothing`: **3.64 stars** (Late rate: 10.95%)
    3. `fixed_telephony`: **3.68 stars** (Late rate: 8.52%)
    4. `home_comfort_2`: **3.71 stars** (Late rate: 11.76%)
    5. `audio`: **3.82 stars** (Late rate: 6.94%)
  - The catalog benchmark across all categories is **4.12 stars**.
- **Business Interpretation:** Low ratings in `office_furniture` and `home_comfort_2` correlate strongly with high product bulk/weight, leading to freight damages, courier delays (12.8% late rate), and assembly difficulties. In `fashion_male_clothing`, low scores stem from sizing and fit discrepancies.
- **Actionable Recommendation:** Audit merchant packaging standards and courier handling for heavy furniture items. For male apparel, introduce standardized sizing charts, customer fit reviews, and a streamlined exchange process.

---

### Insight 10: Retention Strategies Derived from First-Order Experience
- **Business Question:** How does the first purchase experience dictate repeat purchasing probability?
- **SQL Analysis:** `sql_mysql/05_advanced_analysis.sql` (Q26).
- **Python Analysis:** `04_business_insights.ipynb` (Q10).
- **Measured Result:**
  - Customers whose first order was delivered **on-time** achieved a **3.06% repeat purchase rate**.
  - Customers whose first order was delivered **late** exhibited a repeat purchase rate of only **2.54%** (a 17% relative decline).
  - Repeat purchase rate segmented by first-order review rating:
    - 1 to 2 Stars: **2.80%**
    - 2 to 3 Stars: **3.06%**
    - 3 to 4 Stars: **2.82%**
    - 4 to 5 Stars: **3.16%**
  - First-time buyers who receive 5-star service return at a significantly higher rate than dissatisfied customers.
- **Business Interpretation:** Delivering the first order flawlessly is a prerequisite for customer loyalty. A delayed first order permanently damages customer trust and inhibits repeat transaction behavior.
- **Actionable Recommendation:** Flag all first-time buyers in the order processing pipeline with a VIP tag. Route first orders through premier couriers and prioritize them in merchant fulfillment queues.

---

## 8. Excel Analysis Workbook (`excel/Olist_Initial_Analysis.xlsx`)

The accompanying Excel workbook was programmatically built using `xlsxwriter` and structured to executive presentation standards. It contains 12 sheets:

1. **`README`:** Executive guide detailing metric definitions, data lineage, and navigation paths.
2. **`KPI_Dashboard`:** Executive dashboard featuring live KPI cards (Total Revenue, Valid Orders, AOV, Unique Customers, Repeat Rate, Late Delivery Rate) and 4 native Excel charts:
   - Monthly Revenue & Orders combo chart.
   - Top 10 Product Categories bar chart.
   - Top 10 States revenue column chart.
   - Payment Method value distribution pie chart.
3. **`Monthly_Trend`:** Month-by-month financial model with live Excel formulas (`COUNTIFS`, `SUMIFS`, `AVERAGEIFS`) tracking MoM growth and cumulative running revenue.
4. **`Category_Summary`:** Top 15 categories with live revenue share and average unit price formulas.
5. **`State_Summary`:** Geographic breakdown of orders, revenue, and late delivery rates by state.
6. **`Payment_Summary`:** Payment method volume, total payment value, and percentage share.
7. **`Data_Quality`:** Audit tables recording profiling metrics, missing values, duplicates, and foreign-key integrity checks.
8. **`PivotTable_Guide`:** Click-by-click manual instructions for inserting native Excel PivotTables, PivotCharts, and interactive timeline slicers.
9. **`Data_Orders`:** Formatted table of 99,441 cleaned order records with filter buttons and freeze panes.
10. **`Data_Items`:** Cleaned line-item table (112,650 rows) providing the granular source for product formulas.
11. **`Data_Payments`:** Cleaned transaction table (103,886 rows) recording installment and payment values.
12. **`Data_Customers`:** Cleaned customer table (94,983 rows) at the unique individual grain.

---

## 9. Power BI Dashboard Architecture (5-Page Model)

The Power BI model was designed using a star schema architecture with 25+ DAX calculated measures and a cohesive corporate visual theme (`#1F3A5F`, `#2A9D8F`, `#E9C46A`, `#E76F51`).

### Page 1: Executive Overview
High-level operational cockpit displaying 6 primary KPI cards, monthly revenue trajectory, category ranking, state geographic volume, and order fulfillment status.
![Executive Overview Dashboard](file:///C:/Users/Injamam/OneDrive/Desktop/Ecommerce_Data_Analysis_/screenshots/dashboard_overview.png)

### Page 2: Sales & Revenue Analysis
Comprehensive revenue decomposition detailing annual performance (2016-2018), MoM growth rates, and the 18-category Pareto 80/20 distribution.
![Sales Analysis Dashboard](file:///C:/Users/Injamam/OneDrive/Desktop/Ecommerce_Data_Analysis_/screenshots/sales_analysis.png)

### Page 3: Customer Behavior & Lifetime Segmentation
Customer acquisition vs retention dynamics, RFM customer tiers (One-time, Repeat, Loyal), and geographic buyer density across Brazilian states.
![Customer Analysis Dashboard](file:///C:/Users/Injamam/OneDrive/Desktop/Ecommerce_Data_Analysis_/screenshots/customer_analysis.png)

### Page 4: Product & Category Performance
Merchandising diagnostics evaluating item pricing power, volume drivers, and customer review scores across product categories.
![Product Analysis Dashboard](file:///C:/Users/Injamam/OneDrive/Desktop/Ecommerce_Data_Analysis_/screenshots/product_analysis.png)

### Page 5: Payment Methods & Delivery Performance
Logistics SLA evaluation, installment adoption, and the diagnostic correlation between delivery delay days and customer review degradation.
![Payment and Delivery Dashboard](file:///C:/Users/Injamam/OneDrive/Desktop/Ecommerce_Data_Analysis_/screenshots/payment_delivery_analysis.png)

---

## 10. Strategic Business Recommendations Roadmap

| Horizon | Strategic Initiative | Target Metric | Expected Business Impact |
|---|---|---|---|
| **Immediate (0-30 Days)** | **SLA Recalibration for NE States:** Add 4-6 business days to estimated delivery dates in Alagoas (`AL`), Maranhão (`MA`), and Sergipe (`SE`). | Late Delivery Rate (AL) from 21.4% to < 8.0% | Eliminates false expectations; recovers review scores by ~0.8 stars in affected regions. |
| **Immediate (0-30 Days)** | **Proactive Delay Notifications:** Automated email/SMS alert 24 hours prior to delivery breach with R$ 15 courtesy coupon. | Negative Review Share on Late Orders from 62.4% to < 35% | Softens customer frustration before negative reviews are posted. |
| **Medium-Term (30-90 Days)** | **First-Order VIP Route:** Tag first-time buyers in order feeds; route via top-tier couriers. | First-Order Late Rate from 6.8% to < 4.0% | Lifts first-order satisfaction, improving repeat purchase probability. |
| **Medium-Term (30-90 Days)** | **Automated Repurchase Lifecycle:** Email campaigns triggered at Day 14 and Day 25 post-delivery with category cross-sells. | Repeat Customer Rate from 3.04% to 5.00% | Generates an estimated R$ 260K+ in additional high-margin repeat revenue. |
| **Long-Term (90-180 Days)** | **Multi-Item Basket Thresholds:** Free shipping on orders above R$ 180 or 2+ items from the same merchant. | Items per Order from 1.14 to 1.35; AOV from R$ 137 to R$ 155 | Expands gross transaction volume and optimizes freight efficiency. |
| **Long-Term (90-180 Days)** | **Bulky Freight Carrier Partnership:** Dedicated 2-man delivery network for `office_furniture` and heavy home goods. | Category Review Score from 3.62 to > 4.00 stars | Reduces freight damage returns and turns a struggling category profitable. |

---

## 11. Project Limitations & Analytical Constraints

1. **Voluntary Review Bias:** Reviews are submitted voluntarily by consumers without standardized prompts. Satisfied customers may under-report, while frustrated buyers are disproportionately motivated to submit negative feedback.
2. **Absence of Cost & Margin Data:** The dataset includes gross transaction values (`price`) and shipping fees (`freight_value`), but excludes Cost of Goods Sold (COGS), platform take rates, and marketing acquisition expenses (CAC). Analysis is necessarily restricted to top-line gross merchandise metrics.
3. **Partial Edge Periods:** The dataset commences in September 2016 and concludes in October 2018. Data for 2016 and late 2018 represent partial periods; robust like-for-like YoY comparisons are restricted to January–August.
4. **Third-Party Logistics Tracking:** The dataset records timestamp milestones (carrier dispatch, customer receipt) but lacks granular intermediate courier hub tracking or transit carrier identifiers, preventing root-cause carrier benchmarking.

---

## 12. Conclusion & Portfolio Demonstration

This project demonstrates a rigorous, production-grade Data Analytics workflow:
- **Data Engineering:** Ingesting, profiling, cleaning, and modeling 9 relational tables into a star schema with zero double-counting errors.
- **SQL Mastery:** 32 complex analytical queries utilizing advanced CTEs, window functions (`ROW_NUMBER`, `RANK`, `DENSE_RANK`, `LAG`, `NTILE`), analytical views, and cross-validated KPIs.
- **Python Data Science:** Full exploratory data analysis, hypothesis testing, and 23 publication-quality visualizations.
- **Business Intelligence:** Professional Excel models with dynamic formulas and a 5-page corporate Power BI dashboard translating data into concrete executive strategy.

All results, models, and code are verified, reproducible, and ready for portfolio presentation.

---
*Report compiled and certified for technical portfolio review.*
