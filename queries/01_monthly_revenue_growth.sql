-- Question 1: Monthly revenue and month-over-month growth
-- Assumptions:
--   * delivered orders only
--   * revenue = sum of item price (freight excluded)
--   * revenue is assigned to the month of purchase (order_purchase_timestamp)
--   * growth is shown from Feb 2017: the 2016 months are too small for meaningful percentages

WITH monthly AS (
    SELECT
        DATE_TRUNC(DATE(o.order_purchase_timestamp), MONTH) AS month,
        SUM(ot.price) AS revenue
    FROM `sql-practice-516907.olist.order_items` AS ot
    JOIN `sql-practice-516907.olist.orders` AS o
      ON ot.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY month
),
with_prev AS (
    SELECT
        month,
        revenue,
        LAG(revenue) OVER (ORDER BY month) AS prev_month_revenue
    FROM monthly
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(prev_month_revenue, 2) AS prev_month_revenue,
    ROUND((revenue - prev_month_revenue) * 100.0 / prev_month_revenue, 2) AS growth_pct
FROM with_prev
WHERE month >= '2017-02-01'
ORDER BY month;
