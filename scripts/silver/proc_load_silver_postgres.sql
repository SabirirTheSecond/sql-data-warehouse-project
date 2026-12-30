/*
==============================================================================
 	STORED PROCEDURE: Load Silver Layer (Bronze -> Silver)
	==============================================================================
	Script Purpose:
		This stored procedure performs the ETL (Extract, Transform, Load) process
	    to populate the 'silver' schema tables from the 'bronze' schema.
	    Actions Performed:
	        - Truncates Silver tables.
	        - Inserts transformed and cleansed data from Bronze into Silver tables.
	Parameters:
	    None.
	    This stored procedure does not accept any parameters or return any values.
	Usage Example:
    	CALL silver.load_silver();
==============================================================================
*/

CREATE OR REPLACE PROCEDURE silver.load()
LANGUAGE plpgsql
AS $$
DECLARE 
start_time TIMESTAMP;
end_time TIMESTAMP;
batch_start_time TIMESTAMP;
batch_end_time TIMESTAMP;
BEGIN 
	batch_start_time = clock_timestamp();
	RAISE NOTICE '==============================================';
	RAISE NOTICE 'Loading Silver Layer';
	RAISE NOTICE '==============================================';

	-- CRM Tables
    RAISE NOTICE '------------------------------------------------';
    RAISE NOTICE 'Loading CRM Tables';
    RAISE NOTICE '------------------------------------------------';
	
RAISE NOTICE '>>TRUNCATE TABLE silver.crm_cust_info';
start_time := clock_timestamp();
TRUNCATE TABLE silver.crm_cust_info;
RAISE NOTICE '>>LOADING TABLE silver.crm_cust_info';
INSERT INTO silver.crm_cust_info(
	cst_id,
    cst_key,
    cst_firstname,
    cst_lastname,
    cst_marital_status,
    cst_gndr,
    cst_create_date)
	
SELECT cst_id,
    cst_key,
    cst_firstname,
    cst_lastname,
    cst_marital_status,
    cst_gndr,
    cst_create_date
FROM
	(SELECT cst_id,
		cst_key,
		TRIM(cst_firstname) AS cst_firstname,
		TRIM(cst_lastname) AS cst_lastname,
		CASE
	      WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
	      WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
	      ELSE 'N/A'
		END AS cst_marital_status,
		CASE
	      WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
	      WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
	      ELSE 'N/A'
		END AS cst_gndr,
		cst_create_date,
		ROW_NUMBER() OVER(PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
	FROM bronze.crm_cust_info
	WHERE cst_id IS NOT NULL
	) AS t
WHERE  flag_last =1 ;
	end_time := clock_timestamp();
	RAISE NOTICE '>> Load Time :% seconds',EXTRACT(EPOCH FROM(end_time - start_time)) ;
	RAISE NOTICE '>>-----------------------------';
	
-- SILVER crm_prd_info
RAISE NOTICE '>>TRUNCATE TABLE silver.crm_prd_info';
start_time := clock_timestamp();
TRUNCATE TABLE silver.crm_prd_info;
RAISE NOTICE '>>LOADING TABLE silver.crm_prd_info';
INSERT INTO silver.crm_prd_info(
prd_id,
cat_id,
prd_key,
prd_nm,
prd_cost,
prd_line,
prd_start_dt,
prd_end_dt
)
SELECT prd_id,
REPLACE(SUBSTRING(prd_key,1,5), '-', '_') AS cat_id,
SUBSTRING(prd_key, 7,LENGTH(prd_key)) AS prd_key,
prd_nm,
COALESCE(prd_cost, 0) AS prd_cost, -- Equivalent of SQL Server's ISNULL()

CASE UPPER(TRIM(prd_line))
	WHEN 'M' THEN 'Mountain'
	WHEN 'R' THEN 'Road'
	WHEN 'S' THEN 'other Sales'
	WHEN 'T' THEN 'Touring'
	ELSE 'N/A'
END AS prd_line,	
prd_start_dt,
LEAD(prd_start_dt) OVER(PARTITION BY prd_key ORDER BY prd_start_dt )-1 AS prd_end_dt
FROM bronze.crm_prd_info
WHERE SUBSTRING(prd_key, 7,LENGTH(prd_key))  IN (
	SELECT sls_prd_key
	FROM bronze.crm_sales_details
);
end_time := clock_timestamp();
RAISE NOTICE '>> Load Time :% seconds', EXTRACT(EPOCH FROM(end_time - start_time));
RAISE NOTICE '================================';
-- INSERT crm_sales_details
start_time := clock_timestamp();
RAISE NOTICE '>>TRUNCATE TABLE silver.crm_sales_details';
TRUNCATE TABLE silver.crm_sales_details;
RAISE NOTICE '>>LOADING TABLE silver.crm_sales_details';
INSERT INTO silver.crm_sales_details(
sls_ord_num,
sls_prd_key,
sls_cust_id,
sls_order_dt,
sls_ship_dt,
sls_due_dt,
sls_sales,
sls_quantity,
sls_price
)

SELECT 
sls_ord_num,
sls_prd_key,
sls_cust_id,
--  Handling Invalid Data
CASE WHEN sls_order_dt =0 -- dates are stored as Integers CHeck fo 0s
	OR LENGTH(sls_order_dt::text) <> 8 -- Check for incorrect date length
	THEN NULL
ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE) -- Cast it Indirectly to Date
END AS sls_order_dt,
CASE WHEN sls_ship_dt =0 
	OR LENGTH(sls_ship_dt::text) <> 8
	THEN NULL
ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
END AS sls_ship_dt,
CASE WHEN sls_due_dt =0 
	OR LENGTH(sls_due_dt::text) <> 8
	THEN NULL
ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
END AS sls_due_dt,
CASE WHEN sls_sales IS NULL OR sls_sales <=0 OR sls_sales != sls_quantity * ABS(sls_price)
	THEN sls_quantity * ABS(sls_price) 
	ELSE sls_sales
END AS sls_sales,
sls_quantity,
CASE WHEN sls_price <=0 OR sls_price IS NULL
	THEN sls_sales / NULLIF(sls_quantity, 0)
	ELSE sls_price
END AS sls_price
FROM bronze.crm_sales_details
;
end_time := clock_timestamp();
RAISE NOTICE '>> Load Time :% seconds', EXTRACT(EPOCH FROM(end_time - start_time));
RAISE NOTICE '================================';
-- Silver ERP tables
-- INSERTING erp_cust_az12
start_time := clock_timestamp();
RAISE NOTICE '>>TRUNCATE TABLE silver.erp_cust_az12';
TRUNCATE TABLE silver.erp_cust_az12;
RAISE NOTICE '>>LOADING TABLE silver.erp_cust_az12';
INSERT INTO  silver.erp_cust_az12(
cid,
bdate,
gen
)
SELECT
-- cid,
CASE WHEN cid LIKE 'NAS%'
	THEN SUBSTRING(cid,4, LENGTH(cid))
	ELSE cid
END cid,
CASE WHEN bdate > CURRENT_TIMESTAMP
THEN NULL
ELSE bdate
END AS bdate,
CASE 
 WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
 WHEN UPPER(TRIM(gen)) IN ('M', 'MALE') THEN 'Male'
 ELSE 'N/A'
 
END AS gen
FROM bronze.erp_cust_az12 ;
end_time := clock_timestamp();
RAISE NOTICE '>> Load Time :% seconds', EXTRACT(EPOCH FROM(end_time - start_time));
RAISE NOTICE '================================';

-- Inserting silver.erp_loc_a101
start_time := clock_timestamp();
RAISE NOTICE '>>TRUNCATE TABLE silver.erp_loc_a101';
TRUNCATE TABLE silver.erp_loc_a101;
RAISE NOTICE '>>LOADING TABLE silver.erp_loc_a101';
INSERT INTO silver.erp_loc_a101(cid,cntry)
SELECT REPLACE(cid, '-','') AS cid,
CASE WHEN UPPER(TRIM(cntry)) IN ('US', 'USA', 'UNITED STATES') THEN 'United States'
	WHEN UPPER(TRIM(cntry))	IN ('DE', 'GERMANY') THEN 'Germany'
	WHEN  NULLIF(TRIM(cntry),'') IS NULL THEN 'N/A' 
	ELSE TRIM(cntry)
END AS cntry
FROM bronze.erp_loc_a101;
end_time := clock_timestamp();
RAISE NOTICE '>> Load Time :% seconds', EXTRACT(EPOCH FROM(end_time - start_time));
RAISE NOTICE '================================';

-- INSERTING silver.erp_px_cat_g1v2
start_time := clock_timestamp();
RAISE NOTICE '>>TRUNCATE TABLE silver.erp_px_cat_g1v2';
TRUNCATE TABLE silver.erp_px_cat_g1v2;
RAISE NOTICE '>>LOADING TABLE silver.erp_px_cat_g1v2';
INSERT INTO silver.erp_px_cat_g1v2(id, cat, subcat, maintenance)
SELECT id, cat, subcat, maintenance
FROM bronze.erp_px_cat_g1v2;

end_time := clock_timestamp();
RAISE NOTICE '>> Load Time :% seconds', EXTRACT(EPOCH FROM(end_time - start_time));
RAISE NOTICE '================================';
batch_end_time := clock_timestamp();
RAISE NOTICE '>>Batch Load Duration: % seconds', EXTRACT(EPOCH FROM(batch_end_time - batch_start_time));
EXCEPTION WHEN OTHERS THEN 
	RAISE NOTICE '================================================';
	RAISE NOTICE 'ERROR OCCURRED DURING LOADING SILVER LAYER';
	RAISE NOTICE 'ERROR Message: %',SQLERRM;
	RAISE NOTICE 'ERROR STATE: %',SQLSTATE;
	RAISE NOTICE 'EXCEPTION DETAIL: %',PG_EXCEPTION_DETAIL;
	RAISE NOTICE '================================================';
END ;
$$;
call silver.load();
