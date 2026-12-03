# Android TTS 实测记录（2026-12-03）

## 环境

| 项 | 值 |
|---|---|
| 设备 | AVD `novel_test`，Android 15（API 35），x86_64 |
| TTS 引擎 | `com.google.android.tts`（Google TTS，内置离线语音） |
| 语言 | `zh-CN`（日志 `cmn-CN` / `zh-CN-language`） |
| 应用 | debug APK，包名 `app.wwxst.novel` |

## 操作与结果

1. 书架 → 山海旧闻 → 继续阅读（第 10 章）。
2. 单击正文中央打开菜单 → 点顶栏耳机图标（听书）。
3. 观察：
   - 图标变为橙色停止按钮（`tts-playing.png`）；
   - 系统 TTS 引擎开始合成并朗读，日志逐段出现
     `Utterance ID has started/completed`（`tts-log.txt`）；
   - 朗读跟随生效：页面自动从 1/10 翻到 2/10。
4. 再次点图标 → 朗读停止，图标恢复耳机。

## 本轮修复

| # | 现象 | 根因 | 修复 |
|---|---|---|---|
| 1 | 从第 N 页点听书时朗读起点错乱 | `speakChapter(startBlock:)` 传入的是页码，而参数语义是正文块下标 | 新增 `_contentBlockOfPage()`，取当前页页首块的正文下标 |
| 2 | 语音合成失败时 UI 卡在"朗读中" | `flutter_tts` 的 `speak()` 不抛错，错误只通过 `setErrorHandler` 回调；未注册时 `Completer` 永不完成 | 注册 `setErrorHandler`，失败即停止并回调 `onError`，UI 显示「语音朗读失败：设备缺少可用语音包或引擎不可用」 |
| 3 | 阅读器 toast 通道未消费 | `ReaderController.toasts` 无人订阅，提示静默丢失 | `ReaderScreen` 订阅并显示 SnackBar |
| 4 | 添加笔记对话框可能在退场动画期间崩溃 | 控制器在 `showDialog` 返回后立即 dispose | 改为独立 StatefulWidget 持有控制器 |

## 复现命令

```bash
adb shell am start -n app.wwxst.novel/.MainActivity
# 书架 → 书 → 继续阅读 → 单击中央 → 顶栏耳机图标
adb logcat -d | grep -E "TTS     : Utterance ID"
```

## 未覆盖

- 真实音色主观评价、多引擎（讯飞/系统自带）兼容性未测；
- 后台播放与锁屏控制未实现（当前退出阅读器即停止）；
- 语速/音调调节 UI 未开放（控制器支持 `setSpeechRate`，设置页暂无入口）。
