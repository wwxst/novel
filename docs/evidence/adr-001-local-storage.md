# ADR-001：本地存储选型改为 sembast

- 状态：已采纳（Gate 0，2026-12-02）
- 取代：`docs/06-data-and-backend.md §4` 中「drift 主选、sembast 备选」的临时结论

## 背景

阶段一方案主选 drift 2.35.4，并把「Web 体积 ≤1.5 MB gzip、初始化 ≤300 ms」
作为定稿门限。Gate 0 实际执行时发现：

1. `sqlite3` 3.9.2 的 Web 后端需要**外部下载** `sqlite3.wasm` 与 worker 资源
   （包内 `assets/` 仅含头文件；README 明确要求从 GitHub releases 获取），
   而本仓库硬约束是「离线可构建、不引入 git/外网直连依赖」。
2. drift 的代码生成链（drift_dev + build_runner）增加生成物与离线构建面。

## 决策

采用 **sembast 3.10.1（Web 端 sembast_web 2.4.7）**：

- 纯 Dart，三端同构，无外部二进制；
- 体积增量实测 < 1 KB gzip（空包对照：512,645 → 512,801 B）；
- 文档型存储足以支撑本书规模（12 本书、182 份 JSON、单用户数据）。

## 影响

| 项 | 变化 |
|---|---|
| 仓储接口 | 不变（`BookRepository` 等仍只暴露领域方法） |
| 查询能力 | 放弃 SQL 聚合；书架/历史/进度均按 key 或全量扫描，规模内无性能问题 |
| 迁移脚本 | 无 SQL migration；`AppDatabase` 以 store 名管理结构 |
| 后端 | 仍使用 SQLite（`backend/migrations/0001_init.sql`），不受影响 |

## 回退路径

如未来数据量或查询复杂度增长，可新增 `drift` 实现替换 `AppDatabase` 内部，
仓储接口与 UI 无需改动；需同时解决 wasm 资源的离线打包（自托管 `sqlite3.wasm`）。
