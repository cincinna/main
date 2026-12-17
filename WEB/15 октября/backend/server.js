const http = require("node:http");
const fs = require("node:fs/promises");
const path = require("node:path");
const db = require("./db");

const port = Number(process.env.PORT || 3001);
const files = {
  "/": "index.html",
  "/index.html": "index.html",
  "/style.css": "style.css",
  "/examples.js": "examples.js",
  "/storage.js": "storage.js",
  "/main.js": "main.js",
  "/vendor/editor.min.js": "vendor/editor.min.js"
};

function json(res, code, data) {
  res.writeHead(code, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" });
  res.end(JSON.stringify(data));
}

async function readNote(req) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 1000000) throw new RangeError();
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString("utf8"));
}

async function handle(req, res) {
  const url = new URL(req.url, "http://127.0.0.1").pathname;
  const method = req.method;

  // Страницу и API обслуживает один сервер.
  if (method === "GET" && Object.hasOwn(files, url)) {
    const file = files[url];
    let text = await fs.readFile(path.join(__dirname, "../frontend", file), "utf8");
    const types = { ".css": "text/css", ".js": "text/javascript", ".html": "text/html" };
    if (file === "index.html") {
      text = text.replace('data-storage="local"', 'data-storage="server"');
    }
    res.writeHead(200, { "Content-Type": types[path.extname(file)] + "; charset=utf-8" });
    return res.end(text);
  }

  if (method === "GET" && url === "/notes") {
    return json(res, 200, await db.list());
  }

  const match = url.match(/^\/notes\/(\d+)$/);
  const id = match ? Number(match[1]) : null;
  const notFound = { error: "Заметка не найдена" };
  if (match && (!id || id > 2147483647)) return json(res, 404, notFound);

  if ((method === "POST" && url === "/notes") || (method === "PUT" && match)) {
    if (req.headers["content-type"]?.split(";")[0] !== "application/json") {
      return json(res, 415, { error: "Ожидается JSON" });
    }
    const note = await readNote(req);
    if (typeof note?.title !== "string" || note.title.length > 180 ||
        note.content?.type !== "doc" || !Array.isArray(note.content.content)) {
      return json(res, 400, { error: "Проверьте заголовок и текст заметки" });
    }
    if (method === "POST") return json(res, 201, await db.create(note));
    const updated = await db.update(id, note);
    return updated ? json(res, 200, updated) : json(res, 404, notFound);
  }

  if (method === "DELETE" && match) {
    if (!await db.remove(id)) return json(res, 404, notFound);
    res.writeHead(204);
    return res.end();
  }
  return json(res, 404, { error: "Страница не найдена" });
}

const server = http.createServer((req, res) => {
  handle(req, res).catch(error => {
    if (error instanceof SyntaxError) return json(res, 400, { error: "Неверный JSON" });
    if (error instanceof RangeError) return json(res, 413, { error: "Запись больше 1 МБ" });
    console.error(error.message);
    json(res, 500, { error: "Ошибка сервера" });
  });
});

db.init().then(() => {
  server.listen(port, "127.0.0.1", () => console.log("Заметки — http://127.0.0.1:" + port));
}).catch(error => {
  console.error("Не удалось открыть базу. Проверьте настройки PostgreSQL.", error.message);
  process.exitCode = 1;
});
