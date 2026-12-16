-- Практика 8. Соединения и подзапросы. База из 00_shop.sql.

-- 1. Покупатель и дата каждого заказа
SELECT c.full_name, o.order_date
FROM orders o
INNER JOIN customers c ON c.customer_id = o.customer_id
ORDER BY o.order_id;

-- 2. Покупатели без заказов
SELECT c.full_name
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;

-- 3. Состав заказа № 1. Цена взята из позиции на момент продажи.
SELECT p.product_name, i.quantity, i.price_per_unit
FROM orders o
JOIN order_items i ON i.order_id = o.order_id
JOIN products p ON p.product_id = i.product_id
WHERE o.order_id = 1
ORDER BY i.order_item_id;

-- 4. Кто хотя бы раз покупал смартфон
SELECT full_name
FROM customers
WHERE customer_id IN (
    SELECT o.customer_id
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    JOIN products p ON p.product_id = i.product_id
    WHERE p.product_name = 'Смартфон'
)
ORDER BY customer_id;

-- 5. Товары дороже средней цены каталога
SELECT product_name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC, product_id;

-- 6. Заказы, где цена единицы при покупке превысила 100 000 рублей
SELECT o.order_id, o.order_date
FROM orders o
WHERE EXISTS (
    SELECT 1 FROM order_items i
    WHERE i.order_id = o.order_id AND i.price_per_unit > 100000
)
ORDER BY o.order_id;

-- 7а*. Кто не заказывал ноутбук. Присоединяем только покупателей ноутбуков,
-- чтобы другие товары того же клиента не дали ложного совпадения.
SELECT c.full_name
FROM customers c
LEFT JOIN (
    SELECT o.customer_id
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    JOIN products p ON p.product_id = i.product_id
    WHERE p.product_name = 'Ноутбук'
) buyers ON buyers.customer_id = c.customer_id
WHERE buyers.customer_id IS NULL
ORDER BY c.customer_id;

-- 7б*. То же через NOT IN. Убираем NULL из подзапроса, иначе сравнение
-- с отсутствующими в списке номерами даст неопределённый результат.
SELECT full_name
FROM customers
WHERE customer_id NOT IN (
    SELECT o.customer_id
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    JOIN products p ON p.product_id = i.product_id
    WHERE p.product_name = 'Ноутбук' AND o.customer_id IS NOT NULL
)
ORDER BY customer_id;

-- 8. Товары без единой продажи
SELECT p.product_name
FROM products p
LEFT JOIN order_items i ON i.product_id = p.product_id
WHERE i.order_item_id IS NULL
ORDER BY p.product_id;

-- 9. Все позиции, покупатели без заказов и товары без продаж
SELECT c.full_name, p.product_name, i.quantity
FROM customers c
FULL OUTER JOIN orders o ON o.customer_id = c.customer_id
FULL OUTER JOIN order_items i ON i.order_id = o.order_id
FULL OUTER JOIN products p ON p.product_id = i.product_id
ORDER BY c.customer_id, o.order_id, i.order_item_id, p.product_id;

-- 10а. Покупатели самого дорогого товара каталога через JOIN
SELECT c.full_name
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items i ON i.order_id = o.order_id
JOIN products p ON p.product_id = i.product_id
WHERE p.price = (SELECT MAX(price) FROM products)
GROUP BY c.customer_id, c.full_name
ORDER BY c.customer_id;

-- 10б. Только подзапросы. IN учитывает и несколько товаров с одной максимальной ценой.
SELECT full_name
FROM customers
WHERE customer_id IN (
    SELECT customer_id FROM orders
    WHERE order_id IN (
        SELECT order_id FROM order_items
        WHERE product_id IN (
            SELECT product_id FROM products
            WHERE price = (SELECT MAX(price) FROM products)
        )
    )
)
ORDER BY customer_id;

-- 11. Каждую категорию берём один раз. Получится 5 × 3 = 15 пар.
SELECT c.full_name, k.category
FROM customers c
CROSS JOIN (SELECT DISTINCT category FROM products) k
ORDER BY c.customer_id, k.category;

-- 12. Один справочник в двух ролях. Для пришедших без рекомендации выводится NULL.
SELECT c.full_name AS new_customer, r.full_name AS recommended_by
FROM customers c
LEFT JOIN customers r ON r.customer_id = c.recommended_by
ORDER BY c.customer_id;
