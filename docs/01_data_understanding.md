# Data understanding

Phase 1 of the project: before running any analysis, I documented what each table contains
and how the tables connect.

## Dataset

- **Source:** Olist Brazilian E-Commerce Public Dataset (Kaggle)
- **Loaded into:** BigQuery, dataset `olist`
- **Tables used (8):** orders, order_items, customers, products, order_payments,
  order_reviews, sellers, category_translation
- **Not loaded:** geolocation, because the analysis does not use it

| Table | Rows |
|---|---|
| orders | 99,441 |
| order_items | 112,650 |
| customers | 99,441 |
| products | 32,951 |
| order_payments | 103,886 |
| order_reviews | 99,224 |
| sellers | 3,095 |
| category_translation | 71 categories (72 rows, see the note under that table) |

## How the tables connect

The `orders` table is the center. Every other transactional table connects to it through
`order_id` (or `customer_id`).

```mermaid
erDiagram
  CUSTOMERS ||--o{ ORDERS : places
  ORDERS ||--o{ ORDER_ITEMS : contains
  ORDERS ||--o{ ORDER_PAYMENTS : "paid by"
  ORDERS ||--o{ ORDER_REVIEWS : receives
  PRODUCTS ||--o{ ORDER_ITEMS : "appears in"
  SELLERS ||--o{ ORDER_ITEMS : sells
  CATEGORY_TRANSLATION ||--o{ PRODUCTS : translates
  CUSTOMERS {
    string customer_id PK
    string customer_unique_id
    string customer_state
  }
  ORDERS {
    string order_id PK
    string customer_id FK
    string order_status
    timestamp order_purchase_timestamp
  }
  ORDER_ITEMS {
    string order_id PK, FK
    int order_item_id PK
    string product_id FK
    string seller_id FK
    float price
    float freight_value
  }
  ORDER_PAYMENTS {
    string order_id PK, FK
    int payment_sequential PK
  }
  ORDER_REVIEWS {
    string review_id
    string order_id FK
    int review_score
  }
  PRODUCTS {
    string product_id PK
    string product_category_name FK
  }
  SELLERS {
    string seller_id PK
  }
  CATEGORY_TRANSLATION {
    string product_category_name PK
    string product_category_name_english
  }
```

The keys are the intended design. BigQuery does not enforce primary or foreign keys, so
uniqueness was verified in the quality checks (see `02_data_quality_checks.md`).

## Table notes

### Table: orders
- **One row represents:** one customer order
- **Key column:** order_id (unique for each order)
- **Links to other tables:**
  - customer_id links to customers
  - order_id is used by order_items, order_payments and order_reviews
- **Notes:** 97% of orders have the status "delivered"; 775 orders have no item rows,
  and one order has no payment row

### Table: customers
- **One row represents:** one customer record, created for one order (the same person can appear in several rows)
- **Key column:** customer_id (unique in every row)
- **Links to other tables:**
  - customer_id links to orders
- **Notes:** customer_id is created per order. customer_unique_id identifies the real person
  and repeats across rows for repeat customers, so it is used to count customers

### Table: products
- **One row represents:** one product in the catalog
- **Key column:** product_id (unique for each product)
- **Links to other tables:**
  - product_category_name links to category_translation
  - product_id is used by order_items
- **Notes:** category names are in Portuguese; 610 products (about 1.85%) have no category;
  2 categories (13 products) have no English translation

### Table: order_items
- **One row represents:** one item inside one order
- **Key column:** order_id + order_item_id together (order_id alone repeats when an order has several items)
- **Links to other tables:**
  - order_id links to orders
  - product_id links to products
  - seller_id links to sellers
- **Notes:** this is the table for revenue (price) and shipping cost (freight_value);
  112,650 item rows cover 98,666 distinct orders, so about 775 orders have no item rows.
  An order with several items appears in several rows, and the table has no quantity column

### Table: order_payments
- **One row represents:** one payment entry for one order (an order can be paid in several parts, e.g. card + voucher)
- **Key column:** order_id + payment_sequential together (order_id alone repeats when an order has several payments)
- **Links to other tables:**
  - order_id links to orders
- **Notes:** 103,886 payment rows for about 99,440 orders; one order has no payment row

### Table: order_reviews
- **One row represents:** one review record for one order
- **Key column:** none is clean on its own. review_id repeats (98,410 distinct values in 99,224 rows) and order_id repeats (98,673 distinct). The pair review_id + order_id is the candidate key.
- **Links to other tables:**
  - order_id links to orders
- **Notes:** about 768 orders have no review; 551 extra rows come from orders with more than
  one review row. Reviews are averaged per order before joining

### Table: category_translation
- **One row represents:** one product category with its English name
- **Key column:** product_category_name (unique for each category)
- **Links to other tables:**
  - product_category_name links to products
- **Notes:** category names are translated from Portuguese to English; the header row was
  loaded as data (72 rows instead of 71), so queries ignore it. Products are matched with a
  LEFT JOIN, so the header row never matches a real product

### Table: sellers
- **One row represents:** one seller
- **Key column:** seller_id (unique for each seller)
- **Links to other tables:**
  - seller_id links to order_items

## Answers to the Phase 1 questions

**1. Which table would you start from to calculate revenue, and which column holds the price?**
The `order_items` table, and the `price` column. Shipping cost is a separate column
(`freight_value`) and is excluded from revenue in this project.

**2. Why might joining `orders` to `order_items` produce more rows than `orders` alone?**
Because one order can contain several items. `orders` has one row per order, but
`order_items` has one row per item, so an order with 3 items appears 3 times after the join.
Orders are therefore counted with `COUNT(DISTINCT order_id)`.

**3. Which column would you use to count unique customers?**
`customer_unique_id`. The `customer_id` column is created per order, so the same person can
have several of them.

**4. Can an order have several payment or item rows?**
Yes, to both.
- `order_payments`: 103,886 rows for about 99,440 distinct orders, so some orders have several payments.
- `order_items`: 112,650 rows for 98,666 distinct orders, so some orders have several items.
