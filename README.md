# SQL Taxi Data Pipeline

## Overview
This project demonstrates an end-to-end SQL data transformation pipeline using
CTEs, stored procedures, data quality checks, and Git-based version control.

The pipeline builds curated and analytics-ready tables from NYC taxi trip data
and enforces data quality rules before publishing results.

---

## Business Goal
Create reliable daily pickup-zone metrics for taxi trips in 2025 that can be
used for reporting and analysis, while ensuring data quality and governance.

---

## Data Sources
- `yellow_trips_dt`  
  Raw NYC taxi trip data
- `taxi_zones`  
  Master data for pickup and dropoff zones

---

## Outputs
- `curated.yellow_trips_enriched`  
  Cleaned and enriched trip-level dataset
- `analytics.daily_pickup_zone_metrics`  
  Daily aggregated metrics by pickup zone

---

## SQL Features Used
- Common Table Expressions (CTEs) for modular transformations
- SQL functions for reusable data quality assertions
- Stored procedures for orchestration
- Data quality gates with fail-fast behavior
- Full-refresh table rebuild pattern
- Governance metadata in SQL headers
- Version control using GitHub

---

## Project Structure
```text
sql/
├── 00_setup/
│   └── 001_create_schemas.sql
├── 01_dq/
│   └── 010_function_dq_assert.sql
├── 02_procedures/
│   └── 020_procedure_sp_build_and_test.sql
└── 99_checks/
    └── 990_smoke_checks.sql
