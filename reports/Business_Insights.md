# Business Insights

_All numbers are computed from the processed Olist data by notebook 04. Measured findings and hypotheses are labelled separately._

## KPI summary

| KPI | Value |
|---|---|
| Total orders (valid) | 98,199 |
| Total orders (all statuses) | 99,441 |
| Total revenue (item price, R$) | 13,494,400.74 |
| Total freight (R$) | 2,241,126.29 |
| Average order value (R$) | 137.42 |
| Unique customers (valid orders) | 94,983 |
| Average review score (order level) | 4.117 |
| Late delivery rate (% of delivered) | 6.77 |
| Average delivery time (days) | 12.56 |
| Repeat customer rate (%) | 3.04 |
| Cancelled orders (% of all orders) | 0.629 |
| First purchase date | 2016-09-04 |
| Last purchase date | 2018-10-17 |

## Q1. Which months generate the highest revenue?

**Analysis method:** Aggregated valid-order item revenue by purchase month; ranked months. Also averaged revenue by calendar month across full-coverage months to check seasonality.

**Actual result (measured):** The highest-revenue month is 2017-11 (R$ 1,003,862). Like-for-like growth 2017->2018 over 8 shared months: 138.3%. Months with low order counts are excluded from growth statements.

**Recommendation (proposal to validate):** Plan inventory, courier capacity and campaigns ahead of the peak months shown in the data; test whether peaks align with known sales events.

**Hypothesis (NOT tested):** Peak months may be driven by promotional events or platform growth rather than pure seasonality; with <= 2 years of data seasonality cannot be separated from growth.

## Q2. Which product categories generate the most revenue?

**Analysis method:** Summed item price by English category for valid orders; computed revenue share and cumulative share (Pareto).

**Actual result (measured):** 'health_beauty' is the largest category (9.31% of revenue). The top 5 categories hold 39.82%; 18 of 74 categories are needed to reach 80% of revenue.

**Recommendation (proposal to validate):** Protect availability, pricing and seller quality in the top categories; review long-tail categories for pruning or bundling.

**Hypothesis (NOT tested):** Concentration may reflect marketing focus or seller base rather than customer demand.

## Q3. Which states contribute the most orders?

**Analysis method:** Counted valid orders by customer state; computed share of orders and of revenue.

**Actual result (measured):** 'SP' contributes 41.88% of orders; the top 3 states account for 66.52% of 98,199 orders across 27 states.

**Recommendation (proposal to validate):** Prioritise logistics and marketing investment where volume is concentrated, and assess under-served states for growth potential.

**Hypothesis (NOT tested):** Low order counts in other states may reflect delivery cost/time (see Q7) rather than lack of demand.

## Q4. Which payment methods are most popular?

**Analysis method:** Counted distinct valid orders using each method and summed payment value. Orders may use several methods, so order shares can exceed 100% in total.

**Actual result (measured):** 'credit_card' is used in 77.00% of orders and carries 78.47% of payment value. 66.87% of credit-card payments use more than 1 installment.

**Recommendation (proposal to validate):** Keep the dominant method frictionless; evaluate installment offers where they correlate with higher payment values.

**Hypothesis (NOT tested):** Installments may enable higher-ticket purchases, but the data shows association with payment size only, not causation.

## Q5. What percentage of customers make repeat purchases?

**Analysis method:** Counted valid orders per real person (customer_unique_id, NOT customer_id); repeat = 2+ valid orders.

**Actual result (measured):** 3.04% of 94,983 customers bought more than once. Repeat customers generate 5.56% of customer revenue.

**Recommendation (proposal to validate):** Treat the repeat rate as the primary retention KPI and set a measurable target; build post-purchase journeys for one-time buyers.

**Hypothesis (NOT tested):** A low repeat rate can reflect marketplace behaviour (customers buy from different sellers/ categories) or tracking limits; the data cannot tell which.

## Q6. What is the average order value?

**Analysis method:** AOV = total item revenue / number of valid orders. Also median order value and AOV by state (min 100 orders).

**Actual result (measured):** AOV is R$ 137.42 (median R$ 86.90); the mean is above the median when a few large orders pull it up. AOV across states ranges from R$ 126 to R$ 216 (states with >= 100 orders).

**Recommendation (proposal to validate):** Test bundles, free-shipping thresholds and cross-sell prompts to lift AOV; track AOV and conversion together.

**Hypothesis (NOT tested):** Higher AOV in some states may reflect different product mix or shipping thresholds.

## Q7. What is the late delivery percentage?

**Analysis method:** Late = delivered DATE later than estimated DATE, among delivered orders with usable dates; broken down by state (min 100 delivered orders).

**Actual result (measured):** 6.77% of 96,470 delivered orders arrived after the estimated date. Average delivery took 12.6 days vs 23.7 promised. Highest late rate: 'AL' (21.41%); lowest: 'AM' (2.76%).

**Recommendation (proposal to validate):** Target the worst-performing regions/sellers with courier reviews or more realistic delivery estimates.

**Hypothesis (NOT tested):** Whether lateness comes from carriers, sellers' dispatch time or over-optimistic estimates cannot be separated with these columns alone.

## Q8. How do delivery delays affect customer reviews?

**Analysis method:** Compared average review score for on-time vs late orders and by delay bucket; Spearman correlation between delay days and score. Association only.

**Actual result (measured):** Late orders average 2.27 stars vs 4.29 for on-time orders (gap 2.02). 62.4% of late orders get 1-2 stars vs 9.2% of on-time orders. Spearman correlation between delay days and score: -0.18.

**Recommendation (proposal to validate):** Treat on-time delivery as a review-score lever: proactive delay notifications, realistic estimates, compensation for severely late orders.

**Hypothesis (NOT tested):** Lateness probably lowers satisfaction, but other factors (product quality, wrong items) also affect reviews and are correlated with lateness in ways this dataset cannot isolate.

## Q9. Which categories need business improvement?

**Analysis method:** Among categories with >= 200 orders, ranked by average order-level review score (one row per category-order), with late-delivery rate and revenue share for context.

**Actual result (measured):** Among 44 categories with enough volume, the lowest rated is 'office_furniture' at 3.62 stars (overall 4.12). The five lowest-rated categories together hold 4.59% of revenue.

**Recommendation (proposal to validate):** Investigate the lowest-rated high-revenue categories first: read review comments, check seller quality and delivery performance, and set category-level quality targets.

**Hypothesis (NOT tested):** Low ratings may come from product quality, wrong expectations, sizing/fit issues or delivery - review text analysis would be needed to confirm.

## Q10. What strategies could improve customer retention and revenue?

**Analysis method:** Measured the repeat rate by the customer's FIRST-order review score and first-order lateness, the time to a second order, and the revenue share of repeat customers.

**Actual result (measured):** Repeat rate is 3.06% after an on-time first order vs 2.54% after a late one. Repeat rate by first-order rating: 1-2 stars: 2.80%; 2-3 stars: 3.06%; 3-4 stars: 2.82%; 4-5 stars: 3.16%. Customers who return do so after a median of 28 days.

**Recommendation (proposal to validate):** Hypothesis-driven actions to TEST (A/B): (1) fix delivery reliability for first orders; (2) follow-up offers timed near the median time-to-second-order; (3) recover low-rated first orders quickly (service contact/voucher); (4) loyalty or subscription incentives for categories with natural repurchase; (5) raise AOV with bundles/free-shipping thresholds.

**Hypothesis (NOT tested):** All five strategies are hypotheses. The data shows associations between first-order experience and repeat behaviour, not that improving them would cause more repeat purchases.
