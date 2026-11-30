# AdventureWorks Sales Analysis

This project analyzes the AdventureWorks2022 database to identify the main drivers of sales performance across products, customers, territories, and salespeople.

The SQL is divided into separate files by analytical purpose so each part of the work can be read and rerun independently.

## SQL files

`01_explore.sql`

Initial database exploration. This file is used to inspect schemas, tables, columns, row counts, relationships, and sample records before the main analysis begins.

`02_sales_performance.sql`

Overall sales performance, including revenue, order volume, average order value, and trends over time.

`03_products.sql`

Product-level analysis, including sales volume, revenue contribution, product categories, and top-performing items.

`04_customers.sql`

Customer-level analysis, including order frequency, spending, repeat purchasing, and revenue concentration.

`05_geography.sql`

Geographic analysis across territories and regions.

`06_salespeople.sql`

Salesperson performance and related sales metrics where supported by the data.

`07_findings.sql`

Final queries used to produce the main findings, summary statistics, and tables reported in the analysis.

## Organization

The files are separated by subject rather than placed into one large SQL script. This keeps exploratory work, detailed analysis, and final reporting queries easier to read, test, revise, and reproduce.