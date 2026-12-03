# Android 模拟器 ↔ 自建后端联调记录（2026-12-03）

## 目的

验证「数据源切换为自有服务端后，应用真实请求后端」以及「匿名登录 / 云书架 / 进度同步」
不是 Mock 伪装，而是有服务端数据落库证据。

## 环境

| 项 | 值 |
|---|---|
| 后端 | `node backend/server.mjs`，`PORT=8787`，`DATA_DIR=./backend/data` |
| 数据库 | `backend/data/novel.sqlite`（Node 22 `node:sqlite`） |
| 设备 | AVD `novel_test`，Android 15（API 35），x86_64 |
| 应用 | `app-debug.apk`，包名 `app.wwxst.novel` |
| 网络 | 模拟器经 `10.0.2.2:8787` 访问宿主后端 |

## 证据链

### 1. 数据源与地址已持久化

`adb shell run-as app.wwxst.novel cat shared_prefs/FlutterSharedPreferences.xml`：

```
flutter.app.settings.v1 = {"data_source":"remote","api_base_url":"http://10.0.2.2:8787",...}
```

截图：`settings-check.png`（设置页显示「数据源：自有服务端」「服务端地址 http://10.0.2.2:8787」）。

### 2. 冷启动真实请求后端

本轮给 `backend/server.mjs` 增加访问日志（`NOVEL_LOG=0` 可关闭），重启后端后
`am force-stop` + 重新启动应用，日志出现：

```
GET /api/v1/books?feed=recommend -> 200 6ms
GET /api/v1/books?feed=recommend -> 200 1ms
```

首行为 Mock 数据源时期的对照（无请求），后两行为切换 remote 后的真实请求。
截图：`remote-home-verified.png`。

> 注：首次检查时日志为空，原因是当时后端尚未加访问日志，不能据此判定"未生效"；
> 加日志后复测确认请求到达。

### 3. 匿名登录

我的 → 登录 → 匿名登录（昵称「本地读者」）后：

```
POST /api/v1/auth/anonymous -> 200 5ms
```

界面显示「本地读者 / 已开启云同步」，账号页显示设备 ID `dev_ce68823cbebcee04`。
截图：`login-done.png`、`account.png`。

### 4. 立即同步

点击「立即同步」：

```
GET  /api/v1/shelf -> 200 2ms
PUT  /api/v1/shelf -> 200 9ms
PUT  /api/v1/progress/9000000000000000001 -> 200 4ms
```

界面提示「同步完成：合并书架 0 条，上传进度 1 条」。截图：`sync-now.png`。

### 5. 服务端落库（直接查 SQLite）

```
accounts: acc_7e9ee0d0405bc522b3fd1bbb / 本地读者
shelf_items: book 9000000000000000001「山海旧闻」，last_read_chapter_title「第8章 纸鸢」
reading_progress: chapter_id 9101000000000000008, chapter_index 7, book_page_progress 0.237
```

与客户端进度（第 8 章、约 24%）一致。

## 本轮修复的缺陷

| # | 现象 | 根因 | 修复 |
|---|---|---|---|
| 1 | 上传进度的 `device_id` 为空 | 登录前生成的进度 `deviceId=''`，`pushProgress` 用 payload 里的空值覆盖了当前设备 | `pushProgress` 强制写入 `_deviceId`；服务端「同设备单调不回退」因此生效 |
| 2 | `syncNow` 只推不拉 | 只 pushShelf + pushProgress，未拉取其他设备的进度 | 改为「先拉书架与每本书进度，再推」，`SyncReport` 增加 `progressPulled` |
| 3 | 登录后未自动同步 | 登录只保存 token，未启动周期同步 | 登录成功后立即 `syncNow()` 并 `startPeriodic()`；已登录冷启动也会先同步一次 |
| 4 | 联调测试在 4 项后超时 | 测试未排空子进程 stdout，管道写满导致服务端阻塞 | 持续消费 `server.stdout/stderr` |

## 复现命令

```bash
# 后端
PORT=8787 DATA_DIR=./backend/data node backend/server.mjs

# 模拟器侧
adb shell am force-stop app.wwxst.novel
adb shell am start -n app.wwxst.novel/.MainActivity
adb logcat -d | grep flutter

# 联调测试（自行拉起临时后端，端口 8796）
flutter test test/integration/remote_api_test.dart
```

## 未覆盖

- 多台真实设备间的同步（仅用同一 token 的两个本地内存库模拟第二设备）。
- 弱网/断网重连下的同步重试（当前周期同步 5 分钟，失败静默重试）。
- 后端未部署到公网，HTTPS/反向代理路径未验证（部署脚本见 `backend/DEPLOY.md`，未实际执行）。
