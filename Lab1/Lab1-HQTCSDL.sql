SELECT name FROM master.dbo.sysdatabases
IF DB_ID('Northwind') IS NOT NULL
BEGIN 
	SELECT 'database does exist'
	USE Northwind
END
ELSE
BEGIN
	SELECT 'database does not exist'
END

-- Truy vấn danh sách các Customer 
SELECT * FROM Customer

-- Truy vấn danh sách các Customer theo các thông tin Id, FullName (là kết hợp FirstName-LastName), City, Country
SELECT Id, (FirstName + ' ' + LastName) AS FullName, City, Country FROM Customer
SELECT Id, CONCAT(FirstName, ' ', LastName) AS FullName, City, Country FROM Customer


-- Cho biết có bao nhiêu khách hàng từ Germany và UK, đó là những khách hàng nào	
SELECT COUNT(Id) AS [Num of Customers] 
FROM Customer 
WHERE Country IN('Germany', 'UK')

SELECT Id, FirstName, LastName, City, Country, Phone 
FROM Customer 
WHERE Country IN('Germany', 'UK')

-- Liệt kê danh sách khách hàng theo thứ tự tăng dần của FirstName và giảm dần của Country
SELECT Id, FirstName, LastName, Country, Phone 
FROM Customer
ORDER BY FirstName ASC, Country DESC

-- Truy vấn danh sách các khách hàng với ID là 5,10, từ 1-10, và từ 5-10
-- 5, 10
SELECT Id, FirstName, LastName, Country, Phone 
FROM Customer
WHERE Id = 5 OR Id = 10

-- 1-10
SELECT TOP 10 Id, FirstName, LastName, Country, Phone 
FROM Customer
ORDER BY Id

SET ROWCOUNT 10
SELECT Id, FirstName, LastName, Country, Phone
FROM Customer
ORDER BY Id

-- 5-10
SELECT Id, FirstName, LastName, Country, Phone
FROM Customer
ORDER BY Id
OFFSET 4 ROWS
FETCH NEXT 6 ROWS ONLY

SET ROWCOUNT 6
SELECT Id, FirstName, LastName, Country, Phone
FROM Customer
ORDER BY Id
OFFSET 4 ROWS

-- Truy vấn các khách hàng ở các sản phẩm (Product) mà đóng gói dưới dạng bottles có giá từ 15 đến 20 mà không từ nhà cung cấp có ID là 16. 
SELECT c.Id AS Customer_Id, c.FirstName, c.LastName, c.Country, p.ProductName, p.Package, p.UnitPrice, s.Id AS Supplier_Id
FROM Customer c
JOIN "Order" o
ON c.Id = o.CustomerId
JOIN OrderItem oi
ON o.Id = oi.OrderId
JOIN Product p
ON oi.ProductId = p.Id
JOIN Supplier s
ON p.SupplierId = s.Id
WHERE p.Package LIKE '%bottles%'
	AND p.UnitPrice BETWEEN 15 AND 20
	AND s.Id != 16
GROUP BY c.Id, c.FirstName, c.LastName, c.Country, p.ProductName, p.Package, p.UnitPrice, s.Id
ORDER BY c.Id