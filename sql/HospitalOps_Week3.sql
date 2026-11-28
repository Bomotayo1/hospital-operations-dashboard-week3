/* =====================================================================
   Hospital Operations - Week 3 (AnalystLab Africa Experience Lab)
   Track A: Data Analytics. SQL Server.

   Raw tables (imported as text, never changed):
     encounters, procedures, payers, organizations, patients_raw
   Clean tables built in Part 2:
     encounters_clean, patients_clean, payers_clean,
     organizations_clean, procedures_clean, procedure_dim

   patients_raw contains personal details. Never select all of it,
   and never load it into Power BI or publish it.
   Run Part 2 once only: the tables cannot be created twice.
   Do not run the supplied create_hospital_db.sql (it is written for
   MySQL and drops a database called hospital_db).
   ===================================================================== */

CREATE DATABASE HospitalOps;
GO
USE HospitalOps;
GO


/* =====================================================================
   PART 1. INSPECTION
   ===================================================================== */

/* 1.1 First column names (a hidden character can be stuck on them) */
SELECT 'encounters' AS tbl, name FROM sys.columns WHERE object_id = OBJECT_ID('encounters')   AND column_id = 1
UNION ALL SELECT 'procedures',    name FROM sys.columns WHERE object_id = OBJECT_ID('procedures')    AND column_id = 1
UNION ALL SELECT 'payers',        name FROM sys.columns WHERE object_id = OBJECT_ID('payers')        AND column_id = 1
UNION ALL SELECT 'organizations', name FROM sys.columns WHERE object_id = OBJECT_ID('organizations') AND column_id = 1
UNION ALL SELECT 'patients_raw',  name FROM sys.columns WHERE object_id = OBJECT_ID('patients_raw')  AND column_id = 1;

/* 1.2 Are the ID columns unique? total_rows must equal unique_ids */
SELECT 'encounters' AS tbl, COUNT(*) AS total_rows, COUNT(DISTINCT Id) AS unique_ids FROM encounters
UNION ALL SELECT 'patients_raw',  COUNT(*), COUNT(DISTINCT Id) FROM patients_raw
UNION ALL SELECT 'payers',        COUNT(*), COUNT(DISTINCT Id) FROM payers
UNION ALL SELECT 'organizations', COUNT(*), COUNT(DISTINCT Id) FROM organizations;

/* 1.3 Orphan checks (foreign keys). Expect 0 each. */
SELECT 'encounters without patient' AS check_name, COUNT(*) AS n FROM encounters e
  WHERE NOT EXISTS (SELECT 1 FROM patients_raw p WHERE p.Id = e.PATIENT)
UNION ALL SELECT 'encounters without payer', COUNT(*) FROM encounters e
  WHERE NOT EXISTS (SELECT 1 FROM payers p WHERE p.Id = e.PAYER)
UNION ALL SELECT 'encounters without organisation', COUNT(*) FROM encounters e
  WHERE NOT EXISTS (SELECT 1 FROM organizations o WHERE o.Id = e.ORGANIZATION)
UNION ALL SELECT 'procedures without encounter', COUNT(*) FROM procedures pr
  WHERE NOT EXISTS (SELECT 1 FROM encounters e WHERE e.Id = pr.ENCOUNTER);

/* 1.4 Dates and durations. Timestamps are text such as 2011-01-02T09:26:36Z,
   so the T and Z are stripped before converting (style 120). */
SELECT
  MIN(TRY_CONVERT(datetime2(0), REPLACE(REPLACE([START],'T',' '),'Z',''), 120)) AS first_start,
  MAX(TRY_CONVERT(datetime2(0), REPLACE(REPLACE([START],'T',' '),'Z',''), 120)) AS last_start,
  SUM(CASE WHEN TRY_CONVERT(datetime2(0), REPLACE(REPLACE([START],'T',' '),'Z',''), 120) IS NULL THEN 1 ELSE 0 END) AS bad_start,
  SUM(CASE WHEN TRY_CONVERT(datetime2(0), REPLACE(REPLACE([STOP],'T',' '),'Z',''), 120)  IS NULL THEN 1 ELSE 0 END) AS bad_stop,
  SUM(CASE WHEN DATEDIFF(SECOND,
        TRY_CONVERT(datetime2(0), REPLACE(REPLACE([START],'T',' '),'Z',''), 120),
        TRY_CONVERT(datetime2(0), REPLACE(REPLACE([STOP],'T',' '),'Z',''), 120)) > 86400 THEN 1 ELSE 0 END) AS over_24h,
  SUM(CASE WHEN DATEDIFF(SECOND,
        TRY_CONVERT(datetime2(0), REPLACE(REPLACE([START],'T',' '),'Z',''), 120),
        TRY_CONVERT(datetime2(0), REPLACE(REPLACE([STOP],'T',' '),'Z',''), 120)) < 0 THEN 1 ELSE 0 END) AS negative
FROM encounters;

/* 1.5 Costs and coverage */
SELECT
  SUM(TRY_CAST(TOTAL_CLAIM_COST AS DECIMAL(18,2)))                                  AS total_claim_cost,
  SUM(TRY_CAST(PAYER_COVERAGE   AS DECIMAL(18,2)))                                  AS total_coverage,
  SUM(CASE WHEN TRY_CAST(PAYER_COVERAGE AS DECIMAL(18,2)) = 0 THEN 1 ELSE 0 END)    AS zero_coverage,
  SUM(CASE WHEN TRY_CAST(TOTAL_CLAIM_COST AS DECIMAL(18,2)) = 0 THEN 1 ELSE 0 END)  AS zero_claim_cost,
  SUM(CASE WHEN TRY_CAST(TOTAL_CLAIM_COST AS DECIMAL(18,2)) IS NULL
            OR TRY_CAST(PAYER_COVERAGE   AS DECIMAL(18,2)) IS NULL
            OR TRY_CAST(BASE_ENCOUNTER_COST AS DECIMAL(18,2)) IS NULL THEN 1 ELSE 0 END) AS non_numeric
FROM encounters;


/* =====================================================================
   PART 2. CLEAN TABLES (raw tables are left unchanged). Run once.
   Personal columns (names, addresses, ZIP, coordinates, exact birth
   dates) are deliberately left out of patients_clean.
   ===================================================================== */

SELECT
    e.Id                                              AS encounter_id,
    x.start_dt,
    x.stop_dt,
    e.PATIENT                                         AS patient_id,
    e.ORGANIZATION                                    AS organization_id,
    e.PAYER                                           AS payer_id,
    e.ENCOUNTERCLASS                                  AS encounter_class,
    e.CODE                                            AS encounter_code,
    e.DESCRIPTION                                     AS encounter_description,
    TRY_CAST(e.BASE_ENCOUNTER_COST AS DECIMAL(18,2))  AS base_encounter_cost,
    TRY_CAST(e.TOTAL_CLAIM_COST    AS DECIMAL(18,2))  AS total_claim_cost,
    TRY_CAST(e.PAYER_COVERAGE      AS DECIMAL(18,2))  AS payer_coverage,
    YEAR(x.start_dt)                                  AS start_year,
    DATEDIFF(SECOND, x.start_dt, x.stop_dt) / 3600.0  AS duration_hours,
    CASE WHEN DATEDIFF(SECOND, x.start_dt, x.stop_dt) > 86400 THEN 1 ELSE 0 END AS is_over_24h,
    CASE WHEN TRY_CAST(e.PAYER_COVERAGE   AS DECIMAL(18,2)) = 0 THEN 1 ELSE 0 END AS is_zero_coverage,
    CASE WHEN TRY_CAST(e.TOTAL_CLAIM_COST AS DECIMAL(18,2)) = 0 THEN 1 ELSE 0 END AS is_zero_claim_cost
INTO encounters_clean
FROM encounters e
CROSS APPLY (SELECT
    TRY_CONVERT(datetime2(0), REPLACE(REPLACE(e.[START],'T',' '),'Z',''), 120) AS start_dt,
    TRY_CONVERT(datetime2(0), REPLACE(REPLACE(e.[STOP], 'T',' '),'Z',''), 120) AS stop_dt) x;

SELECT Id AS patient_id,
       YEAR(TRY_CONVERT(date, BIRTHDATE, 23)) AS birth_year,
       CASE WHEN DEATHDATE IS NULL OR DEATHDATE = '' THEN 0 ELSE 1 END AS is_deceased,
       GENDER AS gender, RACE AS race, ETHNICITY AS ethnicity, MARITAL AS marital_status
INTO patients_clean
FROM patients_raw;

SELECT Id AS payer_id, NAME AS payer_name INTO payers_clean FROM payers;

SELECT Id AS organization_id, NAME AS organization_name, CITY AS city, STATE AS state
INTO organizations_clean FROM organizations;

/* One description per procedure code (4 codes carry more than one description) */
WITH ranked AS (
  SELECT CODE, DESCRIPTION,
         ROW_NUMBER() OVER (PARTITION BY CODE ORDER BY COUNT(*) DESC, DESCRIPTION) AS rn
  FROM procedures
  GROUP BY CODE, DESCRIPTION)
SELECT CODE AS procedure_code, DESCRIPTION AS procedure_description
INTO procedure_dim
FROM ranked WHERE rn = 1;

SELECT ROW_NUMBER() OVER (ORDER BY [START], PATIENT, ENCOUNTER, CODE) AS procedure_row_id,
       ENCOUNTER AS encounter_id,
       PATIENT   AS patient_id,
       CODE      AS procedure_code,
       TRY_CAST(BASE_COST AS DECIMAL(18,2)) AS base_cost,
       TRY_CONVERT(datetime2(0), REPLACE(REPLACE([START],'T',' '),'Z',''), 120) AS start_dt
INTO procedures_clean
FROM procedures;

/* Check: 27,891 | 101,514,375.52 | 31,097,506.99 | 13,586 | 75 */
SELECT COUNT(*) AS n, SUM(total_claim_cost) AS claim, SUM(payer_coverage) AS coverage,
       SUM(is_zero_coverage) AS zero_cov, SUM(is_over_24h) AS over_24h
FROM encounters_clean;

/* Check: 974 | 10 | 1 | 47,701 | 157 */
SELECT (SELECT COUNT(*) FROM patients_clean)      AS patients,
       (SELECT COUNT(*) FROM payers_clean)        AS payers,
       (SELECT COUNT(*) FROM organizations_clean) AS orgs,
       (SELECT COUNT(*) FROM procedures_clean)    AS procedures,
       (SELECT COUNT(*) FROM procedure_dim)       AS procedure_codes;


/* =====================================================================
   PART 3. OPERATIONAL QUESTIONS
   ===================================================================== */

-- Q1: How have encounter volumes changed over time?
SELECT
    YEAR(start_dt) AS encounter_year,
    COUNT(*)       AS encounter_count
FROM encounters_clean
GROUP BY YEAR(start_dt)
ORDER BY encounter_year;

-- Q2: Which encounter classes account for the largest proportion of encounters?
SELECT
    encounter_class,
    COUNT(*) AS encounter_count,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS pct_of_total
FROM encounters_clean
GROUP BY encounter_class
ORDER BY encounter_count DESC;

-- Q3: What proportion of encounters lasted more than 24 hours (valid start and stop only)?
SELECT SUM(is_over_24h) AS over_24h, COUNT(*) AS valid_encounters,
       100.0 * SUM(is_over_24h) / COUNT(*) AS pct_over_24h
FROM encounters_clean
WHERE start_dt IS NOT NULL AND stop_dt IS NOT NULL;

-- Q4: How do total claim costs vary across encounter classes? (total, average and median)
SELECT DISTINCT encounter_class,
       COUNT(*)              OVER (PARTITION BY encounter_class) AS encounters,
       SUM(total_claim_cost) OVER (PARTITION BY encounter_class) AS class_claim_total,
       AVG(total_claim_cost) OVER (PARTITION BY encounter_class) AS avg_claim_cost,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_claim_cost)
                             OVER (PARTITION BY encounter_class) AS median_claim_cost
FROM encounters_clean
ORDER BY class_claim_total DESC;

-- Q5: How much payer coverage is recorded, and how many encounters have zero coverage?
SELECT COUNT(*) AS encounters, SUM(payer_coverage) AS total_coverage,
       SUM(total_claim_cost) AS total_claim_cost,
       100.0 * SUM(payer_coverage) / SUM(total_claim_cost) AS coverage_pct_of_cost,
       SUM(is_zero_coverage) AS zero_coverage_encounters,
       100.0 * SUM(is_zero_coverage) / COUNT(*) AS zero_coverage_pct
FROM encounters_clean;

-- Q5 detail: who are the zero-coverage encounters?
SELECT CASE WHEN p.payer_name = 'NO_INSURANCE' THEN 'No-insurance payer' ELSE 'Named payer' END AS payer_type,
       COUNT(*) AS zero_coverage_encounters
FROM encounters_clean e
JOIN payers_clean p ON p.payer_id = e.payer_id
WHERE e.is_zero_coverage = 1
GROUP BY CASE WHEN p.payer_name = 'NO_INSURANCE' THEN 'No-insurance payer' ELSE 'Named payer' END;

-- Q6: Which procedures occur most frequently? (grouped by code)
SELECT TOP 10 d.procedure_description, pr.procedure_code,
       COUNT(*) AS times_performed, AVG(pr.base_cost) AS avg_base_cost
FROM procedures_clean pr
JOIN procedure_dim d ON d.procedure_code = pr.procedure_code
GROUP BY pr.procedure_code, d.procedure_description
ORDER BY times_performed DESC;

-- Q7: Which procedures have the highest average base cost?
-- Only procedures performed at least 30 times: a few events give an unreliable average.
SELECT TOP 10 d.procedure_description, pr.procedure_code,
       COUNT(*) AS times_performed, AVG(pr.base_cost) AS avg_base_cost
FROM procedures_clean pr
JOIN procedure_dim d ON d.procedure_code = pr.procedure_code
GROUP BY pr.procedure_code, d.procedure_description
HAVING COUNT(*) >= 30
ORDER BY avg_base_cost DESC;

-- Q8: How do average total claim costs vary by payer?
SELECT p.payer_name, COUNT(*) AS encounters, AVG(e.total_claim_cost) AS avg_claim_cost
FROM encounters_clean e
JOIN payers_clean p ON p.payer_id = e.payer_id
GROUP BY p.payer_name
ORDER BY avg_claim_cost DESC;
