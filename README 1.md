# SQL Pizza Sales Analysis Portfolio Project

## Overview
This project analyzes a pizza sales dataset using **Microsoft SQL Server**. The goal is to answer practical business questions that a data analyst would typically solve in a real company environment, such as tracking revenue trends, identifying top-performing products, understanding customer ordering patterns, and using advanced SQL techniques like **CTEs**, **window functions**, **ranking**, and **time-based analysis**.

The project is built around four related tables:

- `orders`
- `order_details`
- `pizzas`
- `pizza_types`

The analysis focuses on joining transactional data with product master data to create business-ready insights.

---

## Business Objective
The objective of this project is to simulate the kind of SQL analysis often required in retail, food delivery, restaurant, and consumer-product businesses.

The main business questions include:

- How many total orders were placed?
- How many pizzas were sold?
- How much revenue was generated?
- What is the average order value?
- What does the daily and monthly revenue trend look like?
- Which hours are busiest?
- Which pizza categories, names, and sizes generate the most revenue?
- Which products contribute most to total sales?
- How can advanced SQL be used to rank products and calculate month-over-month change?

---

## Dataset Structure

### 1. `orders`
Contains one row per order.

| Column | Description |
|---|---|
| `order_id` | Unique order identifier |
| `date` | Order date |
| `time` | Order time |

### 2. `order_details`
Contains one row per order line.

| Column | Description |
|---|---|
| `order_details_id` | Unique order line identifier |
| `order_id` | Order identifier |
| `pizza_id` | Pizza SKU ordered |
| `quantity` | Quantity ordered |

### 3. `pizzas`
Contains pizza SKU and pricing information.

| Column | Description |
|---|---|
| `pizza_id` | Pizza SKU |
| `pizza_type_id` | Pizza type identifier |
| `size` | Pizza size |
| `price` | Unit price |

### 4. `pizza_types`
Contains product master attributes.

| Column | Description |
|---|---|
| `pizza_type_id` | Pizza type identifier |
| `name` | Pizza name |
| `category` | Pizza category |
| `ingredients` | Ingredient list |

---

## Entity Relationship Logic
The project is based on the following relationship flow:

- `orders.order_id` = `order_details.order_id`
- `order_details.pizza_id` = `pizzas.pizza_id`
- `pizzas.pizza_type_id` = `pizza_types.pizza_type_id`

This allows the analysis to move from:

**order header -> order line -> SKU -> product master**

This is a very common real-world analytics pattern.

---

## SQL Skills Demonstrated
This project demonstrates the following SQL concepts in **SQL Server**:

- `INNER JOIN`
- `GROUP BY`
- `ORDER BY`
- Aggregate functions: `SUM`, `COUNT`, `AVG`
- Date functions: `CAST`, `DATEPART`, `DATENAME`, `DATEFROMPARTS`
- Common Table Expressions (`CTEs`)
- Window functions:
  - `ROW_NUMBER()`
  - `RANK()`
  - `DENSE_RANK()`
  - `LAG()`
  - `SUM() OVER()`
- Ranking analysis
- Running totals
- Month-over-month analysis
- Percentage contribution analysis
- Business KPI calculation

---

## Key Analytical Questions Answered

### 1. Core KPI Analysis
- What are the total orders, total pizzas sold, total revenue, average order value, and average pizzas per order?

### 2. Trend Analysis
- What is the daily revenue trend?
- What does the monthly running revenue look like?
- What is the month-over-month revenue change using `LAG()`?

### 3. Time-Based Analysis
- What are the busiest order hours?
- Which weekdays generate the most revenue?

### 4. Product Performance Analysis
- Which pizza sizes generate the most revenue?
- Which categories have revenue above average category revenue?
- Which pizza names generate the highest revenue?
- What percentage of total revenue does each pizza contribute?

### 5. Advanced Product Ranking
- What are the top 3 pizzas by revenue within each category?
- How do all pizza names rank by revenue using `ROW_NUMBER`, `RANK`, and `DENSE_RANK`?

---

## Example Base Join Used in the Project
A reusable base join for this project looks like this:

```sql
SELECT
    o.order_id,
    CAST(o.[date] AS date) AS order_date,
    CAST(o.[time] AS time) AS order_time,
    od.order_details_id,
    od.quantity,
    p.pizza_id,
    p.size,
    p.price,
    pt.pizza_type_id,
    pt.name AS pizza_name,
    pt.category,
    pt.ingredients,
    od.quantity * p.price AS line_revenue
FROM orders AS o
INNER JOIN order_details AS od
    ON o.order_id = od.order_id
INNER JOIN pizzas AS p
    ON od.pizza_id = p.pizza_id
INNER JOIN pizza_types AS pt
    ON p.pizza_type_id = pt.pizza_type_id;
```

---

## Example KPI Query

```sql
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(od.quantity) AS total_pizzas_sold,
    SUM(od.quantity * p.price) AS total_revenue,
    ROUND(SUM(od.quantity * p.price) * 1.0 / COUNT(DISTINCT o.order_id), 2) AS avg_order_value,
    ROUND(SUM(od.quantity) * 1.0 / COUNT(DISTINCT o.order_id), 2) AS avg_pizzas_per_order
FROM orders AS o
INNER JOIN order_details AS od
    ON o.order_id = od.order_id
INNER JOIN pizzas AS p
    ON od.pizza_id = p.pizza_id;
```

---

## Example Advanced Query: Top 3 Pizzas by Revenue Within Each Category

```sql
WITH pizza_sales AS (
    SELECT
        pt.category,
        pt.name AS pizza_name,
        SUM(od.quantity * p.price) AS total_revenue
    FROM orders AS o
    INNER JOIN order_details AS od
        ON o.order_id = od.order_id
    INNER JOIN pizzas AS p
        ON od.pizza_id = p.pizza_id
    INNER JOIN pizza_types AS pt
        ON p.pizza_type_id = pt.pizza_type_id
    GROUP BY
        pt.category,
        pt.name
),
ranked AS (
    SELECT
        category,
        pizza_name,
        total_revenue,
        DENSE_RANK() OVER (
            PARTITION BY category
            ORDER BY total_revenue DESC
        ) AS category_rank
    FROM pizza_sales
)
SELECT
    category,
    pizza_name,
    total_revenue,
    category_rank
FROM ranked
WHERE category_rank <= 3
ORDER BY category, category_rank, total_revenue DESC;
```

---

## Example Advanced Query: Month-over-Month Revenue Change

```sql
WITH monthly_sales AS (
    SELECT
        DATEFROMPARTS(YEAR(CAST(o.[date] AS date)), MONTH(CAST(o.[date] AS date)), 1) AS order_month,
        SUM(od.quantity * p.price) AS monthly_revenue
    FROM orders AS o
    INNER JOIN order_details AS od
        ON o.order_id = od.order_id
    INNER JOIN pizzas AS p
        ON od.pizza_id = p.pizza_id
    GROUP BY DATEFROMPARTS(YEAR(CAST(o.[date] AS date)), MONTH(CAST(o.[date] AS date)), 1)
),
mom AS (
    SELECT
        order_month,
        monthly_revenue,
        LAG(monthly_revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
        monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY order_month) AS revenue_change
    FROM monthly_sales
)
SELECT
    order_month,
    monthly_revenue,
    prev_month_revenue,
    revenue_change
FROM mom
ORDER BY
    CASE WHEN prev_month_revenue IS NULL THEN 1 ELSE 0 END,
    order_month;
```

---

## Real-World Relevance
This project reflects the kind of SQL work often required in real business settings:

- building KPI reporting layers
- analyzing sales performance
- identifying top-performing products
- monitoring operational demand by hour and weekday
- building reusable analytical logic with joins and CTEs
- using window functions for trend and ranking analysis

These are common tasks for:

- Data Analysts
- BI Analysts
- Reporting Analysts
- Commercial Analysts
- Product Analysts

---

## Project Takeaways
This project demonstrates how SQL can be used not only to retrieve data, but also to:

- model business logic
- combine transactional and master data
- generate reporting-ready metrics
- perform advanced analytical calculations
- structure portfolio-quality business analysis

It also shows strong practical understanding of **SQL Server syntax**, especially for analytics use cases.

---

## How to Use This Project
1. Load the CSV files into SQL Server tables:
   - `orders`
   - `order_details`
   - `pizzas`
   - `pizza_types`
2. Run the SQL queries step by step.
3. Review outputs for KPI trends, product insights, and advanced ranking analysis.
4. Use the results for dashboards, business presentations, or further portfolio development.

---

## Author
**SQL Portfolio Project by [Your Name]**

This project was created as part of a portfolio to demonstrate intermediate to advanced SQL skills using a realistic sales dataset.
