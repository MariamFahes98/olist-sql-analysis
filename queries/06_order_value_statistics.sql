-- Question 6: Descriptive statistics of order value
-- Assumptions:
--   * delivered orders only
--   * order value = sum of item price per order (freight excluded)
--   * statistics are computed per order, so the CTE collapses items to one row per order

WITH order_values AS (
    SELECT
        o.order_id,
        SUM(ot.price) AS order_value
    FROM `sql-practice-516907.olist.orders` AS o
    JOIN `sql-practice-516907.olist.order_items` AS ot
      ON o.order_id = ot.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id
)
SELECT
    COUNT(*) AS nb_orders,
    ROUND(AVG(order_value), 2) AS mean_value,
    ROUND(STDDEV(order_value), 2) AS std_dev,
    ROUND(MIN(order_value), 2) AS min_value,
    ROUND(APPROX_QUANTILES(order_value, 100)[OFFSET(25)], 2) AS q1_value,
    ROUND(APPROX_QUANTILES(order_value, 100)[OFFSET(50)], 2) AS median_value,
    ROUND(APPROX_QUANTILES(order_value, 100)[OFFSET(75)], 2) AS q3_value,
    ROUND(MAX(order_value), 2) AS max_value
FROM order_values;
