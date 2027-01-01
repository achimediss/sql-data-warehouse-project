/*
===============================================================================
DDL Script: Create Gold Views
===============================================================================
Script Purpose:
    This script creates views for the Gold layer in the data warehouse. 
    The Gold layer represents the final dimension and fact tables (Star Schema)

    Each view performs transformations and combines data from the Silver layer 
    to produce a clean, enriched, and business-ready dataset.

Usage:
    - These views can be queried directly for analytics and reporting.
===============================================================================
*/

-- =============================================================================
-- Create Dimension: gold.dim_customers
-- =============================================================================
IF OBJECT_ID('gold.dim_customers', 'V') IS NOT NULL
    DROP VIEW gold.dim_customers;
GO

CREATE VIEW gold.dim_customers AS
	SELECT 
	ROW_NUMBER() OVER(ORDER BY ci.cst_id) AS customer_key,
	ci.cst_id AS customer_id,
	ci.cst_key AS customer_numbers,
	ci.cst_firstname AS first_name,
	ci.cst_lastname AS last_name,
	ca.bdate AS birth_date,
	cl.cntry AS country,
	CASE 
	WHEN ci.cst_gndr <> 'n/a' THEN ci.cst_gndr
	ELSE COALESCE(ca.gen, 'n/a')
	END AS gender,
	ci.cst_marital_status AS marital_status,
	ci.cst_create_date AS create_date
	from silver.crm_cust_info AS ci
	LEFT JOIN silver.erp_cust_az12 AS ca
	ON ci.cst_key = ca.cid
	LEFT JOIN silver.erp_loc_a101 AS cl
	ON ci.cst_key = cl.cid;

GO
-- =============================================================================
-- Create Dimension: gold.dim_products
-- =============================================================================
IF OBJECT_ID('gold.dim_products', 'V') IS NOT NULL
    DROP VIEW gold.dim_products;
GO
  
CREATE VIEW gold.dim_products AS
SELECT
	ROW_NUMBER() OVER(ORDER BY pr.prd_id) AS product_key,
	pr.prd_id AS product_id,
	pr.prd_key AS product_number,
	pr.prd_nm AS product_name,
	pr.cat_id AS product_category,
	pc.cat AS category,
	pr.prd_cost AS cost,
	pr.prd_line,
	pc.subcat AS sub_category,
	pc.maintenance,
	pr.prd_start_dt AS start_date
FROM silver.crm_prd_info AS pr
LEFT JOIN silver.erp_px_cat_g1v2 AS pc
ON pr.cat_id = pc.id WHERE pr.prd_end_dt IS NULL; --FILTER OUT HISTORICAL DATA
GO

-- =============================================================================
-- Create Fact Table: gold.fact_sales
-- =============================================================================
IF OBJECT_ID('gold.fact_sales', 'V') IS NOT NULL
    DROP VIEW gold.fact_sales;
GO

CREATE VIEW gold.fact_sales AS
SELECT 
ss.sls_ord_num AS order_number,
pr.product_key,
cu.customer_key,
ss.sls_order_dt AS order_date,
ss.sls_ship_dt AS shipping_date,
ss.sls_due_dt AS due_date,
ss.sls_sales AS sales_amount,
ss.sls_quantity AS quantity,
ss.sls_price
FROM silver.crm_sales_details AS ss
LEFT JOIN gold.dim_products AS pr
ON ss.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customers AS cu
ON ss.sls_cust_id = cu.customer_id;
