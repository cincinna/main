-- Практика 9. Агрегатные запросы. Та же база, что в практике 8.

-- 1. Число товаров в каждой категории
SELECT category, COUNT(*) AS product_count
FROM products
GROUP BY category
ORDER BY category;

-- 2. Сумма всех позиций во всех заказах, включая ещё не доставленные.
-- Две книги в первом заказе проданы по 1 400, хотя в каталоге цена 1 500.
SELECT SUM(quantity * price_per_unit) AS total_revenue
FROM order_items;

-- 3. Считаем совпавшие заказы. Для клиента без заказов COUNT(o.order_id) даст 0.
SELECT c.full_name, COUNT(o.order_id) AS order_count
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
ORDER BY c.customer_id;

-- 4. Сначала считаем сумму каждого заказа, потом усредняем четыре суммы.
SELECT ROUND(AVG(order_total), 2) AS average_check
FROM (
    SELECT o.order_id, COALESCE(SUM(i.quantity * i.price_per_unit), 0) AS order_total
    FROM orders o
    LEFT JOIN order_items i ON i.order_id = o.order_id
    GROUP BY o.order_id
) totals;

-- 5. Распределение заказов по статусам
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status
ORDER BY status;

-- 6. Категории с несколькими товарами
SELECT category, COUNT(*) AS product_count
FROM products
GROUP BY category
HAVING COUNT(*) > 1
ORDER BY category;

-- 7. Клиенты, оформившие больше одного заказа
SELECT c.full_name
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
HAVING COUNT(o.order_id) > 1
ORDER BY c.customer_id;

-- 8*. У смартфона и книги по две проданные единицы.
-- Сравнение с максимумом сохраняет всех лидеров при равенстве.
WITH sales AS (
    SELECT p.product_id, p.product_name, SUM(i.quantity) AS units_sold
    FROM products p
    JOIN order_items i ON i.product_id = p.product_id
    GROUP BY p.product_id, p.product_name
)
SELECT product_name, units_sold
FROM sales
WHERE units_sold = (SELECT MAX(units_sold) FROM sales)
ORDER BY product_id;
