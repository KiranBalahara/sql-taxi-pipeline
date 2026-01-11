/*
NAME: smoke_checks
TYPE: Validation Queries
AUTHOR: KB
PURPOSE:
  Quick manual verification after running the procedure.
*/

-- Run the pipeline:
-- CALL curated.sp_build_and_test();

-- Basic counts
SELECT COUNT(*) AS curated_rows FROM curated.yellow_trips_enriched;
SELECT COUNT(*) AS daily_rows   FROM analytics.daily_pickup_zone_metrics;

-- Top 10 zones by revenue
SELECT *
FROM analytics.daily_pickup_zone_metrics
ORDER BY revenue DESC
LIMIT 10;
