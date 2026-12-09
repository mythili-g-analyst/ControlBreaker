# ControlBreaker

**Can basic SQL controls catch every planted procurement exception?**

ControlBreaker is a **MySQL 8 control-testing lab** for procure-to-pay data. It builds a clean sample dataset, plants known fraud and error scenarios, then compares what basic and advanced SQL rules detect.

> All records are synthetic. The scenarios and results are for testing and learning; they do not measure real-world fraud detection performance.

## The test

- **9-table** data model
- **200** baseline purchase orders
- **10** planted fraud and error scenarios
- **INR 2,77,925** in planted exposure

## Results

| Rules run | Scenarios detected | Planted value detected |
|---|---:|---:|
| Basic controls | 6 of 10 | 25.7% |
| Basic + advanced pattern rules | 10 of 10 | 100% of planted scenarios |

The advanced rules detected the four scenarios missed by the basic controls in this synthetic test.

## How it works

1. Create master data and a clean purchase-to-pay baseline.
2. Build a separate test database with the planted scenarios and an answer key.
3. Run basic detection rules and review the exception log.
4. Run advanced pattern rules.
5. Compare scenario coverage and value at risk.

## Data model

![ControlBreaker entity relationship diagram](screenshort_controlbreaker_erd.png)

## Technology stack

**Language:** SQL (MySQL 8)  
**Database and tools:** MySQL 8, MySQL Workbench, Git/GitHub

## Run the scripts

Use MySQL 8 and run the scripts in MySQL Workbench in this order:

1. `01_create_tables_and_master_data.sql`
2. `02_load_transactions.sql`
3. `03_create_test_db_and_attacks.sql`
4. `04_basic_rules.sql`
5. `05_advanced_rules.sql`
6. `05b_rule_tier.sql`
7. `06_before_after_summary.sql..sql`

**Caution:** The setup scripts drop and recreate the `controlbreaker` and `controlbreaker_test` databases. Run them only in a disposable test environment, never on a production database.

## Repository contents

- `01_create_tables_and_master_data.sql` — schema, master data, and rule parameters
- `02_load_transactions.sql` — generates the 200-order clean baseline
- `03_create_test_db_and_attacks.sql` — prepares the test database and planted scenarios
- `04_basic_rules.sql` — runs the basic procurement controls
- `05_advanced_rules.sql` — adds advanced pattern-based checks
- `05b_rule_tier.sql` — labels rules as Basic or Advanced
- `06_before_after_summary.sql..sql` — compares detection coverage before and after advanced rules
- `ERdiagram.mwb` — MySQL Workbench model
- `screenshort_controlbreaker_erd.png` — entity relationship diagram preview
