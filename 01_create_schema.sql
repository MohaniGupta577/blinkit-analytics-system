-- ================================================================
-- Blinkit Analytics System — Schema Creation
-- Author  : Mohani Gupta | mohanigupta279@gmail.com
-- Tool    : MySQL 8.0+
-- ================================================================

CREATE DATABASE IF NOT EXISTS blinkit_db;
USE blinkit_db;

-- ── Customers ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS customers (
    customer_id     INT           PRIMARY KEY AUTO_INCREMENT,
    customer_name   VARCHAR(120)  NOT NULL,
    city            VARCHAR(80)   NOT NULL,
    signup_date     DATE,
    customer_tier   ENUM('Bronze','Silver','Gold','Platinum') DEFAULT 'Bronze',
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ── Products ──────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS products (
    product_id       INT           PRIMARY KEY AUTO_INCREMENT,
    product_name     VARCHAR(200)  NOT NULL,
    product_category VARCHAR(80)   NOT NULL,
    unit_price       DECIMAL(10,2) NOT NULL,
    cost_price       DECIMAL(10,2) NOT NULL,
    weight_grams     INT,
    is_active        TINYINT(1)    DEFAULT 1
);

-- ── Inventory ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS inventory (
    inventory_id   INT  PRIMARY KEY AUTO_INCREMENT,
    product_id     INT  NOT NULL,
    record_date    DATE NOT NULL,
    stock_level    INT  NOT NULL DEFAULT 0,
    reorder_point  INT  NOT NULL DEFAULT 50,
    warehouse_city VARCHAR(80),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    UNIQUE KEY uk_product_date (product_id, record_date)
);

-- ── Orders ────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS orders (
    order_id            INT           PRIMARY KEY AUTO_INCREMENT,
    order_date          DATETIME      NOT NULL,
    customer_id         INT           NOT NULL,
    product_id          INT           NOT NULL,
    city                VARCHAR(80)   NOT NULL,
    quantity            INT           NOT NULL DEFAULT 1,
    revenue             DECIMAL(10,2) NOT NULL,
    delivery_time_mins  INT,
    customer_rating     DECIMAL(3,2),
    return_status       ENUM('Delivered','Returned','Pending') DEFAULT 'Delivered',
    order_year          INT  GENERATED ALWAYS AS (YEAR(order_date))  STORED,
    order_month         INT  GENERATED ALWAYS AS (MONTH(order_date)) STORED,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (product_id)  REFERENCES products(product_id),
    INDEX idx_order_date  (order_date),
    INDEX idx_city        (city),
    INDEX idx_year_month  (order_year, order_month)
);

SHOW TABLES;
