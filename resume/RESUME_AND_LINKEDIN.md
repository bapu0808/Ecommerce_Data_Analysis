# Resume, GitHub and LinkedIn Text

**Project:** E-Commerce Sales & Customer Behavior Analysis (Olist)  
**Tools:** MySQL 8.0 / SQL Server, Python (pandas, NumPy, Matplotlib, Seaborn), Microsoft Excel, Power BI (DAX), Git/GitHub.

---

## 1. Resume Project Description
**E-Commerce Sales & Customer Behavior Analysis** | Python, MySQL, SQL Server, Excel, Power BI  
End-to-end analysis of ~100K Olist Brazilian marketplace orders (R$ 13.49M revenue): engineered star-schema pipelines across 9 relational tables, authored 30+ SQL queries (CTEs, window functions, RFM cohorts), conducted Python exploratory analysis, and architected an executive 5-page Power BI dashboard to evaluate customer retention, sales trajectories, and logistics performance.

---

## 2. Four Impactful Resume Bullet Points
- **Data Engineering & Modeling:** Cleaned and modeled 9 relational tables (~100K orders, R$ 13.49M item revenue) into a star schema; eliminated duplicate counting by aggregating child records (order items, payments, reviews) to order grain and resolved customer identification (`customer_unique_id` vs `customer_id`).
- **Advanced SQL Analytics:** Developed 32 T-SQL and MySQL 8.0+ queries using CTEs, window functions (`LAG`, `RANK`, `DENSE_RANK`, running totals), and RFM segmentation, validating sales KPIs with 100% consistency across Python and Power BI.
- **Delivery & Satisfaction Diagnostics:** Quantified the statistical impact of delivery delays on customer satisfaction, proving that late deliveries trigger a **2.02-star drop in customer reviews** (4.29 stars on-time vs 2.27 late; 62.4% negative ratings) and identified **5 underperforming categories** (led by `office_furniture` at 3.62 stars).
- **Executive BI Dashboards:** Built an interactive 5-page Power BI dashboard and formula-driven Excel executive workbook with drill-through navigation, synchronized slicers, and DAX time-intelligence measuring **3.04% repeat rate** and **6.77% late delivery rate**.

---

## 3. GitHub Repository Description
End-to-end e-commerce analytics on 100K Brazilian orders: Python data cleaning and EDA, 30+ MySQL & SQL Server queries, professional Excel workbook, and a 5-page Power BI dashboard delivering actionable retention and delivery insights.

---

## 4. LinkedIn Project Post
I recently completed an end-to-end data analytics project on the **Olist Brazilian E-Commerce Public Dataset** (~100,000 orders, R$ 13.49M revenue) using **Python, SQL, Excel, and Power BI**.

Here is what the data revealed:
1. **The Retention Challenge:** Only **3.04% of customers** make repeat purchases (generating 5.56% of total revenue). Repeat customers return after a median of 28 days.
2. **Logistics vs. Satisfaction:** While only **6.77% of orders are delivered late**, the impact on customer sentiment is dramatic — on-time orders average **4.29 / 5.0 stars**, whereas late orders collapse to **2.27 stars** (a -2.02 star penalty, with 62.4% receiving 1-2 star ratings).
3. **Revenue Concentration:** The top 5 of 74 categories generate **39.8% of revenue** (`health_beauty` leading at 9.31%), and 18 categories account for 80% (Pareto).
4. **Financing Power:** 77.0% of orders are paid via credit card, with **66.9% opting for installment financing** to support higher ticket values.

The project features a full star-schema architecture, 32 verified SQL queries (CTEs, window functions, RFM cohorts), automated Excel models, and a corporate 5-page Power BI dashboard.

Check out the full repository, documentation, and SQL code here: [link]

---

## 5. LinkedIn Skills
`SQL` • `MySQL` • `Microsoft SQL Server` • `T-SQL` • `Python` • `Pandas` • `NumPy` • `Matplotlib` • `Seaborn` • `Power BI` • `DAX` • `Data Modeling` • `Star Schema` • `Microsoft Excel` • `PivotTables` • `Data Cleaning` • `Exploratory Data Analysis` • `Business Intelligence` • `KPI Reporting` • `Git` • `GitHub`

---

## 6. Interview Q&A (Top 10 Technical Questions)

1. **Why is `customer_unique_id` used instead of `customer_id`?**  
   *Answer:* In the Olist architecture, `customer_id` is a transaction-level key generated per order. Relying on `customer_id` would overcount unique individuals (99,441 vs 94,983) and erroneously show a 0% repeat customer rate. `customer_unique_id` represents the actual individual across lifetime purchases, revealing the true repeat rate of 3.04%.

2. **How did you prevent cartesian fan-out and double counting in SQL?**  
   *Answer:* `order_items`, `order_payments`, and `order_reviews` all have one-to-many relationships with `orders`. Joining them simultaneously multiplies rows (e.g. 3 items x 2 payments = 6 rows), inflating revenue calculations. I created isolated analytical views (`vw_order_items_agg`, `vw_order_payments_agg`, `vw_order_reviews_agg`) pre-aggregating child records to the `order_id` grain before joining to `orders`.

3. **What was your standardized revenue metric across tools?**  
   *Answer:* Revenue is defined strictly as `SUM(item price)` on valid orders (`order_status NOT IN ('canceled', 'unavailable')` and `items_count >= 1`). Shipping freight (`freight_value`) is tracked separately. Total item revenue is R$ 13,494,400.74; GMV including freight is R$ 15,735,527.03.

4. **How did you handle missing values in logistics timestamps?**  
   *Answer:* Non-delivered orders legitimately lack delivery dates (`order_delivered_customer_date`). Imputing mean or median dates would invent false delivery events. Instead, missing timestamps were retained as NULLs and isolated using boolean flags (`is_delivered`, `is_late`). Only delivered orders with valid timestamps were evaluated for delivery SLA metrics.

5. **How did you define a late delivery?**  
   *Answer:* A delivery is late (`is_late = 1`) if `DATE(order_delivered_customer_date) > DATE(order_estimated_delivery_date)`. This was evaluated only for delivered orders with non-null estimated and actual dates (96,470 orders), yielding a 6.77% late delivery rate.

6. **What is the difference between `RANK()` and `DENSE_RANK()` in your queries?**  
   *Answer:* In category revenue ranking (Q21), `RANK()` assigns identical ranks to tied values and skips the subsequent rank numbers (e.g., 1, 2, 2, 4), whereas `DENSE_RANK()` does not leave gaps (e.g., 1, 2, 2, 3).

7. **How did you calculate Month-over-Month (MoM) revenue growth in SQL?**  
   *Answer:* I used the `LAG()` window function over ordered purchase months: `100.0 * (revenue - LAG(revenue) OVER (ORDER BY order_month)) / LAG(revenue)`. To avoid overflow from baseline edge months (e.g., December 2016 had 1 order of R$ 10.90 while Jan 2017 had R$ 120,098.27), I cast the result to `DECIMAL(12, 2)`.

8. **Why build a star schema in Power BI instead of a single flat table?**  
   *Answer:* A single flat denormalized table replicates dimension strings millions of times, bloats memory, and causes ambiguous many-to-many filter contexts. A star schema with 1-to-many single-direction relationships from dimensions (`dim_date`, `dim_customers`, `dim_products`) to facts (`fact_orders`, `fact_order_items`) ensures optimal VertiPaq compression and deterministic DAX filtering.

9. **What strategic recommendations did you derive from the delivery analysis?**  
   *Answer:* Because reviews drop from 4.29 to 2.27 stars when an order is delayed, on-time logistics is the single highest-leverage customer satisfaction driver. I recommended establishing realistic SLA buffers in remote states (e.g. Alagoas has a 21.4% late rate), implementing automated delay alerts before delivery breaches occur, and offering automated post-delay appeasement credits.

10. **What limitations does this dataset have?**  
    *Answer:* The data covers one Brazilian marketplace from 2016 to 2018; 2016 and late 2018 are partial periods; reviews are voluntary (satisfied customers may under-report unless prompted); and there is no product cost/COGS or seller margin data, so analysis is limited to top-line gross revenue.

---

## 7. 60-Second Interview Elevator Pitch
*"I led an end-to-end data analytics project on 100,000 real Brazilian e-commerce marketplace orders to solve key business problems around customer retention, logistics performance, and revenue growth. Using Python, MySQL, SQL Server, Excel, and Power BI, I engineered a star-schema model across 9 relational tables, resolving the critical distinction between per-order customer IDs and actual unique buyers.*

*My analysis revealed that while top-line revenue grew 138% year-over-year, customer retention was an acute challenge: only 3.04% of buyers returned. Crucially, I proved a direct link between supply chain performance and brand equity — late deliveries trigger an immediate 2.02-star collapse in customer review scores, with 62% resulting in 1- or 2-star ratings.*

*I packaged these findings into an executive 5-page Power BI dashboard, automated Excel workbooks, and a comprehensive business insights report with targeted SLA, retention, and merchandising recommendations."*
