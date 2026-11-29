-- OLIST E-COMMERCE CUSTOMER ANALYSIS
-- Database: SQLite
-- Dataset: Olist Merged Customer Dataset (customer-level, 93,357 rows)
-- Import the Excel sheet as CSV named Olist_Merged_Customer_Dataset.csv
-- Then import it into SQLite as a table named customer_analysis.
--
-- If creating the table manually, use the schema below. If you import the CSV
-- through DB Browser for SQLite, let the import create the table and check
-- that the column names match this schema.

CREATE TABLE IF NOT EXISTS customer_analysis (
    customer_unique_id TEXT PRIMARY KEY,
    recency_days INTEGER,
    frequency INTEGER,
    monetary_brl REAL,
    first_purchase TEXT,
    last_purchase TEXT,
    avg_order_value_brl REAL,
    total_items INTEGER,
    total_product_value_brl REAL,
    total_freight_brl REAL,
    avg_freight_per_order_brl REAL,
    avg_delivery_days REAL,
    avg_delivery_delay_days REAL,
    avg_review_score REAL,
    avg_max_installments REAL,
    avg_basket_size REAL,
    customer_tenure_days INTEGER,
    unique_products INTEGER,
    unique_categories INTEGER,
    unique_sellers INTEGER,
    unique_seller_states INTEGER,
    avg_product_weight_g REAL,
    avg_product_volume_cm3 REAL,
    customer_city TEXT,
    customer_state TEXT
);

-- =========================================================
-- LECTURE 15/16: BASIC SQL, SELECT, DISTINCT, ALIASES, WHERE
-- =========================================================

-- 1. View the first 10 customer records.
SELECT *
FROM customer_analysis
LIMIT 10;

-- 2. Count the total number of customer records.
SELECT COUNT(*) AS total_customer_records
FROM customer_analysis;

-- 3. Show selected customer information for management.
SELECT
    customer_unique_id,
    frequency,
    monetary_brl AS total_spending_brl,
    customer_state
FROM customer_analysis;

-- 4. List all distinct customer states.
SELECT DISTINCT customer_state
FROM customer_analysis
ORDER BY customer_state;

-- 5. Find customers who made more than one purchase.
SELECT
    customer_unique_id,
    frequency,
    monetary_brl
FROM customer_analysis
WHERE frequency > 1
ORDER BY frequency DESC;

-- 6. Find customers with a review score below 3.
SELECT
    customer_unique_id,
    avg_review_score,
    avg_delivery_days,
    customer_state
FROM customer_analysis
WHERE avg_review_score < 3
ORDER BY avg_review_score ASC;

-- 7. Find customers whose recency is between 180 and 365 days.
SELECT
    customer_unique_id,
    recency_days,
    frequency,
    monetary_brl
FROM customer_analysis
WHERE recency_days BETWEEN 180 AND 365
ORDER BY recency_days DESC;

-- 8. Find customers from selected states.
SELECT
    customer_unique_id,
    customer_state,
    monetary_brl
FROM customer_analysis
WHERE customer_state IN ('SP', 'RJ', 'MG')
ORDER BY monetary_brl DESC;

-- 9. Find customer records where the city name contains 'sao'.
-- SQLite LIKE is commonly case-insensitive for ASCII characters.
SELECT DISTINCT customer_city
FROM customer_analysis
WHERE customer_city LIKE '%sao%'
ORDER BY customer_city;

-- 10. Check missing values in important analysis columns.
SELECT
    SUM(CASE WHEN customer_state IS NULL OR TRIM(customer_state) = '' THEN 1 ELSE 0 END) AS missing_state,
    SUM(CASE WHEN avg_review_score IS NULL THEN 1 ELSE 0 END) AS missing_review_score,
    SUM(CASE WHEN avg_delivery_days IS NULL THEN 1 ELSE 0 END) AS missing_delivery_days,
    SUM(CASE WHEN monetary_brl IS NULL THEN 1 ELSE 0 END) AS missing_monetary_value
FROM customer_analysis;

-- =========================================================
-- CUSTOMER BUSINESS PROBLEM 1:
-- LOW CUSTOMER RETENTION / REPEAT PURCHASES
-- =========================================================

-- 11. Count one-time and repeat customers.
SELECT
    CASE
        WHEN frequency = 1 THEN 'One-time customer'
        ELSE 'Repeat customer'
    END AS customer_type,
    COUNT(*) AS customer_count,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customer_analysis), 2) AS customer_percentage
FROM customer_analysis
GROUP BY
    CASE
        WHEN frequency = 1 THEN 'One-time customer'
        ELSE 'Repeat customer'
    END
ORDER BY customer_count DESC;

-- 12. Compare average spending of one-time and repeat customers.
SELECT
    CASE
        WHEN frequency = 1 THEN 'One-time customer'
        ELSE 'Repeat customer'
    END AS customer_type,
    COUNT(*) AS customer_count,
    ROUND(AVG(monetary_brl), 2) AS average_total_spending_brl,
    ROUND(AVG(avg_order_value_brl), 2) AS average_order_value_brl
FROM customer_analysis
GROUP BY customer_type;

-- =========================================================
-- CUSTOMER BUSINESS PROBLEM 2:
-- CUSTOMER SEGMENTATION AND HIGH-VALUE CUSTOMERS
-- =========================================================

-- 13. Create customer groups using purchase frequency and spending.
SELECT
    CASE
        WHEN frequency >= 2 AND monetary_brl >=
             (SELECT AVG(monetary_brl) FROM customer_analysis)
            THEN 'High-value repeat'
        WHEN frequency >= 2 THEN 'Other repeat'
        WHEN monetary_brl >=
             (SELECT AVG(monetary_brl) FROM customer_analysis)
            THEN 'High-spending one-time'
        ELSE 'Low-spending one-time'
    END AS customer_segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(monetary_brl), 2) AS average_spending_brl,
    ROUND(SUM(monetary_brl), 2) AS total_segment_revenue_brl
FROM customer_analysis
GROUP BY customer_segment
ORDER BY total_segment_revenue_brl DESC;

-- 14. Identify high-spending customers above the overall average.
SELECT
    customer_unique_id,
    frequency,
    monetary_brl,
    customer_state
FROM customer_analysis
WHERE monetary_brl > (SELECT AVG(monetary_brl) FROM customer_analysis)
ORDER BY monetary_brl DESC
LIMIT 20;

-- =========================================================
-- CUSTOMER BUSINESS PROBLEM 3:
-- DELIVERY EXPERIENCE AND CUSTOMER SATISFACTION
-- =========================================================

-- 15. Compare review scores across delivery-time groups.
SELECT
    CASE
        WHEN avg_delivery_days <= 7 THEN 'Fast (7 days or less)'
        WHEN avg_delivery_days <= 14 THEN 'Moderate (8-14 days)'
        ELSE 'Slow (more than 14 days)'
    END AS delivery_group,
    COUNT(*) AS customer_count,
    ROUND(AVG(avg_delivery_days), 2) AS average_delivery_days,
    ROUND(AVG(avg_review_score), 2) AS average_review_score
FROM customer_analysis
WHERE avg_delivery_days IS NOT NULL
  AND avg_review_score IS NOT NULL
GROUP BY delivery_group
ORDER BY average_delivery_days;

-- 16. Find customers with slow delivery and low review scores.
SELECT
    customer_unique_id,
    avg_delivery_days,
    avg_review_score,
    customer_state
FROM customer_analysis
WHERE avg_delivery_days > 14
  AND avg_review_score < 3
ORDER BY avg_delivery_days DESC;

-- =========================================================
-- CUSTOMER BUSINESS PROBLEM 4:
-- INACTIVE CUSTOMERS / REACTIVATION OPPORTUNITY
-- =========================================================

-- 17. Group customers by recency.
SELECT
    CASE
        WHEN recency_days <= 90 THEN 'Active (0-90 days)'
        WHEN recency_days <= 180 THEN 'Recently inactive (91-180 days)'
        WHEN recency_days <= 365 THEN 'Inactive (181-365 days)'
        ELSE 'Long inactive (over 365 days)'
    END AS recency_group,
    COUNT(*) AS customer_count,
    ROUND(AVG(monetary_brl), 2) AS average_spending_brl
FROM customer_analysis
GROUP BY recency_group
ORDER BY
    CASE recency_group
        WHEN 'Active (0-90 days)' THEN 1
        WHEN 'Recently inactive (91-180 days)' THEN 2
        WHEN 'Inactive (181-365 days)' THEN 3
        ELSE 4
    END;

-- 18. List high-spending customers who have been inactive for over 180 days.
SELECT
    customer_unique_id,
    recency_days,
    frequency,
    monetary_brl,
    customer_state
FROM customer_analysis
WHERE recency_days > 180
  AND monetary_brl > (SELECT AVG(monetary_brl) FROM customer_analysis)
ORDER BY monetary_brl DESC
LIMIT 100;

-- =========================================================
-- CUSTOMER BUSINESS PROBLEM 5:
-- STATE-WISE CUSTOMER AND REVENUE PERFORMANCE
-- =========================================================

-- 19. Rank states by customer count and total customer spending.
SELECT
    customer_state,
    COUNT(*) AS customer_count,
    ROUND(SUM(monetary_brl), 2) AS total_spending_brl,
    ROUND(AVG(monetary_brl), 2) AS average_spending_brl
FROM customer_analysis
WHERE customer_state IS NOT NULL
GROUP BY customer_state
ORDER BY total_spending_brl DESC;

-- 20. Show states with at least 500 customer records.
SELECT
    customer_state,
    COUNT(*) AS customer_count,
    ROUND(SUM(monetary_brl), 2) AS total_spending_brl
FROM customer_analysis
WHERE customer_state IS NOT NULL
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY total_spending_brl DESC;

-- =========================================================
-- ADDITIONAL SUMMARY FOR REPORT VERIFICATION
-- =========================================================

-- 21. Overall customer, spending, order-frequency and review summary.
SELECT
    COUNT(*) AS total_customers,
    ROUND(SUM(monetary_brl), 2) AS total_customer_spending_brl,
    ROUND(AVG(monetary_brl), 2) AS average_customer_spending_brl,
    ROUND(AVG(frequency), 2) AS average_purchase_frequency,
    ROUND(AVG(avg_review_score), 2) AS average_review_score,
    ROUND(AVG(avg_delivery_days), 2) AS average_delivery_days
FROM customer_analysis;

-- NOTE:
-- This workbook contains one already-merged customer-level table.
-- It does not contain separate order, order-item, product, seller or review
-- tables. Therefore, meaningful INNER JOIN and LEFT JOIN exercises require
-- the original Olist relational CSV tables. Do not invent join tables.
