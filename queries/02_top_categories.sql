-- Question 2: Top 10 product categories by revenue, with share of total revenue
-- Assumptions:
--   * delivered orders only
--   * revenue = sum of item price (freight excluded)
--   * category = English name, else Portuguese name, else 'unknown'
--     (2 categories have no translation; 610 products have no category)
--   * the share is calculated over ALL categories, because window functions run before LIMIT

SELECT
    COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
    ROUND(SUM(ot.price), 2) AS revenue,
    ROUND(SUM(ot.price) * 100.0 / SUM(SUM(ot.price)) OVER(), 2) AS revenue_share_pct
FROM `sql-practice-516907.olist.orders` AS o
JOIN `sql-practice-516907.olist.order_items` AS ot
  ON o.order_id = ot.order_id
JOIN `sql-practice-516907.olist.products` AS p
  ON p.product_id = ot.product_id
LEFT JOIN `sql-practice-516907.olist.category_translation` AS ct
  ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;
