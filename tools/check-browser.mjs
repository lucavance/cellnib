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

const { toSvg, parseMarkdownJson } = await import("../_build/js/release/build/browser/browser.js");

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

async function checkDownload(cdp, folder, name, expected) {
  // Each click uses an empty directory. A stale file or Chrome's automatic
  // "(1)" name suffix must never satisfy the check.
  await mkdir(folder);
  await cdp.send("Browser.setDownloadBehavior", { behavior: "allow", downloadPath: folder });
  const target = await cdp.evaluate(`(async () => {
    const link = document.querySelector('a[download="${name}"]');
    const image = link.id === 'download'
      ? document.querySelector('#image') : link.closest('section').querySelector('img');
    await image.decode();
    link.scrollIntoView({ block: 'center', inline: 'center', behavior: 'instant' });
    await new Promise(requestAnimationFrame);
    const rect = link.getBoundingClientRect();
    const x = rect.left + rect.width / 2;
    const y = rect.top + rect.height / 2;
    const { scale, offsetLeft, offsetTop } = visualViewport;
    return { x: (x - offsetLeft) * scale, y: (y - offsetTop) * scale,
      preview: image.src, hit: link.contains(document.elementFromPoint(x, y)) };
  })()`);
  assert.ok(target.hit, "Download link is obscured: " + name);
  const preview = "data:image/svg+xml;base64," + Buffer.from(expected).toString("base64");
  assert.ok(target.preview === preview, "Preview differs from the renderer for " + folder);
  const point = { x: target.x, y: target.y };
  if (await cdp.evaluate("navigator.maxTouchPoints > 0")) {
    await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [point] });
    await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
  } else {
    const click = { ...point, button: "left", clickCount: 1 };
    await cdp.send("Input.dispatchMouseEvent", { type: "mousePressed", ...click });
    await cdp.send("Input.dispatchMouseEvent", { type: "mouseReleased", ...click });
  }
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
  await waitValue(cdp, "document.querySelector('#image')?.src", value =>
    value === "data:image/svg+xml;base64," + Buffer.from(toSvg("a_b-->中")).toString("base64"));
  const button = "[...document.querySelectorAll('button')]";
  await cdp.evaluate(button + ".find(b => b.textContent.endsWith('. line')).click()");
  await waitValue(cdp, "document.body.textContent.includes('▶ 1: a_b-->中')", Boolean);
  assert.equal(await cdp.evaluate(source), "a_b-->中");
  const overlay = "svg#element-overlay rect[data-element-index]";
  await waitValue(cdp, `document.querySelectorAll('${overlay}').length`, value => value > 0);
  await cdp.evaluate(`(() => {
    const token = [...document.querySelectorAll("span")]
      .find(node => node.textContent === "a" && node.style.cursor === "pointer");
    if (!token) throw new Error("source token for a was not rendered");
    token.dispatchEvent(new MouseEvent("click", { bubbles: true }));
  })()`);
  await waitValue(cdp,
    `document.querySelectorAll('svg#element-overlay rect[stroke="#f59e0b"]').length`,
    value => value > 0);
  await cdp.evaluate(`document.querySelector("${overlay}").dispatchEvent(new MouseEvent("click", { bubbles: true }))`);
  await waitValue(cdp,
    `document.querySelectorAll('svg#element-overlay rect[stroke="#f59e0b"]').length`,
    value => value > 0);
  await edit("  A --> B\n😀-->\ne\u0301-->");
  await waitValue(cdp, source, value => value === "  A --> B\n😀-->\ne\u0301-->");
  const sourceTokens = await cdp.evaluate(
    `[...document.querySelectorAll("span")].filter(node => node.style.cursor === "pointer").length`,
  );
  assert.ok(sourceTokens >= 3, "Unicode source tokens were not rendered");
  const previousImage = await cdp.evaluate("document.querySelector('#image').src");
  await cdp.evaluate(button + ".find(b => b.textContent === '默认排版').click()");
  await waitValue(cdp, "document.querySelector('#image')?.src", value => value && value !== previousImage);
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
      "cellnib-block-" + n + ".svg", expected);
  }
  const markdownOverlay = "svg[id^=element-overlay-] rect[data-element-index]";
  await waitValue(cdp, `document.querySelectorAll('${markdownOverlay}').length`, value => value > 0);
  await cdp.evaluate(`document.querySelector("svg#element-overlay-0 rect[data-element-index]").dispatchEvent(new MouseEvent("click", { bubbles: true }))`);
  await waitValue(cdp,
    `[...document.querySelectorAll("span")].filter(node => node.style.backgroundColor === "rgba(255, 214, 102, 0.45)").length`,
    value => value > 0);
  await cdp.evaluate(`(() => {
    const token = [...document.querySelectorAll("span")]
      .find(node => node.textContent === "A" && node.style.cursor === "pointer");
    if (!token) throw new Error("Markdown source token was not rendered");
    token.dispatchEvent(new MouseEvent("click", { bubbles: true }));
  })()`);
  await waitValue(cdp,
    `document.querySelectorAll('svg#element-overlay-0 rect[stroke="#f59e0b"]').length`,
    value => value > 0);
  // The stock arrow looks alike in both layouts. Use an identifier to
  // catch a renderer accidentally ignoring the svgbob fence language.
  const edited = markdown.replace("A--->B", "a_b--->B");
  const changedBlock = JSON.parse(parseMarkdownJson(edited)).blocks[1];
  const legacy = legacySvg(changedBlock.body);
  assert.notEqual(legacy, toSvg(changedBlock.body));
  await edit(edited);
  await waitValue(cdp, "document.querySelectorAll('a[download]')[1]?.href",
    value => value === "data:image/svg+xml;base64," + Buffer.from(legacy).toString("base64"));
  await checkDownload(cdp, join(profile, width + "-markdown-edit"), "cellnib-block-2.svg", legacy);
  await edit(markdown.trimEnd().slice(0, -3));
  await waitValue(cdp, "document.body.textContent.includes('Markdown 解析失败')", Boolean);
  assert.equal(await cdp.evaluate(count), 0);
  await cdp.evaluate("document.querySelector('#reset').click()");
  await waitValue(cdp, count, n => n === 2);
  assert.equal(await cdp.evaluate(source), markdown);
  assert.deepEqual(cdp.exceptions, []);
  console.log(`${width}×${height} passed 16 on-disk SVG comparisons and inspector checks`);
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
