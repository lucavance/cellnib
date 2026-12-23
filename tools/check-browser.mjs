import assert from "node:assert/strict";
import { createServer } from "node:http";
import { mkdtemp, readFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join, normalize, relative } from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { setTimeout as sleep } from "node:timers/promises";

const root = normalize(new URL("..", import.meta.url).pathname);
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
  }

  async connect() {
    this.socket = new WebSocket(this.url);
    this.socket.addEventListener("message", (event) => {
      const message = JSON.parse(event.data);
      const pending = this.pending.get(message.id);
      if (!pending) return;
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
      this.pending.set(id, { resolve, reject });
      this.socket.send(JSON.stringify({ id, method, params }));
    });
  }

  async evaluate(expression) {
    const result = await this.send("Runtime.evaluate", {
      expression,
      awaitPromise: true,
      returnByValue: true,
    });
    if (result.exceptionDetails) throw new Error(result.exceptionDetails.text);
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

const { server, port: serverPort } = await serveDemo();
const debugPort = await freePort();
const profile = await mkdtemp(join(tmpdir(), "cellnib-chrome-"));
const downloads = await mkdtemp(join(tmpdir(), "cellnib-downloads-"));
const child = spawn(chrome, [
  "--headless=new",
  "--disable-gpu",
  "--no-first-run",
  "--no-default-browser-check",
  `--user-data-dir=${profile}`,
  `--remote-debugging-port=${debugPort}`,
  `http://127.0.0.1:${serverPort}/index.html`,
], { stdio: "ignore" });

let cdp;
try {
  const targets = await waitFor(`http://127.0.0.1:${debugPort}/json/list`, (list) =>
    Array.isArray(list) && list.find((item) => item.type === "page"));
  const page = targets.find((item) => item.type === "page");
  cdp = new Cdp(page.webSocketDebuggerUrl);
  await cdp.connect();
  await cdp.send("Page.enable");
  await cdp.send("Runtime.enable");
  await cdp.send("Browser.setDownloadBehavior", { behavior: "allow", downloadPath: downloads });

  for (const [width, height] of [[1366, 768], [390, 844], [320, 720]]) {
    await cdp.send("Emulation.setDeviceMetricsOverride", {
      width, height, deviceScaleFactor: 1, mobile: width < 500,
    });
    await waitValue(cdp, "document.readyState", (value) => value === "complete");
    await waitValue(cdp, "document.querySelector('#source') !== null", (value) => value === true);
    await waitValue(cdp, "document.querySelector('#image') !== null", (value) => value === true);
  }

  await cdp.evaluate(`(() => {
    const select = document.querySelector('#example');
    select.value = 'box';
    select.dispatchEvent(new Event('change', { bubbles: true }));
  })()`);
  await waitValue(cdp, "document.querySelector('#source')?.value", (value) =>
    typeof value === "string" && value.includes("Cell"));
  await cdp.evaluate(`(() => {
    const source = document.querySelector('#source');
    source.value = 'A-->B';
    source.dispatchEvent(new Event('input', { bubbles: true }));
  })()`);
  await waitValue(cdp, "document.querySelector('#image') !== null", (value) => value === true);
  assert.equal(await cdp.evaluate("document.querySelector('#source')?.value"), "A-->B");
  assert.equal(await cdp.evaluate("[...document.querySelectorAll('button')].some((b) => b.textContent.includes('默认排版'))"), true);

  await cdp.evaluate(`(() => {
    const select = document.querySelector('#example');
    select.value = 'markdown-guide';
    select.dispatchEvent(new Event('change', { bubbles: true }));
  })()`);
  await waitValue(cdp, "document.querySelectorAll('a[download^=cellnib-block-]').length", (value) => value === 2);
  assert.equal(await cdp.evaluate("document.querySelector('#image') === null"), true);
  const download = await cdp.evaluate(`(() => {
    const node = document.querySelector('a[download="cellnib-block-1.svg"]');
    return { name: node.download, href: node.href };
  })()`);
  assert.equal(download.name, "cellnib-block-1.svg");
  const downloadBody = await cdp.evaluate(`fetch(${JSON.stringify(download.href)}).then((response) => response.text())`);
  assert.match(downloadBody, /^<svg/);
  console.log("Chromium headless E2E passed at 1366, 390 and 320 pixel viewports");
} finally {
  cdp?.close();
  child.kill("SIGTERM");
  server.close();
}
