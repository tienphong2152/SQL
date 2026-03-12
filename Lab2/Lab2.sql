IF DB_ID('Northwind') IS NOT NULL
BEGIN 
	SELECT 'database exists'
	USE Northwind
END
ELSE
BEGIN
	SELECT 'database does not exist'
END

-------------------------------------------------------------------------------------------------------

-- Xuất danh sách các nhà cung cấp (gồm Id, CompanyName, ContactName, City, Country, Phone) 
-- kèm theo giá min và max của các sản phẩm mà nhà cung cấp đó cung cấp. Có sắp xếp theo thứ tự Id của nhà cung cấp 
SELECT s.Id, s.CompanyName, s.ContactName, s.City, s.Country, s.Phone, MIN(p.UnitPrice) AS Min, MAX(p.UnitPrice) AS Max
FROM Supplier s
JOIN Product p
ON s.Id = p.SupplierId
GROUP BY s.Id, s.CompanyName, s.ContactName, s.City, s.Country, s.Phone


-------------------------------------------------------------------------------------------------------


-- Cũng câu trên nhưng chỉ xuất danh sách nhà cung cấp có sự khác biệt giá (max – min) không quá lớn (<=30)
SELECT s.Id, s.CompanyName, s.ContactName, s.City, s.Country, s.Phone, MIN(p.UnitPrice) AS Min, MAX(p.UnitPrice) AS Max
FROM Supplier s
JOIN Product p
ON s.Id = p.SupplierId
GROUP BY s.Id, s.CompanyName, s.ContactName, s.City, s.Country, s.Phone
HAVING (MAX(p.UnitPrice) - MIN(p.UnitPrice)) <= 30

-------------------------------------------------------------------------------------------------------

-- Xuất danh sách các hóa đơn (Id, OrderNumber, OrderDate) kèm theo tổng giá chi trả (UnitPrice*Quantity) cho hóa đơn đó, 
-- bên cạnh đó có cột Description là “VIP” nếu tổng giá lớn hơn 1500 và “Normal” nếu tổng giá nhỏ hơn 1500

-- UNION
SELECT o.Id, o.OrderNumber, o.OrderDate, (oi.UnitPrice*oi.Quantity) AS Total, 'VIP' AS [Description]
FROM [Order] o
JOIN OrderItem oi
ON o.Id = oi.OrderId
WHERE (oi.UnitPrice*oi.Quantity) >= 1500
UNION
SELECT o.Id, o.OrderNumber, o.OrderDate, (oi.UnitPrice*oi.Quantity) AS Total, 'Normal' AS [Description]
FROM [Order] o
JOIN OrderItem oi
ON o.Id = oi.OrderId
WHERE (oi.UnitPrice*oi.Quantity) < 1500

-- CASE
SELECT DISTINCT o.Id, o.OrderNumber, o.OrderDate, (oi.UnitPrice*oi.Quantity) AS Total, 
	(
	CASE
		WHEN (oi.UnitPrice*oi.Quantity) >= 1500 THEN 'VIP'
		ELSE 'Normal'
	END
	) AS [Description]
FROM [Order] o
JOIN OrderItem oi
ON o.Id = oi.OrderId

-- WITH + CASE
WITH Total_Price AS
(
	SELECT OrderId, (UnitPrice*Quantity) AS Total
	FROM OrderItem
)
SELECT DISTINCT [Order].Id, [Order].OrderNumber, [Order].OrderDate, Total, 
	(
	CASE
		WHEN Total >= 1500 THEN 'VIP'
		ELSE 'Normal'
	END
	) AS [Description]
FROM Total_Price
JOIN [Order]
ON Total_Price.OrderId = [Order].Id

-------------------------------------------------------------------------------------------------------

-- Xuất danh sách những hóa đơn (Id, OrderNumber, OrderDate) trong tháng 7 nhưng phải ngoại trừ ra những hóa đơn từ khách hàng France.
SELECT o.Id, o.OrderNumber, o.OrderDate, c.Country
FROM [Order] o
JOIN Customer c
ON o.CustomerId = c.Id
WHERE MONTH(o.OrderDate) = 7
EXCEPT
SELECT o.Id, o.OrderNumber, o.OrderDate, c.Country
FROM [Order] o
JOIN Customer c
ON o.CustomerId = c.Id
WHERE TRIM(LOWER(c.Country)) = LOWER('France')

SELECT o.Id, o.OrderNumber, o.OrderDate, c.Country
FROM [Order] o
JOIN Customer c
ON o.CustomerId = c.Id
WHERE MONTH(o.OrderDate) = 7 
	AND TRIM(LOWER(c.Country)) != LOWER('France')

-------------------------------------------------------------------------------------------------------


-- Xuất danh sách những hóa đơn (Id, OrderNumber, OrderDate, TotalAmount)  nào có TotalAmount nằm trong top 5 các hóa đơn.
SELECT Id, OrderNumber, OrderDate, TotalAmount
FROM [Order]
WHERE TotalAmount IN(
					SELECT TOP(5) TotalAmount 
					FROM [Order] 
					ORDER BY TotalAmount DESC
					)
ORDER BY TotalAmount

