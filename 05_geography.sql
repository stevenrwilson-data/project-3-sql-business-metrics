/*
05_geography.sql

Purpose:
Analyze AdventureWorks sales performance geographically, including
sales territories, territory groups, country/region performance,
customer concentration, sales-channel mix, product-category mix,
and changes in geographic performance over time.

The results are returned as one structured JSON document.
*/
SET NOCOUNT ON;

SELECT /*
    Section 1: Overall geographic coverage

    Establish the geographic footprint represented in the sales data.
    */
       JSON_QUERY((SELECT COUNT(DISTINCT soh.TerritoryID) AS TerritoriesWithSales,
                          COUNT(DISTINCT st.CountryRegionCode) AS CountryRegionsWithSales,
                          COUNT(DISTINCT st.[Group]) AS TerritoryGroupsWithSales,
                          COUNT(*) AS SalesOrders,
                          SUM(soh.SubTotal) AS TotalRevenue,
                          AVG(soh.SubTotal) AS AverageOrderValue
                   FROM   Sales.SalesOrderHeader AS soh
                          INNER JOIN
                          Sales.SalesTerritory AS st
                          ON soh.TerritoryID = st.TerritoryID
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS overall_geographic_coverage,
       /*
    Section 2: Sales performance by territory

    Compare individual sales territories by order volume, revenue,
    average order value, customer count, and revenue per customer.
    */
       JSON_QUERY((SELECT   st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            CAST (SUM(soh.SubTotal) / NULLIF (COUNT(DISTINCT soh.CustomerID), 0) AS DECIMAL (18, 2)) AS RevenuePerCustomer,
                            CAST (100.0 * SUM(soh.SubTotal) / NULLIF (SUM(SUM(soh.SubTotal)) OVER (), 0) AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group]
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS territory_performance,
       /*
    Section 3: Sales performance by territory group

    Aggregate territories into the broader AdventureWorks
    geographic groups.
    */
       JSON_QUERY((SELECT   st.[Group] AS TerritoryGroup,
                            COUNT(DISTINCT st.TerritoryID) AS Territories,
                            COUNT(DISTINCT st.CountryRegionCode) AS CountryRegions,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            CAST (100.0 * SUM(soh.SubTotal) / NULLIF (SUM(SUM(soh.SubTotal)) OVER (), 0) AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.[Group]
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS territory_group_performance,
       /*
    Section 4: Sales performance by country/region

    Compare the country/region codes represented in the territory
    structure.
    */
       JSON_QUERY((SELECT   st.CountryRegionCode,
                            COUNT(DISTINCT st.TerritoryID) AS Territories,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            CAST (SUM(soh.SubTotal) / NULLIF (COUNT(DISTINCT soh.CustomerID), 0) AS DECIMAL (18, 2)) AS RevenuePerCustomer,
                            CAST (100.0 * SUM(soh.SubTotal) / NULLIF (SUM(SUM(soh.SubTotal)) OVER (), 0) AS DECIMAL (10, 2)) AS RevenueSharePct
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.CountryRegionCode
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS country_region_performance,
       /*
    Section 5: Territory performance by customer type

    Separate store and individual customer activity within each
    sales territory.
    */
       JSON_QUERY((SELECT   st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END AS CustomerType,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.Customer AS c
                            ON soh.CustomerID = c.CustomerID
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group], CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END
                   ORDER BY st.TerritoryID, CustomerType
                   FOR      JSON PATH)) AS territory_by_customer_type,
       /*
    Section 6: Territory performance by sales channel

    Compare online and non-online sales within each territory to show
    how geographic performance differs by sales channel.
    */
       JSON_QUERY((SELECT   st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            soh.OnlineOrderFlag,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue,
                            CAST (100.0 * COUNT(soh.SalesOrderID) / NULLIF (SUM(COUNT(soh.SalesOrderID)) OVER (PARTITION BY st.TerritoryID), 0) AS DECIMAL (10, 2)) AS TerritoryOrderSharePct,
                            CAST (100.0 * SUM(soh.SubTotal) / NULLIF (SUM(SUM(soh.SubTotal)) OVER (PARTITION BY st.TerritoryID), 0) AS DECIMAL (10, 2)) AS TerritoryRevenueSharePct
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group], soh.OnlineOrderFlag
                   ORDER BY st.TerritoryID, soh.OnlineOrderFlag
                   FOR      JSON PATH)) AS territory_by_channel,
       /*
    Section 7: Product category performance by territory

    Show how product-category revenue and unit volume differ across
    geographic markets.
    */
       JSON_QUERY((SELECT   st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            pc.ProductCategoryID,
                            pc.Name AS CategoryName,
                            COUNT(DISTINCT soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT sod.ProductID) AS ProductsSold,
                            SUM(sod.OrderQty) AS UnitsSold,
                            SUM(sod.LineTotal) AS ProductRevenue,
                            CAST (100.0 * SUM(sod.LineTotal) / NULLIF (SUM(SUM(sod.LineTotal)) OVER (PARTITION BY st.TerritoryID), 0) AS DECIMAL (10, 2)) AS TerritoryCategoryRevenueSharePct
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesOrderDetail AS sod
                            ON soh.SalesOrderID = sod.SalesOrderID
                            INNER JOIN
                            Production.Product AS p
                            ON sod.ProductID = p.ProductID
                            LEFT OUTER JOIN
                            Production.ProductSubcategory AS psc
                            ON p.ProductSubcategoryID = psc.ProductSubcategoryID
                            LEFT OUTER JOIN
                            Production.ProductCategory AS pc
                            ON psc.ProductCategoryID = pc.ProductCategoryID
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   GROUP BY st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group], pc.ProductCategoryID, pc.Name
                   ORDER BY st.TerritoryID, SUM(sod.LineTotal) DESC
                   FOR      JSON PATH)) AS territory_product_mix,
       /*
    Section 8: Monthly territory performance

    Track territory-level performance through the clean 36-month
    analysis period from June 2011 through May 2014.
    */
       JSON_QUERY((SELECT   YEAR(soh.OrderDate) AS SalesYear,
                            MONTH(soh.OrderDate) AS SalesMonth,
                            st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT soh.CustomerID) AS Customers,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON soh.TerritoryID = st.TerritoryID
                   WHERE    soh.OrderDate >= '2011-06-01'
                            AND soh.OrderDate < '2014-06-01'
                   GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group]
                   ORDER BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), st.TerritoryID
                   FOR      JSON PATH)) AS monthly_territory_performance,
       /*
    Section 9: Territory revenue growth

    Compare each territory's monthly revenue with the same month one
    year earlier within the clean analysis window.
    */
       JSON_QUERY((SELECT   CurrentPeriod.SalesYear,
                            CurrentPeriod.SalesMonth,
                            CurrentPeriod.TerritoryID,
                            CurrentPeriod.TerritoryName,
                            CurrentPeriod.CountryRegionCode,
                            CurrentPeriod.TerritoryGroup,
                            CurrentPeriod.SalesOrders,
                            PriorPeriod.SalesOrders AS PriorYearSalesOrders,
                            CurrentPeriod.TotalRevenue,
                            PriorPeriod.TotalRevenue AS PriorYearRevenue,
                            CurrentPeriod.TotalRevenue - PriorPeriod.TotalRevenue AS RevenueChange,
                            CAST (100.0 * (CurrentPeriod.TotalRevenue - PriorPeriod.TotalRevenue) / NULLIF (PriorPeriod.TotalRevenue, 0) AS DECIMAL (12, 2)) AS RevenueChangePct
                   FROM     (SELECT   YEAR(soh.OrderDate) AS SalesYear,
                                      MONTH(soh.OrderDate) AS SalesMonth,
                                      st.TerritoryID,
                                      st.Name AS TerritoryName,
                                      st.CountryRegionCode,
                                      st.[Group] AS TerritoryGroup,
                                      COUNT(soh.SalesOrderID) AS SalesOrders,
                                      SUM(soh.SubTotal) AS TotalRevenue
                             FROM     Sales.SalesOrderHeader AS soh
                                      INNER JOIN
                                      Sales.SalesTerritory AS st
                                      ON soh.TerritoryID = st.TerritoryID
                             WHERE    soh.OrderDate >= '2011-06-01'
                                      AND soh.OrderDate < '2014-06-01'
                             GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group]) AS CurrentPeriod
                            LEFT OUTER JOIN
                            (SELECT   YEAR(soh.OrderDate) AS SalesYear,
                                      MONTH(soh.OrderDate) AS SalesMonth,
                                      st.TerritoryID,
                                      COUNT(soh.SalesOrderID) AS SalesOrders,
                                      SUM(soh.SubTotal) AS TotalRevenue
                             FROM     Sales.SalesOrderHeader AS soh
                                      INNER JOIN
                                      Sales.SalesTerritory AS st
                                      ON soh.TerritoryID = st.TerritoryID
                             WHERE    soh.OrderDate >= '2011-06-01'
                                      AND soh.OrderDate < '2014-06-01'
                             GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), st.TerritoryID) AS PriorPeriod
                            ON CurrentPeriod.SalesYear = PriorPeriod.SalesYear + 1
                               AND CurrentPeriod.SalesMonth = PriorPeriod.SalesMonth
                               AND CurrentPeriod.TerritoryID = PriorPeriod.TerritoryID
                   ORDER BY CurrentPeriod.SalesYear, CurrentPeriod.SalesMonth, CurrentPeriod.TerritoryID
                   FOR      JSON PATH)) AS territory_yoy_growth
FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER;