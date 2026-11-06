# Fusion Pixel 12px 简体中文像素字体

- 字体文件：`FusionPixel-12px-Proportional-zh-Hans.otf`
- 内部字体名：`Fusion Pixel 12px Prop zh-Hans`（保持官方名称）
- 官方版本：`2026.10.25`
- 作者与项目：[TakWolf / fusion-pixel-font](https://github.com/TakWolf/fusion-pixel-font)
- 官方发布：[2026.10.25](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.10.25)
- 原始包：[12px proportional OTF.woff2](https://github.com/TakWolf/fusion-pixel-font/releases/download/2026.10.25/fusion-pixel-font-12px-proportional-otf.woff2-v2026.10.25.zip)

原始官方压缩包为 4,908,804 字节；只提取其中 `fusion-pixel-12px-proportional-zh_hans.otf.woff2`，用 FontTools 解压 WOFF2 容器为 OTF，未修改字形、名称、字符映射或度量。已逐字节比较解压前后的 `CFF `、`cmap`、`name`、`hmtx`、`hhea`、`OS/2` 表，全部一致。选择比例模式以保留自然的中西文混排间距。

## 来源校验

- 官方压缩包 SHA-256（与 GitHub Release asset digest 一致）：`0501b4f770887eef5fc5ac94401b3b7bb38253ffed3a549e2cb0be89a0a03fe3`
- 包内简体中文 WOFF2 SHA-256：`b67eb7aa592622e5bc1152b800d32404bb887a1e3a2e669b0c2a873d388590d6`
- 本目录 OTF SHA-256：`2de5afd9c8f85c2036565e7842a1a0be562bf5e7947eb4e5b93a3005fac88615`
- OTF 大小：5,125,076 字节；37,563 个 glyph；38,130 个 Unicode cmap 项。

## 使用建议

Godot 字体资源路径为 `res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf`。

12px 是原始像素格尺寸。推荐正文 24、紧凑说明 12、较大标题 36；每个字号的行高分别为 32、16、48。为保持像素边缘，关闭字体抗锯齿、hinting 与 subpixel positioning；使用最近邻采样。不必开启 MSDF。

18、20 等字号可以正常加载，但无法让原始 12px 字形保持整数倍像素。界面仍需按实际文字尺寸调整，不能直接将所有字号统一放大：

- 24px 的“1  批量售卖新鲜渔获”宽 228px；“2  批量售卖可交易物品”宽 252px，另需保留按钮左右内边距。
- 24px 的“方向键 / 点击选择    E 选为手持”宽 374px，超过当前背包 350px 的说明区；应缩短文案、换行或使用紧凑字号。
- 36px 的标题行高 48px，高于旧界面的 42px 标题区域；需要同步核对角色身份文字与分隔线的位置。
- 960×540 窗口对 1280×720 设计界面进行 0.75 倍缩放时，即使设计字号为 24，也会产生 1.5 倍的原始字形像素；需要保留实际窗口截图验收。

本次添加没有替换游戏现有默认字体，也没有修改 UI 字号和布局。

## 验证记录（2026-11-06）

从当前 Godot 项目、GDExtension bridge、C++ Core 共 26 个源码文件的字符串字面量提取中文、数字与非 ASCII 符号，并加测 ASCII 字母、数字及 UI 常用符号，共检查 1,259 个不同字符，其中 1,174 个汉字；FontTools cmap 缺字 0。覆盖包含“潮间村、蛤蜊、砗磲、海藻”和 `★`、`×` 等符号。

Godot 4.7.2 在真实 OpenGL 窗口通过 `FontFile.load_dynamic_font()` 加载 OTF，返回 `OK`；逐个 `has_char()` 再检查全部 1,259 字符，缺字 0；实际绘制了 12、18、20、24、36 五档中文与数字，目检无缺字方框，运行无 ERROR/WARNING。该记录证明当前文案覆盖；新增内容仍需重做字符覆盖检查。

## 许可证

字体采用 SIL Open Font License 1.1。以下文件均直接保留自同一官方发布包，随字体一起分发：

- `FusionPixel-LICENSE-OFL.txt`：Fusion Pixel 字体许可证。
- `FusionPixel-LICENSE-ArkPixel-OFL.txt`：上游 Ark Pixel 字体许可证。
- `FusionPixel-LICENSE-Cubic11-OFL.txt`：上游 Cubic 11 字体许可证。
- `FusionPixel-LICENSE-Galmuri-OFL.txt`：上游 Galmuri 字体许可证。

字体名称和版权信息保留在原始许可证及字体内部元数据中。
