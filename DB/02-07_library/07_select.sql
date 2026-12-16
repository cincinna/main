-- Практика 7. Выполнять в базе библиотеки после 03-05_library.sql.

-- 1. Весь список читателей с номером билета, ФИО и телефоном
SELECT * FROM readers ORDER BY reader_id;

-- 2. Краткий каталог
SELECT title, publication_year FROM books;

-- 3. XIX век начинается в 1801 году и заканчивается в 1900 году.
SELECT title, publication_year
FROM books
WHERE publication_year BETWEEN 1801 AND 1900;

-- 4. Книги советского периода по границам из задания
SELECT title, publication_year
FROM books
WHERE publication_year BETWEEN 1917 AND 1991;

-- 5. Читатель с новым номером телефона
SELECT * FROM readers
WHERE phone = '+7-900-444-55-67';

-- 6. Фрагмент «ов» в любом месте ФИО
SELECT * FROM readers
WHERE full_name LIKE '%ов%'
ORDER BY reader_id;

-- 7. Книги, которые ещё на руках
SELECT * FROM loans
WHERE actual_return_date IS NULL
ORDER BY loan_id;

-- 8. Алфавитный каталог
SELECT title, publication_year
FROM books
ORDER BY title, publication_year;

-- 9. Сначала ближайший плановый возврат
SELECT loan_id, reader_id, book_isbn, due_date
FROM loans
WHERE actual_return_date IS NULL
ORDER BY due_date, loan_id;

-- 10. Три самые старые книги. При равном годе сортируем по названию.
SELECT title, publication_year
FROM books
ORDER BY publication_year, title
LIMIT 3;
