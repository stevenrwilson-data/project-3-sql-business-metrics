/*
02_sales_performance.sql

Purpose:
Measure overall sales performance across the AdventureWorks sales period,
including revenue, order volume, average order value, changes over time,
sales-channel differences, channel mix, and year-over-year performance.

Monthly comparisons use the 36 complete months from June 2011 through
May 2014. Partial boundary months are excluded from comparable-period
analysis.

The results are returned as one structured JSON document.
*/
SET NOCOUNT ON;

SELECT /*
    Section 1: Overall sales totals

    Establish the company-level baseline for the full available
    sales period.
    */
       JSON_QUERY((SELECT COUNT(*) AS SalesOrders,
                          SUM(SubTotal) AS ProductRevenue,
                          SUM(TaxAmt) AS TaxAmount,
                          SUM(Freight) AS FreightAmount,
                          SUM(SubTotal) AS TotalRevenue,
                          AVG(SubTotal) AS AverageOrderValue
                   FROM   Sales.SalesOrderHeader
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS overall_sales,
       /*
    Section 2: Sales performance by year

    Summarize order volume, revenue, and average order value
    for each calendar year represented in the database.

    Note that 2011 and 2014 are partial years.
    */
       JSON_QUERY((SELECT   YEAR(OrderDate) AS SalesYear,
                            COUNT(*) AS SalesOrders,
                             SUM(SubTotal) AS TotalRevenue,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   GROUP BY YEAR(OrderDate)
                   ORDER BY YEAR(OrderDate)
                   FOR      JSON PATH)) AS sales_by_year,
       /*
    Section 3: Sales performance by month

    Create the complete monthly time series from the available data,
    including the partial boundary months.
    */
       JSON_QUERY((SELECT   YEAR(OrderDate) AS SalesYear,
                            MONTH(OrderDate) AS SalesMonth,
                            COUNT(*) AS SalesOrders,
                             SUM(SubTotal) AS TotalRevenue,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   GROUP BY YEAR(OrderDate), MONTH(OrderDate)
                   ORDER BY YEAR(OrderDate), MONTH(OrderDate)
                   FOR      JSON PATH)) AS sales_by_month,
       /*
    Section 4: Sales by order channel

    Compare online and non-online orders across the full dataset.
    */
       JSON_QUERY((SELECT   OnlineOrderFlag,
                            COUNT(*) AS SalesOrders,
                            SUM(SubTotal) AS TotalRevenue,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   GROUP BY OnlineOrderFlag
                   ORDER BY OnlineOrderFlag
                   FOR      JSON PATH)) AS sales_by_channel,
       /*
    Section 5: Monthly sales by order channel

    Track online and non-online sales over time to show how changes
    in sales mix affect total revenue and average order value.
    */
       JSON_QUERY((SELECT   YEAR(OrderDate) AS SalesYear,
                            MONTH(OrderDate) AS SalesMonth,
                            OnlineOrderFlag,
                            COUNT(*) AS SalesOrders,
                            SUM(SubTotal) AS TotalRevenue,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   GROUP BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag
                   ORDER BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag
                   FOR      JSON PATH)) AS monthly_sales_by_channel,
       /*
    Section 6: Salesperson coverage by channel

    Determine how salesperson assignment relates to online
    and non-online orders.
    */
       JSON_QUERY((SELECT   OnlineOrderFlag,
                            COUNT(*) AS SalesOrders,
                            SUM(CASE WHEN SalesPersonID IS NOT NULL THEN 1 ELSE 0 END) AS OrdersWithSalesPerson,
                            SUM(CASE WHEN SalesPersonID IS NULL THEN 1 ELSE 0 END) AS OrdersWithoutSalesPerson,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   GROUP BY OnlineOrderFlag
                   ORDER BY OnlineOrderFlag
                   FOR      JSON PATH)) AS salesperson_coverage_by_channel,
       /*
    Section 7: Clean monthly analysis window

    Restrict comparable monthly analysis to the 36 complete months
    from June 2011 through May 2014.

    May 2011 and June 2014 are retained elsewhere in the full-data
    totals but excluded here because they are partial boundary months.
    */
       JSON_QUERY((SELECT   YEAR(OrderDate) AS SalesYear,
                            MONTH(OrderDate) AS SalesMonth,
                            COUNT(*) AS SalesOrders,
                             SUM(SubTotal) AS TotalRevenue,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   WHERE    OrderDate >= '2011-06-01'
                            AND OrderDate < '2014-06-01'
                   GROUP BY YEAR(OrderDate), MONTH(OrderDate)
                   ORDER BY YEAR(OrderDate), MONTH(OrderDate)
                   FOR      JSON PATH)) AS clean_monthly_sales,
       /*
    Section 8: Monthly channel mix

    Measure each channel's share of monthly order volume and revenue
    across the 36-month comparable analysis window.
    */
       JSON_QUERY((SELECT   SalesYear,
                            SalesMonth,
                            OnlineOrderFlag,
                            SalesOrders,
                            TotalRevenue,
                            AverageOrderValue,
                            CAST (100.0 * SalesOrders / NULLIF (SUM(SalesOrders) OVER (PARTITION BY SalesYear, SalesMonth), 0) AS DECIMAL (10, 2)) AS OrderSharePct,
                            CAST (100.0 * TotalRevenue / NULLIF (SUM(TotalRevenue) OVER (PARTITION BY SalesYear, SalesMonth), 0) AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     (SELECT   YEAR(OrderDate) AS SalesYear,
                                      MONTH(OrderDate) AS SalesMonth,
                                      OnlineOrderFlag,
                                      COUNT(*) AS SalesOrders,
                                      SUM(SubTotal) AS TotalRevenue,
                                      AVG(SubTotal) AS AverageOrderValue
                             FROM     Sales.SalesOrderHeader
                             WHERE    OrderDate >= '2011-06-01'
                                      AND OrderDate < '2014-06-01'
                             GROUP BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag) AS MonthlyChannel
                   ORDER BY SalesYear, SalesMonth, OnlineOrderFlag
                   FOR      JSON PATH)) AS monthly_channel_mix,
       /*
    Section 9: Year-over-year monthly performance by channel

    Compare each month with the same month one year earlier within
    the 36-month comparable analysis window.

    This preserves the distinction between online and non-online
    sales instead of allowing changes in channel mix to distort the
    year-over-year comparison.
    */
       JSON_QUERY((SELECT   CurrentPeriod.SalesYear,
                            CurrentPeriod.SalesMonth,
                            CurrentPeriod.OnlineOrderFlag,
                            CurrentPeriod.SalesOrders,
                            PriorPeriod.SalesOrders AS PriorYearSalesOrders,
                            CurrentPeriod.TotalRevenue,
                            PriorPeriod.TotalRevenue AS PriorYearRevenue,
                            CurrentPeriod.AverageOrderValue,
                            PriorPeriod.AverageOrderValue AS PriorYearAverageOrderValue,
                            CurrentPeriod.SalesOrders - PriorPeriod.SalesOrders AS SalesOrderChange,
                            CAST (100.0 * (CurrentPeriod.SalesOrders - PriorPeriod.SalesOrders) / NULLIF (PriorPeriod.SalesOrders, 0) AS DECIMAL (12, 2)) AS SalesOrderChangePct,
                            CurrentPeriod.TotalRevenue - PriorPeriod.TotalRevenue AS RevenueChange,
                            CAST (100.0 * (CurrentPeriod.TotalRevenue - PriorPeriod.TotalRevenue) / NULLIF (PriorPeriod.TotalRevenue, 0) AS DECIMAL (12, 2)) AS RevenueChangePct,
                            CurrentPeriod.AverageOrderValue - PriorPeriod.AverageOrderValue AS AverageOrderValueChange,
                            CAST (100.0 * (CurrentPeriod.AverageOrderValue - PriorPeriod.AverageOrderValue) / NULLIF (PriorPeriod.AverageOrderValue, 0) AS DECIMAL (12, 2)) AS AverageOrderValueChangePct
                   FROM     (SELECT   YEAR(OrderDate) AS SalesYear,
                                      MONTH(OrderDate) AS SalesMonth,
                                      OnlineOrderFlag,
                                      COUNT(*) AS SalesOrders,
                                      SUM(SubTotal) AS TotalRevenue,
                                      AVG(SubTotal) AS AverageOrderValue
                             FROM     Sales.SalesOrderHeader
                             WHERE    OrderDate >= '2011-06-01'
                                      AND OrderDate < '2014-06-01'
                             GROUP BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag) AS CurrentPeriod
                            LEFT OUTER JOIN
                            (SELECT   YEAR(OrderDate) AS SalesYear,
                                      MONTH(OrderDate) AS SalesMonth,
                                      OnlineOrderFlag,
                                      COUNT(*) AS SalesOrders,
                                      SUM(SubTotal) AS TotalRevenue,
                                      AVG(SubTotal) AS AverageOrderValue
                             FROM     Sales.SalesOrderHeader
                             WHERE    OrderDate >= '2011-06-01'
                                      AND OrderDate < '2014-06-01'
                             GROUP BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag) AS PriorPeriod
                            ON CurrentPeriod.SalesYear = PriorPeriod.SalesYear + 1
                               AND CurrentPeriod.SalesMonth = PriorPeriod.SalesMonth
                               AND CurrentPeriod.OnlineOrderFlag = PriorPeriod.OnlineOrderFlag
                   ORDER BY CurrentPeriod.SalesYear, CurrentPeriod.SalesMonth, CurrentPeriod.OnlineOrderFlag
                   FOR      JSON PATH)) AS yoy_monthly_by_channel
FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER;