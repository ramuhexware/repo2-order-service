-- Comprehensive SQL Pattern Examples

-- =========================
-- DATABASE
-- =========================
CREATE DATABASE SampleDB;

-- =========================
-- SCHEMA
-- =========================
CREATE SCHEMA sales;

-- =========================
-- TABLES
-- =========================
CREATE TABLE sales.customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(200) UNIQUE,
    created_date DATE DEFAULT CURRENT_DATE
);

CREATE TABLE sales.orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_amount DECIMAL(12,2),
    order_date DATE,
    CONSTRAINT fk_customer FOREIGN KEY (customer_id)
        REFERENCES sales.customers(customer_id)
);

-- ALTER TABLE
ALTER TABLE sales.customers ADD phone VARCHAR(20);
ALTER TABLE sales.customers ALTER COLUMN phone TYPE VARCHAR(50);
ALTER TABLE sales.customers DROP COLUMN phone;

-- RENAME
ALTER TABLE sales.customers RENAME TO customer_master;
ALTER TABLE sales.customer_master RENAME TO customers;

-- INDEX
CREATE INDEX idx_orders_customer ON sales.orders(customer_id);
CREATE UNIQUE INDEX idx_customers_email ON sales.customers(email);

-- VIEW
CREATE VIEW sales.customer_orders AS
SELECT c.customer_id, c.customer_name, o.order_id, o.order_amount
FROM sales.customers c
JOIN sales.orders o ON c.customer_id = o.customer_id;

-- MATERIALIZED VIEW
CREATE MATERIALIZED VIEW sales.mv_customer_sales AS
SELECT customer_id, SUM(order_amount) total_sales
FROM sales.orders
GROUP BY customer_id;

-- SEQUENCE
CREATE SEQUENCE sales.order_seq START WITH 1 INCREMENT BY 1;

-- FUNCTION
CREATE OR REPLACE FUNCTION sales.get_order_count(p_customer_id INT)
RETURNS INT
LANGUAGE SQL
AS $$
    SELECT COUNT(*) FROM sales.orders WHERE customer_id = p_customer_id;
$$;

-- STORED PROCEDURE
CREATE OR REPLACE PROCEDURE sales.insert_customer(
    p_id INT,
    p_name VARCHAR(100)
)
LANGUAGE SQL
AS $$
    INSERT INTO sales.customers(customer_id, customer_name)
    VALUES(p_id, p_name);
$$;

-- TRIGGER
CREATE OR REPLACE FUNCTION sales.audit_order()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_orders_audit
BEFORE INSERT ON sales.orders
FOR EACH ROW
EXECUTE FUNCTION sales.audit_order();

-- =========================
-- DML
-- =========================
INSERT INTO sales.customers(customer_id, customer_name, email)
VALUES (1, 'John Doe', 'john@example.com');

INSERT INTO sales.orders(order_id, customer_id, order_amount, order_date)
VALUES (1001, 1, 500.00, CURRENT_DATE);

UPDATE sales.orders
SET order_amount = 650.00
WHERE order_id = 1001;

DELETE FROM sales.orders
WHERE order_id = 1001;

MERGE INTO sales.customers tgt
USING (SELECT 1 customer_id, 'John Doe Updated' customer_name) src
ON (tgt.customer_id = src.customer_id)
WHEN MATCHED THEN
    UPDATE SET customer_name = src.customer_name
WHEN NOT MATCHED THEN
    INSERT (customer_id, customer_name)
    VALUES (src.customer_id, src.customer_name);

-- =========================
-- QUERIES
-- =========================
SELECT * FROM sales.customers;

SELECT customer_name, COUNT(*)
FROM sales.orders o
JOIN sales.customers c ON o.customer_id = c.customer_id
GROUP BY customer_name
HAVING COUNT(*) > 0;

-- SUBQUERY
SELECT *
FROM sales.customers
WHERE customer_id IN (
    SELECT customer_id
    FROM sales.orders
    WHERE order_amount > 100
);

-- CTE
WITH high_value_orders AS (
    SELECT * FROM sales.orders WHERE order_amount > 1000
)
SELECT * FROM high_value_orders;

-- RECURSIVE CTE
WITH RECURSIVE nums AS (
    SELECT 1 n
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 10
)
SELECT * FROM nums;

-- WINDOW FUNCTION
SELECT order_id,
       customer_id,
       order_amount,
       ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_amount DESC) rn
FROM sales.orders;

-- UNION
SELECT customer_id FROM sales.customers
UNION
SELECT customer_id FROM sales.orders;

-- CASE
SELECT order_id,
       CASE
           WHEN order_amount > 1000 THEN 'HIGH'
           ELSE 'NORMAL'
       END AS category
FROM sales.orders;

-- =========================
-- TRANSACTION
-- =========================
BEGIN;
INSERT INTO sales.customers(customer_id, customer_name)
VALUES (2, 'Jane');
COMMIT;

BEGIN;
UPDATE sales.customers
SET customer_name = 'Rollback User'
WHERE customer_id = 2;
ROLLBACK;

-- COMMENTS
COMMENT ON TABLE sales.customers IS 'Customer Master Table';
COMMENT ON COLUMN sales.customers.customer_name IS 'Customer Name';

-- GRANT / REVOKE
GRANT SELECT, INSERT ON sales.customers TO app_user;
REVOKE INSERT ON sales.customers FROM app_user;

-- DROP OBJECTS
DROP VIEW IF EXISTS sales.customer_orders;
DROP MATERIALIZED VIEW IF EXISTS sales.mv_customer_sales;
DROP INDEX IF EXISTS idx_orders_customer;
DROP TABLE IF EXISTS sales.orders;
DROP TABLE IF EXISTS sales.customers;
DROP SCHEMA IF EXISTS sales CASCADE;

-- =====================================================
-- SCENARIO: CREATE TABLE + ALTER TABLE RECONSTRUCTION
-- DDLs should be combined to derive the latest schema
-- =====================================================

CREATE SCHEMA abc;

CREATE TABLE abc.Table1 (
    id INT,
    name VARCHAR(100)
);

-- =====================================================
-- ALTER TABLE statements that MUST be applied
-- =====================================================

ALTER TABLE abc.Table1
    ADD COLUMN email VARCHAR(200);

ALTER TABLE abc.Table1
    ADD COLUMN created_date TIMESTAMP;

ALTER TABLE abc.Table1
    ALTER COLUMN name TYPE VARCHAR(200);

ALTER TABLE abc.Table1
    ALTER COLUMN email SET NOT NULL;

ALTER TABLE abc.Table1
    ADD CONSTRAINT pk_table1 PRIMARY KEY (id);

ALTER TABLE abc.Table1
    DROP COLUMN created_date;

-- =====================================================
-- ALTER TABLE statements that SHOULD BE SKIPPED
-- (Metadata/Admin operations)
-- =====================================================

ALTER TABLE abc.Table1 OWNER TO abc_ddlmgr;

ALTER TABLE abc.Table1 SET TABLESPACE userspace1;

ALTER TABLE abc.Table1 SET (
    autovacuum_enabled = true
);

ALTER TABLE abc.Table1 ENABLE TRIGGER ALL;

ALTER TABLE abc.Table1 DISABLE TRIGGER ALL;

-- =====================================================
-- EXPECTED LATEST TABLE SCHEMA
-- =====================================================
--
-- CREATE TABLE abc.Table1 (
--     id INT,
--     name VARCHAR(200),
--     email VARCHAR(200) NOT NULL,
--     CONSTRAINT pk_table1 PRIMARY KEY (id)
-- );
--
-- Notes:
-- 1. CREATE TABLE + applicable ALTER TABLE statements
--    should be merged.
-- 2. OWNER TO, TABLESPACE, storage parameters,
--    ENABLE/DISABLE TRIGGER operations should be ignored.
--
