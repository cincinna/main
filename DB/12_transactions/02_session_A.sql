-- 12.4*. Открыть A и B в двух подключениях к базе из 01_sales.sql.
-- Порядок блоков во всех файлах этой пары общий. A1 → B2 → A3 → B4.

-- [1] Меняем количество. Оставляем транзакцию открытой.
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE products SET quantity = quantity - 10 WHERE product_id = 2;

-- [3] Только после первого чтения в B
COMMIT;
