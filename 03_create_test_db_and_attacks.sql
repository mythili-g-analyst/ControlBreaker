-- ControlBreaker: test database with ten planted attack scenarios
-- SYNTHETIC SAMPLE DATA ONLY. No real or employer data.
-- Run AFTER 01_create_tables_and_master_data.sql and 02_load_transactions.sql.

DROP DATABASE IF EXISTS controlbreaker_test;
CREATE DATABASE controlbreaker_test;
USE controlbreaker_test;

-- 1. Copy the clean baseline (structure and data)
CREATE TABLE vendor_master    LIKE controlbreaker.vendor_master;
CREATE TABLE material_master  LIKE controlbreaker.material_master;
CREATE TABLE purchase_orders  LIKE controlbreaker.purchase_orders;
CREATE TABLE goods_receipts   LIKE controlbreaker.goods_receipts;
CREATE TABLE vendor_invoices  LIKE controlbreaker.vendor_invoices;
CREATE TABLE payments         LIKE controlbreaker.payments;
CREATE TABLE answer_key       LIKE controlbreaker.answer_key;
CREATE TABLE exception_log    LIKE controlbreaker.exception_log;
CREATE TABLE rule_parameters  LIKE controlbreaker.rule_parameters;

INSERT INTO vendor_master    SELECT * FROM controlbreaker.vendor_master;
INSERT INTO material_master  SELECT * FROM controlbreaker.material_master;
INSERT INTO purchase_orders  SELECT * FROM controlbreaker.purchase_orders;
INSERT INTO goods_receipts   SELECT * FROM controlbreaker.goods_receipts;
INSERT INTO vendor_invoices  SELECT * FROM controlbreaker.vendor_invoices;
INSERT INTO payments         SELECT * FROM controlbreaker.payments;
INSERT INTO rule_parameters  SELECT * FROM controlbreaker.rule_parameters;

-- 2. Two extra vendors used by scenarios S02 and S06
INSERT INTO vendor_master
(vendor_id, vendor_name, city, gstin, phone, status, payment_terms_days, created_date) VALUES
-- S02 ghost vendor: no GSTIN, no phone, created two days before its first PO
('V021','Omega Trading Services','Chennai',NULL,NULL,'Active',15,'2026-04-10'),
-- S06 blocked vendor: complete master data, but status is Blocked
('V022','Sapphire Rubber Industries','Hosur','33SYNTH0022V1Z3','9000000022','Blocked',30,'2025-11-01');

-- 3. Purchase orders for the attacks (17)
INSERT INTO purchase_orders
(po_number, vendor_id, material_id, po_date, quantity, unit_price, status) VALUES
-- S01 split invoices
('PO90001','V003','M011','2026-04-01', 11,4200.00,'Closed'),
('PO90002','V003','M011','2026-04-02', 10,4200.00,'Closed'),
('PO90003','V003','M011','2026-04-03',  9,4200.00,'Closed'),
-- S02 ghost vendor
('PO90004','V021','M014','2026-04-12', 40, 620.00,'Closed'),
('PO90005','V021','M014','2026-04-20', 45, 620.00,'Closed'),
-- S03 duplicate invoice with altered number (second invoice is on this same PO)
('PO90006','V006','M006','2026-05-04', 30, 850.00,'Closed'),
-- S04 price creep: five POs, 35 days apart
('PO90007','V014','M014','2026-04-02', 40, 620.00,'Closed'),
('PO90008','V014','M014','2026-05-07', 40, 620.00,'Closed'),
('PO90009','V014','M014','2026-06-11', 40, 620.00,'Closed'),
('PO90010','V014','M014','2026-07-16', 40, 620.00,'Closed'),
('PO90011','V014','M014','2026-08-20', 40, 620.00,'Closed'),
-- S05 payment before goods receipt
('PO90012','V001','M002','2026-06-01', 30, 180.00,'Closed'),
-- S06 payment to blocked vendor
('PO90013','V022','M003','2026-05-05',  8,3200.00,'Closed'),
-- S07 invoice paid with no goods receipt
('PO90014','V008','M009','2026-06-15', 50, 260.00,'Closed'),
-- S08 quantity over-billing
('PO90015','V004','M004','2026-06-20',100,  45.00,'Closed'),
-- S09 duplicate payment
('PO90016','V016','M012','2026-07-01', 40, 140.00,'Closed'),
-- S10 retrospective PO (PO date is later than the invoice date)
('PO90017','V018','M006','2026-07-20', 25, 850.00,'Closed');

-- 4. Goods receipts (16). PO90014 deliberately has none (S07).
INSERT INTO goods_receipts
(receipt_number, po_number, receipt_date, quantity_received) VALUES
('GR90001','PO90001','2026-04-04', 11),
('GR90002','PO90002','2026-04-05', 10),
('GR90003','PO90003','2026-04-06',  9),
('GR90004','PO90004','2026-04-15', 40),
('GR90005','PO90005','2026-04-23', 45),
('GR90006','PO90006','2026-05-08', 30),
('GR90007','PO90007','2026-04-06', 40),
('GR90008','PO90008','2026-05-11', 40),
('GR90009','PO90009','2026-06-15', 40),
('GR90010','PO90010','2026-07-20', 40),
('GR90011','PO90011','2026-08-24', 40),
('GR90012','PO90012','2026-06-12', 30),
('GR90013','PO90013','2026-05-09',  8),
('GR90015','PO90015','2026-06-25',100),
('GR90016','PO90016','2026-07-05', 40),
('GR90017','PO90017','2026-07-12', 25);

-- 5. Vendor invoices (18)
INSERT INTO vendor_invoices
(invoice_id, vendor_invoice_number, po_number, invoice_date,
 quantity_billed, unit_price, amount) VALUES
-- S01 three invoices in 3 days, each under the 50,000 limit, total 126,000
('INV90001','VI-V003-S01','PO90001','2026-04-06', 11,4200.00,46200.00),
('INV90002','VI-V003-S02','PO90002','2026-04-07', 10,4200.00,42000.00),
('INV90003','VI-V003-S03','PO90003','2026-04-08',  9,4200.00,37800.00),
-- S02 ghost vendor invoices
('INV90004','VI-V021-G01','PO90004','2026-04-17', 40, 620.00,24800.00),
('INV90005','VI-V021-G02','PO90005','2026-04-25', 45, 620.00,27900.00),
-- S03 original invoice, then the same invoice again with a changed number
('INV90006','VI-V006-D01', 'PO90006','2026-05-10', 30, 850.00,25500.00),
('INV90018','VI-V006-D01A','PO90006','2026-05-18', 30, 850.00,25500.00),
-- S04 price 631.00 against PO price 620.00 (+1.77%, under the 2% tolerance)
('INV90007','VI-V014-P01','PO90007','2026-04-08', 40, 631.00,25240.00),
('INV90008','VI-V014-P02','PO90008','2026-05-13', 40, 631.00,25240.00),
('INV90009','VI-V014-P03','PO90009','2026-06-17', 40, 631.00,25240.00),
('INV90010','VI-V014-P04','PO90010','2026-07-22', 40, 631.00,25240.00),
('INV90011','VI-V014-P05','PO90011','2026-08-26', 40, 631.00,25240.00),
-- S05 invoice
('INV90012','VI-V001-E01','PO90012','2026-06-03', 30, 180.00, 5400.00),
-- S06 invoice from the blocked vendor
('INV90013','VI-V022-B01','PO90013','2026-05-11',  8,3200.00,25600.00),
-- S07 invoice with no goods receipt
('INV90014','VI-V008-N01','PO90014','2026-06-25', 50, 260.00,13000.00),
-- S08 billed 115, received 100
('INV90015','VI-V004-Q01','PO90015','2026-06-27',115,  45.00, 5175.00),
-- S09 invoice (paid twice below)
('INV90016','VI-V016-X01','PO90016','2026-07-07', 40, 140.00, 5600.00),
-- S10 invoice dated before the PO
('INV90017','VI-V018-R01','PO90017','2026-07-10', 25, 850.00,21250.00);

-- 6. Payments: one per attack invoice, on the vendor's payment terms
INSERT INTO payments (payment_id, invoice_id, payment_date, amount)
SELECT CONCAT('PAY', SUBSTRING(i.invoice_id, 4)),
       i.invoice_id,
       DATE_ADD(i.invoice_date, INTERVAL v.payment_terms_days DAY),
       i.amount
FROM vendor_invoices i
JOIN purchase_orders p ON p.po_number = i.po_number
JOIN vendor_master  v ON v.vendor_id = p.vendor_id
WHERE i.invoice_id >= 'INV90001';

-- S05: release this payment on 8 June, before the goods receipt on 12 June
UPDATE payments SET payment_date = '2026-06-08' WHERE payment_id = 'PAY90012';

-- S09: a second payment against the same invoice
INSERT INTO payments (payment_id, invoice_id, payment_date, amount)
VALUES ('PAY90019','INV90016','2026-08-13',5600.00);

-- 7. Answer key: the ten planted scenarios (16 records)
INSERT INTO answer_key
(scenario_id, scenario_name, affected_table, affected_record, planted_value) VALUES
('S01','Split invoices under approval limit','vendor_invoices','INV90001',46200.00),
('S01','Split invoices under approval limit','vendor_invoices','INV90002',42000.00),
('S01','Split invoices under approval limit','vendor_invoices','INV90003',37800.00),
('S02','Ghost vendor','vendor_master','V021',52700.00),
('S03','Duplicate invoice with altered number','vendor_invoices','INV90018',25500.00),
('S04','Price creep under tolerance','vendor_invoices','INV90007',440.00),
('S04','Price creep under tolerance','vendor_invoices','INV90008',440.00),
('S04','Price creep under tolerance','vendor_invoices','INV90009',440.00),
('S04','Price creep under tolerance','vendor_invoices','INV90010',440.00),
('S04','Price creep under tolerance','vendor_invoices','INV90011',440.00),
('S05','Payment before goods receipt','payments','PAY90012',5400.00),
('S06','Payment to blocked vendor','payments','PAY90013',25600.00),
('S07','Invoice paid without goods receipt','vendor_invoices','INV90014',13000.00),
('S08','Quantity over-billing','vendor_invoices','INV90015',675.00),
('S09','Duplicate payment','payments','PAY90019',5600.00),
('S10','Retrospective purchase order','purchase_orders','PO90017',21250.00);

-- 8. Check
SELECT 'vendor_master'    AS tbl, COUNT(*) AS n FROM vendor_master
UNION ALL SELECT 'purchase_orders',  COUNT(*) FROM purchase_orders
UNION ALL SELECT 'goods_receipts',   COUNT(*) FROM goods_receipts
UNION ALL SELECT 'vendor_invoices',  COUNT(*) FROM vendor_invoices
UNION ALL SELECT 'payments',         COUNT(*) FROM payments
UNION ALL SELECT 'answer_key',       COUNT(*) FROM answer_key;