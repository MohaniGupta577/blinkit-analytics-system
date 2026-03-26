-- ================================================================
-- Blinkit Analytics System — Business Analysis Queries
-- Author  : Mohani Gupta | mohanigupta279@gmail.com
-- Tools   : MySQL 8.0+
-- ================================================================

-- ── 1. YoY Revenue & Orders Summary ──────────────────────────────
SELECT
    order_year,
    COUNT(DISTINCT order_id)           AS total_orders,
    ROUND(SUM(revenue), 2)             AS total_revenue,
    ROUND(AVG(revenue), 2)             AS avg_order_value,
    ROUND(AVG(customer_rating), 2)     AS avg_rating,
    ROUND(AVG(delivery_time_mins), 1)  AS avg_delivery_min
FROM orders
GROUP BY order_year
ORDER BY order_year;

-- ── 2. YoY Revenue Growth % ──────────────────────────────────────
WITH yearly AS (
    SELECT order_year, SUM(revenue) AS revenue
    FROM orders
    GROUP BY order_year
)
SELECT
    order_year,
    ROUND(revenue, 2) AS revenue,
    ROUND(LAG(revenue) OVER (ORDER BY order_year), 2) AS prev_year,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY order_year))
        / NULLIF(LAG(revenue) OVER (ORDER BY order_year), 0) * 100, 2
    ) AS yoy_growth_pct
FROM yearly;

-- ── 3. Top Product Categories ─────────────────────────────────────
SELECT
    p.product_category,
    SUM(o.quantity)                   AS units_sold,
    ROUND(SUM(o.revenue), 2)          AS total_revenue,
    ROUND(AVG(o.customer_rating), 2)  AS avg_rating,
    ROUND(SUM(o.revenue) * 100.0
          / (SELECT SUM(revenue) FROM orders), 2) AS revenue_share_pct
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.product_category
ORDER BY total_revenue DESC;

-- ── 4. City Performance Matrix ───────────────────────────────────
SELECT
    city,
    COUNT(DISTINCT order_id)           AS total_orders,
    ROUND(SUM(revenue), 2)             AS total_revenue,
    ROUND(AVG(delivery_time_mins), 1)  AS avg_delivery_min,
    ROUND(AVG(customer_rating), 2)     AS avg_rating,
    ROUND(
        SUM(CASE WHEN return_status = 'Returned' THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 2
    ) AS return_rate_pct
FROM orders
GROUP BY city
ORDER BY total_revenue DESC;

-- ── 5. Monthly Revenue with 3-Month Rolling Average ──────────────
WITH monthly AS (
    SELECT
        order_year,
        order_month,
        SUM(revenue) AS revenue
    FROM orders
    GROUP BY order_year, order_month
)
SELECT
    order_year,
    order_month,
    ROUND(revenue, 2) AS monthly_revenue,
    ROUND(AVG(revenue) OVER (
        ORDER BY order_year, order_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS rolling_3mo_avg,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY order_year, order_month))
        / NULLIF(LAG(revenue) OVER (ORDER BY order_year, order_month), 0) * 100, 2
    ) AS mom_growth_pct
FROM monthly
ORDER BY order_year, order_month;

-- ── 6. Inventory Turnover by Category ───────────────────────────
SELECT
    p.product_category,
    SUM(o.quantity)                       AS units_sold,
    ROUND(AVG(i.stock_level), 0)          AS avg_inventory,
    ROUND(
        SUM(o.quantity) / NULLIF(AVG(i.stock_level), 0), 2
    ) AS turnover_ratio
FROM orders o
JOIN products p  ON o.product_id = p.product_id
JOIN inventory i ON p.product_id = i.product_id
GROUP BY p.product_category
ORDER BY turnover_ratio DESC;

-- ── 7. Quarterly Customer Feedback Trend ─────────────────────────
SELECT
    order_year,
    QUARTER(order_date)                    AS quarter,
    COUNT(*)                               AS total_orders,
    ROUND(AVG(customer_rating), 2)         AS avg_satisfaction,
    SUM(CASE WHEN customer_rating >= 4 THEN 1 ELSE 0 END) AS happy_orders,
    SUM(CASE WHEN customer_rating <= 2 THEN 1 ELSE 0 END) AS unhappy_orders
FROM orders
GROUP BY order_year, QUARTER(order_date)
ORDER BY order_year, quarter;
