# Android 书签/划线跳转实测（2026-12-03）

## 环境

AVD `novel_test`（API 35），数据源为自有服务端，书「山海旧闻」第 10 章。

## 步骤与结果

1. 阅读器长按某行 → 划线 → 生成划线（截图 `highlight-actionbar.png`、`highlight-line.png`）。
2. 阅读器顶栏书签图标 → toast「已添加书签」（截图 `bookmark-list.png` 之前）。
3. 退出阅读器 → 详情页右上书签图标 → 「书签与笔记」。
   - 书签页：第 10 章 + 摘要（截图 `bookmark-list.png`）。
   - 划线笔记页：划线文本 + 章节（截图 `annotations-list.png`）。
4. 点击划线 → 打开阅读器，定位到第 10 章、页 1/10，划线高亮可见（`annotations-jump.png`）。
5. 点击书签 → 同样定位到第 10 章页首（`bookmark-jump.png`）。

## 本轮修复

| # | 现象 | 根因 | 修复 |
|---|---|---|---|
| 1 | 从书签/划线进入阅读器会回到上次进度，而不是标注位置 | 阅读器只接受 `initialChapterId`，没有精确锚点 | `ReaderScreen`/`ReaderController` 新增 `initialAnchor`；加载时优先使用 |
| 2 | 划线锚点的段落下标会偏一位 | 划线存正文块下标，阅读器锚点是排版块下标（合成标题时 +1） | 新增 `initialAnchorIsContentIndex`，分页后用 `paginationBlockIndexOf` 换算 |
| 3 | 跨章跳转可能用别的章节的段落下标恢复 | `_loadChapter` 未校验锚点章节 | 仅当 `anchor.chapterId == content.chapterId` 时恢复，否则从章首开始 |

## 复现命令

```bash
adb shell am start -n app.wwxst.novel/.MainActivity
# 书架 → 书 → 继续阅读 → 长按行 → 划线；顶栏书签
# 返回详情 → 右上书签图标 → 点击条目
```

## 未覆盖

- 书签/划线在字号改变后的定位精度（依赖指纹回退，仅单测覆盖）；
- 跨章书签（不同章节各一条）未在设备上逐一验证。
