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

-- 1. Viết hàm truyền vào một CustomerId và xuất ra tổng giá tiền (Total Amount)của các hóa đơn từ khách hàng đó. 
-- Sau đó dùng hàm này xuất ra tổng giá tiền từ các hóa đơn của tất cả khách hàng
GO
CREATE FUNCTION TotalAmountByCustomerID(@CustomerID INT = 0)
RETURNS DECIMAL(10, 2)
AS
BEGIN
	DECLARE @TotalAmount DECIMAL(10, 2)

	SELECT @TotalAmount = SUM(TotalAmount)
	FROM [Order]
	WHERE CustomerId = @CustomerID

	RETURN @TotalAmount
END
GO

SELECT *, dbo.TotalAmountByCustomerID(Id) AS 'Total Amount By ID'
FROM Customer


-- 2. Viết hàm truyền vào hai số và xuất ra danh sách các sản phẩm có UnitPrice nằm trong khoảng hai số đó.
GO
CREATE FUNCTION ProductByPrice(@MinPrice DECIMAL(10, 2), @MaxPrice DECIMAL(10, 2))
RETURNS TABLE
AS
RETURN (
	SELECT Id, ProductName, UnitPrice, Package, IsDiscontinued
	FROM Product
	WHERE UnitPrice BETWEEN @MinPrice AND @MaxPrice
	)
GO
SELECT * FROM dbo.ProductByPrice(30, 50)


-- 3. Viết hàm truyền vào một danh sách các tháng 'June;July;August;September' và xuất ra thông tin của các hóa đơn có trong những tháng đó. 
-- Viết cả hai hàm dưới dạng inline và multi statement sau đó cho biết thời gian thực thi của mỗi hàm, so sánh và đánh giá

-- Inline statement
GO
CREATE FUNCTION OrderByMonth_Inline(@MonthList NVARCHAR(MAX))
RETURNS TABLE
AS
RETURN (
	SELECT *
	FROM [Order]
	WHERE CHARINDEX(LTRIM(RTRIM(LOWER(CONVERT(NVARCHAR(MAX), DATENAME(MONTH, OrderDate))))), LOWER(@MonthList)) > 0
)
GO
SET STATISTICS IO, TIME ON
SELECT * FROM OrderByMonth_Inline('June;July;August;September')
SET STATISTICS IO, TIME OFF
-- Multi statement
GO
CREATE FUNCTION OrderByMonth_Multi(@MonthList NVARCHAR(MAX))
RETURNS @ResultTable TABLE (
	Id INT,
	OrderDate DATE,
	OrderNumber INT,
	CustomerId INT,
	TotalAmount DECIMAL(10, 2)
)
AS
BEGIN
	INSERT INTO @ResultTable
	SELECT Id, OrderDate, OrderNumber, CustomerId, TotalAmount
	FROM [Order]
	WHERE CHARINDEX(LTRIM(RTRIM(LOWER(CONVERT(NVARCHAR(MAX), DATENAME(MONTH, OrderDate))))), LOWER(@MonthList)) > 0

	RETURN
END
GO
SET STATISTICS IO, TIME ON
SELECT * FROM OrderByMonth_Multi('June;July;August;September')
SET STATISTICS IO, TIME OFF


-- 4. Viết hàm kiểm tra mỗi hóa đơn không có quá 5 sản phẩm (kiểm tra trong bảng OrderItem). 
-- Nếu insert quá 5 sản phẩm cho một hóa đơn thì báo lỗi và không cho insert.
GO
CREATE FUNCTION ufn_CheckOrderByProduct(@OrderId INT)
RETURNS BIT
AS
BEGIN
	DECLARE @ItemCount INT;
	SELECT @ItemCount = COUNT(*)
	FROM [OrderItem]
	WHERE OrderId = @OrderId
	
	IF (@ItemCount <= 5)
		RETURN 1
	RETURN 0
END
GO

ALTER TABLE OrderItem
WITH NOCHECK ADD CONSTRAINT CheckOrderByProduct
CHECK (dbo.ufn_CheckOrderByProduct(OrderId) = 1)

SET IDENTITY_INSERT OrderItem ON
INSERT INTO OrderItem(Id, OrderId, ProductId, UnitPrice, Quantity) VALUES(2156, 830, 80, 24, 100)
SET IDENTITY_INSERT OrderItem OFF


DROP FUNCTION dbo.ufn_CheckOrderByProduct
ALTER TABLE OrderItem
DROP CONSTRAINT CheckOrderByProduct

SELECT OrderId, COUNT(ProductId) 
FROM OrderItem 
GROUP BY OrderId