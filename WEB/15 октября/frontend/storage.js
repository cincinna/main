const serverMode = document.documentElement.dataset.storage === "server";
const localKey = "web-notes-v1";

// В серверном режиме все операции идут на тот же адрес, что и страница.
async function request(path, method = "GET", data) {
  const response = await fetch(path, {
    method,
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data)
  });
  if (!response.ok) throw new Error("Ошибка запроса " + response.status);
  if (response.status !== 204) return response.json();
}

const storage = {
  async load() {
    if (serverMode) return request("/notes");
    const saved = localStorage.getItem(localKey);
    return saved === null ? exampleNotes() : JSON.parse(saved);
  },

  async create(notes) {
    const draft = {
      title: "",
      content: { type: "doc", content: [{ type: "paragraph" }] }
    };
    if (serverMode) return request("/notes", "POST", draft);

    const note = { ...draft, id: Date.now(), date: new Date().toISOString() };
    localStorage.setItem(localKey, JSON.stringify([note, ...notes]));
    return note;
  },

  async update(note, notes) {
    if (serverMode) return request("/notes/" + note.id, "PUT", note);
    localStorage.setItem(localKey, JSON.stringify(notes));
  },

  async remove(id, notes) {
    if (serverMode) return request("/notes/" + id, "DELETE");
    const remaining = notes.filter(item => item.id !== id);
    localStorage.setItem(localKey, JSON.stringify(remaining));
  }
};
