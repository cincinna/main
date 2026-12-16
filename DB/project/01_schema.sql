-- Индивидуальный проект «Веломастерская». PostgreSQL.
-- Создать пустую базу workshop, подключиться к ней и выполнить этот файл.

BEGIN;

-- Клиент может принести несколько велосипедов.
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL CHECK (btrim(full_name) <> ''),
    phone VARCHAR(20) UNIQUE NOT NULL CHECK (btrim(phone) <> ''),
    registered_on DATE NOT NULL
);

CREATE TABLE bicycles (
    bicycle_id SERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    frame_no VARCHAR(40) UNIQUE NOT NULL,
    brand VARCHAR(50) NOT NULL,
    model VARCHAR(80) NOT NULL,
    bike_type VARCHAR(40) NOT NULL
);

CREATE TABLE mechanics (
    mechanic_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    specialty VARCHAR(70) NOT NULL,
    hired_on DATE NOT NULL
);

-- На один заказ назначается один ответственный мастер.
-- До назначения мастера и при отмене его номер может быть пустым.
CREATE TABLE repair_orders (
    order_id SERIAL PRIMARY KEY,
    bicycle_id INTEGER NOT NULL REFERENCES bicycles(bicycle_id),
    mechanic_id INTEGER REFERENCES mechanics(mechanic_id),
    opened_on DATE NOT NULL,
    due_on DATE NOT NULL,
    closed_on DATE,
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('Принят', 'В работе', 'Готов', 'Выдан', 'Отменён')),
    problem TEXT NOT NULL CHECK (btrim(problem) <> ''),
    CHECK (due_on >= opened_on),
    CHECK (closed_on IS NULL OR closed_on >= opened_on),
    CHECK ((status IN ('Выдан', 'Отменён')) = (closed_on IS NOT NULL)),
    CHECK (mechanic_id IS NOT NULL OR status IN ('Принят', 'Отменён'))
);

-- Второй открытый заказ на тот же велосипед завести нельзя.
CREATE UNIQUE INDEX one_open_order ON repair_orders (bicycle_id)
WHERE closed_on IS NULL;

-- В справочниках указаны действующие цены.
CREATE TABLE services (
    service_id SERIAL PRIMARY KEY,
    service_name VARCHAR(100) UNIQUE NOT NULL,
    base_price NUMERIC(10,2) NOT NULL CHECK (base_price >= 0)
);

CREATE TABLE parts (
    part_id SERIAL PRIMARY KEY,
    part_name VARCHAR(100) UNIQUE NOT NULL,
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    stock INTEGER NOT NULL CHECK (stock >= 0)
);

-- Две связи M:N. Цены в заказе сохраняются при изменении прайс-листа.
CREATE TABLE order_services (
    order_id INTEGER REFERENCES repair_orders(order_id),
    service_id INTEGER REFERENCES services(service_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, service_id)
);

CREATE TABLE order_parts (
    order_id INTEGER REFERENCES repair_orders(order_id),
    part_id INTEGER REFERENCES parts(part_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, part_id)
);

-- Предоплата и окончательный расчёт записываются отдельными строками.
CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES repair_orders(order_id),
    paid_on DATE NOT NULL,
    amount NUMERIC(10,2) NOT NULL CHECK (amount > 0),
    method VARCHAR(15) NOT NULL CHECK (method IN ('Карта', 'Наличные', 'СБП'))
);

-- Суммы по одному заказу. Сначала получаем по одной строке на заказ
-- в каждой из трёх выборок. При прямом JOIN две работы и две детали
-- дали бы четыре строки и завысили стоимость. COALESCE заменяет NULL на 0.
CREATE VIEW order_totals AS
SELECT o.order_id,
       COALESCE(s.cost, 0) AS service_cost,
       COALESCE(p.cost, 0) AS parts_cost,
       COALESCE(s.cost, 0) + COALESCE(p.cost, 0) AS total_cost,
       COALESCE(m.paid, 0) AS paid,
       COALESCE(s.cost, 0) + COALESCE(p.cost, 0) - COALESCE(m.paid, 0) AS balance_due
FROM repair_orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS cost
    FROM order_services GROUP BY order_id
) s ON s.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS cost
    FROM order_parts GROUP BY order_id
) p ON p.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, SUM(amount) AS paid
    FROM payments GROUP BY order_id
) m ON m.order_id = o.order_id;

COMMIT;
