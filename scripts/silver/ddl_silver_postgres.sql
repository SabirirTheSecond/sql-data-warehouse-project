-- check for NULLs or DUPLICAtes 
SELECT prd_id, COUNT(*)
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) >1 OR prd_id IS NULL

SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm)

-- CHECK for Negatives or Nulls:
SELECT  prd_id,  prd_cost
FROM silver.crm_prd_info
WHERE prd_cost <0 OR prd_cost IS NULL

SELECT DISTINCT prd_line
FROM silver.crm_prd_info

-- Checking for end dates that are smaller than start dates
SELECT prd_id,
prd_key,
prd_nm,
prd_line,
prd_start_dt,
prd_end_dt,
prd_start_dt
FROM silver.crm_prd_info
WHERE prd_key IN ('AC-HE-HL-U509-R','AC-HE-HL-U509')

SELECT * FROM  silver.crm_prd_info