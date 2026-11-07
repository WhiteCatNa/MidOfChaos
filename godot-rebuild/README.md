# 《潮间带 · 海风新章》Godot 可玩样板

Godot 重建的第一版可玩样板。场景、界面与输入由 Godot 负责，时间、潮汐、物品、交易、社交、任务及存档继续使用现有 C++ Core。`godot/` 旧原型没有被用来替换当前玩法。

## 本轮更新

按用户指定的《星露谷物语》视觉方向，改为鲜明的16-bit像素画面：草绿、麦黄、泥土棕和蓝色水面；新增原创建筑、树木、家具、村民与四方向行走帧；木框背包/HUD/工具栏及Fusion Pixel中文像素字体统一。原稿、提示规格和哈希见 `assets/art/farm-v4/README.md`；字体来源与许可证见 `assets/fonts/FusionPixel-README.md`。

修复点击行走逐路点停顿、近处点击不走、失焦残留移动、墙角穿越、失效路径顶墙；角色动画使用同尺寸脚底画布，镜头与角色共用像素圆整方法。合法旧档落在新增建筑底座中时，先在候选World内寻找最近安全点，再完整提交，物品元数据保持。

2026-11-07 接入由真实日历驱动的四季：春季嫩绿、夏季浓绿、秋季金黄、冬季覆雪；屋顶、树木、灌木与地表同步变化。新增外婆手账，包含信件、22篇不重复的手账正文、已认识乡邻的关系/生日/共同回忆、当前委托进展。村长使用原创像素形象与原有日程，开篇问候和下一段海星委托可正常接取、完成并保存。

## 本版可玩范围

- 主街、潮滩、外婆的小屋、渔具铺和阿珍的餐厅。
- 自然地表和道路、共享潮线、人物/建筑/家具前后遮挡、昼夜/雨天及四季环境。
- 新 HUD、24 槽背包、9 槽快捷栏、物品详情、对话/赠礼/交易、睡眠、暂停与存读档；灶台配方和告示板委托提供基本可操作入口。
- 老陈、阿珍、小林、阿强、阿婆和村长沿用 C++ 日程与关系；按实际场景显示并验证就近交互。阿婆是邻居，与留下小屋的外婆是不同角色。手账仅记录认识的人，已触发的心事件可重读。
- 其余地图、完整农牧/矿洞/后期界面、设置菜单、双人模式和窗口自动游玩仍待后续迁移；本版未把全部 C++ 玩法都接入 Godot。

## 直接游玩

本机交付应用：`~/Applications/潮间带·海风新章.app`，版本 `20261107.1`，面向 macOS 26 / Apple Silicon Mac，已在本机 macOS 26.5.2 验证。

| 操作 | 作用 |
| --- | --- |
| WASD / 方向键 | 移动 |
| 鼠标点地面 | 寻路走近；到达后按 E 互动 |
| E / 空格 | 与最近对象互动；对话中继续 |
| Tab | 背包开合；面板内方向键或点击选格，E 选为手持或与快捷栏交换 |
| J / 左下手账按钮 | 手账开合；1/2/3 切换栏目，左右键翻页，也可点击章节 |
| 1–9 | 选择快捷栏 |
| G | 对话中赠礼（依 C++ 喜好与每周次数规则） |
| Esc | 关闭当前面板／打开暂停 |
| 睡眠面板 1 / 2 | 睡到次日清晨／下一次退潮 |
| 交易面板 1 / 2 | 按当前服务类型出售；不满足地点或角色条件会拒绝 |
| 暂停面板 S / L | 保存／读取样板存档 |

新档从满潮清晨开始，可以先去左侧小屋床边，选择歇到退潮。醒后到潮滩翻石或挖沙，收好物品后当面找阿珍收购，或去家门西侧出货箱，睡到次日结账。

样板存档位于独立 `user://saves/sample-slot1.txt`，自定义用户目录为 `MidOfChaos-Godot-sample`。不自动覆盖旧版 `save/slot1.txt`。旧档位于尚未重建的场景时会拒绝导入并保留当前状态；本版没有提供旧档选择器，兼容测试通过独立副本验证。

## 构建与验证

已验证引擎为官方 Godot **4.7.2**；C++ 绑定固定为 `godot-4.5-stable` / `e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77`，使用 4.5 API 兼容基线。需要 Xcode Command Line Tools、CMake、Python 3、Git；验证脚本还需要 ripgrep（`rg`）。

```bash
GODOT_CPP_DIR=/path/to/godot-cpp bash godot-rebuild/tools/build_sample.sh
/path/to/Godot.app/Contents/MacOS/Godot --path godot-rebuild/project --editor --import --quit
/path/to/Godot.app/Contents/MacOS/Godot --path godot-rebuild/project
```

未指定 `GODOT_CPP_DIR` 时，构建脚本会将指定官方绑定版本克隆到忽略的 `.deps/godot-cpp`。本版构建脚本与扩展配置面向 macOS arm64，不宣称已支持其他平台。

运行真实扩展与输入回归：

```bash
GODOT_CPP_DIR=/path/to/godot-cpp \
GODOT_BIN=/path/to/Godot.app/Contents/MacOS/Godot \
MOC_RUN_UI=1 bash godot-rebuild/tools/verify_sample.sh
```

- `test_bridge.gd`：原生 World 与扩展初态对比，真实 move/tick 走通采集、对话赠礼、交易、出货、次日和存读档。
- `test_movement.gd`：真实输入/步进验证路点、近距离、不同帧率与速度、墙角、键盘中断、失焦、旧档站位和镜头逐帧相位。
- `test_art_contract.gd`：检查16帧固定画布与脚底线、独立行走姿态、原生图标尺寸、统一色板和硬透明边缘。
- `test_seasons_journal.gd`：正常行走完成前两段故事、送礼触发回忆、保存再读取；通过真实床铺连续睡眠跨过112天，核对四季、跨年、解锁与关系记录，图形模式导出实机截图。
- `test_compat.gd`：旧档选中槽兼容、损坏或缺失存档保当前状态、读档或新游戏清旧路线、面板同步停止动画。
- `test_ui_flow.gd`：真实 OpenGL 中派发键鼠事件，验证实际输入、模态暂停、移动与场景切换，导出多尺寸截图。测试用 `Engine.time_scale=3` 加速，未使用 teleport 或直接修改玩法状态。
- 旧项目 CTest 继续单独执行；不能以旧控制器测试代替 Godot 输入测试。

图形测试需要可用的前台桌面窗口，按顺序运行；运行时不要切到其他应用。失焦会按正式游戏逻辑停止输入与路线。鼠标通过实际 viewport 的 GUI → unhandled-input 链路派发，在新界面绘制完成后读取控件位置；不直接调用按钮信号或绕过正式交互。

打包本机应用（本样板使用现有编辑器运行时和 PCK，因此包体较大，最低macOS版本从实际原生二进制自动检测）：

```bash
python3 godot-rebuild/tools/pack_macos.py \
  --project godot-rebuild/project \
  --godot-app /path/to/Godot.app \
  --output "$HOME/Applications/潮间带·海风新章.app" \
  --name '潮间带·海风新章' --version 20261107.1
```

打包在临时副本中完成，保留现有输出备份，生成本机 ad-hoc 签名应用与 ZIP。已在交付路径验证签名及实际 OpenGL 启动；该包没有 Developer ID 公证，正式发布阶段再使用 release export template 和发布签名。

## 素材与视觉证据

当前主要画面使用新增的 `project/assets/art/farm-v4` 原创像素素材，均通过ChatGPT内置图像生成。保留原稿，运行时清理低alpha边缘、按审核边界裁切并缩为原生像素，映射共享色板；行走帧保留固定24×28画布和脚底线。物品沿用 `ui-v3` 原稿，并统一转为24px原生像素图标。旧 `coastal-v2` 素材作为未迁移地点的回退资源保留。

`shots/` 保存真实运行截图：原有界面/流程与晴雨昼夜图，以及新增四季、跨年春景和手账三个栏目的截图。包含主街、背包、采集后背包、家中、对话、交易、暂停及960×540/1920×1080背包。视觉检查与代码测试分别记录，详见 [验收记录](VALIDATION.md)；截图不能证明全部后期内容已经迁移。
