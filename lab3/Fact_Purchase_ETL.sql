USE WWI_Lab3_DW;
GO

CREATE OR ALTER PROCEDURE Load_Fact_Purchase
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @count_before BIGINT, @count_after BIGINT;
    DECLARE @start_date DATETIME = GETUTCDATE();

    SET @count_before = (SELECT COUNT_BIG(*) FROM dbo.Fact_Purchase);
    
    DECLARE @log_ids TABLE (id BIGINT);
    
    INSERT INTO dbo.ETL_Process_Log(TableName, ETL_start, NumberOfRecordsBefore)
    OUTPUT INSERTED.Id INTO @log_ids
    VALUES(N'Fact_Purchase', @start_date, @count_before);

    DECLARE @LogId BIGINT = (SELECT TOP 1 Id FROM @log_ids);

    SELECT 
        dd.Skey AS Dim_Date_Skey,
        dsi.Skey AS Dim_StockItem_Skey,
        ds.Skey AS Dim_Supplier_Skey,
        pol.PurchaseOrderID AS PurchaseOrderId,
        pol.PurchaseOrderLineID AS PurchaseOrderLineId,
        pol.OrderedOuters,
        (pol.OrderedOuters* si.QuantityPerOuter) AS OrderedQuantity, 
        pol.ReceivedOuters,
        pt.PackageTypeName AS Package,
        po.IsOrderFinalized
    INTO #TempFactPurchase
    FROM WideWorldImporters.Purchasing.PurchaseOrders po
    JOIN WideWorldImporters.Purchasing.PurchaseOrderLines pol 
        ON po.PurchaseOrderID = pol.PurchaseOrderID
    JOIN WideWorldImporters.Warehouse.StockItems si 
        ON pol.StockItemID = si.StockItemID
    JOIN WideWorldImporters.Warehouse.PackageTypes pt 
        ON pol.PackageTypeID = pt.PackageTypeID
    LEFT JOIN dbo.Dim_Date dd 
        ON po.OrderDate = dd.FullDate
    LEFT JOIN dbo.Dim_StockItem dsi 
        ON pol.StockItemID = dsi.StockItemId
    LEFT JOIN dbo.Dim_Supplier ds 
        ON po.SupplierID = ds.SupplierId;

    INSERT INTO dbo.Fact_Purchase
    (
        Dim_Date_Skey,
        Dim_StockItem_Skey,
        Dim_Supplier_Skey,
        PurchaseOrderId,
        PurchaseOrderLineId,
        OrderedOuters,
        OrderedQuantity,
        ReceivedOuters,
        Package,
        IsOrderFinalized,
        ETL_LoadTime
    )
    SELECT 
        t.Dim_Date_Skey,
        t.Dim_StockItem_Skey,
        t.Dim_Supplier_Skey,
        t.PurchaseOrderId,
        t.PurchaseOrderLineId,
        t.OrderedOuters,
        t.OrderedQuantity,
        t.ReceivedOuters,
        t.Package,
        t.IsOrderFinalized,
        GETUTCDATE()
    FROM #TempFactPurchase t
    LEFT JOIN dbo.Fact_Purchase fp 
        ON t.PurchaseOrderId = fp.PurchaseOrderId
        AND t.PurchaseOrderLineId = fp.PurchaseOrderLineId
    WHERE fp.Skey IS NULL;

    SET @count_after = (SELECT COUNT_BIG(*) FROM dbo.Fact_Purchase);
    
    UPDATE dbo.ETL_Process_Log
    SET 
        CheckpointStatus = N'Completed',
        NumberOfRecordsAfter = @count_after,
        NumberOfRecordsModified = 0,
        ETL_end = GETUTCDATE(),
        LastModifiedDate = GETUTCDATE()
    WHERE Id = @LogId;

END;
GO


EXEC Load_Fact_Purchase;
SELECT TOP 10 * FROM dbo.Fact_Purchase;
SELECT * FROM dbo.ETL_Process_Log;