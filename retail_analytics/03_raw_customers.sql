-- Raw Layer: Customer data from CRM
CREATE TABLE IF NOT EXISTS raw.customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    email VARCHAR(100) UNIQUE,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    phone VARCHAR(20),
    customer_segment VARCHAR(20), -- 'bronze', 'silver', 'gold', 'platinum'
    registration_date DATE NOT NULL,
    birthdate DATE,
    preferred_language VARCHAR(10) DEFAULT 'en',
    marketing_opt_in BOOLEAN DEFAULT FALSE,
    last_login TIMESTAMP,
    loyalty_points INT DEFAULT 0,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Customer addresses
CREATE TABLE IF NOT EXISTS raw.customer_addresses (
    address_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50) NOT NULL,
    address_type VARCHAR(20), -- 'shipping', 'billing'
    street_address VARCHAR(200),
    city VARCHAR(100),
    state_province VARCHAR(50),
    postal_code VARCHAR(20),
    country VARCHAR(50),
    is_default BOOLEAN DEFAULT FALSE,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Load from CRM
INSERT INTO raw.customers
SELECT * FROM external_crm.customers
WHERE registration_date >= CURRENT_DATE - INTERVAL '5 years';

INSERT INTO raw.customer_addresses
SELECT * FROM external_crm.addresses
WHERE customer_id IN (SELECT customer_id FROM raw.customers);

