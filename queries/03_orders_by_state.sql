-- Question 3: Orders, revenue and average order value (AOV) by customer state
-- Assumptions:
--   * delivered orders only
--   * revenue = sum of item price (freight excluded)
--   * orders are counted as DISTINCT order_id, because an order can have several items
--   * AOV = revenue / number of orders

SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS nb_orders,
    ROUND(SUM(ot.price), 2) AS revenue,
    ROUND(SUM(ot.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM `sql-practice-516907.olist.order_items` AS ot
JOIN `sql-practice-516907.olist.orders` AS o
  ON ot.order_id = o.order_id
JOIN `sql-practice-516907.olist.customers` AS c
  ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY nb_orders DESC;
