// Smoke test (item 096 AC2/AC3): serve a Godot web build, open it in headless
// Chromium at 1280x720 with software WebGL, and play one full loop with the
// real mouse — add components, drag wires, Launch, result, Retry — reading the
// `smoke: <json>` lines the game prints (see game/smoke.gd). Saves one
// screenshot each of the build (after wiring), run and result states.
//
// Usage: node smoke.mjs <folder-with-index.html>
// Exits 0 on success, 1 on a console error, a page error or a step over 30 s.

import { createServer } from "node:http";
import { createReadStream } from "node:fs";
import { mkdir } from "node:fs/promises";
import { extname, join, normalize, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";

const STEP_TIMEOUT_MS = 30000;
const root = resolve(process.argv[2] ?? "../build/web");
const shotsDir = fileURLToPath(new URL("screenshots", import.meta.url));

const MIME = {
  ".html": "text/html",
  ".js": "text/javascript",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".json": "application/json",
  ".css": "text/css",
  ".map": "application/json",
  ".png": "image/png",
  ".svg": "image/svg+xml",
  ".ico": "image/x-icon",
};

function serve(dir) {
  return new Promise((resolveServer, rejectServer) => {
    const server = createServer((req, rep) => {
      const path = decodeURIComponent(new URL(req.url, "http://x").pathname);
      if (path === "/favicon.ico") { rep.writeHead(204); rep.end(); return; }
      const file = normalize(path === "/" ? join(dir, "index.html") : join(dir, path));
      if (!file.startsWith(dir)) { rep.writeHead(403); rep.end(); return; }
      const stream = createReadStream(file);
      stream.on("open", () => {
        rep.setHeader("Content-Type", MIME[extname(file).toLowerCase()] ?? "application/octet-stream");
        stream.pipe(rep);
      });
      stream.on("error", () => { rep.writeHead(404); rep.end(); });
    });
    server.on("error", rejectServer);
    server.listen(0, "127.0.0.1", () => resolveServer(server));
  });
}

const problems = [];
let latest = null; // newest parsed `smoke:` report: { state, targets }

async function main() {
  const server = await serve(root);
  let browser = null;
  try {
    browser = await chromium.launch({
      headless: true,
      args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--no-sandbox"],
    });
    const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
    page.on("console", (msg) => {
      const text = msg.text();
      if (text.startsWith("smoke: ")) {
        try { latest = JSON.parse(text.slice("smoke: ".length)); } catch { /* keep newest good report */ }
      } else if (msg.type() === "error") {
        problems.push(`console error: ${text}`);
      }
    });
    page.on("pageerror", (err) => problems.push(`page error: ${err.message}`));
    await page.goto(`http://127.0.0.1:${server.address().port}/?smoke=1`);

    await waitFor("the game to start (first smoke report)", () => latest !== null);
    console.log(`state at start: ${latest.state}`);

    await click(page, "add_app");
    await click(page, "add_db");
    await waitFor("the new components to appear", () =>
      hasTargets(["client_1.out", "app_1.in", "app_1.out", "db_1.in"]));
    await drag(page, "client_1.out", "app_1.in");
    await drag(page, "app_1.out", "db_1.in");
    await waitFor("launch to be listed", () => hasTargets(["launch"]));
    await shot(page, "build");
    await click(page, "launch");
    await waitFor("state run", () => latest !== null && latest.state === "run");
    await shot(page, "run");
    await waitFor("state result", () => latest !== null && latest.state === "result");
    await shot(page, "result");
    await click(page, "retry");
    await waitFor("state build after retry", () => latest !== null && latest.state === "build");
    console.log("smoke loop complete: build -> run -> result -> build");
  } finally {
    if (browser !== null) await browser.close();
    server.close();
  }
  if (problems.length > 0) {
    for (const p of problems) console.error(p);
    return 1;
  }
  return 0;
}

function hasTargets(names) {
  return latest !== null && names.every((n) => n in latest.targets);
}

function target(name) {
  const t = latest.targets[name];
  if (t === undefined) throw new Error(`target ${name} is not listed`);
  return t;
}

async function click(page, name, until = () => hasTargets([name])) {
  await waitFor(`target ${name} to be clickable`, until);
  const [x, y] = target(name);
  await page.mouse.click(x, y);
}

async function drag(page, from, to) {
  await waitFor(`target ${from} to exist`, () => hasTargets([from, to]));
  const [ax, ay] = target(from);
  const [bx, by] = target(to);
  await page.mouse.move(ax, ay);
  await page.mouse.down();
  for (let i = 1; i <= 10; i++) {
    await page.mouse.move(ax + ((bx - ax) * i) / 10, ay + ((by - ay) * i) / 10);
  }
  await page.mouse.up();
}

async function shot(page, state) {
  await mkdir(shotsDir, { recursive: true });
  const file = join(shotsDir, `${state}.png`);
  await page.screenshot({ path: file });
  console.log(`saved ${file}`);
}

async function waitFor(what, done) {
  const deadline = Date.now() + STEP_TIMEOUT_MS;
  for (;;) {
    if (problems.length > 0) throw new Error(problems.join("; "));
    if (done()) return;
    if (Date.now() > deadline) throw new Error(`timeout after ${STEP_TIMEOUT_MS / 1000} s waiting for ${what}`);
    await new Promise((r) => setTimeout(r, 100));
  }
}

main().then((code) => { process.exitCode = code; })
  .catch((err) => { console.error(err.message); process.exitCode = 1; });
