/*
04_customers.sql

Purpose:
Analyze customer behavior across the AdventureWorks sales data,
including customer type, revenue contribution, order frequency,
repeat purchasing, customer concentration, territory performance,
and changes in new versus returning customer activity over time.

The results are returned as one structured JSON document.
*/
SET NOCOUNT ON;

SELECT /*
    Section 1: Overall customer activity

    Establish the customer-level baseline across the full
    available sales period.
    */
       JSON_QUERY((SELECT COUNT(*) AS CustomerRecords,
                          SUM(CASE WHEN c.PersonID IS NOT NULL THEN 1 ELSE 0 END) AS IndividualCustomers,
                          SUM(CASE WHEN c.StoreID IS NOT NULL THEN 1 ELSE 0 END) AS StoreCustomers,
                          (SELECT COUNT(DISTINCT CustomerID)
                           FROM   Sales.SalesOrderHeader) AS CustomersWithOrders,
                          (SELECT COUNT(*)
                           FROM   Sales.SalesOrderHeader) AS SalesOrders,
                          (SELECT SUM(SubTotal)
                           FROM   Sales.SalesOrderHeader) AS TotalRevenue
                   FROM   Sales.Customer AS c
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS overall_customer_activity,
       /*
    Section 2: Customer performance by type

    Compare individual and store customers by customer count,
    order activity, revenue, and average order value.
    */
       JSON_QUERY((SELECT   CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END AS CustomerType,
                            COUNT(DISTINCT c.CustomerID) AS Customers,
                            COUNT(DISTINCT CASE WHEN soh.SalesOrderID IS NOT NULL THEN c.CustomerID END) AS CustomersWithOrders,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue
                   FROM     Sales.Customer AS c
                            LEFT OUTER JOIN
                            Sales.SalesOrderHeader AS soh
                            ON c.CustomerID = soh.CustomerID
                   GROUP BY CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END
                   ORDER BY TotalRevenue DESC
                   FOR      JSON PATH)) AS customer_type_performance,
       /*
    Section 3: Top customers by revenue

    Rank the twenty customers generating the highest total revenue.
    Customer names are drawn from store or person records where
    available.
    */
       JSON_QUERY((SELECT   TOP 20 c.CustomerID,
                                   c.AccountNumber,
                                   CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END AS CustomerType,
                                   COALESCE (s.Name, CONCAT(p.FirstName, ' ', p.LastName), c.AccountNumber) AS CustomerName,
                                   st.Name AS TerritoryName,
                                   st.CountryRegionCode,
                                   st.[Group] AS TerritoryGroup,
                                   COUNT(soh.SalesOrderID) AS SalesOrders,
                                   SUM(soh.SubTotal) AS TotalRevenue,
                                   AVG(soh.SubTotal) AS AverageOrderValue,
                                   MIN(soh.OrderDate) AS FirstOrderDate,
                                   MAX(soh.OrderDate) AS LastOrderDate
                   FROM     Sales.Customer AS c
                            INNER JOIN
                            Sales.SalesOrderHeader AS soh
                            ON c.CustomerID = soh.CustomerID
                            LEFT OUTER JOIN
                            Person.Person AS p
                            ON c.PersonID = p.BusinessEntityID
                            LEFT OUTER JOIN
                            Sales.Store AS s
                            ON c.StoreID = s.BusinessEntityID
                            LEFT OUTER JOIN
                            Sales.SalesTerritory AS st
                            ON c.TerritoryID = st.TerritoryID
                   GROUP BY c.CustomerID, c.AccountNumber, c.StoreID, c.PersonID, s.Name, p.FirstName, p.LastName, st.Name, st.CountryRegionCode, st.[Group]
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS top_customers_by_revenue,
       /*
    Section 4: Top customers by order count

    Rank the twenty customers placing the greatest number of orders.
    This separates high-frequency customers from high-revenue customers.
    */
       JSON_QUERY((SELECT   TOP 20 c.CustomerID,
                                   c.AccountNumber,
                                   CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END AS CustomerType,
                                   COALESCE (s.Name, CONCAT(p.FirstName, ' ', p.LastName), c.AccountNumber) AS CustomerName,
                                   st.Name AS TerritoryName,
                                   COUNT(soh.SalesOrderID) AS SalesOrders,
                                   SUM(soh.SubTotal) AS TotalRevenue,
                                   AVG(soh.SubTotal) AS AverageOrderValue,
                                   MIN(soh.OrderDate) AS FirstOrderDate,
                                   MAX(soh.OrderDate) AS LastOrderDate
                   FROM     Sales.Customer AS c
                            INNER JOIN
                            Sales.SalesOrderHeader AS soh
                            ON c.CustomerID = soh.CustomerID
                            LEFT OUTER JOIN
                            Person.Person AS p
                            ON c.PersonID = p.BusinessEntityID
                            LEFT OUTER JOIN
                            Sales.Store AS s
                            ON c.StoreID = s.BusinessEntityID
                            LEFT OUTER JOIN
                            Sales.SalesTerritory AS st
                            ON c.TerritoryID = st.TerritoryID
                   GROUP BY c.CustomerID, c.AccountNumber, c.StoreID, c.PersonID, s.Name, p.FirstName, p.LastName, st.Name
                   ORDER BY COUNT(soh.SalesOrderID) DESC, SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS top_customers_by_orders,
       /*
    Section 5: Repeat purchasing

    Group customers according to the number of orders they placed
    across the full sales period.
    */
       JSON_QUERY((SELECT   CASE WHEN SalesOrders = 1 THEN '1 order' WHEN SalesOrders BETWEEN 2 AND 4 THEN '2-4 orders' WHEN SalesOrders BETWEEN 5 AND 9 THEN '5-9 orders' ELSE '10+ orders' END AS OrderFrequencyGroup,
                            COUNT(*) AS Customers,
                            SUM(SalesOrders) AS SalesOrders,
                            SUM(TotalRevenue) AS TotalRevenue,
                            AVG(CAST (SalesOrders AS DECIMAL (18, 2))) AS AverageOrdersPerCustomer,
                            AVG(TotalRevenue) AS AverageCustomerRevenue
                   FROM     (SELECT   CustomerID,
                                      COUNT(*) AS SalesOrders,
                                      SUM(SubTotal) AS TotalRevenue
                             FROM     Sales.SalesOrderHeader
                             GROUP BY CustomerID) AS CustomerOrders
                   GROUP BY CASE WHEN SalesOrders = 1 THEN '1 order' WHEN SalesOrders BETWEEN 2 AND 4 THEN '2-4 orders' WHEN SalesOrders BETWEEN 5 AND 9 THEN '5-9 orders' ELSE '10+ orders' END
                   ORDER BY MIN(SalesOrders)
                   FOR      JSON PATH)) AS repeat_purchasing,
       /*
    Section 6: Customer revenue concentration

    Measure how much total revenue is generated by the highest-value
    customers.
    */
       JSON_QUERY((SELECT COUNT(*) AS CustomersWithOrders,
                          SUM(CustomerRevenue) AS TotalRevenue,
                          SUM(CASE WHEN RevenueRank <= 10 THEN CustomerRevenue ELSE 0 END) AS Top10CustomerRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 10 THEN CustomerRevenue ELSE 0 END) / NULLIF (SUM(CustomerRevenue), 0) AS DECIMAL (10, 2)) AS Top10RevenueSharePct,
                          SUM(CASE WHEN RevenueRank <= 50 THEN CustomerRevenue ELSE 0 END) AS Top50CustomerRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 50 THEN CustomerRevenue ELSE 0 END) / NULLIF (SUM(CustomerRevenue), 0) AS DECIMAL (10, 2)) AS Top50RevenueSharePct,
                          SUM(CASE WHEN RevenueRank <= 100 THEN CustomerRevenue ELSE 0 END) AS Top100CustomerRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 100 THEN CustomerRevenue ELSE 0 END) / NULLIF (SUM(CustomerRevenue), 0) AS DECIMAL (10, 2)) AS Top100RevenueSharePct
                   FROM   (SELECT   CustomerID,
                                    SUM(SubTotal) AS CustomerRevenue,
                                    ROW_NUMBER() OVER (ORDER BY SUM(SubTotal) DESC) AS RevenueRank
                           FROM     Sales.SalesOrderHeader
                           GROUP BY CustomerID) AS RankedCustomers
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS customer_revenue_concentration,
       /*
    Section 7: Highest average order value customers

    Identify customers with high average order value while requiring
    at least five orders to reduce the influence of one-time purchases.
    */
       JSON_QUERY((SELECT   TOP 20 c.CustomerID,
                                   c.AccountNumber,
                                   CASE WHEN c.StoreID IS NOT NULL THEN 'Store' WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Other' END AS CustomerType,
                                   COALESCE (s.Name, CONCAT(p.FirstName, ' ', p.LastName), c.AccountNumber) AS CustomerName,
                                   st.Name AS TerritoryName,
                                   COUNT(soh.SalesOrderID) AS SalesOrders,
                                   SUM(soh.SubTotal) AS TotalRevenue,
                                   AVG(soh.SubTotal) AS AverageOrderValue
                   FROM     Sales.Customer AS c
                            INNER JOIN
                            Sales.SalesOrderHeader AS soh
                            ON c.CustomerID = soh.CustomerID
                            LEFT OUTER JOIN
                            Person.Person AS p
                            ON c.PersonID = p.BusinessEntityID
                            LEFT OUTER JOIN
                            Sales.Store AS s
                            ON c.StoreID = s.BusinessEntityID
                            LEFT OUTER JOIN
                            Sales.SalesTerritory AS st
                            ON c.TerritoryID = st.TerritoryID
                   GROUP BY c.CustomerID, c.AccountNumber, c.StoreID, c.PersonID, s.Name, p.FirstName, p.LastName, st.Name
                   HAVING   COUNT(soh.SalesOrderID) >= 5
                   ORDER BY AVG(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS highest_average_order_value_customers,
       /*
    Section 8: Customer performance by territory

    Compare customer activity, order volume, revenue, and average
    customer value across sales territories.
    */
       JSON_QUERY((SELECT   st.TerritoryID,
                            st.Name AS TerritoryName,
                            st.CountryRegionCode,
                            st.[Group] AS TerritoryGroup,
                            COUNT(DISTINCT c.CustomerID) AS CustomerRecords,
                            COUNT(DISTINCT CASE WHEN soh.SalesOrderID IS NOT NULL THEN c.CustomerID END) AS CustomersWithOrders,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue
                   FROM     Sales.Customer AS c
                            INNER JOIN
                            Sales.SalesTerritory AS st
                            ON c.TerritoryID = st.TerritoryID
                            LEFT OUTER JOIN
                            Sales.SalesOrderHeader AS soh
                            ON c.CustomerID = soh.CustomerID
                   GROUP BY st.TerritoryID, st.Name, st.CountryRegionCode, st.[Group]
                   ORDER BY SUM(soh.SubTotal) DESC
                   FOR      JSON PATH)) AS customer_performance_by_territory,
       /*
    Section 9: Monthly new versus returning customers

    Track customer acquisition and repeat activity across the clean
    36-month analysis period from June 2011 through May 2014.

    A customer is classified as new in the month containing their
    first recorded order. Customers ordering after their first-order
    month are classified as returning.
    */
       JSON_QUERY((SELECT   YEAR(soh.OrderDate) AS SalesYear,
                            MONTH(soh.OrderDate) AS SalesMonth,
                            COUNT(DISTINCT soh.CustomerID) AS ActiveCustomers,
                            COUNT(DISTINCT CASE WHEN YEAR(first_order.FirstOrderDate) = YEAR(soh.OrderDate)
                                                     AND MONTH(first_order.FirstOrderDate) = MONTH(soh.OrderDate) THEN soh.CustomerID END) AS NewCustomers,
                            COUNT(DISTINCT CASE WHEN first_order.FirstOrderDate < DATEFROMPARTS(YEAR(soh.OrderDate), MONTH(soh.OrderDate), 1) THEN soh.CustomerID END) AS ReturningCustomers,
                            COUNT(soh.SalesOrderID) AS SalesOrders,
                            SUM(soh.SubTotal) AS TotalRevenue,
                            AVG(soh.SubTotal) AS AverageOrderValue
                   FROM     Sales.SalesOrderHeader AS soh
                            INNER JOIN
                            (SELECT   CustomerID,
                                      MIN(OrderDate) AS FirstOrderDate
                             FROM     Sales.SalesOrderHeader
                             GROUP BY CustomerID) AS first_order
                            ON soh.CustomerID = first_order.CustomerID
                   WHERE    soh.OrderDate >= '2011-06-01'
                            AND soh.OrderDate < '2014-06-01'
                   GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate)
                   ORDER BY YEAR(soh.OrderDate), MONTH(soh.OrderDate)
                   FOR      JSON PATH)) AS monthly_new_vs_returning_customers
FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER;