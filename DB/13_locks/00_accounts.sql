-- Практика 13. Подготовка в отдельной пустой базе. Выполнить один раз.
BEGIN;
CREATE TABLE accounts (
    id INTEGER PRIMARY KEY,
    owner_name VARCHAR(255) NOT NULL,
    balance NUMERIC(12,2) NOT NULL CHECK (balance >= 0)
);

INSERT INTO accounts (id, owner_name, balance)
VALUES (1, 'Иван', 1000.00), (2, 'Мария', 2500.00);
COMMIT;

SELECT * FROM accounts ORDER BY id;
-- Далее открыть 01_session_A.sql и 01_session_B.sql в разных подключениях.
