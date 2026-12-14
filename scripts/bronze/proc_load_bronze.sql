/*
=====================================================
Stored Procedure: Load Bronze Layer (source -> bronze)
=====================================================
Script Purpose: Loads daata into 'bronze' schema from external csv files.	
	It performs the following actions:
	-Truncates the bronze tables before loading data.
	-Uses the "COPY" command to load data from csv files to bronze tables.

Parameters: None.
	This stored procedure does not accept any parameter or return any values.

Usage Example: 
	CALL bronze.load();
=====================================================	
*/


CREATE OR REPLACE PROCEDURE bronze.load() 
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
	RAISE NOTICE 'Loading Bronze Layer';
	RAISE NOTICE '==============================================';

	
	-- CRM Tables
    RAISE NOTICE '------------------------------------------------';
    RAISE NOTICE 'Loading CRM Tables';
    RAISE NOTICE '------------------------------------------------';
	
	RAISE NOTICE '>> Truncating Table: bronze.crm_cust_info';
	start_time := clock_timestamp();
	
	TRUNCATE TABLE bronze.crm_cust_info;
	RAISE NOTICE '>> Inserting Data into Table: bronze.crm_cust_info';
	COPY bronze.crm_cust_info FROM 'C:\Users\Public\sql-data-warehouse-project\datasets\source_crm\cust_info.csv'	
	WITH (FORMAT csv, HEADER true, DELIMITER ',');
	end_time := clock_timestamp();
	RAISE NOTICE '>> Load Time :% seconds',EXTRACT(EPOCH FROM(end_time - start_time)) ;
	RAISE NOTICE '>>-----------------------------';

	start_time := clock_timestamp();
	RAISE NOTICE '>> Truncating Table: bronze.crm_prd_info';
	TRUNCATE TABLE bronze.crm_prd_info;
	RAISE NOTICE '>> Inserting Data into Table: bronze.crm_prd_info';
	COPY bronze.crm_prd_info FROM 'C:\Users\Public\sql-data-warehouse-project\datasets\source_crm\prd_info.csv'
	WITH (FORMAT csv, HEADER true, DELIMITER ',');
	end_time := clock_timestamp();
	RAISE NOTICE '>> Load Time :% seconds',EXTRACT(EPOCH FROM(end_time - start_time)) ;
	RAISE NOTICE '>>-----------------------------';

	start_time := clock_timestamp();
	RAISE NOTICE '>> Truncating Table: bronze.crm_sales_details';
	TRUNCATE TABLE bronze.crm_sales_details;
	RAISE NOTICE '>> Inserting Data into Table: bronze.crm_sales_details';
	COPY bronze.crm_sales_details FROM 'C:\Users\Public\sql-data-warehouse-project\datasets\source_crm\sales_details.csv'
	WITH (FORMAT csv, HEADER true, DELIMITER ',');
	end_time := clock_timestamp();
	RAISE NOTICE '>> Load Time :% seconds',EXTRACT(EPOCH FROM(end_time - start_time)) ;
	RAISE NOTICE '>>-----------------------------';
	
	-- ERP Tables
    RAISE NOTICE '------------------------------------------------';
    RAISE NOTICE 'Loading ERP Tables';
    RAISE NOTICE '------------------------------------------------';

	start_time = clock_timestamp();
	RAISE NOTICE '>> Truncating Table: bronze.erp_cust_az12';
	TRUNCATE TABLE bronze.erp_cust_az12;
	RAISE NOTICE '>> Inserting Data into Table: bronze.erp_cust_az12';
	COPY bronze.erp_cust_az12 FROM 'C:\Users\Public\sql-data-warehouse-project\datasets\source_erp\CUST_AZ12.csv'
	WITH (FORMAT csv, HEADER true, DELIMITER ',');
	end_time = clock_timestamp();
	RAISE NOTICE '>>Load Time : % seconds', EXTRACT(EPOCH FROM (end_time - start_time));
	RAISE NOTICE '>>-------------------';

	start_time = clock_timestamp();
	RAISE NOTICE '>> Truncating Table: bronze.erp_loc_a101';
	TRUNCATE TABLE bronze.erp_loc_a101;
	RAISE NOTICE '>> Inserting Data into Table: bronze.erp_loc_a101';
	COPY bronze.erp_loc_a101 FROM 'C:\Users\Public\sql-data-warehouse-project\datasets\source_erp\LOC_A101.csv'
	WITH (FORMAT csv, HEADER true, DELIMITER ',');
	end_time = clock_timestamp();
	RAISE NOTICE '>>Load Time : % seconds', EXTRACT(EPOCH FROM (end_time - start_time));
	RAISE NOTICE '>>-------------------';

	start_time = clock_timestamp();
	RAISE NOTICE '>> Truncating Table: bronze.erp_px_cat_g1v2';
	TRUNCATE TABLE bronze.erp_px_cat_g1v2;
	RAISE NOTICE '>> Inserting Data into Table: bronze.erp_px_cat_g1v2';
	COPY bronze.erp_px_cat_g1v2 FROM 'C:\Users\Public\sql-data-warehouse-project\datasets\source_erp\PX_CAT_G1V2.csv'
	WITH (FORMAT csv, HEADER true, DELIMITER ',');
	end_time = clock_timestamp();
	RAISE NOTICE '>>Load Time : % seconds', EXTRACT(EPOCH FROM (end_time - start_time));
	RAISE NOTICE '>>-------------------';

	batch_end_time = clock_timestamp();
	RAISE NOTICE '>>Batch Load Duration: % seconds', EXTRACT(EPOCH FROM(batch_end_time - batch_start_time));
	
EXCEPTION WHEN OTHERS THEN 
	RAISE NOTICE '================================================';
	RAISE NOTICE 'ERROR OCCURRED DURING LOADING BRONZE LAYER';
	RAISE NOTICE 'ERROR Message: %',SQLERRM;
	RAISE NOTICE 'ERROR STATE: %',SQLSTATE;
	RAISE NOTICE '================================================';
END;
$$;
