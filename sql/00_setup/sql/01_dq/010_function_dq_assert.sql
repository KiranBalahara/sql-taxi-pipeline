/*
NAME: dq_assert
TYPE: SQL Function
AUTHOR: KB
OWNER: Data Governance / Data Engineering (simulated)
PURPOSE:
  Fail-fast assertion helper for data quality tests.
USAGE:
  PERFORM dq.dq_assert(<condition>, '<message>');
DEPENDENCIES:
  - Schema dq
CHANGELOG:
  - v1.0 Initial version
*/

CREATE OR REPLACE FUNCTION dq.dq_assert(condition boolean, msg text)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  IF NOT condition THEN
    RAISE EXCEPTION 'DQ FAIL: %', msg;
  END IF;
END;
$$;
