# 13 · 发布检查清单

> 用途：每次发布前逐项勾选；未勾选项必须写明原因与状态（`unverified` 不计通过）。

## 1. 构建

| 项 | 命令 | 状态 |
|---|---|---|
| Web release | `flutter build web --release` | PASS（见 `docs/evidence/web/`） |
| Android debug APK | `flutter build apk --debug` | PASS（`build/app/outputs/flutter-apk/app-debug.apk`，约 200 MB；已安装到 AVD） |
| Android release APK | 需 `android/key.properties` + keystore | **阻塞：需用户提供签名** |
| iOS 构建 | 需 macOS/Xcode | **unverified** |

## 2. 质量门禁

```bash
flutter analyze                     # 0 issues
flutter test test/unit test/widget  # 全部通过
flutter test test/integration       # 需 Node 22+
dart run tool/arch_check.dart       # OK
node --test "backend/test/*.test.mjs"
node tools/web_smoke/smoke.mjs
node tools/web_smoke/mirror_acceptance.mjs
```

## 3. 三端验证矩阵

| 功能 | Web | Android（AVD API 35） | iOS |
|---|---|---|---|
| 书城/分类/榜单/搜索 | PASS | PASS（截图见 `docs/evidence/android/`） | unverified |
| 详情/书架/我的/设置 | PASS | PASS | unverified |
| 阅读器分页/翻页/设置 | PASS | PASS | unverified |
| 进度保存与恢复 | 单测 PASS | PASS（重启后「继续阅读」回到原章页） | unverified |
| 离线缓存 | 单测 PASS | PASS（飞行模式重开已读章节） | unverified |
| 书签/划线/笔记 | 单测 PASS | 部分（长按按行选择；跨行精确选择未做） | unverified |
| 书评（后端列表/发布/点赞） | PASS（联调 6 项） | PASS（模拟器发布 → 后端落库） | unverified |
| 账号/云同步 | 联调 PASS | PASS（匿名登录、立即同步、冷启动拉取） | unverified |
| 备份恢复 | 单测 PASS | PASS（导出到剪贴板） | unverified |
| 文本镜像（Ctrl+F/选择） | PASS（`mirror_acceptance.mjs`） | 不适用 | 不适用 |

## 4. 发布前人工项

- [ ] Android 正式签名 keystore（用户提供）
- [ ] 后端域名与证书（用户提供）
- [ ] 隐私政策与用户协议文本
- [ ] 应用图标与启动图（当前为 Flutter 默认图标）
- [ ] 商店元数据（截图、描述、分类）
- [ ] 未成年人保护模式（若上架国内商店）

## 5. 产物清单

| 产物 | 路径 |
|---|---|
| Web 构建 | `build/web/`（需 SPA rewrite） |
| Android APK | `build/app/outputs/flutter-apk/app-debug.apk` |
| 后端源码 | `backend/`（`node backend/server.mjs`） |
| 数据库迁移 | `backend/migrations/0001_init.sql` |
| 部署说明 | `backend/DEPLOY.md` |
