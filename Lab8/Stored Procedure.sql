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


-- 1. Viết một stored procedure với Input là một mã khách hàng CustomerId 
-- và Output là một hóa đơn OrderId của khách hàng đó có Total Amount là nhỏ nhất 
-- và một hóa đơn OrderId của khách hàng đó có Total Amount là lớn nhất

GO
CREATE PROCEDURE usp_GetOrderId_CustumerId_HighTotalAmount
	@CustomerId INT,
	@OrderId INT OUTPUT,
	@TotalAmount DECIMAL(12, 2) OUTPUT
AS
BEGIN
	WITH CustomerInfo(OrderId, TotalAmount, RowNum)
	AS
	(
		SELECT Id, TotalAmount, ROW_NUMBER() OVER (ORDER BY TotalAmount DESC) AS RowNum
		FROM [Order]
		WHERE CustomerId = @CustomerId
	)
	SELECT @OrderId = OrderId, @TotalAmount = TotalAmount
	FROM CustomerInfo
	WHERE RowNum = 1
END
GO
DECLARE @CustomerId INT
DECLARE @OrderID INT
DECLARE @TotalAmount DECIMAL(12, 2)
SET @CustomerId = 85
EXEC usp_GetOrderId_CustumerId_HighTotalAmount @CustomerId, @OrderId OUTPUT, @TotalAmount OUTPUT
SELECT @CustomerId AS CustomerId, @OrderId AS OrderId, @TotalAmount AS TotalAmount


-- 2. Viết một stored procedure để thêm vào một Customer với Input là FirstName, LastName, City, Country, và Phone. 
-- Lưu ý nếu các input mà rỗng hoặc Input đó đã có trong bảng thì báo lỗi tương ứng và ROLL BACK lại
GO
CREATE PROCEDURE usp_InsertNewCustomer
	@FirstName NVARCHAR(40),
	@LastName NVARCHAR(40),
	@City NVARCHAR(40),
	@Country NVARCHAR(40),
	@Phone NVARCHAR(20)
AS
BEGIN
	IF(@FirstName IS NULL OR @LastName IS NULL OR @City IS NULL OR @Country IS NULL OR @Phone IS NULL)
	BEGIN
		PRINT N'Các thông tin của Customer không được rỗng'
		RETURN -1
	END

	IF (EXISTS(SELECT * FROM Customer WHERE LOWER(FirstName) = LOWER(LTRIM(@FirstName)) AND LOWER(LastName) = LOWER(LTRIM(@LastName)) 
											OR LOWER(Phone) = LOWER(LTRIM(@Phone))))
	BEGIN
		PRINT N'Thông tin của Customer ' + LTRIM(@FirstName) + ' ' + LTRIM(@LastName) + N' đã tồn tại'
		RETURN -1
	END

	BEGIN TRY
		BEGIN TRANSACTION
			INSERT INTO [dbo].[Customer]([FirstName], [LastName], [City], [Country], [Phone])
			VALUES (@FirstName, @LastName, @City, @Country, @Phone)

		COMMIT TRANSACTION
	END TRY

	BEGIN CATCH
		IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
		DECLARE @ERR NVARCHAR(MAX)
		SET @ERR = ERROR_MESSAGE()
		PRINT N'Có lỗi sau trong quá trình thêm vào bảng Customer :'
		RAISERROR(@ERR, 16, 1)
		RETURN -1
	END CATCH
END
GO

DECLARE @StateInsert INT
EXEC @StateInsert = usp_InsertNewCustomer 'Maria', 'Anders', 'New City', 'New Country', '030-0074321'
PRINT @StateInsert


-- 3. Viết Store Procedure cập nhật lại UnitPrice của sản phẩm trong bảng OrderItem.
-- Khi cập nhật lại UnitPrice này thì cũng phải cập nhật lại Total Amount trong bảng Order tương ứng với Total Amount = SUM (UnitPrice *Quantity)
SELECT * FROM OrderItem WHERE ProductId = 11
SELECT * FROM [OrderItem] OI
JOIN [Order] O ON O.Id = OI.OrderId
WHERE OI.ProductId = 11
GO
CREATE PROCEDURE usp_UpdateUnitPrice_TotalAmount
	@ProductId INT,
	@UnitPrice DECIMAL(12, 2)
AS
BEGIN
	SET NOCOUNT ON

	UPDATE OI SET UnitPrice = @UnitPrice
	FROM OrderItem OI
	WHERE ProductId = @ProductId;
	
	WITH Update_TotalAmount(OrderId, NewTotalAmount)
	AS (
		SELECT OrderId, SUM(OI.UnitPrice * OI.Quantity) AS NewTotalAmount
		FROM OrderItem OI
		GROUP BY OrderId
	)
	UPDATE O SET O.TotalAmount = UT.NewTotalAmount
	FROM Update_TotalAmount UT
	INNER JOIN [Order] O
	ON UT.OrderId = O.Id
END
GO
DECLARE @ProductId INT
DECLARE @UnitPrice DECIMAL(12, 2)
SET @ProductId = 11
SET @UnitPrice = 15
EXEC usp_UpdateUnitPrice_TotalAmount @ProductId, @UnitPrice

