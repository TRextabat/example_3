-- Analytics: Daily sales metrics with window functions
CREATE TABLE IF NOT EXISTS analytics.daily_sales AS
WITH daily_aggregates AS (
    SELECT 
        order_date,
        COUNT(DISTINCT order_id) AS order_count,
        COUNT(DISTINCT customer_key) AS unique_customers,
        SUM(quantity) AS total_units_sold,
        SUM(line_total) AS gross_revenue,
        SUM(line_discount) AS total_discounts,
        SUM(tax_amount) AS total_tax,
        AVG(line_total) AS avg_order_line_value,
        -- Calculate metrics by payment method
        SUM(CASE WHEN payment_method = 'credit_card' THEN line_total ELSE 0 END) AS cc_revenue,
        SUM(CASE WHEN payment_method = 'paypal' THEN line_total ELSE 0 END) AS paypal_revenue,
        COUNT(DISTINCT CASE WHEN discount_code IS NOT NULL THEN order_id END) AS orders_with_discount
    FROM fact.order_lines
    WHERE order_status IN ('shipped', 'delivered')
    GROUP BY order_date
)
SELECT 
    order_date,
    order_count,
    unique_customers,
    total_units_sold,
    gross_revenue,
    total_discounts,
    total_tax,
    gross_revenue - total_discounts AS net_revenue,
    avg_order_line_value,
    cc_revenue,
    paypal_revenue,
    orders_with_discount,
    -- Window functions: rolling averages
    AVG(gross_revenue) OVER (
        ORDER BY order_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS rolling_7day_avg_revenue,
    AVG(order_count) OVER (
        ORDER BY order_date
        ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
    ) AS rolling_30day_avg_orders,
    -- Cumulative metrics
    SUM(gross_revenue) OVER (
        ORDER BY order_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_revenue_ytd,
    -- Period-over-period comparison
    LAG(gross_revenue, 7) OVER (ORDER BY order_date) AS revenue_same_day_last_week,
    -- Calculate growth rate
    CASE 
        WHEN LAG(gross_revenue, 7) OVER (ORDER BY order_date) > 0
        THEN ((gross_revenue - LAG(gross_revenue, 7) OVER (ORDER BY order_date)) / 
              LAG(gross_revenue, 7) OVER (ORDER BY order_date)) * 100
        ELSE NULL
    END AS week_over_week_growth_pct
FROM daily_aggregates
ORDER BY order_date;

-- Create indexes
CREATE INDEX idx_analytics_daily_sales_date ON analytics.daily_sales(order_date);

