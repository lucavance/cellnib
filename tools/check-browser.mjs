import assert from "node:assert/strict";
import { createServer } from "node:http";
import { mkdir, mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join, normalize, relative } from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { setTimeout as sleep } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
const required = process.argv.includes("--required");

function chromePath() {
  for (const candidate of [
    process.env.CHROME_BIN,
    "google-chrome",
    "google-chrome-stable",
    "chromium",
    "chromium-browser",
  ]) {
    if (!candidate) continue;
    const result = spawnSync(candidate, ["--version"], { stdio: "ignore" });
    if (result.status === 0) return candidate;
  }
  return null;
}

const chrome = chromePath();
if (!chrome) {
  if (required) throw new Error("Google Chrome is required for browser E2E");
  console.log("SKIP: Google Chrome was not found");
  process.exit(0);
}

async function freePort() {
  const server = createServer();
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const port = server.address().port;
  await new Promise((resolve) => server.close(resolve));
  return port;
}

function serveDemo() {
  const server = createServer(async (request, response) => {
    const requested = decodeURIComponent((request.url || "/").split("?")[0]);
    const path = requested === "/" ? "/index.html" : requested;
    const file = normalize(join(root, "demo", path));
    if (relative(join(root, "demo"), file).startsWith("..")) {
      response.writeHead(403).end();
      return;
    }
    try {
      const body = await readFile(file);
      const type = file.endsWith(".html")
        ? "text/html; charset=utf-8"
        : file.endsWith(".css")
          ? "text/css; charset=utf-8"
          : "text/javascript; charset=utf-8";
      response.writeHead(200, { "content-type": type });
      response.end(body);
    } catch {
      response.writeHead(404).end();
    }
  });
  return new Promise((resolve) => {
    server.listen(0, "127.0.0.1", () => resolve({ server, port: server.address().port }));
  });
}

async function waitFor(url, predicate, timeout = 15000) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    try {
      const value = await (await fetch(url)).json();
      if (predicate(value)) return value;
    } catch {}
    await sleep(100);
  }
  throw new Error(`Timed out waiting for ${url}`);
}

class Cdp {
  constructor(url) {
    this.url = url;
    this.nextId = 0;
    this.pending = new Map();
    this.exceptions = [];
  }

  async connect() {
    this.socket = new WebSocket(this.url);
    this.socket.addEventListener("message", (event) => {
      const message = JSON.parse(event.data);
      if (message.method === "Runtime.exceptionThrown") this.exceptions.push(message.params.exceptionDetails);
      const pending = this.pending.get(message.id);
      if (!pending) return;
      clearTimeout(pending.timer);
      this.pending.delete(message.id);
      if (message.error) pending.reject(new Error(JSON.stringify(message.error)));
      else pending.resolve(message.result);
    });
    await new Promise((resolve, reject) => {
      this.socket.addEventListener("open", resolve, { once: true });
      this.socket.addEventListener("error", reject, { once: true });
    });
  }

  send(method, params = {}) {
    const id = ++this.nextId;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error("CDP timed out on " + method));
      }, 15000);
      this.pending.set(id, { resolve, reject, timer });
      this.socket.send(JSON.stringify({ id, method, params }));
    });
  }

  async evaluate(expression) {
    const result = await this.send("Runtime.evaluate", {
      expression,
      awaitPromise: true,
      returnByValue: true,
    });
    if (result.exceptionDetails) throw new Error(result.exceptionDetails.exception?.description ?? result.exceptionDetails.text);
    return result.result.value;
  }

  close() {
    this.socket?.close();
  }
}

async function waitValue(cdp, expression, predicate, timeout = 15000) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    const value = await cdp.evaluate(expression);
    if (predicate(value)) return value;
    await sleep(100);
  }
  throw new Error(`Timed out waiting for browser expression: ${expression}`);
}

const { toSvg, parseJson, parseMarkdownJson, parseJsonWithSvgbobText } =
  await import("../_build/js/release/build/browser/browser.js");

function legacySvg(input) {
  const result = spawnSync("moon", ["run", "--target", "native", "verification", "--", "--svgbob", input],
    { cwd: root, encoding: "utf8" });
  assert.equal(result.status, 0, result.stderr);
  // The verification executable appends one newline to the library result.
  return result.stdout.replace(/\r?\n$/, "");
}

async function setValue(cdp, selector, value, event) {
  await cdp.evaluate(`(() => {
    const node = document.querySelector('${selector}');
    node.value = ${JSON.stringify(value)};
    node.dispatchEvent(new Event('${event}', { bubbles: true }));
  })()`);
}

async function clickElement(cdp, expression, label, svgPoint = null) {
  const target = await cdp.evaluate(`(async () => {
    const element = ${expression};
    if (!element) throw new Error("Click target was not rendered");
    element.scrollIntoView({ block: 'center', inline: 'center', behavior: 'instant' });
    await new Promise(requestAnimationFrame);
    const rect = element.getBoundingClientRect();
    const point = ${JSON.stringify(svgPoint)};
    const { x, y } = point
      ? new DOMPoint(...point).matrixTransform(element.getScreenCTM())
      : { x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 };
    const { scale, offsetLeft, offsetTop } = visualViewport;
    return { x: (x - offsetLeft) * scale, y: (y - offsetTop) * scale,
      hit: element.contains(document.elementFromPoint(x, y)) };
  })()`);
  assert.ok(target.hit, "Click target is obscured: " + label);
  const point = { x: target.x, y: target.y };
  if (await cdp.evaluate("navigator.maxTouchPoints > 0")) {
    await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [point] });
    await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
  } else {
    const click = { ...point, button: "left", clickCount: 1 };
    await cdp.send("Input.dispatchMouseEvent", { type: "mousePressed", ...click });
    await cdp.send("Input.dispatchMouseEvent", { type: "mouseReleased", ...click });
  }
}

function svgUrl(svg) {
  return "data:image/svg+xml;base64," + Buffer.from(svg).toString("base64");
}

function previewUrl(id) {
  return `document.getElementById(${JSON.stringify(id)})?.getAttribute('href')`;
}

async function checkPreview(cdp, id, expected) {
  const expectedUrl = svgUrl(expected);
  await waitValue(cdp, previewUrl(id), value => value === expectedUrl);
  const sizes = await cdp.evaluate(`(async () => {
    const image = document.getElementById(${JSON.stringify(id)});
    const original = new Image();
    original.src = image.getAttribute('href');
    await original.decode();
    const svg = image.ownerSVGElement;
    const view = svg.viewBox.baseVal;
    const frame = svg.closest('[data-diagram-preview]').getBoundingClientRect();
    const rendered = image.getBoundingClientRect();
    const list = document.querySelector('[data-element-list]');
    const listBounds = list?.getBoundingClientRect();
    const clippedButtons = list ? [...list.querySelectorAll('button')].filter(button => {
      const rect = button.getBoundingClientRect();
      return rect.left < listBounds.left - 1 || rect.right > listBounds.right + 1;
    }).map(button => button.textContent) : [];
    return {
      original: [original.naturalWidth, original.naturalHeight],
      viewBox: [view.x, view.y, view.width, view.height],
      frame: frame.toJSON(),
      rendered: rendered.toJSON(),
      page: document.documentElement.scrollWidth,
      viewport: document.documentElement.clientWidth,
      clippedButtons,
    };
  })()`);
  assert.deepEqual(sizes.viewBox, [0, 0, ...sizes.original], "Preview has the wrong viewBox");
  const { frame, rendered } = sizes;
  assert.ok(rendered.width > 0 && rendered.height > 0, "Preview has no visible area: " + id);
  assert.ok(rendered.left >= frame.left - 1 && rendered.right <= frame.right + 1 &&
    rendered.top >= frame.top - 1 && rendered.bottom <= frame.bottom + 1,
  "Preview is clipped: " + id + " " + JSON.stringify(sizes));
  assert.ok(Math.abs(rendered.width - rendered.height * sizes.original[0] / sizes.original[1]) < 1,
    "Preview aspect ratio changed: " + id);
  assert.ok(sizes.page <= sizes.viewport + 1, "Page overflows horizontally: " + id);
  assert.deepEqual(sizes.clippedButtons, [], "Some element buttons extend outside the list");
}

async function checkDownload(cdp, folder, name, expected, previewId = "image") {
  await checkPreview(cdp, previewId, expected);
  // Each click uses an empty directory. A stale file or Chrome's automatic
  // "(1)" name suffix must never satisfy the check.
  await mkdir(folder);
  await cdp.send("Browser.setDownloadBehavior", { behavior: "allow", downloadPath: folder });
  await clickElement(cdp, `document.querySelector('a[download="${name}"]')`, name);
  const deadline = Date.now() + 10000;
  const path = join(folder, name);
  while (Date.now() < deadline) {
    try {
      const data = await readFile(path);
      assert.ok(data.equals(Buffer.from(expected)), "Downloaded bytes differ for " + path);
      return;
    } catch (error) {
      if (error.code !== "ENOENT") throw error;
    }
    await sleep(50);
  }
  throw new Error("Download did not finish: " + path);
}

function sourceToken(line, text) {
  return `[...document.querySelectorAll('[data-source-line="${line}"] span > span')]
    .find(token => token.textContent === ${JSON.stringify(text)})`;
}

function highlightedSource(line) {
  return `[...document.querySelectorAll('[data-source-line="${line}"] span > span')]
    .filter(token => token.style.backgroundColor === 'rgba(255, 214, 102, 0.45)')
    .map(token => token.textContent).join('')`;
}

const unicodeHitSource = "中\ne\u0301|\n😀\nB";

async function checkUnicodeHitBoxes(cdp, overlayId, elements, firstLine) {
  // Click the second display column of wide labels. On the second row the
  // adjacent vertical stroke must be selectable separately from the accent.
  for (const [label, row, expectedWidth, clickX] of [
    ["中", 0, 16, 12],
    ["e\u0301", 1, 8, 4],
    ["|", 1, 1, 0.5],
    ["😀", 2, 16, 12],
    ["B", 3, 8, 4],
  ]) {
    const index = elements.findIndex(element => label === "|"
      ? element.kind === "line"
      : element.kind === "text" && element.text === label);
    assert.ok(index >= 0, "Missing fixture element: " + label);
    const element = elements[index];
    const selector = `#${overlayId} rect[data-element-index="${index}"]`;
    const rect = `document.querySelector('${selector}')`;
    assert.equal(await cdp.evaluate(rect + ".width.baseVal.value"), expectedWidth,
      `Wrong width for ${label} in ${overlayId}`);
    const point = element.kind === "line"
      ? [element.x1 + clickX, (element.y1 + element.y2) / 2]
      : [element.x + clickX, element.y - 5];
    await clickElement(cdp, rect, label, point);
    await waitValue(cdp, rect + ".getAttribute('stroke')", value => value === "#f59e0b");
    await waitValue(cdp, highlightedSource(firstLine + row), value => value === label);
  }
}

async function checkMarkdownSelection(cdp, block) {
  const { elements } = JSON.parse(parseJsonWithSvgbobText(block.body));
  const elementIndex = elements.findIndex(element => element.kind === "text" && element.text === "B");
  assert.notEqual(elementIndex, -1);
  const text = elements[elementIndex];
  const line = block.body_span.start_line;
  const target = `svg#element-overlay-${block.index} rect[data-element-index="${elementIndex}"]`;
  const selected = `document.querySelector('${target}[stroke="#f59e0b"]') !== null`;

  // First exercise the original document coordinates and inspect the box.
  await clickElement(cdp, sourceToken(line, "B"), "B in the Markdown source");
  await waitValue(cdp, selected, Boolean);
  await waitValue(cdp, highlightedSource(line), value => value === "B");
  const box = await cdp.evaluate(`(() => {
    const rect = document.querySelector('${target}');
    const image = rect.ownerSVGElement.querySelector('image');
    const bounds = rect.getBoundingClientRect();
    const project = (x, y) => new DOMPoint(x, y).matrixTransform(image.getScreenCTM());
    const topLeft = project(${text.x}, ${text.y - 12});
    const bottomRight = project(${text.x + 8}, ${text.y + 4});
    return {
      actual: [bounds.left, bounds.top, bounds.right, bounds.bottom],
      expected: [topLeft.x, topLeft.y, bottomRight.x, bottomRight.y],
    };
  })()`);
  assert.ok(box.actual.every((value, index) => Math.abs(value - box.expected[index]) < 1),
    "The yellow box does not enclose B: " + JSON.stringify(box));

  // Change selection first so a missed preview tap cannot pass the assertion.
  await clickElement(cdp, sourceToken(line, "A"), "A in the Markdown source");
  await waitValue(cdp, highlightedSource(line), value => value === "A");
  await clickElement(cdp, `document.querySelector('${target}')`, "B in the SVG",
    [text.x + 4, text.y - 4]);
  await waitValue(cdp, selected, Boolean);
  await waitValue(cdp, highlightedSource(line), value => value === "B");
  assert.equal(await cdp.evaluate(
    "document.querySelector('svg#element-overlay-0 rect[stroke=\"#f59e0b\"]') === null"), true);
}

async function runViewport(cdp, width, height) {
  await cdp.send("Emulation.setDeviceMetricsOverride", {
    width, height, deviceScaleFactor: 1, mobile: width < 500,
  });
  await cdp.send("Emulation.setTouchEmulationEnabled", { enabled: width < 500 });
  const source = "document.querySelector('#source')?.value";
  const sampleNames = await cdp.evaluate("[...document.querySelectorAll('#example option')].map(n => n.value)");
  assert.equal(sampleNames.length, 10);
  const choose = (value) => setValue(cdp, "#example", value, "change");
  const edit = (value) => setValue(cdp, "#source", value, "input");
  const save = (sample, input) =>
    checkDownload(cdp, join(profile, width + "-" + sample), "cellnib.svg", toSvg(input));
  for (const sample of sampleNames.filter(name => name !== "markdown-guide")) {
    const alreadySelected = await cdp.evaluate("document.querySelector('#example').value") === sample;
    const before = await cdp.evaluate(source);
    await choose(sample);
    await waitValue(cdp, "document.querySelector('#image') !== null", Boolean);
    const input = await waitValue(cdp, source, value => Boolean(value) && (alreadySelected || value !== before));
    await save(sample, input);

    if (["arc-progress", "signal-crossing"].includes(sample)) {
      const changed = sample === "arc-progress"
        ? input.replace("完成", "达标").replace("#ccfbf1", "#fef3c7")
        : input.replace(")", "(");
      assert.notEqual(changed, input);
      await edit(changed);
      await waitValue(cdp, source, value => value === changed);
      await save(sample + "-edit", changed);
      await cdp.evaluate("document.querySelector('#reset').click()");
      await waitValue(cdp, source, value => value === input);
      await save(sample + "-reset", input);
    }
  }
  await edit("a_b-->中");
  await checkPreview(cdp, "image", toSvg("a_b-->中"));
  const button = "[...document.querySelectorAll('button')]";
  await clickElement(cdp, button + ".find(b => b.textContent.endsWith('. line'))",
    "line in the element list");
  await waitValue(cdp, "document.body.textContent.includes('▶ 1: a_b-->中')", Boolean);
  await waitValue(cdp, highlightedSource(1), value => value === "--");
  assert.equal(await cdp.evaluate(source), "a_b-->中");
  await clickElement(cdp, sourceToken(1, "a"), "a in the diagram source");
  await waitValue(cdp, highlightedSource(1), value => value === "a_b");

  await edit(unicodeHitSource);
  await checkPreview(cdp, "image", toSvg(unicodeHitSource));
  await checkUnicodeHitBoxes(cdp, "element-overlay", JSON.parse(parseJson(unicodeHitSource)).elements, 1);

  const wide = "  A --> B\n😀-->\ne\u0301-->\n" + "中Ab ".repeat(70) + "终";
  await edit(wide);
  await checkPreview(cdp, "image", toSvg(wide));
  await clickElement(cdp, sourceToken(2, "😀"), "emoji in the source");
  await waitValue(cdp, highlightedSource(2), value => value === "😀");
  await clickElement(cdp, sourceToken(4, "终"), "end of the long source line");
  await waitValue(cdp, highlightedSource(4), value => value === "终");
  assert.ok(await cdp.evaluate("document.querySelector('[data-source-lines]').scrollLeft > 0"),
    "The source inspector did not scroll to the end of its long line");
  const tall = Array.from({ length: 45 }, (_, i) => `${i} 中`).join("\n");
  await edit(tall);
  await checkPreview(cdp, "image", toSvg(tall));

  await edit("a_b-->中");
  await checkPreview(cdp, "image", toSvg("a_b-->中"));
  const previousImage = await cdp.evaluate(previewUrl("image"));
  await cdp.evaluate(button + ".find(b => b.textContent === '默认排版').click()");
  await waitValue(cdp, previewUrl("image"), value => value && value !== previousImage);
  await waitValue(cdp, button + ".some(b => b.textContent === 'Svgbob 排版')", Boolean);

  await choose("markdown-guide");
  const count = "document.querySelectorAll('a[download^=cellnib-block-]').length";
  await waitValue(cdp, count, n => n === 2);
  assert.equal(await cdp.evaluate("document.querySelector('#image, #download') === null"), true);
  const markdown = await cdp.evaluate(source);
  const { blocks } = JSON.parse(parseMarkdownJson(markdown));
  assert.deepEqual(blocks.map(b => b.language), ["bob", "svgbob"]);
  for (const block of blocks) {
    const n = block.index + 1;
    const expected = block.language === "svgbob" ? legacySvg(block.body) : toSvg(block.body);
    await checkDownload(cdp, join(profile, width + "-markdown-" + n),
      "cellnib-block-" + n + ".svg", expected, "image-" + block.index);
  }
  assert.equal(await cdp.evaluate("document.querySelectorAll('[data-source-lines]').length"), 1);
  assert.equal(await cdp.evaluate("document.querySelectorAll('[data-source-line]').length"),
    markdown.split("\n").length);
  await checkMarkdownSelection(cdp, blocks[1]);
  // The stock arrow looks alike in both layouts. Use an identifier to
  // catch a renderer accidentally ignoring the svgbob fence language.
  const edited = markdown.replace("A--->B", "a_b--->B");
  const changedBlock = JSON.parse(parseMarkdownJson(edited)).blocks[1];
  const legacy = legacySvg(changedBlock.body);
  assert.notEqual(legacy, toSvg(changedBlock.body));
  await edit(edited);
  await checkDownload(cdp, join(profile, width + "-markdown-edit"), "cellnib-block-2.svg",
    legacy, "image-1");
  await edit(markdown.trimEnd().slice(0, -3));
  await waitValue(cdp, "document.body.textContent.includes('Markdown 解析失败')", Boolean);
  assert.equal(await cdp.evaluate(count), 0);
  await cdp.evaluate("document.querySelector('#reset').click()");
  await waitValue(cdp, count, n => n === 2);
  assert.equal(await cdp.evaluate(source), markdown);

  const fences = ["# 大图", "", "```bob", wide, "```", "", "```bob", tall, "```"];
  await edit(fences.join("\n"));
  await checkPreview(cdp, "image-0", toSvg(wide + "\n"));
  await checkPreview(cdp, "image-1", toSvg(tall + "\n"));
  await clickElement(cdp, sourceToken(7, "终"), "end of the long Markdown source line");
  await waitValue(cdp, highlightedSource(7), value => value === "终");
  assert.ok(await cdp.evaluate("document.querySelector('[data-source-lines]').scrollLeft > 0"),
    "The Markdown source inspector could not scroll to the last character");

  const unicodeMarkdown = ["# Unicode", "```bob", unicodeHitSource, "```", "",
    "```svgbob", unicodeHitSource, "```"].join("\n");
  await edit(unicodeMarkdown);
  for (const block of JSON.parse(parseMarkdownJson(unicodeMarkdown)).blocks) {
    const legacy = block.language === "svgbob";
    await checkPreview(cdp, "image-" + block.index, legacy ? legacySvg(block.body) : toSvg(block.body));
    const scene = JSON.parse(legacy ? parseJsonWithSvgbobText(block.body) : parseJson(block.body));
    await checkUnicodeHitBoxes(cdp, "element-overlay-" + block.index, scene.elements,
      block.body_span.start_line);
  }

  assert.deepEqual(cdp.exceptions, []);
  console.log(`${width}×${height} passed 16 SVG download comparisons, layout and selection checks`);
}

const { server, port: serverPort } = await serveDemo();
const debugPort = await freePort();
const profile = await mkdtemp(join(tmpdir(), "cellnib-chrome-"));
const url = `http://127.0.0.1:${serverPort}/index.html`;
const child = spawn(chrome, [
  "--headless=new", "--disable-gpu", "--no-first-run", "--no-default-browser-check",
  "--disable-background-networking",
  `--user-data-dir=${join(profile, "profile")}`,
  `--remote-debugging-port=${debugPort}`, url,
], { stdio: "ignore" });
const exited = new Promise(resolve => child.once("exit", resolve));

let cdp;
try {
  const isDemo = item => item.type === "page" && item.url === url;
  const targets = await waitFor(`http://127.0.0.1:${debugPort}/json/list`, list =>
    Array.isArray(list) && list.some(isDemo));
  cdp = new Cdp(targets.find(isDemo).webSocketDebuggerUrl);
  await cdp.connect();
  await cdp.send("Page.enable");
  await cdp.send("Runtime.enable");
  await waitValue(cdp, "document.readyState", value => value === "complete");
  await waitValue(cdp, "document.querySelector('#source') !== null", Boolean);
  for (const [width, height] of [[1366, 768], [390, 844], [320, 720]]) {
    await runViewport(cdp, width, height);
  }
  console.log("Chromium headless E2E passed");
} finally {
  cdp?.close();
  server.close();
  child.kill("SIGTERM");
  const forceExit = setTimeout(() => child.kill("SIGKILL"), 3000);
  await exited;
  clearTimeout(forceExit);
  await rm(profile, { recursive: true, force: true, maxRetries: 3 });
}
