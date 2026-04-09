USE WWI_Lab3_DW;
GO

CREATE OR ALTER PROCEDURE Load_Dim_StockItem
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @count_before BIGINT, @count_after BIGINT, @count_modified BIGINT;
    DECLARE @start_date DATETIME = GETUTCDATE();

    SET @count_before = (SELECT COUNT_BIG(*) FROM dbo.Dim_StockItem);
    
    DECLARE @log_ids TABLE (id BIGINT);
    
    INSERT INTO dbo.ETL_Process_Log(TableName, ETL_start, NumberOfRecordsBefore)
    OUTPUT INSERTED.Id INTO @log_ids
    VALUES(N'Dim_StockItem', @start_date, @count_before);

    DECLARE @LogId BIGINT = (SELECT TOP 1 Id FROM @log_ids);
    -- coalition conflict
    SELECT
        si.StockItemID AS StockItemId,
        si.StockItemName COLLATE DATABASE_DEFAULT AS StockItemName,
        c.ColorName COLLATE DATABASE_DEFAULT AS Color,
        pt_sell.PackageTypeName COLLATE DATABASE_DEFAULT AS SellingPackage,
        pt_buy.PackageTypeName COLLATE DATABASE_DEFAULT AS BuyingPackage,
        si.Brand COLLATE DATABASE_DEFAULT AS Brand,
        si.Size COLLATE DATABASE_DEFAULT AS Size,
        si.QuantityPerOuter,
        si.IsChillerStock,
        si.TaxRate,
        si.UnitPrice,
        si.ValidFrom,
        si.ValidTo
    INTO #TempStockItem
    FROM WideWorldImporters.Warehouse.StockItems AS si
    LEFT JOIN WideWorldImporters.Warehouse.Colors c ON si.ColorID = c.ColorID
    LEFT JOIN WideWorldImporters.Warehouse.PackageTypes pt_sell ON si.UnitPackageID = pt_sell.PackageTypeID
    LEFT JOIN WideWorldImporters.Warehouse.PackageTypes pt_buy ON si.OuterPackageID = pt_buy.PackageTypeID;

    INSERT INTO dbo.Dim_StockItem
    (
        StockItemId, StockItemName, Color, SellingPackage, BuyingPackage,
        Brand, Size, QuantityPerOuter, IsChillerStock, TaxRate, UnitPrice,
        ValidFrom, ValidTo, ETL_LoadTime
    )
    SELECT
        t.StockItemId, t.StockItemName, t.Color, t.SellingPackage, t.BuyingPackage,
        t.Brand, t.Size, t.QuantityPerOuter, t.IsChillerStock, t.TaxRate, t.UnitPrice,
        t.ValidFrom, t.ValidTo, GETUTCDATE()
    FROM #TempStockItem AS t
    LEFT JOIN dbo.Dim_StockItem AS dsi ON t.StockItemId = dsi.StockItemId
    WHERE dsi.Skey IS NULL;

    UPDATE dbo.ETL_Process_Log
    SET CheckpointStatus = N'Insert new completed', LastModifiedDate = GETUTCDATE()
    WHERE Id = @LogID;

    DECLARE @updated_ids TABLE (Id BIGINT);

    UPDATE dsi
    SET
        StockItemName = t.StockItemName,
        Color = t.Color,
        SellingPackage = t.SellingPackage,
        BuyingPackage = t.BuyingPackage,
        Brand = t.Brand,
        Size = t.Size,
        QuantityPerOuter = t.QuantityPerOuter,
        IsChillerStock = t.IsChillerStock,
        TaxRate = t.TaxRate,
        UnitPrice = t.UnitPrice,
        ValidFrom = t.ValidFrom,
        ValidTo = t.ValidTo,
        ETL_LoadTime = GETUTCDATE()
    OUTPUT INSERTED.Skey INTO @updated_ids
    FROM dbo.Dim_StockItem AS dsi
    JOIN #TempStockItem AS t ON dsi.StockItemId = t.StockItemId
    WHERE 
        dsi.StockItemName <> t.StockItemName
        OR ISNULL(dsi.Color, N'') <> ISNULL(t.Color, N'')
        OR dsi.SellingPackage <> t.SellingPackage
        OR dsi.BuyingPackage <> t.BuyingPackage
        OR ISNULL(dsi.Brand, N'') <> ISNULL(t.Brand, N'')
        OR ISNULL(dsi.Size, N'') <> ISNULL(t.Size, N'')
        OR dsi.QuantityPerOuter <> t.QuantityPerOuter
        OR dsi.IsChillerStock <> t.IsChillerStock
        OR dsi.TaxRate <> t.TaxRate
        OR dsi.UnitPrice <> t.UnitPrice;
    
    SET @count_modified = (SELECT COUNT(*) FROM @updated_ids);
    SET @count_after = (SELECT COUNT(*) FROM dbo.Dim_StockItem);

    UPDATE dbo.ETL_Process_Log
    SET 
        CheckpointStatus = N'Completed',
        ETL_end = GETUTCDATE(),
        NumberOfRecordsAfter = @count_after,
        NumberOfRecordsModified = @count_modified,
        LastModifiedDate = GETUTCDATE()
    WHERE Id = @LogId;

END;
GO

EXEC Load_Dim_StockItem;
SELECT TOP 10 * FROM dbo.Dim_StockItem;