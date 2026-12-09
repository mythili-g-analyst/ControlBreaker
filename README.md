# 🧪 ControlBreaker

### 🛡️ Can procurement controls catch every planted exception?

A hands-on **SQL control-testing lab** that puts procure-to-pay checks to the test using synthetic purchase orders, invoices, receipts, and payments.

![SQL with MySQL 8](https://img.shields.io/badge/SQL-MySQL%208-4479A1?logo=mysql&logoColor=white)
![Synthetic test data](https://img.shields.io/badge/Data-Synthetic%20Only-6C8E3D)
![Procure-to-Pay](https://img.shields.io/badge/Focus-Procure--to--Pay-6750A4)

> The scenarios and results use synthetic data for learning and testing. They are not a measure of real-world fraud detection.

## 📊 The test at a glance

| 🧩 Test setup | 📌 Result |
|---|---:|
| Baseline purchase orders | 200 |
| Planted scenarios | 10 |
| Total planted exposure | INR 2,77,925 |
| Basic controls detected | 6 of 10 |
| Basic + advanced rules detected | 10 of 10 |

## 🔍 How the test works

**Build clean data** → **Plant known scenarios** → **Run SQL controls** → **Compare detections**

Basic controls detected **25.7% of the planted value**. Adding advanced pattern rules found all 10 planted scenarios in this test dataset.

## 🗺️ Data model

![ControlBreaker entity relationship diagram](screenshort_controlbreaker_erd.png)

## 🧰 Built with

**SQL · MySQL 8 · MySQL Workbench · Git/GitHub**

## ▶️ Run the scripts

Use **MySQL 8** and run the scripts in MySQL Workbench in this order:

1. `01_create_tables_and_master_data.sql`
2. `02_load_transactions.sql`
3. `03_create_test_db_and_attacks.sql`
4. `04_basic_rules.sql`
5. `05_advanced_rules.sql`
6. `05b_rule_tier.sql`
7. `06_before_after_summary.sql..sql`

⚠️ The setup scripts drop and recreate the `controlbreaker` and `controlbreaker_test` databases. Run them only in a test environment, never on a production database.
