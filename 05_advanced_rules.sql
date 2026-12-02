-- ControlBreaker: advanced control rules (SYNTHETIC SAMPLE DATA ONLY)
-- Run AFTER 04_basic_rules.sql on the test database.
-- Keeps the six basic-rule results and adds four advanced rules.
-- Safe to re-run: only the four advanced rules are cleared first.
USE controlbreaker_test;

SET SQL_SAFE_UPDATES = 0;
DELETE FROM exception_log
WHERE rule_name IN ('Split invoices',
                    'Ghost vendor',
                    'Duplicate invoice (altered number)',
                    'Price creep under tolerance');
SET SQL_SAFE_UPDATES = 1;

-- Parameters
SET @approval_limit = 50000;   -- approval limit per invoice
SET @split_days     = 7;       -- window for split invoices (days)
SET @ghost_days     = 7;       -- max days from vendor creation to first PO
SET @creep_min      = 3;       -- minimum repeated small overcharges per vendor
SET @price_tol      = COALESCE((SELECT parameter_value FROM rule_parameters
                                WHERE parameter_name = 'price_tolerance_pct'), 2);

-- R7: Split invoices (High)
-- Same vendor and material, invoices within 7 days of each other,
-- each under the approval limit but together at or above it.
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Split invoices', px.vendor_id, x.invoice_id, x.amount, CURDATE(), 'High'
FROM vendor_invoices x
JOIN purchase_orders px ON px.po_number = x.po_number
JOIN purchase_orders py ON py.vendor_id = px.vendor_id
                       AND py.material_id = px.material_id
JOIN vendor_invoices y  ON y.po_number = py.po_number
                       AND y.amount < @approval_limit
                       AND y.invoice_date BETWEEN DATE_SUB(x.invoice_date, INTERVAL @split_days DAY)
                                              AND DATE_ADD(x.invoice_date, INTERVAL @split_days DAY)
WHERE x.amount < @approval_limit
GROUP BY px.vendor_id, x.invoice_id, x.amount
HAVING COUNT(*) >= 2
   AND SUM(y.amount) >= @approval_limit;

-- R8: Ghost vendor (High)
-- No GSTIN and no phone, and first PO raised within 7 days of vendor creation.
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Ghost vendor', v.vendor_id, v.vendor_id,
       COALESCE(SUM(i.amount), 0), CURDATE(), 'High'
FROM vendor_master v
JOIN purchase_orders p      ON p.vendor_id = v.vendor_id
LEFT JOIN vendor_invoices i ON i.po_number = p.po_number
WHERE v.gstin IS NULL AND v.phone IS NULL
GROUP BY v.vendor_id, v.created_date
HAVING DATEDIFF(MIN(p.po_date), v.created_date) BETWEEN 0 AND @ghost_days;

-- R9: Duplicate invoice with altered number (High)
-- Same PO and amount as an earlier invoice, but a different vendor invoice number.
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Duplicate invoice (altered number)', p.vendor_id, i.invoice_id,
       i.amount, CURDATE(), 'High'
FROM vendor_invoices i
JOIN purchase_orders p ON p.po_number = i.po_number
JOIN vendor_invoices e ON e.po_number = i.po_number
                      AND e.amount = i.amount
                      AND e.vendor_invoice_number <> i.vendor_invoice_number
                      AND (e.invoice_date < i.invoice_date
                           OR (e.invoice_date = i.invoice_date AND e.invoice_id < i.invoice_id))
GROUP BY p.vendor_id, i.invoice_id, i.amount;

-- R10: Price creep under tolerance (Medium)
-- Invoice price above PO price but within tolerance,
-- repeated at least 3 times for the same vendor.
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Price creep under tolerance', p.vendor_id, i.invoice_id,
       (i.unit_price - p.unit_price) * i.quantity_billed, CURDATE(), 'Medium'
FROM vendor_invoices i
JOIN purchase_orders p ON p.po_number = i.po_number
JOIN (SELECT p2.vendor_id, COUNT(*) AS n
      FROM vendor_invoices i2
      JOIN purchase_orders p2 ON p2.po_number = i2.po_number
      WHERE i2.unit_price > p2.unit_price
        AND i2.unit_price <= p2.unit_price * (1 + @price_tol / 100)
      GROUP BY p2.vendor_id) c ON c.vendor_id = p.vendor_id
WHERE i.unit_price > p.unit_price
  AND i.unit_price <= p.unit_price * (1 + @price_tol / 100)
  AND c.n >= @creep_min;

-- Result 1: exceptions found by each rule
SELECT rule_name, COUNT(*) AS exceptions, SUM(value_at_risk) AS value_at_risk
FROM exception_log
GROUP BY rule_name
ORDER BY rule_name;

-- Result 2: which planted scenarios were found (compare with the answer key)
SELECT a.scenario_id, a.scenario_name,
       CASE WHEN COUNT(e.exception_id) > 0 THEN 'Detected' ELSE 'MISSED' END AS result
FROM answer_key a
LEFT JOIN exception_log e ON e.related_document = a.affected_record
GROUP BY a.scenario_id, a.scenario_name
ORDER BY a.scenario_id;