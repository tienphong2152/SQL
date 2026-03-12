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

-- Sắp xếp sản phẩm tăng dần theo UnitPrice, và tìm 20% dòng có UnitPrice cao nhất (Lưu ý: Dùng ROW_NUMBER )

SELECT Row_num, Id, ProductName, UnitPrice, Package, IsDiscontinued
FROM (
		SELECT Row_num, Id, ProductName, UnitPrice, Package, IsDiscontinued, MAX(Row_num) OVER() AS Row_last
		FROM (
			SELECT Id, ProductName, UnitPrice, Package, IsDiscontinued, 
				ROW_NUMBER() OVER(ORDER BY UnitPrice DESC) AS Row_num
			FROM Product
			) DerivedTable
) Report
WHERE Report.Row_num <= 0.2 * Row_last
ORDER BY UnitPrice

-- WITH
WITH DerivedTable AS 
	(
	SELECT ROW_NUMBER() OVER(ORDER BY UnitPrice DESC) AS Row_num,
			Id, ProductName, UnitPrice, Package, IsDiscontinued
	FROM Product
	),
	ShowMax AS 
	(
	SELECT Row_num, MAX(Row_num) OVER() AS Row_last
	FROM DerivedTable
	)
SELECT D.*
FROM DerivedTable D
JOIN ShowMax S
ON D.Row_num = S.Row_num
WHERE D.Row_num <= 0.2 * S.Row_last
ORDER BY D.UnitPrice

-- Với mỗi hóa đơn, xuất danh sách các sản phẩm, số lượng (Quantity) và số phần trăm của sản phẩm đó trong hóa đơn. 
-- (Gợi ý: ta lấy Quantity chia cho tổng Quantity theo hóa đơn * 100 + ‘%’. Dùng SUM … OVER)
SELECT OrderId, Id, ProductName, UnitPrice, Quantity, STR([Percent]*100, 5, 2) + ' %' AS [Percent]
FROM	
(		SELECT OI.OrderId, P.Id, P.ProductName, P.UnitPrice, OI.Quantity, 
			CAST(OI.Quantity AS FLOAT) / (SUM(OI.Quantity) OVER(PARTITION BY OI.OrderId)) AS [Percent]
		FROM OrderItem OI
		JOIN Product P
		ON OI.ProductId = P.Id
) Report
ORDER BY OrderId

-- WITH
WITH [Sum of Quantity] AS 
(
		SELECT OI.OrderId, P.Id, P.ProductName, P.UnitPrice, OI.Quantity, 
			(SUM(OI.Quantity) OVER(PARTITION BY OI.OrderId)) AS [SumofQuantity]
		FROM OrderItem OI
		JOIN Product P
		ON OI.ProductId = P.Id
)
SELECT OrderId, Id, ProductName, UnitPrice, Quantity, 
		STR(CAST(Quantity AS FLOAT) / [SumofQuantity]*100, 5, 2) + ' %' AS [Percent]
FROM [Sum of Quantity]


-- Xuất danh sách các nhà cung cấp kèm theo các cột USA, UK, France, Germany, Others. 
-- Nếu nhà cung cấp nào thuộc các quốc gia  này thì ta đánh số 1 còn lại là 0 
-- (Gợi ý: Tạo bảng tạm theo chiều dọc trước với tên nhà cung cấp và thuộc quốc gia USA, UK, France, Germany hay Others. 
--				Sau đó PIVOT bảng tạm này để tạo kết quả theo chiều ngang)

IF EXISTS(SELECT * FROM INFORMATION_SCHEMA.TABLES
			WHERE TABLE_NAME = N'SupplierByCountry')
BEGIN
	DROP TABLE SupplierByCountry
END

SELECT Id, CompanyName, 
	(CASE 
		WHEN Country NOT IN ('USA', 'UK', 'France', 'Germany') THEN 'Others'
		ELSE Country
	END) AS Country
	INTO SupplierByCountry
FROM Supplier

SELECT * FROM SupplierByCountry

SELECT CompanyName, 
		ISNULL([USA], 0) AS [USA], 
		ISNULL([UK], 0) AS [UK], 
		ISNULL([France], 0) AS [France], 
		ISNULL([Germany], 0) AS [Germany],
		ISNULL([Others], 0) AS [Others]
FROM 
(
	SELECT Id, CompanyName, Country
	FROM SupplierByCountry
) AS SupplierTable
PIVOT 
(
	COUNT(Id) FOR Country IN([USA], [UK], [France], [Germany], [Others])
) AS PivotTable


-- Xuất danh sách các hóa đơn gồm :
-- OrderNumber, OrderDate (format: dd mm yyyy), CustomerName, Address (format: “Phone: …… , City: …. and Country: ….”), TotalAmount 
-- làm tròn không chữ số thập phân và đơn vị theo kèm là Euro) 

SELECT O.OrderNumber, OrderDate = CONVERT(VARCHAR(10), O.OrderDate, 103), 
		CONCAT(C.FirstName, ' ' ,C.LastName) AS [FullName], 
		CONCAT('Phone : ', C.Phone, ', City : ', C.City, ' and Country : ', C.Country) AS [Address], 
		TotalAmount = LTRIM(STR(CAST(O.TotalAmount AS DECIMAL(10, 0)), 10, 0) + ' Euro')
FROM [Order] O
JOIN Customer C
ON O.CustomerId = C.Id
ORDER BY O.OrderNumber

-- Xuất danh sách các sản phẩm dưới dạng đóng gói bags. Thay đổi chữ bags thành ‘túi’ 
-- (Lưu ý: để dùng tiếng việt có dấu ta ghi chuỗi dưới dạng N’túi’)

-- STUFF
SELECT Id, ProductName, SupplierId, UnitPrice, 
		Package = STUFF(Package, CHARINDEX('bags', Package), LEN('bags'), N'túi')
FROM Product
WHERE Package LIKE '%bags%'

-- REPLACE
SELECT Id, ProductName, SupplierId, UnitPrice, 
		Package = REPLACE(Package, 'bags', N'túi')
FROM Product
WHERE Package LIKE '%bags%'

-- Xuất danh sách các khách hàng theo tổng số hóa đơn mà khách hàng đó có, sắp xếp theo thứ tự giảm dần của tổng số hóa đơn,  
-- kèm theo đó là  các thông tin phân hạng DENSE_RANK và nhóm (chia thành 3 nhóm) 
-- Gợi ý: dùng NTILE(3) để chia nhóm. 

SELECT C.Id, CONCAT(C.FirstName, ' ', C.LastName) AS [FullName], C.Country,
		SUM(OI.Quantity) AS SumOfOrder,
		[Rank] = DENSE_RANK() OVER(ORDER BY SUM(OI.Quantity) DESC),
		[Group] = NTILE(3) OVER(ORDER BY SUM(OI.Quantity) DESC)
FROM Customer C
JOIN [Order] O
ON C.Id = O.CustomerId
JOIN OrderItem OI
ON O.Id = OI.OrderId
GROUP BY C.Id, C.FirstName, C.LastName, C.Country
ORDER BY 4 DESC