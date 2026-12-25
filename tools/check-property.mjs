import { spawnSync } from "node:child_process";

const targets = ["native", "js", "wasm", "wasm-gc"];
const alphabet = [
  " ", "-", "_", "|", "/", "\\", "+", "<", ">", "o", "O", "#",
  "┌", "┐", "└", "┘", "─", "│", "╭", "╮", "╰", "╯", "中", "文", "🙂",
  "e", "́", "\n",
];

function next(state) {
  let value = state >>> 0;
  value ^= value << 13;
  value ^= value >>> 17;
  value ^= value << 5;
  return [value >>> 0, value >>> 0];
}

function generatedInputs() {
  const inputs = [
    "",
    "-->",
    "┌──┐\n│ 中🙂 │\n└──┘",
    "A--->B\n  │\n  ▼",
    "\u0001\u0002 invalid control",
  ];
  let state = 0x6c656c6e;
  for (let caseIndex = 0; caseIndex < 24; caseIndex += 1) {
    let text = "";
    const length = 1 + (caseIndex * 17) % 96;
    for (let i = 0; i < length; i += 1) {
      [state, state] = next(state);
      text += alphabet[state % alphabet.length];
    }
    inputs.push(text);
  }
  return inputs;
}

function render(target, input) {
  const result = spawnSync(
    "moon",
    ["run", "--target", target, "verification", "--", input],
    { encoding: "utf8", maxBuffer: 16 * 1024 * 1024 },
  );
  if (result.error) throw result.error;
  if (result.status !== 0) {
    throw new Error(`${target} failed\n${result.stdout}\n${result.stderr}`);
  }
  return result.stdout;
}

const rows = [];
for (const [index, input] of generatedInputs().entries()) {
  const outputs = targets.map((target) => render(target, input));
  const expected = outputs[0];
  const mismatches = targets.filter((target, targetIndex) => outputs[targetIndex] !== expected);
  if (mismatches.length) {
    throw new Error(`Backend mismatch at case ${index}: ${mismatches.join(", ")}`);
  }
  rows.push({ index, utf16_length: input.length, output_length: expected.length });
}
console.log(JSON.stringify({
  schema: "cellnib.property.backends.v1",
  targets,
  cases: rows,
}, null, 2));
