# 12 · 实现状态（持续更新）

> 本文件记录**实际已实现并验证**的功能，不是计划。
> 判据：代码存在 + 测试通过 + 有运行证据（Web 截图 / 测试输出）。

## 1. 已完成并验证

| 模块 | 状态 | 验证方式 |
|---|---|---|
| 阅读器纯算法（断行/避头尾/装页/锚点/指纹/翻章） | 完成 | 金标 8 页 94 行；锚点往返；字号往返 ±1；`test/unit/pagination_golden_test.dart` |
| 阅读器 UI（绘制/5 种翻页/菜单/目录/设置/TTS/书签/划线） | 完成 | Web 实机截图；`test/widget/reader_widget_test.dart` |
| 阅读设置（19 档字号/4 档行距/5 档边距/7 主题/5 翻页/对齐/常亮/字体切换） | 完成 | 设置持久化单测；Web 截图 |
| 书城首页 / 频道 / 榜单 / 分类 | 完成 | Web 截图；widget 测试 |
| 搜索（热词/历史/结果/空态/错误态） | 完成 | 单测 + Web 截图 |
| 详情页（加入书架/开始阅读/目录预览） | 完成 | widget 测试 + Web 截图 |
| 书架（置顶/星标/删除/最近阅读） | 完成 | 仓储单测 + Web 截图 |
| 历史 / 消息 / 我的 / 设置 | 完成 | widget 测试 + Web 截图 |
| 离线缓存与下载管理 | 完成 | 仓储离线回退单测 |
| 书签 / 划线 / 笔记 | 完成 | 仓储单测 |
| 书评（发布/列表/点赞） | 完成 | 仓储单测 + 后端集成测试 |
| 账号（匿名登录）/ 云书架 / 进度同步 | 完成（需自部署后端） | 前后端联调测试 `test/integration/remote_api_test.dart` |
| 数据备份与恢复（JSON 导出/导入/清空） | 完成 | 仓储单测 |
| 后端（Node + SQLite 单体） | 完成 | `node --test` 5 项集成测试 |
| 架构门禁 | 完成 | `dart run tool/arch_check.dart` |
| Web 冒烟 | 完成 | `node tools/web_smoke/smoke.mjs`（7 路由 0 错误） |

## 2. 已知未验证 / 未完成

| 项 | 状态 | 原因 |
|---|---|---|
| Android 真机/模拟器运行 | unverified | 本机无 emulator、无连接设备 |
| iOS 构建与运行 | unverified | 无 macOS/Xcode |
| Android release 签名 | 未做 | 需用户提供密钥 |
| Web DOM 文本镜像（Ctrl+F/读屏） | 未实现 | Canvas 正文；列为下一阶段 P1 |
| 段落级精确划线（跨行/跨段） | 部分实现 | 当前按整行选择，跨行选择待补 |
| TTS 真机音色/后台播放 | unverified | 依赖系统 TTS 引擎 |
| 消息推送 | 未实现 | 需推送服务，UI 明确说明 |
| 多用户/权限/未成年模式 | 未实现 | 范围外或需单独立项 |

## 3. 测试基线

| 套件 | 用例数 | 命令 |
|---|---:|---|
| 单元（算法 + 仓储） | 23 | `flutter test test/unit` |
| Widget | 6 | `flutter test test/widget` |
| 前后端联调 | 4 | `flutter test test/integration` |
| 后端 API | 5 | `node --test "backend/test/*.test.mjs"` |
| 架构检查 | 68 文件 | `dart run tool/arch_check.dart` |
