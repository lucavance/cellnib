// SPDX-License-Identifier: Apache-2.0
import { toSvg } from "../_build/js/release/build/browser/browser.js";
import box from "../verification/fixtures/box-arrow.bob" with { type: "text" };

const examples = {
  box,
  pipeline: [
    "+-----+    +------+    +-----+",
    "| Src +--->| Core +--->| SVG |",
    "+-----+    +------+    +-----+",
  ].join("\n"),
  branch: [
    "         +----> A",
    "         |",
    "Start ---+",
    "         |",
    "         +----> B",
  ].join("\n"),
};

const source = document.getElementById("source");
const example = document.getElementById("example");
const image = document.getElementById("image");
const dimensions = document.getElementById("dimensions");
const download = document.getElementById("download");
let currentUrl;

function render() {
  const svg = toSvg(source.value);
  const root = new DOMParser().parseFromString(svg, "image/svg+xml").documentElement;
  const width = Number(root.getAttribute("width"));
  const height = Number(root.getAttribute("height"));
  const previousUrl = currentUrl;
  currentUrl = URL.createObjectURL(new Blob([svg], { type: "image/svg+xml;charset=utf-8" }));
  image.style.width = (width * 2.5) + "px";
  image.src = currentUrl;
  dimensions.value = width + " × " + height;
  download.href = currentUrl;
  if (previousUrl) URL.revokeObjectURL(previousUrl);
}

function resetExample() {
  source.value = examples[example.value];
  render();
}

source.addEventListener("input", render);
example.addEventListener("change", resetExample);
document.getElementById("reset").addEventListener("click", resetExample);
resetExample();
