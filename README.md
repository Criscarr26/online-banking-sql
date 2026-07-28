# Online Banking — MySQL database design

Final *Databases* project (ITLA): complete design and implementation of the
relational schema of an online bank.

## Contents

- [`banca_online.sql`](banca_online.sql) — full script: table creation,
  indexes, sample data and queries.
- [`docs/Banca_Online_BDD_Final.pdf`](docs/Banca_Online_BDD_Final.pdf) — project
  documentation with the model and design decisions.

## Schema

The model covers the core of a digital bank: **users**, **accounts** (savings and
checking, multi-currency), **transactions** (deposits, withdrawals and transfers),
with referential integrity via foreign keys and cascading actions.

## Highlights

- **Strategic indexes** on frequently searched columns (statuses, dates, currency),
  with `EXPLAIN` queries that verify their use.
- **Business queries**: recently active users, balances by account type and
  currency, accounts opened per period, among others.
- **Sample (fictional) data** to test the schema right away.

## Usage

```sql
-- On MySQL 8+
SOURCE banca_online.sql;
```
