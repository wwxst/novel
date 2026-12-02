# 字体许可

## NotoSansSC-Regular.ttf / NotoSansSC-Regular.woff2

- 字体：Noto Sans SC（思源黑体 SC 的开源发行版）
- 许可：SIL Open Font License 1.1
- 来源：由本机安装的 `NotoSansSC-VF.ttf` 可变字体实例化（wght=400）后子集化生成
- 子集范围：GB2312 一级/二级汉字（6763 字）+ ASCII + 常用中英文标点
- 生成命令：`python -m fontTools.varLib.instancer NotoSansSC-VF.ttf wght=400`，再
  `python -m fontTools.subset ... --text-file=gb2312_chars.txt`
- 许可全文：https://openfontlicense.org/open-font-license-official-text/

本仓库只包含字体文件与许可说明，不包含第三方应用素材。
