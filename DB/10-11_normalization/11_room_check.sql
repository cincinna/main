-- Дополнение к заданию 11.3. Выполнить после 11_3nf_bcnf.sql.
-- Пример для небольшой учебной базы при READ COMMITTED.
-- Одного UNIQUE на bookings недостаточно. Два разных мероприятия могут
-- попасть в одну комнату. Проверяем также изменения типа и самой комнаты.

BEGIN;

CREATE FUNCTION check_room_slot() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    -- Сериализуем проверки расписания. Блокировка снимается в конце транзакции.
    PERFORM pg_advisory_xact_lock(11003);

    IF EXISTS (
        SELECT 1 FROM schedule
        GROUP BY booking_time, room_name
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'На это время комната уже занята' USING ERRCODE = '23505';
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER check_bookings AFTER INSERT OR UPDATE ON bookings
FOR EACH STATEMENT EXECUTE FUNCTION check_room_slot();

CREATE TRIGGER check_events AFTER UPDATE ON events
FOR EACH STATEMENT EXECUTE FUNCTION check_room_slot();

CREATE TRIGGER check_types AFTER UPDATE ON event_types
FOR EACH STATEMENT EXECUTE FUNCTION check_room_slot();

COMMIT;

-- Для отдельной проверки выполнить строку ниже. Ожидается ошибка 23505.
-- INSERT INTO bookings VALUES ('2026-10-12 10:00', 'Показ макета');
