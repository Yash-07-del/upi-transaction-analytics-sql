# UPI Transaction & Payment Analytics System

A MySQL project that analyses UPI (Unified Payments Interface) payment data. It answers 24 business questions about users, banks, merchants and transactions, moving from basic filtering to joins, subqueries, window functions, stored programs, triggers, indexes and transactions.

## Table of Contents

- [Project Overview](#project-overview)
- [Database Schema](#database-schema)
- [Topics and Queries](#topics-and-queries)
- [Key Findings](#key-findings)
- [Getting Started](#getting-started)
- [Repository Structure](#repository-structure)
- [Notes](#notes)

## Project Overview

The project works on a UPI payments database (`upi_digital_payment_dataset`) with 5,000 transactions. Each query answers one question, from "who are the top users?" to "which bank has the highest failure rate?" and includes the SQL, a screenshot of the output and a short insight in the presentation.

**Tech stack:** MySQL 8.0+, MySQL Workbench

## Database Schema

The database has five tables.

| Table | Description | Key columns |
|---|---|---|
| `users` | Customers who make payments | `user_id` (PK), `full_name`, `phone`, `bank_id` (FK), `city`, `age_band`, `onboarded_on` |
| `banks` | Banks the users belong to | `bank_id` (PK), `bank_name`, `bank_type` |
| `merchants` | Merchants who receive payments | `merchant_id` (PK), `merchant_name`, `category`, `city`, `is_small_merchant` |
| `transactions` | Every payment made | `txn_id` (PK), `payer_id` (FK), `txn_type`, `merchant_id` (FK), `payee_id` (FK), `txn_date`, `txn_time`, `amount`, `status`, `failure_reason` |
| `disputes` | Disputes raised on transactions | `dispute_id` (PK), `txn_id` (FK), `raised_on`, `reason`, `resolution`, `resolved_on` |

**Relationships**
- `users.bank_id` links each user to one bank.
- `transactions.payer_id` links each transaction to the paying user. P2P payments also use `payee_id`.
- `transactions.merchant_id` links P2M payments to a merchant.
- `disputes.txn_id` links each dispute to a transaction.

Transaction types are `P2P` (person to person) and `P2M` (person to merchant). Transaction status is `SUCCESS`, `FAILED` or `PENDING`.

## Topics and Queries

### 1. Basic SQL & Data Cleaning
| # | Question | Concepts |
|---|---|---|
| 1 | Retrieve users from selected cities whose names start with 'A' | `WHERE`, `AND`, `IN`, `LIKE` |
| 2 | Find the top 10 highest-value transactions | `ORDER BY`, `LIMIT` |
| 3 | Identify duplicate phone numbers and missing values | `GROUP BY`, `HAVING`, `UNION ALL` |
| 4 | Classify transactions as Low, Mid and High value | `CASE WHEN` |
| 5 | Extract year, month and day from transaction dates | `YEAR`, `MONTH`, `DAY`, `DAYNAME` |

### 2. Aggregate Functions & Joins
| # | Question | Concepts |
|---|---|---|
| 6 | Total amount, average amount and count for each status | `SUM`, `AVG`, `COUNT`, `GROUP BY` |
| 7 | Top 5 cities by successful transaction value | `JOIN`, `GROUP BY`, `LIMIT` |
| 8 | Transaction details with payer, bank and merchant names | `INNER JOIN`, `RIGHT JOIN` |
| 9 | Top 10 users by number of successful transactions | `JOIN`, `COUNT`, `GROUP BY` |
| 10 | Number of successful transactions per merchant category | `JOIN`, `COUNT`, `GROUP BY` |

### 3. Subqueries & CTEs
| # | Question | Concepts |
|---|---|---|
| 11 | Transactions with an amount above the overall average | Subquery |
| 12 | Merchant transactions above the average transaction value | Subquery, `INNER JOIN` |
| 13 | Banks with the highest transaction failure percentage | CTE, `CASE WHEN`, `ROUND` |
| 14 | Monthly transaction volume compared with the previous month | CTE, `LAG` |

### 4. Window Functions
| # | Question | Concepts |
|---|---|---|
| 15 | Rank users within each city by successful transaction amount | `DENSE_RANK`, `PARTITION BY` |
| 16 | Compare each transaction amount with the previous one | `LAG` |
| 17 | Running total of successful amounts per user | `SUM() OVER` |

### 5. Views, Procedures & Functions
| # | Question | Concepts |
|---|---|---|
| 18 | View with transaction, payer, bank and merchant details | `CREATE VIEW` |
| 19 | Procedure that returns a user's transaction history | `CREATE PROCEDURE` |
| 20 | Procedure for transaction count and value in a date range | `CREATE PROCEDURE`, `BETWEEN` |
| 21 | Function that classifies an amount as Low, Medium or High | `CREATE FUNCTION` |

### 6. Triggers, Indexes & Transactions
| # | Question | Concepts |
|---|---|---|
| 22 | Audit table and trigger that record status changes | `CREATE TRIGGER` |
| 23 | Index on `payer_id` and performance before and after | `CREATE INDEX`, `EXPLAIN ANALYZE` |
| 24 | Demonstrate COMMIT and ROLLBACK with savepoints | `START TRANSACTION`, `SAVEPOINT`, `ROLLBACK`, `COMMIT` |

## Key Findings

- **88% success rate:** 4,419 of the 5,000 transactions succeeded, 528 failed and 53 are pending.
- **Mumbai leads:** it has the highest successful transaction value (731,364.36), followed by Delhi and Bengaluru.
- **Nila Co-operative Bank stands out:** 39.26% of its transactions fail (309 of 787), while other banks range from 0.52% to 8.25%.
- **Seasonal spikes:** monthly volume jumps in October 2024 (+124) and October 2025 (+183, reaching 369 transactions), then drops the next month.
- **Most active category:** Grocery has the most successful merchant transactions (951).

## Getting Started

### Prerequisites
- MySQL 8.0 or later (window functions, CTEs and `EXPLAIN ANALYZE` need 8.0+)
- MySQL Workbench or any MySQL client

### Steps
1. Create and select the database, then load the dataset tables (`users`, `banks`, `merchants`, `transactions`, `disputes`) as shown in the schema above.
   ```sql
   CREATE DATABASE IF NOT EXISTS upi_digital_payment_dataset;
   USE upi_digital_payment_dataset;
   ```
2. Open `UPI_Database_file_2.sql` in your client.
3. Run the queries one section at a time, as the file is organised by topic.
4. Run the queries in order, because later queries depend on earlier ones (see Notes).

## Repository Structure

```
.
├── sql/             # All 24 queries, grouped by topics and database file
├── presentation/    # Presentation with query, output and insight for each question
└── README.md
```

## Notes

- **Q24 changes data.** It updates the status of user 50001's transactions to `FAILED` and commits, so queries run afterwards (such as Q19) show only failed rows for that user. Rolling back to `sp1` undoes only the user 50051 update.
- **Q22 and Q24 together.** The audit trigger from Q22 records every status change made by later updates.
- **Q15** ranks all users in each city. To limit the output to the top 3, wrap the query and add `WHERE user_rank <= 3`.
- **Q16** uses `LAG()` without a `PARTITION BY`, so the previous row can belong to a different user.
- **Q23** shows a small improvement (0.481 ms to 0.439 ms) because the table is small and MySQL already used an index lookup on `payer_id`.
- **Thresholds differ.** Q4 treats amounts under 25,000 as Mid, while the Q21 function treats amounts up to 5,000 as Medium.
- Phone numbers in the dataset are masked (for example `+91-9XXXXX6809`).

## Presentation

`UPI_SQL_Project.pptx` has 28 slides: a title slide, a project overview, the ER diagram, one slide for each of the 24 queries, and a closing slide with key findings.
