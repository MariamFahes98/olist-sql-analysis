-- Question 5: Late deliveries vs. review scores
-- Assumptions:
--   * delivered orders only; the 8 delivered orders with no delivery date are excluded
--   * late = delivered after the estimated delivery date
--   * reviews are averaged per order first, because an order can have several review rows
--     (99,224 review rows for 98,673 distinct orders)

WITH reviews AS (
    SELECT
        order_id,
        AVG(review_score) AS review_score
    FROM `sql-practice-516907.olist.order_reviews`
    GROUP BY order_id
),
delivery AS (
    SELECT
        order_id,
        CASE
            WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 'late'
            ELSE 'on time'
        END AS delivery_status
    FROM `sql-practice-516907.olist.orders`
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
)
SELECT
    d.delivery_status,
    COUNT(DISTINCT d.order_id) AS orders_total,
    COUNT(r.order_id) AS orders_with_review,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM delivery AS d
LEFT JOIN reviews AS r
  ON r.order_id = d.order_id
GROUP BY d.delivery_status;
