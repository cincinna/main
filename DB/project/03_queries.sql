-- Веломастерская. Запросы по клиентам, ремонтам, оплате и запасам
-- Любой SELECT можно выполнить отдельно после 01_schema.sql и 02_data.sql.

-- 1. Какие велосипеды зарегистрированы на клиента с указанным телефоном?
SELECT c.full_name, b.frame_no, b.brand, b.model, b.bike_type
FROM customers c
JOIN bicycles b ON b.customer_id = c.customer_id
WHERE c.phone = '+7-000-100-00-01'
ORDER BY b.bicycle_id;

-- 2. Какие заказы сейчас открыты и кто за них отвечает?
SELECT o.order_id, o.status, o.due_on, c.full_name AS customer,
       b.brand, b.model, COALESCE(m.full_name, 'Не назначен') AS mechanic
FROM repair_orders o
JOIN bicycles b ON b.bicycle_id = o.bicycle_id
JOIN customers c ON c.customer_id = b.customer_id
LEFT JOIN mechanics m ON m.mechanic_id = o.mechanic_id
WHERE o.closed_on IS NULL
ORDER BY o.due_on, o.order_id;

-- 3. Какие заказы не закрыты к сроку на 16 декабря? Кому звонить?
-- Для текущего дня обе даты можно заменить на CURRENT_DATE.
SELECT o.order_id, c.full_name, c.phone, o.status, o.due_on,
       DATE '2026-12-16' - o.due_on AS days_late
FROM repair_orders o
JOIN bicycles b ON b.bicycle_id = o.bicycle_id
JOIN customers c ON c.customer_id = b.customer_id
WHERE o.due_on < DATE '2026-12-16'
  AND (o.closed_on IS NULL OR o.closed_on > DATE '2026-12-16')
ORDER BY days_late DESC, o.order_id;

-- 4. История ремонта велосипеда по номеру рамы
SELECT o.order_id, o.opened_on, o.problem, o.status, t.total_cost
FROM bicycles b
JOIN repair_orders o ON o.bicycle_id = b.bicycle_id
JOIN order_totals t ON t.order_id = o.order_id
WHERE b.frame_no = 'FR-001'
ORDER BY o.opened_on DESC;

-- 5. Сколько велосипедов у каждого клиента, включая клиентов без велосипеда?
SELECT c.full_name, COUNT(b.bicycle_id) AS bikes
FROM customers c
LEFT JOIN bicycles b ON b.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
ORDER BY bikes DESC, c.customer_id;

-- 6. Кто ни разу не оставлял велосипед в ремонт?
SELECT c.full_name, c.phone
FROM customers c
WHERE NOT EXISTS (
    SELECT 1 FROM bicycles b
    JOIN repair_orders o ON o.bicycle_id = b.bicycle_id
    WHERE b.customer_id = c.customer_id AND o.status <> 'Отменён'
)
ORDER BY c.customer_id;

-- 7. У кого не менее двух выданных заказов?
SELECT c.full_name, COUNT(*) AS completed, SUM(t.total_cost) AS total_spent
FROM customers c
JOIN bicycles b ON b.customer_id = c.customer_id
JOIN repair_orders o ON o.bicycle_id = b.bicycle_id
JOIN order_totals t ON t.order_id = o.order_id
WHERE o.status = 'Выдан'
GROUP BY c.customer_id, c.full_name
HAVING COUNT(*) >= 2
ORDER BY completed DESC, total_spent DESC, c.customer_id;

-- 8. Сколько заказов выдал каждый мастер за 2026 год?
-- Условия в ON сохраняют в результате сотрудников без выданных заказов.
SELECT m.full_name, COUNT(o.order_id) AS completed
FROM mechanics m
LEFT JOIN repair_orders o ON o.mechanic_id = m.mechanic_id
    AND o.status = 'Выдан'
    AND o.closed_on >= DATE '2026-01-01' AND o.closed_on < DATE '2027-01-01'
GROUP BY m.mechanic_id, m.full_name
ORDER BY completed DESC, m.mechanic_id;

-- 9. Сколько дней в среднем проходит от приёма до выдачи у каждого мастера?
SELECT m.full_name, ROUND(AVG(o.closed_on - o.opened_on), 2) AS avg_days
FROM mechanics m
JOIN repair_orders o ON o.mechanic_id = m.mechanic_id
WHERE o.status = 'Выдан'
GROUP BY m.mechanic_id, m.full_name
ORDER BY avg_days, m.mechanic_id;

-- 10. Из чего складывается стоимость заказа № 4? В обоих блоках указываем один номер.
SELECT 'Работа' AS kind, s.service_name AS item, i.quantity, i.unit_price,
       i.quantity * i.unit_price AS subtotal
FROM order_services i
JOIN services s ON s.service_id = i.service_id
WHERE i.order_id = 4
UNION ALL
SELECT 'Деталь', p.part_name, i.quantity, i.unit_price, i.quantity * i.unit_price
FROM order_parts i
JOIN parts p ON p.part_id = i.part_id
WHERE i.order_id = 4
ORDER BY kind, item;

-- 11. Сколько осталось заплатить по каждому неоплаченному или частично оплаченному заказу?
SELECT o.order_id, o.status, t.service_cost, t.parts_cost, t.total_cost, t.paid, t.balance_due
FROM repair_orders o
JOIN order_totals t ON t.order_id = o.order_id
WHERE t.balance_due > 0 AND o.status <> 'Отменён'
ORDER BY t.balance_due DESC, o.order_id;

-- 12. Сколько денег фактически поступило в июне 2026 года?
SELECT COALESCE(SUM(amount), 0) AS received
FROM payments
WHERE paid_on >= DATE '2026-06-01' AND paid_on < DATE '2026-07-01';

-- 13. Сколько поступило за каждый месяц и сколько было платежей?
SELECT TO_CHAR(paid_on, 'YYYY-MM') AS month, COUNT(*) AS payments_count,
       SUM(amount) AS received
FROM payments
GROUP BY TO_CHAR(paid_on, 'YYYY-MM')
ORDER BY month;

-- 14. Какие способы оплаты использовались чаще всего?
SELECT method, COUNT(*) AS payment_count, SUM(amount) AS received
FROM payments
GROUP BY method
ORDER BY payment_count DESC, method;

-- 15. Каков средний чек по выданным заказам?
SELECT ROUND(AVG(t.total_cost), 2) AS average_check
FROM repair_orders o
JOIN order_totals t ON t.order_id = o.order_id
WHERE o.status = 'Выдан';

-- 16. Какие выданные заказы дороже среднего выданного заказа?
SELECT o.order_id, o.problem, t.total_cost
FROM repair_orders o
JOIN order_totals t ON t.order_id = o.order_id
WHERE o.status = 'Выдан' AND t.total_cost > (
    SELECT AVG(t2.total_cost)
    FROM order_totals t2
    JOIN repair_orders o2 ON o2.order_id = t2.order_id
    WHERE o2.status = 'Выдан'
)
ORDER BY t.total_cost DESC, o.order_id;

-- 17. Какие работы выполняли чаще всего по выданным заказам? Сохраняем всех лидеров.
WITH popular AS (
    SELECT s.service_name, SUM(i.quantity) AS units
    FROM order_services i
    JOIN services s ON s.service_id = i.service_id
    JOIN repair_orders o ON o.order_id = i.order_id
    WHERE o.status = 'Выдан'
    GROUP BY s.service_id, s.service_name
)
SELECT service_name, units FROM popular
WHERE units = (SELECT MAX(units) FROM popular)
ORDER BY service_name;

-- 18. Какие запчасти ни разу не ставили?
SELECT p.part_name
FROM parts p
LEFT JOIN order_parts i ON i.part_id = p.part_id
WHERE i.order_id IS NULL
ORDER BY p.part_id;

-- 19. Какие детали нужно докупить, если на складе должно быть хотя бы пять штук?
SELECT part_name, stock, 5 - stock AS to_buy
FROM parts
WHERE stock < 5
ORDER BY stock, part_id;

-- 20. Сколько ремонтов у каждой марки и сколько разных велосипедов этой марки обслужили?
SELECT b.brand, COUNT(o.order_id) AS repairs, COUNT(DISTINCT o.bicycle_id) AS bicycles
FROM bicycles b
LEFT JOIN repair_orders o ON o.bicycle_id = b.bicycle_id AND o.status = 'Выдан'
GROUP BY b.brand
ORDER BY repairs DESC, b.brand;
