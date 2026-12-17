const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");

const host = "127.0.0.1";
const port = 3000;

const server = http.createServer((request, response) => {
  const pathname = request.url.split("?")[0];
  console.log(request.method, pathname);

  if (request.method !== "GET") {
    response.writeHead(405, { "Allow": "GET", "Content-Type": "text/plain; charset=utf-8" });
    response.end("Разрешён только метод GET");
    return;
  }

  let file;
  let type = "text/html";
  if (pathname === "/") {
    file = "main.html";
  } else if (pathname === "/second") {
    file = "second.html";
  } else if (pathname === "/style.css") {
    file = "style.css";
    type = "text/css";
  } else {
    response.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
    response.end("404 — Страница не найдена");
    return;
  }

  // Путь отсчитывается от папки server.js, где бы мы ни запустили Node.js.
  fs.readFile(path.join(__dirname, file), (error, data) => {
    if (error) {
      response.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
      response.end("Не удалось прочитать файл");
      return;
    }
    response.writeHead(200, { "Content-Type": type + "; charset=utf-8" });
    response.end(data);
  });
});

server.listen(port, host, () => {
  console.log("Сервер запущен. Откройте http://" + host + ":" + port);
});
