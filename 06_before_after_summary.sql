-- ControlBreaker: before-and-after summary (SYNTHETIC SAMPLE DATA ONLY)
-- Run AFTER 05_advanced_rules.sql on the test database.
USE controlbreaker_test;

-- Which rules count as "basic" and which as "advanced"
DROP TEMPORARY TABLE IF EXISTS rule_tier;
CREATE TEMPORARY TABLE rule_tier (rule_name VARCHAR(60), tier VARCHAR(10));
INSERT INTO rule_tier VALUES
('No goods receipt','Basic'),
('Quantity over-billing','Basic'),
('Payment before goods receipt','Basic'),
('Payment to blocked vendor','Basic'),
('Duplicate payment','Basic'),
('Retrospective PO','Basic'),
('Split invoices','Advanced'),
('Ghost vendor','Advanced'),
('Duplicate invoice (altered number)','Advanced'),
('Price creep under tolerance','Advanced');

-- Result 1: scenario-by-scenario, which tier of rules caught it
SELECT a.scenario_id,
       a.scenario_name,
       CASE WHEN SUM(t.tier = 'Basic')    > 0 THEN 'Detected' ELSE 'MISSED' END AS basic_rules,
       CASE WHEN COUNT(e.exception_id)    > 0 THEN 'Detected' ELSE 'MISSED' END AS all_rules
FROM answer_key a
LEFT JOIN exception_log e ON e.related_document = a.affected_record
LEFT JOIN rule_tier t     ON t.rule_name = e.rule_name
GROUP BY a.scenario_id, a.scenario_name
ORDER BY a.scenario_id;

-- Result 2: headline numbers
SELECT 'Scenarios planted' AS measure, COUNT(DISTINCT scenario_id) AS value
FROM answer_key
UNION ALL
SELECT 'Detected by basic rules',
       COUNT(DISTINCT a.scenario_id)
FROM answer_key a
JOIN exception_log e ON e.related_document = a.affected_record
JOIN rule_tier t     ON t.rule_name = e.rule_name AND t.tier = 'Basic'
UNION ALL
SELECT 'Detected by basic + advanced rules',
       COUNT(DISTINCT a.scenario_id)
FROM answer_key a
JOIN exception_log e ON e.related_document = a.affected_record;

-- Result 3: value at risk by tier
SELECT t.tier,
       COUNT(*)              AS exceptions,
       SUM(e.value_at_risk)  AS value_at_risk
FROM exception_log e
JOIN rule_tier t ON t.rule_name = e.rule_name
GROUP BY t.tier
ORDER BY t.tier;

-- RE-RUN: SAFE any time. This script only reads data.
-- Must run AFTER 05_advanced_rules.sql.
-- If you re-run 04, run 05 first, then 06.
