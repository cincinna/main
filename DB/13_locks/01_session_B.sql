-- Практика 13. Сессия B. Использовать второе подключение к той же базе.

-- [2] Обычный SELECT сразу показывает 1000.00 благодаря видимой версии строки.
-- Для изменения нужна блокировка, поэтому UPDATE ждёт. Перейти к A3.
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT balance FROM accounts WHERE id = 1;
UPDATE accounts SET balance = balance - 200 WHERE id = 1;

-- [4] После A3 списание выполняется с нового баланса. 1100 − 200 = 900.
COMMIT;
SELECT balance FROM accounts WHERE id = 1;

-- [6] Сессия A уже удерживает счёт Ивана. Занимаем счёт Марии.
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE accounts SET balance = balance - 300 WHERE id = 2;

-- [8] A ждёт Марию, теперь B ждёт Ивана. Ни одна сторона не может
-- освободить нужную другой строку, пока не закончит свой перевод.
UPDATE accounts SET balance = balance + 300 WHERE id = 1;

-- PostgreSQL разрывает цикл, прерывая одну из транзакций. Выбор заранее неизвестен.
-- Выполнить только одну строку ниже, убрав перед ней знак комментария.
-- При ошибке 40P01 в этом окне
-- ROLLBACK;
-- При успешном завершении UPDATE в этом окне
-- COMMIT;
-- Завершить также транзакцию в A и перейти к A9.
