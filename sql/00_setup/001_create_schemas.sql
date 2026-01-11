/*
NAME: create_schemas
TYPE: Setup
AUTHOR: KB
OWNER: Data Engineering (simulated)
PURPOSE:
  Ensure required schemas exist for the taxi pipeline.
DEPENDENCIES:
  - None
OUTPUTS:
  - Schemas: dq, curated, analytics
CHANGELOG:
  - v1.0 Initial version
*/

CREATE SCHEMA IF NOT EXISTS dq;
CREATE SCHEMA IF NOT EXISTS curated;
CREATE SCHEMA IF NOT EXISTS analytics;
