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
| 账号（匿名登录）/ 云书架 / 进度双向同步 | 完成（需自部署后端） | 前后端联调测试 6 项；Android 模拟器实测见 `docs/evidence/android-backend-sync.md` |
| 书评（后端列表/发布/点赞，离线降级本机） | 完成 | 详情页书评区；联调测试 + widget 测试；模拟器实测 `docs/evidence/android/review-posted.png` |
| 数据备份与恢复（JSON 导出/导入/清空） | 完成 | 仓储单测 |
| 后端（Node + SQLite 单体） | 完成 | `node --test` 5 项集成测试 |
| 架构门禁 | 完成 | `dart run tool/arch_check.dart` |
| Web 冒烟 | 完成 | `node tools/web_smoke/smoke.mjs`（7 路由 0 错误） |

## 2. 本轮修复（Android 模拟器实测发现）

| 缺陷 | 现象 | 修复 |
|---|---|---|
| 阅读器字号被 DPR 放大 | 正文显示为 2.625 倍 | `page_painter` 按 density 缩放画布 |
| 长按坐标错位 | 划线命中错行 | 手势坐标 dp→px 换算 |
| 分页视口与绘制区域不一致 | 最后一行被页脚遮挡 | `LayoutBuilder` 实测可用尺寸并统一传入分页 |
| 详情页进度不刷新 | 显示「读到 第1章」 | `progressProvider` 改为 `StreamProvider` 实时订阅 |
| 阅读器视口高度未扣 SafeArea | 内容盒偏大 | 分页改用扣除系统栏后的尺寸 |
| 云端同步的进度 `device_id` 为空 | 登录前进度上传后被判为"另一台设备"，同设备单调失效 | `SyncService.pushProgress` 强制使用当前登录设备 ID |
| 同步只推不拉 | 第二台设备永远拿不到云端进度 | `syncNow` 先拉书架与每本书进度再推，报表增加 `progressPulled` |
| 登录后不同步 | 需手动点"立即同步" | 登录成功即同步 + 启动 5 分钟周期同步；已登录冷启动先拉一次 |
| 写书评崩溃 | 关闭对话框时触发 `_dependents.isEmpty` 框架断言 | 对话框改为独立 StatefulWidget 自持控制器；新增 widget 回归测试 |

## 3. 已知未验证 / 未完成

| 项 | 状态 | 原因 |
|---|---|---|
| Android 真机/模拟器运行 | **PASS（模拟器）** | Android 15 (API 35) x86_64 AVD，截图见 `docs/evidence/android/`；未在物理真机验证 |
| iOS 构建与运行 | unverified | 无 macOS/Xcode |
| Android release 签名 | 未做 | 需用户提供密钥 |
| Web DOM 文本镜像（Ctrl+F/选择/复制） | **已实现** | `lib/platform/text_mirror/`；`tools/web_smoke/mirror_acceptance.mjs` 验证 1132 字符可选中可查找；逐行坐标对齐未做 |
| 段落级精确划线（跨行/跨段） | 部分实现 | 当前按整行选择，跨行选择待补 |
| TTS 真机音色/后台播放 | unverified | 依赖系统 TTS 引擎 |
| 消息推送 | 未实现 | 需推送服务，UI 明确说明 |
| 多用户/权限/未成年模式 | 未实现 | 范围外或需单独立项 |

## 4. 测试基线

| 套件 | 用例数 | 命令 |
|---|---:|---|
| 单元（算法 + 仓储 + 文本镜像 + 语义） | 29 | `flutter test test/unit` |
| Widget（含书评发布/取消） | 8 | `flutter test test/widget` |
| 前后端联调（含进度双向同步、书评） | 6 | `flutter test test/integration` |
| 后端 API | 5 | `node --test "backend/test/*.test.mjs"` |
| 架构检查 | 74 文件 | `dart run tool/arch_check.dart` |
| 性能（分页） | 2 | `flutter test test/perf` |
| Web 冒烟 | 7 路由 0 错误 | `node tools/web_smoke/smoke.mjs` |
| Web 文本镜像验收 | 1（1132 字符可选中可查找） | `node tools/web_smoke/mirror_acceptance.mjs` |

## 5. 最近一次全量回归（2026-12-03）

| 检查 | 结果 |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test test/unit test/widget` | 39 passed |
| `flutter test test/integration` | 6 passed（自行拉起临时后端） |
| `node --test backend/test/*.test.mjs` | 5 passed |
| `dart run tool/arch_check.dart` | OK（74 files） |
| `flutter build web --release` | 成功 |
| `flutter build apk --debug` | 成功并安装到 AVD |
| 模拟器实测 | 数据源=自有服务端、匿名登录、立即同步、书评发布均有后端日志与 SQLite 落库证据 |
