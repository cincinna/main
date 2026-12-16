-- Практика 10. Первая и вторая нормальные формы

BEGIN;

-- 1. Проекты и сотрудники
-- В team_members строка «Алексеев, Борисов, Васильева» объединяла три участия.
-- Для поиска сотрудника пришлось бы разбирать строку. В 1НФ одному участию
-- соответствует одна строка. У тёзок разные employee_id.

CREATE TABLE projects (
    project_id INTEGER PRIMARY KEY,
    project_name VARCHAR(255) NOT NULL
);

CREATE TABLE employees (
    employee_id INTEGER PRIMARY KEY,
    employee_name VARCHAR(255) NOT NULL
);

CREATE TABLE project_members (
    project_id INTEGER REFERENCES projects(project_id),
    employee_id INTEGER REFERENCES employees(employee_id),
    PRIMARY KEY (project_id, employee_id)
);

INSERT INTO projects VALUES (1, 'Обновление каталога'), (2, 'Личный кабинет');
INSERT INTO employees VALUES (1, 'Алексеев'), (2, 'Борисов'), (3, 'Васильева');
INSERT INTO project_members VALUES (1, 1), (1, 2), (1, 3), (2, 3);

SELECT p.project_name, e.employee_name
FROM project_members m
JOIN projects p ON p.project_id = m.project_id
JOIN employees e ON e.employee_id = m.employee_id
ORDER BY p.project_id, e.employee_id;

-- 2. Аренда оборудования
-- Ключ исходной таблицы (client_id, equipment_id) определяет все поля.
-- Минимальные зависимости по условию
-- client_id → client_name, client_email
-- equipment_id → equipment_name
-- (client_id, equipment_id) → rental_date
-- Первые две зависимости частичные. Например, имя клиента приходилось бы
-- менять в каждой его аренде. Выносим клиентов и оборудование в справочники.
-- Сохраняем ограничение задачи об одной записи на пару клиент–оборудование.

CREATE TABLE clients (
    client_id INTEGER PRIMARY KEY,
    client_name VARCHAR(255) NOT NULL,
    client_email VARCHAR(255) NOT NULL
);

CREATE TABLE equipment (
    equipment_id INTEGER PRIMARY KEY,
    equipment_name VARCHAR(255) NOT NULL
);

CREATE TABLE equipment_rentals (
    client_id INTEGER REFERENCES clients(client_id),
    equipment_id INTEGER REFERENCES equipment(equipment_id),
    rental_date DATE NOT NULL,
    PRIMARY KEY (client_id, equipment_id)
);

INSERT INTO clients VALUES (1, 'Полина Орлова', 'orlova@example.org');
INSERT INTO equipment VALUES (1, 'Проектор'), (2, 'Экран');
INSERT INTO equipment_rentals VALUES (1, 1, '2026-09-10'), (1, 2, '2026-09-11');

SELECT c.client_name, c.client_email, e.equipment_name, r.rental_date
FROM equipment_rentals r
JOIN clients c ON c.client_id = r.client_id
JOIN equipment e ON e.equipment_id = r.equipment_id
ORDER BY r.rental_date;

-- 3*. Оценки по заданиям
-- 3.1. В assignments_and_grades хранится целая группа пар «задание — балл».
-- Для этой задачи единица учёта — результат студента за одно задание.
-- 3.2. Промежуточная схема в 1НФ
-- results(student_id, course_id, assignment_no, student_name, course_professor, grade)
-- PK (student_id, course_id, assignment_no). Нумерация заданий внутри курса.
-- Например, оценки 85 и 92 дают две строки с разными номерами заданий.
-- 3.3. Проверка 2НФ
-- student_id → student_name, course_id → course_professor. Это части ключа.
-- (student_id, course_id, assignment_no) → grade. Здесь нужен весь ключ.
-- 3.4. Выносим данные о курсе и студенте, отдельно храним задания курса.
-- Зачисление сохраняется, даже если у студента ещё нет оценок.

CREATE TABLE students (
    student_id INTEGER PRIMARY KEY,
    student_name VARCHAR(255) NOT NULL
);

CREATE TABLE courses (
    course_id INTEGER PRIMARY KEY,
    course_professor VARCHAR(255) NOT NULL
);

CREATE TABLE enrollments (
    student_id INTEGER REFERENCES students(student_id),
    course_id INTEGER REFERENCES courses(course_id),
    PRIMARY KEY (student_id, course_id)
);

CREATE TABLE assignments (
    course_id INTEGER REFERENCES courses(course_id),
    assignment_no INTEGER,
    assignment_name VARCHAR(150) NOT NULL,
    PRIMARY KEY (course_id, assignment_no)
);

CREATE TABLE student_grades (
    student_id INTEGER,
    course_id INTEGER,
    assignment_no INTEGER,
    grade INTEGER NOT NULL,
    PRIMARY KEY (student_id, course_id, assignment_no),
    FOREIGN KEY (student_id, course_id) REFERENCES enrollments(student_id, course_id),
    FOREIGN KEY (course_id, assignment_no) REFERENCES assignments(course_id, assignment_no)
);

INSERT INTO students VALUES (1, 'Елена Белова'), (2, 'Антон Серов');
INSERT INTO courses VALUES (10, 'Ирина Волкова');
INSERT INTO enrollments VALUES (1, 10), (2, 10);
INSERT INTO assignments VALUES (10, 1, 'Тест'), (10, 2, 'Контрольная'), (10, 3, 'Эссе');
INSERT INTO student_grades VALUES (1, 10, 1, 85), (1, 10, 2, 92), (1, 10, 3, 88);

-- Восстанавливаем плоскую таблицу из пункта 3.2 без хранения повторных ФИО.
SELECT g.student_id, g.course_id, g.assignment_no, s.student_name,
       c.course_professor, a.assignment_name, g.grade
FROM student_grades g
JOIN students s ON s.student_id = g.student_id
JOIN courses c ON c.course_id = g.course_id
JOIN assignments a ON a.course_id = g.course_id AND a.assignment_no = g.assignment_no
ORDER BY g.student_id, g.course_id, g.assignment_no;

COMMIT;
