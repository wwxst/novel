# Android 模拟器验证记录（2026-12-03）

## 环境

| 项 | 值 |
|---|---|
| 设备 | Android Emulator `sdk gphone64 x86 64`，AVD `novel_test` |
| 系统 | Android 15（API 35），x86_64，Google APIs |
| 图形 | `swiftshader_indirect`（软件渲染） |
| Flutter | 3.50.1 / Dart 3.14.0 / engine `4d35714800` |
| APK | `app-debug.apk`（debug 签名，173 MB，未混淆） |
| 命令 | `emulator -avd novel_test -no-snapshot -no-boot-anim -gpu swiftshader_indirect` |

启动耗时：`sys.boot_completed=1` 约 20s（冷启动，无快照）。

## 逐项验证

| 功能 | 操作 | 结果 | 证据 |
|---|---|---|---|
| 应用启动 | 冷启动 `MainActivity` | PASS，无崩溃 | `home.png` |
| 书城列表 | 默认 tab | PASS，12 本书渲染、封面占位、标签/评分正确 | `home.png` |
| 书籍详情 | 点击首本书 | PASS，简介/目录 30 章/底部按钮 | `detail.png` |
| 阅读器渲染 | 点击「开始阅读」 | PASS，标题+正文+页码 1/8 | `reader.png` |
| 翻页 | 左滑 | PASS，页码 1/8 → 2/8，图片页正确 | `menu.png`（2/8） |
| 阅读菜单 | 单击中央 | PASS，顶栏+底栏+进度条 | `menu.png` |
| 目录 | 菜单→目录 | PASS，当前章高亮，跳转第 3/8 章生效 | `night.png`、`chapter8.png` |
| 返回逐层关闭 | 系统返回键 | PASS，先关目录/菜单，再退出阅读器 | `after-back.png` |
| 字号调整 | 设置→A+ ×4 | PASS，正文重排、页数 8→12 | `font-larger-body.png` |
| 夜间模式 | 菜单→夜间 | PASS，7 档主题切换、正文可读 | `night.png` |
| 进度持久化 | 退出阅读器→重进详情 | PASS，按钮变「继续阅读」，显示「读到 第8章」 | `resume-detail.png` |
| 进度恢复 | 点击「继续阅读」 | PASS，回到第 8 章、夜间主题、原页码 | `resume-reader.png` |
| 加入书架 | 详情→加入书架 | PASS，按钮变「已在书架」 | `shelf.png` |
| 书架进度 | 书架 tab | PASS，「读到 第8章 · 11%」（实时读取进度记录） | `shelf-tab.png` |
| 搜索 | 热词「山海」 | PASS，结果 1 本，历史写入 | `search-landing.png`、`search-results.png` |
| 榜单 | 书城→榜单 | PASS，5 tab + 排名/热度/评分 | `rank.png` |
| 我的 | tab 4 | PASS，未登录态、书架/历史计数、入口齐全 | `mine.png` |
| 设置 | 我的→设置 | PASS，字号 28dp 已持久化、数据源/备份入口 | `app-settings.png` |
| 备份导出 | 设置→导出备份 | PASS，剪贴板写入含 `format_version` 的 JSON | `backup-export.png` |
| 离线阅读 | 飞行模式→重开→已读章节 | PASS，缓存章节正常渲染（第8章 1/9） | `offline-shelf.png`、`offline-reader.png` |
| 消息页 | 我的→消息 | PASS，明确「推送将在接入服务端后开放」 | `app-settings.png` 前序截图 |

## 本轮修复的缺陷（均由模拟器实测发现）

| # | 现象 | 根因 | 修复 |
|---|---|---|---|
| 1 | 正文字号为设计值 2.625 倍 | 排版规格用物理 px，Canvas 坐标是 dp | `page_painter` 按 `spec.density` 缩放画布 |
| 2 | 长按划线命中错误行 | 手势坐标 dp 与分页 px 混用 | 手势 y 乘 `spec.density` |
| 3 | 最后一行被页脚遮挡 | 分页内容盒与绘制区域高度不一致 | `LayoutBuilder` 实测可用尺寸，分页与绘制共用 |
| 4 | 详情页进度不刷新 | `FutureProvider` 缓存了旧值 | 改为 `StreamProvider` 订阅库变更 |
| 5 | 分页视口未扣系统栏 | 使用整屏尺寸 | 扣除 SafeArea 后的尺寸 |
| 6 | 先读后加书架显示「未读」 | 书架冗余字段是加入时快照 | `ShelfRepository.add` 回填进度；书架卡片实时订阅进度 |

## 未覆盖

- 物理真机（性能、手势、厂商 ROM 差异）未验证；
- 覆盖/仿真/上下三种翻页动画仅在代码层实现，模拟器软件渲染下未逐帧验证；
- TTS 未在模拟器上验证音色与后台播放（模拟器无完整 TTS 引擎）。
