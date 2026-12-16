-- Практика 13. Сессия A. Выполнять только указанный блок, сверяясь с B.
-- Общий порядок A1 → B2 → A3 → B4. Затем A5 → B6 → A7 → B8 → завершение.

-- 1. Начисление премии
-- [1] Блокируем строку Ивана. Текущий баланс 1000.00.
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT * FROM accounts WHERE id = 1 FOR UPDATE;

-- [3] Пока UPDATE в B ждёт, начисляем 10% и освобождаем строку.
UPDATE accounts SET balance = balance * 1.10 WHERE id = 1 RETURNING balance;
COMMIT;

-- 2. Взаимоблокировка
-- [5] После завершения B4 восстанавливаем оба баланса и начинаем перевод.
BEGIN;
UPDATE accounts
SET balance = CASE id WHEN 1 THEN 1000.00 WHEN 2 THEN 2500.00 END
WHERE id IN (1, 2);
COMMIT;

BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE accounts SET balance = balance - 500 WHERE id = 1;

-- [7] Счёт Марии занят сессией B. Пока запрос ждёт, перейти к B8.
UPDATE accounts SET balance = balance + 500 WHERE id = 2;

-- После B8 выполнить в КАЖДОЙ сессии только одну подходящую команду.
-- При ошибке 40P01 снять комментарий со следующей строки и выполнить её.
-- ROLLBACK;
-- Если UPDATE завершился успешно, выполнить следующую строку.
-- COMMIT;

-- [9] После завершения обеих транзакций
SELECT owner_name, balance FROM accounts ORDER BY id;
SELECT SUM(balance) AS total FROM accounts;

-- Если прошёл перевод A, остатки 500 и 3000. Если прошёл B, то 1300 и 2200.
-- Сумма в обоих случаях 3500. Для проверки исправления см. 02_ordered.sql.
