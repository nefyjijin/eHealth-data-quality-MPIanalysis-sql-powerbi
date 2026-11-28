
--==================================================================
--==================================================================
--PROJECT: eHealth -Patient Data Quality & MPI Analysis
--DATABASE : eHealth_DataQuality
--SCRIPT:Data_Profiling.sql
--PURPOSE:Initial exploration and profiling of raw data
--==================================================================
--==================================================================

USE [eHealth_DataQuality];

--DATABASE VERIFICATION

SELECT DB_NAME() AS CurrentDatabase;

--TOTAL RECORD COUNT

SELECT COUNT(*) AS TotalRecords FROM dbo.Healthcare_Raw;

--INSPECT RAW DATA

SELECT TOP 20 * FROM dbo.Healthcare_Raw;

--COLUMN NAMES AND DATA TYPES

SELECT 
		COLUMN_NAME,
		DATA_TYPE,
		CHARACTER_MAXIMUM_LENGTH,
		IS_NULLABLE
	FROM
	INFORMATION_SCHEMA.COLUMNS
	WHERE TABLE_NAME='Healthcare_Raw';

--MISSING VALUE ANALYSIS

SELECT 
	COUNT(*) AS TotalRecords,
	SUM(CASE WHEN Name IS NULL OR LTRIM(RTRIM(Name))='' THEN 1 ELSE 0 END) AS MissingName,
	SUM(CASE WHEN Age IS NULL  THEN 1 ELSE 0 END) AS MissingAge,
	SUM(CASE WHEN Gender IS NULL OR LTRIM(RTRIM(Gender))='' THEN 1 ELSE 0 END) AS MissingGender,
	SUM(CASE WHEN Hospital IS NULL OR LTRIM(RTRIM(Hospital))='' THEN 1 ELSE 0 END) AS MissingHospital,
	SUM(CASE WHEN Insurance_Provider IS NULL OR LTRIM(RTRIM(Insurance_Provider))='' THEN 1 ELSE 0 END) AS MissingInsurance
	FROM dbo.Healthcare_Raw;

--AGE DISTRIBUTION CHECK

SELECT 
	Age,
	COUNT(*) AS RecordCount
FROM dbo.Healthcare_Raw
GROUP BY Age
ORDER BY Age;

--ADMISSION TYPES CHECK

SELECT 
	Admission_Type,
	COUNT(*) AS RecordCount
FROM dbo.Healthcare_Raw
GROUP BY Admission_Type
ORDER BY RecordCount DESC;

--HOSPITAL ANALYSIS

--HOSPITAL COUNT
SELECT 
	COUNT(*) AS TotalRecords,
	COUNT(DISTINCT Hospital)
	AS UniqueHospitals
	FROM dbo.Healthcare_Raw;

--RECORDS PER HOSPITAL

SELECT 
	Hospital,
	COUNT(*) AS RecordCount
FROM dbo.Healthcare_Raw
GROUP BY Hospital
ORDER BY RecordCount DESC;

--INSPECT SOME HOSPITAL NAMES

SELECT DISTINCT TOP 20 Hospital
	FROM dbo.Healthcare_Raw
	ORDER BY Hospital;

--DATA PROFILING OBSERVATION:
--Data set contains high number of distict hospital names.
--Similar names were observed.
--Original values will be preserved.


--DUPLICATE PATIENT RECORD

SELECT 
	Name,
	COUNT(*) AS RecordCount
FROM dbo.Healthcare_Raw
GROUP BY Name
HAVING COUNT(*)>1
ORDER BY RecordCount DESC;


--  CATEGORICAL STANDARDIZATION CHECKS
-- Check for inconsistent labels or typos across key clinical attributes
SELECT Gender, COUNT(*) AS RecordCount 
FROM dbo.Healthcare_Raw 
GROUP BY Gender 
ORDER BY RecordCount DESC;

SELECT Blood_Type, COUNT(*) AS RecordCount 
FROM dbo.Healthcare_Raw 
GROUP BY Blood_Type 
ORDER BY RecordCount DESC;

SELECT Medical_Condition, COUNT(*) AS RecordCount 
FROM dbo.Healthcare_Raw 
GROUP BY Medical_Condition 
ORDER BY RecordCount DESC;

SELECT Medication, COUNT(*) AS RecordCount 
FROM dbo.Healthcare_Raw 
GROUP BY Medication 
ORDER BY RecordCount DESC;

SELECT Test_Results, COUNT(*) AS RecordCount 
FROM dbo.Healthcare_Raw 
GROUP BY Test_Results 
ORDER BY RecordCount DESC;


--  NAME & TEXT FORMATTING ANOMALIES

SELECT 
    COUNT(*) AS TotalRecords,
    SUM(CASE WHEN Name COLLATE Latin1_General_CS_AS <> UPPER(Name) 
             AND Name COLLATE Latin1_General_CS_AS <> LOWER(Name) THEN 1 ELSE 0 END) AS MixedCaseNames,
    SUM(CASE WHEN Name LIKE '%[^a-zA-Z .-]%' THEN 1 ELSE 0 END) AS NamesWithSpecialCharsOrNumbers,
    SUM(CASE WHEN Doctor LIKE '%[^a-zA-Z .-]%' THEN 1 ELSE 0 END) AS DoctorsWithSpecialCharsOrNumbers
FROM dbo.Healthcare_Raw;


-- DATE LOGIC & TIMELINE VALIDATION
-- Check date ranges and identify impossible clinical timelines (Discharge before Admission)
SELECT 
    MIN(Date_of_Admission) AS EarliestAdmission,
    MAX(Date_of_Admission) AS LatestAdmission,
    MIN(Discharge_Date) AS EarliestDischarge,
    MAX(Discharge_Date) AS LatestDischarge,
    SUM(CASE WHEN Discharge_Date < Date_of_Admission THEN 1 ELSE 0 END) AS InvalidDischargeBeforeAdmission,
    SUM(CASE WHEN DATEDIFF(DAY, Date_of_Admission, Discharge_Date) > 365 THEN 1 ELSE 0 END) AS StaysOverOneYear
FROM dbo.Healthcare_Raw;


--  FINANCIAL & NUMERIC OUTLIER PROFILING
-- Check for negative billing amounts, zero charges, or invalid room numbers
SELECT 
    MIN(Billing_Amount) AS MinBilling,
    MAX(Billing_Amount) AS MaxBilling,
    AVG(Billing_Amount) AS AvgBilling,
    SUM(CASE WHEN Billing_Amount <= 0 THEN 1 ELSE 0 END) AS ZeroOrNegativeBillingCount,
    MIN(Age) AS MinAge,
    MAX(Age) AS MaxAge,
    SUM(CASE WHEN Age < 0 OR Age > 120 THEN 1 ELSE 0 END) AS InvalidAgeCount,
    SUM(CASE WHEN Room_Number <= 0 THEN 1 ELSE 0 END) AS InvalidRoomCount
FROM dbo.Healthcare_Raw;


--  MASTER PATIENT INDEX (MPI) COMPOSITE DUPLICATE PROFILING
-- Distinguish same-name collisions from true repeat patient visits
SELECT 
    UPPER(LTRIM(RTRIM(Name))) AS StandardizedName,
    Gender,
    Blood_Type,
    COUNT(*) AS VisitCount,
    MIN(Age) AS MinRecordedAge,
    MAX(Age) AS MaxRecordedAge
FROM dbo.Healthcare_Raw
GROUP BY UPPER(LTRIM(RTRIM(Name))), Gender, Blood_Type
HAVING COUNT(*) > 1
ORDER BY VisitCount DESC;

--  EXACT FULL-ROW DUPLICATE CHECK
-- Identify completely identical duplicate rows ingested into the table
SELECT 
    Name, Age, Gender, Blood_Type, Medical_Condition, 
    Date_of_Admission, Doctor, Hospital, Insurance_Provider, 
    Billing_Amount, Room_Number, Admission_Type, Discharge_Date, 
    Medication, Test_Results,
    COUNT(*) AS ExactDuplicateCount
FROM dbo.Healthcare_Raw
GROUP BY 
    Name, Age, Gender, Blood_Type, Medical_Condition, 
    Date_of_Admission, Doctor, Hospital, Insurance_Provider, 
    Billing_Amount, Room_Number, Admission_Type, Discharge_Date, 
    Medication, Test_Results
HAVING COUNT(*) > 1
ORDER BY ExactDuplicateCount DESC;

/*===========================================================================
  1. KEY PROFILING DISCOVERIES:
   - Total Volume & Timeframe: 55,500 raw hospital encounter records spanning 
     2019-05-08 to 2024-06-06.
   - Scrambled Text Casing: 55,417 patient names (99.85%) contain inconsistent, 
     mixed-case formatting (e.g., "WIILiAm ELLiS").
   - Exact Row Duplicates: 534 groups of completely identical duplicate records 
     were ingested into the raw table.
   - Financial Anomalies: 108 records contain zero or negative billing amounts, 
     dropping as low as -$2,008.49 (while valid charges reach $52,764.28).
   - Hospital Name Fragmentation: High volume of distinct hospital strings with 
     inconsistent prefixes (e.g., "and Walker Glenn, Long") and trailing commas.
   - Master Patient Index (MPI) Matches: 6,282+ composite patient groups share the 
     exact same standardized name, gender, and blood type across repeat visits, 
     showing natural age progression of 1 to 5 years between encounters.
   - Clean Baseline Fields: 0 missing values, 0 invalid ages (range: 13–89), 
     0 negative room numbers, and 0 impossible timelines (Discharge < Admission).

2. BUSINESS & ANALYTICAL NEED FOR CLEANING (NEXT STEPS):
   - Prevent Inflated KPIs: Removing the 534 exact duplicate rows is critical to 
     prevent double-counting hospital admissions and overstating total revenue.
   - Enable Accurate Entity Resolution (MPI): Standardizing all 55,417 patient 
     names into consistent casing is required to accurately link repeat visits 
     to a single Master_Patient_ID without breaking string-based joins.
   - Protect Financial Reporting Integrity: Isolating and flagging the 108 negative 
     or zero billing records ensures refunds, adjustments, or entry errors do not 
     skew average claim values and revenue aggregations.
   - Improve Facility Grouping: Trimming stray punctuation and prefixes from 
     hospital names allows accurate facility-level operational reporting.
================================================================================*/


