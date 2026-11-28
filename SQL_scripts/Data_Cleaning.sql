--==================================================================
-- PROJECT: eHealth - Patient Data Quality & MPI Analysis
-- DATABASE: eHealth_DataQuality
-- SCRIPT: Data_Cleaning.sql
-- PURPOSE: Deduplicate exact rows, standardize text/casing, flag financial anomalies,
--          and assign Master Patient IDs (MPI)
--==================================================================

USE [eHealth_DataQuality];
GO

-- Drop the clean table if re-running the script
IF OBJECT_ID('dbo.Healthcare_Clean', 'U') IS NOT NULL
    DROP TABLE dbo.Healthcare_Clean;
GO

-- Step 1: Remove exact full-row duplicates (eliminating the 534 duplicate groups)
WITH Deduplicated_CTE AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY 
                   Name, Age, Gender, Blood_Type, Medical_Condition, 
                   Date_of_Admission, Doctor, Hospital, Insurance_Provider, 
                   Billing_Amount, Room_Number, Admission_Type, Discharge_Date, 
                   Medication, Test_Results
               ORDER BY Date_of_Admission
           ) AS ExactRowNum
    FROM dbo.Healthcare_Raw
),

-- Step 2: Standardize text, clean hospital strings, and calculate clinical metrics
Standardized_CTE AS (
    SELECT
        -- Convert scrambled names (e.g., "WIILiAm ELLiS") to clean UPPERCASE and Title-style components
        UPPER(LTRIM(RTRIM(Name))) AS Clean_Name_Upper,
        
        -- Proper Case formatting for first and last names (handles standard 2-part names cleanly)
        CONCAT(
            UPPER(LEFT(LTRIM(RTRIM(Name)), 1)),
            LOWER(SUBSTRING(LTRIM(RTRIM(Name)), 2, CHARINDEX(' ', LTRIM(RTRIM(Name)) + ' ') - 2)),
            ' ',
            UPPER(LEFT(LTRIM(SUBSTRING(LTRIM(RTRIM(Name)), CHARINDEX(' ', LTRIM(RTRIM(Name)) + ' ') + 1, 100)), 1)),
            LOWER(SUBSTRING(LTRIM(SUBSTRING(LTRIM(RTRIM(Name)), CHARINDEX(' ', LTRIM(RTRIM(Name)) + ' ') + 1, 100)), 2, 100))
        ) AS Patient_Name_Proper,

        Age,
        LTRIM(RTRIM(Gender)) AS Gender,
        LTRIM(RTRIM(Blood_Type)) AS Blood_Type,
        LTRIM(RTRIM(Medical_Condition)) AS Medical_Condition,
        CAST(Date_of_Admission AS DATE) AS Date_of_Admission,
        CAST(Discharge_Date AS DATE) AS Discharge_Date,
        DATEDIFF(DAY, Date_of_Admission, Discharge_Date) AS Length_Of_Stay_Days,
        LTRIM(RTRIM(Doctor)) AS Doctor_Name,

        -- Clean trailing commas, leading "and ", and extra spaces in Hospital names
        LTRIM(RTRIM(
            CASE 
                WHEN LEFT(LTRIM(Hospital), 4) = 'and ' THEN SUBSTRING(LTRIM(Hospital), 5, 255)
                ELSE Hospital
            END
        )) AS Hospital_Raw_Trimmed,

        LTRIM(RTRIM(Insurance_Provider)) AS Insurance_Provider,
        ROUND(CAST(Billing_Amount AS DECIMAL(12, 2)), 2) AS Billing_Amount,
        
        -- Flag the 108 zero/negative billing anomalies for audit tracking
        CASE 
            WHEN Billing_Amount <= 0 THEN 'Flagged - Negative/Zero Billing'
            ELSE 'Valid'
        END AS Billing_Quality_Status,

        Room_Number,
        LTRIM(RTRIM(Admission_Type)) AS Admission_Type,
        LTRIM(RTRIM(Medication)) AS Medication,
        LTRIM(RTRIM(Test_Results)) AS Test_Results
    FROM Deduplicated_CTE
    WHERE ExactRowNum = 1
)

-- Step 3: Assign Master Patient Index (MPI) IDs & Visit Sequence Numbers
SELECT
    -- Generate a unique Encounter ID for every hospital stay
    ISNULL(ROW_NUMBER() OVER (ORDER BY Date_of_Admission, Clean_Name_Upper), 0) AS Encounter_ID,
    
    -- Assign a persistent Master Patient ID based on Name + Gender + Blood_Type
    DENSE_RANK() OVER (ORDER BY Clean_Name_Upper, Gender, Blood_Type) AS Master_Patient_ID,
    
    -- Track whether this is the patient's 1st, 2nd, or 3rd hospital visit
    ROW_NUMBER() OVER (
        PARTITION BY Clean_Name_Upper, Gender, Blood_Type 
        ORDER BY Date_of_Admission ASC
    ) AS Patient_Visit_Number,

    Patient_Name_Proper AS Patient_Name,
    Clean_Name_Upper,
    Age,
    Gender,
    Blood_Type,
    Medical_Condition,
    Date_of_Admission,
    Discharge_Date,
    Length_Of_Stay_Days,
    Doctor_Name,
    -- Remove trailing commas from hospital names
    CASE 
        WHEN RIGHT(Hospital_Raw_Trimmed, 1) = ',' 
        THEN LEFT(Hospital_Raw_Trimmed, LEN(Hospital_Raw_Trimmed) - 1)
        ELSE Hospital_Raw_Trimmed
    END AS Hospital_Name,
    Insurance_Provider,
    Billing_Amount,
    Billing_Quality_Status,
    Room_Number,
    Admission_Type,
    Medication,
    Test_Results
INTO dbo.Healthcare_Clean
FROM Standardized_CTE;
GO

-- Add Primary Key to the clean table for fast analytical querying
ALTER TABLE dbo.Healthcare_Clean
ADD CONSTRAINT PK_Healthcare_Clean PRIMARY KEY (Encounter_ID);
GO