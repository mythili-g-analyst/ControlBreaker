-- ControlBreaker: basic control rules (SYNTHETIC SAMPLE DATA ONLY)
-- Run on the test database. Safe to re-run: the log is cleared first.
USE controlbreaker_test;

TRUNCATE TABLE exception_log;

-- Tolerance taken from the rule_parameters table
SET @qty_tol = (SELECT parameter_value FROM rule_parameters
                WHERE parameter_name = 'qty_tolerance_pct');

-- R1: invoice for a purchase order that has no goods receipt (High)
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'No goods receipt', p.vendor_id, i.invoice_id, i.amount, CURDATE(), 'High'
FROM vendor_invoices i
JOIN purchase_orders p ON p.po_number = i.po_number
WHERE NOT EXISTS (SELECT 1 FROM goods_receipts g WHERE g.po_number = i.po_number);

-- R2: quantity billed is more than quantity received, beyond tolerance (Medium)
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Quantity over-billing', p.vendor_id, i.invoice_id,
       (i.quantity_billed - g.qty) * i.unit_price, CURDATE(), 'Medium'
FROM vendor_invoices i
JOIN purchase_orders p ON p.po_number = i.po_number
JOIN (SELECT po_number, SUM(quantity_received) AS qty
      FROM goods_receipts GROUP BY po_number) g ON g.po_number = i.po_number
WHERE i.quantity_billed > g.qty * (1 + @qty_tol / 100);

-- R3: payment released before the goods were received (Medium)
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Payment before goods receipt', p.vendor_id, pay.payment_id,
       pay.amount, CURDATE(), 'Medium'
FROM payments pay
JOIN vendor_invoices i ON i.invoice_id = pay.invoice_id
JOIN purchase_orders p ON p.po_number = i.po_number
JOIN (SELECT po_number, MIN(receipt_date) AS first_receipt
      FROM goods_receipts GROUP BY po_number) g ON g.po_number = p.po_number
WHERE pay.payment_date < g.first_receipt;

-- R4: payment to a vendor whose status is Blocked (High)
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Payment to blocked vendor', p.vendor_id, pay.payment_id,
       pay.amount, CURDATE(), 'High'
FROM payments pay
JOIN vendor_invoices i ON i.invoice_id = pay.invoice_id
JOIN purchase_orders p ON p.po_number = i.po_number
JOIN vendor_master v ON v.vendor_id = p.vendor_id
WHERE v.status = 'Blocked';

-- R5: second or later payment against the same invoice (High)
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Duplicate payment', p.vendor_id, pay.payment_id,
       pay.amount, CURDATE(), 'High'
FROM payments pay
JOIN vendor_invoices i ON i.invoice_id = pay.invoice_id
JOIN purchase_orders p ON p.po_number = i.po_number
WHERE EXISTS (SELECT 1 FROM payments earlier
              WHERE earlier.invoice_id = pay.invoice_id
                AND (earlier.payment_date < pay.payment_date
                     OR (earlier.payment_date = pay.payment_date
                         AND earlier.payment_id < pay.payment_id)));

-- R6: purchase order dated after the invoice (Medium)
INSERT INTO exception_log
(rule_name, vendor_id, related_document, value_at_risk, detection_date, severity)
SELECT 'Retrospective PO', p.vendor_id, p.po_number,
       i.amount, CURDATE(), 'Medium'
FROM purchase_orders p
JOIN vendor_invoices i ON i.po_number = p.po_number
WHERE p.po_date > i.invoice_date;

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