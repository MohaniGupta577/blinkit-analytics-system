# 📦 Blinkit Analytics System
### Year-over-Year Business Performance Dashboard | Power BI · SQL · DAX

![Power BI](https://img.shields.io/badge/Power%20BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![SQL](https://img.shields.io/badge/SQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![DAX](https://img.shields.io/badge/DAX-F2C811?style=for-the-badge)
![Power Query](https://img.shields.io/badge/Power%20Query-2C7BBD?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Completed-brightgreen?style=for-the-badge)

---

## 📌 Problem Statement

Blinkit (India's quick-commerce leader) generates massive operational data daily. Without a unified analytics layer, business teams struggle to track performance trends, compare year-over-year growth, and act on insights in time.

**Goal:** Build a comprehensive Power BI dashboard that monitors **10+ KPIs**, compares YoY performance, enables drill-through analysis, and refreshes automatically via Power Query.

---

## 🎯 Business Questions Answered

| # | Question | Visual Used |
|---|---|---|
| 1 | How did total revenue grow YoY? | KPI Card + Line Chart |
| 2 | Which product categories drive the most orders? | Bar Chart |
| 3 | How does delivery time vary by city? | Map + Table |
| 4 | Which city has the lowest customer satisfaction? | Scatter Plot |
| 5 | What is the monthly inventory turnover trend? | Area Chart |
| 6 | Where is the highest return rate? | Heatmap |

---

## 📊 Dataset Details

| Attribute | Details |
|---|---|
| Source | Simulated Blinkit-style operations data |
| Rows | ~50,000 order records |
| Tables | Orders, Products, Customers, Inventory, Feedback |
| Time Range | 2022–2024 (for YoY comparison) |

**Schema overview:**
```
orders       : order_id, order_date, customer_id, product_id, city, quantity, revenue,
               delivery_time_mins, customer_rating, return_status
products     : product_id, product_name, product_category, unit_price, cost_price
customers    : customer_id, customer_name, city, signup_date
inventory    : product_id, date, stock_level, reorder_point
```

---

## 📁 Folder Structure

```
blinkit-analytics-system/
│
├── data/
│   ├── raw/
│   │   ├── orders.csv
│   │   ├── products.csv
│   │   ├── customers.csv
│   │   └── inventory.csv
│   └── processed/
│       └── blinkit_master.csv
│
├── sql/
│   ├── 01_create_schema.sql
│   ├── 02_data_cleaning.sql
│   └── 03_analysis_queries.sql
│
├── powerbi/
│   └── blinkit_dashboard.pbix
│
├── screenshots/
│   ├── 01_executive_overview.png
│   ├── 02_yoy_comparison.png
│   ├── 03_product_performance.png
│   └── 04_city_analytics.png
│
└── README.md
```

---

## 🔄 Step-by-Step Approach

### Phase 1 — Schema & Data Ingestion (SQL)
```sql
-- 01_create_schema.sql
CREATE TABLE orders (
    order_id          INT PRIMARY KEY,
    order_date        DATE NOT NULL,
    customer_id       INT,
    product_id        INT,
    city              VARCHAR(100),
    quantity          INT,
    revenue           DECIMAL(10,2),
    delivery_time_mins INT,
    customer_rating   DECIMAL(3,2),
    return_status     VARCHAR(20),
    order_year        INT GENERATED ALWAYS AS (YEAR(order_date)) STORED,
    order_month       INT GENERATED ALWAYS AS (MONTH(order_date)) STORED
);
```

### Phase 2 — Data Cleaning (SQL)
```sql
-- 02_data_cleaning.sql

-- Remove duplicate orders
DELETE FROM orders WHERE order_id IN (
    SELECT order_id FROM (
        SELECT order_id,
               ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_date) AS rn
        FROM orders
    ) t WHERE rn > 1
);

-- Handle NULL revenue
UPDATE orders SET revenue = 0 WHERE revenue IS NULL;

-- Cap ratings to valid range
UPDATE orders
SET customer_rating = CASE
    WHEN customer_rating > 5 THEN 5
    WHEN customer_rating < 1 THEN 1
    ELSE customer_rating
END;

-- Validate delivery times (remove impossible values)
DELETE FROM orders WHERE delivery_time_mins <= 0 OR delivery_time_mins > 180;
```

### Phase 3 — Business Analysis Queries (SQL)
```sql
-- 03_analysis_queries.sql

-- ── 1. YoY Revenue & Orders Summary ──────────────────────────
SELECT
    order_year,
    COUNT(DISTINCT order_id)         AS total_orders,
    SUM(revenue)                     AS total_revenue,
    ROUND(AVG(revenue), 2)           AS avg_order_value,
    ROUND(AVG(customer_rating), 2)   AS avg_rating,
    ROUND(AVG(delivery_time_mins),1) AS avg_delivery_min
FROM orders
GROUP BY order_year
ORDER BY order_year;

-- ── 2. Revenue Growth Rate (YoY %) ───────────────────────────
WITH yearly AS (
    SELECT order_year, SUM(revenue) AS revenue
    FROM orders GROUP BY order_year
)
SELECT
    order_year,
    revenue,
    LAG(revenue) OVER (ORDER BY order_year)          AS prev_year_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY order_year))
        / NULLIF(LAG(revenue) OVER (ORDER BY order_year), 0) * 100, 2
    ) AS yoy_growth_pct
FROM yearly;

-- ── 3. Top Product Categories ────────────────────────────────
SELECT
    p.product_category,
    SUM(o.quantity)        AS units_sold,
    SUM(o.revenue)         AS total_revenue,
    ROUND(AVG(o.customer_rating), 2) AS avg_rating,
    ROUND(
        SUM(o.revenue) * 100.0 / (SELECT SUM(revenue) FROM orders), 2
    ) AS revenue_share_pct
FROM orders o
JOIN products p ON o.product_id = p.product_id
GROUP BY p.product_category
ORDER BY total_revenue DESC;

-- ── 4. City Performance Matrix ────────────────────────────────
SELECT
    city,
    COUNT(DISTINCT order_id)         AS orders,
    SUM(revenue)                     AS revenue,
    ROUND(AVG(delivery_time_mins),1) AS avg_delivery_min,
    ROUND(AVG(customer_rating), 2)   AS avg_rating,
    ROUND(
        SUM(CASE WHEN return_status = 'Returned' THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 2
    ) AS return_rate_pct
FROM orders
GROUP BY city
ORDER BY revenue DESC;

-- ── 5. Month-over-Month Growth with Rolling Avg ───────────────
WITH monthly AS (
    SELECT order_year, order_month, SUM(revenue) AS revenue
    FROM orders GROUP BY order_year, order_month
)
SELECT
    order_year,
    order_month,
    revenue,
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

-- ── 6. Inventory Turnover by Category ────────────────────────
SELECT
    p.product_category,
    SUM(o.quantity)          AS units_sold,
    ROUND(AVG(i.stock_level), 0) AS avg_inventory,
    ROUND(SUM(o.quantity) / NULLIF(AVG(i.stock_level), 0), 2) AS turnover_ratio
FROM orders o
JOIN products p  ON o.product_id = p.product_id
JOIN inventory i ON p.product_id = i.product_id
GROUP BY p.product_category
ORDER BY turnover_ratio DESC;

-- ── 7. Customer Feedback Trend ────────────────────────────────
SELECT
    order_year,
    QUARTER(order_date)  AS quarter,
    COUNT(*)             AS total_orders,
    ROUND(AVG(customer_rating), 2) AS avg_satisfaction,
    SUM(CASE WHEN customer_rating >= 4 THEN 1 ELSE 0 END) AS happy_orders,
    SUM(CASE WHEN customer_rating <= 2 THEN 1 ELSE 0 END) AS unhappy_orders
FROM orders
GROUP BY order_year, QUARTER(order_date)
ORDER BY order_year, quarter;
```

### Phase 4 — Power BI DAX Measures
```dax
-- Core KPIs
Total Revenue       = SUM(orders[revenue])
Total Orders        = COUNTROWS(orders)
Avg Order Value     = DIVIDE([Total Revenue], [Total Orders])
Avg Rating          = AVERAGE(orders[customer_rating])
Avg Delivery Time   = AVERAGE(orders[delivery_time_mins])

-- YoY Growth
Revenue YoY % =
VAR CY = CALCULATE([Total Revenue], YEAR(orders[order_date]) = YEAR(TODAY()))
VAR PY = CALCULATE([Total Revenue], YEAR(orders[order_date]) = YEAR(TODAY()) - 1)
RETURN DIVIDE(CY - PY, PY) * 100

-- Return Rate
Return Rate % =
DIVIDE(
    CALCULATE(COUNTROWS(orders), orders[return_status] = "Returned"),
    COUNTROWS(orders)
) * 100

-- Customer Satisfaction Band
Satisfaction Band =
SWITCH(TRUE(),
    AVERAGE(orders[customer_rating]) >= 4.5, "Excellent",
    AVERAGE(orders[customer_rating]) >= 3.5, "Good",
    AVERAGE(orders[customer_rating]) >= 2.5, "Average",
    "Poor"
)
```

### Phase 5 — Dashboard Pages Built
| Page | Content |
|---|---|
| **Executive Overview** | Revenue, Orders, Rating, Delivery KPI cards + YoY trend |
| **YoY Comparison** | Side-by-side bar charts for all 10+ KPIs |
| **Product Performance** | Category drill-through, top/bottom products |
| **City Analytics** | Map visual + delivery time comparison |
| **Customer Feedback** | Rating distribution + trend over quarters |

---

## 📈 Key Insights Uncovered

- 📦 Order volume grew **23% YoY** but avg delivery time worsened by 8% — scaling bottleneck
- 🥗 Fresh Produce: highest order count but **lowest profit margin** across all categories
- 🏙️ Mumbai + Delhi drove **65% of total revenue** yet rated below average (3.2/5)
- ⭐ Customer satisfaction dipped in Q3 — directly correlated with inventory stockouts
- 🔄 Return rate highest in Electronics (8.2%) vs average of 3.1%

---

## 🚀 How to Reproduce

```bash
# 1. Clone repo
git clone https://github.com/mohanigupta/blinkit-analytics-system.git
cd blinkit-analytics-system

# 2. Run SQL scripts in order
mysql -u root -p < sql/01_create_schema.sql
mysql -u root -p < sql/02_data_cleaning.sql
mysql -u root -p < sql/03_analysis_queries.sql

# 3. Export cleaned data as CSV from MySQL Workbench

# 4. Open powerbi/blinkit_dashboard.pbix in Power BI Desktop
#    → Transform Data → Update file path → Refresh
```

---

## 👩‍💻 Author
**Mohani Gupta** | 📧 mohanigupta279@gmail.com | 🔗 [LinkedIn](https://linkedin.com/in/mohanigupta) | 📱 +91-9630201829

⭐ *Star this repo if you found it helpful!*
