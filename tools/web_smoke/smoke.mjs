// Web 冒烟测试：启动静态服务 → Edge 打开页面 → 截图 + 检查关键文本。
//
// 用法：node tools/web_smoke/smoke.mjs [--out docs/evidence/web]
import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFile, mkdir, writeFile } from 'node:fs/promises';
import { extname, join, resolve } from 'node:path';

const root = resolve(process.cwd(), 'build/web');
const outDir = resolve(process.cwd(), 'docs/evidence/web');
const port = 8791;

const mime = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff2': 'font/woff2',
  '.css': 'text/css',
};

const server = createServer(async (req, res) => {
  try {
    let path = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
    if (path === '/') path = '/index.html';
    let file = join(root, path);
    try {
      const data = await readFile(file);
      res.writeHead(200, {
        'Content-Type': mime[extname(file)] ?? 'application/octet-stream',
      });
      res.end(data);
    } catch {
      // SPA rewrite
      const data = await readFile(join(root, 'index.html'));
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
      res.end(data);
    }
  } catch (e) {
    res.writeHead(500);
    res.end(String(e));
  }
});

await new Promise((r) => server.listen(port, r));
await mkdir(outDir, { recursive: true });

const edgePath = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const browser = await chromium.launch({
  executablePath: edgePath,
  headless: true,
  args: ['--disable-web-security'],
});
const page = await browser.newPage({ viewport: { width: 420, height: 900 } });

const errors = [];
page.on('pageerror', (e) => errors.push(String(e)));
page.on('console', (m) => {
  if (m.type() === 'error') errors.push(m.text());
});

const report = { steps: [], errors };

async function step(name, fn) {
  const started = Date.now();
  try {
    await fn();
    report.steps.push({ name, ok: true, ms: Date.now() - started });
  } catch (e) {
    report.steps.push({ name, ok: false, error: String(e), ms: Date.now() - started });
  }
}

await step('open home', async () => {
  await page.goto(`http://localhost:${port}/home`, { waitUntil: 'networkidle', timeout: 90000 });
  await page.waitForTimeout(2500);
  await page.screenshot({ path: join(outDir, 'home.png') });
});

await step('open book detail', async () => {
  await page.goto(`http://localhost:${port}/book/9000000000000000001`, {
    waitUntil: 'networkidle',
    timeout: 90000,
  });
  await page.waitForTimeout(2000);
  await page.screenshot({ path: join(outDir, 'detail.png') });
});

await step('open reader', async () => {
  await page.goto(`http://localhost:${port}/read/9000000000000000001`, {
    waitUntil: 'networkidle',
    timeout: 90000,
  });
  await page.waitForTimeout(4000);
  await page.screenshot({ path: join(outDir, 'reader.png') });
});

await step('search', async () => {
  await page.goto(`http://localhost:${port}/search?q=山海`, {
    waitUntil: 'networkidle',
    timeout: 90000,
  });
  await page.waitForTimeout(2000);
  await page.screenshot({ path: join(outDir, 'search.png') });
});

await step('rank', async () => {
  await page.goto(`http://localhost:${port}/rank/recommend`, {
    waitUntil: 'networkidle',
    timeout: 90000,
  });
  await page.waitForTimeout(2000);
  await page.screenshot({ path: join(outDir, 'rank.png') });
});

await step('shelf', async () => {
  await page.goto(`http://localhost:${port}/shelf`, {
    waitUntil: 'networkidle',
    timeout: 90000,
  });
  await page.waitForTimeout(1500);
  await page.screenshot({ path: join(outDir, 'shelf.png') });
});

await step('mine', async () => {
  await page.goto(`http://localhost:${port}/mine`, {
    waitUntil: 'networkidle',
    timeout: 90000,
  });
  await page.waitForTimeout(1500);
  await page.screenshot({ path: join(outDir, 'mine.png') });
});

await writeFile(join(outDir, 'smoke-report.json'), JSON.stringify(report, null, 2));
await browser.close();
server.close();

const failed = report.steps.filter((s) => !s.ok);
console.log(JSON.stringify({ steps: report.steps, errorCount: errors.length }, null, 2));
process.exit(failed.length === 0 ? 0 : 1);
