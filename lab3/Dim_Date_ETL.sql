USE WWI_Lab3_DW;
GO

CREATE OR ALTER PROCEDURE Load_Dim_Date
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @count_before BIGINT, @count_after BIGINT;
	DECLARE @start_date DATETIME = GETUTCDATE();

	SET @count_before = (SELECT COUNT_BIG(*) FROM dbo.Dim_Date);
	
	DECLARE @log_ids TABLE (id BIGINT);

	INSERT INTO dbo.ETL_Process_Log(TableName, ETL_start, NumberOfRecordsBefore)
	OUTPUT INSERTED.Id INTO @log_ids
	VALUES(N'Dim_Date', @start_date, @count_before);

	DECLARE @LogId BIGINT = (SELECT TOP 1 Id FROM @log_ids);
	
	DECLARE @StartDate DATETIME;
	DECLARE @EndDate DATETIME;

	WITH AllDatesCTE as (
		SELECT temp.AllDates
		FROM
		(
			SELECT OrderDate as AllDates FROM WideWorldImporters.Purchasing.PurchaseOrders
			UNION
			SELECT ExpectedDeliveryDate as AllDates FROM WideWorldImporters.Purchasing.PurchaseOrders
		 ) as temp
		WHERE temp.AllDates IS NOT NULL
	)

	SELECT 
		@StartDate = MIN(AllDates),
		@EndDate = MAX(AllDates)
	FROM AllDatesCTE;

	DECLARE @CurrentDate DATETIME = @StartDate;

	WHILE @CurrentDate <= @EndDate
	BEGIN
		IF NOT EXISTS (
				SELECT 1 
				FROM dbo.Dim_Date 
				WHERE Skey = CAST(CONVERT(VARCHAR(8), @CurrentDate, 112) AS INT)
			)
		INSERT INTO dbo.Dim_Date (
			Skey, 
			FullDate, 
			Day,
			DayNumber,
			Month,
			MonthNumber,
			Year,
			Quarter,
			ETL_LoadTime
		)
		VALUES (
			CAST(CONVERT(VARCHAR(8), @CurrentDate, 112) AS INT),
			@CurrentDate,
			DATENAME(WEEKDAY, @CurrentDate),
			DATEPART(DAY, @CurrentDate),
			DATENAME(MONTH, @CurrentDate),
			DATEPART(MONTH, @CurrentDate),
			DATEPART(YEAR, @CurrentDate),
			DATEPART(QUARTER, @CurrentDate),
			GETUTCDATE()
		);

		SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
	END;

	SET @count_after = (SELECT COUNT_BIG(*) FROM dbo.Dim_Date);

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

EXEC Load_Dim_Date;
GO 

SELECT TOP 100 * FROM dbo.Dim_Date ORDER BY Skey;
