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

-- 1. Theo mỗi OrderID cho biết Quantity của mỗi ProductID chiếm tỷ lệ bao nhiêu phần trăm
SELECT	Id, OrderId, ProductId, UnitPrice, 
		SUM(Quantity) OVER(PARTITION BY OrderId) AS [TotalQuantityByOrderId],
		STR(CAST(Quantity AS FLOAT) / (SUM(Quantity) OVER(PARTITION BY OrderId)) * 100, 5, 2) + ' %' AS [PercentByOrderId]
FROM [OrderItem]
ORDER BY OrderId

-- 2. Xuất các hóa đơn kèm theo thông tin ngày trong tuần của hóa đơn là : Thứ 2,3,4,5,6,7,Chủ Nhật
SELECT	DATENAME(DW, OrderDate) AS [Day Name], 
		Id, OrderDate, OrderNumber, CustomerId, TotalAmount 
FROM [Order]


-- 3. Với mỗi ProductID trong OrderItem xuất các thông tin gồm OrderID, ProductID, ProductName, UnitPrice, Quantity, ContactInfo, ContactType. 
-- Trong đó ContactInfo ưu tiên Fax, nếu không thì dùng Phone của Supplier sản phẩm đó. 
-- Còn ContactType là ghi chú đó là loại ContactInfo nào
SELECT OI.OrderId, OI.ProductId, P.ProductName, OI.UnitPrice, OI.Quantity, 
		COALESCE(Fax, Phone) AS [ContactInfo],
		CASE COALESCE(Fax, Phone) WHEN Fax THEN 'Fax' ELSE 'Phone' END AS [ContactType]
FROM [OrderItem] OI
JOIN [Product] P ON OI.ProductId = P.Id
JOIN [Supplier] S ON P.SupplierId = S.Id


-- 4.Cho biết Id của database Northwind, Id của bảng Supplier, Id của User mà bạn đang đăng nhập là bao nhiêu. 
-- Cho biết luôn tên User mà đang đăng nhập
SELECT name, database_id
FROM sys.databases
WHERE name = 'Northwind'

SELECT name, object_id
FROM sys.tables
WHERE name = 'Supplier';

SELECT 
    USER_ID() AS UserID,
    USER_NAME() AS UserName;

-- 5.Cho biết các thông tin user_update, user_seek, user_scan và user_lookup trên bảng Order trong database Northwind
SELECT	DB_NAME(database_id) AS [Database],
		OBJECT_NAME(object_id) AS [Table],
		user_updates, user_seeks, user_scans, user_lookups
FROM sys.dm_db_index_usage_stats
WHERE database_id = DB_ID('Northwind')
	AND object_id = OBJECT_ID('Order')

-- 6. Dùng WITH phân chia cây như sau : 
-- Mức 0 là các Quốc Gia(Country), 
-- mức 1 là các Thành Phố (City) thuộc Country đó, 
-- và mức 2 là các Hóa Đơn (Order) thuộc khách hàng từ Country-City đó
WITH OrderCategory(Country, City, OrderNumber, alevel)
AS (
	SELECT	DISTINCT Country, 
			City = CAST('' AS NVARCHAR(255)),
			OrderNumber = CAST('' AS NVARCHAR(255)),
			alevel = 0
	FROM Customer

	UNION ALL

	SELECT	C.Country,
			City = CAST(C.City AS NVARCHAR(255)),
			OrderNumber = CAST('' AS NVARCHAR(255)),
			alevel = OC.alevel + 1
	FROM Customer C
	JOIN OrderCategory OC
	ON C.Country = OC.Country
	WHERE OC.alevel = 0

	UNION ALL

	SELECT	C.Country,
			City = CAST(C.City AS NVARCHAR(255)),
			OrderNumber = CAST(O.OrderNumber AS NVARCHAR(255)),
			alevel = OC.alevel + 1
	FROM OrderCategory OC
	INNER JOIN Customer C ON C.Country = OC.Country AND C.City = OC.City
	INNER JOIN [Order] O ON O.CustomerId = C.Id
	WHERE OC.alevel = 1
)
SELECT	[Quoc gia] = CASE WHEN alevel = 0 THEN Country ELSE '--' END,
		[Thanh pho] = CASE WHEN alevel = 1 THEN City ELSE '--' END,
		[Hoa don] = CASE WHEN alevel = 2 THEN OrderNumber ELSE '--' END,
		[Level] = alevel
FROM OrderCategory
ORDER BY Country, City, OrderNumber, alevel

--7. Xuất những hóa đơn từ khách hàng France mà có tổng số lượng Quantity lớn hơn 50 của các sản phẩm thuộc hóa đơn ấy
WITH CustomerByCountry
AS (
	SELECT	C.Id AS [CustomerID], O.Id AS [OrerID], O.OrderDate, O.OrderNumber, O.TotalAmount, 
			SUM(OI.Quantity) AS [SumOfQuantity]
	FROM [Customer] C
	INNER JOIN [Order] O ON C.Id = O.CustomerId
	INNER JOIN [OrderItem] OI ON OI.OrderId = O.Id
	WHERE C.Country = 'France'
	GROUP BY C.Id, O.Id, O.OrderDate, O.OrderNumber, O.TotalAmount
)
SELECT CustomerID, OrerID, OrderDate, OrderNumber, TotalAmount, SumOfQuantity
FROM CustomerByCountry
WHERE [SumOfQuantity] > 50
ORDER BY CustomerID