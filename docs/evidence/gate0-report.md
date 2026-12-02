# Gate 0 报告（2026-12-02）

> 执行环境：Windows 11 26H2；Flutter 3.50.1 stable / Dart 3.14.0 / engine `4d35714800`；
> Android SDK `D:\Develop\tools\android-sdk`（platform 35/36，build-tools 34/35/36，无 emulator）；
> Edge 158；Node v24.20.0；JDK 21.0.12.1；Gradle 8.9（Android 工程由 Flutter 使用 9.5.0 daemon）。

## 1. 探针结果

| 探针 | 门限 | 实测 | 结论 |
|---|---|---|---|
| Flutter 工程可构建 | 构建成功 | `flutter create` + 依赖安装成功 | 通过 |
| Web release 构建 | 成功且可打开 | `flutter build web --release` 成功；Edge 无头打开 7 个路由，0 控制台错误 | 通过 |
| 依赖解析 | 9 个直接依赖可解析 | `flutter pub add` 全部解析成功，`pubspec.lock` 入库 | 通过 |
| 字体子集 | ≤1.2 MB（woff2） | GB2312 7542 字符子集：woff2 **1,033,744 B（0.99 MiB）**；ttf 2,315,240 B | 通过 |
| 本地存储 Web 体积 | ≤1.5 MB gzip 增量 | sembast + shared_preferences 空包增量 **< 1 KB**（main.dart.js 从 1,648,265 → 1,648,649 B，gzip 512,645 → 512,801 B） | 通过 |
| 金标复现 | 8 页 / 94 行 | 纯 Dart 迁移后 `flutter test`：**8 页 / 94 行 / 每页行数 `[10,0,14,14,14,14,14,14]` / 每页首行字数 `[13,0,13,4,8,5,15,13]`** | 通过 |
| 仓库骨架 | arch_check / 测试 / CI 脚本 | `tool/arch_check.dart` 通过（68 文件）；`flutter test` 通过 | 通过 |

## 2. 关键技术裁决

### 2.1 本地存储：sembast（方案中的回退项）

原方案主选 drift，但 Gate 0 实测发现 drift 的 Web 后端依赖外部下载
`sqlite3.wasm`（sqlite3 3.9.2 的 `assets/` 只有头文件），与「离线可构建」的硬约束冲突。
sembast 为纯 Dart、三端同构，体积增量 < 1 KB gzip，满足单包/少依赖约束。
**记录为 ADR-001**，并保留 `AppDatabase` 抽象，后续如需 SQL 可替换实现而不改仓储接口。

### 2.2 Web 渲染与字体

- 字体必须打包并随应用加载；未指定 `fontFamily` 时 Web 端渲染为豆腐块（实测截图 `docs/evidence/web/reader-tofu.png` 之前状态）。
- 指定 `NotoSansSC` 后正文正常渲染（`docs/evidence/web/reader.png`）。
- 首屏 main.dart.js gzip 约 **0.93 MB**（3,216,893 B 未压缩），字体 2.3 MB ttf（Web 构建会产出字体资源）；
  后续可切 woff2 与按需加载，列为 P2 优化项。

### 2.3 平台验证矩阵

| 平台 | 构建 | 运行 | 证据 |
|---|---|---|---|
| Web（Edge/Chromium） | PASS | PASS（7 路由截图 + 0 控制台错误） | `docs/evidence/web/` |
| Android | 进行中（首次构建需联网拉 Maven 依赖，曾 Read timed out） | unverified（无模拟器/真机） | 见 `docs/evidence/android-build.log` |
| iOS | 未构建（无 macOS） | unverified | — |

**未验证项不冒充通过。**

## 3. 复现命令

```powershell
D:\Develop\tools\flutter-sdk\flutter\bin\flutter.bat test test/unit
D:\Develop\tools\flutter-sdk\flutter\bin\flutter.bat test test/widget
D:\Develop\tools\flutter-sdk\flutter\bin\flutter.bat test test/integration
node --test "backend/test/*.test.mjs"
D:\Develop\tools\flutter-sdk\flutter\bin\dart run tool/arch_check.dart
D:\Develop\tools\flutter-sdk\flutter\bin\flutter.bat build web --release
node tools/web_smoke/smoke.mjs
```
