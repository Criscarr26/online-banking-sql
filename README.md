# Online Banking SQL

## What it is

A MySQL 8+ schema demonstration for a small online banking domain. It defines users, accounts, transactions, payments, beneficiaries, loans, and cards, with sample records, indexes, views, queries, stored procedures, and functions.

## Problem

The project demonstrates how relational keys and database routines can represent common banking operations while keeping account balances and transaction records consistent.

## Features

- Primary and foreign keys across the banking entities.
- Query examples and indexes for filtering and aggregation.
- Views for account/loan summaries and recent transactions.
- Procedures for deposits, withdrawals, payments, loan creation, and account status updates.
- Input and balance checks with transactional rollback for balance-changing operations.
- Functions for simple loan interest and checking active positive-balance accounts.

## How it works

The script creates a dedicated demo database, builds the schema, loads synthetic records, defines views and routines, and runs example calls and queries. Deposits, withdrawals, and payments update an active account and add a transaction within one transaction. If validation or a write fails, the procedure rolls back and returns the error.

## Stack

- MySQL 8+
- MySQL Workbench or the `mysql` command-line client
- Python 3 and SQLGlot for local syntax and source-contract tests

## Structure

- `banca_online.sql` — schema, sample rows, indexes, views, routines, and example queries
- `docs/Banca_Online_BDD_Final.pdf` — original course design document
- `tests/test_banking_sql.py` — parser and source-contract tests
- `requirements-test.txt` — pinned local test dependency

## Setup

1. Install and start MySQL 8+.
2. Review `banca_online.sql` before running it. It drops and recreates only the dedicated database `online_banking_demo` on every run. Do not use that database name for data you need.
3. In MySQL Workbench, open and run the script. Or from the repository root, run:

   ```sql
   SOURCE banca_online.sql;
   ```

   Stored procedure and function definitions use the MySQL client `DELIMITER` directive, so run the file through MySQL Workbench or the `mysql` client rather than sending it as one query from an application driver.
4. For local tests, install the test dependency in a virtual environment:

   ```sh
   python -m venv .venv
   .\.venv\Scripts\python.exe -m pip install -r requirements-test.txt
   ```

   On macOS or Linux, use `./.venv/bin/python` instead of the Windows path.

## Usage

Run the full SQL file in a disposable development server. It loads synthetic demo accounts, then calls examples such as `Realizar_Deposito(1, 100.00)` and `Realizar_Retiro(1, 50.00)`. Inspect the `Cuentas`, `Transacciones`, and `Pagos` tables to see the resulting balance and ledger changes.

## Tests

Run from the repository root:

```sh
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

The tests parse schema, data, and query statements with SQLGlot and check routine declarations, demo database reset scope, sample account IDs, balance validation, rollback/commit paths, and example routine calls. SQLGlot does not validate MySQL routine execution. The full script was also executed twice on a temporary MySQL 9.0.1 server.

Runtime validation on MySQL 9.0.1 completed both runs with exit code 0 and no SQL errors. Each run dropped and recreated only `online_banking_demo`, completed all example calls, and ended with account 1 balance `5025.00` and `Verificar_Saldo_Activo(1)` returning `1`. The script is repeatable against a disposable development server.

## Synthetic data and simulations

All names, contact fields, account numbers, card identifiers, balances, and activity are synthetic. Emails use the reserved `.test` domain, contact phone fields are null, and card identifiers use a `TESTC-` prefix. The script does not connect to a bank or process real financial data.

## Limitations

- Runtime behavior was verified on MySQL 9.0.1; other server versions may differ.
- This is an educational schema, not a production banking platform. It does not implement authentication, authorization, encryption, audit controls, regulatory requirements, or deployment safeguards.
- The interest calculation is simple interest using elapsed days and a 365-day year; it is an example formula, not a financial product calculation.
- The linked course design PDF is an existing source artifact and has not been revised as part of this code work.

## Next steps

- Add a MySQL integration test that exercises successful and rejected balance operations.
- Align the course design document with the current SQL schema and validate the ER diagram.
