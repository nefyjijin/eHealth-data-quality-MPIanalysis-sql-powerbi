# eHealth-data-quality-MPIanalysis-sql-powerbi
## eHealth — Patient Data Quality & Master Patient Index (MPI) Analysis

An end-to-end healthcare data engineering, entity resolution, and business intelligence project built with **SQL Server (T-SQL)** and **Power BI**. This pipeline profiles, cleans, validates, and visualizes **55,500** hospital encounter records (2019–2024) to resolve patient identities and ensure accurate clinical and financial reporting.

## Key Data Quality & Analytical Findings

* **Deduplication:** Identified and removed **534 exact duplicate records**, refining the dataset from **55,500** raw rows to **54,966** valid encounters.
* **Text Standardization:** Corrected scrambled mixed-case formatting across **55,417** patient names (99.85%) and trimmed stray prefixes/punctuation from hospital strings.
* **Master Patient Index (MPI):** Resolved entity collisions using composite keys (`Name + Gender + Blood_Type`), identifying **48,896** unique patients and **6,070** repeat visits (**11.04%** repeat visit rate).
* **Financial Anomaly Flagging:** Isolated **106** negative/zero billing records (`<= $0`) to protect revenue aggregations, resulting in **\$1.40B** in valid gross revenue and a **15-day** average length of stay.

## Dashboards

### 1. Clinical & Financial Overview

Tracks monthly encounter volume, valid gross revenue (\$1.4B), repeat visit rates (11%), condition distribution, insurance market share, and admission test outcomes.

![Clinical & Financial Overview](Clinical&financial_overview_dashboard.png)

### 2. Data Quality & MPI Audit

Audits the ETL pipeline via a reconciliation waterfall (55,500 raw records → 534 duplicates removed → 106 billing anomalies flagged), MPI repeat-visit sequence breakdown, and patient-level drill-down.

![Data Quality & MPI Audit](Data_quality_MPI_audit_dashboard_dashboard.png)

## Key Power BI DAX Measures

* **Volume & MPI Tracking:** `Total Encounters`, `Unique Patients (MPI)` (`DISTINCTCOUNT` on `Master Patient ID`), `Repeat Visits`, and `Repeat Visit Rate %`.
* **Clean Financial Metrics:** `Valid Gross Revenue` and `Avg Valid Claim` (filtered via `CALCULATE` where `Billing Quality Status = "Valid"` to exclude negative/zero anomalies).
* **Clinical Operations:** `Avg Length of Stay` (mean inpatient duration in days).
* **Data Quality Audit:** `Raw Records Ingested` (`55,500`), `Exact Duplicates Removed` (using `REMOVEFILTERS` on billing status), `Flagged Billing Anomalies`, and `Valid Billed Encounters`.

## Repository Structure

```
├── SQL_scripts/
│   ├── Data_Profiling.sql           # Initial schema, missing values, duplicates, and outlier audit
│   ├── Data_Cleaning.sql            # Deduplication, casing standardization, financial flags, and MPI assignment
│   ├── Data_Quality _Validation.sql # Post-ETL reconciliation checks (Raw vs. Clean layers)
│   └── Healthcare_Analysis.sql      # Analytical queries for readmissions, LOS, payer share, and trends
├── cleaned_data.csv                 # Cleaned and validated dataset ready for BI ingestion
├── health_care_dataset.csv          # Raw source dataset (55,500 records)
├── eHealth_Analysis_Dashboard.pbix  # Interactive 2-page Power BI report
├── Clinical&financial_overview_dashboard.png
├── Data_quality_MPI_audit_dashboard_dashboard.png
└── README.md
```

## Tools & Skills Demonstrated

* **SQL Server (T-SQL):** Window functions (`ROW_NUMBER`, `DENSE_RANK`), CTEs, string manipulation, schema validation, and ETL auditing.
* **Power BI & DAX:** Star-schema modeling, custom DAX measures (`CALCULATE`, `DISTINCTCOUNT`, `REMOVEFILTERS`), waterfall reconciliation charts, and interactive page navigation.
