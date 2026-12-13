# Customer 360 Data Mart

A dbt + Databricks implementation of a unified customer behaviour view, built for the Analytical Engineer Case Study Challenge.

Raw data from four scattered source systems — customer profiles, product enrollments, CRM interactions, and transaction history — is modelled through a layered dbt pipeline into a single, analytics-ready gold table: **`workspace.gold.customer_360`**.

## Architecture

```
bronze (raw Databricks tables, Unity Catalog: workspace.bronze)
  customer_raw · product_enrollments · crm_interactions · transaction_history
        |
        v
staging (views)  — models/staging/
  stg_customers · stg_product_enrollments · stg_crm_interactions · stg_transaction_history
  Cleans, types, de-duplicates each raw source.
        |
        v
intermediate (views)  — models/intermediate/
  int_product_latest_balance · int_customer_product_holdings
  int_customer_transactions · int_customer_interactions
  Aggregates to one row per customer (or per product, for latest balance).
        |
        v
marts (table)  — models/marts/
  customer_360   →  workspace.gold.customer_360
  The final deliverable: one row per customer.
```

## Key Business Logic

- **Active customer** — a customer is `is_active_customer = true` if the most recent of their last transaction or last CRM interaction falls within `active_window_days` (default 90) of `as_of_date`.
- **Product holdings** — per-customer counts, balances, and credit limits across Savings and Credit Card products, including a `products_with_no_transactions` data-quality signal.
- **`total_transaction_value`** — sum of absolute transaction amounts (not net), so high-volume customers are recognised as active regardless of cash-flow direction.
- **`product_segment`** — Savings+CreditCard / CreditCardOnly / SavingsOnly / NoProduct, for cross-sell targeting.
- **`tenure_band`**, **`customer_value_tier`**, **`credit_utilization_ratio`**, **`preferred_contact_channel`** — additional metrics defined beyond the base requirements to support segmentation and reporting use cases.

Full rationale for every metric is documented in [`docs/business_logic.md`](docs/business_logic.md).

## Data Quality

50 dbt tests cover uniqueness, referential integrity, accepted-value domains, and custom business rules (credit balance vs. limit, no future-dated transactions, row-count reconciliation). Current result: **37 pass**, 2 expected warnings flagging known duplicate emails/mobiles in the source data (a real finding from profiling, not a defect — see `docs/business_logic.md` for details).

## Running the Project

**Variables:**
- `as_of_date` (default `"2025-07-10"`) — the analysis reference date.
- `active_window_days` (default `90`) — the recency threshold for `is_active_customer`.

**Via dbt Cloud (recommended):** connect this repo to a dbt Cloud project with a Databricks connection (catalog `workspace`, schema `gold`), then run:
```
dbt build --vars '{as_of_date: "2025-07-10"}'
```

**Via dbt-core locally:** install `dbt-databricks`, configure a `profiles.yml` pointing at your Databricks SQL warehouse, then run the same command from the project root.

## Project Structure

```
models/
  staging/       4 cleaning models + sources.yml + schema tests
  intermediate/  4 aggregation models + schema tests
  marts/         customer_360.sql (the gold table) + schema tests
macros/
  as_of_date.sql            resolves the as_of_date variable (or defaults to current_date)
  test_accepted_range.sql   dependency-free generic test for numeric range checks
tests/
  5 singular/audit tests (uniqueness, credit limits, future dates, row-count reconciliation)
docs/
  business_logic.md         full design rationale, data model, lineage, and data quality notes
```

## Stack

- **dbt Cloud** (Fusion engine, v2) — orchestration, testing, documentation
- **Databricks Free Edition** — Unity Catalog (`workspace`), Serverless SQL Warehouse
- **GitHub** — version control
