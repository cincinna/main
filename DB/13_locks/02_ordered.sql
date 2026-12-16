-- Практика 13.2. Как избежать взаимоблокировки
-- После A9 выделять по одному блоку в указанном подключении.
-- Перед каждым переводом занимаем оба счёта в порядке возрастания id.
-- При конкуренции B ждёт первый счёт, пока у A уже есть оба. Цикла нет.

-- [1] Сессия A. Восстановление исходных сумм и начало перевода
BEGIN;
UPDATE accounts SET balance = CASE id WHEN 1 THEN 1000.00 WHEN 2 THEN 2500.00 END
WHERE id IN (1, 2);
COMMIT;

BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT id FROM accounts WHERE id IN (1, 2) ORDER BY id FOR UPDATE;

-- [2] Сессия B. Пока SELECT ждёт, перейти в A
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT id FROM accounts WHERE id IN (1, 2) ORDER BY id FOR UPDATE;

-- [3] Сессия A
UPDATE accounts SET balance = balance - 500 WHERE id = 1;
UPDATE accounts SET balance = balance + 500 WHERE id = 2;
COMMIT;

-- [4] Сессия B. Дождаться завершения SELECT
UPDATE accounts SET balance = balance - 300 WHERE id = 2;
UPDATE accounts SET balance = balance + 300 WHERE id = 1;
COMMIT;

-- Оба перевода прошли. Иван 800, Мария 2700, всего 3500.
SELECT owner_name, balance FROM accounts ORDER BY id;
SELECT SUM(balance) AS total FROM accounts;
