-- Интернет-магазин. Исходные данные лекции 8 (https://surgu.needcode.ru/lectures/8).
-- Запустить один раз в пустой базе перед практиками 8 и 9.
-- Сохраняем порядок вставки, чтобы SERIAL присвоил номера из примера.

BEGIN;

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    registration_date DATE NOT NULL,
    recommended_by INTEGER REFERENCES customers(customer_id)
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    price NUMERIC(10,2) NOT NULL
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(customer_id),
    order_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL
);

CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id),
    product_id INTEGER REFERENCES products(product_id),
    quantity INTEGER NOT NULL,
    price_per_unit NUMERIC(10,2) NOT NULL
);

INSERT INTO customers (full_name, email, registration_date, recommended_by) VALUES
    ('Иван Иванов', 'ivan.ivanov@example.com', '2023-01-15', NULL),
    ('Мария Петрова', 'maria.petrova@example.com', '2023-02-20', 1),
    ('Алексей Смирнов', 'alex.smirnov@example.com', '2023-03-10', 1),
    ('Елена Васильева', 'elena.v@example.com', '2023-04-01', 2),
    ('Андрей Николаев', 'andrey.n@example.com', '2023-05-01', NULL);

INSERT INTO products (product_name, category, price) VALUES
    ('Смартфон', 'Электроника', 70000),
    ('Ноутбук', 'Электроника', 120000),
    ('Кофемашина', 'Бытовая техника', 25000),
    ('Книга "Основы SQL"', 'Книги', 1500),
    ('Фен', 'Бытовая техника', 4500),
    ('Пылесос', 'Бытовая техника', 15000);

INSERT INTO orders (customer_id, order_date, status) VALUES
    (1, '2024-05-10', 'Доставлен'),
    (2, '2024-05-12', 'В обработке'),
    (1, '2024-05-15', 'Отправлен'),
    (3, '2024-05-16', 'Доставлен');

INSERT INTO order_items (order_id, product_id, quantity, price_per_unit) VALUES
    (1, 1, 1, 70000), (1, 4, 2, 1400),
    (2, 2, 1, 120000),
    (3, 3, 1, 25000),
    (4, 1, 1, 70000), (4, 5, 1, 4500);

COMMIT;
