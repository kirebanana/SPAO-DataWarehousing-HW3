USE WWI_Lab3_DW;
GO

CREATE OR ALTER PROCEDURE Load_Dim_Supplier
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @count_before BIGINT, @count_after BIGINT, @count_modified BIGINT;
    DECLARE @start_date DATETIME = GETUTCDATE();

    SET @count_before = (SELECT COUNT_BIG(*) FROM dbo.Dim_Supplier);
    
    DECLARE @log_ids TABLE (id BIGINT);
    
    INSERT INTO dbo.ETL_Process_Log(TableName, ETL_start, NumberOfRecordsBefore)
    OUTPUT INSERTED.Id INTO @log_ids
    VALUES(N'Dim_Supplier', @start_date, @count_before);

    DECLARE @LogId BIGINT = (SELECT TOP 1 Id FROM @log_ids);
    -- coalition conflict
    SELECT
        s.SupplierID AS SupplierId,
        s.SupplierName COLLATE DATABASE_DEFAULT AS SupplierName,
        sc.SupplierCategoryName COLLATE DATABASE_DEFAULT AS Category,
        p.FullName COLLATE DATABASE_DEFAULT AS PrimaryContact,
        s.SupplierReference COLLATE DATABASE_DEFAULT AS SupplierReference,
        s.PaymentDays,
        s.DeliveryPostalCode COLLATE DATABASE_DEFAULT AS PostalCode,
        s.ValidFrom,
        s.ValidTo
    INTO #TempSupplier
    FROM WideWorldImporters.Purchasing.Suppliers AS s
    LEFT JOIN WideWorldImporters.Purchasing.SupplierCategories sc 
        ON s.SupplierCategoryID = sc.SupplierCategoryID
    LEFT JOIN WideWorldImporters.Application.People p 
        ON s.PrimaryContactPersonID = p.PersonID;

    INSERT INTO dbo.Dim_Supplier
    (
        SupplierId,
        SupplierName,
        Category,
        PrimaryContact,
        SupplierReference,
        PaymentDays,
        PostalCode,
        ValidFrom,
        ValidTo,
        ETL_LoadTime
    )
    SELECT
        t.SupplierId, 
        t.SupplierName, 
        t.Category, 
        t.PrimaryContact, 
        t.SupplierReference, 
        t.PaymentDays, 
        t.PostalCode, 
        t.ValidFrom, 
        t.ValidTo, 
        GETUTCDATE() AS ETL_LoadTime
    FROM #TempSupplier AS t
    LEFT JOIN dbo.Dim_Supplier AS ds ON t.SupplierId = ds.SupplierId
    WHERE ds.Skey IS NULL;

    UPDATE dbo.ETL_Process_Log
    SET CheckpointStatus = N'Insert new completed', LastModifiedDate = GETUTCDATE()
    WHERE Id = @LogID;

    DECLARE @updated_ids TABLE (Id BIGINT);

    UPDATE ds
    SET
        SupplierName = t.SupplierName,
        Category = t.Category,
        PrimaryContact = t.PrimaryContact,
        SupplierReference = t.SupplierReference,
        PaymentDays = t.PaymentDays,
        PostalCode = t.PostalCode,
        ValidFrom = t.ValidFrom,
        ValidTo = t.ValidTo,
        ETL_LoadTime = GETUTCDATE()
    OUTPUT INSERTED.Skey INTO @updated_ids
    FROM dbo.Dim_Supplier AS ds
    JOIN #TempSupplier AS t ON ds.SupplierId = t.SupplierId
    WHERE 
        ds.SupplierName <> t.SupplierName
        OR ds.Category <> t.Category
        OR ds.PrimaryContact <> t.PrimaryContact
        OR ISNULL(ds.SupplierReference, N'') <> ISNULL(t.SupplierReference, N'')
        OR ds.PaymentDays <> t.PaymentDays
        OR ds.PostalCode <> t.PostalCode;
    
    SET @count_modified = (SELECT COUNT(*) FROM @updated_ids);
    SET @count_after = (SELECT COUNT(*) FROM dbo.Dim_Supplier);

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

EXEC Load_Dim_Supplier;
SELECT TOP 10 * FROM dbo.Dim_Supplier;