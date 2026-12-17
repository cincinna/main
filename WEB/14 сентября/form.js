const form = document.querySelector("form");
const dialog = document.querySelector("dialog");
const draft = document.getElementById("draft");
const copy = document.getElementById("copy");

form.addEventListener("submit", (event) => {
  event.preventDefault();
  const data = new FormData(form);
  const name = data.get("name").trim();
  const phone = data.get("phone").trim();
  const question = data.get("question").trim();
  if (!question) {
    form.elements.question.focus();
    return;
  }
  draft.value = name + "\n" + phone + "\n\n" + question;
  copy.textContent = "Скопировать";
  dialog.showModal();
});

copy.addEventListener("click", async () => {
  try {
    await navigator.clipboard.writeText(draft.value);
    copy.textContent = "Скопировано";
  } catch {
    draft.select();
    copy.textContent = "Нажмите Ctrl+C";
  }
});

document.getElementById("close").onclick = () => dialog.close();
