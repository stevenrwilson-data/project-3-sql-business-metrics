/*
07_findings.sql

Purpose:
Produce a compact executive summary of the major findings across
AdventureWorks sales performance, products, customers, geography,
and salesperson activity.

This file is intended to provide the high-level KPI and summary data
used by the reporting interface.

The results are returned as one structured JSON document.
*/
SET NOCOUNT ON;

SELECT /*
    Section 1: Executive KPI summary

    Provide the primary company-wide measures for the complete
    available sales dataset.
    */
       JSON_QUERY((SELECT COUNT(*) AS SalesOrders,
                          COUNT(DISTINCT CustomerID) AS CustomersWithOrders,
                          SUM(SubTotal) AS ProductRevenue,
                          SUM(SubTotal) AS TotalRevenue,
                          AVG(SubTotal) AS AverageOrderValue,
                          MIN(OrderDate) AS FirstOrderDate,
                          MAX(OrderDate) AS LastOrderDate,
                          SUM(CASE WHEN OnlineOrderFlag = 1 THEN 1 ELSE 0 END) AS OnlineOrders,
                          SUM(CASE WHEN OnlineOrderFlag = 0 THEN 1 ELSE 0 END) AS NonOnlineOrders
                   FROM   Sales.SalesOrderHeader
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS executive_kpis,
       /*
    Section 2: Sales channel summary

    Show the major structural difference between online and
    sales-assisted sales.
    */
       JSON_QUERY((SELECT   CASE WHEN OnlineOrderFlag = 1 THEN 'Online' ELSE 'Sales-Assisted' END AS SalesChannel,
                            COUNT(*) AS SalesOrders,
                            CAST (100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL (10, 2)) AS OrderSharePct,
                            SUM(SubTotal) AS TotalRevenue,
                            CAST (100.0 * SUM(SubTotal) / SUM(SUM(SubTotal)) OVER () AS DECIMAL (10, 2)) AS RevenueSharePct,
                            AVG(SubTotal) AS AverageOrderValue,
                            SUM(CASE WHEN SalesPersonID IS NOT NULL THEN 1 ELSE 0 END) AS OrdersWithSalesPerson
                   FROM     Sales.SalesOrderHeader
                   GROUP BY OnlineOrderFlag
                   ORDER BY OnlineOrderFlag
                   FOR      JSON PATH)) AS sales_channel_summary,
       /*
    Section 3: Product category summary

    Rank major product categories by product revenue and show
    their contribution to total product sales.
    */
       JSON_QUERY((SELECT   pc.ProductCategoryID,
                            pc.Name AS CategoryName,
                            COUNT(DISTINCT sod.ProductID) AS ProductsSold,
                            SUM(sod.OrderQty) AS UnitsSold,
                            SUM(sod.LineTotal) AS ProductRevenue,
                            CAST (100.0 * SUM(sod.LineTotal) / SUM(SUM(sod.LineTotal)) OVER () AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     Sales.SalesOrderDetail AS sod
                            INNER JOIN
                            Production.Product AS p
                            ON sod.ProductID = p.ProductID
                            INNER JOIN
                            Production.ProductSubcategory AS psc
                            ON p.ProductSubcategoryID = psc.ProductSubcategoryID
                            INNER JOIN
                            Production.ProductCategory AS pc
                            ON psc.ProductCategoryID = pc.ProductCategoryID
                   GROUP BY pc.ProductCategoryID, pc.Name
                   ORDER BY SUM(sod.LineTotal) DESC
                   FOR      JSON PATH)) AS product_category_summary,
       /*
    Section 4: Top products

    Return the ten highest-revenue products for use in summary
    tables and dashboard rankings.
    */
       JSON_QUERY((SELECT   TOP 10 p.ProductID,
                                   p.ProductNumber,
                                   p.Name AS ProductName,
                                   pc.Name AS CategoryName,
                                   psc.Name AS SubcategoryName,
                                   SUM(sod.OrderQty) AS UnitsSold,
                                   SUM(sod.LineTotal) AS ProductRevenue,
                                   RANK() OVER (ORDER BY SUM(sod.LineTotal) DESC) AS RevenueRank
                   FROM     Sales.SalesOrderDetail AS sod
                            INNER JOIN
                            Production.Product AS p
                            ON sod.ProductID = p.ProductID
                            LEFT OUTER JOIN
                            Production.ProductSubcategory AS psc
                            ON p.ProductSubcategoryID = psc.ProductSubcategoryID
                            LEFT OUTER JOIN
                            Production.ProductCategory AS pc
                            ON psc.ProductCategoryID = pc.ProductCategoryID
                   GROUP BY p.ProductID, p.ProductNumber, p.Name, pc.Name, psc.Name
                   ORDER BY SUM(sod.LineTotal) DESC
                   FOR      JSON PATH)) AS top_products,
       /*
    Section 5: Customer summary

    Compare store and individual customers and show the major
    differences in revenue and purchasing behavior.
    */
       JSON_QUERY((SELECT   CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END AS CustomerType,
                            COUNT(DISTINCT c.CustomerID) AS Customers,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            CAST (100.0 * SUM(soh.SubTotal) / SUM(SUM(soh.SubTotal)) OVER () AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     Sales.Customer AS c
                            INNER JOIN
                            Sales.SalesOrderHeader AS soh
                            ON c.CustomerID = soh.CustomerID
                   GROUP BY CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS customer_summary,
       /*
    Section 6: Customer revenue concentration

    Measure how concentrated revenue is among the highest-value
    customers.
    */
       JSON_QUERY((SELECT COUNT(*) AS CustomersWithOrders,
                          SUM(CustomerRevenue) AS TotalRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 10 THEN CustomerRevenue ELSE 0 END) / SUM(CustomerRevenue) AS DECIMAL (10, 2)) AS Top10RevenueSharePct,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 50 THEN CustomerRevenue ELSE 0 END) / SUM(CustomerRevenue) AS DECIMAL (10, 2)) AS Top50RevenueSharePct,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 100 THEN CustomerRevenue ELSE 0 END) / SUM(CustomerRevenue) AS DECIMAL (10, 2)) AS Top100RevenueSharePct
                   FROM   (SELECT   CustomerID,
                                    SUM(SubTotal) AS CustomerRevenue,
                                    ROW_NUMBER() OVER (ORDER BY SUM(SubTotal) DESC) AS RevenueRank
                           FROM     Sales.SalesOrderHeader
                           GROUP BY CustomerID) AS RankedCustomers
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS customer_revenue_concentration,
       /*
    Section 7: Geographic summary

    Rank sales territories by revenue and show contribution
    to total company revenue.
    */
       JSON_QUERY((SELECT   st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            CAST (100.0 * SUM(soh.SubTotal) / SUM(SUM(soh.SubTotal)) OVER () AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group]
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS geographic_summary,
       /*
    Section 8: Salesperson summary

    Rank salespeople within the salesperson-associated sales channel.
    */
       JSON_QUERY((SELECT   soh.SalesPersonID,
                            CONCAT(p.FirstName, ' ', p.LastName) AS SalesPersonName,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            RANK() OVER (ORDER BY SUM(soh.SubTotal) DESC) AS RevenueRank
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Person.Person AS p
                            ON soh.SalesPersonID = p.BusinessEntityID
                   WHERE    soh.SalesPersonID IS NOT NULL
                   GROUP BY soh.SalesPersonID, p.FirstName, p.LastName
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS salesperson_summary,
       /*
    Section 9: Clean monthly trend

    Provide the 36 complete months from June 2011 through May 2014
    for use in the primary company performance chart.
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
                   FOR      JSON PATH)) AS clean_monthly_trend,
       /*
    Section 10: Monthly channel trend

    Provide the clean monthly online versus sales-assisted time series
    used to explain changes in total sales and average order value.
    */
       JSON_QUERY((SELECT   YEAR(OrderDate) AS SalesYear,
                            MONTH(OrderDate) AS SalesMonth,
                            CASE WHEN OnlineOrderFlag = 1 THEN 'Online' ELSE 'Sales-Assisted' END AS SalesChannel,
                            COUNT(*) AS SalesOrders,
                            SUM(SubTotal) AS TotalRevenue,
                            AVG(SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader
                   WHERE    OrderDate >= '2011-06-01'
                            AND OrderDate < '2014-06-01'
                   GROUP BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag
                   ORDER BY YEAR(OrderDate), MONTH(OrderDate), OnlineOrderFlag
                   FOR      JSON PATH)) AS monthly_channel_trend,
       /*
    Section 11: Data coverage notes

    Return key structural facts that affect interpretation of
    the reporting interface.
    */
       JSON_QUERY((SELECT (SELECT COUNT(*)
                           FROM   Production.Product) AS CatalogProducts,
                          (SELECT COUNT(DISTINCT ProductID)
                           FROM   Sales.SalesOrderDetail) AS ProductsSold,
                          (SELECT COUNT(*)
                           FROM   Sales.SalesPerson) AS Salespeople,
                          (SELECT COUNT(*)
                           FROM   Sales.SalesTerritory) AS SalesTerritories,
                          (SELECT COUNT(*)
                           FROM   Sales.SalesOrderHeader
                           WHERE  SalesPersonID IS NOT NULL) AS OrdersWithSalesPerson,
                          (SELECT COUNT(*)
                           FROM   Sales.SalesOrderHeader
                           WHERE  SalesPersonID IS NULL) AS OrdersWithoutSalesPerson,
                          '2011-06-01' AS ComparablePeriodStart,
                          '2014-05-31' AS ComparablePeriodEnd,
                          36 AS ComparableMonths
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS data_coverage_notes
FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER;