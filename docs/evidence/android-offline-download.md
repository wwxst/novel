# Android 整本下载与离线阅读实测（2026-12-03）

## 环境

| 项 | 值 |
|---|---|
| 设备 | AVD `novel_test`，Android 15（API 35），x86_64 |
| 数据源 | 自有服务端 `http://10.0.2.2:8787`（真实 HTTP，非 Mock） |
| 书 | 山海旧闻（30 章） |

## 步骤与证据

### 1. 整本下载

详情页 → 下载图标 → 「下载整本」。

- 下载中：`下载中 9/30`，进度条推进（截图 `download-progress.png` 未入库，过程截图见同目录）。
- 完成后：`已下载 30/30`，缓存 9.7 KB → 58.2 KB（截图 `download-complete.png`）。
- 后端访问日志逐章出现 `GET /api/v1/books/.../chapters/91010000000000000NN -> 200`，
  说明下载走的是真实接口而非内置数据。

### 2. 离线阅读

开启飞行模式（`adb shell cmd connectivity airplane-mode enable`）→ 强制停止并冷启动应用。

- 书城仍可渲染：本地缓存的书单兜底（截图 `offline-home.png` 未入库）。
- 书架 → 山海旧闻 → 详情页正常，目录 30 章（截图 `offline-detail-whole-book.png`）。
- 继续阅读 → 第 10 章正文正常渲染，划线仍在（截图 `offline-reader-whole-book.png`）。
- 打开目录跳转第 5 章成功（截图 `offline-catalog-jump.png`）。

### 3. 恢复网络

`adb shell cmd connectivity airplane-mode disable` → `airplane_mode_on=0`，
后端 `/healthz` 返回 `{"ok":true}`。

## 结论

- 整本下载真实请求后端并落本地库，缓存体积随章节增长。
- 断网后已下载章节可读、目录可跳转、划线可见。
- **未验证**：未下载章节在离线时的错误文案（本轮只下载了整本）；
  弱网（超时/半连接）下的下载失败重试未构造。

## 复现命令

```bash
adb shell input tap <详情页下载图标>
# 等待「已下载 30/30」
adb shell cmd connectivity airplane-mode enable
adb shell am force-stop app.wwxst.novel
adb shell am start -n app.wwxst.novel/.MainActivity
```
