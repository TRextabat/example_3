-- Fact Table: Order line items with foreign keys to dimensions
CREATE TABLE IF NOT EXISTS fact.order_lines (
    order_line_key SERIAL PRIMARY KEY,
    order_id VARCHAR(50) NOT NULL,
    order_item_id VARCHAR(50) NOT NULL,
    -- Foreign keys to dimensions
    customer_key INT NOT NULL,
    product_id VARCHAR(50) NOT NULL,
    order_date DATE NOT NULL,
    -- Measures
    quantity INT NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL,
    line_discount DECIMAL(10, 2) DEFAULT 0,
    tax_amount DECIMAL(10, 2) DEFAULT 0,
    line_total DECIMAL(12, 2) NOT NULL,
    -- Degenerate dimensions (stored in fact)
    order_status VARCHAR(20),
    payment_method VARCHAR(30),
    discount_code VARCHAR(30),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Populate fact table with proper dimension keys
INSERT INTO fact.order_lines (
    order_id,
    order_item_id,
    customer_key,
    product_id,
    order_date,
    quantity,
    unit_price,
    line_discount,
    tax_amount,
    line_total,
    order_status,
    payment_method,
    discount_code
)
SELECT 
    o.order_id,
    oi.order_item_id,
    dc.customer_key, -- Join to get surrogate key
    oi.product_id,
    CAST(o.order_date AS DATE) AS order_date,
    oi.quantity,
    oi.unit_price,
    oi.line_discount,
    oi.tax_amount,
    oi.line_total,
    o.order_status,
    o.payment_method,
    o.discount_code
FROM staging.order_items oi
INNER JOIN staging.orders o ON oi.order_id = o.order_id
INNER JOIN dim.customers dc 
    ON o.customer_id = dc.customer_id
    AND CAST(o.order_date AS DATE) BETWEEN dc.valid_from AND COALESCE(dc.valid_to, '9999-12-31')
WHERE 
    o.order_status != 'cancelled'
    AND oi.line_total > 0;

-- Indexes for query performance
CREATE INDEX idx_fact_order_lines_customer ON fact.order_lines(customer_key);
CREATE INDEX idx_fact_order_lines_product ON fact.order_lines(product_id);
CREATE INDEX idx_fact_order_lines_date ON fact.order_lines(order_date);
CREATE INDEX idx_fact_order_lines_status ON fact.order_lines(order_status);

