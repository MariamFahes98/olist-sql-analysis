-- Phase 4: Validation checks (run each query separately)
-- Goal: confirm that joins did not lose or double-count anything.

-- Validation A: revenue reconciles across questions 1, 2 and the overall total
-- Expected: all three numbers identical (13,221,498.11)
WITH category_revenue AS (
    SELECT
        COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
        SUM(ot.price) AS revenue
    FROM `sql-practice-516907.olist.orders` AS o
    JOIN `sql-practice-516907.olist.order_items` AS ot
      ON o.order_id = ot.order_id
    JOIN `sql-practice-516907.olist.products` AS p
      ON p.product_id = ot.product_id
    LEFT JOIN `sql-practice-516907.olist.category_translation` AS ct
      ON p.product_category_name = ct.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY category
),
monthly AS (
    SELECT
        DATE_TRUNC(DATE(o.order_purchase_timestamp), MONTH) AS month,
        SUM(ot.price) AS revenue
    FROM `sql-practice-516907.olist.order_items` AS ot
    JOIN `sql-practice-516907.olist.orders` AS o
      ON ot.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY month
)
SELECT
    (SELECT ROUND(SUM(revenue), 2) FROM category_revenue) AS sum_of_categories,
    (SELECT ROUND(SUM(revenue), 2) FROM monthly) AS sum_of_months,
    (SELECT ROUND(SUM(ot.price), 2)
     FROM `sql-practice-516907.olist.order_items` AS ot
     JOIN `sql-practice-516907.olist.orders` AS o
       ON ot.order_id = o.order_id
     WHERE o.order_status = 'delivered') AS total_revenue;

-- Validation B: orders and revenue by state reconcile with the totals
-- Expected: total_orders = 96,478 and total_revenue = 13,221,498.11
WITH by_state AS (
    SELECT
        c.customer_state,
        COUNT(DISTINCT o.order_id) AS nb_orders,
        SUM(ot.price) AS revenue
    FROM `sql-practice-516907.olist.order_items` AS ot
    JOIN `sql-practice-516907.olist.orders` AS o
      ON ot.order_id = o.order_id
    JOIN `sql-practice-516907.olist.customers` AS c
      ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_state
)
SELECT
    SUM(nb_orders) AS total_orders,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM by_state;

-- Validation C: customers counted in question 4
-- Expected: 93,358, lower than the 96,478 delivered orders
SELECT COUNT(DISTINCT c.customer_unique_id) AS distinct_customers
FROM `sql-practice-516907.olist.orders` AS o
JOIN `sql-practice-516907.olist.customers` AS c
  ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered';

-- Validation D: order groups in question 5
-- Expected: late + on time = 96,470 (96,478 delivered minus 8 without a delivery date)
SELECT
    COUNT(*) AS orders_with_delivery_date
FROM `sql-practice-516907.olist.orders`
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;
