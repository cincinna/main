-- Веломастерская. Пример изменения данных с откатом для повторной демонстрации.
-- В заказ № 24 добавляем диагностику. Если колодки есть на складе,
-- списываем один комплект и включаем его в заказ.
-- Пример рассчитан на исходное наполнение.

BEGIN;
UPDATE repair_orders
SET mechanic_id = 4, status = 'В работе'
WHERE order_id = 24 AND status = 'Принят';

INSERT INTO order_services (order_id, service_id, quantity, unit_price)
SELECT 24, service_id, 1, base_price FROM services WHERE service_id = 1;

-- Отрицательный остаток запрещён CHECK. RETURNING отдаёт списанную позицию.
WITH used AS (
    UPDATE parts SET stock = stock - 1
    WHERE part_id = 3 AND stock > 0
    RETURNING part_id, price
)
INSERT INTO order_parts (order_id, part_id, quantity, unit_price)
SELECT 24, part_id, 1, price FROM used;

SELECT * FROM order_totals WHERE order_id = 24;
SELECT part_name, stock FROM parts WHERE part_id = 3;
ROLLBACK;

-- После отмены итог снова 0, на складе 4 комплекта, мастер не назначен.
SELECT o.order_id, o.status, o.mechanic_id, t.total_cost
FROM repair_orders o JOIN order_totals t ON t.order_id = o.order_id
WHERE o.order_id = 24;
SELECT part_name, stock FROM parts WHERE part_id = 3;
