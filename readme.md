# SQL Business Metrics

How did online and sales-assisted orders contribute to AdventureWorks merchandise revenue, and which products accounted for the July 2013 surge in online orders?

**Full write-up:** https://srw-data-portfolio.pages.dev/projects/operations-analysis.html

## Data

Microsoft's AdventureWorks2022 sample database records 31,465 sales orders from 19,119 customers between May 31, 2011 and June 30, 2014. Full-period totals include all orders. Monthly comparisons use June 2011 through May 2014 because May 2011 contains one day of data and June 2014 contains only online orders.

## Methods

- Used SQL Server to group orders by sales channel, product category, territory, salesperson and customer purchase frequency.
- Measured merchandise revenue using `SubTotal` for orders and `LineTotal` for product sales, excluding tax and freight.
- Validated the SQL exports in Python and plotted months with zero sales-assisted orders explicitly in Plotly.

## Key findings

- Online orders accounted for 87.9% of orders and 26.7% of merchandise revenue. Sales-assisted orders accounted for 12.1% of orders and 73.3% of revenue.
- Online orders rose from 533 in June 2013 to 1,564 in July. Orders containing a bike went from 498 to 497, while orders containing accessories rose from 408 to 1,309.
- Bikes generated $94.65 million, or 86.2% of merchandise revenue.
- The 117 customers who placed ten or more orders generated $25.24 million, about 23% of merchandise revenue.

## Repository contents

- `01_explore.sql` – `07_findings.sql`: analysis queries (exploration, sales performance, products, customers, geography, salespeople, findings).
- `08_validation_checks.sql`: checks on finished goods, the May–July 2013 channel and product mix, and the May–June 2014 channel gap.
- `01_explore.json` – `08_validation_checks.json`: exported results of each query file.
- `adventureworks_dashboard.py`: Python script that validates the exports and builds the dashboard.
- `adventureworks_dashboard.html`: the generated interactive dashboard.

The AdventureWorks2022 database backup is not included; it is available from Microsoft's SQL Server samples.

## How to run

1. Restore AdventureWorks2022 in SQL Server and run the `.sql` files to produce the JSON exports.
2. Use Python with `pandas` and `plotly` installed. Place these six exports in the same directory as `adventureworks_dashboard.py`:
   - `02_sales_performance.json`, `03_products.json`, `04_customers.json`
   - `05_geography.json`, `06_salespeople.json`, `07_findings.json`
3. From that directory, run `python adventureworks_dashboard.py` to generate `adventureworks_dashboard.html`.

## Limitations

- AdventureWorks uses synthetic sample data.
- Customer counts combine individuals and store accounts, limiting comparisons across purchase-frequency groups and territories.
- Salespeople were active for different periods, which affects comparisons of total revenue.
