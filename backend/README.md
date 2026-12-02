# 小说后端（单体服务）

## 定位

个人维护的单一 HTTP 服务：Node.js 22+ 内置 `node:sqlite`，零外部依赖、单文件数据库。
提供匿名账号、书架同步、阅读进度同步、评论、搜索与书籍内容 API。

**不包含**：支付、广告、电商、短剧、漫画、创作发布等非阅读核心业务。

## 运行

```bash
node backend/server.mjs
# 默认 http://127.0.0.1:8787，数据库 backend/data/novel.sqlite
```

环境变量（见 `.env.example`）：

| 变量 | 默认 | 说明 |
|---|---|---|
| `PORT` | 8787 | 监听端口 |
| `DATA_DIR` | `backend/data` | SQLite 与 WAL 文件目录 |
| `NOVEL_ASSETS` | `assets/mock` | 书籍/章节 JSON 目录 |
| `CORS_ORIGIN` | `*` | 允许的跨域来源 |

生产部署建议：反向代理（Caddy/Nginx）终止 TLS，进程用 systemd/supervisor 守护，
`DATA_DIR` 指向持久化卷。

## 客户端接入

1. 应用「设置 → 服务端地址」填入后端地址（如 `https://novel.example.com`）；
2. 「设置 → 数据源」切换为「自有服务端」；
3. 重启应用；「我的 → 登录」执行匿名登录后开启云同步。

## API

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/healthz` | 健康检查 |
| POST | `/api/v1/auth/anonymous` | 匿名登录，返回 token/device_id |
| GET | `/api/v1/auth/me` | 当前账号与设备 |
| GET | `/api/v1/books?feed=` | 书城信息流 |
| GET | `/api/v1/books/:id` | 书籍详情 |
| GET | `/api/v1/books/:id/catalog` | 目录 |
| GET | `/api/v1/books/:id/chapters/:cid` | 正文 |
| GET | `/api/v1/ranks` `/api/v1/ranks/:tabId` | 榜单 |
| GET | `/api/v1/search?q=` `/api/v1/search/hot` | 搜索/热词 |
| GET/PUT | `/api/v1/shelf` | 书架同步（LWW） |
| DELETE | `/api/v1/shelf/:bookId` | 删除书架条目 |
| GET/PUT | `/api/v1/progress/:bookId` | 进度同步（同设备单调、跨设备 LWW） |
| GET/POST | `/api/v1/reviews/:bookId` | 评论列表/发布 |
| POST | `/api/v1/reviews/:reviewId/like` | 点赞 |

鉴权：`Authorization: Bearer <token>`；token 只在创建时返回一次，服务端仅存 sha256。

## 数据与迁移

- 结构定义：`backend/migrations/0001_init.sql`（与 `server.mjs` 内 `db.exec` 一致）；
- 升级方式：新增 `000N_*.sql` 并在服务启动时按版本号顺序执行（当前 v1 由 server 内联创建）。

## 测试

```bash
node --test backend/test/
```
