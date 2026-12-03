# 后端部署说明

## 1. 依赖

- Node.js **22.5+**（使用内置 `node:sqlite`，无需 `npm install`）
- 约 200 MB 磁盘（数据库 + 书籍 JSON 资产）
- 无外部数据库、无 Redis、无消息队列

## 2. 目录布局

```
/opt/novel/
├─ backend/
│  ├─ server.mjs
│  └─ data/            # 运行时创建，SQLite + WAL
└─ assets/mock/        # 书籍/章节 JSON（与客户端同源）
```

## 3. 启动（systemd）

`/etc/systemd/system/novel-backend.service`：

```ini
[Unit]
Description=Novel backend
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/novel
Environment=PORT=8787
Environment=DATA_DIR=/opt/novel/backend/data
Environment=NOVEL_ASSETS=/opt/novel/assets/mock
Environment=CORS_ORIGIN=https://novel.example.com
ExecStart=/usr/bin/node backend/server.mjs
Restart=always
RestartSec=3
User=novel
Group=novel

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now novel-backend
curl -s http://127.0.0.1:8787/healthz
```

## 4. 反向代理（Caddy 示例）

```
novel.example.com {
    encode gzip
    handle /api/* {
        reverse_proxy 127.0.0.1:8787
    }
    handle /healthz {
        reverse_proxy 127.0.0.1:8787
    }
    # 前端静态文件（Flutter Web 构建产物）
    root * /var/www/novel
    try_files {path} /index.html
    file_server
}
```

`try_files ... /index.html` 是 Flutter Web path URL 策略的必需 SPA rewrite。

## 5. 备份

```bash
# 一致性备份（WAL 模式下使用 sqlite3 在线备份）
sqlite3 /opt/novel/backend/data/novel.sqlite ".backup '/backup/novel-$(date +%F).sqlite'"
```

建议每日 cron + 保留 14 天。书籍 JSON 资产随代码版本管理，无需单独备份。

## 6. 升级

1. 停服务：`systemctl stop novel-backend`
2. 更新代码与资产；
3. 如有新迁移脚本，按 `backend/migrations/` 版本号顺序执行；
4. 启动并检查 `/healthz` 与 `/api/v1/books`。

## 7. 安全注意

- token 只返回一次，服务端仅存 sha256；
- 生产必须设置 `CORS_ORIGIN` 为前端实际域名，不要用 `*`；
- 反向代理层开启 HTTPS，不要直接暴露 8787；
- 数据库文件与 `.env` 不入版本库（`.gitignore` 已覆盖）。
