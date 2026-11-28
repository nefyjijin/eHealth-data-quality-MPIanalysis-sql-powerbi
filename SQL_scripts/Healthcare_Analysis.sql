--==================================================================
-- PROJECT: eHealth - Patient Data Quality & MPI Analysis
-- DATABASE: eHealth_DataQuality
-- SCRIPT: Healthcare_Analysis.sql
-- PURPOSE: Clinical, Financial, and MPI Patient Journey Analysis
--==================================================================

USE [eHealth_DataQuality];
GO

-- 1. REPEAT PATIENT JOURNEY & READMISSION ANALYSIS (Using MPI)
-- Identifies patients with multiple hospital encounters and tracks condition progression
SELECT 
    Master_Patient_ID,
    Patient_Name,
    Gender,
    Blood_Type,
    COUNT(*) AS Total_Visits,
    MIN(Date_of_Admission) AS First_Visit_Date,
    MAX(Date_of_Admission) AS Latest_Visit_Date,
    DATEDIFF(DAY, MIN(Date_of_Admission), MAX(Date_of_Admission)) AS Days_Between_First_And_Last_Visit,
    STRING_AGG(Medical_Condition, ' -> ') WITHIN GROUP (ORDER BY Date_of_Admission) AS Condition_Timeline
FROM dbo.Healthcare_Clean
GROUP BY Master_Patient_ID, Patient_Name, Gender, Blood_Type
HAVING COUNT(*) > 1
ORDER BY Total_Visits DESC, Patient_Name;


-- 2. CLINICAL CONDITION & LENGTH OF STAY (LOS) BENCHMARKS
SELECT 
    Medical_Condition,
    COUNT(*) AS Total_Admissions,
    ROUND(AVG(CAST(Age AS FLOAT)), 1) AS Avg_Patient_Age,
    ROUND(AVG(CAST(Length_Of_Stay_Days AS FLOAT)), 1) AS Avg_Length_Of_Stay_Days,
    ROUND(AVG(Billing_Amount), 2) AS Avg_Billing_Amount,
    SUM(Billing_Amount) AS Total_Revenue
FROM dbo.Healthcare_Clean
WHERE Billing_Quality_Status = 'Valid'
GROUP BY Medical_Condition
ORDER BY Total_Admissions DESC;


-- 3. INSURANCE PROVIDER REVENUE & VOLUME SHARE
SELECT 
    Insurance_Provider,
    COUNT(*) AS Claim_Count,
    CAST(ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS DECIMAL(5,2)) AS Market_Share_Pct,
    SUM(Billing_Amount) AS Total_Billed_Amount,
    ROUND(AVG(Billing_Amount), 2) AS Avg_Claim_Value
FROM dbo.Healthcare_Clean
WHERE Billing_Quality_Status = 'Valid'
GROUP BY Insurance_Provider
ORDER BY Total_Billed_Amount DESC;


-- 4. ADMISSION TYPE & TEST RESULTS DISTRIBUTION
SELECT 
    Admission_Type,
    Test_Results,
    COUNT(*) AS Case_Count,
    ROUND(AVG(CAST(Length_Of_Stay_Days AS FLOAT)), 1) AS Avg_Stay_Days
FROM dbo.Healthcare_Clean
GROUP BY Admission_Type, Test_Results
ORDER BY Admission_Type, Case_Count DESC;


-- 5. MONTHLY ADMISSION TRENDS (Time-Series for Power BI)
SELECT 
    FORMAT(Date_of_Admission, 'yyyy-MM') AS Admission_Month,
    COUNT(*) AS Monthly_Admissions,
    COUNT(DISTINCT Master_Patient_ID) AS Unique_Patients,
    SUM(CASE WHEN Billing_Quality_Status = 'Valid' THEN Billing_Amount ELSE 0 END) AS Valid_Monthly_Revenue
FROM dbo.Healthcare_Clean
GROUP BY FORMAT(Date_of_Admission, 'yyyy-MM')
ORDER BY Admission_Month;