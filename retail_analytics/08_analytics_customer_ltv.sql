-- Analytics: Customer Lifetime Value and Cohort Analysis
CREATE TABLE IF NOT EXISTS analytics.customer_ltv AS
WITH customer_first_order AS (
    SELECT 
        customer_key,
        MIN(order_date) AS first_order_date,
        DATE_TRUNC('month', MIN(order_date)) AS cohort_month
    FROM fact.order_lines
    GROUP BY customer_key
),
customer_metrics AS (
    SELECT 
        fol.customer_key,
        cfo.cohort_month,
        cfo.first_order_date,
        COUNT(DISTINCT fol.order_id) AS total_orders,
        SUM(fol.line_total) AS lifetime_value,
        AVG(fol.line_total) AS avg_order_value,
        MAX(fol.order_date) AS last_order_date,
        MIN(fol.order_date) AS first_order_date_check,
        -- Calculate recency (days since last order)
        CURRENT_DATE - MAX(fol.order_date) AS days_since_last_order,
        -- Calculate frequency (orders per month active)
        CASE 
            WHEN EXTRACT(MONTH FROM AGE(MAX(fol.order_date), MIN(fol.order_date))) > 0
            THEN COUNT(DISTINCT fol.order_id)::DECIMAL / 
                 GREATEST(EXTRACT(MONTH FROM AGE(MAX(fol.order_date), MIN(fol.order_date))), 1)
            ELSE COUNT(DISTINCT fol.order_id)::DECIMAL
        END AS orders_per_month,
        -- Product diversity
        COUNT(DISTINCT fol.product_id) AS unique_products_purchased
    FROM fact.order_lines fol
    INNER JOIN customer_first_order cfo ON fol.customer_key = cfo.customer_key
    GROUP BY 
        fol.customer_key,
        cfo.cohort_month,
        cfo.first_order_date
),
rfm_scores AS (
    SELECT 
        customer_key,
        cohort_month,
        first_order_date,
        total_orders,
        lifetime_value,
        avg_order_value,
        last_order_date,
        days_since_last_order,
        orders_per_month,
        unique_products_purchased,
        -- RFM Scoring (Recency, Frequency, Monetary)
        NTILE(5) OVER (ORDER BY days_since_last_order DESC) AS recency_score,
        NTILE(5) OVER (ORDER BY total_orders) AS frequency_score,
        NTILE(5) OVER (ORDER BY lifetime_value) AS monetary_score
    FROM customer_metrics
)
SELECT 
    rs.customer_key,
    dc.customer_id,
    dc.first_name,
    dc.last_name,
    dc.customer_segment,
    rs.cohort_month,
    rs.first_order_date,
    rs.last_order_date,
    rs.days_since_last_order,
    rs.total_orders,
    rs.lifetime_value,
    rs.avg_order_value,
    rs.orders_per_month,
    rs.unique_products_purchased,
    rs.recency_score,
    rs.frequency_score,
    rs.monetary_score,
    -- Combined RFM score
    (rs.recency_score + rs.frequency_score + rs.monetary_score) AS rfm_total_score,
    -- Customer segment classification
    CASE 
        WHEN rs.recency_score >= 4 AND rs.frequency_score >= 4 AND rs.monetary_score >= 4 
            THEN 'champions'
        WHEN rs.recency_score >= 3 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3 
            THEN 'loyal_customers'
        WHEN rs.recency_score >= 4 AND rs.frequency_score <= 2 AND rs.monetary_score <= 2 
            THEN 'promising'
        WHEN rs.recency_score <= 2 AND rs.frequency_score >= 3 AND rs.monetary_score >= 3 
            THEN 'at_risk'
        WHEN rs.recency_score <= 2 AND rs.frequency_score <= 2 
            THEN 'hibernating'
        ELSE 'needs_attention'
    END AS customer_lifecycle_stage,
    -- Predict churn risk
    CASE 
        WHEN rs.days_since_last_order > 180 THEN 'high'
        WHEN rs.days_since_last_order > 90 THEN 'medium'
        ELSE 'low'
    END AS churn_risk
FROM rfm_scores rs
INNER JOIN dim.customers dc ON rs.customer_key = dc.customer_key
WHERE dc.is_current = TRUE;

-- Create indexes
CREATE INDEX idx_analytics_customer_ltv_segment ON analytics.customer_ltv(customer_lifecycle_stage);
CREATE INDEX idx_analytics_customer_ltv_cohort ON analytics.customer_ltv(cohort_month);
CREATE INDEX idx_analytics_customer_ltv_churn ON analytics.customer_ltv(churn_risk);

