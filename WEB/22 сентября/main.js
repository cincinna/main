const sizes = [
  { width: 50, height: 40 },
  { width: 90, height: 140 },
  { width: 120, height: 80 },
  { width: 70, height: 180 },
  { width: 100, height: 100 },
  { width: 140, height: 60 }
];

const root = document.getElementById("root");

for (let i = 0; i < sizes.length; i++) {
  const size = sizes[i];
  const block = document.createElement("div");

  block.style.width = size.width + "px";
  block.style.height = size.height + "px";

  // Подпись выводится под блоком и не влияет на его размеры.
  block.dataset.size = size.width + " × " + size.height;
  root.appendChild(block);
}
