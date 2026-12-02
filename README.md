# Novel · Flutter 三端小说阅读器

> 状态：**开发中（Tier A 已落地并验证）**。阅读器核心、书城/书架/搜索/详情/设置、离线缓存、
> 书签划线笔记、评论与自建后端（账号/同步）已实现；Web 端已实际运行验证，Android/iOS 构建与
> 真机验证状态见 [docs/12-implementation-status.md](docs/12-implementation-status.md)。

## 1. 项目定位

一套 Flutter 代码同时构建 **Android / iOS / Web** 三端的小说阅读产品，面向个人长期维护：

- 一套 UI、状态管理、业务逻辑与阅读器核心，三端共享；平台差异只放在明确的适配层。
- 阅读器是核心资产：中文断行、分页、进度锚点、重排、翻页动画与长时间阅读稳定性优先于其他指标。
- 结构简单、边界清楚：不引入只为「看起来企业级」而存在的抽象。
- 产品目标是完整小说产品，不是演示页面集合。
- 自带单体后端（Node + SQLite），提供匿名账号、云书架与进度同步；可单机部署。

**非目标**：电商、支付、会员充值、广告、游戏、短剧、漫画、创作发布。

## 2. 技术基线

| 项 | 选择 | 状态 |
|---|---|---|
| 框架 | Flutter 3.50.1 / Dart 3.14.0 | 已用 |
| 状态管理 | Riverpod 3.5（手写 Notifier） | 已用 |
| 路由 | go_router 18（path URL、深链、tab 保活） | 已用 |
| 本地存储 | sembast + shared_preferences（见 ADR-001） | 已用 |
| 阅读器 | 自研排版：逐段断行 → 固定行距装页 → 自绘页面 | 已用，金标通过 |
| 后端 | Node 22+ 内置 SQLite 单体服务 | 已实现并测试 |
| 字体 | Noto Sans SC 子集（GB2312，woff2 1.03 MB） | 已用 |

## 3. 仓库结构

```
novel/
├─ lib/
│  ├─ app/            # 应用壳、主题、路由
│  ├─ bootstrap/      # AppGraph 装配、Riverpod providers
│  ├─ design/         # 设计 token（颜色/尺寸/阅读主题）
│  ├─ domain/         # 领域模型（书籍/章节/进度/设置）
│  ├─ data/           # API（Mock/Remote）、sembast 库、仓储、同步
│  ├─ reader/         # 纯算法（layout/nav）+ 渲染 UI（ui/）
│  ├─ features/       # 书城/分类/书架/搜索/详情/阅读/我的/设置/下载/标注
│  └─ widgets/        # 跨 feature 组件
├─ assets/mock/       # 182 份自写测试数据
├─ assets/fonts/      # Noto Sans SC 子集 + 许可说明
├─ backend/           # Node + SQLite 单体后端（源码/迁移/测试）
├─ tool/              # arch_check 架构门禁
├─ tools/             # 字体子集脚本、Web 冒烟脚本
├─ test/              # unit / widget / integration
└─ docs/              # 方案、状态、证据
```

## 4. 快速开始

```bash
# 依赖
D:\Develop\tools\flutter-sdk\flutter\bin\flutter.bat pub get

# 单元 + Widget 测试
flutter test test/unit test/widget

# 架构门禁
dart run tool/arch_check.dart

# Web 运行
flutter build web --release
# 部署：任意静态服务器 + SPA rewrite 到 index.html

# 后端
node backend/server.mjs          # http://127.0.0.1:8787
node --test "backend/test/*.test.mjs"
```

客户端接入后端：设置 → 服务端地址 → 数据源切为「自有服务端」→ 重启 → 我的 → 登录。

## 5. 文档索引

| 文档 | 内容 |
|---|---|
| [docs/12-implementation-status.md](docs/12-implementation-status.md) | **实现状态与未验证项（以此为准）** |
| [docs/evidence/gate0-report.md](docs/evidence/gate0-report.md) | Gate 0 探针结果 |
| [docs/evidence/adr-001-local-storage.md](docs/evidence/adr-001-local-storage.md) | 存储选型 ADR |
| [docs/03-architecture.md](docs/03-architecture.md) | 三端统一架构 |
| [docs/04-reader-engine.md](docs/04-reader-engine.md) | 阅读器引擎方案与不变量 |
| [docs/06-data-and-backend.md](docs/06-data-and-backend.md) | 数据层与后端 |
| [backend/README.md](backend/README.md) | 后端 API 与部署 |
| [docs/11-adversarial-review.md](docs/11-adversarial-review.md) | 独立质疑与裁决 |

## 6. 许可与素材

- 正文、书名、作者、评论、热词均为仓库内自写测试素材；
- 字体为 SIL OFL 1.1，见 [assets/fonts/LICENSES.md](assets/fonts/LICENSES.md)；
- 封面使用纯色占位，不含第三方图片。
