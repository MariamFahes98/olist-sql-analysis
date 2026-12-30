-- Question 4: Repeat customer rate
-- Assumptions:
--   * delivered orders only
--   * a customer is a real person, identified by customer_unique_id
--     (customer_id is created per order, so it cannot identify a person)
--   * a repeat customer has 2 or more delivered orders

WITH orders_per_customer AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM `sql-practice-516907.olist.orders` AS o
    JOIN `sql-practice-516907.olist.customers` AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_customers,
    COUNTIF(order_count > 1) AS repeat_customers,
    ROUND(COUNTIF(order_count > 1) * 100.0 / COUNT(*), 2) AS repeat_rate_pct
FROM orders_per_customer;
