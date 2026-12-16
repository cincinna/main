-- Практика 12. Задания 1–3. Использовать отдельную пустую базу.
-- Запускать по блокам. В задании 2 выполнять команды строго по одной
-- в одном подключении. После ожидаемой ошибки выполнить ROLLBACK.

-- Подготовка
BEGIN;
CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity >= 0)
);

CREATE TABLE order_history (
    log_id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL REFERENCES products(product_id),
    quantity_changed INTEGER NOT NULL,
    notes VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO products (product_id, name, quantity)
VALUES (1, 'Ноутбук', 20), (2, 'Смартфон', 50);
COMMIT;

-- 1. Продано пять ноутбуков. Изменение остатка и запись в журнале
-- входят в одну транзакцию и фиксируются вместе.
BEGIN;
UPDATE products SET quantity = quantity - 5 WHERE product_id = 1;
INSERT INTO order_history (product_id, quantity_changed, notes)
VALUES (1, -5, 'Продажа ноутбуков');
COMMIT;

-- Остаток 15. В истории только одна строка для товара 1 с изменением -5.
SELECT product_id, name, quantity FROM products WHERE product_id = 1;
SELECT product_id, quantity_changed FROM order_history ORDER BY log_id;

-- 2. Продажа 100 смартфонов при остатке 50.
BEGIN;
INSERT INTO order_history (product_id, quantity_changed) VALUES (2, -100);

-- Ожидается ошибка 23514. Остаток -50 нарушил бы CHECK.
UPDATE products SET quantity = quantity - 100 WHERE product_id = 2;

-- Эту команду выполнить отдельно после ошибки.
ROLLBACK;

-- Откат отменил и запись в журнале. Первая продажа осталась в силе.
SELECT product_id, name, quantity FROM products ORDER BY product_id;
SELECT product_id, quantity_changed FROM order_history ORDER BY log_id;

-- 3. Платёж за два ноутбука не подтверждён.
BEGIN;
UPDATE products SET quantity = quantity - 2 WHERE product_id = 1;
SELECT quantity FROM products WHERE product_id = 1; -- Внутри транзакции 13.
ROLLBACK;

SELECT quantity FROM products WHERE product_id = 1; -- Снова 15.
SELECT product_id, quantity_changed FROM order_history ORDER BY log_id;
