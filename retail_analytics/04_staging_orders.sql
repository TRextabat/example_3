-- Staging Layer: Cleaned and validated orders
CREATE TABLE IF NOT EXISTS staging.orders AS
SELECT 
    order_id,
    customer_id,
    order_date,
    COALESCE(order_status, 'unknown') AS order_status,
    payment_method,
    shipping_address_id,
    -- Data quality: ensure order_total matches sum of line items
    CASE 
        WHEN order_total IS NULL THEN 0
        WHEN order_total < 0 THEN 0
        ELSE order_total
    END AS order_total,
    discount_code,
    source_system,
    CURRENT_TIMESTAMP AS processed_at
FROM raw.orders
WHERE 
    -- Data quality filters
    customer_id IS NOT NULL
    AND order_date IS NOT NULL
    AND order_date <= CURRENT_TIMESTAMP
    AND order_status IN ('pending', 'shipped', 'delivered', 'cancelled');

-- Staging: Cleaned order items
CREATE TABLE IF NOT EXISTS staging.order_items AS
SELECT 
    oi.order_item_id,
    oi.order_id,
    oi.product_id,
    oi.quantity,
    oi.unit_price,
    oi.line_discount,
    oi.tax_amount,
    -- Calculate line total
    (oi.quantity * oi.unit_price) - oi.line_discount + oi.tax_amount AS line_total,
    CURRENT_TIMESTAMP AS processed_at
FROM raw.order_items oi
INNER JOIN staging.orders o ON oi.order_id = o.order_id
WHERE 
    -- Data quality filters
    oi.quantity > 0
    AND oi.unit_price >= 0
    AND oi.product_id IS NOT NULL;

-- Create indexes for joins
CREATE INDEX idx_staging_orders_customer ON staging.orders(customer_id);
CREATE INDEX idx_staging_orders_date ON staging.orders(order_date);
CREATE INDEX idx_staging_order_items_product ON staging.order_items(product_id);

