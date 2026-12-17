const byId = id => document.getElementById(id);
const titleInput = byId("title");
const list = byId("list");
const mobile = window.matchMedia("(max-width: 820px)");
const { Editor, StarterKit, TextStyle, Color, FontSize, Highlight, TextAlign } = Tiptap;
let notes = [];
let visible = [];
let current = null;
let editor = null;
let zoom = 100;
let loaded = false;
let busy = false;

// Список и поиск. Для предпросмотра берём обычный текст, без разметки.
function plainText(node) {
  if (node.type === "text") return node.text;
  const separator = node.type === "paragraph" ? "" : " ";
  return (node.content || []).map(plainText).join(separator);
}

function displayTitle(note) {
  return note.title.trim() || "Без названия";
}

function element(tag, text) {
  const item = document.createElement(tag);
  item.textContent = text;
  return item;
}

function capitalize(text) {
  return text[0].toUpperCase() + text.slice(1);
}

function renderList() {
  const query = byId("search").value.trim().toLowerCase();
  const order = byId("sort").value;
  visible = notes.filter(note => {
    const text = displayTitle(note) + " " + plainText(note.content);
    return text.toLowerCase().includes(query);
  });

  visible.sort((a, b) => {
    if (order === "abc") return displayTitle(a).localeCompare(displayTitle(b), "ru");
    const difference = new Date(a.date) - new Date(b.date) || a.id - b.id;
    return order === "old" ? difference : -difference;
  });

  const fragment = document.createDocumentFragment();
  let group = "";
  for (const note of visible) {
    const date = new Date(note.date);
    const month = capitalize(date.toLocaleDateString("ru", { month: "long" }));
    const heading = order === "abc" ? "По алфавиту" : month + " " + date.getFullYear();
    if (group !== heading) {
      group = heading;
      fragment.append(element("h2", group));
    }

    const row = document.createElement("button");
    row.className = "note";
    row.setAttribute("aria-current", note === current);
    row.title = displayTitle(note);
    const time = document.createElement("time");
    time.dateTime = note.date;
    time.title = date.toLocaleDateString("ru");
    time.append(element("span", date.getDate()), date.toLocaleDateString("ru", { weekday: "short" }));

    const snippet = document.createElement("div");
    snippet.className = "snippet";
    const text = plainText(note.content).trim();
    snippet.append(element("strong", displayTitle(note)), element("small", text || "Нет текста"));
    row.append(time, snippet);
    row.onclick = () => openNote(note);
    fragment.append(row);
  }
  if (!visible.length) {
    fragment.append(element("p", query ? "Ничего не найдено" : "Список пуст"));
  }
  const position = list.scrollTop;
  list.replaceChildren(fragment);
  list.scrollTop = position;
  const index = visible.indexOf(current);
  byId("back").disabled = index <= 0;
  byId("next").disabled = !visible.length || index === visible.length - 1;
}

// Сохранение. Пока запрос выполняется, новые изменения остаются в очереди.
const pending = new Set();
let saving = false;
let timer;

function statusMessage(message, retry = false) {
  byId("status").textContent = message;
  byId("retry").hidden = !retry;
}

function changed() {
  pending.add(current);
  renderList();
  if (!serverMode) return save();
  statusMessage("Сохранение…");
  clearTimeout(timer);
  timer = setTimeout(save, 350);
}

async function save() {
  if (saving || pending.size === 0) return;
  saving = true;
  try {
    while (pending.size) {
      const [note] = pending;
      pending.delete(note);
      try {
        await storage.update(note, notes);
      } catch {
        if (notes.includes(note)) pending.add(note);
        statusMessage("Не сохранено", true);
        return;
      }
    }
    statusMessage("Сохранено");
  } finally {
    saving = false;
  }
}

byId("retry").onclick = () => loaded ? save() : start();
document.addEventListener("visibilitychange", () => {
  if (document.hidden) save();
});
window.addEventListener("beforeunload", event => {
  if (saving || pending.size) {
    event.preventDefault();
    event.returnValue = true;
  }
});

// Редактирование заголовка и текста
function resizeTitle() {
  titleInput.style.height = "auto";
  titleInput.style.height = titleInput.scrollHeight + "px";
}

titleInput.oninput = () => {
  current.title = titleInput.value;
  resizeTitle();
  changed();
};

titleInput.onkeydown = event => {
  if (event.key === "Enter") {
    event.preventDefault();
    editor.commands.focus("start");
  }
};

function openNote(note) {
  if (busy) return;
  if (mobile.matches) togglePanel(false);
  if (current === note && note) return;
  save();
  current = note || null;
  // Свой экземпляр редактора для каждой открытой записи изолирует историю Ctrl+Z.
  if (editor) editor.destroy();
  editor = null;
  byId("paper").hidden = !current;
  byId("empty").hidden = Boolean(current);
  byId("delete").disabled = !current;
  document.querySelector(".toolbar").inert = !current;
  renderList();
  if (!current) return;

  const date = new Date(current.date);
  byId("date").dateTime = current.date;
  byId("date").textContent = capitalize(date.toLocaleDateString("ru", {
    weekday: "long", day: "numeric", month: "long", year: "numeric"
  }));
  titleInput.value = current.title;
  resizeTitle();
  byId("scroll").scrollTop = 0;
  list.querySelector('[aria-current="true"]')?.scrollIntoView({ block: "nearest" });

  editor = new Editor({
    element: byId("editor"),
    extensions: [
      StarterKit.configure({ link: false }),
      TextStyle, Color, FontSize, Highlight,
      TextAlign.configure({ types: ["paragraph", "heading"] })
    ],
    content: current.content,
    editorProps: { attributes: { "aria-label": "Текст заметки", role: "textbox" } },
    onUpdate({ editor }) {
      note.content = editor.getJSON();
      changed();
      updateTools();
    },
    onSelectionUpdate: updateTools
  });
  updateTools();
}

// Все кнопки применяют действие к выделенному тексту или текущему абзацу.
const commands = {
  bold: chain => chain.toggleBold(),
  italic: chain => chain.toggleItalic(),
  underline: chain => chain.toggleUnderline(),
  highlight: chain => chain.toggleHighlight(),
  bulletList: chain => chain.toggleBulletList(),
  orderedList: chain => chain.toggleOrderedList(),
  heading1: chain => chain.toggleHeading({ level: 1 }),
  heading2: chain => chain.toggleHeading({ level: 2 }),
  left: chain => chain.setTextAlign("left"),
  center: chain => chain.setTextAlign("center"),
  right: chain => chain.setTextAlign("right")
};

const buttons = document.querySelectorAll("[data-tool]");
for (const button of buttons) {
  button.onmousedown = event => event.preventDefault();
  button.onclick = () => commands[button.dataset.tool](editor.chain().focus()).run();
}

function updateTools() {
  if (!editor) return;
  for (const button of buttons) {
    const tool = button.dataset.tool;
    let active;
    if (tool.startsWith("heading")) {
      active = editor.isActive("heading", { level: Number(tool.at(-1)) });
    } else if (["left", "center", "right"].includes(tool)) {
      active = editor.isActive({ textAlign: tool });
    } else {
      active = editor.isActive(tool);
    }
    button.setAttribute("aria-pressed", active);
  }
  const style = editor.getAttributes("textStyle");
  byId("size").value = (parseInt(style.fontSize) || 12) + " pt";
  byId("color").parentElement.style.setProperty("--selected-color", style.color || "currentColor");
}

byId("size").onchange = event => {
  editor.chain().focus().setFontSize(parseInt(event.target.value) + "pt").run();
};
byId("color").onchange = event => editor.chain().focus().setColor(event.target.value).run();

// Добавление, удаление и навигация
async function addNote() {
  if (busy || !loaded) return;
  busy = true;
  try {
    const note = await storage.create(notes);
    notes.unshift(note);
    byId("search").value = "";
    busy = false;
    openNote(note);
    titleInput.focus();
    if (!pending.size) statusMessage("Создано");
  } catch {
    statusMessage("Не удалось создать заметку");
  } finally {
    busy = false;
  }
}

byId("create").onclick = addNote;
byId("first").onclick = addNote;
byId("back").onclick = () => openNote(visible[visible.indexOf(current) - 1]);
byId("next").onclick = () => openNote(visible[visible.indexOf(current) + 1]);

byId("search").oninput = byId("sort").onchange = () => {
  renderList();
  list.scrollTop = 0;
};

byId("delete").onclick = () => {
  if (busy || !current) return;
  byId("deleteTitle").textContent = displayTitle(current);
  byId("confirm").returnValue = "";
  byId("confirm").showModal();
};

byId("confirm").onclose = async () => {
  if (byId("confirm").returnValue !== "ok") return;
  busy = true;
  const note = current;
  const i = visible.indexOf(note);
  const neighbor = visible[i + 1] || visible[i - 1];
  try {
    await storage.remove(note.id, notes);
    pending.delete(note);
    notes = notes.filter(n => n !== note);
    busy = false;
    if (!neighbor) byId("search").value = "";
    openNote(neighbor || notes[0]);
    if (!pending.size) statusMessage("Удалено");
    else save();
  } catch {
    statusMessage("Не удалось удалить заметку");
  } finally {
    busy = false;
  }
};

// Вид, масштаб и настройки
function togglePanel(show) {
  document.body.classList.toggle("panel-hidden", !show);
  byId("menu").setAttribute("aria-expanded", show);
  resizeTitle();
}

byId("menu").onclick = () => togglePanel(document.body.classList.contains("panel-hidden"));
mobile.onchange = () => togglePanel(!mobile.matches);
window.onresize = resizeTitle;

function setZoom(value) {
  zoom = Math.min(160, Math.max(70, value));
  byId("paper").style.zoom = zoom + "%";
  byId("reset").textContent = zoom + "%";
  byId("minus").disabled = zoom === 70;
  byId("plus").disabled = zoom === 160;
  resizeTitle();
}
byId("minus").onclick = () => setZoom(zoom - 10);
byId("plus").onclick = () => setZoom(zoom + 10);
byId("reset").onclick = () => setZoom(100);

byId("expand").onclick = () => {
  const expanded = document.body.classList.toggle("expanded");
  const button = byId("expand");
  button.querySelector("use").setAttribute("href", expanded ? "#Minimize2" : "#Maximize2");
  button.title = expanded ? "Свернуть редактор" : "Развернуть редактор";
  button.setAttribute("aria-label", button.title);
  resizeTitle();
};

byId("settings").onclick = () => byId("prefs").showModal();
byId("storageMode").textContent = serverMode
  ? "Заметки сохраняются на сервере в PostgreSQL."
  : "Заметки сохраняются в этом браузере на этом устройстве.";
byId("dark").onchange = () => document.body.classList.toggle("dark", byId("dark").checked);
byId("preview").onchange = () => document.body.classList.toggle("compact", !byId("preview").checked);

async function start() {
  byId("create").disabled = true;
  byId("delete").disabled = true;
  byId("back").disabled = byId("next").disabled = true;
  document.querySelector(".toolbar").inert = true;
  togglePanel(!mobile.matches);
  try {
    notes = await storage.load();
    renderList();
    openNote(visible[0]);
    loaded = true;
    byId("create").disabled = false;
    statusMessage("");
  } catch {
    statusMessage("Не удалось открыть заметки", true);
  }
}
start();
