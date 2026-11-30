/*
01_explore.sql

Purpose:
Explore the AdventureWorks2022 database structure and identify the
tables, fields, relationships, and data coverage needed for the analysis.

This file contains schema inspection, row counts, sample records,
and other checks used to understand the available data.

The results are returned as one structured JSON document.
*/
SET NOCOUNT ON;

SELECT /*
    Section 1: Preview sales orders

    Inspect sample records from the sales order header table.
    */
       JSON_QUERY((SELECT   TOP 10 *
                   FROM     Sales.SalesOrderHeader
                   ORDER BY SalesOrderID
                   FOR      JSON PATH)) AS sales_order_preview,
       /*
    Section 2: List database tables

    Identify all base tables available in the database.
    */
       JSON_QUERY((SELECT   TABLE_SCHEMA,
                            TABLE_NAME
                   FROM     INFORMATION_SCHEMA.TABLES
                   WHERE    TABLE_TYPE = 'BASE TABLE'
                   ORDER BY TABLE_SCHEMA, TABLE_NAME
                   FOR      JSON PATH)) AS database_tables,
       /*
    Section 3: Count sales orders

    Establish the total number of sales orders in the database.
    */
       JSON_QUERY((SELECT COUNT(*) AS SalesOrderCount
                   FROM   Sales.SalesOrderHeader
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS sales_order_count,
       /*
    Section 4: Inspect Sales schema columns

    List the columns and data types contained in the Sales schema.
    */
       JSON_QUERY((SELECT   TABLE_SCHEMA,
                            TABLE_NAME,
                            COLUMN_NAME,
                            DATA_TYPE
                   FROM     INFORMATION_SCHEMA.COLUMNS
                   WHERE    TABLE_SCHEMA = 'Sales'
                   ORDER BY TABLE_NAME, ORDINAL_POSITION
                   FOR      JSON PATH)) AS sales_schema_columns,
       /*
    Section 5: Inspect columns in the main analysis tables

    Focus on the Sales and Production tables expected to support
    the main analysis.
    */
       JSON_QUERY((SELECT   TABLE_SCHEMA,
                            TABLE_NAME,
                            COLUMN_NAME,
                            DATA_TYPE
                   FROM     INFORMATION_SCHEMA.COLUMNS
                   WHERE    (TABLE_SCHEMA = 'Sales'
                             AND TABLE_NAME IN ('SalesOrderHeader', 'SalesOrderDetail', 'Customer', 'SalesTerritory', 'SalesPerson'))
                            OR (TABLE_SCHEMA = 'Production'
                                AND TABLE_NAME IN ('Product', 'ProductSubcategory', 'ProductCategory'))
                   ORDER BY TABLE_SCHEMA, TABLE_NAME, ORDINAL_POSITION
                   FOR      JSON PATH)) AS main_analysis_columns,
       /*
    Section 6: Row counts for main analysis tables

    Measure the scale of the primary tables used in the analysis.
    */
       JSON_QUERY((SELECT   TableName,
                            TableRows
                   FROM     (SELECT 1 AS SortOrder,
                                    'SalesOrderHeader' AS TableName,
                                    COUNT(*) AS TableRows
                             FROM   Sales.SalesOrderHeader
                             UNION ALL
                             SELECT 2,
                                    'SalesOrderDetail',
                                    COUNT(*)
                             FROM   Sales.SalesOrderDetail
                             UNION ALL
                             SELECT 3,
                                    'Customer',
                                    COUNT(*)
                             FROM   Sales.Customer
                             UNION ALL
                             SELECT 4,
                                    'SalesTerritory',
                                    COUNT(*)
                             FROM   Sales.SalesTerritory
                             UNION ALL
                             SELECT 5,
                                    'SalesPerson',
                                    COUNT(*)
                             FROM   Sales.SalesPerson
                             UNION ALL
                             SELECT 6,
                                    'Product',
                                    COUNT(*)
                             FROM   Production.Product) AS RowCounts
                   ORDER BY SortOrder
                   FOR      JSON PATH)) AS main_table_row_counts,
       /*
    Section 7: Determine sales date coverage

    Identify the beginning and end of the available sales period.
    */
       JSON_QUERY((SELECT MIN(OrderDate) AS FirstOrderDate,
                          MAX(OrderDate) AS LastOrderDate,
                          COUNT(*) AS SalesOrders
                   FROM   Sales.SalesOrderHeader
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS sales_date_coverage,
       /*
    Section 8: Preview sales order detail

    Inspect sample line-item records used for product-level analysis.
    */
       JSON_QUERY((SELECT   TOP 10 *
                   FROM     Sales.SalesOrderDetail
                   ORDER BY SalesOrderID, SalesOrderDetailID
                   FOR      JSON PATH)) AS sales_order_detail_preview,
       /*
    Section 9: Inspect key relationships among analysis tables

    Identify foreign-key relationships connecting the primary
    Sales and Production tables.
    */
       JSON_QUERY((SELECT   OBJECT_SCHEMA_NAME(fk.parent_object_id) AS FromSchema,
                            OBJECT_NAME(fk.parent_object_id) AS FromTable,
                            COL_NAME(fkc.parent_object_id, fkc.parent_column_id) AS FromColumn,
                            OBJECT_SCHEMA_NAME(fk.referenced_object_id) AS ToSchema,
                            OBJECT_NAME(fk.referenced_object_id) AS ToTable,
                            COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id) AS ToColumn
                   FROM     sys.foreign_keys AS fk
                            INNER JOIN
                            sys.foreign_key_columns AS fkc
                            ON fk.object_id = fkc.constraint_object_id
                   WHERE    OBJECT_NAME(fk.parent_object_id) IN ('SalesOrderHeader', 'SalesOrderDetail', 'Customer', 'SalesTerritory', 'SalesPerson', 'Product', 'ProductSubcategory', 'ProductCategory')
                            OR OBJECT_NAME(fk.referenced_object_id) IN ('SalesOrderHeader', 'SalesOrderDetail', 'Customer', 'SalesTerritory', 'SalesPerson', 'Product', 'ProductSubcategory', 'ProductCategory')
                   ORDER BY FromSchema, FromTable, FromColumn
                   FOR      JSON PATH)) AS key_relationships,
       /*
    Section 10: Check key field coverage

    Measure missing values in the primary sales-order linking fields.
    */
       JSON_QUERY((SELECT COUNT(*) AS SalesOrders,
                          SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END) AS MissingCustomerID,
                          SUM(CASE WHEN TerritoryID IS NULL THEN 1 ELSE 0 END) AS MissingTerritoryID,
                          SUM(CASE WHEN SalesPersonID IS NULL THEN 1 ELSE 0 END) AS MissingSalesPersonID
                   FROM   Sales.SalesOrderHeader
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS key_field_coverage,
       /*
    Section 11: Check product links in sales order detail

    Confirm product coverage in the transaction-level sales data.
    */
       JSON_QUERY((SELECT COUNT(*) AS SalesOrderDetailRows,
                          SUM(CASE WHEN ProductID IS NULL THEN 1 ELSE 0 END) AS MissingProductID,
                          COUNT(DISTINCT ProductID) AS DistinctProductsSold
                   FROM   Sales.SalesOrderDetail
                   FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS product_link_coverage
FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER;