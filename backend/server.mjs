// 小说后端（单体，Node.js + 内置 SQLite）。
//
// 设计目标：个人可维护、零外部服务、单文件数据库、一条命令启动。
// 提供：匿名账号、书籍/目录/正文、书架同步、阅读进度同步、评论、热词。
//
// 运行：
//   node backend/server.mjs              # 默认端口 8787
//   PORT=9000 DATA_DIR=/var/lib/novel node backend/server.mjs
//
// 数据：
//   $DATA_DIR/novel.sqlite
//   书籍/章节正文从仓库 assets/mock 读取（可用 NOVEL_ASSETS 覆盖路径）。

import { createServer } from 'node:http';
import { DatabaseSync } from 'node:sqlite';
import { randomBytes, createHash, timingSafeEqual } from 'node:crypto';
import { readFileSync, existsSync, mkdirSync } from 'node:fs';
import { join, resolve, extname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = fileURLToPath(new URL('.', import.meta.url));
const repoRoot = resolve(here, '..');
const dataDir = process.env.DATA_DIR || join(repoRoot, 'backend', 'data');
const assetsDir = process.env.NOVEL_ASSETS || join(repoRoot, 'assets', 'mock');
const port = Number(process.env.PORT || 8787);

mkdirSync(dataDir, { recursive: true });
const db = new DatabaseSync(join(dataDir, 'novel.sqlite'));

// ---------------------------------------------------------------------------
// Schema（迁移脚本见 backend/migrations/0001_init.sql，二者保持一致）
// ---------------------------------------------------------------------------
db.exec(`
PRAGMA journal_mode = WAL;
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS accounts (
  id TEXT PRIMARY KEY,
  nickname TEXT NOT NULL,
  token_hash TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  last_seen_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_accounts_token ON accounts(token_hash);

CREATE TABLE IF NOT EXISTS devices (
  id TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_devices_account ON devices(account_id);

CREATE TABLE IF NOT EXISTS shelf_items (
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  book_id TEXT NOT NULL,
  payload TEXT NOT NULL,
  last_read_time INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (account_id, book_id)
);

CREATE TABLE IF NOT EXISTS reading_progress (
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  book_id TEXT NOT NULL,
  payload TEXT NOT NULL,
  device_id TEXT NOT NULL,
  ms_timestamp INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (account_id, book_id)
);

CREATE TABLE IF NOT EXISTS reviews (
  id TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  book_id TEXT NOT NULL,
  user_name TEXT NOT NULL,
  content TEXT NOT NULL,
  score INTEGER NOT NULL,
  like_count INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_reviews_book ON reviews(book_id, created_at DESC);

CREATE TABLE IF NOT EXISTS hot_words (
  word TEXT PRIMARY KEY,
  weight INTEGER NOT NULL DEFAULT 0
);
`);

// ---------------------------------------------------------------------------
// 资产读取（书籍/章节来自仓库 Mock JSON）
// ---------------------------------------------------------------------------
const jsonCache = new Map();
function readAsset(relPath) {
  if (jsonCache.has(relPath)) return jsonCache.get(relPath);
  const full = join(assetsDir, relPath);
  if (!existsSync(full)) return null;
  const data = JSON.parse(readFileSync(full, 'utf8'));
  jsonCache.set(relPath, data);
  return data;
}

function listBooks() {
  return readAsset('books/index.json') || [];
}

function findBook(bookId) {
  return listBooks().find((b) => b.book_id === bookId) || null;
}

// ---------------------------------------------------------------------------
// HTTP 工具
// ---------------------------------------------------------------------------
function send(res, status, body, headers = {}) {
  const payload = body === undefined ? '' : JSON.stringify(body);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': process.env.CORS_ORIGIN || '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    ...headers,
  });
  res.end(payload);
}

function readBody(req, limit = 1_000_000) {
  return new Promise((resolvePromise, reject) => {
    let size = 0;
    const chunks = [];
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > limit) {
        reject(new Error('payload too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (chunks.length === 0) return resolvePromise(null);
      try {
        resolvePromise(JSON.parse(Buffer.concat(chunks).toString('utf8')));
      } catch (e) {
        reject(new Error('invalid json'));
      }
    });
    req.on('error', reject);
  });
}

function hashToken(token) {
  return createHash('sha256').update(token).digest('hex');
}

function auth(req) {
  const header = req.headers.authorization || '';
  if (!header.startsWith('Bearer ')) return null;
  const token = header.slice(7).trim();
  if (!token) return null;
  const hash = hashToken(token);
  const row = db
    .prepare('SELECT id, nickname FROM accounts WHERE token_hash = ?')
    .get(hash);
  if (!row) return null;
  db.prepare('UPDATE accounts SET last_seen_at = ? WHERE id = ?').run(
    Date.now(),
    row.id,
  );
  return row;
}

function requireAuth(req, res) {
  const account = auth(req);
  if (!account) {
    send(res, 401, { error: 'unauthorized' });
    return null;
  }
  return account;
}

// ---------------------------------------------------------------------------
// 路由
// ---------------------------------------------------------------------------
const routes = [];

function route(method, pattern, handler) {
  const keys = [];
  const regex = new RegExp(
    '^' +
      pattern.replace(/:([a-zA-Z]+)/g, (_, key) => {
        keys.push(key);
        return '([^/]+)';
      }) +
      '$',
  );
  routes.push({ method, regex, keys, handler });
}

// --- 健康检查 ---
route('GET', '/healthz', async (req, res) => {
  send(res, 200, { ok: true, time: Date.now() });
});

// --- 匿名登录 ---
route('POST', '/api/v1/auth/anonymous', async (req, res) => {
  const body = (await readBody(req)) || {};
  const nickname = String(body.nickname || '读者').slice(0, 24);
  const id = 'acc_' + randomBytes(12).toString('hex');
  const deviceId = 'dev_' + randomBytes(8).toString('hex');
  const token = randomBytes(32).toString('base64url');
  const now = Date.now();
  db.prepare(
    'INSERT INTO accounts (id, nickname, token_hash, created_at, last_seen_at) VALUES (?, ?, ?, ?, ?)',
  ).run(id, nickname, hashToken(token), now, now);
  db.prepare(
    'INSERT INTO devices (id, account_id, name, created_at) VALUES (?, ?, ?, ?)',
  ).run(deviceId, id, String(body.device_name || 'web'), now);
  send(res, 200, { token, device_id: deviceId, nickname, account_id: id });
});

// --- 账号信息 ---
route('GET', '/api/v1/auth/me', async (req, res) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const devices = db
    .prepare('SELECT id, name, created_at FROM devices WHERE account_id = ?')
    .all(account.id);
  send(res, 200, { account_id: account.id, nickname: account.nickname, devices });
});

// --- 书籍列表 ---
route('GET', '/api/v1/books', async (req, res, _params, url) => {
  const feed = url.searchParams.get('feed') || 'recommend';
  let books = listBooks();
  if (feed === 'finish') books = books.filter((b) => b.is_finish === 1);
  if (feed === 'novel') {
    books = books.filter((b) => (b.tags || []).includes('听书'));
  }
  send(res, 200, books);
});

// --- 书籍详情 ---
route('GET', '/api/v1/books/:bookId', async (req, res, params) => {
  const book = findBook(params.bookId);
  if (!book) return send(res, 404, { error: 'book not found' });
  const detail = readAsset(`books/${params.bookId}.json`) || {
    book,
    category_schema: [],
    catalog_summary: {
      total_chapters: book.serial_count,
      is_finish: book.is_finish,
    },
  };
  send(res, 200, detail);
});

// --- 目录 ---
route('GET', '/api/v1/books/:bookId/catalog', async (req, res, params) => {
  const catalog = readAsset(`chapters/${params.bookId}/index.json`);
  if (!catalog) return send(res, 404, { error: 'catalog not found' });
  send(res, 200, catalog);
});

// --- 正文 ---
route(
  'GET',
  '/api/v1/books/:bookId/chapters/:chapterId',
  async (req, res, params) => {
    const chapter = readAsset(
      `chapters/${params.bookId}/${params.chapterId}.json`,
    );
    if (!chapter) return send(res, 404, { error: 'chapter not found' });
    send(res, 200, chapter);
  },
);

// --- 榜单 ---
route('GET', '/api/v1/ranks', async (req, res) => {
  const tabs = readAsset('ranks/tabs.json') || [];
  send(res, 200, tabs);
});

route('GET', '/api/v1/ranks/:tabId', async (req, res, params) => {
  const rank = readAsset(`ranks/${params.tabId}.json`);
  if (!rank) return send(res, 404, { error: 'rank not found' });
  // 补齐书籍引用
  const books = listBooks();
  const byId = new Map(books.map((b) => [b.book_id, b]));
  for (const page of rank.pages || []) {
    for (const item of page.items || []) {
      if (!item.book && byId.has(item.book_id)) {
        item.book = byId.get(item.book_id);
      }
    }
  }
  send(res, 200, rank);
});

// --- 搜索 ---
route('GET', '/api/v1/search', async (req, res, _params, url) => {
  const q = (url.searchParams.get('q') || '').trim();
  if (!q) return send(res, 200, { books: [], total: 0 });
  const books = listBooks();
  const index = readAsset('search/index.json')?.index || {};
  const hits = new Set();
  for (const [key, ids] of Object.entries(index)) {
    if (key.includes(q)) ids.forEach((id) => hits.add(id));
  }
  let matched;
  if (hits.size > 0) {
    matched = books.filter((b) => hits.has(b.book_id));
  } else {
    matched = books.filter(
      (b) =>
        b.name.includes(q) ||
        b.author.includes(q) ||
        b.category.includes(q) ||
        (b.tags || []).some((t) => t.includes(q)) ||
        (b.abstraction || '').includes(q),
    );
  }
  send(res, 200, { books: matched, total: matched.length });
});

route('GET', '/api/v1/search/hot', async (req, res) => {
  const words = readAsset('search/hot_words.json') || [];
  send(res, 200, { words });
});

// --- 书架同步 ---
route('GET', '/api/v1/shelf', async (req, res) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const rows = db
    .prepare('SELECT payload FROM shelf_items WHERE account_id = ?')
    .all(account.id);
  send(res, 200, { items: rows.map((r) => JSON.parse(r.payload)) });
});

route('PUT', '/api/v1/shelf', async (req, res) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const body = (await readBody(req)) || {};
  const items = Array.isArray(body.items) ? body.items : [];
  const now = Date.now();
  const upsert = db.prepare(`
    INSERT INTO shelf_items (account_id, book_id, payload, last_read_time, updated_at)
    VALUES (?, ?, ?, ?, ?)
    ON CONFLICT(account_id, book_id) DO UPDATE SET
      payload = excluded.payload,
      last_read_time = excluded.last_read_time,
      updated_at = excluded.updated_at
    WHERE excluded.last_read_time >= shelf_items.last_read_time
  `);
  db.exec('BEGIN');
  try {
    for (const item of items) {
      if (!item || typeof item.book_id !== 'string') continue;
      upsert.run(
        account.id,
        item.book_id,
        JSON.stringify(item),
        Number(item.last_read_time || 0),
        now,
      );
    }
    db.exec('COMMIT');
  } catch (e) {
    db.exec('ROLLBACK');
    return send(res, 500, { error: 'shelf write failed' });
  }
  send(res, 200, { ok: true, count: items.length });
});

route('DELETE', '/api/v1/shelf/:bookId', async (req, res, params) => {
  const account = requireAuth(req, res);
  if (!account) return;
  db.prepare(
    'DELETE FROM shelf_items WHERE account_id = ? AND book_id = ?',
  ).run(account.id, params.bookId);
  send(res, 200, { ok: true });
});

// --- 进度同步 ---
route('GET', '/api/v1/progress/:bookId', async (req, res, params) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const row = db
    .prepare(
      'SELECT payload FROM reading_progress WHERE account_id = ? AND book_id = ?',
    )
    .get(account.id, params.bookId);
  if (!row) return send(res, 200, null);
  send(res, 200, JSON.parse(row.payload));
});

route('PUT', '/api/v1/progress/:bookId', async (req, res, params) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const body = (await readBody(req)) || {};
  const deviceId = String(body.device_id || '');
  const timestamp = Number(body.ms_timestamp || Date.now());
  const existing = db
    .prepare(
      'SELECT payload, ms_timestamp, device_id FROM reading_progress WHERE account_id = ? AND book_id = ?',
    )
    .get(account.id, params.bookId);
  // 同设备单调不回退；跨设备 LWW。
  if (
    existing &&
    existing.device_id === deviceId &&
    timestamp < existing.ms_timestamp
  ) {
    return send(res, 200, {
      ok: true,
      ignored: true,
      reason: 'stale-same-device',
    });
  }
  if (
    existing &&
    existing.device_id !== deviceId &&
    timestamp < existing.ms_timestamp
  ) {
    return send(res, 200, {
      ok: true,
      ignored: true,
      reason: 'stale-lww',
    });
  }
  const payload = { ...body, book_id: params.bookId, ms_timestamp: timestamp };
  db.prepare(`
    INSERT INTO reading_progress (account_id, book_id, payload, device_id, ms_timestamp, updated_at)
    VALUES (?, ?, ?, ?, ?, ?)
    ON CONFLICT(account_id, book_id) DO UPDATE SET
      payload = excluded.payload,
      device_id = excluded.device_id,
      ms_timestamp = excluded.ms_timestamp,
      updated_at = excluded.updated_at
  `).run(
    account.id,
    params.bookId,
    JSON.stringify(payload),
    deviceId,
    timestamp,
    Date.now(),
  );
  send(res, 200, { ok: true });
});

// --- 评论 ---
route('GET', '/api/v1/reviews/:bookId', async (req, res, params) => {
  const rows = db
    .prepare(
      'SELECT * FROM reviews WHERE book_id = ? ORDER BY created_at DESC LIMIT 200',
    )
    .all(params.bookId);
  send(
    res,
    200,
    rows.map((r) => ({
      id: r.id,
      book_id: r.book_id,
      user_name: r.user_name,
      content: r.content,
      score: r.score,
      like_count: r.like_count,
      created_at: r.created_at,
    })),
  );
});

route('POST', '/api/v1/reviews/:bookId', async (req, res, params) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const body = (await readBody(req)) || {};
  const content = String(body.content || '').trim();
  if (!content) return send(res, 400, { error: 'content required' });
  const score = Math.max(1, Math.min(5, Number(body.score || 5)));
  const id = 'rv_' + randomBytes(10).toString('hex');
  const now = Date.now();
  db.prepare(`
    INSERT INTO reviews (id, account_id, book_id, user_name, content, score, like_count, created_at)
    VALUES (?, ?, ?, ?, ?, ?, 0, ?)
  `).run(id, account.id, params.bookId, account.nickname, content.slice(0, 2000), score, now);
  send(res, 200, {
    id,
    book_id: params.bookId,
    user_name: account.nickname,
    content,
    score,
    like_count: 0,
    created_at: now,
  });
});

route('POST', '/api/v1/reviews/:reviewId/like', async (req, res, params) => {
  const account = requireAuth(req, res);
  if (!account) return;
  const row = db
    .prepare('SELECT like_count FROM reviews WHERE id = ?')
    .get(params.reviewId);
  if (!row) return send(res, 404, { error: 'review not found' });
  db.prepare('UPDATE reviews SET like_count = like_count + 1 WHERE id = ?').run(
    params.reviewId,
  );
  send(res, 200, { ok: true, like_count: row.like_count + 1 });
});

// ---------------------------------------------------------------------------
// 服务
// ---------------------------------------------------------------------------
const server = createServer(async (req, res) => {
  if (req.method === 'OPTIONS') return send(res, 204);
  const url = new URL(req.url, `http://localhost:${port}`);
  // 访问日志：便于联调取证（关闭：NOVEL_LOG=0）。
  if (process.env.NOVEL_LOG !== '0') {
    const startedAt = Date.now();
    res.on('finish', () => {
      console.log(
        `${req.method} ${url.pathname}${url.search} -> ${res.statusCode} ` +
          `${Date.now() - startedAt}ms`,
      );
    });
  }
  for (const r of routes) {
    if (r.method !== req.method) continue;
    const match = r.regex.exec(url.pathname);
    if (!match) continue;
    const params = {};
    r.keys.forEach((key, i) => {
      params[key] = decodeURIComponent(match[i + 1]);
    });
    try {
      await r.handler(req, res, params, url);
    } catch (e) {
      console.error(e);
      if (!res.headersSent) send(res, 500, { error: 'internal error' });
    }
    return;
  }
  send(res, 404, { error: 'not found' });
});

server.listen(port, () => {
  console.log(`novel backend listening on http://127.0.0.1:${port}`);
  console.log(`  data:   ${join(dataDir, 'novel.sqlite')}`);
  console.log(`  assets: ${assetsDir}`);
});
