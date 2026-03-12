SELECT name FROM master.dbo.sysdatabases
IF DB_ID('Northwind') IS NOT NULL
BEGIN 
	SELECT 'database exists'
	USE Northwind
END
ELSE
BEGIN
	SELECT 'database does not exist'
END

-- Trigger

-- Viết trigger khi xóa một OrderId thì xóa luôn các thông tin của Order đó trong bảng OrderItem.
-- Nếu có Foreign Key Constraint xảy ra không cho xóa thì hãy xóa Foreign Key Constraint đó đi rồi thực thi.
GO
CREATE TRIGGER [Trigger_Delete_OrderID]
ON [OrderItem]
FOR DELETE
AS
BEGIN
	DELETE FROM OrderItem
    WHERE OrderId IN (SELECT OrderId FROM deleted)
END
GO

SELECT * FROM OrderItem WHERE OrderId = 3

ALTER TABLE OrderItem DROP CONSTRAINT FK_ORDERITE_REFERENCE_ORDER
ALTER TABLE OrderItem DROP CONSTRAINT FK_ORDERITE_REFERENCE_PRODUCT

DELETE FROM OrderItem WHERE OrderId = 3
SELECT * FROM OrderItem

-- Viết trigger khi xóa hóa đơn của khách hàng Id = 1 thì báo lỗi không cho xóa sau đó ROLL BACK lại.
-- Lưu ý: Đưa trigger này lên làm Trigger đầu tiên thực thi xóa dữ liệu trên bảng Order
GO
CREATE TRIGGER [Trigger_Delete_CustomerId_1]
ON [Customer]
FOR DELETE
AS
	DECLARE @DeleteCustomerID INT
	SELECT @DeleteCustomerID = Id FROM deleted

	IF(@DeleteCustomerID = 1)
	BEGIN 
		RAISERROR ('CustomerID = 1 khong the xoa duoc', 16, 1)
		ROLLBACK TRANSACTION
	END
GO

ALTER TABLE [Order] DROP CONSTRAINT FK_ORDER_REFERENCE_CUSTOMER

EXEC sp_settriggerorder @triggername = 'Trigger_Delete_CustomerId_1', @order = 'First', @stmttype = 'DELETE' 

DELETE FROM Customer WHERE Id = 1

-- Viết trigger không cho phép cập nhật Phone là NULL hay trong Phone có chữ cái ở bảng Supplier. Nếu có thì báo lỗi và ROLL BACK lại
GO
CREATE TRIGGER Trigger_Update_Supplier
ON Supplier
FOR UPDATE
AS
DECLARE @UpdatePhone nvarchar(30)
IF UPDATE(Phone)
BEGIN
	SELECT @UpdatePhone = Phone FROM inserted

	IF(@UpdatePhone IS NULL OR @UpdatePhone LIKE '%[a-zA-Z]%')
	BEGIN 
		RAISERROR ('Phone khong the la NULL hoac chua chu cai', 16, 1)
		ROLLBACK TRANSACTION
	END
END
GO

UPDATE Supplier SET Phone = '88899900g' WHERE Id = 1

UPDATE Supplier SET Phone = NULL WHERE Id = 1


-- Cursor
-- Viết một function với input vào Country và xuất ra danh sách các Id và Company Name ở thành phố đó theo dạng sau 
-- INPUT : ‘USA’
-- OUTPUT : Companies in USA are : New Orleans Cajun Delights(ID:2) ; Grandma Kelly's Homestead(ID:3) ...

GO
CREATE FUNCTION dbo.ufn_ListCompanyByCountry (@Country NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS
BEGIN
	DECLARE @CompanyList NVARCHAR(MAX) = 'Companies in ' + @Country + ' are : ';
	DECLARE @Id INT;
	DECLARE @CompanyName NVARCHAR(MAX);

	DECLARE CompanyCursor CURSOR READ_ONLY
	FOR 
	SELECT Id, CompanyName
	FROM Supplier
	WHERE LOWER(Country) = LTRIM(RTRIM(LOWER(@Country)))

	OPEN CompanyCursor

	FETCH NEXT FROM CompanyCursor INTO @Id, @CompanyName

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SET @CompanyList = @CompanyList + @CompanyName + ' (Id : ' + LTRIM(STR(@Id)) + '); '
		FETCH NEXT FROM CompanyCursor INTO @Id, @CompanyName
	END

	CLOSE CompanyCursor
	DEALLOCATE CompanyCursor

	RETURN @CompanyList
END
GO

SELECT dbo.ufn_ListCompanyByCountry('UK') AS [Company List]

-- TRANSACTION
-- Viết các dòng lệnh cập nhật Quantity của các sản phẩm trong bảng OrderItem mà có OrderID được đặt từ khách hàng USA. 
-- Quantity được cập nhật bằng cách input vào một @DFactor sau đó Quantity được tính theo công thức Quantity = Quantity / @DFactor. 
-- Ngoài ra còn xuất ra cho biết số lượng hóa đơn đã được cập nhật. (Sử dụng TRANSACTION để đảm bảo nếu có lỗi xảy ra thì ROLL BACK lại)

BEGIN TRY
	BEGIN TRANSACTION UpdateQuantityTrans
		SET NOCOUNT ON;

		DECLARE @NumOfUpdateRecords INT = 0;
		DECLARE @DFactor INT;
		SET @DFactor = 0;

		UPDATE OI SET Quantity = Quantity / @DFactor
		FROM OrderItem OI
		INNER JOIN [Order] O ON O.Id = OI.OrderId
		INNER JOIN Customer C ON C.Id = O.CustomerId
		WHERE C.Country	LIKE '%USA%'

		SET @NumOfUpdateRecords = @@ROWCOUNT
		PRINT 'Cap nhat thanh cong ' + LTRIM(STR(@NumOfUpdateRecords)) + ' hoa don trong bang OrderItem';

		COMMIT TRANSACTION UpdateQuantityTrans
END TRY
BEGIN CATCH
	ROLLBACK TRAN UpdateQuantityTrans
	PRINT 'Cap nhat that bai. Xem chi tiet :';
	PRINT ERROR_MESSAGE();
END CATCH

-- Temp Table
-- Viết TRANSACTION với Input là hai quốc gia. 
-- Sau đó xuất thông tin là quốc gia nào có số sản phẩm cung cấp (thông qua SupplierId) nhiều hơn. 
-- Cho biết luôn số lượng số sản phẩm cung cấp của mỗi quốc gia. Sử dụng cả hai dạng bảng tạm (# và @)
BEGIN TRY
BEGIN TRANSACTION CompareTwoCountriesTrans
	SET NOCOUNT ON;

	DECLARE @Country1 NVARCHAR(50)
	DECLARE @Country2 NVARCHAR(50)
	
	SET @Country1 = 'USA'
	SET @Country2 = 'UK'

	CREATE TABLE #ProductInfo1
	(
		ProductId INT,
		Country NVARCHAR(50),
	)

	DECLARE @ProductInfo2 TABLE
	(
		ProductId INT,
		Country NVARCHAR(50)
	)

	INSERT INTO #ProductInfo1
	SELECT P.Id, S.Country
	FROM Supplier S
	INNER JOIN Product P ON S.Id = P.SupplierId
	WHERE LOWER(S.Country) = LTRIM(LOWER(@Country1))

	INSERT INTO @ProductInfo2
	SELECT P.Id, S.Country
	FROM Supplier S
	INNER JOIN Product P ON S.Id = P.SupplierId
	WHERE LOWER(S.Country) = LTRIM(LOWER(@Country2))

	DECLARE @NumSupProduct1 INT
	SET @NumSupProduct1 = (SELECT COUNT(DISTINCT ProductId) FROM #ProductInfo1)

	DECLARE @NumSupProduct2 INT
	SET @NumSupProduct2 = (SELECT COUNT(DISTINCT ProductId) FROM @ProductInfo2)

	PRINT LTRIM(@Country1) + ' : ' + LTRIM(STR(@NumSupProduct1)) + ' san pham duoc cung cap' 
	PRINT LTRIM(@Country2) + ' : ' + LTRIM(STR(@NumSupProduct2)) + ' san pham duoc cung cap' 

	PRINT
	CASE
		WHEN @NumSupProduct1 = @NumSupProduct2
			THEN LTRIM(@Country1) + ' cung cap san pham bang voi ' + LTRIM(@Country2)
		WHEN @NumSupProduct1 > @NumSupProduct2
			THEN LTRIM(@Country1) + ' cung cap san pham nhieu hon ' + LTRIM(@Country2)
		ELSE LTRIM(@Country1) + ' cung cap san pham it hon ' + LTRIM(@Country2)
	END
	DROP TABLE #ProductInfo1

	COMMIT TRANSACTION CompareTwoCountriesTrans
END TRY
BEGIN CATCH
	ROLLBACK TRAN CompareTwoCountriesTrans
	PRINT 'Co loi xay ra. Xem chi tiet :';
	PRINT ERROR_MESSAGE();
END CATCH
