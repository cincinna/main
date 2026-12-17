-- Использовать в отдельной базе web_notes. Скрипт выполняется из db.js.
CREATE TABLE IF NOT EXISTS notes (
    id SERIAL PRIMARY KEY,
    title VARCHAR(180) NOT NULL DEFAULT '',
    content JSONB NOT NULL CHECK (jsonb_typeof(content) = 'object' AND content ? 'type' AND content->>'type' = 'doc'),
    date TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
