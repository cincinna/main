const { Pool } = require("pg");
const fs = require("node:fs/promises");
const path = require("node:path");
const exampleNotes = require("../frontend/examples");

// Имя пользователя и пароль берутся из переменных PGUSER и PGPASSWORD.
const pool = new Pool({ database: process.env.PGDATABASE || "web_notes" });

async function init() {
  const sql = await fs.readFile(path.join(__dirname, "init.sql"), "utf8");
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const result = await client.query("SELECT to_regclass('notes') AS existing");
    await client.query(sql);
    // Примеры добавляются только при создании таблицы, даже если позже удалить все записи.
    if (!result.rows[0].existing) {
      for (const note of exampleNotes()) {
        await client.query("INSERT INTO notes (title, content, date) VALUES ($1, $2, $3)",
          [note.title, note.content, note.date]);
      }
    }
    await client.query("COMMIT");
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}

async function list() {
  const result = await pool.query("SELECT * FROM notes ORDER BY date DESC, id DESC");
  return result.rows;
}

async function create(note) {
  const result = await pool.query(
    "INSERT INTO notes (title, content) VALUES ($1, $2) RETURNING *",
    [note.title, note.content]
  );
  return result.rows[0];
}

async function update(id, note) {
  const result = await pool.query(
    "UPDATE notes SET title = $1, content = $2 WHERE id = $3 RETURNING *",
    [note.title, note.content, id]
  );
  return result.rows[0];
}

async function remove(id) {
  const result = await pool.query("DELETE FROM notes WHERE id = $1", [id]);
  return result.rowCount;
}

module.exports = { init, list, create, update, remove };
