-- CREATE DATABASE WWI_Lab3_DW;
-- GO

USE WWI_Lab3_DW;
GO

DROP TABLE IF EXISTS "Fact_Purchase";
DROP TABLE IF EXISTS "Dim_StockItem";
DROP TABLE IF EXISTS "Dim_Supplier";
DROP TABLE IF EXISTS "Dim_Date";
DROP TABLE IF EXISTS "ETL_Process_Log";
GO

CREATE TABLE "Fact_Purchase"(
    "Skey" INT NOT NULL IDENTITY(1, 1) PRIMARY KEY,
    "Dim_Date_Skey" INT NOT NULL,
    "Dim_StockItem_Skey" INT NOT NULL,
    "Dim_Supplier_Skey" INT NOT NULL,
    "PurchaseOrderId" INT NOT NULL,
    "PurchaseOrderLineId" BIGINT NOT NULL,
    "OrderedOuters" INT NOT NULL,
    "OrderedQuantity" INT NOT NULL,
    "ReceivedOuters" INT NOT NULL,
    "Package" NVARCHAR(50) NOT NULL,
    "IsOrderFinalized" BIT NOT NULL,
    "ETL_LoadTime" DATETIME NOT NULL
);
CREATE TABLE "Dim_Date"(
    "Skey" INT NOT NULL,
    "FullDate" DATETIME NOT NULL,
    "Day" NVARCHAR(10) NOT NULL,
    "DayNumber" INT NOT NULL,
    "Month" NVARCHAR(10) NOT NULL,
    "MonthNumber" INT NOT NULL,
    "Year" INT NOT NULL,
    "Quarter" INT NOT NULL,
    "ETL_LoadTime" DATETIME NOT NULL
);
ALTER TABLE
    "Dim_Date" ADD CONSTRAINT "dim_date_skey_primary" PRIMARY KEY("Skey");
CREATE TABLE "Dim_StockItem"(
    "Skey" INT NOT NULL IDENTITY(1, 1) PRIMARY KEY,
    "StockItemId" INT NOT NULL,
    "StockItemName" NVARCHAR(100) NOT NULL,
    "Color" NVARCHAR(20) NULL,
    "SellingPackage" NVARCHAR(50) NOT NULL,
    "BuyingPackage" NVARCHAR(50) NOT NULL,
    "Brand" NVARCHAR(50) NULL,
    "Size" NVARCHAR(20) NULL,
    "QuantityPerOuter" BIGINT NOT NULL,
    "IsChillerStock" BIT NOT NULL,
    "TaxRate" DECIMAL(18, 3) NOT NULL,
    "UnitPrice" DECIMAL(18, 3) NOT NULL,
    "ValidFrom" DATETIME NOT NULL,
    "ValidTo" DATETIME NOT NULL,
    "ETL_LoadTime" DATETIME NOT NULL
);
CREATE TABLE "Dim_Supplier"(
    "Skey" INT NOT NULL IDENTITY(1, 1) PRIMARY KEY,
    "SupplierId" INT NOT NULL,
    "SupplierName" NVARCHAR(100) NOT NULL,
    "Category" NVARCHAR(100) NOT NULL,
    "PrimaryContact" NVARCHAR(50) NOT NULL,
    "SupplierReference" NVARCHAR(20) NULL,
    "PaymentDays" INT NOT NULL,
    "PostalCode" NVARCHAR(10) NOT NULL,
    "ValidFrom" DATETIME NOT NULL,
    "ValidTo" DATETIME NOT NULL,
    "ETL_LoadTime" DATETIME NOT NULL
);
ALTER TABLE
    "Fact_Purchase" ADD CONSTRAINT "fact_purchase_dim_date_skey_foreign" FOREIGN KEY("Dim_Date_Skey") REFERENCES "Dim_Date"("Skey");
ALTER TABLE
    "Fact_Purchase" ADD CONSTRAINT "fact_purchase_dim_stockitem_skey_foreign" FOREIGN KEY("Dim_StockItem_Skey") REFERENCES "Dim_StockItem"("Skey");
ALTER TABLE
    "Fact_Purchase" ADD CONSTRAINT "fact_purchase_dim_supplier_skey_foreign" FOREIGN KEY("Dim_Supplier_Skey") REFERENCES "Dim_Supplier"("Skey");


    CREATE TABLE ETL_Process_Log
(
    Id int identity(1,1) primary key,
    TableName NVARCHAR(50),
    ETL_start datetime default GETUTCDATE(),
    ETL_end datetime,
    NumberOfRecordsBefore int,
    NumberOfRecordsAfter int, 
    NumberOfRecordsModified int,
    NumberOfRecordsAffected as NumberOfRecordsModified+NumberOfRecordsAfter-NumberOfRecordsBefore,
    CheckpointStatus NVARCHAR(50) default 'started',
    LastModifiedDate datetime default GETUTCDATE()
);