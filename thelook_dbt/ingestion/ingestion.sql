\set ON_ERROR_STOP on
\encoding UTF8

CREATE SCHEMA IF NOT EXISTS bronze;

CREATE TABLE IF NOT EXISTS bronze.distribution_centers (
    id TEXT, name TEXT, latitude TEXT, longitude TEXT,
    _source_file TEXT DEFAULT 'distribution_centers.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bronze.users (
    id TEXT, first_name TEXT, last_name TEXT, email TEXT, age TEXT, gender TEXT, state TEXT,
    street_address TEXT, postal_code TEXT, city TEXT, country TEXT, latitude TEXT, longitude TEXT,
    traffic_source TEXT, created_at TEXT,
    _source_file TEXT DEFAULT 'users.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bronze.products (
    id TEXT, cost TEXT, category TEXT, name TEXT, brand TEXT, retail_price TEXT,
    department TEXT, sku TEXT, distribution_center_id TEXT,
    _source_file TEXT DEFAULT 'products.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bronze.inventory_items (
    id TEXT, product_id TEXT, created_at TEXT, sold_at TEXT, cost TEXT, product_category TEXT,
    product_name TEXT, product_brand TEXT, product_retail_price TEXT, product_department TEXT,
    product_sku TEXT, product_distribution_center_id TEXT,
    _source_file TEXT DEFAULT 'inventory_items.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bronze.orders (
    order_id TEXT, user_id TEXT, status TEXT, gender TEXT, created_at TEXT, returned_at TEXT,
    shipped_at TEXT, delivered_at TEXT, num_of_item TEXT,
    _source_file TEXT DEFAULT 'orders.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bronze.order_items (
    id TEXT, order_id TEXT, user_id TEXT, product_id TEXT, inventory_item_id TEXT, status TEXT,
    created_at TEXT, shipped_at TEXT, delivered_at TEXT, returned_at TEXT, sale_price TEXT,
    _source_file TEXT DEFAULT 'order_items.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS bronze.events (
    id TEXT, user_id TEXT, sequence_number TEXT, session_id TEXT, created_at TEXT, ip_address TEXT,
    city TEXT, state TEXT, postal_code TEXT, browser TEXT, traffic_source TEXT, uri TEXT, event_type TEXT,
    _source_file TEXT DEFAULT 'events.csv',
    _loaded_at TIMESTAMPTZ DEFAULT now()
);

BEGIN;

TRUNCATE
    bronze.distribution_centers, bronze.users, bronze.products, bronze.inventory_items,
    bronze.orders, bronze.order_items, bronze.events;

\COPY bronze.distribution_centers (id, name, latitude, longitude) FROM 'ingestion/data/distribution_centers.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
\COPY bronze.users (id, first_name, last_name, email, age, gender, state, street_address, postal_code, city, country, latitude, longitude, traffic_source, created_at) FROM 'ingestion/data/users.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
\COPY bronze.products (id, cost, category, name, brand, retail_price, department, sku, distribution_center_id) FROM 'ingestion/data/products.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
\COPY bronze.inventory_items (id, product_id, created_at, sold_at, cost, product_category, product_name, product_brand, product_retail_price, product_department, product_sku, product_distribution_center_id) FROM 'ingestion/data/inventory_items.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
\COPY bronze.orders (order_id, user_id, status, gender, created_at, returned_at, shipped_at, delivered_at, num_of_item) FROM 'ingestion/data/orders.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
\COPY bronze.order_items (id, order_id, user_id, product_id, inventory_item_id, status, created_at, shipped_at, delivered_at, returned_at, sale_price) FROM 'ingestion/data/order_items.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)
\COPY bronze.events (id, user_id, sequence_number, session_id, created_at, ip_address, city, state, postal_code, browser, traffic_source, uri, event_type) FROM 'ingestion/data/events.csv' WITH (FORMAT CSV, DELIMITER ',', HEADER TRUE)

COMMIT;
