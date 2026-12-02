// 后端 API 集成测试：启动真实服务进程 → 调用 HTTP → 断言数据落库。
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = fileURLToPath(new URL('.', import.meta.url));
const serverPath = resolve(here, '..', 'server.mjs');
const port = 8799;
const dataDir = mkdtempSync(join(tmpdir(), 'novel-backend-test-'));
const base = `http://127.0.0.1:${port}`;
let child;

before(async () => {
  child = spawn(process.execPath, [serverPath], {
    env: { ...process.env, PORT: String(port), DATA_DIR: dataDir },
    stdio: 'pipe',
  });
  // 等待端口就绪
  for (let i = 0; i < 60; i++) {
    try {
      const res = await fetch(`${base}/healthz`);
      if (res.ok) return;
    } catch {}
    await new Promise((r) => setTimeout(r, 100));
  }
  throw new Error('server did not start');
});

after(async () => {
  if (child) {
    await new Promise((resolvePromise) => {
      child.once('exit', resolvePromise);
      child.kill();
      setTimeout(resolvePromise, 3000);
    });
  }
  // Windows 下 SQLite WAL 文件可能短暂被占用，清理失败不影响测试结论。
  try {
    rmSync(dataDir, { recursive: true, force: true });
  } catch {}
});

async function json(path, options = {}) {
  const res = await fetch(`${base}${path}`, options);
  const body = await res.json();
  return { status: res.status, body };
}

test('healthz', async () => {
  const { status, body } = await json('/healthz');
  assert.equal(status, 200);
  assert.equal(body.ok, true);
});

test('book list / detail / catalog / chapter', async () => {
  const list = await json('/api/v1/books?feed=recommend');
  assert.equal(list.status, 200);
  assert.ok(Array.isArray(list.body));
  assert.ok(list.body.length >= 10);

  const bookId = list.body[0].book_id;
  const detail = await json(`/api/v1/books/${bookId}`);
  assert.equal(detail.status, 200);
  assert.equal(detail.body.book.book_id, bookId);

  const catalog = await json(`/api/v1/books/${bookId}/catalog`);
  assert.equal(catalog.status, 200);
  assert.ok(catalog.body.chapters.length > 0);

  const chapterId = catalog.body.chapters[0].chapter_id;
  const chapter = await json(`/api/v1/books/${bookId}/chapters/${chapterId}`);
  assert.equal(chapter.status, 200);
  assert.equal(chapter.body.chapter_id, chapterId);
  assert.ok(chapter.body.blocks.length > 0);
});

test('ranks and search', async () => {
  const tabs = await json('/api/v1/ranks');
  assert.equal(tabs.status, 200);
  assert.ok(tabs.body.length >= 3);

  const rank = await json(`/api/v1/ranks/${tabs.body[0].tab_id}`);
  assert.equal(rank.status, 200);
  assert.ok(rank.body.pages[0].items[0].book, 'rank item should join book');

  const search = await json('/api/v1/search?q=山海');
  assert.equal(search.status, 200);
  assert.ok(search.body.books.length > 0);

  const hot = await json('/api/v1/search/hot');
  assert.equal(hot.status, 200);
  assert.ok(hot.body.words.length > 0);
});

test('anonymous auth, shelf sync, progress sync', async () => {
  const login = await json('/api/v1/auth/anonymous', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ nickname: '测试读者' }),
  });
  assert.equal(login.status, 200);
  const { token, device_id: deviceId } = login.body;
  assert.ok(token);
  assert.ok(deviceId);

  const authHeaders = {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${token}`,
  };

  const me = await json('/api/v1/auth/me', { headers: authHeaders });
  assert.equal(me.status, 200);
  assert.equal(me.body.nickname, '测试读者');

  // 未带 token 必须 401
  const unauth = await json('/api/v1/shelf');
  assert.equal(unauth.status, 401);

  // 书架同步
  const putShelf = await json('/api/v1/shelf', {
    method: 'PUT',
    headers: authHeaders,
    body: JSON.stringify({
      device_id: deviceId,
      items: [
        {
          book_id: '9000000000000000001',
          book_name: '山海旧闻',
          last_read_time: 100,
        },
      ],
    }),
  });
  assert.equal(putShelf.status, 200);
  const shelf = await json('/api/v1/shelf', { headers: authHeaders });
  assert.equal(shelf.body.items.length, 1);

  // 同设备时间倒退被忽略
  const stale = await json('/api/v1/progress/9000000000000000001', {
    method: 'PUT',
    headers: authHeaders,
    body: JSON.stringify({
      device_id: deviceId,
      ms_timestamp: 200,
      chapter_id: 'c1',
      chapter_index: 0,
      page_index: 2,
    }),
  });
  assert.equal(stale.status, 200);
  const stale2 = await json('/api/v1/progress/9000000000000000001', {
    method: 'PUT',
    headers: authHeaders,
    body: JSON.stringify({
      device_id: deviceId,
      ms_timestamp: 100,
      chapter_id: 'c1',
      chapter_index: 0,
      page_index: 9,
    }),
  });
  assert.equal(stale2.body.ignored, true);

  const progress = await json('/api/v1/progress/9000000000000000001', {
    headers: authHeaders,
  });
  assert.equal(progress.body.page_index, 2);
});

test('reviews: post and list', async () => {
  const login = await json('/api/v1/auth/anonymous', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ nickname: '书评人' }),
  });
  const headers = {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${login.body.token}`,
  };
  const created = await json('/api/v1/reviews/9000000000000000001', {
    method: 'POST',
    headers,
    body: JSON.stringify({ content: '测试书评', score: 5 }),
  });
  assert.equal(created.status, 200);
  assert.equal(created.body.content, '测试书评');

  const list = await json('/api/v1/reviews/9000000000000000001');
  assert.equal(list.status, 200);
  assert.equal(list.body.length, 1);
  assert.equal(list.body[0].user_name, '书评人');
});
