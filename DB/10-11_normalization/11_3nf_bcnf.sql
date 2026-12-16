-- Практика 11. Третья нормальная форма и нормальная форма Бойса — Кодда

BEGIN;

-- 1. Книги и издательства
-- book_id → title, author_name, publisher_id
-- publisher_id → publisher_name, publisher_city
-- Следовательно, book_id → publisher_id → publisher_name, publisher_city.
-- Название и город зависят от ключа транзитивно. При переезде издательства
-- пришлось бы менять все его книги. После разделения меняется одна строка.

CREATE TABLE publishers (
    publisher_id INTEGER PRIMARY KEY,
    publisher_name VARCHAR(255) NOT NULL,
    publisher_city VARCHAR(100) NOT NULL
);

CREATE TABLE books (
    book_id INTEGER PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    author_name VARCHAR(255) NOT NULL,
    publisher_id INTEGER NOT NULL REFERENCES publishers(publisher_id)
);

INSERT INTO publishers VALUES (1, 'Северная книга', 'Сургут');
INSERT INTO books VALUES
    (1, 'Рассказы о реке', 'Алексей Белов', 1),
    (2, 'Вдоль берега', 'Марина Зорина', 1);

SELECT b.book_id, b.title, b.author_name, p.publisher_name, p.publisher_city
FROM books b
JOIN publishers p ON p.publisher_id = b.publisher_id
ORDER BY b.book_id;

-- 2. Результаты заездов
-- (race_id, driver_id) → car_model, finish_time
-- car_model → car_manufacturer
-- Значит, (race_id, driver_id) → car_model → car_manufacturer.
-- Гонщик может выступать в разных заездах на разных моделях.
-- Модель не определяет заезд и гонщика. Сведения о производителе
-- повторялись бы при каждом старте этой модели, что нарушает 3НФ.

CREATE TABLE car_models (
    car_model VARCHAR(100) PRIMARY KEY,
    car_manufacturer VARCHAR(100) NOT NULL
);

CREATE TABLE race_results (
    race_id INTEGER,
    driver_id INTEGER,
    car_model VARCHAR(100) NOT NULL REFERENCES car_models(car_model),
    finish_time TIME NOT NULL,
    PRIMARY KEY (race_id, driver_id)
);

INSERT INTO car_models VALUES ('Cayman', 'Porsche'), ('Supra', 'Toyota');
INSERT INTO race_results VALUES
    (1, 7, 'Cayman', '00:02:14'),
    (1, 8, 'Supra',  '00:02:18'),
    (2, 8, 'Cayman', '00:02:11');

SELECT r.race_id, r.driver_id, r.car_model, m.car_manufacturer, r.finish_time
FROM race_results r
JOIN car_models m ON m.car_model = r.car_model
ORDER BY r.race_id, r.driver_id;

-- 3*. Переговорные комнаты
-- (booking_time, room_name) → event_name
-- event_name → event_type
-- event_type → room_name
-- По условию у каждого мероприятия один тип. Поэтому время в паре
-- с комнатой или названием мероприятия определяет всю строку.
-- Время с типом тоже образует ключ, поскольку тип определяет комнату.
-- Сам по себе тип не определяет ни время, ни название. Он не суперключ,
-- и зависимость event_type → room_name нарушает НФБК. Аналогично название
-- определяет тип, но одно и то же мероприятие может проходить неоднократно.
-- Выносим обе зависимости. В каждой таблице определитель теперь ключ.
-- В PostgreSQL для даты со временем используем TIMESTAMP.

CREATE TABLE event_types (
    event_type VARCHAR(50) PRIMARY KEY,
    room_name VARCHAR(100) NOT NULL
);

CREATE TABLE events (
    event_name VARCHAR(255) PRIMARY KEY,
    event_type VARCHAR(50) NOT NULL REFERENCES event_types(event_type)
);

CREATE TABLE bookings (
    booking_time TIMESTAMP,
    event_name VARCHAR(255) REFERENCES events(event_name),
    PRIMARY KEY (booking_time, event_name)
);

-- Расписание восстанавливается по двум внешним ключам.
CREATE VIEW schedule AS
SELECT b.booking_time, t.room_name, b.event_name, e.event_type
FROM bookings b
JOIN events e ON e.event_name = b.event_name
JOIN event_types t ON t.event_type = e.event_type;

INSERT INTO event_types VALUES ('Презентация', 'Зал №1'), ('Встреча', 'Зал №2');
INSERT INTO events VALUES
    ('Показ проекта', 'Презентация'),
    ('Планёрка', 'Встреча'),
    ('Показ макета', 'Презентация');
INSERT INTO bookings VALUES
    ('2026-10-12 10:00', 'Показ проекта'),
    ('2026-10-12 10:00', 'Планёрка'),
    ('2026-10-12 11:00', 'Показ макета');

SELECT * FROM schedule ORDER BY booking_time, room_name;

-- После декомпозиции время и комната находятся в разных таблицах.
-- Проверка на двойное бронирование должна вернуть ноль строк.
-- Для автоматического запрета конфликтов при записи см. 11_room_check.sql.
SELECT booking_time, room_name, COUNT(*) AS conflicts
FROM schedule
GROUP BY booking_time, room_name
HAVING COUNT(*) > 1;

COMMIT;
