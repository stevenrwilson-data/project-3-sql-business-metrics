/*
08_validation_checks.sql

Purpose:
Validate three factual points used in the AdventureWorks write-up:

1. Count sellable finished goods in Production.Product.
2. Examine May–July 2013 product mix by sales channel to explain
   the July 2013 online-order step change.
3. Confirm June 2014 channel coverage and revenue collapse.

Output:
One structured JSON document intended to be saved as:

08_validation_checks.json

The script returns a single JSON result cell.
*/

SET NOCOUNT ON;

SELECT
    JSON_QUERY((
        SELECT
            COUNT(*) AS AllProducts,
            SUM(CASE WHEN FinishedGoodsFlag = 1 THEN 1 ELSE 0 END) AS SellableProducts,
            SUM(CASE WHEN FinishedGoodsFlag = 0 THEN 1 ELSE 0 END) AS NonSellableProducts
        FROM Production.Product
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    )) AS finished_goods_check,

    JSON_QUERY((
        SELECT
            YEAR(soh.OrderDate) AS SalesYear,
            MONTH(soh.OrderDate) AS SalesMonth,
            CASE
                WHEN soh.OnlineOrderFlag = 1 THEN 'Online'
                ELSE 'Sales-Assisted'
            END AS SalesChannel,
            pc.Name AS CategoryName,
            COUNT(DISTINCT soh.SalesOrderID) AS SalesOrders,
            SUM(sod.OrderQty) AS UnitsSold,
            SUM(sod.LineTotal) AS ProductRevenue
        FROM Sales.SalesOrderHeader AS soh
        JOIN Sales.SalesOrderDetail AS sod
            ON soh.SalesOrderID = sod.SalesOrderID
        JOIN Production.Product AS p
            ON sod.ProductID = p.ProductID
        LEFT JOIN Production.ProductSubcategory AS psc
            ON p.ProductSubcategoryID = psc.ProductSubcategoryID
        LEFT JOIN Production.ProductCategory AS pc
            ON psc.ProductCategoryID = pc.ProductCategoryID
        WHERE soh.OrderDate >= '2013-05-01'
          AND soh.OrderDate < '2013-08-01'
        GROUP BY
            YEAR(soh.OrderDate),
            MONTH(soh.OrderDate),
            soh.OnlineOrderFlag,
            pc.Name
        ORDER BY
            SalesYear,
            SalesMonth,
            SalesChannel,
            CategoryName
        FOR JSON PATH
    )) AS may_july_2013_channel_product_mix,

    JSON_QUERY((
        SELECT
            YEAR(OrderDate) AS SalesYear,
            MONTH(OrderDate) AS SalesMonth,
            CASE
                WHEN OnlineOrderFlag = 1 THEN 'Online'
                ELSE 'Sales-Assisted'
            END AS SalesChannel,
            COUNT(*) AS SalesOrders,
            SUM(SubTotal) AS ProductRevenue,
            AVG(SubTotal) AS AverageOrderValue
        FROM Sales.SalesOrderHeader
        WHERE OrderDate >= '2014-05-01'
          AND OrderDate < '2014-07-01'
        GROUP BY
            YEAR(OrderDate),
            MONTH(OrderDate),
            OnlineOrderFlag
        ORDER BY
            SalesYear,
            SalesMonth,
            SalesChannel
        FOR JSON PATH
    )) AS may_june_2014_channel_check

FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
