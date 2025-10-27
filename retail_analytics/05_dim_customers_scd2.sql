-- Dimension: Customer SCD Type 2 (track changes over time)
CREATE TABLE IF NOT EXISTS dim.customers (
    customer_key SERIAL PRIMARY KEY, -- Surrogate key
    customer_id VARCHAR(50) NOT NULL, -- Natural key
    email VARCHAR(100),
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    customer_segment VARCHAR(20),
    loyalty_points INT,
    marketing_opt_in BOOLEAN,
    -- SCD Type 2 fields
    valid_from DATE NOT NULL,
    valid_to DATE, -- NULL = current record
    is_current BOOLEAN DEFAULT TRUE,
    record_version INT DEFAULT 1,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert new customers and track changes
INSERT INTO dim.customers (
    customer_id,
    email,
    first_name,
    last_name,
    customer_segment,
    loyalty_points,
    marketing_opt_in,
    valid_from,
    valid_to,
    is_current
)
SELECT 
    rc.customer_id,
    rc.email,
    rc.first_name,
    rc.last_name,
    rc.customer_segment,
    rc.loyalty_points,
    rc.marketing_opt_in,
    rc.registration_date AS valid_from,
    NULL AS valid_to, -- Current record
    TRUE AS is_current
FROM raw.customers rc
LEFT JOIN dim.customers dc 
    ON rc.customer_id = dc.customer_id 
    AND dc.is_current = TRUE
WHERE 
    -- New customer or changed attributes
    dc.customer_id IS NULL
    OR rc.customer_segment != dc.customer_segment
    OR rc.email != dc.email;

-- Close out old records when changes detected
UPDATE dim.customers
SET 
    valid_to = CURRENT_DATE - INTERVAL '1 day',
    is_current = FALSE
WHERE customer_id IN (
    SELECT customer_id 
    FROM raw.customers rc
    INNER JOIN dim.customers dc ON rc.customer_id = dc.customer_id
    WHERE 
        dc.is_current = TRUE
        AND (
            rc.customer_segment != dc.customer_segment
            OR rc.email != dc.email
        )
)
AND is_current = TRUE;

-- Create indexes
CREATE INDEX idx_dim_customers_natural_key ON dim.customers(customer_id);
CREATE INDEX idx_dim_customers_current ON dim.customers(is_current) WHERE is_current = TRUE;
CREATE INDEX idx_dim_customers_dates ON dim.customers(valid_from, valid_to);

