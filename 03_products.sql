/*
03_products.sql

Purpose:
Analyze product sales performance across the AdventureWorks sales data,
including product categories, subcategories, individual products, sales
volume, revenue concentration, catalog coverage, and changes in product
mix over time.

The results are returned as one structured JSON document.
*/
SET NOCOUNT ON;

SELECT /*
    Section 1: Overall product sales

    Establish the product-level baseline across all sales order detail
    records.
    */
       JSON_QUERY((SELECT COUNT(*) AS SalesOrderDetailRows,
                          COUNT(DISTINCT SalesOrderID) AS SalesOrders,
                          COUNT(DISTINCT ProductID) AS ProductsSold,
                          SUM(OrderQty) AS UnitsSold,
                          SUM(LineTotal) AS ProductRevenue
                   FROM   Sales.SalesOrderDetail
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS overall_product_sales,
       /*
    Section 2: Product category performance

    Compare product categories by order activity, units sold,
    products sold, and revenue.
    */
       JSON_QUERY((SELECT   pc.ProductCategoryID,
                            pc.Name AS CategoryName,
                            COUNT(DISTINCT sod.ProductID) AS ProductsSold,
                            COUNT(DISTINCT sod.SalesOrderID) AS SalesOrders,
                            SUM(sod.OrderQty) AS UnitsSold,
                            SUM(sod.LineTotal) AS ProductRevenue,
                            AVG(sod.LineTotal) AS AverageLineRevenue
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
                   GROUP BY pc.ProductCategoryID, pc.Name
                   ORDER BY SUM(sod.LineTotal) DESC
                   FOR      JSON PATH)) AS category_performance,
       /*
    Section 3: Product subcategory performance

    Provide a more detailed view of sales performance within
    each product category.
    */
       JSON_QUERY((SELECT   pc.Name AS CategoryName,
                            psc.ProductSubcategoryID,
                            psc.Name AS SubcategoryName,
                            COUNT(DISTINCT sod.ProductID) AS ProductsSold,
                            COUNT(DISTINCT sod.SalesOrderID) AS SalesOrders,
                            SUM(sod.OrderQty) AS UnitsSold,
                            SUM(sod.LineTotal) AS ProductRevenue,
                            AVG(sod.LineTotal) AS AverageLineRevenue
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
                   GROUP BY pc.Name, psc.ProductSubcategoryID, psc.Name
                   ORDER BY SUM(sod.LineTotal) DESC
                   FOR      JSON PATH)) AS subcategory_performance,
       /*
    Section 4: Top products by revenue

    Rank the twenty highest-revenue products and retain category
    and subcategory information for reporting and drill-down views.
    */
       JSON_QUERY((SELECT   TOP 20 p.ProductID,
                                   p.ProductNumber,
                                   p.Name AS ProductName,
                                   pc.Name AS CategoryName,
                                   psc.Name AS SubcategoryName,
                                   COUNT(DISTINCT sod.SalesOrderID) AS SalesOrders,
                                   SUM(sod.OrderQty) AS UnitsSold,
                                   SUM(sod.LineTotal) AS ProductRevenue,
                                   CAST (SUM(sod.LineTotal) / NULLIF (SUM(sod.OrderQty), 0) AS DECIMAL (18, 2)) AS RevenuePerUnit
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
                   FOR      JSON PATH)) AS top_products_by_revenue,
       /*
    Section 5: Top products by units sold

    Rank the twenty highest-volume products independently of
    revenue ranking.
    */
       JSON_QUERY((SELECT   TOP 20 p.ProductID,
                                   p.ProductNumber,
                                   p.Name AS ProductName,
                                   pc.Name AS CategoryName,
                                   psc.Name AS SubcategoryName,
                                   COUNT(DISTINCT sod.SalesOrderID) AS SalesOrders,
                                   SUM(sod.OrderQty) AS UnitsSold,
                                   SUM(sod.LineTotal) AS ProductRevenue,
                                   CAST (SUM(sod.LineTotal) / NULLIF (SUM(sod.OrderQty), 0) AS DECIMAL (18, 2)) AS RevenuePerUnit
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
                   ORDER BY SUM(sod.OrderQty) DESC, SUM(sod.LineTotal) DESC
                   FOR      JSON PATH)) AS top_products_by_units,
       /*
    Section 6: Product revenue concentration

    Measure how much total product revenue is generated by the
    highest-revenue products.
    */
       JSON_QUERY((SELECT COUNT(*) AS ProductsSold,
                          SUM(ProductRevenue) AS TotalProductRevenue,
                          SUM(CASE WHEN RevenueRank <= 10 THEN ProductRevenue ELSE 0 END) AS Top10ProductRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 10 THEN ProductRevenue ELSE 0 END) / NULLIF (SUM(ProductRevenue), 0) AS DECIMAL (10, 2)) AS Top10RevenueSharePct,
                          SUM(CASE WHEN RevenueRank <= 20 THEN ProductRevenue ELSE 0 END) AS Top20ProductRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 20 THEN ProductRevenue ELSE 0 END) / NULLIF (SUM(ProductRevenue), 0) AS DECIMAL (10, 2)) AS Top20RevenueSharePct,
                          SUM(CASE WHEN RevenueRank <= 50 THEN ProductRevenue ELSE 0 END) AS Top50ProductRevenue,
                          CAST (100.0 * SUM(CASE WHEN RevenueRank <= 50 THEN ProductRevenue ELSE 0 END) / NULLIF (SUM(ProductRevenue), 0) AS DECIMAL (10, 2)) AS Top50RevenueSharePct
                   FROM   (SELECT   ProductID,
                                    SUM(LineTotal) AS ProductRevenue,
                                    ROW_NUMBER() OVER (ORDER BY SUM(LineTotal) DESC) AS RevenueRank
                           FROM     Sales.SalesOrderDetail
                           GROUP BY ProductID) AS RankedProducts
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS revenue_concentration,
       /*
    Section 7: Product catalog coverage

    Compare the complete product catalog with products that actually
    appear in the sales data.
    */
       JSON_QUERY((SELECT COUNT(*) AS CatalogProducts,
                          SUM(CASE WHEN sold.ProductID IS NOT NULL THEN 1 ELSE 0 END) AS ProductsSold,
                          SUM(CASE WHEN sold.ProductID IS NULL THEN 1 ELSE 0 END) AS ProductsNotSold,
                          CAST (100.0 * SUM(CASE WHEN sold.ProductID IS NOT NULL THEN 1 ELSE 0 END) / NULLIF (COUNT(*), 0) AS DECIMAL (10, 2)) AS CatalogProductsSoldPct
                   FROM   Production.Product AS p
                          LEFT OUTER JOIN
                          (SELECT DISTINCT ProductID
                           FROM   Sales.SalesOrderDetail) AS sold
                          ON p.ProductID = sold.ProductID
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS product_catalog_coverage,
       /*
    Section 8: Monthly product category performance

    Track product-category revenue and unit volume across the clean
    36-month analysis period from June 2011 through May 2014.
    */
       JSON_QUERY((SELECT   YEAR(soh.OrderDate) AS SalesYear,
                            MONTH(soh.OrderDate) AS SalesMonth,
                            pc.Name AS CategoryName,
                            COUNT(DISTINCT soh.SalesOrderID) AS SalesOrders,
                            COUNT(DISTINCT sod.ProductID) AS ProductsSold,
                            SUM(sod.OrderQty) AS UnitsSold,
                            SUM(sod.LineTotal) AS ProductRevenue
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
                   WHERE    soh.OrderDate >= '2011-06-01'
                            AND soh.OrderDate < '2014-06-01'
                   GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), pc.Name
                   ORDER BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), pc.Name
                   FOR      JSON PATH)) AS monthly_category_performance,
       /*
    Section 9: Discount activity

    Measure how often discounts appear in product sales and estimate
    their effect on gross versus realized product revenue.
    */
       JSON_QUERY((SELECT   CASE WHEN UnitPriceDiscount > 0 THEN 'Discounted' ELSE 'No Discount' END AS DiscountStatus,
                            COUNT(*) AS SalesLines,
                            COUNT(DISTINCT SalesOrderID) AS SalesOrders,
                            SUM(OrderQty) AS UnitsSold,
                            SUM(UnitPrice * OrderQty) AS RevenueBeforeDiscount,
                            SUM(LineTotal) AS ProductRevenue,
                            SUM((UnitPrice * OrderQty) - LineTotal) AS DiscountValue
                   FROM     Sales.SalesOrderDetail
                   GROUP BY CASE WHEN UnitPriceDiscount > 0 THEN 'Discounted' ELSE 'No Discount' END
                   ORDER BY DiscountStatus
                   FOR      JSON PATH)) AS discount_activity
FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER;