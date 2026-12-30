# Business questions

Phase 3 of the project: six questions a manager of an online store would ask, answered with SQL.
Each entry records the rules I applied, the result, what it means, and how I validated it.
The SQL for each question is in the `queries/` folder.

## Rules used in every question

These rules come from the data quality checks (see `02_data_quality_checks.md`):

- Only **delivered** orders count as revenue (97% of orders).
- **Revenue** = sum of item `price`; shipping (`freight_value`) is excluded.
- A **customer** is a real person, identified by `customer_unique_id`.
- Orders are counted with `COUNT(DISTINCT order_id)`, because an order with several items appears in several rows of `order_items`.

## Question 1: monthly revenue and growth
- **Query:** `queries/01_monthly_revenue_growth.sql`
- **Rules:** delivered orders only; revenue = sum of price (freight excluded); month = month of purchase
- **Result:** revenue grew from about 234k (Feb 2017) to a peak of about 988k (Nov 2017). From Jan to Aug 2018 it stayed between about 826k and 978k.

| Month | Revenue | Growth vs. previous month |
|---|---|---|
| 2017-02 | 234,223.40 | 109.51% |
| 2017-03 | 359,198.85 | 53.36% |
| 2017-04 | 340,669.68 | -5.16% |
| 2017-05 | 489,338.25 | 43.64% |
| 2017-06 | 421,923.37 | -13.78% |
| 2017-07 | 481,604.52 | 14.15% |
| 2017-08 | 554,699.70 | 15.18% |
| 2017-09 | 607,399.67 | 9.50% |
| 2017-10 | 648,247.65 | 6.73% |
| 2017-11 | 987,765.37 | 52.37% |
| 2017-12 | 726,033.19 | -26.50% |
| 2018-01 | 924,645.00 | 27.36% |
| 2018-02 | 826,437.13 | -10.62% |
| 2018-03 | 953,356.25 | 15.36% |
| 2018-04 | 973,534.09 | 2.12% |
| 2018-05 | 977,544.69 | 0.41% |
| 2018-06 | 856,077.86 | -12.43% |
| 2018-07 | 867,953.46 | 1.39% |
| 2018-08 | 838,576.64 | -3.38% |

- **Finding:** month-over-month growth stalled in 2018, although Aug 2018 is still about 51% above Aug 2017. Nov 2017 shows a 52% jump followed by -26.5% in Dec; the cause is not confirmed by the data.
- **Notes:** growth is shown from Feb 2017, because the 2016 months are too small for meaningful percentages (Sep and Dec 2016 are almost empty, and Nov 2016 has no delivered orders). No month is missing between Feb 2017 and Aug 2018.
- **Validation:** sum of monthly revenue = sum of category revenue = total revenue of delivered orders = 13,221,498.11. No revenue was lost or double-counted.

## Question 2: top 10 categories by revenue
- **Query:** `queries/02_top_categories.sql`
- **Rules:** delivered orders only; revenue = sum of price (freight excluded); category = English name, else Portuguese name, else 'unknown'
- **Result:** top 3 are health_beauty (1.23M), watches_gifts (1.17M) and bed_bath_table (1.02M). The top 10 bring in about 8.25M of 13.22M.

| Category | Revenue | Share of total revenue |
|---|---|---|
| health_beauty | 1,233,131.72 | about 9.3% |
| watches_gifts | 1,166,176.98 | 8.82% |
| bed_bath_table | 1,023,434.76 | 7.74% |
| sports_leisure | 954,852.55 | 7.22% |
| computers_accessories | 888,724.61 | 6.72% |
| furniture_decor | 711,927.69 | 5.38% |
| housewares | 615,628.69 | 4.66% |
| cool_stuff | 610,204.10 | 4.62% |
| auto | 578,966.65 | 4.38% |
| toys | 471,286.48 | 3.56% |

- **Finding:** the top two categories are nearly tied; the top category earns about 2.6 times the 10th. The top 3 categories bring in about 25.9% of revenue and the top 10 about 62.4%. No category is above about 9.3%, so concentration is moderate.
- **Validation:** sum of categories = sum of months = total revenue = 13,221,498.11. The LEFT JOIN and COALESCE kept the products with no category or no translation.

## Question 3: orders and average order value by state
- **Query:** `queries/03_orders_by_state.sql`
- **Rules:** delivered orders only; revenue = sum of price (freight excluded); orders counted as distinct order_id; average order value (AOV) = revenue / orders
- **Result (top 5 states by number of orders):**

| State | Orders | Revenue | AOV |
|---|---|---|---|
| SP | 40,501 | 5,067,633.16 | 125.12 |
| RJ | 12,350 | 1,759,651.13 | 142.48 |
| MG | 11,354 | 1,552,481.83 | 136.73 |
| RS | 5,345 | 728,897.47 | 136.37 |
| PR | 4,923 | 666,063.51 | 135.30 |

- **Finding:** SP has about 42% of all delivered orders and about 38% of revenue; SP, RJ and MG together have about 67% of orders and 63% of revenue. AOV is similar across the top states (125 to 152). SP has the most orders but the lowest AOV of the top 10; BA has the highest (151.59).
- **Notes:** states with few orders may show unstable AOV values. The causes of the differences were not tested.
- **Validation:** sum of orders across states = 96,478 (delivered orders); sum of revenue = 13,221,498.11 (matches the validated total).

## Question 4: repeat customer rate
- **Query:** `queries/04_repeat_customers.sql`
- **Rules:** delivered orders only; customer = customer_unique_id; repeat customer = 2 or more delivered orders
- **Result:** 93,358 customers, 2,801 repeat customers, repeat rate 3.0%
- **Finding:** about 97% of customers bought only once in the period covered by the data.
- **Notes:** the data spans about two years, so later repeat purchases are not visible. The reasons customers do not return were not tested here.
- **Validation:** distinct customer_unique_id among delivered orders = 93,358 (matches); fewer than the 96,478 delivered orders, as expected.

## Question 5: late deliveries and review scores
- **Query:** `queries/05_late_delivery_reviews.sql`
- **Rules:** delivered orders with a delivery date; late = delivered after the estimated delivery date; reviews averaged per order first (an order can have several review rows)
- **Result:**

| Delivery | Orders | Orders with a review | Average review score |
|---|---|---|---|
| On time | 88,644 | 88,163 | 4.29 |
| Late | 7,826 | 7,661 | 2.57 |

- **Finding:** about 8% of delivered orders were late, and late orders score about 1.7 points lower. This is an association; the data does not show the cause.
- **Notes:** the 8 delivered orders without a delivery date are excluded. 646 of the 96,470 orders analysed (about 0.7%) have no review: 165 late and 481 on time.
- **Validation:** 7,826 + 88,644 = 96,470 = 96,478 delivered orders minus 8 without a delivery date.

## Question 6: descriptive statistics of order value
- **Query:** `queries/06_order_value_statistics.sql`
- **Rules:** delivered orders only; order value = sum of item price per order (freight excluded)
- **Result:**

| Statistic | Value |
|---|---|
| Orders | 96,478 |
| Mean | 137.04 |
| Median | 86.50 |
| Standard deviation | 209.05 |
| Q1 (25th percentile) | 45.90 |
| Q3 (75th percentile) | 149.90 |
| Minimum | 0.85 |
| Maximum | 13,440.00 |

- **Finding:** the distribution is right-skewed. The mean is about 58% above the median, and the standard deviation is about 1.5 times the mean. Reports should use the median to describe a typical order.
- **Notes:** order values are slightly higher than item prices (median 74.99, mean 120.65), which is consistent with some orders containing several items. The largest orders were not removed.
- **Validation:** 96,478 orders = number of delivered orders; mean x orders is about 13.22M = validated total revenue.