/*
NAME: sp_build_and_test
TYPE: Stored Procedure
AUTHOR: KB
OWNER: Analytics / Data Engineering (simulated)
PURPOSE:
  Build curated taxi trip table and daily pickup-zone metrics for 2025,
  then enforce data quality gates (fail the run if any test fails).
DEPENDENCIES:
  - yellow_trips_dt (source fact/trips)
  - taxi_zones (master data)
  - dq.dq_assert (DQ function)
OUTPUTS:
  - curated.yellow_trips_enriched
  - analytics.daily_pickup_zone_metrics
QUALITY EXPECTATIONS (GATES):
  - curated table is not empty
  - daily metrics table is not empty
  - all PU/DO zones join to taxi_zones
  - daily table contains only 2025 dates
NOTES:
  - Full refresh: tables are dropped and recreated on each run.
  - 1 outlier record exists outside 2025; analytics scope filters to 2025.
CHANGELOG:
  - v1.0 Initial build
*/

CREATE OR REPLACE PROCEDURE curated.sp_build_and_test()
LANGUAGE plpgsql
AS $$
DECLARE
  bad_count bigint;
BEGIN
  /* =========================
     BUILD: Curated table
     ========================= */
  DROP TABLE IF EXISTS curated.yellow_trips_enriched;

  CREATE TABLE curated.yellow_trips_enriched AS
  WITH
  base AS (
    SELECT
      t.*,
      CASE
        WHEN EXTRACT(YEAR FROM t.tpep_pickup_datetime) = 2025 THEN true
        ELSE false
      END AS valid_analysis_year
    FROM yellow_trips_dt t
    WHERE t.tpep_pickup_datetime IS NOT NULL
  ),
  cleaned AS (
    SELECT
      b.*,

      CASE
        WHEN b.tpep_dropoff_datetime IS NULL THEN false
        WHEN b.tpep_dropoff_datetime < b.tpep_pickup_datetime THEN true
        ELSE false
      END AS invalid_time_order,

      CASE WHEN b.trip_distance < 0 THEN NULL ELSE b.trip_distance END AS trip_distance_clean,
      CASE WHEN b.fare_amount   < 0 THEN NULL ELSE b.fare_amount   END AS fare_amount_clean,
      CASE WHEN b.total_amount  < 0 THEN NULL ELSE b.total_amount  END AS total_amount_clean,

      CASE
        WHEN b.passenger_count < 0 THEN NULL
        ELSE b.passenger_count
      END AS passenger_count_clean,

      CASE
        WHEN b.tpep_dropoff_datetime IS NULL THEN NULL
        WHEN b.tpep_dropoff_datetime < b.tpep_pickup_datetime THEN NULL
        ELSE EXTRACT(EPOCH FROM (b.tpep_dropoff_datetime - b.tpep_pickup_datetime)) / 60.0
      END AS trip_duration_minutes
    FROM base b
  ),
  enriched AS (
    SELECT
      c.*,

      zpu.borough      AS pu_borough,
      zpu.zone         AS pu_zone,
      zpu.service_zone AS pu_service_zone,

      zdo.borough      AS do_borough,
      zdo.zone         AS do_zone,
      zdo.service_zone AS do_service_zone,

      (zpu.locationid IS NOT NULL) AS pu_zone_valid,
      (zdo.locationid IS NOT NULL) AS do_zone_valid
    FROM cleaned c
    LEFT JOIN taxi_zones zpu
      ON c.pulocationid = zpu.locationid
    LEFT JOIN taxi_zones zdo
      ON c.dolocationid = zdo.locationid
  )
  SELECT * FROM enriched;

  /* =========================
     BUILD: Daily metrics table
     ========================= */
  DROP TABLE IF EXISTS analytics.daily_pickup_zone_metrics;

  CREATE TABLE analytics.daily_pickup_zone_metrics AS
  SELECT
    DATE(tpep_pickup_datetime) AS pickup_date,
    pu_borough,
    pu_zone,
    COUNT(*) AS trips,
    SUM(COALESCE(total_amount_clean, 0)) AS revenue,
    AVG(trip_distance_clean) AS avg_distance_miles,
    AVG(trip_duration_minutes) AS avg_duration_minutes
  FROM curated.yellow_trips_enriched
  WHERE valid_analysis_year = true
    AND invalid_time_order = false
  GROUP BY 1, 2, 3;

  /* =========================
     TESTS (DQ gates)
     ========================= */

  -- Test 1: curated not empty
  SELECT COUNT(*) INTO bad_count FROM curated.yellow_trips_enriched;
  PERFORM dq.dq_assert(bad_count > 0, 'curated.yellow_trips_enriched is empty');

  -- Test 2: daily not empty
  SELECT COUNT(*) INTO bad_count FROM analytics.daily_pickup_zone_metrics;
  PERFORM dq.dq_assert(bad_count > 0, 'analytics.daily_pickup_zone_metrics is empty');

  -- Test 3: no zone join failures
  SELECT COUNT(*) INTO bad_count
  FROM curated.yellow_trips_enriched
  WHERE pu_zone_valid = false OR do_zone_valid = false;
  PERFORM dq.dq_assert(bad_count = 0, 'Zone join failed (PU or DO missing in taxi_zones)');

  -- Test 4: daily table only has 2025 dates
  SELECT COUNT(*) INTO bad_count
  FROM analytics.daily_pickup_zone_metrics
  WHERE pickup_date < DATE '2025-01-01'
     OR pickup_date >= DATE '2026-01-01';
  PERFORM dq.dq_assert(bad_count = 0, 'Daily metrics contains non-2025 dates');

  RAISE NOTICE 'BUILD + DQ TESTS PASSED';
END;
$$;
