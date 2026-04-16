--What are the total orders, total pizzas sold, total revenue, average order value, and average pizzas per order?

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
    ON od.pizza_id = p.pizza_id

--What is the daily revenue trend?

SELECT
    CAST(o.[date] AS date) AS order_date,
    SUM(od.quantity * p.price) AS daily_revenue
FROM orders AS o
INNER JOIN order_details AS od
    ON o.order_id = od.order_id
INNER JOIN pizzas AS p
    ON od.pizza_id = p.pizza_id
GROUP BY CAST(o.[date] AS date)
ORDER BY order_date

-- What are the busiest order hours?
SELECT
    DATEPART(HOUR, CAST(o.[time] AS time)) AS order_hour,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(od.quantity * p.price) AS total_revenue
FROM orders AS o
INNER JOIN order_details AS od
    ON o.order_id = od.order_id
INNER JOIN pizzas AS p
    ON od.pizza_id = p.pizza_id
GROUP BY DATEPART(HOUR, CAST(o.[time] AS time))
ORDER BY total_orders DESC

--Top 3 pizzas by revenue within each category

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
ORDER BY category, category_rank, total_revenue DESC

-- How the montly running revenue looks like?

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
)
SELECT
    order_month,
    monthly_revenue,
    SUM(monthly_revenue) OVER (
        ORDER BY order_month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_revenue
FROM monthly_sales
ORDER BY order_month

--Which pizza sizes generate the most revenue?

SELECT
    p.size,
    SUM(od.quantity) AS total_quantity,
    SUM(od.quantity * p.price) AS total_revenue
FROM orders AS o
INNER JOIN order_details AS od
    ON o.order_id = od.order_id
INNER JOIN pizzas AS p
    ON od.pizza_id = p.pizza_id
GROUP BY p.size
ORDER BY total_revenue DESC

--Which weekdays generate the most revenue?

SELECT
    DATENAME(WEEKDAY, CAST(o.[date] AS date)) AS weekday_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(od.quantity * p.price) AS total_revenue
FROM orders AS o
INNER JOIN order_details AS od
    ON o.order_id = od.order_id
INNER JOIN pizzas AS p
    ON od.pizza_id = p.pizza_id
GROUP BY DATENAME(WEEKDAY, CAST(o.[date] AS date))
ORDER BY total_revenue DESC

--Which categories have revenue above the average category revenue?

WITH category_sales AS (
    SELECT
        pt.category,
        SUM(od.quantity * p.price) AS total_revenue
    FROM orders AS o
    INNER JOIN order_details AS od
        ON o.order_id = od.order_id
    INNER JOIN pizzas AS p
        ON od.pizza_id = p.pizza_id
    INNER JOIN pizza_types AS pt
        ON p.pizza_type_id = pt.pizza_type_id
    GROUP BY pt.category
)
SELECT
    category,
    total_revenue
FROM category_sales
WHERE total_revenue > (
    SELECT AVG(total_revenue * 1.0)
    FROM category_sales
)
ORDER BY total_revenue DESC

--Rank all pizza names by revenue.

WITH pizza_sales AS (
    SELECT
        pt.name AS pizza_name,
        pt.category,
        SUM(od.quantity * p.price) AS total_revenue
    FROM orders AS o
    INNER JOIN order_details AS od
        ON o.order_id = od.order_id
    INNER JOIN pizzas AS p
        ON od.pizza_id = p.pizza_id
    INNER JOIN pizza_types AS pt
        ON p.pizza_type_id = pt.pizza_type_id
    GROUP BY
        pt.name,
        pt.category
)
SELECT
    pizza_name,
    category,
    total_revenue,
    ROW_NUMBER() OVER (ORDER BY total_revenue DESC) AS row_num_rank,
    RANK() OVER (ORDER BY total_revenue DESC) AS rank_num,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS dense_rank_num
FROM pizza_sales
ORDER BY total_revenue DESC

--What percentage of total revenue does each pizza contribute?

WITH pizza_sales AS (
    SELECT
        pt.name AS pizza_name,
        SUM(od.quantity * p.price) AS total_revenue
    FROM orders AS o
    INNER JOIN order_details AS od
        ON o.order_id = od.order_id
    INNER JOIN pizzas AS p
        ON od.pizza_id = p.pizza_id
    INNER JOIN pizza_types AS pt
        ON p.pizza_type_id = pt.pizza_type_id
    GROUP BY pt.name
)
SELECT
    pizza_name,
    total_revenue,
    ROUND(total_revenue * 100.0 / SUM(total_revenue) OVER (), 2) AS revenue_pct
FROM pizza_sales
ORDER BY total_revenue DESC

--Calculate month-over-month revenue change using LAG.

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
    order_month