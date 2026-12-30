# E-Commerce Sales & Customer Analysis with SQL

SQL analysis of about 100,000 orders from the Olist Brazilian e-commerce dataset, using
BigQuery. The goal: understand what drives revenue and where the business loses customers.

## Business problem

The manager says: "Sales feel flat. What is happening, which products and regions drive
revenue, and where are we losing customers?"

## Key findings

1. **Revenue grew fast in 2017, then flattened.** Monthly revenue rose from about 234k
   (Feb 2017) to a peak of about 988k (Nov 2017), then stayed between about 826k and 978k
   from Jan to Aug 2018. Delivered orders brought in 13.2M in total.
2. **Customers rarely come back.** Only 3.0% of customers (2,801 of 93,358) ordered more than
   once.
3. **Late deliveries go with poor reviews.** About 8% of delivered orders arrived late, and
   they average a review score of 2.57, against 4.29 for on-time orders.
4. **One state dominates.** São Paulo has about 42% of delivered orders and about 38% of
   revenue. São Paulo, Rio de Janeiro and Minas Gerais together have about 67% of orders.
5. **Revenue is spread across categories.** The top 3 categories (health_beauty,
   watches_gifts, bed_bath_table) bring in about 26% of revenue, and the top 10 about 62%.
   No single category is above about 9%.
6. **A typical order is smaller than the average suggests.** The median order is worth 86.50
   against a mean of 137.04, because a few very large orders pull the mean up.

## Recommendations

1. Find where late deliveries concentrate (state, seller, category) and test improvements there.
2. Test a follow-up message or offer to bring first-time customers back.
3. Treat retention as a possible growth lever, since acquisition alone did not lift revenue in 2018.

Details, the evidence for each point and the limits of the analysis are in
[docs/04_recommendations.md](docs/04_recommendations.md). These are hypotheses to test, because
the data shows associations, not causes.

## Data

- **Source:** [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle)
- **Size:** 99,441 orders from 2016 to 2018, across 8 tables (the geolocation table was not used)
- **Data model:** the `orders` table connects all the others.

```mermaid
erDiagram
  CUSTOMERS ||--o{ ORDERS : places
  ORDERS ||--o{ ORDER_ITEMS : contains
  ORDERS ||--o{ ORDER_PAYMENTS : "paid by"
  ORDERS ||--o{ ORDER_REVIEWS : receives
  PRODUCTS ||--o{ ORDER_ITEMS : "appears in"
  SELLERS ||--o{ ORDER_ITEMS : sells
  CATEGORY_TRANSLATION ||--o{ PRODUCTS : translates
```

## Approach

1. **Understand the data and the relations between tables** ([docs/01_data_understanding.md](docs/01_data_understanding.md))
2. **Check data quality** with 12 checks ([docs/02_data_quality_checks.md](docs/02_data_quality_checks.md))
3. **Answer 6 business questions** ([docs/03_business_questions.md](docs/03_business_questions.md))
4. **Validate results:** totals reconcile across queries (orders: 96,478; revenue: 13,221,498.11)

SQL techniques used: multi-table joins, CTEs, window functions (`LAG`, `SUM() OVER`),
aggregation with `HAVING`, `COALESCE`, `CASE`, and percentiles with `APPROX_QUANTILES`.

## Data quality issues found

- 8 delivered orders have no delivery date: excluded from the delivery analysis only.
- 165 carrier dates fall before the purchase date: the carrier date is not used.
- 610 products have no category and 13 have no English translation: shown as 'unknown' or
  with their Portuguese name instead of being dropped.
- Reviews repeat per order: averaged per order before joining.
- 775 orders have no items (almost all canceled or unavailable): no effect on delivered revenue.

## Key decisions and assumptions

- **Revenue** = sum of item price for delivered orders only (97% of orders). Shipping is excluded.
- **A customer** = `customer_unique_id`, because `customer_id` changes with each order.
- **Orders** are counted with `COUNT(DISTINCT order_id)`, since an order with several items
  appears in several rows.
- **Months** are assigned by purchase date.
- **Growth rates** start in Feb 2017, because the 2016 months are too small for meaningful percentages.
- **Late** = delivered after the estimated delivery date.

## Repository structure

```
├── README.md
├── docs/
│   ├── 01_data_understanding.md
│   ├── 02_data_quality_checks.md
│   ├── 03_business_questions.md
│   └── 04_recommendations.md
└── queries/
    ├── 00_data_quality_checks.sql
    ├── 01_monthly_revenue_growth.sql
    ├── 02_top_categories.sql
    ├── 03_orders_by_state.sql
    ├── 04_repeat_customers.sql
    ├── 05_late_delivery_reviews.sql
    ├── 06_order_value_statistics.sql
    └── 07_validation_checks.sql
```

## How to reproduce

1. Download the dataset from Kaggle (link above).
2. In BigQuery, create a dataset named `olist` and load each CSV file as a table named
   `orders`, `order_items`, `customers`, `products`, `order_payments`, `order_reviews`,
   `sellers` and `category_translation`.
   - For `order_reviews`, turn on **Allow quoted newlines** and **Allow jagged rows**.
   - The header row of `category_translation` may be loaded as data, so check its first rows.
3. Replace the project ID `sql-practice-516907` in the queries with your own.
4. Run the files in `queries/`.

## Limitations

- The results show associations, not proven causes.
- The data covers about two years, so later repeat purchases are not visible.
- The reasons customers do not return were not tested.
- The data does not explain why growth slowed in 2018.
