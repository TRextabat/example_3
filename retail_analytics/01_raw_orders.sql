-- Raw Layer: Order transactions from e-commerce platform
CREATE TABLE IF NOT EXISTS raw.orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50) NOT NULL,
    order_date TIMESTAMP NOT NULL,
    order_status VARCHAR(20), -- 'pending', 'shipped', 'delivered', 'cancelled'
    payment_method VARCHAR(30),
    shipping_address_id VARCHAR(50),
    order_total DECIMAL(12, 2),
    discount_code VARCHAR(30),
    source_system VARCHAR(20) DEFAULT 'ecommerce',
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Raw order line items
CREATE TABLE IF NOT EXISTS raw.order_items (
    order_item_id VARCHAR(50) PRIMARY KEY,
    order_id VARCHAR(50) NOT NULL,
    product_id VARCHAR(50) NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL,
    line_discount DECIMAL(10, 2) DEFAULT 0,
    tax_amount DECIMAL(10, 2) DEFAULT 0,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Load from source
INSERT INTO raw.orders 
SELECT * FROM external_ecommerce.orders
WHERE order_date >= CURRENT_DATE - INTERVAL '1 year';

INSERT INTO raw.order_items
SELECT * FROM external_ecommerce.order_items
WHERE order_id IN (SELECT order_id FROM raw.orders);

