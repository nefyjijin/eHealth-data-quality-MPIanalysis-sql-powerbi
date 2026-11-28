--==================================================================
-- PROJECT: eHealth - Patient Data Quality & MPI Analysis
-- DATABASE: eHealth_DataQuality
-- SCRIPT: Data_Quality_Validation.sql
-- PURPOSE: Post-cleaning audit comparing Raw vs. Clean layers
--==================================================================

USE [eHealth_DataQuality];
GO

-- 1. BEFORE VS. AFTER ROW COUNT RECONCILIATION
SELECT 
    (SELECT COUNT(*) FROM dbo.Healthcare_Raw) AS Raw_Row_Count,
    (SELECT COUNT(*) FROM dbo.Healthcare_Clean) AS Clean_Row_Count,
    (SELECT COUNT(*) FROM dbo.Healthcare_Raw) - (SELECT COUNT(*) FROM dbo.Healthcare_Clean) AS Exact_Duplicates_Removed;


-- 2. VERIFY ZERO REMAINING EXACT DUPLICATES
SELECT 
    Patient_Name, Age, Gender, Blood_Type, Medical_Condition, 
    Date_of_Admission, Doctor_Name, Hospital_Name, Billing_Amount,
    COUNT(*) AS DuplicateCount
FROM dbo.Healthcare_Clean
GROUP BY 
    Patient_Name, Age, Gender, Blood_Type, Medical_Condition, 
    Date_of_Admission, Doctor_Name, Hospital_Name, Billing_Amount
HAVING COUNT(*) > 1;
-- Expected Result: 0 rows


-- 3. VERIFY ZERO MIXED-CASE SCRAMBLED NAMES REMAIN
-- Checks that every name starts with an uppercase letter followed by lowercase
SELECT COUNT(*) AS RemainingScrambledNames
FROM dbo.Healthcare_Clean
WHERE CHARINDEX(' ', Patient_Name) > 0
  AND Patient_Name COLLATE Latin1_General_CS_AS <> CONCAT(
        UPPER(LEFT(Patient_Name, 1)),
        LOWER(SUBSTRING(Patient_Name, 2, CHARINDEX(' ', Patient_Name) - 2)),
        ' ',
        UPPER(LEFT(SUBSTRING(Patient_Name, CHARINDEX(' ', Patient_Name) + 1, 100), 1)),
        LOWER(SUBSTRING(SUBSTRING(Patient_Name, CHARINDEX(' ', Patient_Name) + 1, 100), 2, 100))
    );
-- Expected Result: 0


-- 4. AUDIT FLAGGED FINANCIAL RECORDS
SELECT 
    Billing_Quality_Status,
    COUNT(*) AS RecordCount,
    MIN(Billing_Amount) AS MinAmount,
    MAX(Billing_Amount) AS MaxAmount
FROM dbo.Healthcare_Clean
GROUP BY Billing_Quality_Status;


-- 5. MASTER PATIENT INDEX (MPI) SUMMARY METRICS
SELECT 
    COUNT(*) AS Total_Clean_Encounters,
    COUNT(DISTINCT Master_Patient_ID) AS Unique_Master_Patients,
    COUNT(*) - COUNT(DISTINCT Master_Patient_ID) AS Repeat_Patient_Visits,
    CAST(ROUND((COUNT(*) - COUNT(DISTINCT Master_Patient_ID)) * 100.0 / COUNT(*), 2) AS DECIMAL(5,2)) AS Repeat_Visit_Rate_Pct
FROM dbo.Healthcare_Clean;