-- ================================================================
-- Blinkit Analytics System — Data Cleaning
-- Author  : Mohani Gupta | mohanigupta279@gmail.com
-- ================================================================

USE blinkit_db;

-- ── 1. Audit Before Cleaning ──────────────────────────────────
SELECT
    COUNT(*)                                            AS total_rows,
    SUM(CASE WHEN revenue IS NULL     THEN 1 ELSE 0 END) AS null_revenue,
    SUM(CASE WHEN customer_rating IS NULL THEN 1 ELSE 0 END) AS null_rating,
    SUM(CASE WHEN delivery_time_mins IS NULL THEN 1 ELSE 0 END) AS null_delivery,
    COUNT(DISTINCT order_id) - COUNT(*) AS duplicate_count
FROM orders;

-- ── 2. Remove Duplicate Orders ────────────────────────────────
DELETE FROM orders
WHERE order_id IN (
    SELECT order_id FROM (
        SELECT order_id,
               ROW_NUMBER() OVER (
                   PARTITION BY order_date, customer_id, product_id
                   ORDER BY order_id
               ) AS rn
        FROM orders
    ) t WHERE rn > 1
);

-- ── 3. Fix NULL Revenue ───────────────────────────────────────
UPDATE orders SET revenue = 0.00 WHERE revenue IS NULL;

-- ── 4. Fix NULL Ratings (impute with category average) ────────
UPDATE orders o
JOIN (
    SELECT
        p.product_category,
        AVG(o2.customer_rating) AS avg_cat_rating
    FROM orders o2
    JOIN products p ON o2.product_id = p.product_id
    WHERE o2.customer_rating IS NOT NULL
    GROUP BY p.product_category
) cat_avg ON (
    SELECT product_category FROM products
    WHERE product_id = o.product_id
) = cat_avg.product_category
SET o.customer_rating = ROUND(cat_avg.avg_cat_rating, 2)
WHERE o.customer_rating IS NULL;

-- ── 5. Cap Ratings to Valid Range [1, 5] ──────────────────────
UPDATE orders
SET customer_rating = CASE
    WHEN customer_rating > 5 THEN 5.00
    WHEN customer_rating < 1 THEN 1.00
    ELSE customer_rating
END
WHERE customer_rating IS NOT NULL;

-- ── 6. Remove Impossible Delivery Times ───────────────────────
-- Blinkit promises 10-min delivery; cap at 120 mins
UPDATE orders
SET delivery_time_mins = NULL
WHERE delivery_time_mins <= 0 OR delivery_time_mins > 120;

-- ── 7. Remove Zero-Revenue Orders (erroneous entries) ─────────
DELETE FROM orders WHERE revenue = 0 AND quantity > 0;

-- ── 8. Audit After Cleaning ───────────────────────────────────
SELECT
    COUNT(*)                     AS total_clean_rows,
    MIN(order_date)              AS earliest_order,
    MAX(order_date)              AS latest_order,
    COUNT(DISTINCT city)         AS cities_covered,
    COUNT(DISTINCT customer_id)  AS unique_customers,
    ROUND(AVG(customer_rating), 2) AS avg_rating
FROM orders;
