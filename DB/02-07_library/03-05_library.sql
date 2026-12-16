-- Практика 3–5. Библиотека. Выполнить один раз в пустой базе.
-- 1. Реляционная схема по диаграмме из работы 2
-- readers     (reader_id PK, full_name, phone UNIQUE)
-- books       (isbn PK, title, publication_year)
-- authors     (author_id PK, full_name)
-- book_authors(book_isbn FK → books.isbn, author_id FK → authors.author_id)
--             Составной PK (book_isbn, author_id).
-- loans       (loan_id PK, reader_id FK → readers.reader_id, book_isbn FK → books.isbn,
--              loan_date, due_date, actual_return_date)

BEGIN;

-- 2. Создание таблиц
-- Номер читательского билета выдаётся автоматически.
CREATE TABLE readers (
    reader_id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL CHECK (btrim(full_name) <> ''),
    phone VARCHAR(20) NOT NULL UNIQUE CHECK (btrim(phone) <> '')
);

-- В учебной библиотеке каждому ISBN соответствует один экземпляр.
CREATE TABLE books (
    isbn VARCHAR(17) PRIMARY KEY CHECK (btrim(isbn) <> ''),
    title VARCHAR(200) NOT NULL CHECK (btrim(title) <> ''),
    publication_year INTEGER NOT NULL
        CHECK (publication_year BETWEEN 1 AND EXTRACT(YEAR FROM CURRENT_DATE))
);

-- Разные авторы могут быть полными тёзками.
CREATE TABLE authors (
    author_id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL CHECK (btrim(full_name) <> '')
);

-- Одна строка на каждого соавтора книги.
CREATE TABLE book_authors (
    book_isbn VARCHAR(17) REFERENCES books(isbn),
    author_id INTEGER REFERENCES authors(author_id),
    PRIMARY KEY (book_isbn, author_id)
);

-- Выдача связывает читателя с книгой и хранит сроки возврата.
CREATE TABLE loans (
    loan_id SERIAL PRIMARY KEY,
    reader_id INTEGER NOT NULL REFERENCES readers(reader_id),
    book_isbn VARCHAR(17) NOT NULL REFERENCES books(isbn),
    loan_date DATE NOT NULL,
    due_date DATE NOT NULL,
    actual_return_date DATE,
    CHECK (due_date >= loan_date),
    CHECK (actual_return_date IS NULL OR actual_return_date >= loan_date)
);

-- Для каждой книги допускается только одна незакрытая выдача.
-- После возврата запись остаётся в истории и перестаёт входить в индекс.
CREATE UNIQUE INDEX one_open_loan_per_book ON loans (book_isbn)
WHERE actual_return_date IS NULL;

-- 3. Начальные данные. В новых таблицах номера начинаются с 1.
INSERT INTO readers (full_name, phone) VALUES
    ('Анна Петрова',    '+7-900-111-22-33'),
    ('Иван Соколов',    '+7-900-222-33-44'),
    ('Мария Ким',       '+7-900-333-44-55'),
    ('Олег Васильев',   '+7-900-444-55-66'),
    ('Тестовый читатель', '+7-900-555-66-77');

INSERT INTO books (isbn, title, publication_year) VALUES
    ('978-5-17-118366-8', 'Мастер и Маргарита',        1967),
    ('978-5-389-06256-6', 'Преступление и наказание',  1866),
    ('978-5-04-116716-3', 'Война и мир',               1869),
    ('978-5-699-12014-7', 'Золотой теленок',           1931),
    ('978-5-389-03713-7', 'Пикник на обочине',         1972);

INSERT INTO authors (full_name) VALUES
    ('Михаил Булгаков'), ('Федор Достоевский'), ('Лев Толстой'),
    ('Илья Ильф'), ('Евгений Петров'),
    ('Аркадий Стругацкий'), ('Борис Стругацкий');

INSERT INTO book_authors (book_isbn, author_id) VALUES
    ('978-5-17-118366-8', 1),
    ('978-5-389-06256-6', 2),
    ('978-5-04-116716-3', 3),
    ('978-5-699-12014-7', 4), ('978-5-699-12014-7', 5),
    ('978-5-389-03713-7', 6), ('978-5-389-03713-7', 7);

-- «Пикник на обочине» сначала взяла Мария, после возврата книгу получил Иван.
INSERT INTO loans (reader_id, book_isbn, loan_date, due_date, actual_return_date) VALUES
    (3, '978-5-389-03713-7', '2026-09-01', '2026-09-15', '2026-09-12'),
    (1, '978-5-17-118366-8', '2026-09-03', '2026-09-17', '2026-09-15'),
    (4, '978-5-699-12014-7', '2026-09-06', '2026-09-20', '2026-09-21'),
    (2, '978-5-389-03713-7', '2026-09-14', '2026-09-28', NULL),
    (1, '978-5-04-116716-3', '2026-09-16', '2026-10-07', NULL),
    (1, '978-5-389-06256-6', '2026-09-18', '2026-10-02', NULL);

-- 4. Изменение и удаление
UPDATE readers
SET phone = '+7-900-444-55-67'
WHERE phone = '+7-900-444-55-66';

UPDATE loans
SET actual_return_date = '2026-09-25'
WHERE loan_id = 4 AND actual_return_date IS NULL;

DELETE FROM readers
WHERE phone = '+7-900-555-66-77'
  AND NOT EXISTS (SELECT 1 FROM loans WHERE loans.reader_id = readers.reader_id);

COMMIT;

-- Проверка. Должно быть 6 выдач, из них 4 завершены и 2 активны.
SELECT COUNT(*) AS all_loans, COUNT(actual_return_date) AS returned,
       COUNT(*) - COUNT(actual_return_date) AS active
FROM loans;

-- Вывод. Внешние ключи в loans реализуют две связи 1:M с readers и books.
-- Два внешних ключа в book_authors реализуют связь M:N книг и авторов.
-- Составной первичный ключ запрещает дважды записать одну пару «книга — автор».
