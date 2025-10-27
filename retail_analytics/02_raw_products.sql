-- Raw Layer: Product catalog with hierarchy
CREATE TABLE IF NOT EXISTS raw.products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_name VARCHAR(200) NOT NULL,
    product_sku VARCHAR(50) UNIQUE NOT NULL,
    category_id VARCHAR(50),
    subcategory_id VARCHAR(50),
    brand VARCHAR(100),
    unit_cost DECIMAL(10, 2),
    retail_price DECIMAL(10, 2),
    product_status VARCHAR(20), -- 'active', 'discontinued', 'out_of_stock'
    supplier_id VARCHAR(50),
    weight_kg DECIMAL(8, 2),
    created_date DATE,
    last_updated TIMESTAMP,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Product categories hierarchy
CREATE TABLE IF NOT EXISTS raw.categories (
    category_id VARCHAR(50) PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    parent_category_id VARCHAR(50),
    category_level INT, -- 1=top, 2=mid, 3=leaf
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Load from product master
INSERT INTO raw.products
SELECT * FROM external_ecommerce.product_catalog
WHERE product_status IN ('active', 'out_of_stock');

INSERT INTO raw.categories
SELECT * FROM external_ecommerce.category_hierarchy;

