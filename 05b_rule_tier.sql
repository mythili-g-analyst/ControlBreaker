-- 05b_rule_tier.sql
-- Marks each detection rule as Basic or Advanced. Run after 05, before 06.
-- SYNTHETIC SAMPLE DATA ONLY
USE controlbreaker_test;

DROP TABLE IF EXISTS rule_tier;
CREATE TABLE rule_tier (
  rule_name VARCHAR(60) NOT NULL PRIMARY KEY,
  tier      ENUM('Basic','Advanced') NOT NULL
);

INSERT INTO rule_tier (rule_name, tier)
SELECT DISTINCT rule_name, 'Basic' FROM exception_log;

SET SQL_SAFE_UPDATES = 0;
UPDATE rule_tier
SET tier = 'Advanced'
WHERE rule_name LIKE '%altered%'
   OR rule_name LIKE '%ghost%'
   OR rule_name LIKE '%creep%'
   OR rule_name LIKE '%split%';
SET SQL_SAFE_UPDATES = 1;
