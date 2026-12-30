-- Phase 2: Data quality checks (run each query separately)
-- Replace the project ID (sql-practice-516907) with your own if it differs.

-- Check 1: is order_id unique in orders?
-- Expected: both numbers equal (99,441)
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_orders
FROM `sql-practice-516907.olist.orders`;

-- Check 2: order statuses and their share of all orders
SELECT
    order_status,
    COUNT(*) AS orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS orders_percentage
FROM `sql-practice-516907.olist.orders`
GROUP BY order_status
ORDER BY orders DESC;

-- Check 3a: missing values in the key date columns
SELECT
    COUNT(*) - COUNT(order_approved_at) AS null_approved_at,
    COUNT(*) - COUNT(order_delivered_carrier_date) AS null_delivered_carrier_date,
    COUNT(*) - COUNT(order_delivered_customer_date) AS null_delivered_customer_date
FROM `sql-practice-516907.olist.orders`;

-- Check 3b: which statuses have a missing customer delivery date?
-- Finding: 8 orders with status 'delivered' have no delivery date
SELECT
    order_status,
    COUNT(*) - COUNT(order_delivered_customer_date) AS nulls_delivered_customer
FROM `sql-practice-516907.olist.orders`
GROUP BY order_status;

-- Check 4: delivered orders that arrive before they were purchased
-- Expected: 0
SELECT COUNT(*) AS earlier
FROM `sql-practice-516907.olist.orders`
WHERE order_status = 'delivered'
  AND order_delivered_customer_date < order_purchase_timestamp;

-- Check 5a: delivered orders handed to the carrier before the purchase
-- Finding: 165 orders
SELECT COUNT(*) AS earlier
FROM `sql-practice-516907.olist.orders`
WHERE order_status = 'delivered'
  AND order_delivered_carrier_date < order_purchase_timestamp;

-- Check 5b: how large are these gaps?
WITH gaps AS (
    SELECT
        TIMESTAMP_DIFF(order_purchase_timestamp, order_delivered_carrier_date, MINUTE) AS gap_minutes
    FROM `sql-practice-516907.olist.orders`
    WHERE order_status = 'delivered'
      AND order_delivered_carrier_date < order_purchase_timestamp
)
SELECT
    CASE
        WHEN gap_minutes <= 60 THEN '1. up to 1 hour'
        WHEN gap_minutes <= 1440 THEN '2. 1 to 24 hours'
        WHEN gap_minutes <= 10080 THEN '3. 1 to 7 days'
        ELSE '4. more than 7 days'
    END AS gap_group,
    COUNT(*) AS orders
FROM gaps
GROUP BY gap_group
ORDER BY gap_group;

-- Check 6: duplicate rows in order_items (key = order_id + order_item_id)
-- Expected: no rows returned
SELECT order_id, order_item_id, COUNT(*) AS nb_rows
FROM `sql-practice-516907.olist.order_items`
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;

-- Check 7: products without a category
-- Finding: 610 products (about 1.85%)
SELECT
    COUNT(*) - COUNT(product_category_name) AS null_category,
    ROUND((COUNT(*) - COUNT(product_category_name)) * 100.0 / COUNT(*), 2) AS null_category_percentage
FROM `sql-practice-516907.olist.products`;

-- Check 8: product categories with no English translation
-- Finding: 2 categories, 13 products
SELECT
    p.product_category_name,
    COUNT(*) AS products
FROM `sql-practice-516907.olist.products` AS p
LEFT JOIN `sql-practice-516907.olist.category_translation` AS ct
  ON p.product_category_name = ct.product_category_name
WHERE ct.product_category_name IS NULL
  AND p.product_category_name IS NOT NULL
GROUP BY p.product_category_name
ORDER BY products DESC;

-- Check 9: price values in order_items
-- Finding: min 0.85, max 6,735.00, average 120.65, no price <= 0
SELECT
    MIN(price) AS min_price,
    MAX(price) AS max_price,
    ROUND(AVG(price), 2) AS avg_price,
    COUNTIF(price <= 0) AS wrong_price
FROM `sql-practice-516907.olist.order_items`;

-- Check 10: price distribution (median vs. average)
-- Finding: Q1 39.90, median 74.99, Q3 134.90 -> right-skewed
SELECT
    ROUND(APPROX_QUANTILES(price, 100)[OFFSET(25)], 2) AS q1_price,
    ROUND(APPROX_QUANTILES(price, 100)[OFFSET(50)], 2) AS median_price,
    ROUND(APPROX_QUANTILES(price, 100)[OFFSET(75)], 2) AS q3_price
FROM `sql-practice-516907.olist.order_items`;

-- Check 11: orders that have no items, by status
-- Finding: 775 orders, 99% unavailable or canceled
SELECT
    o.order_status,
    COUNT(*) AS nb_orders_without_items
FROM `sql-practice-516907.olist.orders` AS o
LEFT JOIN `sql-practice-516907.olist.order_items` AS ot
  ON o.order_id = ot.order_id
WHERE ot.order_item_id IS NULL
GROUP BY o.order_status
ORDER BY nb_orders_without_items DESC;

-- Check 12: duplicates in order_reviews
-- Finding: 99,224 rows; 98,410 distinct review_id; 98,673 distinct order_id
SELECT
    COUNT(*) AS review_rows,
    COUNT(DISTINCT review_id) AS distinct_review_ids,
    COUNT(DISTINCT order_id) AS distinct_orders
FROM `sql-practice-516907.olist.order_reviews`;
