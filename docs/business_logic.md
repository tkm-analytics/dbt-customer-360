# Customer 360 — Business Logic & Data Model

## 1. Data Model & Lineage

Raw sources (Databricks Unity Catalog, `workspace.bronze`):
- `customer_raw` (100,000 rows)
- `product_enrollments` (140,089 rows)
- `crm_interactions` (243,725 rows)
- `transaction_history` (886,971 rows)

Pipeline layers:
- **staging/** — one model per source: type casting, trimming/lower-casing emails, de-duplication on natural keys. No business logic, just cleaning.
- **intermediate/** — per-customer (or per-product) aggregation: latest product balances, product holdings rollup, transaction rollup, CRM interaction rollup.
- **marts/customer_360.sql** — joins `stg_customers` with all three intermediate models (left joins, since not every customer has transactions/interactions/products) and derives the final business metrics.

Lineage: `customer_raw → stg_customers ─┐`
`product_enrollments → stg_product_enrollments → int_product_latest_balance → int_customer_product_holdings ─┤`
`transaction_history → stg_transaction_history ─┴→ int_customer_transactions ─┤→ customer_360`
`crm_interactions → stg_crm_interactions → int_customer_interactions ─┘`

## 2. Business Logic

### Active customer definition
`is_active_customer = true` when the *more recent* of (days since last transaction, days since last interaction) is within `active_window_days` (default 90) of `as_of_date`. Using the better of the two signals avoids penalising customers who engage via CRM channels between transactions.

### Product holdings aggregation
Per customer: total products held, counts by type, boolean flags for Savings/Credit Card ownership, total credit limit, total Savings balance, total Credit Card balance (from each product's most recent transaction), and a count of products with zero transactions (data-quality signal — ~29% of all products).

### Total transaction value
Defined as the sum of **absolute** transaction amounts, not net. A customer who moves R500k in and R500k out is highly active, not a net-zero customer — net value is preserved separately (`net_transaction_value`, `total_inflows`, `total_outflows`) for finance/risk use cases that need directionality.

### Additional derived metrics
- `product_segment` — Savings+CreditCard / CreditCardOnly / SavingsOnly / NoProduct — cross-sell targeting.
- `tenure_band` — 0-6mo / 6-12mo / 1-2yr / 2yr+ — onboarding vs. mature customer reporting.
- `customer_value_tier` — NoActivity / Low / Mid / High (thresholds at R50,000 / R250,000 total transaction value) — relationship-manager prioritisation.
- `credit_utilization_ratio` — card balance ÷ credit limit, null for non-card holders — risk/limit-increase targeting.
- `preferred_contact_channel` — most-used CRM channel (Call/Chat/Email) per customer — servicing/marketing targeting.

## 3. Data Quality Findings

- No null values in any of the 4 raw sources.
- 3 duplicate emails and 4 duplicate mobile numbers in `customer_raw` — real, expected findings, surfaced by tests rather than silently deduplicated.
- Every customer has exactly one Savings account and at most one Credit Card — no duplicate same-type enrollments.
- 41,107 of 140,089 products (~29%) have zero associated transactions.
- Savings closing balances are predominantly negative in the source data — a synthetic-data characteristic, documented here rather than hard-tested (would flag the majority of rows).
- Transaction dates run 2023-01-05 to 2025-07-01; CRM interaction dates run to 2025-07-09. `as_of_date` defaults to 2025-07-10 (one day after the latest activity across both datasets) to avoid negative "days since" calculations.

## 4. Test Coverage

50 dbt tests: uniqueness/not-null on all primary keys, referential integrity (`relationships`) between staging models, `accepted_values` on categorical columns (including derived segments/tiers), a custom `accepted_range` check on age, and 5 singular/audit tests — duplicate email/mobile detection, credit balance vs. limit, future-dated transaction detection, and row-count reconciliation between `stg_customers` and `customer_360`.

Result: 37 pass, 2 expected warnings (the known duplicate email/mobile findings above).

## 5. Performance & Reporting Optimization

### Materialization strategy
- **Staging and intermediate models are views**, not tables. They're cheap to keep in sync (recomputed on each `dbt build` directly from current bronze data, no storage duplication) and are not meant to be queried directly by BI tools — they exist purely as internal building blocks.
- **`customer_360` is materialized as a table.** This is the one model actually consumed by reporting tools, so the aggregation cost (joining 4 models, deriving 10+ business metrics) is paid once at build time rather than on every dashboard refresh or ad-hoc query.

### Denormalization for BI consumption
`customer_360` is deliberately a single, flat, one-row-per-customer table — every product, transaction, and interaction metric is pre-aggregated and pre-joined. This means Power BI or Tableau can connect directly to this one table with **no further relationship modeling, joins, or calculated measures required** for the core metrics; a report builder gets a ready-to-use flat file rather than a star schema they'd need to assemble themselves.

### Scaling considerations (not required at current volume, noted for completeness)
At ~100,000 customers and ~1.27M total source rows, no partitioning or clustering is needed — a full rebuild completes in seconds on a Serverless SQL Warehouse. At meaningfully larger scale, the recommended approach on Databricks would be **Delta Liquid Clustering** on `customer_360`, clustered on `customer_id` (the natural join/lookup key) and optionally `customer_value_tier` or `is_active_customer` (the columns most likely to be filtered or grouped on in dashboards). Liquid Clustering is preferred over traditional static partitioning here because it adapts to query patterns and handles the high cardinality of `customer_id` without the small-file problems a naive partition-by-customer strategy would cause.
