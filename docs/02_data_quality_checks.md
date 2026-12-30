# Data quality checks

Phase 2 of the project: before trusting any number, I tested whether the data behaves the way
Phase 1 said it should. Each check records the query, the result and the decision it led to.

Table names are shortened in this log (for example, `orders` stands for
`sql-practice-516907.olist.orders`). The full, runnable queries are in
`queries/00_data_quality_checks.sql`.

## Summary

| Check | Finding | Decision |
|---|---|---|
| 1 | order_id unique (99,441) | none needed |
| 2 | 97% of orders delivered | revenue uses delivered orders only |
| 3 | NULL dates mostly expected; 8 delivered orders lack a delivery date | exclude them from the delivery analysis |
| 4 | 0 deliveries before purchase | none needed |
| 5 | 165 carrier dates before purchase | don't use the carrier date |
| 6 | no duplicate items | none needed |
| 7 | 610 products with no category | label as 'unknown' |
| 8 | 2 categories untranslated (13 products) | COALESCE to the Portuguese name |
| 9 | prices valid (0.85 to 6,735) | none needed |
| 10 | prices right-skewed (median 74.99, average 120.65) | report the median with the average |
| 11 | 775 orders without items | no effect on delivered revenue |
| 12 | review_id repeats; some orders have several reviews | average reviews per order before joining |

## Check 1: is order_id unique in orders?
- **Query:**
  SELECT COUNT(*) AS total_rows, COUNT(DISTINCT order_id) AS distinct_orders
  FROM orders;
- **Result:** 99,441 rows and 99,441 distinct orders
- **Conclusion:** no duplicate orders, no action needed

## Check 2: what order statuses exist?
- **Query:**
  SELECT order_status, COUNT(*) AS orders
  FROM orders
  GROUP BY order_status
  ORDER BY orders DESC;
- **Result:** delivered 96,478; shipped 1,107; canceled 625; unavailable 609; invoiced 314; processing 301; created 5; approved 2 (total 99,441)
- **Share of orders:** delivered 97.02%, shipped 1.11%, canceled 0.63%, unavailable 0.61%, invoiced 0.32%, processing 0.30%, created 0.01%, approved <0.01%
- **Conclusion:** revenue analysis uses order_status = 'delivered' only (97% of orders). Canceled and unavailable orders produced no revenue, and the others are not finished yet.
- **Assumption:** orders still in transit (shipped, processing, etc.) are not counted as revenue.

## Check 3: missing values in key date columns
- **Query 1:**
  SELECT COUNT(*) - COUNT(order_approved_at) AS null_approved_at,
         COUNT(*) - COUNT(order_delivered_carrier_date) AS null_delivered_carrier_date,
         COUNT(*) - COUNT(order_delivered_customer_date) AS null_delivered_customer_date
  FROM orders;
- **Result:** order_approved_at 160 NULLs; order_delivered_carrier_date 1,783; order_delivered_customer_date 2,965 (out of 99,441 orders)
- **Query 2 (to see which orders):**
  SELECT order_status, COUNT(*) - COUNT(order_delivered_customer_date) AS nulls_delivered_customer
  FROM orders
  GROUP BY order_status;
- **Breakdown:** every order in a not-yet-delivered status (approved, created, invoiced, processing, shipped, unavailable) has a NULL delivery date, which is expected. 619 of the 625 canceled orders also have one. 8 orders with status 'delivered' have no delivery date, which is a data inconsistency.
- **Conclusion:** the NULLs are mostly expected. The 8 delivered orders without a date are kept for revenue but excluded from the delivery analysis in Question 5. No date was invented for them.

## Check 4: impossible dates (delivery before purchase)
- **Query:**
  SELECT COUNT(*) AS earlier
  FROM orders
  WHERE order_status = 'delivered'
    AND order_delivered_customer_date < order_purchase_timestamp;
- **Result:** 0 orders
- **Conclusion:** no delivered order arrives before it was purchased. The 8 delivered orders with a NULL delivery date are not covered by this check (see Check 3), because comparisons with NULL are skipped.

## Check 5: carrier date earlier than purchase date
- **Query:**
  SELECT COUNT(*) AS earlier
  FROM orders
  WHERE order_status = 'delivered'
    AND order_delivered_carrier_date < order_purchase_timestamp;
- **Result:** 165 delivered orders (about 0.17%)
- **Gap distribution** (purchase time minus carrier time): up to 1 hour: 124; 1 to 24 hours: 39; 1 to 7 days: 1; more than 7 days: 1 (the largest gap is about 171 days)
- **Worst cases:** in the 5 orders with the largest gaps, the customer delivery date is plausible (4 to 14 days after purchase), so the carrier date is the only wrong field. The worst order has a carrier date of January for a July purchase.
- **Conclusion:** 163 of 165 are small gaps (under a day), consistent with a recording or timing glitch (the cause is not confirmed). Two orders are clearly wrong. The orders are kept because revenue and the delivery analysis do not use the carrier date. order_delivered_carrier_date is excluded from the analysis.
- **Note:** the average gap (about 26 hours) is distorted by one outlier, so the median is a better summary.

## Check 6: duplicate rows in order_items
- **Query:**
  SELECT order_id, order_item_id, COUNT(*)
  FROM order_items
  GROUP BY order_id, order_item_id
  HAVING COUNT(*) > 1;
- **Result:** no rows returned
- **Conclusion:** order_id + order_item_id is a valid unique key. No duplicate item rows, so no action needed. Revenue from this table is not inflated by duplicates.

## Check 7: products without a category
- **Query:**
  SELECT COUNT(*) - COUNT(product_category_name) AS null_category,
         ROUND((COUNT(*) - COUNT(product_category_name)) * 100.0 / COUNT(*), 2) AS null_category_percentage
  FROM products;
- **Result:** 610 products (about 1.85% of 32,951) have no category
- **Conclusion:** a small share. These products are shown as 'unknown' (using COALESCE) in the category analysis instead of being dropped.

## Check 8: categories without an English translation
- **Query:**
  SELECT p.product_category_name, COUNT(*) AS products
  FROM products AS p
  LEFT JOIN category_translation AS ct ON p.product_category_name = ct.product_category_name
  WHERE ct.product_category_name IS NULL AND p.product_category_name IS NOT NULL
  GROUP BY p.product_category_name;
- **Result:** 2 categories have no translation, covering 13 products: portateis_cozinha_e_preparadores_de_alimentos (10 products) and pc_gamer (3 products)
- **Conclusion:** a very small gap (about 0.04% of products). Queries use LEFT JOIN and COALESCE, so these products show their Portuguese name, and products with no category show 'unknown', instead of being dropped.

## Check 9: price values in order_items
- **Query:**
  SELECT MIN(price), MAX(price), ROUND(AVG(price), 2), COUNTIF(price <= 0)
  FROM order_items;
- **Result:** min 0.85; max 6,735.00; average 120.65; 0 rows with a price of zero or below
- **Conclusion:** no impossible prices. The maximum is about 56 times the average, so a few expensive items may distort the mean (examined in Check 10).

## Check 10: price distribution
- **Query:**
  SELECT ROUND(APPROX_QUANTILES(price, 100)[OFFSET(25)], 2) AS q1_price,
         ROUND(APPROX_QUANTILES(price, 100)[OFFSET(50)], 2) AS median_price,
         ROUND(APPROX_QUANTILES(price, 100)[OFFSET(75)], 2) AS q3_price
  FROM order_items;
- **Result:** Q1 39.90; median 74.99; Q3 134.90 (average 120.65, maximum 6,735.00)
- **Conclusion:** the price distribution is right-skewed. A few expensive items pull the average above the median, so reports show the median alongside the average and use it to describe a typical item. No prices are removed, because the expensive items look like legitimate products.

## Check 11: orders without items
- **Query:**
  SELECT o.order_status, COUNT(*) AS nb_orders_without_items
  FROM orders AS o
  LEFT JOIN order_items AS ot ON o.order_id = ot.order_id
  WHERE ot.order_item_id IS NULL
  GROUP BY o.order_status;
- **Result:** 775 orders have no items: unavailable 603, canceled 164, created 5, invoiced 2, shipped 1
- **Conclusion:** about 99% are unavailable or canceled, as expected. 8 orders are unexplained (one is 'shipped'). No delivered order lacks items, so revenue on delivered orders is not affected.

## Check 12: duplicates in order_reviews
- **Query:**
  SELECT COUNT(*) AS review_rows, COUNT(DISTINCT review_id) AS distinct_review_ids,
         COUNT(DISTINCT order_id) AS distinct_orders
  FROM order_reviews;
- **Result:** 99,224 rows; 98,410 distinct review_id; 98,673 distinct order_id
- **Conclusion:** review_id repeats and some orders have several review rows. Reviews are averaged per order before any join (used in Question 5).

## Decisions carried into the analysis

- Revenue = sum of item `price` for delivered orders only (freight excluded).
- A customer is identified by `customer_unique_id`.
- Orders with no delivery date (8) are excluded from the delivery analysis only.
- `order_delivered_carrier_date` is not used.
- Product categories use the English name, else the Portuguese name, else 'unknown'.
- Reviews are averaged per order before joining.










