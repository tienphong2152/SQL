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

-- 1.Tạo các view sau :
-- uvw_DetailProductInOrder với các cột sau :
-- OrderId, OrderNumber, OrderDate, ProductId, ProductInfo ( = ProductName + Package. Ví dụ: Chai 10 boxes x 20 bags), UnitPrice và Quantity
GO
CREATE VIEW uvw_DetailProductInOrder
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate, OI.ProductId, 
			P.ProductName + SPACE(1) + P.Package AS [ProductInfo], OI.UnitPrice, OI.Quantity
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	INNER JOIN [Product] P ON OI.ProductId = P.Id
GO
SELECT * FROM uvw_DetailProductInOrder

-- uvw_AllProductInOrder với các cột sau 
-- OrderId, OrderNumber, OrderDate, ProductList (ví dụ “11,42,72” với OrderId 1), 
-- và TotalAmount ( = SUM(UnitPrice * Quantity)) theo mỗi OrderId  (Gợi ý dùng FOR XML PATH để tạo cột ProductList)
GO
CREATE VIEW uvw_AllProductInOrder
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate,
			(STUFF((SELECT ', ' + CAST(P.Id AS VARCHAR(10))
				FROM Product P
				INNER JOIN OrderItem OI ON P.Id = OI.ProductId
				WHERE O.Id = OI.OrderId
				FOR XML PATH('')), 1, 2,'')) AS [ProductList],
			SUM(OI.UnitPrice * OI.Quantity) AS [TotalAmount]
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	GROUP BY O.Id, O.OrderNumber, O.OrderDate
GO
SELECT * FROM uvw_AllProductInOrder

-- 2. Dùng view “uvw_DetailProductInOrder“ truy vấn những thông tin có OrderDate trong tháng 7
SELECT *
FROM uvw_DetailProductInOrder
WHERE MONTH(OrderDate) = 7

-- 3. Dùng view “uvw_AllProductInOrder” truy vấn những hóa đơn Order có ít nhất 3 product trở lên
SELECT *, LEN(ProductList) - LEN(REPLACE(ProductList, ',', '')) + 1 AS [ProductAmount]
FROM uvw_AllProductInOrder
WHERE LEN(ProductList) - LEN(REPLACE(ProductList, ',', '')) + 1 >= 3

-- 4. Hai view trên đã readonly chưa ? Có những cách nào làm hai view trên thành readonly ?
-- Cách 1 : TRIGGER
-- VIEW 1
GO
CREATE VIEW uvw_DetailProductInOrder_A
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate, OI.ProductId, 
			P.ProductName + SPACE(1) + P.Package AS [ProductInfo], OI.UnitPrice, OI.Quantity
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	INNER JOIN [Product] P ON OI.ProductId = P.Id
GO
GO
CREATE TRIGGER uvw_DetailProductInOrder_A_Trigger
ON uvw_DetailProductInOrder_A
INSTEAD OF INSERT, UPDATE, DELETE
AS
BEGIN
	RAISERROR('You are not allowed to insert, update, or delete through this view', 16, 1)
END
GO
UPDATE uvw_DetailProductInOrder_A SET Quantity = 0
WHERE MONTH(OrderDate) = 5

-- VIEW 2
GO
CREATE VIEW uvw_AllProductInOrder_A
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate,
			(STUFF((SELECT ', ' + CAST(P.Id AS VARCHAR(10))
				FROM Product P
				INNER JOIN OrderItem OI ON P.Id = OI.ProductId
				WHERE O.Id = OI.OrderId
				FOR XML PATH('')), 1, 2,'')) AS [ProductList],
			SUM(OI.UnitPrice * OI.Quantity) AS [TotalAmount]
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	GROUP BY O.Id, O.OrderNumber, O.OrderDate
GO
GO
CREATE TRIGGER uvw_AllProductInOrder_A_Trigger
ON uvw_AllProductInOrder_A
INSTEAD OF INSERT, UPDATE, DELETE
AS
BEGIN
	RAISERROR('You are not allowed to insert, update, or delete through this view', 16, 1)
END
GO
UPDATE uvw_AllProductInOrder_A SET TotalAmount = 0
WHERE MONTH(OrderDate) = 5

-- Cách 2 : UNION SELECT NULL,NULL,NULL,NULL,NULL,NULL,NULL WHERE 1 = 0
-- VIEW 1
GO
CREATE VIEW uvw_DetailProductInOrder_B
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate, OI.ProductId, 
			P.ProductName + SPACE(1) + P.Package AS [ProductInfo], OI.UnitPrice, OI.Quantity
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	INNER JOIN [Product] P ON OI.ProductId = P.Id
	UNION
	SELECT NULL,NULL,NULL,NULL,NULL,NULL,NULL WHERE 1 = 0
GO

UPDATE uvw_DetailProductInOrder_B SET Quantity = 0
WHERE MONTH(OrderDate) = 5

-- VIEW 2
GO
CREATE VIEW uvw_AllProductInOrder_B
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate,
			(STUFF((SELECT ', ' + CAST(P.Id AS VARCHAR(10))
				FROM Product P
				INNER JOIN OrderItem OI ON P.Id = OI.ProductId
				WHERE O.Id = OI.OrderId
				FOR XML PATH('')), 1, 2,'')) AS [ProductList],
			SUM(OI.UnitPrice * OI.Quantity) AS [TotalAmount]
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	GROUP BY O.Id, O.OrderNumber, O.OrderDate
	UNION
	SELECT NULL,NULL,NULL,NULL,NULL WHERE 1 = 0
GO
UPDATE uvw_AllProductInOrder_B SET TotalAmount = 0
WHERE MONTH(OrderDate) = 5

-- Cách 3 : WITH CHECK OPTION
-- VIEW 1
GO
CREATE VIEW uvw_DetailProductInOrder_C
AS
	SELECT	O.Id, O.OrderNumber, O.OrderDate, OI.ProductId, 
			P.ProductName + SPACE(1) + P.Package AS [ProductInfo], OI.UnitPrice, OI.Quantity
	FROM [Order] O
	INNER JOIN [OrderItem] OI ON O.Id = OI.OrderId
	INNER JOIN [Product] P ON P.Id = OI.ProductId
	WHERE OI.Quantity <> 0 OR MONTH(O.OrderDate) <> 6
	WITH CHECK OPTION
GO
UPDATE uvw_DetailProductInOrder_C SET Quantity = 0
WHERE MONTH(OrderDate) = 6

INSERT INTO uvw_DetailProductInOrder_C VALUES(5, 55555, NULL, 55, 'TEST 1 kg pkg', 55.55, NULL)

-- VIEW 2
GO
CREATE VIEW uvw_AllProductInOrder_C
AS
	WITH TotalAmountFromOrderItem (OrderId, TotalAmount)
	AS 
	(
		SELECT OrderId, SUM(UnitPrice * Quantity) AS [TotalAmount]
		FROM [OrderItem]
		GROUP BY OrderId
	)
	SELECT	O.Id, O.OrderNumber, O.OrderDate,
			(STUFF((SELECT ', ' + CAST(P.Id AS VARCHAR(10))
				FROM Product P
				INNER JOIN OrderItem OI ON P.Id = OI.ProductId
				WHERE O.Id = OI.OrderId
				FOR XML PATH('')), 1, 2,'')) AS [ProductList], 
			O.TotalAmount
	FROM [Order] O
	INNER JOIN [TotalAmountFromOrderItem] TA ON O.Id = TA.OrderId
	WHERE O.TotalAmount = TA.TotalAmount
	WITH CHECK OPTION
GO
UPDATE uvw_AllProductInOrder_C SET TotalAmount = 0
WHERE MONTH(OrderDate) = 5

UPDATE uvw_AllProductInOrder_C SET Id = 0
WHERE MONTH(OrderDate) = 5

-- 5. Thống kê về thời gian thực thi khi gọi hai view trên. View nào chạy nhanh hơn ?

SET STATISTICS IO, TIME ON
SELECT * FROM uvw_DetailProductInOrder
SET STATISTICS IO, TIME OFF

SET STATISTICS IO, TIME ON
SELECT * FROM uvw_AllProductInOrder
SET STATISTICS IO, TIME OFF