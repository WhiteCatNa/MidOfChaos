# 2026-12-14 潮间村街巷与生活 · 潮光 8.4.0 独立试玩

以 `8132359f4974f2a4900972a2e842ea550ff99060` 为基线，合入截至北京时间 06:55 的隔离快照。包含建筑与街道、人物、室内、地表、水道和堤岸，也包含同一快照里的经营、果树、海图与界面改动。后续的新手指引等协作增量留在开发目录。打包后只补测试接入、测试断言与说明。

## 逛镇路线与交互

- 全镇沿用 Coastal 地图和存档标识。渔获和农作留在西边。钟楼街连通公所、告示牌和标本屋，餐厅与影院靠近另一侧的路口。矿道附近有铁匠铺、木工棚和两条回到主路的巷子。四户住家的院落有实体边界，未开放室内。
- 17 名常住街坊和一位夏季画家有各自的行程。转弯减速、临近站定、提篮和避让共用脚下位置。柜台当值和前来买东西的人分开处理。渔具铺开档、餐厅外摆、晾晒和画架跟着时间或天气变化。
- 9 个房间的 10 处墙边空间放置圆窗、渔网、瓶架、工具和草料等。标本屋展柜读取已捐物件。公所铜钉和潮贸灯板显示相应进度。家里的猫可用 E 互动。
- 旧坐标被新墙覆盖时，优先回到同一座建筑正面，避开已有居民和另一位玩家。用 10 份旧布局测试存档检查载入、站位和原文件哈希，未读取玩家存档来做迁移试验。

## 本机验证

在 Apple M4 上使用 Godot 4.7.2、OpenGL 兼容渲染和 Release 原生扩展。游戏画面来自实包，测试用的存档、相册和资源导入均在隔离目录中。

| 覆盖面 | 本次实测 |
| --- | --- |
| CMake 和 CTest | 开启桌面应用目标，50 项通过，含布局恢复、行走、输入、自动经营、素材及字形 |
| 行走加测 | 343 组模拟日，61,501,644 次角色位置采样，无超限跳步、穿越阻挡或低于测试间距的重叠。14 组另测中，365,121 次移动后的脚点查询均命中相应人物 |
| 来客 | 1,728 个固定种子，共 7,582 位客人。经过门槛、停下看货和离店的计数一致，最多同时 7 位 |
| 游戏脚本 | 主组 68 项及标本屋与抛竿相关组 14 项通过。使用打包后的启动器。9 项测试需要原始图片、字体或源文件，使用隔离项目和同一包内扩展 |
| 路面与遮挡 | 47 条命名路径、156 段，4,989 处采样全部符合道路检查。观察 19,771 个人物位置，其中 13,323 次停留没有被屋顶遮没，路过时有 145 次在建筑背后。另取 15 组日期与天气检查院落 |
| 连续画面 | 船坞 435 帧，74 组静态素材没有意外移位，06:30 果摊开档一次。穿村 488 帧，11 株草木共 1,992 次锚点检查，无移位和丢失。353 次镜头移动没有半像素落点 |
| 寻人和赶海 | 海图找人 170 次，其中 113 次目标移动。潮笺找老陈覆盖 23 个起步时刻和 3 种刷新频率，成功对话从 25/69 提升至 69/69。两种窗口各 319 项流程检查，翻石后全部放回，生态值从 0.72 到 0.80 |
| 实景与相册 | 拍摄 59 个场景状态。固定镜头下 11:38 与 14:10 的水线相差约 29 个世界单位，浪尖也移动 29 个单位。1280×720 和 960×540 的留影、取消、文件保护均复测通过 |
| 本地包 | 独立配置启动、关闭确认、ZIP 解压、DMG 验证与只读挂载、深度严格签名检查均通过。原应用、ZIP、原配置和工作区原有扩展共 9 个文件的 SHA-256 保持一致 |

**回归时发现的边界**　长按 E 可以再收一次已满的树液，不能无限重复挂空碗。旧的重复动作名单测试与实际按键测试已一起更新核对。静态素材检查同时验证摊位开档时间、棚顶像素和矩形。960×540 留影初测在引导消隐和保存时有一次失败，此后同尺寸独立复测三次各 24 项通过，另在两种尺寸下模拟失焦和恢复各 27 项通过。初测原因未能确定。自动检查只覆盖上述路线和条件，画面观感以试玩为准。

## 复测街道和村民

在独立的源码副本根目录运行。完整原生测试需要 CMake、Python 和 Pillow，桌面目标还需要 raylib。无需窗口的单项测试可在配置时设置 `-DINTERTIDAL_BUILD_APP=OFF`。

```sh
cmake -S . -B build-village -DCMAKE_BUILD_TYPE=Release
cmake --build build-village --target test_village_walks --parallel 4
ctest --test-dir build-village -R '^village_walks$' --output-on-failure
MOC_FULL_WALK=1 ctest --test-dir build-village -R '^village_walks$' --verbose
```

先按 [构建说明](README.md#构建与验证) 导入资源并编译原生扩展。设置 `GODOT_BIN` 为本机 Godot 可执行文件。以下图形回归将连续帧保存在独立临时目录。

```sh
set -eu
project="$PWD/godot-rebuild/project"
tests="$PWD/godot-rebuild/tests"
for name in village_streets village_life village_dress village_touch shop_visits tide_chen room_bays talk_marks
do
  "$GODOT_BIN" --headless --path "$project" --script "$tests/test_$name.gd"
done
capture="$(mktemp -d)"
export MOC_GALLERY_VIEWPORT=1280x720
MOC_CAPTURE_DIR="$capture/dock" MOC_WALK_FRAMES=435 "$GODOT_BIN" --path "$project" --script "$tests/test_village_life.gd"
MOC_CAPTURE_DIR="$capture/walk" MOC_PROMENADE=1 "$GODOT_BIN" --path "$project" --script "$tests/test_promenade.gd"
```

---

# 2026-12-13 20 代理持续深度优化、全链路缺陷清零与云端实图全绿验收（v8.2.0）

- **基线与变更范围（`6c40adc..fb697dc` + 本文档）**:
  - 承接 `v8.1.0`（`6c40adc`），组织 20 个并行代理（6 路全栈只读审计猎手 + 10 路无重叠工程师 + 2 路隔离 Google Colab QA + 1 名独立只读监督者 + 1 名进度监控）完成两轮闭环优化（Wave 1 全量修复 59+ 实证缺陷，Wave 2 针对云端测试与实图复查做 6 项定点收口），全部编译、CTest、`libtide_game.so` 构建、Godot 4.7.2 无头矩阵与 Xvfb+Mesa OpenGL 4.5 实图验收均在隔离 Google Colab CPU 环境（`moc-opt30`）执行完毕并已停机释放（零本地编译/重渲染，零远端推送）。
  - **C++ 核心、仿真与逻辑修复（`5a7c075`, `7036a05`, `e8c1e98`, `caf2360`, `f53f0df`, `31e1548`）**:
    - `Geometry`/`Sim`/`Path`/`Types`/`LayoutMigration`: 修复 `GeometryMapLegacyPoint()` 码头锚点把冬夜市潜水员 `{100,200}` 拖入深海；`ShopKeepsItem()` 保护 34 件农肥/洒水器/沙虫/备装/晶球与五彩碎片；保留 `RaisedWalkSurface::closesInTyphoon`；`GeometryCanTraverse()` O(1) 快路径覆盖干滩；潮汐采样/极值/低潮预报升至 2 分钟步长；修复 `FindPath()` 障碍目标绕背墙与回退选点；消除浮点转整型与有符号整型溢出 UB。
    - `Content`/`Auto`/`Game`/`Render`: 将 4 名偏离工位的 Coastal NPC 锚定回工位并把 `Zhou` 家移至 `{218,266}` 避开取汁器；消除冬荒滩/冬河/夏荒滩钓鱼死区；打通 `Roe→Caviar`、`Ancient/Star→AgedWine` 加工链并修正蛋黄酱售价 `24->40g`；修复 `Auto` 重复原料烹饪、`DonateAll` 抖动、入矿前钓鱼耗体过早与满包采集果树/鱼塘卡死；修复 `Game.cpp` 送礼周上限提示、`SpeedGro` 说明与面板重叠；修正已婚画师四季可见性与消除渲染冗余 `hypot` 调用。
    - `World`: 修复乘船 `d2==0` 遮挡深水蟹笼/延绳并保留 `dockWater` 下船优先；接线采集 10 级 B2「全砗磲」铱星品质；新增 `TakeSelectedItem()` 使快捷栏消耗选中槽位而非误毁 0 槽铱星堆；阻断 `ChestKit` 生成室内幽灵箱并补齐 `StacksWith` 合并；补全送礼/影院触发心事事件与技能/禽舍成就检查；修复 `HookQuality` 覆盖倒钩难度；清理过期雨泡、商店重复访客并加入 `Query`/`CanTraverse` 热路径缓存。
  - **GDExtension 桥接加固（`53da025`）**:
    - 修复标本屋 `thread_local` 指针复用导致的过期计数缓存、低潮海钓预抛竿水线判定、`AutoCollectKit` 误报 `ok=false`、烹饪/制作重料校验与图标、`geode_data()` 缺 `money`/实时矿石冶炼原因（移除错误「煤炭」兜底）、`hall_close()` 漏清序号、荒滩 `QiBoard` 缺分支、`equip_slot`/`eat_slot` 回滚与 Buff 刷新、重复 Toast 丢失、浮点转整型 UB 及 60Hz 快照热点；维持 `477/477` `SnapshotKeys` 与 `0` 裸字典键。
  - **像素美术、世界渲染、UI、海图、主循环与音频升级（`83be615..2211bc1`, `4c3d681`）**:
    - `Art`/`ArtPolish`: 经由本地 Codex CLI 生成 **6 张新增 40 色室内/矿洞像素资产**（`smith_forge_hearth`, `smith_quench_barrel`, `home_seaside_painting`, `home_spice_rack`, `saloon_bottle_shelf`, `mine_elevator_sealed`）并精修 12 张既有 `v8-polish/` 像素图（修复系船柱 9px 缝隙、矿洞火把加焰、20×20 精准天气图标、五瓣春季纹章），达成 `38/38` 玩法/UI 像素图 100% 40 色二值透明零封孔（共 39 张含 `title_harbor_bg.png`，零改动冻结图）。
    - `WorldView`: 修复世界空间飘字（如 `+1 时鲜果`）在 1× 缩放下糊成 5–7px 色块的问题（改用 `_PopupOverlayCanvas` `z=25` 原生 12px 逆缩放绘制）；修复水波/焦散 Z 序压过栈桥船坞与午夜强焦散；消除 22 处非整数 `target_h` 撕裂；接线全部 6 张室内新图并修复果树压玩家、小屋炉灶/工作台与酒馆货架碰撞。
    - `SampleUI`/`CoastalMapView`/`Main`/`AudioDirector`: 全面加固 `_place()` 与对话/交易/铁匠/手账/技能/悬赏/睡眠/畜牧/公所/潮贸/晨间结算 10+ 弹窗防溢出与焦点闭环（Wave 2 收紧空闲社交区空白并留出畜牧弹窗 `Esc 返回` 18px 间距）；海图支持点击/悬停全部次级可收果树、新增 12 节庆标注与 Ring-4 避让（`36` 枚胶囊 `0` 重叠）；主循环修复顿帧 42% 灰雾闪屏、矿洞换层幽灵战斗爆炸、高大精灵点选与追踪；音频均衡 19 个资产 RMS 响度（峰值 `≤ -1.15 dBFS`）、实现无变调切歌、组合音高严格单调递增与读档清零残留闪避。
  - **新增自动化与实图测试（`62211d1`, `c3cee7f`, `6c25824`, `fb697dc`）**:
    - 新增 `tests/test_opt30_wave1.cpp`（156 项 C++ 回归断言）与 `godot-rebuild/tests/test_opt30_modals_e2e.gd`（14 张 OpenGL 4.5 云端实图、102 项几何与渲染断言），并对齐 `test_social_dialog_ui.gd` 的 `Content.cpp` 文本摘要校验与滚动列表礼物按钮定位。
- **Google Colab 终版全量验收结果（`fb697dc`，VM `moc-opt30` 已停机清理）**:
  - **C++ CTest 全套**: **`48/48 PASS`（`15.87s`）** — 含 `sim` PASS、`auto`（5 日 `mines=8` + 80/80 季）、`auto20`（`day=2240, perfection=100.00, achievements=47, legend=31`）、`opt30_wave1`（`156/156`）、`assets`/`art`/`glyphs` PASS；`src/` 与 `bridge/` 编译 **`0` 警告**；Linux `libtide_game.so`（`3.1M`，`-Wl,-Bsymbolic -Wl,--exclude-libs,ALL`）重建通过。
  - **Godot 4.7.2 语法、实图 E2E 与无头矩阵**:
    - `--check-only`：**`10/10 PASS`**（全部 8 份项目脚本 + 新增/更新 E2E 与社交测试）。
    - **Xvfb + Mesa OpenGL 4.5 实图 E2E（`3/3` 套件、`248/248` 项检查、`31/31` 张有效 PNG，`0` 错误/`0` 泄漏、`oob=0, clipped=0, btn_overlaps=0, notice_overlap=0`）**: `test_round4_ui_and_save_safety.gd`（`84/84`，11 张 PNG 含 SHA-256 存档保护与独立 `960×540`）、`test_round5_orchard_closure.gd`（`62/62`，6 张 PNG 含首日果树引导与反重复领取）、`test_opt30_modals_e2e.gd`（`102/102`，14 张 PNG 覆盖 NPC 对话/商店/铁匠晶球/手账 3 页/技能/悬赏/睡眠/畜牧/抛竿/清晰飘字/黄昏夜景着色器及独立 `960×540` 与 `1920×1080` 视口），全部关键实图已人工逐帧复核通过。
    - **无头回归矩阵**：**`37/37` 当前契约套件全绿**（含 `unified_cross_system`、`social_dialog_ui` `233/233`、`farming` `2383/2383`、`v72_features` `178/178`、`round1/2/3_adversarial`、`audio_main`、`progress_safety`、`husbandry_gameplay` 等；7 项基线 `6c40adc` 已存在的历史旧契约/旧图集校验脚本行为完全未退化）。
- **独立监督者终审与平台差异**:
  - 独立只读监督者核验冻结契约（`FarmTile`、`CHAOjian 12`、`Rng::U64()`、`HeartEventText..IntroLetter`、`477/477 SnapshotKeys`、`210` 冻结 PNG、`gen_glyphs.py --check`）与全部云端证据后签发 `[FINAL_OPT30_APPROVED]`。
  - 平台差异说明：上述编译、CTest、`37/37` 无头套件与 `31/31` OpenGL 4.5 实图均在 Colab Linux（`libtide_game.so` + Mesa `llvmpipe`）验证；本机 macOS ARM64 `libtide_game.dylib`、Metal 驱动渲染、非 Dummy 音频外放与 `.app` 签名打包尚未在本地重编验收。

# 2026-12-13 五轮监督式递归自我迭代、云端实图验收与开局果树闭环（v8.1.0）

- **基线与变更范围（`7869fc1..67bbf2c` + 本文档）**:
  - 围绕 `src/*`、`godot-rebuild/bridge/*`、`godot-rebuild/project/*`、`v8-polish/*.png` 与对抗/实图 E2E 测试完成 5 轮递归迭代（Round 1–5），全流程由独立只读监督者审查评分，全部编译、全量回归与 Xvfb+Mesa OpenGL 4.5 实图渲染均在隔离 Google Colab CPU 环境（`moc-iter`）执行完毕并已释放云端 VM（零本地编译/重渲染干扰，未执行远端推送）。
  - **Round 1–3 核心、美术、UI、手感与对抗测试（`8388f9f..3b7c9a9`）**:
    - `Core/Bridge` (`8388f9f`, `9a577c0`, `401bade`): NaN/Inf/溢出/坏档边界与 `ValidSavedWorld` 全面加固、满包制作/烹饪原子回滚、`TakeItem` 与户外降雨/温室干燥一致性、日切换与昏迷/救援不变量；桥接预缓存 `475` 项 `SnapshotKeys` 与 `EnumStrings` 16 个辅助方法（`0` 裸 C 字符串字典键，`src/` 与 `bridge/` 在 `-Wall -Wextra` 下均 `0` 警告）。
    - `World/Art/Shaders` (`83d70a9`, `b21781a`, `dd7e69e`): 通过 Codex CLI 新增 16 张 40 色 `manifest.json` 像素道具并统一既有 16 张玩法/UI 像素图，达成 `32/32` 玩法/UI `v8-polish/*.png` 逐像素 100% 40 色二值透明（共 33 张含 `title_harbor_bg.png`，零改动既有冻结图）；`ArtPolish.gd` 升级真 LRU 淘汰；`WorldView.gd` 消除每帧 `.duplicate()`、提升 20 处热循环数组为 `const`；`AtmosphereLayer` 零分配辉光流与 `weather_code` 对齐。
    - `UI/Map/Flow/Audio` (`c75f418`, `804ed58`, `e52b35b`, `9023a1d`, `2f6194a`, `ff80703`): `CoastalMapView` 非退化带状多边形剖分与零分配悬停 ETA/风险提示；`SampleUI` 消除变量遮蔽、全量补齐 8 个项目脚本 `for`/返回值/字典显式类型（`0` 无类型循环/`0` `bool()`）与 `_exit_tree()`；`Main` 与 `AudioDirector` 补齐里程碑音乐闪避、分房间声学、镜头前瞻/微振与输入缓冲。
    - 对抗测试（`80b104b`, `9b172d7`, `3b7c9a9`）: 新增 `tests/test_round{1,2,3}_adversarial.cpp` 与 `godot-rebuild/tests/test_round{1,2,3}_adversarial.gd`，在 Colab 达成 **CTest `47/47 PASS`（`16.20s`）** 与 **Godot 4.7.2 无头 `34/34 PASS`**（`0` 错误/`0` 警告/`0` 泄漏）。
  - **Round 4 四处实图 UI 遮挡修复与存档覆盖保护回归（`7c782d7`, `a242fb2`）**:
    - 修复 `SampleUI.gd` 右侧「今日目标」初进/重载纵向拉长（~320px -> `52px`/`71px`）、弹窗开启时 `_notice` 置顶 28px 独立栏避免压下边框、启动卡片 25 字单行文案与 `Label` 预置宽度消除 `977px` 膨胀（维持 `MOUSE_FILTER_IGNORE` 无点击拦截/穿透）；修复 `CoastalMapView.gd` 三环胶囊防重叠排布（`29/30` 枚胶囊 `0` 重叠）；在 `godot-rebuild/tools/build_sample.sh` 为 Linux `.so` 增加 `-Wl,-Bsymbolic -Wl,--exclude-libs,ALL` 隔离静态 `libstdc++`。
    - 新增 `godot-rebuild/tests/test_round4_ui_and_save_safety.gd`，在 Colab Xvfb + Mesa OpenGL 4.5 实图验收 **`84/84 PASS`**（11 张 PNG 肉眼复查 `oob=0, clipped=0`，含关闭 `canvas_items` 缩放的独立逻辑视口 `960×540` 与逐字节 SHA-256 存档不被覆盖回归：`new_game` -> 首次 `save` 弹确认 -> `cancel` -> 旧档完整读回 -> `confirm_overwrite` 后写入隔离测试档）+ `19/19` 受影响无头套件全绿。
  - **Round 5 新手首日果树目标引导与海图可导航闭环（`ccfbec3`, `67bbf2c`）**:
    - 基于实时 `state["fruit_trees"]`、`player` 与 `places`（零硬编码坐标、零新增常驻面板、零玩法平衡改动），在 `SampleUI.gd` 补充动态地标相对方向与可收处数（单次采收果实或树液即时同步 `5 -> 4`），并在 `CoastalMapView.gd` 增加动态可收果树点位与 1 枚参与防重叠排布的可导航胶囊（`可收果树`，`30` 枚胶囊 `0` 重叠，采空后自动切向下一棵成熟树）。
    - 新增 `godot-rebuild/tests/test_round5_orchard_closure.gd`，在 Colab Xvfb + Mesa OpenGL 4.5 实图验收 **`62/62 PASS`**（6 张 PNG：新游戏见明确目标 -> 海图 `可收果树` 公开寻路正常步行到达 `walked=29.73px` -> `E` 采收一次背包 `+1` 且计数即时 `5 -> 4` -> 保存重载后不重复领取且目标动态切至下一棵树），同时复测 Round 4 `84/84 PASS` 与 `11/11` 受影响无头套件全绿，`0` 错误/`0` 泄漏。
- **独立监督者终审与平台差异**:
  - 监督者经 5 轮递归迭代终审通过（`R1=9.8 / R2=9.6 / R3=9.7 / R4=9.8 / R5=9.6`，`0` 个 P0/P1/P2 遗留缺陷）。
  - 平台差异说明：上述编译、回归与 OpenGL 4.5 实图均在 Colab Linux（`libtide_game.so` + Mesa `llvmpipe`）验证；本机 macOS ARM64 `libtide_game.dylib`、Metal 实机渲染、外放音频与 `.app` 签名打包仍待后续授权后在 macOS 单独重编验收。

# 2026-12-12 全链路性能优化、画质全面升级与 Google Colab 云端无头验收（v8.0.0）

- **基线与变更范围（`62c76e2..7c05fdf` + 本文档）**:
  - 完整承接 Track 5B / v7.2.0 改动（`62c76e2`）并合入 12 路核心/引擎/工具/测试优化（`7c90899..6ca6e52`）及 5 路画面升级与 Codex CLI 像素美术资产（`6d8a8ac..7c05fdf`），全部测试在隔离 Google Colab 云端环境执行完毕并已释放云端 VM（零本地办公干扰）。
  - **C++ 核心、寻路、桥接与构建提速 (`src/*`, `godot-rebuild/bridge/*`, `CMakeLists.txt`, `Makefile`, `godot-rebuild/tools/*`)**:
    - `Sim`/`Geometry`/`Path` (`7c90899`): 相量步进器取代 `ComputeNextPair`/`NextExtremum` 每扫描 1,116 次 `sin` 调用、去漂移 `thread_local` 潮汐缓存、补齐 24h 全天候大潮预报、预编译 `CompiledGeometry` AABB/二分地标索引、`Path.cpp` 升级为八方向 A* + 直线快路径；
    - `Types`/`Content`/`Catalog`/`Play`/`LayoutMigration` (`296c85f`, `631ca04`): `LegendIndex` 越界修复与 O(1) 作物/地标查表、事务化 `MigrateWorldLayout` + 环扩寻位、去死代码与线程安全静态表；
    - `World`/`WorldPlay`/`Auto`/`Game`/`Render` (`92b3d9c`, `f134e09`, `1af3596`): `FarmPlantingCrop` 24 槽单遍扫描与全季作物修复、O(1) `queryFarmGrid`、每格独立收获品质盐值、事务化武器升级同步与梯度平衡、NPC 坐标缓存与零分配 `VisitAnimalPresences`、单缓冲 `LoadInPlace`、消除 `CommitFishCatch` 整世界深拷贝、O(1) `PlayPlace` 缓存、修复 `Auto` 外岛/台风/温室停滞与 `Render::Init` 无头音频泄漏；
    - `Bridge` 与 Linux/Colab 移植 (`6a0f1c2`, `8be077b`, `6ca6e52`): 新增 `tide_game.gdextension` Linux `.so` 条目与跨平台 `build_sample.sh`/`verify_sample.sh`/`colab_verify.py`，提取 `intertidal_sim` 静态库（编译步骤 `464 -> 100`），缓存 `last_bin_settlement`/`ShoreJog`/枚举与键名并优化 `path_to()`；
    - 漂移测试对齐与覆盖扩展 (`c1f443b`): 修复 `test_save11.gd` 与 5 项同类脚本至 `CHAOjian 12`/`future13`，对齐 `test_seasons_journal.gd`、`test_movement.gd`、`test_husbandry_gameplay.gd`、`test_husbandry_art.gd`，扩展 `test_v72_features.gd`（`91 -> 178` 断言）与 `tests/test_stress.cpp`。
  - **客户端性能与 5 路画面质感全面升级 (`godot-rebuild/project/*`, `shaders/*`, `assets/art/coastal-unified-v1/v8-polish/*`)**:
    - 性能与交互 (`2e51d9c`, `046e7c7`, `cfe65d2`, `c4de900`): 消除垂钓 60Hz 磁盘 stat 与每帧字典/数组分配风暴、FIFO Toast 队列防覆盖、AudioDirector 空闲声道优先、消除 `Art.gd` 每帧 150+ VFS 探针与百兆单图常驻内存、分离 `WorldView` 动静排除区止住缓存抖动、`SampleUI` 槽位与详情控件池化并修复 Track 5B 空提示幽灵框、`CoastalMapView` 3 层脏标记缓存与可点击铭牌；
    - 画面与美术 (`6d8a8ac..7c05fdf`): 经由本地 Codex CLI 生成 17 张暖石灰 40 色像素资产（`v8-polish/*.png`，含标题页海港背景、荒滩/洞穴/火山/外岛/港口/矿洞地标道具及四季/天气徽章，零改动既有冻结图）并新增 `ArtPolish.gd`；新增 `AtmosphereLayer.gd` 与 3 个 canvas_item 着色器（`water_shimmer`/`caustics_overlay`/`vignette_grade`）实现 `BLEND_MODE_ADD` 真实夜景/火把/炉火/萤火辉光与水波焦散；升级 `WorldView` 多层岸浪碎光/烟囱炊烟/风吹草叶/晨露/室内浮尘与窗外雨雪、`SampleUI` 手绘羊皮纸木框与缓动血体条、`CoastalMapView` 航海图等深线/动态虚线航路预览/迷你潮汐曲线及 `Main` 非阻塞切场淡幕与微振手感。
- **Google Colab 远端全量无头验收结果（Ubuntu 24.04 2-vCPU，零本地编译/测试干扰，VM 已释放）**:
  - **C++ CTest 全套（`intertidal_sim` + Ninja + ccache）**: **`44/44 passed`**（总耗时由 `49.18s` 降至 **`16.88s`** 提速 `2.9×`，其中 `auto` 由 `48.29s` 降至 **`3.89s`** 提速 `12.4×`；含新增注册 `bait_craft` 及视觉后复测 `assets`/`art`/`glyphs` `3/3 passed`）。
  - **Linux GDExtension (`libtide_game.so`) + 视觉专项冒烟**: 17 张 `ArtPolish` 像素图原尺寸/缩放加载 + 3 个 `.gdshader` + `AtmosphereLayer` 均通过（`41/41 passed`，零泄漏）。
  - **Godot 4.7.2 `--headless --audio-driver Dummy` 全部 27 项套件（30 进程，零 `SCRIPT ERROR`、零 `ERROR:`、零 `ObjectDB` 泄漏）**:
    - 18 项常驻套件全绿：`test_sale_layout_hotfix` (`75/0`)、`test_museum_status_layout` (`27/0`)、`test_unified_ui` (`19/0`)、`test_art_contract` (`1061/0`)、`test_village` (`6/0`)、`test_chicken_motion_reader` (`62/0`)、`test_farm_layout_and_skills` (`33/0`, `ground_ms=8.7`)、`test_audio_ui` (`69/0`)、`test_audio_main` (`98/0`)、`test_fishing_audio` (`30/0`)、`test_fishing_ui` (`204/0`)、`test_fishing_precast_ui` (`117/0`)、`test_progress_safety` (`suite` `92/0` + 3 独立进程 `16/0`/`14/0`/`8/0`)、`test_husbandry_ui` (`67/0`)、`test_lost_books_ui` (`60/0`)、`test_mining` (`738/0`)、`test_mine_ui` (`46/0`)、`test_farming` (`2383/0`, 28 作物完整跑通)。
    - 9 项 Track 5B / v7.2 / 桥接 / 兼容与对齐套件全绿：`test_track5b_audit_fixes` (`82/0`)、`test_v72_features` (`178/0`, `42.28s`)、`test_fishing_bridge` (`58/0`)、`test_save11` (`174/0`)、`test_compat` (`3045/0`)、`test_seasons_journal` (`507/0`)、`test_movement` (`1819/0`)、`test_husbandry_gameplay` (`267/0`)、`test_husbandry_art` (`635/0`)。
- **本地交付提示**: 因本次要求不干扰本地办公且全部测试在 Google Colab 完成，本地 macOS `godot-rebuild/project/bin/libtide_game.dylib` 与 `~/Applications/潮间带·海风新章.app` 尚未在本地 Mac 重编译打包，待空闲时执行 `build_sample.sh` + `pack_macos.py` 即可同步至 `v8.0.0`。

# 2026-12-12 Track 5B 深度审计修复与 v7.2.0 玩法回归、构建与门禁补全（未提交工作区验收）

- **基线与原生库**: `main @ 827215c` + 未提交 Track 5B / v7.2.0 改动，工程原生扩展库 [libtide_game.dylib](project/bin/libtide_game.dylib)（`LC_UUID=C0E839BE-5A8E-3398-AA49-ECDA645EA137`）。
- **构建脚本与门禁补全 ([Makefile](../Makefile), [verify_sample.sh](tools/verify_sample.sh))**:
  - 修复 [Makefile](../Makefile#L14-L16) `SIM_SRC` 缺失 `src/Geometry.cpp` 与 `src/LayoutMigration.cpp` 的链接问题，补齐后与 [CMakeLists.txt](../CMakeLists.txt#L53-L64) 10 个核心 `.cpp` 完全一致；以 `Makefile` 编译参数隔离链接 `tests/test_regressions.cpp` 至 `/tmp/moc-wave2-ctest/make_link_test_regressions` 零警告通过（`test_regressions: all checks passed`）。
  - 在 [verify_sample.sh](tools/verify_sample.sh#L254-L281) 追加无头执行 `test_track5b_audit_fixes.gd`（隔离输出至 `MOC_TRACK5B_DIR="$moc_output/track5b"`）与 `test_v72_features.gd`，并在日志错误关键字正则中补入 `TRACK5B_FAIL|V72_FEATURES_FAIL`，`bash -n` 语法校验通过。
- **C++ 核心与 Python 契约全量 CTest 隔离回归（产物全部隔离在 `/tmp`，零仓库构建污染）**:
  - **隔离核心套件**（`cmake -S . -B /tmp/moc-wave2-ctest -DINTERTIDAL_BUILD_APP=OFF -DCMAKE_BUILD_TYPE=Release -DPython3_EXECUTABLE=/usr/local/bin/python3 && cmake --build /tmp/moc-wave2-ctest -j4 && ctest --test-dir /tmp/moc-wave2-ctest --output-on-failure -j4`）：`43/43 passed`（`13.99 sec`，覆盖 `tests/test_regressions.cpp` Track 5B/v7.2.0 新增断言、`assets`、`art`、`glyphs` 与 `auto` 100% 完美度回归；注：显式指定带 Pillow 的 Python 3.13.3 解释器以避开无 `PIL` 的 Homebrew Python 3.15）。
  - **补验第 44 项桌面输入回归**（`-DINTERTIDAL_BUILD_APP=ON`，隔离在 `/tmp/moc-wave2-ctest-app`）：`game_input` `1/1 passed`（`0.59 sec`）；合计全量 CTest `44/44 passed`。
- **Godot 严格无头模式（`--headless --audio-driver Dummy`，输出隔离至 `/tmp/moc-wave2-godot`）实测结果**:
  - **18 项常驻套件（`18/18` 全绿、零 `SCRIPT ERROR`、零 `ERROR:`、零泄漏，共 `5199/5199` 断言 + `38/38` 多进程阶段断言）**：
    - `test_sale_layout_hotfix.gd`（`75/75`, `1.12s`）、`test_museum_status_layout.gd`（`27/27`, `0.53s`）、`test_unified_ui.gd`（`19/19`, `0.43s`）、`test_art_contract.gd`（`1061/1061`, `3.71s`）、`coastal_village_art/test_village.gd`（`6/6`, `0.24s`）、`test_chicken_motion_reader.gd`（`62/62`, `0.24s`）、`test_farm_layout_and_skills.gd`（`33/33`, `4.91s`）、`test_audio_ui.gd`（`69/69`, `0.43s`）、`test_audio_main.gd`（`97/97`, `21.80s`）、`test_fishing_audio.gd`（`30/30`, `0.85s`）、`test_fishing_ui.gd`（`204/204`, `0.73s`）、`test_fishing_precast_ui.gd`（`117/117`, `0.54s`，显式传入 `MOC_PRECAST_FONT=godot-rebuild/project/assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf`）、`test_progress_safety.gd`（`suite` `92/92`, `21.70s`；独立多进程 `save_process` `16/16` / `1.90s`、`reopen_process` `14/14` / `5.50s`、`startup_close_process` `8/8` / `4.34s`）、`test_husbandry_ui.gd`（`67/67`, `0.45s`）、`test_lost_books_ui.gd`（`60/60`, `0.92s`）、`test_mining.gd`（`739/739`, `1.59s`）、`test_mine_ui.gd`（`46/46`, `1.81s`）、`test_farming.gd`（`2397/2397`, `17.60s`，全跑完 28 作物无截断）。
  - **Track 5B / v7.2.0 / 桥接与兼容专项（全绿零泄漏）**：
    - `test_track5b_audit_fixes.gd`（`82/82`, `5.65s`）、`test_v72_features.gd`（`91/91`, `25.06s`）、`test_fishing_bridge.gd`（`58/58`, `0.25s`）、`test_compat.gd`（`3045/3045`, `5.81s`）。
  - **实测发现的既有旧测试漂移与待办（如实记录）**：
    - `test_save11.gd`（全隔离目录实测）：`163/173` 通过、`10` 项失败（零 `SCRIPT ERROR`、零源码目录 `.bak` 污染）；全部 10 项失败均为 [test_save11.gd](tests/test_save11.gd#L85) 仍写死旧版本头 `"CHAOjian 11\n"`（`experimental writer is11`），而 C++ Core [World.cpp](../src/World.cpp#L4637) 与 [test_save11.cpp](../tests/test_save11.cpp#L6) 已升级为 `"CHAOjian 12\n"`，需后续将 `test_save11.gd:85,92` 同步至 `CHAOjian 12` / `future13`。
    - `verify_sample.sh` 中另有 4 项旧脚本（`test_movement.gd`、`test_seasons_journal.gd`、`test_husbandry_gameplay.gd`、`test_husbandry_art.gd`）因历史布局 v2 坐标与 v7.1.0 畜牧未收产物规则变更存在既有失败，待后续专项对齐。
    - `~/Applications/潮间带·海风新章.app` 仍停留在 v7.1.0（`CFBundleVersion=20261205.710`，`LC_UUID=3EDB264B-190B-39CF-9908-139C1ACB362F`），待用户确认提交与潮汐预报可见性契约后重打包。

# 2026-12-05 游戏逻辑与现实常识逻辑全面审查与完善（#1–#38 + 部分 B 兼容项，v7.1.0）

- **v7.1.0（本轮多提交：`51d58b0` / `752fd72` / `ba019a2` / `cacea53` + 验证文档收尾）· 系统解决《潮间带》物理、潮汐、生态、经济、社交、桥接与视听表现违和问题**:
  - **C++ 核心与桥接 (`src/*`, `godot-rebuild/bridge/*`, `tests/test_regressions.cpp`)**:
    - `#1`–`#7` **物理 / 潮汐 / 睡眠与救援**: 涨潮落水与台风滞留海堤以北自动救援冲回岸边并递增 `rescueCount`、禁止小船在旱地通行、深水蟹笼/延绳放行乘船访问并支援诱饵、同日小睡 (`TrySleep(1)`) 改局部恢复、透支/低体累及 `fatigue` 与生食果蔬回体回血、漂流/气泡/挖沙实时水线及 `ForecastLows` 跨日进位修复。
    - `#8`–`#14` **农耕与畜牧**: 修复 `AdvanceDay()` 跨日序（保存前夜降雨 `wasRain`、按投箱当日结算 `SettleBin` 免 `-3g` 误罚、先结昨日作物再刷次日潮灌）、补齐姜岛农田 (`islandFarm`) 潮灌与降雨、播种/收获保留原有湿润、阻塞晚熟阶段施肥与 `SpeedGro` 免费品质加成（同步调整 [test_regressions.cpp](../tests/test_regressions.cpp#L1685-L1705) 前置阶段断言）、修正 `TickAnimalsDaily` 昨日放牧饱食判定及未收产物保留与猪非冬晴天放牧产松露、同步鸡舍/牲口棚容量 (`8`) 与单蛋孵化限制及套件安装，并排除冬蜂与 `FlowerClam` 花蜜。
    - `#15`–`#25` **经济 / 配方 / 渔业与矿洞**: 补齐 `Cloth` / `Mayo` / `Cheese` / 高阶农肥套件获取路径、`QuarryRock` 与 `WalnutBush` 体力与频次约束、防误卖已装备物品与孤品 (`GoldenClockKit` / `GalaxyBlade` / `JojaCard`)、消除小桶/罐头/晶锭/菜肴与鱼饵价格倒挂并细分蔬菜汁/浆果酱/陈酿葡萄酒、矿洞入口重置层数与保护 `%10` 里程碑层/一次性 `HolyBlade`、满包前校验防吞掉落、收紧白嫖茶套利与 1 海草 5 倍定价并使 `CropStar`/`StarFruit` 可食用、改进鱼钩渐变与水区生态以及火山强度/锻造梯级/矿球同日随机度。
    - `#26`–`#31` **社交 / 节庆 / 存档与 Bridge DTO**: `TakeAnyGift` 排除贵重/唯一物品并优先手持、移除春 13 清晨重复赠送草帽、激活 `Flag::HasElevator` 与 Joja 免重复收费、婚约未办婚礼不同居与已婚画师四季在镇、读档回填 `forecast.luck` 与对齐 `RefreshCombatHp` 分支 2、台风禁远礁船与影院心数上限收口；导出 `pop_toasts()`、`knockout_count`/`rescue_count` 与手账 `can_marry`。
    - 兼容微调：修正城镇 NPC 错位/重叠坐标（`#41`）、巨型作物其余 8 格防套种（`#43`）、次日起轮换悬赏委托（`#45`）、统一 `AncientFruit`/`CropAncient` 与 `StarFruit`/`CropStar` 处理（`#46`）。
  - **UI、海图与视听流 (`SampleUI.gd`, `CoastalMapView.gd`, `WorldView.gd`, `Main.gd`, `AudioDirector.gd`)**:
    - `#32`–`#38`: 消费后台 `toasts` 队列与补播击晕回屋/海上救援反馈；修复钓鱼结算窗 `E`/`Enter` 焦点死区；海图过滤室内 NPC 坐标、修正 `户外：荒滩` 与设施译名、点击离线反馈及非交易场景禁用竹筐批量售卖并补全操作提示；冬季雨天视觉转为雪暴/抑制水洼并在室内窗外飘雪、限定温室日光尘与绿洲蜻蜓天候、按地面/水面区分 `Shift` 冲刺粒子与冬季硬地无雪印，增加左/右键指针瞄准复核与拒绝轻量音效。
- **全套严格无头模式（`--headless --audio-driver Dummy`）与 `.app` 最终验证（零失败、零 `SCRIPT ERROR`、零泄漏）**:
  - **C++ CTest 全套**: `44/44 passed`（`38.86 sec`）。
  - **Godot 18 项常驻套件（全绿零泄漏）**: `test_sale_layout_hotfix` (`75/75`)、`test_museum_status_layout` (`27/27`)、`test_unified_ui` (`19/19`)、`test_art_contract` (`1061/1061`)、`test_village` (`6/6`)、`test_chicken_motion_reader` (`62/62`)、`test_farm_layout_and_skills` (`33/33`)、`test_audio_ui` (`69/69`)、`test_audio_main` (`97/97`)、`test_fishing_audio` (`30/30`)、`test_fishing_ui` (`204/204`)、`test_fishing_precast_ui` (`117/117`)、`test_progress_safety` (`92/92`)、`test_husbandry_ui` (`67/67`)、`test_lost_books_ui` (`60/60`)、`test_mining` (`739/739`)、`test_mine_ui` (`46/46`)、`test_farming` (`2397/2397`，全跑完 28 作物无截断)。
  - **桥接与 `v7.x` 专项全测**: `test_fishing_bridge.gd` (`58/58`)、`test_v700_headless.gd` (`81/81`)、`test_v710_logic_headless.gd` (`102/102`)，全部零 `SCRIPT ERROR` 零泄漏。
  - **macOS 独立应用包**: `~/Applications/潮间带·海风新章.app` 已用最新源码重打包（`CFBundleVersion=20261205.710`，`codesign -v --deep --strict` 通过，内嵌 `.dylib` `LC_UUID=3EDB264B-190B-39CF-9908-139C1ACB362F` 与工程库完全一致）。

# 2026-12-05 全量代码审查缺陷修复（#1–#23）与 macOS 独立应用重打包（v7.0.0）

- **v7.0.0（本轮多提交：`eb2135e` / `ddc25bb` / `dfe13aa` / `d8eb2c5` + 测试/文档收尾）· 修复全面审查编号 #1–#23 全部核心、界面、世界渲染与循环问题**:
  - **C++ 核心与 GDExtension 桥接 (`src/*`, `godot-rebuild/bridge/*`)**:
    - `#1` 补全铁砧冶炼与工具/武器升级链（`World::TryUpgradeWeapon` 与 `TideGameBridge::smelt_ore` / `upgrade_tool` / `upgrade_weapon` 及 `geode_data().smith` 契约）；
    - `#2` 补齐 `InteractKind::FruitTree` 交互路由；`#3` 收口商店/住宅隐身 NPC 遮罩并在异常命中时回退重查可见目标；
    - `#17` 统一桥接 DTO（`tide_phase`/`tide_name`、`in_boat`、可食用物品 `stamina`、庆典 `kind="festival"` 及 `World::Act` 拒绝返回 `ok=false`）；
    - `#18` / `#19` / `#23` 修复 UTF-8 与静止缓冲区/越界隐患、`Dagger`/`Hammer`/`Sling` 武器叠伤、统一经由 `CreditMoney()` 入账、强化 `World::Save` / `KnockOut` 与清理死分支。
  - **UI 与海图 (`godot-rebuild/project/SampleUI.gd`, `CoastalMapView.gd`)**:
    - `#1` 铁砧弹窗渲染冶炼及工具/武器升级按钮；`#4` 消除裸 `bool(...)` 并补齐 `Dictionary`/`Array`/`Vector2` 防护；
    - `#7` / `#8` 补全 `cook`/`craft`/`quests`/`restart`/`seeds`/`dialog`/`journal`/`elevator`/`pause`/`hall`/`sleep` 键盘焦点闭环、解除垂钓 `KEY_Q` 误关并隔离 `_note_feedback_panel` 遮罩与 HUD 弹窗重入；
    - `#9` / `#17` / `#20` 消除牧场入口/提示/对话/背包与榜单遮挡、对齐 `12/10` 心数上限与 `tide_phase` 回退、`ready is bool` 校验，并强化海图避让标注、色块图例与室内锁定。
  - **世界渲染与美术 (`godot-rebuild/project/WorldView.gd`, `Art.gd`)**:
    - `#4` / `#5` / `#22` 加固 Godot 4.7.2 类型与有限坐标防护、图像/图集空句柄与负缓存、`player()` 宽度约束及完整多边形 `_walk_surface_key`；
    - `#13`–`#16` / `#20` 开放四季白昼微生态（秋叶/冬雪）、独立 `_world_overlays` 修正 Y-sort 与浮空阴影、补全荒漠夜灯星空、缓存排除区/浅滩并烘焙海堤纹理、补充视口裁剪与四季水岸积雪细节。
  - **主循环与音频 (`godot-rebuild/project/Main.gd`, `AudioDirector.gd`)**:
    - `#1` / `#17` 路由 `smith_smelt` / `smith_upgrade_tool` / `smith_upgrade_weapon`、严格 `ready is bool` 判定并兼容宠物 `"喉咙里响"` 反馈；
    - `#10`–`#12` / `#20` / `#23` 修复 `_follow_route` 空路径误交互、`tick` 时序与 `_hold_interact_timer`/修饰键防护、焦点切换暂停音频 (`set_paused`)、退出树安全防护及音频总线退出恢复。
  - **测试卫生与 macOS 应用重构 (`godot-rebuild/tests/test_mine_ui.gd`, `test_fishing_bridge.gd`)**:
    - `#21` 修复 `test_mine_ui.gd` 音频退出关闭等待以消除 `2 ObjectDB / 1 resource` 泄漏，修正 `test_fishing_bridge.gd` 动态标准钓点与 `CHAOjian 12/13` 前瞻存档断言并消除 L69 `SCRIPT ERROR`。
    - `#6` 重新构建 `godot-rebuild/project/bin/libtide_game.dylib` 并执行 `godot-rebuild/tools/pack_macos.py` 更新 `~/Applications/潮间带·海风新章.app`（`CFBundleVersion=20261205.700`，内嵌原生库 Mach-O UUID 与工程现行库一致且通过严格 `codesign` 校验）。
- **全套严格无头模式（`--headless`）最终回归（零失败、零 `SCRIPT ERROR`、零泄漏）**:
  - **C++ CTest 全套**: `44/44 passed`（`39.46 sec`）。
  - **Godot 无头自动化全套（18 项常驻套件全绿，零泄漏）**: `test_sale_layout_hotfix.gd` (`75/75`)、`test_museum_status_layout.gd` (`27/27`)、`test_unified_ui.gd` (`19/19`)、`test_art_contract.gd` (`1061/1061`)、`test_village.gd` (`6/6`)、`test_chicken_motion_reader.gd` (`62/62`)、`test_farm_layout_and_skills.gd` (`33/33`)、`test_mining.gd` (`739/739`)、`test_farming.gd` (`2413/2413`，无 `--quit-after` 截断跑全 28 作物)、`test_audio_ui.gd` (`69/69`)、`test_audio_main.gd` (`97/97`)、`test_fishing_audio.gd` (`30/30`)、`test_fishing_ui.gd` (`204/204`)、`test_mine_ui.gd` (`46/46`，0 ObjectDB 泄漏)、`test_fishing_precast_ui.gd` (`117/117`)、`test_progress_safety.gd` (`92/92`)、`test_husbandry_ui.gd` (`67/67`)、`test_lost_books_ui.gd` (`60/60`)。
  - **桥接修复与专项无头自测**: `test_fishing_bridge.gd`（`58/58` 通过，0 `SCRIPT ERROR`）；`test_v700_headless.gd`（`81/81` 通过，0 `SCRIPT ERROR`，0 泄漏）。

# 2026-12-04 荒漠绿洲翠蜓、深穴紫金秘法光晕与巴士夜灯星夜（v6.6.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.6.0（本提交）· 海岸荒漠昼夜生态氛围与头骨洞穴入口视觉预告 ([WorldView.gd](project/WorldView.gd))**:
  - **绿洲日间翠翼蜻蜓 (`_draw_desert`)**: 白昼（06:30–17:40）在荒漠西南泉眼绿洲水面之上绘制 2 只 8 字盘旋、扑闪透明浅翅的翠青蜻蜓，并将沙尘漂移坐标统一改用 `fposmod()` 与 `_snap_point()` 对齐像素网格。
  - **深邃洞穴入口紫金秘法光晕**: 沙漠东北深穴石门前叠加脉动紫韵柔光与 3 颗缓升渐变秘紫光粒，在室外入口提前呼应头骨洞穴的秘法视觉主题。
  - **荒漠暮夜星空与巴士站暖灯指引**: 傍晚至清晨（`d_min < 390` 或 `>= 1060`）于砂岩台地上空绘出 14 颗微闪星辰，并在返程木台两侧点亮两盏带暖黄光晕的小型石柱灯。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`37.38 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`、`test_museum_status_layout.gd`、`test_unified_ui.gd`、`test_art_contract.gd`、`test_village.gd`、`test_chicken_motion_reader.gd`、`test_farm_layout_and_skills.gd`、`test_mining.gd`、`test_farming.gd`、`test_audio_ui.gd`、`test_audio_main.gd`、`test_fishing_audio.gd`、`test_fishing_ui.gd`、`test_mine_ui.gd`、`test_fishing_precast_ui.gd`、`test_progress_safety.gd`、`test_husbandry_ui.gd`、`test_lost_books_ui.gd`（`18/18` 通过，零 `SCRIPT ERROR`）。
  - **无头专项自测**: `test_v660_headless.gd`（`6/6` 通过）。

# 2026-12-04 动物管理页计数与金框选中高亮、对话好感框卡（v6.5.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.5.0（本提交）· 动物照料列表层级强化与对话好感度视觉整合 ([SampleUI.gd](project/SampleUI.gd))**:
  - **动物列表计数胶囊、操作底卡与选中高亮 (`show_animal_targets`, `update_animal_targets`, `update_animal_selection`)**: 顶栏右上角展示 `本页 N 只 / 附近暂无 / 暂不可用` 胶囊，翻页按钮旁增加页码与数量标注，右侧操作区叠加暖纸底卡，并在确认选择动物后为对应行按钮附加金色选中边框（保持 `_animal_controls` 顺序与焦点聚焦不变）；`ok`/`incubating` 收口为严格 `is bool` 判断。
  - **对话好感度框卡与交易按钮防护 (`show_dialog`, `_refresh_dialog_hearts`)**: NPC 对话框右上角好感度红心文本居中置入金边暖纸小卡内，随 `_dialog_hearts_label` 同步显隐；`can_trade` 收口为严格 `is bool` 判断。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`36.28 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: 涵盖 `test_husbandry_ui.gd`、`test_unified_ui.gd` 等全部 `18/18` 套件通过，零 `SCRIPT ERROR`。
  - **无头专项自测**: `test_v650_headless.gd`（`8/8` 通过）。

# 2026-12-04 海图导引青金双环涟漪、举起物品旋转金辉与专精习得庆祝（v6.4.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.4.0（本提交）· 寻路波纹样式补齐、物品拾取光效与专精反馈深化 ([WorldView.gd](project/WorldView.gd), [Main.gd](project/Main.gd))**:
  - **海图点击 `"ripple"` 专用粒子特效 (`spawn_burst`, `_draw_particles`)**: 修复此前 `Main` 海图寻路调用 `spawn_burst(target, "ripple")` 回落至默认土块颗粒的问题，改为海青外环 + 金辉内环 + 中心十字微芒的复合扩展涟漪，并对 `spawn_burst` 入口坐标增加有限性保护。
  - **举起物品旋转金点与防呆 (`_draw_held_item`)**: 对 `_state["player"]` 补齐 `Vector2` 与有限性校验，并在物品展示前 78% 生命周期新增 3 颗环绕金辉微星。
  - **操作路由与专精反馈加固 (`Main._command`)**: `map_walk` 寻路前严格校验目标 `Vector2` 有限性；`choose_profession` 收口 `ten`/`ok` 严格 `is bool` 判断，成功后触发金币星雨与 `习得专精！` 弹字庆祝。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`55.09 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`、`test_museum_status_layout.gd`、`test_unified_ui.gd`、`test_art_contract.gd`、`test_village.gd`、`test_chicken_motion_reader.gd`、`test_farm_layout_and_skills.gd`、`test_mining.gd`、`test_farming.gd`、`test_audio_ui.gd`、`test_audio_main.gd`、`test_fishing_audio.gd`、`test_fishing_ui.gd`、`test_mine_ui.gd`、`test_fishing_precast_ui.gd`、`test_progress_safety.gd`、`test_husbandry_ui.gd`、`test_lost_books_ui.gd`（`18/18` 通过，零 `SCRIPT ERROR`）。
  - **无头专项自测**: `test_v640_headless.gd`（`6/6` 通过）。

# 2026-12-04 四季海岸落叶飘雪、岸滩蟹鱼微动态与阴影寻路终点（v6.3.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.3.0（本提交）· 四季空中微生态、近岸水生物细节与路径防呆渲染 ([WorldView.gd](project/WorldView.gd))**:
  - **四季白昼空中微生态 (`_draw_coastal_butterflies`)**: 将原春夏限定蝴蝶扩展至全年四季（保留雨风与入夜保护）：春夏续飞舞彩蝶，秋季化作暖橙/金黄/砖红三色翻飞落叶，冬季飘洒晶莹双态微闪冬雪点。
  - **岸滩螃蟹碎沙与跃鱼双圈涟漪 (`_draw_coastal_wildlife_ground`)**: 奔跑滩蟹身后掉落微小碎沙微尘，海鱼跃水涟漪中后期叠加淡青内环泡沫水纹，进一步丰富潮间带海滨生机。
  - **足迹防护与深影终点括弧 (`_draw_footsteps`, `_draw_route_breadcrumbs`)**: 足迹绘制先校验 `Vector2` 与有限坐标并将 `wet` 收口为严格 `is bool`；自动寻路终点 8 条金边角括弧统一复用坐标表先绘制暖棕像素投影，提升浅沙与雪地对比度。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`35.68 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`、`test_museum_status_layout.gd`、`test_unified_ui.gd`、`test_art_contract.gd`、`test_village.gd`、`test_chicken_motion_reader.gd`、`test_farm_layout_and_skills.gd`、`test_mining.gd`、`test_farming.gd`、`test_audio_ui.gd`、`test_audio_main.gd`、`test_fishing_audio.gd`、`test_fishing_ui.gd`、`test_mine_ui.gd`、`test_fishing_precast_ui.gd`、`test_progress_safety.gd`、`test_husbandry_ui.gd`、`test_lost_books_ui.gd`（`18/18` 通过，零 `SCRIPT ERROR`）。
  - **无头专项自测**: `test_v630_headless.gd`（`6/6` 通过）。

# 2026-12-04 加工机放置引导与作业氛围强化、海岸地图悬停航路预览（v6.2.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.2.0（本提交）· 加工机交互提示升级与海岸图悬停导航虚线 ([WorldView.gd](project/WorldView.gd), [CoastalMapView.gd](project/CoastalMapView.gd))**:
  - **鲜活加工机与虚位放置引导 (`_draw_machines`)**: 有工具包可摆放的加工机空位四周绘制脉动金边与悬浮落点光标；正在运转的加工机增加错相第二缕升腾烟尘及进度条顶部亮奶油反光带，同时加固基座与机器列表的非字典、有限 `Vector2` 及 `occupied`/`have_kit`/`ready` 严格 `is bool` 校验。
  - **海岸海图悬停航路点阵预览 (`CoastalMapView._draw`)**: 室外大地图悬停任意距离大于 `18px` 的钓点或村落建筑地标时，从玩家当前坐标向目标绘制木底金芯航路虚线，并将左下角图例同步完善为 `● 自己 · ● 乡邻 · ◆ 渔点/地标 · 点击自动寻路`。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`55.74 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`、`test_museum_status_layout.gd`、`test_unified_ui.gd`、`test_art_contract.gd`、`test_village.gd`、`test_chicken_motion_reader.gd`、`test_farm_layout_and_skills.gd`、`test_mining.gd`、`test_farming.gd`、`test_audio_ui.gd`、`test_audio_main.gd`、`test_fishing_audio.gd`、`test_fishing_ui.gd`、`test_mine_ui.gd`、`test_fishing_precast_ui.gd`、`test_progress_safety.gd`、`test_husbandry_ui.gd`、`test_lost_books_ui.gd`（`18/18` 通过，零 `SCRIPT ERROR`）。
  - **无头专项自测**: `test_v620_headless.gd`（`6/6` 通过）。

# 2026-12-04 收购实时零钱顶栏徽章、手账当前栏高亮与暂停安全校验（v6.1.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.1.0（本提交）· 收购面板、手账栏目高亮与暂停读取防护优化 ([SampleUI.gd](project/SampleUI.gd))**:
  - **实时收购零钱胶囊 (`_header_pill`, `show_trade`, `refresh`)**: `_header_pill` 返回内部 `Label` 引用，在今日收购右上角展示当前随身零钱金色胶囊并随 `refresh` 实时刷新，原有说明卡与售卖按钮布局全量保持稳定。
  - **外婆的手账视觉层次与数据防护 (`show_journal`, `_render_book`, `_book_find_key`)**: 当前激活栏目按钮实时高亮金框暖填色，底部按键说明区叠加深纸衬底卡；第 3 栏委托状态（`已完成 / 进行中 / 尚未接下`）包裹框式微徽章，并加固页面/委托列表非字典过滤与 `unlocked`/`completed`/`accepted` 严格 `is bool` 判断。
  - **暂停读取按钮严格校验 (`show_pause`, `refresh`)**: 读档按钮启用状态双处收口为严格 `is bool` 校验，拦截异常字符串型 `has_save`。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`59.50 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: 涵盖 `test_sale_layout_hotfix.gd`、`test_lost_books_ui.gd`、`test_unified_ui.gd` 等全部 `18/18` 套件通过，零 `SCRIPT ERROR`。
  - **无头专项自测**: `test_v610_headless.gd`（`9/9` 通过）。

# 2026-12-03 呼吸式描边准星、脉冲告示板信标、鲜活 NPC 气泡与公共坐标防护（v6.0.0 · Antigravity 设计 / Codex CLI 实作）

- **v6.0.0（本提交）· 世界交互准星、气泡生态与防御性渲染加固 ([WorldView.gd](project/WorldView.gd))**:
  - **呼吸式深影焦点准星 (`_draw_target_reticle`)**: 目标四角括弧增加柔和脉动呼吸外扩与暖棕像素偏移底影（共用角括弧坐标表一次遍历绘制），在亮滩海沙与暗色洞壁上均清晰醒目。
  - **脉冲告示板信标与鲜活 NPC 气泡 (`_draw_world_bubbles`, `_valid_npc_feet`)**: 室外告示板金 `!` 信标叠加随时间缩放的暖金光晕与严格 `is bool` 判断；未对话高好感 NPC 爱心气泡增添周期高光闪烁，普通气泡三点省略号呈现错峰轻弹动画；同时抽取 `_valid_npc_feet` 公共函数统一由 `_draw_people` 与 `_draw_world_bubbles` 复用，安全跳过非矢量或非有限坐标输入。
  - **漂浮文字渲染安全性收口 (`_draw_popups`)**: 对弹窗坐标 `Vector2` 及有限性、`big` 严格 `is bool` 判断进行统一校验，避免异常数据触发脚本报错。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`44.59 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`、`test_museum_status_layout.gd`、`test_unified_ui.gd`、`test_art_contract.gd`、`test_village.gd`、`test_chicken_motion_reader.gd`、`test_farm_layout_and_skills.gd`、`test_mining.gd`、`test_farming.gd`、`test_audio_ui.gd`、`test_audio_main.gd`、`test_fishing_audio.gd`、`test_fishing_ui.gd`、`test_mine_ui.gd`、`test_fishing_precast_ui.gd`、`test_progress_safety.gd`、`test_husbandry_ui.gd`、`test_lost_books_ui.gd`（`18/18` 通过，零 `SCRIPT ERROR`）。
  - **无头专项自测**: `test_v600_headless.gd`（`4/4` 通过）。

# 2026-12-03 种苗担零钱顶栏徽章、品种库存标签与音频静音视觉反馈（v5.9.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.9.0（本提交）· 货郎种苗/渔具界面层级与音频设置视觉提示优化 ([SampleUI.gd](project/SampleUI.gd))**:
  - **货郎种苗担顶栏零钱与品种标签 (`show_seed_cart`)**: 顶栏右侧常驻显示当前零钱金色胶囊（横跨种苗/渔具两栏可见），每条当季品种右侧附加“已有 N / 待补齐”框式微徽章，渔具栏下方消息滚动区叠加暖纸底卡，同时加固 `can_buy` 严格 `is bool` 判断与非字典过滤。
  - **音频设置静音区分与红框提示卡 (`show_audio_settings`, `update_audio_settings`, `_set_audio_label`)**: 保留 `%d%%` 百分比文本契约的同时，0% 静音通道切换为柔和灰字提示（`MUTED`），并为声音错误提示区增设随错误文本显隐的朱红框式暖纸底卡。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`33.31 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: 涵盖 `test_audio_ui.gd`、`test_fishing_ui.gd`、`test_unified_ui.gd` 等全部 `18/18` 套件通过，零 `SCRIPT ERROR`。
  - **无头专项自测**: `test_v590_headless.gd`（`8/8` 通过）。

# 2026-12-03 双环点击涟漪、畜舍夜间小睡与海风晨报天时高亮条（v5.8.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.8.0（本提交）· 交互触感、牧场生态细节与晨报可读性升级 ([WorldView.gd](project/WorldView.gd), [SampleUI.gd](project/SampleUI.gd))**:
  - **双环像素点击涟漪 (`_draw_particles`)**: 左键点击移动涟漪升级为外层暖黄扩张框 + 滞后内环与中心高亮微点，提升海滩与幽暗矿石地面的反馈辨识度。
  - **畜舍孵蛋暖灯与夜间小睡 (`_draw_husbandry_contents`, `_paint_object`, `_draw_husbandry_badges`)**: 孵蛋器在有蛋孵化时亮起脉动琥珀暖灯点；21:00 后室内非孵化牲畜头顶缓缓飘出柔和淡蓝 `z` 梦乡微粒，并全量收口 `auto_feed`/`incubating`/`can_collect`/`fed`/`petted` 的严格 `is bool` 校验。
  - **海风晨报天时高亮条与目标栏布尔收口 (`show_day_summary`, `_refresh_objectives`)**: 在晨报面板增设金边暖纸天时与潮汐横幅（无潮汐时自动省略分隔点），同时收口目标清单中 `accepted`/`completed`/`flats_walkable`/`watered` 的严格 `is bool` 判断。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`65.31 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: 涵盖 `test_chicken_motion_reader.gd`、`test_husbandry_ui.gd`、`test_unified_ui.gd` 等全部 `18/18` 套件通过，零 `SCRIPT ERROR`。
  - **无头专项自测**: `test_v580_headless.gd`（`9/9` 通过）。

# 2026-12-03 委托总览胶囊、技能专精总览框与升降梯生态色板（v5.7.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.7.0（本提交）· 委托面板、技能专精页与矿窟升降梯视觉分层优化 ([SampleUI.gd](project/SampleUI.gd))**:
  - **公共顶栏徽章与委托状态升级 (`_header_pill`, `show_quests`)**: 提取公共顶栏胶囊辅助函数，在委托告示板右上角展示“进行中 / 新委托 / 全部已完成”实时统计胶囊，为每条委托包裹“已完成 / 进行中 / 新委托”框式微徽章，并加固非字典过滤与严格 `is bool` 判断。
  - **技能专精总等级与分支底卡 (`show_skills`)**: 顶栏右侧显示总 mastery 等级（`总等级 X / 50`），在 5/10 级分支选择区后叠加金色/木色衬底纸卡（保持点击与聚焦层级完整），并严格化 `pending_5`、`pending_10`、`ten`、`can_reset`、`has_chosen_any` 布尔校验。
  - **矿窟升降梯生态色板图例 (`show_elevator`)**: 将纯文字层段提示替换为对应 `_elevator_biome_colors` 的浅海窟（1-40）/ 寒冰窟（41-80）/ 熔岩窟（81+）三枚色板徽章，同时严格保留 `Button → GridContainer → VBoxContainer → ScrollContainer` 三跳层级契约。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`37.52 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: 涵盖 `test_mine_ui.gd`、`test_farm_layout_and_skills.gd`、`test_unified_ui.gd` 等全部 `18/18` 套件通过，零 `SCRIPT ERROR`。
  - **无头专项自测**: `test_v570_headless.gd`（`11/11` 通过）。

# 2026-12-03 矿洞四生态火炬火焰火星、地面生态微光与室内窗景动态化（v5.6.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.6.0（本提交）· 矿洞层次光影细节与室内昼夜天气窗景深化 ([WorldView.gd](project/WorldView.gd))**:
  - **四生态火炬火焰与上升火星 (`_mine_torch_palette`, `_draw_mine_light`)**: 北墙双石柱火把新增随时间摇曳的像素火焰核心与 3 枚渐隐上升火星，按海蚀浅层（暖橙）、寒冰层（冰蓝）、熔岩深层（炽橙）及头骨深穴（秘紫金辉 + 紫色光晕）自适应着色。
  - **矿坑地面动态微景 (`_draw_mine`)**: 每层地表随机生成 6 处确定性微生态点缀——浅层水滴扩展微漪、霜晶闪耀十字反光、熔岩地缝脉动暖光及秘紫晶体闪烁。
  - **室内北窗实景动画 (`_draw_room`)**: 农舍/室内双北窗在阴雨天气呈现窗格内限幅滑落雨丝，晴昼缓缓飘移软云，入夜呈现 3 颗错峰微闪的像素星点。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`42.08 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`、`test_museum_status_layout.gd`、`test_unified_ui.gd`、`test_art_contract.gd`、`test_village.gd`、`test_chicken_motion_reader.gd`、`test_farm_layout_and_skills.gd`、`test_mining.gd`、`test_farming.gd`、`test_audio_ui.gd`、`test_audio_main.gd`、`test_fishing_audio.gd`、`test_fishing_ui.gd`、`test_mine_ui.gd`、`test_fishing_precast_ui.gd`、`test_progress_safety.gd`、`test_husbandry_ui.gd`、`test_lost_books_ui.gd`（`18/18` 通过，零 `SCRIPT ERROR`）。
  - **无头专项自测**: `test_v560_headless.gd`（`13/13` 通过）。

# 2026-12-03 海盐酒馆晚间音符、船坞信号旗、稻草人摇曳提灯与春夏晨露闪烁（v5.5.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.5.0（本提交）· 海岸村落建筑群与昼夜微生态氛围深化 ([WorldView.gd](project/WorldView.gd))**:
  - **船坞迎风信号旗 (`_draw_outdoors`)**: 在海岸船坞建筑基座加严有限性保护后绘制木桅与红金三段迎风信号旗，晴和时柔缓飘摆（4.2 rad/s），风雨雷暴天气高速猎猎翻飞（9.5 rad/s）。
  - **稻草人微风摆动与傍晚暖灯 (`_draw_farm`)**: 室外菜畦稻草人随海风轻摆，并在傍晚至黎明前（17:20–06:00）于臂端挂起柔和晃动的琥珀暖光小灯点。
  - **海盐酒馆晚间乐符与春夏破晓草地晨露 (`_draw_evening`)**: 晴夜/暮色期间酒馆屋顶升起两枚渐变隐现的像素八分音符；春夏晴好破晓时段，村落草甸泛起 14 处随微风闪烁的水青晨露反光。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`79.48 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v550_headless.gd`（`4/4` 通过）。

# 2026-12-03 工作台/灶台可制作计数徽章与背包底部操作说明框（v5.4.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.4.0（本提交）· 手作/烹饪配方总览与背包底栏可读性优化 ([SampleUI.gd](project/SampleUI.gd))**:
  - **配方准备度总览与行内微徽章 (`show_recipes`)**: 模态副标题与顶栏右侧同步显示当前 `available_count / total 可做` 绿/木色状态徽章，行内“可制作 / 缺少材料”包裹独立框式微徽章，并全量补齐非字典元素过滤与严格 `is bool` 判断。
  - **背包底部操作说明纸卡与能力标志安全化 (`open_bag`, `_refresh_bag`)**: 在背包右下键位提示区背后叠加暖纸衬底卡片，并将 `equipped`、`equipable`、`edible`、`fresh` 全量收口为严格 `is bool` 防护。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`43.22 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v540_headless.gd`（`2/2` 通过）。

# 2026-12-03 进度保护弹窗纸卡化与近期纸条框式计数徽章（v5.3.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.3.0（本提交）· 启动/覆盖弹窗与近期纸条面板视觉统一 ([SampleUI.gd](project/SampleUI.gd))**:
  - **启动与进度保护弹窗卡片化 (`show_progress_guard`, `_emit_progress_choice`)**: 在严格保持 `ProgressChoice_*` 焦点策略与 `ProgressGuardError` 滚动契约的基础上，为开屏说明区与错误滚动区铺设浅纸卡底衬，并在启动弹窗右上新增 `已有存档 / 开启新程` 状态徽章；同步将 `has_save`、`can_continue` 与 `can_confirm` 全量收口为严格 `is bool` 判断。
  - **近期纸条发现框式卡片与计数按钮 (`show_note_feedback`)**: 将新纸条发现与观察提示包装为金边/木框独立卡片，并在左下触发按钮显示 `近期纸条记录 (N)  F8` 数量徽标。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`34.93 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v530_headless.gd`（`6/6` 通过）。

# 2026-12-03 公所恢复设施动态、停泊渔船水波尾迹与鱼塘收获 HUD 提示（v5.2.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.2.0（本提交）· 公所复兴成果生态化与鱼塘收获联动提醒 ([WorldView.gd](project/WorldView.gd), [SampleUI.gd](project/SampleUI.gd))**:
  - **矿车暖灯、采石场矿脉闪光与鱼塘动态 (`_draw_community_rewards`, `_draw_reward_star`)**: 在完整保留既有公所美术调用的前提下，为已修复矿车点亮摇曳琥珀头灯与微光晕，为采石场岩体增添周期性双点矿脉星辉，为放养鱼类的鱼塘增添水面双波纹与游鱼倒影、并在产籽就绪时浮现浮动金色收获星徽；同步对非有限坐标与布尔字段全量加固。
  - **停泊渔船泡沫尾迹 (`_draw_outdoors`)**: 对海岸船坞与旧码头停泊船身水线下方绘出随波漾动的淡白水沫纹，并以严格 `is bool` 判断保护 `has_boat`。
  - **鱼塘收获状态胶囊与每日目标 (`_is_pond_ready`, `_collect_status_chips`, `_refresh_objectives`)**: 当 `pond_ready == true` 时大世界顶栏（空位内）提示 `鱼塘可收`，右侧今日目标补充 `鱼塘已有鱼籽产物可收取`。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`30.11 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v520_headless.gd`（`6/6` 通过）。

# 2026-12-03 朝向随动矿坑挥砍弧线、脚底冲刺充能微条与阶梯连击特效（v5.1.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.1.0（本提交）· 战斗与位移动作手感视觉深化 ([WorldView.gd](project/WorldView.gd), [Main.gd](project/Main.gd))**:
  - **随动玩家朝向的双层矿坑挥砍/敲矿弧光 (`_draw_mine_effect`)**: 从主角当前真实面向角 `facing` 展开 8 步双层新月刀光/镐影弧线（外层明锋与内芯微光），保留闪光十字与武器图标演示，并对非有限角度做保底防护。
  - **脚底冲刺冷却微条与就绪弧闪 (`set_dash_ratio`, `_draw_dash_indicator`, `_physics_process`, `_input`)**: 按 Shift 冲刺后在脚下渲染 9×1.5px 青碧冲刺充能微条，1.15s 充能回满瞬间绽放 0.22s 青白就绪光环。
  - **阶梯升级连击反馈 (`_bump_combo`)**: 连续操作/战斗达 `3x`、 `6x`、`9x` 三档时浮字依次升阶为明黄、暖橙与灿金，并在 6x 与 9x+ 档触发额外星屑金币与丰收迸发粒子（同步防护 `delta` 与坐标有限性）。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`35.68 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v510_headless.gd`（`13/13` 通过）。

# 2026-12-03 对话卡片页码指示与矿窟深层实时战斗 HUD（v5.0.0 · Antigravity 设计 / Codex CLI 实作）

- **v5.0.0（本提交）· 对话可读性与矿坑战斗 HUD 信息分层升级 ([SampleUI.gd](project/SampleUI.gd))**:
  - **对话语言纸卡衬底与多句页码 (`show_dialog`, `_update_dialog_line`)**: 为对话正文背后增添不拦截点击事件的暖纸方卡底衬（保持原有矩形与 `test_social_player_ui.gd` / `test_unified_ui.gd` 零重叠契约），并在多句对话右下角显示 `1 / N` 柔和页码；同步将 `can_marry` 判定收口为严格 `is bool` 防护。
  - **矿坑生态层名、三阶血条配色与实时敌情/电梯提示 (`_mine_zone_label`, `_mine_hp_bar_tier`, `refresh`)**:
    - 面板标题自动展示生态层名（`海蚀浅层` / `霜晶寒层` / `熔岩深层` / `荒漠深穴`），并以 `16px` + `256px clip_text` 锁死左栏宽 `288px`，确保横幅 `_notice`（`x=330`）永不与血条面板相交（经 `test_mine_ui.gd` 46 项严格校验通过）。
    - 生命条随剩余血量比例在健康绿 / 半血琥珀 / 危急铁锈红之间平滑切换；提示区实时显示当前存活敌人数、最近已通电梯与下一阶每 5 层目标。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`42.91 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v500_headless.gd`（`15/15` 通过）。

# 2026-12-03 果树挂果、树液采集器、洒水器喷雾与果园 HUD 提示（v4.9.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.9.0（本提交）· 果园生态可视化、自动洒水器动态与收获提醒 ([WorldView.gd](project/WorldView.gd), [SampleUI.gd](project/SampleUI.gd))**:
  - **熟果树梢挂果、树液收集桶与幼苗遮挡警告 (`_fruit_tree_orb_color`, `_draw_fruit_tree_overlays`)**: 在大世界绘制物体之后于树冠层精准叠加 4 色季节水果像素果实（浅粉桃、金柑、红苹果、冷紫李）与闪烁星辉，已插管树干绘制木铁汁液桶并在可收时闪烁金液反光，生长期被遮挡果苗上方闪烁 `!` 提醒，同时全量补全有限坐标与 `is bool` 安全类型校验。
  - **洒水器绕流喷雾微粒 (`_draw_farm`)**: 湿润农田或清晨 05:00–08:00 灌溉窗口的 1–3 级洒水器周围环绕飘散 `2 + mini(tier, 3)` 颗淡蓝细水雾微粒。
  - **果园实时状态徽标与每日目标提醒 (`_count_ready_orchard_trees`, `_collect_status_chips`, `_refresh_objectives`)**: 当存在 `fruit_ready` 或 `sap_ready` 果树时，大世界 HUD 顶栏（两格上限内）显示 `果树 N 处可收`，右侧今日目标面板同步提示 `果园 N 棵树有果实或树液可收`。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`42.92 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v490_headless.gd`（`7/7` 通过）。

# 2026-12-03 睡眠状态徽章、快捷栏手持提示与海图可点击钓点（v4.8.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.8.0（本提交）· 睡眠预览、手持物品信息与海岸海图导航便利性升级 ([SampleUI.gd](project/SampleUI.gd), [CoastalMapView.gd](project/CoastalMapView.gd))**:
  - **睡眠预览状态徽章与键位纸条 (`show_sleep`)**: 每张睡眠选择卡顶部右侧新增 `可休息 / 暂不可用`（绿/褐红描边）只读状态徽章，底部快捷键提示区补充暖纸衬底，并全部收口为严格的 `is bool` 安全类型判定，完整保留 `SleepPreviewText_0/1` 滚动与键盘焦点流契约。
  - **快捷栏手持快捷提示 (`_format_hotbar_hand`)**: 手持物品名称胶囊根据物品属性动态提示 `F 食用 (+X力气)`、`单价 X金` 或堆叠数量 `× N`。
  - **海岸海图可点击钓点与顶部天时简报 ([CoastalMapView.gd](project/CoastalMapView.gd))**: 海图新增海岸各有效钓点水蓝圆标（`kind="fish"`，点击自动寻路至站立点），左上角新增时辰/天气/潮汐简报徽章（退潮可赶海时自动高亮），同时对地标坐标及牧农完成度布尔值补全有限性与 `is bool` 防护。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`62.50 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v480_headless.gd`（`9/9` 通过）。

# 2026-12-03 海岸晨光、航道浮标、暴风薄雾与室内/沙原生态动态（v4.7.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.7.0（本提交）· 海岸时令天气与室内外微生态动态升级 ([WorldView.gd](project/WorldView.gd))**:
  - **日出/日暮海平线反光与港湾航道浮标 (`_draw_sea_shimmer`)**: 黎明/黄昏与晴夜在海平面中央呈现随潮汐节奏呼吸的暖金/银蓝辉光；海岸布局两座海湾航道木质红帽浮标随水线与潮波起伏，傍晚/夜间闪动暖黄灯标。
  - **黎明斜射晨光与暴风海雾闪光 (`_draw_evening`)**: 晴好破晓东侧岸崖倾泻 3 道柔和斜向金色晨光束；风浪/雷雨天气增添 4 道贴海面缓慢飘移的海雾带及远方天际偶现微弱闪电辉光。
  - **室内微火、水汽、花粉与伴侣宠物亲密反馈 (`_draw_room_decor`, `_draw_room`)**: 外婆小屋灶台增添闪烁炭火与袅袅蒸汽（`_draw_steam_wisps`），屋中小猫/宠物增添呼吸起伏并在主角走近 26px 内飘起粉红爱心徽记；铁匠铺新增上升炉火火星与淬火木桶水雾；暖棚将种植床与 12 粒浮动暖金花粉微尘分层绘制。
  - **沙原绿洲飞虫与白昼热浪 (`_draw_desert`)**: 绿洲泉眼增添 3 点绕池掠水的青白水黾/蜻蜓反光，北侧砂岩崖壁在 09:00–17:00 日照时段泛起轻柔热浪波动纹。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`32.91 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v470_headless.gd`（`9/9` 通过）。

# 2026-12-03 实景抛竿浮标动画、55% 起网线与中鱼庆祝反馈（v4.6.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.6.0（本提交）· 垂钓过程视觉与手感情绪全链路增强 ([WorldView.gd](project/WorldView.gd), [SampleUI.gd](project/SampleUI.gd), [Main.gd](project/Main.gd))**:
  - **海岸活水钓点涟漪 (`_draw_fishing_spots`)**: 海岸有效钓点投抛水花处呈现周期性水波同心纹与偶尔跃起的银白鱼鳍反光。
  - **大世界实景竹竿、钓线与浮标 (`_fish_cast_point`, `_draw_fishing_line`)**: 在钓鱼小游戏进行期间，大世界与矿坑潮池实景同步绘出双节竹竿、紧绷钓线、红白像素浮标与随咬钩状态变化的水波（绿条内/可起网态呈翡翠/金色高亮加速扩散），并全量防护非法字符串布尔与非有限坐标。
  - **小游戏 55% 起网刻度与状态框着色 (`show_fishing`, `update_fishing_state`)**: 进度条精确位置增设金线刻度标，细节卡与底部按键说明补充浅纸衬底，状态栏边框随状态动态切换（默认木框 / 绿条内翡翠框 / 可起网金框），同时严格保持全部原有控件矩形、字体与 `test_fishing_ui.gd` / `test_fishing_bait_ui_dto.gd` / `test_fishing_precast_ui.gd` 契约。
  - **起网成功高潮反馈 (`_fish_publish`)**: 成功起网且非回放会话触发主角前扑动作、`harvest` 粒子簇与金字 `起网成功！` 浮字。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`65.64 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v460_headless.gd`（`10/10` 通过）。

# 2026-12-03 声音设置、机具建造图与动物照料框式精装（v4.5.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.5.0（本提交）· 全端模态纸卡收官与交互一致性统一 ([SampleUI.gd](project/SampleUI.gd))**:
  - **声音设置行卡片 (`show_audio_settings`)**: 为主音量/音乐/环境/音效四组滑块行添加不拦截鼠标的浅纸行卡底衬，保持原有滑块位置与 `test_audio_ui.gd` 全键盘焦点流契约。
  - **机具建造图纸卡 (`show_machine_plan`)**: 为左侧机具预览图与右侧材料说明区增添深框托底与浅纸卡片。
  - **畜棚/鸡舍照料名单底衬 (`show_animal_targets`)**: 为附近动物清单区与底部牧场提示滚动区添加暖纸底衬，保持分页与按键焦点列表完全一致。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`36.80 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_ui.gd`（`69`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v450_headless.gd`（`V450_HEADLESS_PASS`）。

# 2026-12-03 标本屋总进度条、双区纸卡底衬与暂停菜单当日概览栏（v4.4.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.4.0（本提交）· 标本屋收藏总览与暂停菜单生活快照 ([SampleUI.gd](project/SampleUI.gd))**:
  - **标本屋收集进度条与框式底衬 (`open_museum`, `update_museum`)**: 在顶部馆藏统计右侧新增金条总收藏进度条（优先读取真实 `artifact_count + mineral_count / artifact_total + mineral_total` 并兼容 `donated_count / total_count`），同时为右侧详情滚动区及下方回执滚动区铺设浅纸卡底衬（严格保持原有矩形坐标、字体与 `test_museum_status_layout.gd` 滚动/重叠契约）。
  - **暂停菜单当日状态概览条 (`show_pause`)**: 在“歇一会儿”按钮列表上方新增当日时辰、零钱与竹筐格数概览条，并将外框按 7 按钮合宜高度扩展至 `572px`，兼顾全部动作不重叠与 `test_audio_ui.gd` 焦点恢复契约。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`34.54 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks`）、`test_museum_status_layout.gd`（`27 checks`）、`test_unified_ui.gd`（`19 checks`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_art_contract.gd`（`1061`）、`test_village.gd`（`6`）、`test_chicken_motion_reader.gd`（`62`）、`test_farm_layout_and_skills.gd`（`33`）、`test_mining.gd`（`739`）、`test_farming.gd`（`2413`）、`test_audio_main.gd`（`97`）、`test_fishing_audio.gd`（`30`）、`test_fishing_ui.gd`（`204`）、`test_mine_ui.gd`（`46`）、`test_fishing_precast_ui.gd`（`117`）、`test_progress_safety.gd`（`92`）、`test_husbandry_ui.gd`（`67`）、`test_lost_books_ui.gd`（`60`）全部通过。
  - **无头专项自测**: `test_v440_headless.gd`（`V440_HEADLESS_PASS`）。

# 2026-12-03 收购柜台、潮石铁砧、潮贸柜台与收竿结算纸卡精装（v4.3.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.3.0（本提交）· 四大交互窗口可读性与视觉层次统合 ([SampleUI.gd](project/SampleUI.gd))**:
  - **收购柜台与潮贸会员柜台 (`show_trade`, `open_joja`)**: 在文本滚动阅读区背后嵌入不拦截鼠标事件的暖纸卡片底衬，消除大量说明文字直接浮于暗框的零碎感，完整保留大数值不折行与滚动区尺寸契约。
  - **铁砧开潮石弹窗 (`open_geode`)**: 分别为顶部石块余量说明与下方开石结果滚动区铺设双层纸卡底衬，保持原有焦点切换与按钮状态逻辑不变。
  - **收竿钓鱼结算框 (`update_fishing_result`)**: 为收获明细滚动区增添浅纸卡底衬，成功获渔（`ok == true and code == "caught"`）配 2px 金框边框，未成行则配温和木框（全程采用 `is bool` / `is String` 安全判定）。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`36.09 sec`）。
  - **Godot 无头自动化全套（18 项套件全绿）**: `test_sale_layout_hotfix.gd`（`75 checks, 0 failures`）、`test_museum_status_layout.gd`（`27 checks, 0 failures`）、`test_unified_ui.gd`（`19 checks, 0 failures`），连同原 15 项常驻套件（`test_art_contract.gd` `1061`、`test_village.gd` `6`、`test_chicken_motion_reader.gd` `62`、`test_farm_layout_and_skills.gd` `33`、`test_mining.gd` `739`、`test_farming.gd` `2413`、`test_audio_ui.gd` `69`、`test_audio_main.gd` `97`、`test_fishing_audio.gd` `30`、`test_fishing_ui.gd` `204`、`test_mine_ui.gd` `46`、`test_fishing_precast_ui.gd` `117`、`test_progress_safety.gd` `92`、`test_husbandry_ui.gd` `67`、`test_lost_books_ui.gd` `60`）全绿通过。
  - **无头专项自测**: `test_v430_headless.gd`（`V430_HEADLESS_PASS`）。

# 2026-12-03 公所 6 包金格视觉进度条与框式收集包卡片（v4.2.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.2.0（本提交）· 镇公所收集册界面升级 ([SampleUI.gd](project/SampleUI.gd))**:
  - **6 格完成度进度条 (`update_hall`)**: 顶部 `已完成 %d / 6 包` 旁新增 6 枚实心金框 / 暗棕像素进度格，全包进度一目了然。
  - **框式收集包与需求行卡片 (`update_hall`)**: 每个收集包包裹为带“已完成 / 进行中”徽章与金边/木框的独立纸卡；内部每项需求行嵌入浅纸/暗纸小卡片与 `选此物品` 按钮，底部以柔和副标呈现奖励说明（完整保留 `hall_select_key`、`select.disabled`、焦点恢复与全部契约检验）。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`36.78 sec`）。
  - **Godot 无头自动化全套（15 项套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=6.0`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）、`test_lost_books_ui.gd`（`60 checks, 0 failures`）。
  - **无头专项自测**: `test_v420_headless.gd`（`V420_HEADLESS_PASS`）。

# 2026-12-03 夜海星辉倒影、栈桥灯影水波、海平线远帆与货郎彩旗（v4.1.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.1.0（本提交）· 昼夜海岸海景氛围与市集视觉细节 ([WorldView.gd](project/WorldView.gd))**:
  - **夜海星辉倒影与栈桥水波倒映 (`_draw_evening`)**: 在无雨的夜晚为远海开阔水域点缀 26 处随海波闪烁的浅银蓝星辉光点（含水波反光细丝）；暮色与夜晚为港口木栈桥 3 盏桥头灯下方增添随浪轻晃的三段暖琥珀水面倒影。
  - **海平线远航白帆 (`_draw_evening`)**: 日间与初暮晴朗时段，在远海海平线新增一艘带尾迹细沫、木质船身与阶梯白帆的微缩帆船，同既有三只海岸海鸥相映成趣。
  - **货郎车市集彩旗 (`_draw_outdoors`)**: 货郎到访日，马车篷顶上方悬挂 5 面迎海风轻摆的朱红/暖金/海青三角小彩旗，强化赶集氛围。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`45.77 sec`）。
  - **Godot 无头自动化全套（15 项套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=6.2`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）、`test_lost_books_ui.gd`（`60 checks, 0 failures`）。
  - **无头专项自测**: `test_v410_headless.gd`（`V410_HEADLESS_PASS`）。

# 2026-12-03 海岸实时状态胶囊条、一键海图按钮与智能当日目标追踪（v4.0.0 · Antigravity 设计 / Codex CLI 实作）

- **v4.0.0（本提交）· HUD 快捷导览与全场景上下文智能提示 ([SampleUI.gd](project/SampleUI.gd))**:
  - **海岸实时状态胶囊条 (`_collect_status_chips`, `_status_chips_row`)**: 在室外大地图且无模态遮挡时，于食效胶囊右侧动态接续最多 2 枚不重叠的重点状态胶囊（依次优先：`货郎在村口`、`出货箱 %d 件`、`成品 %d 件`），且严格校验布尔与数值 `Variant` 类型及首帧 `reset_size()` 同帧布局。
  - **左下 `M  海图` 快捷按钮 (`_build_hud`)**: 在 `J  外婆手账` 与底部快捷栏之间空隙增设一键打开互动海图的 `M  海图` 按钮（零重叠，遵守模态与进度守卫隔离）。
  - **上下文智能目标追踪 (`_refresh_objectives`)**: 在原有委托、专精与农事提示基础上，新增低体力吃食提醒（`< 25`）、深夜归宿提醒（`>= 22:00`）、畜棚/鸡舍待收产物与潮间带成熟养殖架提示（全程使用 `is bool` 与数值守卫防畸形数据报错，保持 3 条精简上限）。
- **全套严格无头模式（`--headless`）最终回归（零失败且零 `SCRIPT ERROR`）**:
  - **C++ CTest 全套**: `44/44 passed`（`35.09 sec`）。
  - **Godot 无头自动化全套（15 项套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=5.9`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）、`test_lost_books_ui.gd`（`60 checks, 0 failures`）。
  - **无头专项自测**: `test_v400_headless.gd`（`V400_HEADLESS_PASS`），实测状态胶囊防重叠偏移、`M  海图` 弹窗打开及低体力/畜牧目标提醒。

# 2026-12-03 竹筐总估值与物品标签、动态海岸海图地标与操作图例（v3.9.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.9.0（本提交）· 背包资产概览与动态互动海图信息密度提升 ([SampleUI.gd](project/SampleUI.gd), [CoastalMapView.gd](project/CoastalMapView.gd))**:
  - **随身竹筐估值与能力标签 (`_bag_total_value`, `_refresh_bag`)**: 为详情大图增添木框深底衬，多件堆叠直接计算显示 `整叠 %d 金`，按物品状态显现 `当前已装备 / 可装备 / 可食用` 彩色功能条；选中空格时展示 `竹筐总估值约 %d 金` 与 `出货箱待结 · %d 件`。
  - **动态海岸海图标识与交互图例 (`CoastalMapView.gd`)**: 货郎到访日实时标绘可点击直达的 `货郎摊` 暖金红帐篷标记与铭牌；农舍周遭按实况显示待收农获（金点）与加工成品（绿点）状态灯；海图左下角补充清晰的操作图例条（保留悬停胶囊优先层序）。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`60.75 sec`）。
  - **Godot 无头自动化全套（15 项套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=8.3`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）、`test_lost_books_ui.gd`（`60 checks, 0 failures`）。
  - **无头专项自测**: `test_v390_headless.gd`（`V390_HEADLESS_PASS`）。

# 2026-12-03 活跃工坊加工动效、出货箱待结、潮滩闪烁与牧场徽章（v3.8.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.8.0（本提交）· 世界交互状态反馈与海边探索手感升级 ([WorldView.gd](project/WorldView.gd))**:
  - **活跃加工机具动画与精装气泡 (`_draw_machines`)**: 正在酝酿或加工的机具呈现轻微节律震颤、上浮半透明蒸汽粒与底座脉冲进度条；成品完成时底座增添暖金色脉冲光晕，头顶收取气泡升级为木框金边配角落星芒。
  - **出货箱待结与潮间带探索微光 (`_draw_outdoors`)**: 当 `shipping_count > 0` 时，农舍旁出货箱盖沿露出一枚待寄木匣与闪烁金星提示；退潮搁浅拾荒物增添潮沙水渍圆环与海珠微闪；完全成熟的潮间养殖架顶部泛起海青-浅金双色光点。
  - **畜棚/鸡舍温馨徽章 (`_draw_husbandry_badges`)**: 可收取产物的动物头顶徽章升级为微幅浮动木框奶黄卡；当选中动物今日已喂食且已抚摸时，状态标签右侧额外点亮一枚像素小粉心。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`75.16 sec`）。
  - **Godot 无头自动化全套（15 项套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=12.8`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）、`test_lost_books_ui.gd`（`60 checks, 0 failures`）。
  - **无头专项自测**: `test_v380_headless.gd`（`V380_HEADLESS_PASS`）。

# 2026-12-03 手账乡邻/委托卡片化、货郎框式陈列与矿洞生态色标升降梯（v3.7.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.7.0（本提交）· 手账、货郎车与矿洞升降梯 RPG 界面统合 ([SampleUI.gd](project/SampleUI.gd))**:
  - **外婆手账 Tab 1 & Tab 2 卡片化 (`_render_book`)**:
    - “乡邻的故事”为每位已结识村民构建暗框像素头像 + `♥/♡` 十格红心进度表 + 生日与本周余次元数据卡片；
    - “委托进展”为委托列表构建按进行中金框高亮、状态徽章与右对齐金币报酬的卡片（Tab 0 未解锁书页/纸条隐藏契约字节级零改动）。
  - **货郎种苗担与渔具补给卡片 (`show_seed_cart`, `update_fishing_supplies`)**: 为当季头图种子加配浅纸卡底衬与深框图标托底，并将当季作物清单与渔具补给条包裹为带暗框图标的清晰行卡（完整保留 `_supply_labels` 与 `_supply_buttons` 校验契约）。
  - **生态色标矿洞升降梯 (`_elevator_biome_colors`, `show_elevator`)**: 按“地面（金）/ 浅海窟 1–40（青）/ 寒冰窟 41–80（蓝）/ 熔岩窟 81+（橙红）”自动着色升降梯停靠按钮并加注生物群系图例，严格保持 `Button -> GridContainer -> VBoxContainer -> ScrollContainer` 层级契约。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`47.70 sec`）。
  - **Godot 无头自动化全套（15 项套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=7.6`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）、`test_lost_books_ui.gd`（`60 checks, 0 failures`）。
  - **无头专项自测**: `test_v370_headless.gd`（`V370_HEADLESS_PASS`），覆盖手账 Tab 1 十格红心与 Tab 2 委托卡、货郎渔具行卡以及四群系升降梯着色与层级校验。

# 2026-12-03 矿洞矿脉星芒、下梯光柱与电梯灯晕、受击预警与三色血条（v3.6.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.6.0（本提交）· 矿洞视觉辨识度、下层入口引导与战斗状态强化 ([WorldView.gd](project/WorldView.gd))**:
  - **矿脉与宝石星芒闪烁 (`_mine_ore_glint_color`, `_draw_mine`)**: 为铜、铁、金、海蓝晶矿、圣剑点与五彩晶石按材质着色绘制错峰闪烁的十字星芒（含高亮暖白星心），普通岩块保持纯净暗灰质感。
  - **下层木梯光柱与升降梯暖灯 (`_draw_mine`, `_draw_mine_light`)**: 下楼木梯新增柔和脉动暖金地面光圈与竖向光柱指引；已解锁（`elevator >= 5`）的矿井升降梯顶部增设随火光微颤的暖色灯晕（头骨山洞保持暗窟氛围）。
  - **高辨识度受击预警与三阶有框血条 (`_mine_hp_color`, `_draw_mine`)**: 怪物蓄力前摇在落点显示脉动橙红预警框与金边边框，头顶搭配深底衬 `!` 感叹号；受伤血条升级为暗框三阶色带（`> 55%` 翠绿、`> 25%` 琥珀、其余赤红）并附高光顶线。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`41.23 sec`）。
  - **Godot 无头自动化全套（14 项常驻套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=5.7`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）。
  - **无头专项自测**: `test_v360_headless.gd`（`V360_HEADLESS_PASS`），覆盖矿石星芒分级、三阶血条配色及浅海/寒冰/熔岩/头骨山洞 4 类矿层快照渲染。

# 2026-12-03 自动寻路面包屑航标、海风作物质感、冬季雪地足迹与乡邻注目反馈（v3.5.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.5.0（本提交）· 世界交互细节、农田呼吸感与季节生态反馈 ([WorldView.gd](project/WorldView.gd), [Main.gd](project/Main.gd))**:
  - **自动寻路面包屑航标与终点信标 (`_sync_route_visual`, `set_route_points`, `_draw_route_breadcrumbs`)**: 点击地面或海图地标触发自动寻路时，实时同步路径点并在地面绘制带流动波光与柔和阴影的像素点阵航迹（上限 64 点）及终点脉动金框信标，转向/重规划/停步时即时刷新或消隐。
  - **生动质感农田 (`_draw_farm`)**: 已浇水垄沟增设微光水泽流动高光；可采收作物底部绽放暖金色脉冲光晕；户外海风吹拂下幼苗叶片、成长期及普通成熟作物呈现轻柔微摆（温室、巨型作物与幼苗根茎保持稳固锚定）。
  - **冬季雪地靴印 (`_draw_footsteps`)**: 冬季（`_season == 3`）室外干燥地表行走时不再扬尘，改为渲染带冷灰压痕与雪檐亮边的清脆像素雪地足印（水面涟漪与其余季节尘土保持原样）。
  - **乡邻注目与闲置呼吸感 (`_npc_faces_left`, `_draw_people`)**: 闲置站立的村民呈现自然呼吸微伏，并在玩家走近（`<= 28` 世界单位）时主动转身面向玩家；行走中村民保持行进方向与轻快步频。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`36.69 sec`）。
  - **Godot 无头自动化全套（14 项常驻套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=5.7`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）。
  - **无头专项自测**: `test_v350_headless.gd`（`V350_HEADLESS_PASS`），验证海图点击寻路 `_route_points` 同步与 `_clear_route` 清零、近身 NPC `_npc_faces_left` 转向及冬雪足迹/农田微动渲染。

# 2026-12-03 烹饪手作卡片、告示板委托分组、十格熟练度条与对话红心进度（v3.4.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.4.0（本提交）· 核心 RPG 模态面板精致化与视觉进度反馈 ([SampleUI.gd](project/SampleUI.gd))**:
  - **烹饪灶台与家务工作台卡片化 (`show_recipes`)**: 保持原条目索引与稳定顺序的同时，将“可制作”食谱/手作置顶，包裹为带暗底框图标区、`可制作/缺少材料` 状态标签与右对齐按钮的精装卡片。
  - **主街告示板委托分组卡片 (`show_quests`)**: 按“进行中（已接未交）→ 新委托 → 已完成”稳定分组，配合状态标签、换行说明与金框高亮，保留全部原始按钮文案契约。
  - **技能与专精 10 格熟练度进度条 (`show_skills`)**: 每项生活技能新增 10 格像素熟练度条，第 5 级与第 10 级专精节点以加高金格突出展示，让升级节奏与转职门槛一目了然。
  - **村民对话直观红心进度条 (`show_dialog`, `update_dialog_social`, `_refresh_dialog_hearts`)**: 在人物对话弹窗右上角标题区直观展示 8/10 格 `♥/♡` 好感进度，并在赠礼、约会、求婚后实时刷新。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`43.05 sec`）。
  - **Godot 无头自动化全套（14 项常驻套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=5.9`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）。
  - **无头专项与社交回归**: `test_v340_headless.gd`（`11 checks, 0 failures`）；Codex CLI 同期实跑 `test_social_player_ui.gd`（`114 checks, 0 failures`）、`test_unified_ui.gd`（`19 checks, 0 failures`）与 `test_social_dialog_ui.gd`（以 `MOC_SOCIAL_CONTENT_PATH` 对应 `25a3b12` 基线校验 `233 checks, 0 failures, clipped=0`）。

# 2026-12-03 互动海图点击寻路、紧致 HUD 面板与三阶体力条（v3.3.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.3.0（本提交）· 可交互航海海图、乡邻实时名签、紧致农田卡与格子/体力细节优化**:
  - **互动海图与全镇点击自动寻路 ([CoastalMapView.gd](project/CoastalMapView.gd), [Main.gd](project/Main.gd), [SampleUI.gd](project/SampleUI.gd))**:
    - 升级 `CoastalMapView.gd`：新增 `navigate_to` 信号、全镇 4 级主干道统一显示（补全 9 条村庄联络道为 `village` 层级）、海岸林木微缩树冠、农田微缩垄线与花圃彩点；新增每位可见乡邻的浅绿名称小标与 `22px` 悬停金环及目的地提示。
    - 左键点击海图地标、乡邻位置或户外任意海岸地点即自动计算 `bridge.path_to(target)` 并关闭海图、在目标点触发水波提示并开始寻路前往；室内时提示“请先走出室外再使用海图寻路”。
  - **HUD 人体工学与格子品质/选中提示 ([SampleUI.gd](project/SampleUI.gd))**:
    - 收缩 `_farm_panel` 为紧致自适应尺寸（`288` 宽 + `farm_rows` / `_farm_hint` `256` 最小宽确保换行不塌缩，刷新时重置高度紧贴文本），不再留出大片空白遮挡菜畦与稻草人。
    - 体力条 `_energy_bar` 升级为三阶动态色彩（`< 25` 铁锈红、`< 55` 暖琥珀、`>= 55` 翠绿）并将潮汐/体力条加高至 `12px`；悬浮胶囊增加柔和投影；品质星标 `★` 按银/金/铱分色带描边影；当前手持快捷格顶部新增 `3px` 金色标示条；钓鱼装备详情改用 `  ·  ` 分隔确保各选项不断行错位。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`51.58 sec`）。
  - **Godot 无头自动化全套（14 项常驻套件全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=8.6`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、`test_husbandry_ui.gd`（`67 checks, 0 failures`）。
  - **无头专项自测**: `test_v330_headless.gd`（`13 checks, 0 failures`），验证农田卡紧致高度、三阶体力条变色、热栏顶条与互动海图点击寻路闭环。

# 2026-12-02 矿洞洞穴氛围重塑、室内自然陈设与织纹地毯（v3.2.0 · Antigravity 设计 / Codex CLI 实作）

- **v3.2.0（本提交）· 矿洞层次感、室内全房间墙边陈设、地板光影微差与全边界雨幕**:
  - **矿洞洞穴与生态微尘 ([WorldView.gd](project/WorldView.gd))**:
    - 在 `_draw_mine()` 中为内壁增设两层渐变墙脚压暗环与南入口延伸碎石枕木踏步；将北墙木支柱升级为带横梁与斜撑的坑道支护门框，调整左右火把位置并收拢北壁装饰岩块（`x=32.5..126`）确保火把完全无遮挡。
    - 将 1–4 层未解锁矿井电梯替换为石框铁栅+像素铭牌“5F”；按海域洞窟、冰窟、熔岩层与头骨山洞生态绘制 **14 粒** 动态漂浮洞穴微尘。
  - **室内材质自然化、靠墙陈设与全边界雨幕 ([WorldView.gd](project/WorldView.gd))**:
    - 去除 `_draw_room()` 中机械重复的瓷砖中心白点并加入网格/木板哈希明暗微差及左、右、南三面墙脚 AO 阴影；升级 `_rug()` 为带投影、双层织边、菱形角饰与复合中心几何纹样的编织地毯 (`_woven_diamond`)。
    - 在 `_draw_room_decor()` 中为铁匠铺（铁砧火光、炉灰与煤筐/铁锭/挂架）、公所（海村海图、长椅与四角盆栽）、外婆小屋（花篮与贝壳风铃书架）、杂货铺（货箱与盘绳桶 `_oak_barrel`）、酒馆（墙角酒桶与暖灯晕）、博物馆（红金绒毯与拱门书架）及鸡舍/畜棚（干草堆与饮水槽）增补严格贴墙不挡路的细腻陈设；同步将 `_draw_evening()` 雨天暗幕扩展至 `[-180..-90 .. 820..470]`。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`54.63 sec`）。
  - **Godot 无头自动化全套（13 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=9.8`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）。
  - **无头专项自测**: `test_v320_headless.gd`（`14 checks, 0 failures`），覆盖 10 种室内房间与海窟/冰窟/熔岩/头骨 4 种矿洞生态渲染。

# 2026-12-01 海堤与栈桥工艺精修、建筑地基锚定、草甸点缀与暮色衔接（v3.1.0）

- **v3.1.0（本提交）· 岸堤/栈桥视觉统一、建筑接地细节与全天候边缘连贯性**:
  - **海岸工程工艺精修 ([Art.gd](project/Art.gd))**:
    - 在 `draw_coastal_dike()` 中统一海堤石材为暖海岸砂岩色阶（`#c4c0a4` / `#aeb39b` / `#949e8a`），加深帽石底缘垂影并在南侧堤脚增补避开栈桥/河道的草叶簇。
    - 在 `draw_coastal_walk_surface()` 中柔化木栈桥板缝（暖木棕 `#8c643e`）、加固木桩亮顶、在栈桥两侧木柱间悬垂柔性缆绳弧线并加宽南端石砌踏步平台；在 `draw_coastal_water()` 浪线下方补充随浪相位起伏的二次退潮蕾丝碎沫与海面闪烁点。
  - **建筑落地、边界衔接与草甸点缀 ([WorldView.gd](project/WorldView.gd))**:
    - 新增 `_draw_edge_seawall_extensions()` 在地形烘培图叠加之后补绘 `[-180..0]` 与 `[640..820]` 两侧海堤砌筑延伸段，并将 `_draw_evening()` 的晨曦/落日/夜色幕布同步扩展至 `[-180..-90 .. 820..470]`，同时在海港与河畔木栈桥入口增设 **3 盏** 暖光桥头灯晕。
    - 新增 `_draw_building_foundations()` 为全部城镇与农场建筑铺设落地阴影、浅石门槛条与四角墙根草簇，消除“贴纸浮在草地上”的感觉；新增 **16 处** 避开建筑与耕地的天然草甸小石块+三叶花簇 (`_draw_coastal_meadow_clusters`)。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`33.99 sec`）。
  - **Godot 无头自动化全套（13 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=11.1`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）。
  - **无头专项自测**: `test_v310_headless.gd`（`7 checks, 0 failures, flowerbeds=14, clusters=16`），覆盖 4 季及夜晚栈桥亮灯重绘。

# 2026-12-01 画面合理性重塑、3D 路缘石与四季抬升花圃（v3.0.0）

- **v3.0.0（本提交）· 立体路缘石、广场无缝衔接、四季抬升花圃与草地/阴影调优**:
  - **立体分级路缘石与均匀草地 ([tide_game_bridge.cpp](bridge/tide_game_bridge.cpp))**:
    - 在 `paint_coastal_roads_rgb8()` 通过边沿法向梯度识别道路方向并按不同材质生成立体路缘：城镇主石板道（`st=0`）具备草地外侧 1px 压暗接触影、立面暗色倒角、逐块分隔的受光石质路缘石顶面与内侧灰缝沟槽；村落便道（`st=3`）沿两侧铺设圆润鹅卵石镶边；农舍土路（`st=1`）点缀嵌草质朴田埂石；矿区碎石路（`st=2`）配粗粝灰岩路缘石。
    - 收敛 `generate_coastal_ground_rgb8()` 的草地暗斑对比度并增加至 `2050` 簇草叶与 `240` 处微花点缀，消除旧版草坪“大块污渍感”。
  - **道路层级统一、无割裂广场与立体花圃 ([WorldView.gd](project/WorldView.gd))**:
    - 在 `_road_style()` 中将船坞联络道、商店/酒馆/公所/铁匠/博物馆/潮贸门前路统一升为城镇青石板层级；重写 `_paint_coastal_court()` 仅在非道路接驳的裸露广场边缘绘制路缘石并柔化酒馆广场罗盘浮雕，彻底消除广场与道路相交时的断层线。
    - 提亮春夏海岸草地与温暖砂岩色板；在 `_seed_coastal_plant_groups()` 与 `_draw_coastal_flowerbeds()` 中避开建筑基座、道路与农田格子后铺设 **14 处** 石砌圆坛/石框/原木框四季花圃（随春/夏/秋/冬自动切换绣球樱花、海蓝金盏、秋菊枫华与冬青雪松并带微风摇曳效果）；同步优化树木/物件阶梯椭圆形接触投影 (`_pixel_shadow`)、内陆溪流/池塘自然收口以及未建机具木牌阴影。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`21.04 sec`）。
  - **Godot 无头自动化全套（13 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=10.6`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）。
  - **无头专项自测与 CPU 地面贴图核验**: `test_v300_headless.gd`（`7 checks, 0 failures, flowerbeds=14`），在无头模式下导出并核验 `1280x720` 烘培地面的小镇广场与农场边缘路缘石样本，季节 `0..3` 均无异常。

# 2026-12-01 游玩手感升级、食效养成、连击音高与海岸生灵互动（v2.8.0 – v2.9.0）

- **v2.9.0（本提交）· 角色动作律动、举物欢呼、冲刺残影与可惊扰海岸生态**:
  - **角色动作姿态与冲刺残影 ([WorldView.gd](project/WorldView.gd), [Main.gd](project/Main.gd))**: 为翻土、播种、浇水、采收、敲矿、挥砍、吃食动作加入 `trigger_action_lunge()` 短促前倾收身姿态；获得农获或拾取物品时在头顶展示短暂浮升与柔光 `show_held_item()` 像素图标；按 `Shift` 冲刺时沿路径生成渐隐青碧色残影 `spawn_dash_ghost()`。
  - **互动型海岸野生小生灵 ([WorldView.gd](project/WorldView.gd))**: 在退潮干沙带新增 6 只潮汐沙蟹（玩家靠近 `< 24` 单位时会加速横逃），在春夏晴日草甸新增 7 只扑翼蝴蝶（靠近 `< 20` 单位时轻盈惊飞再缓缓飞回花丛），并在开阔海面新增周期性跃水海鱼弧线与白色同心水波。
- **v2.8.0（提交 `8a5fe92`）· 快捷进食 (`F`)、料理增益 HUD 与连击递增音高**:
  - **桥接层与背包快速进食 ([tide_game_bridge.hpp](bridge/tide_game_bridge.hpp), [tide_game_bridge.cpp](bridge/tide_game_bridge.cpp), [SampleUI.gd](project/SampleUI.gd), [Main.gd](project/Main.gd))**: 新增 `eat_slot()` 桥接接口、槽位 `edible` 字段以及快照 `food_buff` / `food_buff_name` / `food_buff_days`；支持主画面按 `F` 快捷食用当前手持格子及背包详情点击 `F  食用`；场景胶囊下方新增仅在食物增益激活时显现的 `食效 · %s (%d天)` 状态条。
  - **递增连击音效 ([AudioDirector.gd](project/AudioDirector.gd), [Main.gd](project/Main.gd))**: 为 `handle_event()` 增加 `pitch` 参数（限幅 `0.75..1.55`），连续翻土/浇水/采收/采矿/战斗命中时按连击数逐级升调并从第 3 连击起显示飘字里程碑（保持 `SFX_VOICES = 4` 与 `SFX_TRIM_DB = -16.0` 不变）。
- **全套严格无头模式（`--headless`）最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`30.52 sec`）。
  - **Godot 无头自动化全套（13 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=10.5`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）。
  - **无头专项自测**: `test_v280_headless.gd`（`14 checks, 0 failures`）与 `test_v290_headless.gd`（`14 checks, 0 failures`）。

# 2026-11-29 视觉协调重构、世界动态气泡、冲刺闪避与海风晨报（v2.6.0 – v2.7.0）

- **v2.7.0（本提交）· 世界交互气泡、`Shift` 冲刺闪避、受击白闪与非阻塞《海风晨报》**:
  - **世界动态气泡与受击反馈 ([WorldView.gd](project/WorldView.gd), [Main.gd](project/Main.gd))**: 在 `_draw_world_bubbles()` 中为告示板（有未完成委托时显示金色 `!` 信标）与玩家 `88` 单位内今日未交谈的村民绘制轻盈呼吸感像素气泡（`...` 对话或好感 ≥ 60 的 `♥`）；在矿洞怪物受击时触发 `flash_mob()` 白闪加轻微浮空退缩；在 `Main.gd` 新增 `Shift` 冲刺位移（合法 C++ 碰撞推进、1.15s 冷却、挥风音效与足底尘粒）。
  - **《海风晨报》每日晨间结算卡 ([SampleUI.gd](project/SampleUI.gd), [Main.gd](project/Main.gd))**: 仅在真实过夜跨天睡眠后于中上方弹出金边非阻塞简报卡（汇总昨日出货结算、当前天时潮汐、待收/待浇作物、成品机具与货郎提示），任意移动或 8.5s 自动收起，不阻断 `test_farming.gd` 等自动化睡眠流程。
- **v2.6.0（提交 `f69a823`）· 画面和谐度与边界无缝化大修**:
  - **无接缝海岸拓展与有机河岸 ([WorldView.gd](project/WorldView.gd))**: 在 `0..640` 左右两侧使用正矩形 `_terrain` 延展及 `Art.WATER_BAND_COLORS` / 浪花 / 堤岸石缝匹配，消除镜头贴边时出现的纯色块断层（复核 `01-home-farm-prompt.png`、`04-harbor-boatyard-pier.png`）；升级 `_draw_inland_water_above_tide()` 为外凸苔藓/沙岸缘 + 3 层渐深水色 + 芦苇卵石岸线；收敛草地暗斑对比度，放大海岸遮荫树体比例（高度 `38..45`）并按人体比例校准系泊桩/长椅/路牌；移除船坞石板广场下重影罗盘，补充农舍围栏柔和耕地底色。
  - **轻量化 HUD 提示 ([SampleUI.gd](project/SampleUI.gd))**: 农事紧凑提示切换为顶部居中小号深琥珀胶囊（`y=20`，不再遮挡城镇中央视线），微调右下交互栏留白确保 `E 进屋 · 外婆的小屋` 完整显示。
- **全套实机与自动化最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`20.13 sec`）。
  - **Godot 自动化全套（15 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=1.9`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_mine_ui.gd`（`46 checks, 0 failures`）、`test_fishing_precast_ui.gd`（`117 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、Metal `test_sale_ui.gd`（`54 checks, 0 failures`）、Metal `test_visual.gd`（`4 captures, 0 failures`）。
  - **Metal 实机截屏复检**: 完成 `v270-01-world-bubbles.png` 与 `v270-02-morning-postcard.png` 实机审查，气泡与晨报版面清晰无遮挡。

# 2026-11-29 游玩手感、全动作音效、现代操控与海浪钓鱼重塑（v2.4.0 – v2.5.0）

- **v2.5.0（本提交）· 现代零阻力操控、实时目标追踪 HUD 与海浪钓鱼视觉重塑**:
  - **现代双键操控与连作手顺 ([Main.gd](project/Main.gd), [SampleUI.gd](project/SampleUI.gd))**: 新增鼠标滚轮循环切换快捷栏、右键直接互动、左键点击地面扩散光圈波纹并在点击农田/矿石/NPC/采集点时自动寻路并触发互动（纯空地点击保持纯粹寻路）；新增按住 `E` / `Space` 0.24s 连贯翻土/浇水/收获/敲矿/采贝节拍，以及 `O` 键开关实时 `今日目标` 右侧悬浮看板、金币到账金色脉冲 (`pulse_money()`) 与升级/委托横幅提示 (`show_celebration()`)。
  - **海浪钓鱼面板视觉升级 ([SampleUI.gd](project/SampleUI.gd))**: 将钓鱼追踪条重制为深海三层浪花木框水槽，保留核心判定区坐标与快捷键文案契约的同时，接入海鱼像素图标 (`_icon(8)`) 随动翻转、入栏亮翠绿/出栏暖琥珀动态变色与 `可起网` 金色充能条。
- **v2.4.0（提交 `ea7a024`）· 全动作海岸音效、世界粒子、飘字反馈、交互准星与矿洞打击震动**:
  - 在 `godot-rebuild/project/assets/audio/sfx-v1/` 下新增 8 枚 16-bit 22050Hz 音效（`water.wav`、`harvest.wav`、`coin.wav`、`swing.wav`、`hit.wav`、`hurt.wav`、`levelup.wav`、`ui_tick.wav`），经 [AudioDirector.gd](project/AudioDirector.gd) 与 [Main.gd](project/Main.gd) 全面接入日常劳作、收金、砍击、受伤、升级、赠礼、宠物与节庆行为（保持 `SFX_VOICES = 4`、`SFX_TRIM_DB = -16.0` 与矿洞静音上下文不变）。
  - 在 [WorldView.gd](project/WorldView.gd) 新增世界浮动飘字（`+金` / `+物品` / `-伤害` / `♥` / `技能升级！`）、8 种粒子爆散（翻土土块、水花、收获金星、敲矿火星、击倒星芒、好感红心、金币飞溅、地面点击波纹）、四角金色脉冲交互准星 (`_draw_target_reticle`)、矿洞武器挥砍弧光与轻量镜震 (`trigger_shake`)。
- **全套实机与自动化最终回归（零失败）**:
  - **C++ CTest 全套**: `44/44 passed`（`19.56 sec`）。
  - **Godot 自动化全套（13 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=1.1`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_audio_main.gd`（`97 checks, 0 failures`）、`test_fishing_audio.gd`（`30 checks, 0 failures`）、`test_fishing_ui.gd`（`204 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、Metal `test_sale_ui.gd`（`54 checks, 0 failures`）、Metal `test_visual.gd`（`4 captures, 0 failures`）。
  - **Metal 实机截屏复检**: 完成 `v250-01-hud-reticle-fx.png` 与 `v250-02-fishing-ui.png` 视觉审查，确认准星、目标面板、底部操作栏与海浪钓鱼条零遮挡。

# 2026-11-29 荒漠绿洲遗迹与玻璃花房升级及全量回归（v2.3.0）

- **v2.3.0（本提交）· 荒漠绿洲遗迹群、温室植物园架构与全量回归**:
  - **荒漠绿洲与砂岩遗迹升级 ([Art.gd](project/Art.gd), [WorldView.gd](project/WorldView.gd))**: 新绘 `props/desert-cactus.png` 仙人掌簇并接入 `desert_cactus()`；在 `_draw_desert()` 中增设西南崖边松石绿洲泉眼（分层砂岩岸堤、波光水面及礁石）、北崖砂岩断柱遗迹、巴士点通往深穴阶梯的错落砂岩踏步石、漂浮风沙微尘及 4 处外围仙人掌，移除旧版 5px 粗糙文字标注。
  - **玻璃花房温室重构 ([Art.gd](project/Art.gd), [WorldView.gd](project/WorldView.gd))**: 新绘 `props/greenhouse-fern.png` 陶盆肾蕨并接入 `greenhouse_fern()`；在 `_draw_room_decor("greenhouse")` 中新增北墙锻铁天窗桁架与玻璃采光斜纹、石砌流水灌溉水槽、耐候雪松木边框与富殖黑土种植床纹理，并在步道四角点缀 4 盆观叶蕨类（全不遮挡核心耕地与南侧门洞）。
  - **全套实机与自动化最终回归（零失败）**:
    - **C++ CTest 全套**: `44/44 passed`（`18.87 sec`）。
    - **Godot 自动化全套（10 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures, draws=1`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures, ground_ms=1.4`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、Metal `test_sale_ui.gd`（`54 checks, 0 failures`）、Metal `test_visual.gd`（`4 captures, 0 failures`）。
    - **Metal 实机截屏复检**: 完成 `v050-07-desert.png` 与 `v050-09-greenhouse.png` 实机审查，构图与边界无遮挡、光影协调。

# 2026-11-29 快捷栏、工具、海产、渔具与馆藏像素图标全统（v2.2.0）

- **v2.2.0（本提交）· 27 枚高频 UI/背包/快捷栏像素图标重绘与无阴影清理**:
  - 在 `godot-rebuild/project/assets/art/coastal-unified-v1/ui/` 下新绘 12 枚基础物品（`item_0..11.png`：文蛤、鱼饵、扇贝、种子袋图标、木柴、碎石、木板、海带、海鱼、腌菜坛、海浪茶杯、古铜币）、4 枚农渔工具（`tool_0..3.png`：赶海竿、竹钓竿、铁锄头、铜绿海浪浇水壶）、8 枚潮间带海产（`seafood_0..7.png`：海星、海蟹、珍珠牡蛎、海螺、紫海胆、章鱼、蛏子、花蛤）及 3 枚渔具/文物分类徽记（`artifact-category.png`、`tackle-barbed.png`、`tackle-quality.png`），全面接入 [Art.gd](project/Art.gd) 的 `_item_uncached()`。
  - **测试与实机核查**: `test_art_contract.gd`（`1061/0`）与 Metal `test_sale_ui.gd`（`54/0`）全部通过；核查 `01-home-farm-prompt.png` 与 `v180-02-bag-hotbar.png`，快捷栏与随身竹筐所有格子无旧版灰影残留。

# 2026-11-29 航海实景海图重制（v2.1.0）

- **v2.1.0（本提交）· 航海海图视觉升级 ([CoastalMapView.gd](project/CoastalMapView.gd))**:
  - 为实时潮汐海图增补三层海深等高线、随实时潮线起伏的浪花岸边与海浪波纹、经纬航海网格、四季草地林间空地轮廓、港口/餐厅双石砌广场、农场围栏与荷花池、木质横木栈桥、四级路网与出村公路、迷你蓝瓦屋檐/矿口/荒滩车地标图标，以及右上角复古罗盘玫瑰指针。
  - **测试与实机核查**: `test_audio_ui.gd`（`69/0`）与 Metal `test_sale_ui.gd`（`54/0`）全部通过，完成 `v110-01-map-overworld.png` 与 `v110-02-map-indoors.png` Metal 截屏核查。

# 2026-11-29 四季植物生态补齐与雨天地面积水涟漪（v2.0.0）

- **v2.0.0（本提交）· 秋冬全套生态素材与雨天动态水洼**:
  - **秋冬季植被与池塘补完 ([Art.gd](project/Art.gd))**: 新绘并接入 `nature/bush-autumn.png`、`nature/flower-autumn.png`、`props/lily-pond-autumn.png`、`props/planter-box-autumn.png` 与 `props/planter-box-winter.png`（含红冬果松枝与积雪），确保秋/冬两季灌木、菊花丛、荷塘与街边花箱完全随季节切换，不再出现错季绿叶。
  - **雨天地面积水与落雨涟漪 ([WorldView.gd](project/WorldView.gd))**: 新增 `_draw_rain_puddles()`，在阴雨/风暴天气时于村道、港口广场与村口石路渲染 14 处折射天光的湿滑水洼及实时扩散的像素雨滴涟漪圈。
  - **实机与回归验证**: `test_art_contract.gd`（`1061/0`）、`test_village.gd`（`6/0`）、`test_farm_layout_and_skills.gd`（`33/0`, `ground_ms=1.1`）、Metal `test_visual.gd`（`4 captures, 0 failures`）全部通过，完成秋日、冬雪与暴雨 3 组 Metal 截屏（`v090-02/03/04`）核查。

# 2026-11-29 室内建筑质感升级与全量回归收官（v1.9.0）

- **v1.9.0（本提交）· 室内建筑细节、时辰感应窗景与编织海浪地毯收官**:
  - **室内建筑与光影升级 ([WorldView.gd](project/WorldView.gd))**: 在 `_draw_room()` 中为北墙补齐护墙板竖槽与腰线压条、实木凸出窗台、昼夜/暮光/雨天实时感应窗景（含晨曦/星夜/雨丝）以及日间阳光光束内飘浮微尘与傍晚黄铜壁灯暖晕；升级砖石/木地板倒角明暗与门口黄铜门槛；在 `_rug()` 中增加上下流苏、海浪纹饰与中央海岸菱格徽记。
  - **全套实机与自动化最终回归**:
    - **C++ CTest 全套**: `44/44 passed`（`21.02 sec`）。
    - **Godot 自动化全套（10 项全绿）**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures`, `ground_ms=1.4`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、Metal `test_sale_ui.gd`（`54 checks, 0 failures`）、Metal `test_visual.gd`（`4 captures, 0 failures`）。
    - **Metal 实机室内复检**: 完成小屋、餐厅、博物馆、铁匠铺与公所 5 组实机截屏（`v140-01..05`）视觉审查。

# 2026-11-29 农牧道具、洒水器、加工制品与 30 种作物像素图标统一（v1.8.0）

- **v1.8.0（本提交）· 农牧道具、加工品与四季作物全套重绘（47 枚）**:
  - 在 `godot-rebuild/project/assets/art/coastal-unified-v1/farm/` 下新绘 9 枚农牧道具（`prop_0..8.png`：海村种子摊、草帽稻草人、无图案空白牛皮纸种子信封、三级铜/铁/海晶洒水器、三级肥料袋/海藻肥）、8 枚加工制品（`artisan_0..7.png`：果酒、腌菜罐、蜂蜜罐、香菇丛、枫糖浆、浆果酱、松焦油、橡树树脂）与全部 30 种四季作物（`crop_1..30.png`），全面接入 [Art.gd](project/Art.gd) 的 `crop()`、`farm_prop()` 与 `machine()`（7..14）。
  - **实机视觉与回归验证**: `test_art_contract.gd`（`1061/0`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、Metal `test_sale_ui.gd`（`54/0`）与 Metal `test_visual.gd`（`4 captures, 0 failures`）全部通过；核查 `01-home-farm-prompt.png`、`v180-01-farm-crops-machines.png` 与 `v180-02-bag-hotbar.png`，确认快捷栏种子袋徽章、加工机就绪产物气泡与随身竹筐竹矛图标清晰无杂边。

# 2026-11-29 荷花锦鲤池、海堤排水孔、栈桥木纹与浪花反光（v1.7.0）

- **v1.7.0（本提交）· 岸线基础设施与农庄池塘精细化**:
  - **荷花锦鲤池材质重绘 ([Art.gd](project/Art.gd))**: 新绘 `props/lily-pond.png`（青苔卵石池沿、分层碧水、浮萍嫩荷）与 `props/lily-pond-winter.png`（覆雪池沿、微冰湖面与枯苇），接入 `community_pond_tex()` 与 `draw_community_pond()`，完整保留活体锦鲤与收成鱼卵金光反馈。
  - **海堤、栈桥与浪花强化**: 在 `draw_coastal_dike()` 增加海面石砌排水孔、苔痕与浪脚藤壶青苔点缀；在 `draw_coastal_walk_surface()` 补充桥面木纹纹理与南端石木衔接门槛；在 `draw_coastal_water()` 为湿沙岸线增加碎波微光。
  - **验证与实机核查**: `test_art_contract.gd`（`1061/0`）、`test_village.gd`（`6/0`）、`test_farm_layout_and_skills.gd`（`33/0`, `ground_ms=1.2`）、Metal `test_visual.gd`（`4 captures, 0 failures`）全部通过，并完成 `01`/`02`/`04`/`07`/`v090-03` 实机截屏核查。

# 2026-11-29 路网四级材质体系、广场罗盘镶嵌与街景设施重塑（v1.6.0）

- **v1.6.0（本提交）· 四级海岸路网重构、石砌广场罗盘与路边街景生态**:
  - **C++ 四级路网光栅器 ([tide_game_bridge.cpp](bridge/tide_game_bridge.cpp))**: 升级 `paint_coastal_roads_rgb8` 支持 4 级材质并重编 `libtide_game.dylib`——主干石板大道（青苔缝、1px 路缘石与下方草地微阴影）、农庄双辙土路、山矿砾石路、以及全新海岸景致汀步小径（彻底消除海堤环道/南湖小径/影院小巷的 45° 斜切砖块锯齿）。
  - **广场镶嵌、出村公路与庭院汀步 ([WorldView.gd](project/WorldView.gd))**: 去除餐厅广场斜穿暗线，为渔港码头与餐厅广场增补双圈石缘边框及居中海岸罗盘镶嵌；补齐荒滩巴士站东向出村公路（延伸至地图右缘）及池塘/牛棚/南部加工机汀步小道。
  - **街灯修复与 4 类全新街景道具 ([Art.gd](project/Art.gd))**: 新绘并接入 `signpost.png`（路口指路牌）、`road-bench.png`（海岸木长椅）、`planter-box.png`（街边花箱）、`mooring-bollard.png`（码头系船桩）；修复路灯掩码校验使全村 10+ 盏复古路灯夜间点亮。
  - **全套实机与测试回归**: C++ CTest `44/44 passed`（`19.70 sec`）；Godot 全套 10 项测试全部 0 失败（`test_art_contract.gd` `1061/0`、`test_village.gd` `6/0`、`test_chicken_motion_reader.gd` `62/0`、`test_farm_layout_and_skills.gd` `33/0`, `ground_ms=1.1`、`test_mining.gd` `739/0`、`test_farming.gd` `2413/0`、`test_audio_ui.gd` `69/0`、`test_progress_safety.gd` `92/0`、Metal `test_sale_ui.gd` `54/0`、Metal `test_visual.gd` `4 captures, 0 failures`）；逐张核查昼夜/四季/东村/码头 Metal 截屏确认无遮挡与错位。

# 2026-11-29 全场景像素画风统一补完（v1.3.0 – v1.5.0）

- **v1.3.0 (`157ae4c`) · 矿洞 12 种生物与 11 种洞内矿石/设施画风重塑**:
  - 在 `godot-rebuild/project/assets/art/coastal-unified-v1/mine/` 下重绘全部 12 种矿洞生物（`creature_0..11.png`）与 11 种洞内道具（`prop_1..11.png`），消除卡通厚描边与萌系贴纸风，并为下层竖井梯 `prop_2.png` 做外部洪泛填充闭合洞底深影；在 [Art.gd](project/Art.gd) 的 `PIXEL_PALETTE` 补充紫晶与海晶矿石色阶，接入 `mine_prop()` / `mine_creature()`，并通过 `v130-01..04`（含冰窟、熔岩层、沙漠骷髅洞）Metal 实机截屏、`test_art_contract.gd`（`1061/0`）与 `test_mining.gd`（`739 checks, 7373 steps, 0 failures`）。
- **v1.4.0 (`dedcd50`) · 室内家具、展柜、黑铁砧、工作台与小猫正交统一**:
  - 在 `godot-rebuild/project/assets/art/coastal-unified-v1/interiors/` 下重绘 10 件家具（`furn_{0..7,10,11}.png`）、`workbench.png`、`pet.png`、`anvil.png`、`artifact-case.png`、`mineral-case.png`，严格采用正交平视 3/4 视角并清理半透明地面杂边；接入 [Art.gd](project/Art.gd) 的 `furniture()` / `museum_case()` / `anvil()` / `workbench()` / `pet()`，并通过农舍、餐厅、博物馆、铁匠铺与公所 5 组真实室内 Metal 截屏（`v140-01..05`）及 `test_village.gd`（`6/0`）。
- **v1.5.0（本提交）· 冬季覆雪灌木、野外草药、农场加工机与矿洞武器收官与全量回归**:
  - 生成并接入 `nature/bush-winter.png`、`nature/forage-herb.png`、`farm/machine_0..6.png` 与 `mine/weapon_0..11.png`（共 21 枚），全量更新 [Art.gd](project/Art.gd) 的 `plant()` / `machine()` / `mine_weapon()`；完成冬雪与村落矿洞 Metal 实机重拍（`v090-03-winter-snow.png`、`01-home-farm-prompt.png`、`06-mine-torchlight.png`）。
  - **C++ CTest 全套**: `44/44 passed`（`22.41 sec`）。
  - **Godot 自动化全套**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures`，`ground_ms=1.2`）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、Metal `test_sale_ui.gd`（`54 checks, 0 failures`）、Metal `test_visual.gd`（`4 captures, 0 failures`）。

# 2026-11-29 生态动态特效、海图与UI模态总览（v1.0.0 – v1.2.0）

- **v1.0.0 (`36826e9`) · 海岸生态动态细节（行人步态、脚印水波、作物/加工机提示、海面反光）**:
  - 在 [WorldView.gd](project/WorldView.gd) 补充 `_npc_motion` 行人步态弹跳与朝向镜像、主角脚印与浅滩水波纹、成熟作物金光闪烁、加工机就绪气泡与轻微上下浮动、分时段海面日光/暮光碎光，并通过 `01` / `03` / `07` / `v090-01` Metal 实机截图核查。
- **v1.1.0 (`7710cfe`) · 潮汐海图总览 (`CoastalMapView`) 与快捷开关**:
  - 新增 [CoastalMapView.gd](project/CoastalMapView.gd) 并接入 [SampleUI.gd](project/SampleUI.gd) 的 `M` 快捷键与 `show_map()` 面板切换；完成 `v110-01-map-overworld.png` / `v110-02-map-indoors.png` Metal 核查，`test_audio_ui.gd`（69/0）与 `test_sale_ui.gd`（54/0）全部通过。
- **v1.2.0（本提交）· UI 模态实机视觉审查与 C++ / Godot 全量回归**:
  - **Metal 实机模态抽检（4/4 通过）**: 核查 `v120-01-bag.png`、`v120-02-pause.png`、`v120-03-skills.png`、`v120-04-map.png`，文字层级、奶油暖框与海图坐标显示正常。
  - **C++ CTest 全套**: `44/44 passed`（`21.86 sec`）。
  - **Godot 自动化全套**: `test_art_contract.gd`（`1061 checks, 0 failures`）、`coastal_village_art/test_village.gd`（`6 checks, 0 failures`）、`test_chicken_motion_reader.gd`（`62 checks, 0 failures`）、`test_farm_layout_and_skills.gd`（`33 checks, 0 failures`，`ground_ms=1.2`，0 ObjectDB leaks）、`test_mining.gd`（`739 checks, 7373 steps, 0 failures`）、`test_farming.gd`（`2413 checks, 16954 steps, 28 crops, 0 failures`）、`test_audio_ui.gd`（`69 checks, 0 failures`）、`test_progress_safety.gd`（`92 checks, 0 failures`）、Metal `test_sale_ui.gd`（`54 checks, 0 failures`）、Metal `test_visual.gd`（`4 captures, 0 failures`）。

# 2026-11-28 递归视觉/立绘/四季生态深化与全量复验（v0.7.0 – v0.9.0）

- **v0.7.0 (`0f65faf`) · 遗留道具替换、无缝海陆边缘延伸、南湖浪花修正与生态动态**:
  - 生成并导入 `godot-rebuild/project/assets/art/coastal-unified-v1/props/` 5 项统一道具（`deep-cave.png`、`desert-palm.png`、`travel-cart.png`、`tidal-rock.png`、`kelp-rack.png`），经 [Art.gd](project/Art.gd) 接入矿车锁封木栓、采石场界桩、睡莲与荷花点缀。
  - 在 [WorldView.gd](project/WorldView.gd) 补齐 `0..640×0..360` 四周海洋三层波带、沙滩、海堤石线与四季草地外延；修正南湖（`lake == true`）不再误绘河口白浪条；补充东山矿车枕木铁轨、渔船轻晃、炊烟袅袅与平滑萤火虫光晕。
- **v0.8.0 (`5d94b10`) · 64px 高清村民半身立绘（对话侧边栏与手账名录）**:
  - `Art.gd::npc_portrait(id)` 裁切村民上半身半身像并量化为居中 `64×64` 立绘纹理；`WorldView.gd::portrait(id)` 与 [Main.gd](project/Main.gd) 将其注入 [SampleUI.gd](project/SampleUI.gd)，在 `show_dialog()` 左侧显示独立镶边立绘牌（保持既有对话按键与文本排版区不变）并同步升级手账名录人物立绘。
- **v0.9.0（本提交）· 四季/风雨实机核查与全套回归同步**:
  - 在 Apple M4 Metal 实机抓取并逐张目检夏暮萤火、金秋落叶、冬日飘雪海堤积雪及雨天涟漪 4 组截图，全部构图/过渡/HUD 对比度正常。

## 当前已核实结果（v0.9.0 代码定稿后重跑）

- **C++ Core / Geometry / Art CTest**：`44/44 passed`（100% 通过，`37.10s`，`build-ctest` 已清理）。
- **Godot Headless & Metal 专项**：
  - `test_art_contract.gd`：`1061 checks, 0 failures`
  - `coastal_village_art/test_village.gd`：`6 checks, 0 failures`
  - `test_chicken_motion_reader.gd`：`62 checks, 0 failures`
  - `test_farm_layout_and_skills.gd`：`33 checks, 0 failures`（`ground_ms=1.1`，无 ObjectDB 泄漏）
  - `test_mining.gd`：`739 checks, 7373 steps, 0 failures`
  - `test_farming.gd`：`2413 checks, 16954 steps, 28 crops, 0 failures`
  - `test_audio_ui.gd`：`69 checks, 0 failures`
  - `test_progress_safety.gd`：`92 checks, 0 failures`（`MOC_PROGRESS_PHASE=suite`）
  - `test_sale_ui.gd`（Metal）：`54 checks, 0 failures`
  - `test_visual.gd`（Metal）：`4 captures, 0 failures`（晴/雨昼夜）
- **既有外部/历史基线脚本记录（未修改冻结源码或配置）**：
  - `test_social_dialog_ui.gd` 因内置旧 `Content.cpp` 哈希锁（期望 `0a16fd9…`，当前 `Content.cpp` 为 `32b58d3…`）提前退出；`test_seasons_journal.gd` 因既有密函/图鉴前置锁记录 47 项非 UI 失败（四季截图均正常生成）；`test_ui_flow.gd` 与 `test_husbandry_art.gd` 既有说明见下节 `v0.6.0` 记录。

---

# 2026-11-28 路网重构、全量像素美术统一与室内/HUD 打磨（v0.2.0 – v0.6.0）

- **v0.2.0 (`ee6b731`) · 城镇路网重构与五区广场**: `src/CoastalGeometry.inc` 与 `godot-rebuild/project/WorldView.gd` 将海滨村主干道与支线重构为 41 段直交规划路网（含 `main_street`、`sea_boardwalk`、`harbor_work_yard`、`civic_street`、`east_avenue` 等），并新增港口码头石板广场、镇中广场与荒滩车站广场及矿洞/采石场碎石铺装。
- **v0.3.0 (`82e9391`) · 主角四向动画与 28 名村民立绘统一**: 在 `godot-rebuild/project/assets/art/coastal-unified-v1/chars/` 生成并校准 `player.png`（`1240×1200` 4×4 行走序列）及 `npc_0.png`–`npc_27.png`，接入 `Art.gd` Lanczos 像素量化与脚底对齐流水线。
- **v0.4.0 (`452a3df`) · 四季草木、地标道具、冬日海堤积雪与平滑径向光晕**: 新增 `nature/` 6 项四季树/灌木及 `props/` 8 项地标（矿洞入口、巴士、告示牌、路灯、小船、稻草人、矿车、采石场石簇）；`Art.gd::draw_coastal_dike` 补齐冬季海堤冠顶积雪；`WorldView.gd` 使用缓存 64×64 `_glow_tex` 替代同心圆夜晚窗灯、路灯与矿洞火把光晕。
- **v0.5.0 (`6959553`) · 全 10 间室内主题、3 生物群系矿洞与荒滩沙漠**: 保留 Core 房间与互动锚点不变，为 `home`、`shop`、`saloon`、`museum`、`smith`、`hall`、`joja`、`coop`、`barn`、`greenhouse` 绘制独立地板/墙面/陈设与采光；扩展 `mine` 浅层海蚀窟/中层寒晶/深层黑曜岩熔岩与 `skull` 砂岩群系及 `desert` 沙丘台阶与全屏外缘背景。
- **v0.6.0（本提交）· HUD 可读性打磨与测试泄漏清理**: `SampleUI.gd` 为底栏操作提示与快捷栏物名加装半透明深木色胶囊底衬，并将原被手账按钮遮挡的 `_scene_name` 迁入汐位牌旁的 `_scene_pill`；`AudioDirector.gd::shutdown()` 与 `test_farm_layout_and_skills.gd` 释放音频缓冲引用，消除退出时 4 个 ObjectDB 泄漏警告。

## 当前已核实结果（v0.6.0 代码后重跑）

- **C++ Core / Art / Geometry CTest**：`44/44 passed`（100% 通过，`41.39s`，`build-ctest` 已清理；含 `geometry`、`coastal_world`、`art` 等全部 44 项）。
- **Godot Headless & Metal 专项**：
  - `test_art_contract.gd`：`1061 checks, 0 failures`
  - `coastal_village_art/test_village.gd`：`6 checks, 0 failures`
  - `test_chicken_motion_reader.gd`：`62 checks, 0 failures`
  - `test_farm_layout_and_skills.gd`：`33 checks, 0 failures`（`ground_ms=1.1`，无 ObjectDB 泄漏警告）
  - `test_mining.gd`：`739 checks, 7373 steps, 0 failures`
  - `test_farming.gd`：`2413 checks, 16954 steps, 28 crops, 0 failures`
  - `test_audio_ui.gd`：`69 checks, 0 failures`
  - `test_progress_safety.gd`：`92 checks, 0 failures`（`MOC_PROGRESS_PHASE=suite`）
  - `test_sale_ui.gd`（Metal）：`54 checks, 0 failures`
  - `test_visual.gd`（Metal）：`4 captures, 0 failures`（昼/夜/晴/雨）
- **已知既有基线范围说明（未改动冻结资源）**：
  - `test_ui_flow.gd` 中仅 `Trade explanation overlaps sale buttons` 1 项失败（其余步行、对话、存读档与截图流程均完成；该旧断言仍检查 `_trade_summary` 而非已滚动包装后的 `_trade_scroll`，新版 `test_sale_ui.gd` 54/0 覆盖滚动交易框）。
  - `test_husbandry_art.gd` 保留既有海滨布局 `coop` 门点差异（`577 checks, 4 failures`，因冻结 `livestock-v1/regions.json` 仍按旧陆地农舍坐标断言，未触碰冻结原图/JSON）。

---

# 2026-11-10 起钓前提示正式交付

当前已安装20261110.9，生产为c8ea2a2（698主流程+UI152字体位置窄修），PCK6c1ac73f6935b3a5ed2c6c0861338da0c59defb96fc474ac4b7a2a01760bb9f0。独立45/0、实际.7新live27/modal11（末清理最终28/12）、旧Main183/quit11与P1 92/17/14/8/early4按各自范围保留；正常新档七阶段109/21图后发现小字，.8定向字号34/6图最终通过。字体包检直接使用实际PCK导入FontFile的数据，原空ENV错误保留，未依赖源字体或过滤诊断。

正式.9与.8全157资源/338来源精确比较：仅profile与本次root node_id（675字节499..502），UID69条逐字同、ECFG19字段另18同；必要实际资源105、字体长文117、Main字体/图标/退出17和实际安装启动器4项通过，后者真实512.941ms清理、exit0/无诊断/严格签名0。验证入口后继a8ea只登记两项Main测试，实际只跑precast_partial（11/27），不冒完整normal/quick通过。完整证据范围见 [起钓前提示交付记录](FISHING_PRECAST_DELIVERY_20261110.md)。

以下均为旧版本当时的范围和结果。

# 2026-11-10 选饵与双钩正式交付（历史）

当前已安装20261110.6，生产来源8590ee48；正式PCK为1a544db2d9b95c54f76edbc74c3a5ea019c6a7422be7a06f53ae11016986f64c。源码、.4选饵候选、.5双钩修订、.6正式profile及安装后的实际启动器分开记录。旧.4两钩空图和退出检查计数配置拒绝均保留；修复后.5实际12图/74项定向通过，不删除原红。

实际.4必要12组验证与独立61项输入证据按原范围保留；.5仅Art4行/两PNG等7文件增量，复用未变逻辑，实际钩资源12/共享图标与退出14/资源105及profile157通过。正式.6核全157资源、19项二进制配置与UID缓存，精确差分仅profile和根node_id；正式资源/钩/共享Main退出通过，实际安装启动器4项通过、退出0、严格签名0、真实音频清理514.755ms，正式玩家文件保护前后一致。来源、哈希和不作的结论见 [选饵版交付记录](FISHING_V2_DELIVERY_20261110.md)。这些结果不等于完整后端重跑、OS原生输入、真人或设备听感验收。

以下均为对应旧版当时的范围和结果。

# 2026-11-10 基础钓鱼正式版交付（历史）

当前正式安装版本为20261110.3，PCK为8fa1e928…；实际启动器→Main的隔离数据启动/退出已验。`.1`旧终态提示红、`.2`修复候选实际窗口、`.3`正式profile与安装验证分别保留，不合并成一个虚构全绿结果。完整索引见 [钓鱼交付记录](FISHING_DELIVERY_20261110.md)。原始P1音频清理警告由正式测试维护修复，完整客户端验证注册了钓鱼与提示；发布副本另由macOS自带Bash3.2完整客户端入口实际运行23组全部通过，代码输入起止稳定；这不等于整个游戏或全部原生/图形套件完成。

以下为历史版本的原范围与结果；与当前版本不一致的“尚未安装/未验证”描述仅指当时时点。

# 2026-11-08 统一候选与代码收尾

当前源码、实际 `.7` / `.8` 候选、P1 历史交付是不同验证对象。最新证据和范围见 [统一收尾记录](UNIFIED_CLOSEOUT_20261108.md)。`.8` 已通过受影响实际窗口和必要包检查；本次仅合代码，未导出/安装正式 `.9`。完整注册套件未在最终统一版本全量完成，不能将分段通过写成整套全绿。源码原 P1 测试 92/0 但出现 4 个 ObjectDB 泄漏，与实际包使用明确音频清理的控制器 92/0、清洁退出分别保留；旧 native discard 仍延期，真人游玩和长段听感未验收。

以下为各历史版本原有验收记录，版本号及 scope 不迁移到新包。

# M3棚舍客户端集成 · headless候选已冻结

基线完整M2候选46501d5；原M3阶段独立测试仅适用于原来源。本树Core/Bridge/Auto/Play/WorldPlay/Glyphs八文件与Core负责人权威并集逐字节相同，来源`husbandry-phase-20261108/m3-m2-handoff-20261108.json`。Main保持M2 `cc04aada`，未凑新增专用分发；UI a6b758a2、Art/WorldView与13农牧资源按冻结来源迁入。本树独立Release GDExtension库SHA256 `a81ca60c04a3dd8ade48c8571df0e1d3dea9c9fcd42234f65b3cfbcc69ee8931`，不能把来源库712bd9当本树已运行库。

- Debug CTest **21/21，29.97秒**；Release **21/21，12.14秒**，保留原18项并加husbandry/husbandry_save/incubation_phase。编译、CTest日志在本地独立输出，非CI证明。
- 真实Main专项 **304/0、1691移动步**，正常268项+显式合法Core fixture36项。移动为公开Bridge路径命令，E/Enter经过生产Main输入，非WASD/OS鼠标/真人。正常蛋奶出货、次日照料产出、两日孵化、出壳后照料再产出和HUD已验。各次保存往返均以独立Bridge明确load成功对照关键状态，再经合法移动确认差异后由Main load恢复；Q取消为Main输入+控制器选择，不扩称原生guard焦点。
- 合法fixture段与正常路线分开：满包保留全部状态及可收产物、一格空间正控、错误材料/容量拒绝、自动喂食器实际E。旧205原地读取检查不足，已由268增强版和304最终版替代；早期await解析错误/错误牛产出预期均保留为调试失败，不计通过。
- 原样正式棚舍Bridge **1260/0**（正常1041、fixture219、923步），孵化Bridge **2418/0**（正常166、fixture2252），Art **637/0**（单idle，非完整动画），UI **67/0**。Art首次exit2为未预建输出目录，建立目录后原脚本通过；未放宽断言。
- M2常规Bridge **96/0、329步**，外部九组投影本轮未提供，不称160；P1 suite **92/0**、独立保存/读取/启动关闭 **17/14/8**，各进程exit0。以上运行日志无ERROR/WARNING；UI/Main与P1存储保护保持。

verify注册Main/Art/UI并明确外部Bridge/孵化fixture输入，未提供时not_run，不依赖开发者.cache；原冻结测试SHA保留。当前只headless，三尺寸窗口、独立关键复验及新App/PCK仍待排期，未宣称完整放牧或真人体验通过。未混入音频、售卖/社交或tree9可选修复。最终manifest与原始证据保存在独立本地输出；测试绿只证明上述范围。

---

# P1交付验收：启动、覆盖保存与退出保护

记录日期：2026-11-07至2026-11-08。本节对应根目录P1进度保护交付，App构建版本为 **20261108.1**，源码、实际PCK及正常启动器关键路径验收已收齐；下方矿洞版本20261107.3仅为历史已交付版本。睡前Core/Bridge和棚舍隔离候选不混入本轮。生产写入范围与排班以`agent.md`为准。

## 行为与证据边界

已有记录先选择继续或开始新生活；新生活仅重置内存，首次替换旧记录需明确确认。覆盖许可由Bridge持有并绑定槽位／会话；成功保存并读取核验后消费许可，普通写入失败保留待重试的token。取消、新会话、成功加载或路径变更清除待确认状态；确认期间旧记录变化会使许可失效，未知或过期token不能提交。进入游戏后的Q和窗口关闭统一提供保存、放弃和取消；保存失败继续留在游戏，取消恢复原模态与焦点。最终Main另有全局Q和`_quitting`终止状态门禁，早于这些修改的结果不替代最终候选证据。

## 当前已核查的结果

- 原生Debug **15/15（13.23秒）**、Release **15/15（7.66秒）**；日志分别为`.cache/progress-core-debug.log`、`.cache/progress-core-release.log`。这是对应Core回归，不证明Godot窗口或PCK。
- `.cache/progress-focused/`保留Bridge **950步**、兼容 **3045**、移动 **1794检查/869步**、素材 **1061**、四季手账 **447检查/1427步**、农场 **2386检查/15897步/28作物**、矿洞 **733检查/7132步**、矿洞UI **44检查**，均0失败。这些日志未附完整起止源码manifest，作为已运行记录保留，不自动声称最终P1候选全套通过。
- QA权威headless目录：`docs/player-experience/20261107/progress-safety-20261107-235302-827269/`。suite **87/0**，独立save/reopen/startup-close进程 **17/0、14/0、8/0**，三个进程PID不同。`suite-candidate.json`和各阶段candidate记录验证前后哈希一致；Main为`c7019d7d23dfb66529b18c85bc001db5b5583873c58e7574a8eb111696d3ca1f`，QA脚本为`c33b16fe731dfae17aa389ff28cf431d56188175f7427f8b3920cb247628c235`。跨进程退出阶段包含终止状态重复命令拒绝；startup-close阶段是合成WM通知。
- QA最终窗口目录：`docs/player-experience/20261107/window-progress-final/`，**151检查/0失败**，21张原图，包含960×540、1280×720、1920×1080及长错误正文滚后图。`before.json`/`after.json`记录Main、UI、动态库与当时QA脚本哈希一致；Main与上述一致，窗口QA脚本为`bc0519211e49ff67c3859f65821cf85da39698b99902677c8a96d14ce5935b05`，区别于后续补充终止断言的headless脚本。布局fixture仅证明布局、可滚动及按钮可见，不冒称实际长错误已自然触发。现有滚后图仅PageDown两次并确认scroll>0，尚无正文结束标记或到末尾证明；该阶段缺少的三尺寸正文末尾与真实expired尾字证明已由下节QA强化复验补齐，不据此判断产品无法滚到底。
- QA已报告真实原生WM关闭、重复关闭、背包取消、保存退出和写失败回退的CUA证据。与统一源码套件分开记录；最终原生WM复验和PCK独立结果见下节，本节不以合成通知或截图替代这些门槛。

## P1最终源码定向复验（2026-11-08）

QA权威补充目录为`docs/player-experience/20261107/tail-and-native-20261108/`，`result.json`记录 **179项视觉检查/0失败**。三尺寸均通过真实expired提示尾字“保存。”、明确标记QA-END的长文布局夹具末尾、PageDown至max-page、可见区域断言及目检。该补充完成了前述151项结果尚缺的末尾证明；长文夹具仍只算布局契约，未冒称自然发生的真实超长错误。

最终CUA原生macOS关闭覆盖startup、gameplay-save及写失败后的取消／显式放弃，观测终止且对应进程确已退出。候选Main/UI/Bridge/dylib哈希与83d496e产品基线一致；QA脚本为`6d371b11a9343b84ca44aabbed9c247e87def5be4eea8bde10ad6688ae97cc27`。早期observer timeout和目标流程前关闭的setup运行在result中明确排除，不当作通过，也不列为当前未决产品缺陷。

P1源码门槛由此收齐。主程序已完成目标版本20261108.1打包，身份记录位于`.cache/progress-delivery-20261108/package-proof.json`与`runtime-source-manifest.json`：App为`~/Applications/潮间带·海风新章.app`，ZIP为同目录`潮间带·海风新章.zip`；PCK为61,565,648字节，SHA256 `26c411576f085347ceaebb9d275f43bbe74ae158004229f3d9b554f9769c1de0`，ZIP SHA256 `f1c60e35d0bcf2799ab0bc8b2944dcc7f5192969add63c02155eecdb5febac76`。深度strict签名校验退出0，实际launcher隔离启动／截图／退出输出MOC_CAPTURE_OK，未创建正常用户存档。

包内扩展SHA256为`4d94b30032bea3506d693f7c62377c88c77e75c3e17b1e8a4a40944cc6bbc2ca`，与源码库`296cd176…`的差异来自打包后重签，不能直接以含签名字节不等判定payload变化；来源与重签说明见package-proof。实际PCK保存保护与正常安装应用关键路径已通过，见下节包后验收证据。后续M2睡前功能在独立树接线，不混入这份纯P1源码／包证据。

## 实际PCK与正常安装应用验收（2026-11-08）

权威结果为`docs/player-experience/20261107/package-20261108.1/result.json`，状态`critical_package_paths_passed`，包体起止哈希一致、前台已释放。实际安装应用的Intertidal/Godot执行文件及PCK完成 **92项headless、179项visual、独立保存／恢复／启动关闭17/14/8项**，均0失败；三尺寸正文末尾与真实expired尾字证据分别保留，长文夹具仍只证明布局。

`normal-launcher/result.json`另以正常Intertidal启动器、默认Main及CUA原生输入验证7条关键路径：新生活保留旧槽、默认Enter取消覆盖、显式Tab/Enter确认覆盖、原生关闭后取消保进程与文件、原生保存退出、另一正常OS进程继续且不重写、显式原生放弃保持旧槽。两次正常进程均实际退出0，不用外部测试脚本冒称正常启动器流程；`launcher-args/launcher-args-result.json`核对隔离用户参数确实到达Main且未触及正常用户槽。

包后结果仅证明P1已识别的进度丢失缺陷与这些关键场景，不宣称所有玩法／所有UI上下文、真人可用性或游戏乐趣均已验。UX-03售卖、UX-04结算与UX-05睡前机会仍是后续范围，M2不得引用此纯P1包作为睡前交付证据。

## 统一编排与完整项目后续

`godot-rebuild/tools/verify_sample.sh`新增P1 suite及三个独立OS进程阶段，检查子进程退出、结果JSON、失败标记和候选哈希；窗口阶段仍串行执行。所有Main测试在进入场景树之前选择独立绝对存档路径，不回退到真实用户槽。脚本输出构建／导入及各专项日志、源码／动态库起止manifest和`verification-result.json`；有源码或动态库漂移不得作为冻结候选通过。原有8类扩展回归及窗口流程保留。

本次统一验证已完成，脚本退出0并输出`GODOT_SAMPLE_VERIFIED`。原始输出目录为`/private/tmp/moc-p1-unified-20261107-client-final`；日志、manifest、结果JSON及截图逐文件SHA256校验后归档至`.cache/progress-unified-client-20261107/`，`archive-hashes.json`保留原始路径和校验值。

- P1 headless **87检查/0失败**，独立保存／恢复／启动关闭进程分别 **17/0、14/0、8/0**，PID为38283、38287、38387；P1真实窗口 **151检查/0失败**。该次窗口长正文仅证明可滚动及按钮可见，正文末尾由上述独立QA和包后结果补齐。
- 既有headless回归全部通过：Bridge **950步**、兼容 **3045**、移动 **1794检查/869步**、素材 **1061**、四季手账 **447检查/1427步**、农场 **2386检查/15897步/28作物**、矿洞 **733检查/7132步**、矿洞UI **44检查**，全部0失败。
- 真实窗口回归全部通过：键鼠闭环 **0失败/9109毫秒**，晴雨昼夜 **4图/0失败**；移动 **1794检查/869步**、四季手账 **463检查/1427步**、农场 **2822检查/15897步/28作物**、矿洞 **757检查/7132步**、矿洞UI **86检查**，全部0失败。图片导出与逐张目检分开，不将所有导出图称为本轮重新美术审核。
- `source-before.json`与`candidate-before.json`确认构建／导入未改变输入源码；`candidate-before.json`与`candidate-after.json`绑定的243个输入文件、Git HEAD和Godot引擎哈希一致，扩展SHA256前后均为`296cd176c7d9ba01bead4555585425fb5bef8c85f6c968bdd6693a571523f7e9`。`verification-result.json`记录exit_code=0、窗口已执行及全部22份日志的哈希；日志扫描无ERROR/WARNING或失败标记。

脚本`bash -n`与5段内嵌Python编译检查、`git diff --check`通过。前台已释放；最终原生WM关闭与正文末尾的补充结果见上节独立QA证据，不由本次统一套件替代；实际PCK、应用签名及启动／退出的独立结果已收齐，20261108.1可按本节关键路径范围交付；不据P1结果宣告全游戏迁移完成。历史无效调试记录保留其原分类，不作为当前未决产品缺陷。

以下保留M1矿洞交付及更早版本的独立历史证据。

---

# 本轮验收：潮窟探索、怪物行动与战斗故事

验证日期：2026-11-07。目标版本20261107.3。官方Godot4.7.2 / Apple M4 / macOS26.5.2；沿用同一个C++ Core。当前完整游戏目标仍active，这里记录本轮矿洞的实际范围。

- 接入主街潮窟入口、120层真实生成/采矿、每五层记录的升降梯、真实地面出口、装备/生命状态和第三段铜矿委托。第三段在告示板交付，不要求额外回到老陈面前。
- Core为12种怪物提供巡游、发现后追击、带可躲避落点的蓄力攻击；保留原近战反击规则，避免与AI同时叠加一击。重伤且存活时仅判定一次0.5%逃跑，逃跑中受非致命追击不再反击，逃走不发击败奖励，追杀或锤击溅射致死各结算一次；锤击范围限制在目标周围14单位。样板当前只开放镇上潮窟，其余深洞/火山仍待Godot场景迁移，不能把Core的12类测试说成12类在样板都已遇见。
- 8篇原创矿洞见闻随遭遇、战斗、矿层、险情与铜矿委托解锁，战斗卡片不暂停战斗，J可全文重读。手账页带稳定kind/story_id，乱序或追加普通页不会误取剧情。
- 存档升级CHAOjian10，完整保留AI位置/巢穴/生命上限/巡游相位/攻击落点/前摇/冷却/逃跑判定及阶段、玩家攻击冷却和故事位。8/9版读取保持；未知未来版本、缺失/重复/非法字段事务性拒绝。桥接旧场景/新建筑落点恢复仍在候选World完成后一次提交。
- 三张ChatGPT内置工具原创矿物/生物/武器图集原样保留，36个审核裁切区进入共享色板与24px图标；浅/中/深层地色、像素光照、攻击落点和动作反馈同源显示。新档竹矛可从背包R装备。

最终原生Debug **15/15，19.89秒**；Release **15/15，13.24秒**，旧sim/play/stress/playbook/20年auto等13项均保留。新增专项：mine_combat **40,673检查/0失败**，含12类×3矿洞、重伤30%边界、前摇/躲避/护具/救援/击败奖励；20,000个实际Act可逃跑样本87次触发（0.435%）。mine_save **493检查/0失败**，48类非法档均拒绝并保持已有存档态与thought/toasts运行态，真实v8语法、完整v9和每个v10字段精确往返通过。

统一Godot验证输出GODOT_SAMPLE_VERIFIED，16份最终日志无ERROR/WARNING：

- 桥接950步、兼容3045检查、移动headless/窗口各1794检查869步、素材1061检查，全部0失败。
- 四季与手账447/463检查，各1427步；农场2386/2822检查，各15897步、28种作物，全部0失败。原流程断言没有删减。
- 矿洞headless **733检查**、窗口 **757检查**，各7132步，0失败：普通走路/交互完成三段委托、真实怪物主动攻击/躲避/击败、采铜、存读档、连续攻击冷却与防读档连击、120层逐层探索、全部停靠层与真实出井。未注入物品、金钱、时钟、生命、矿层或站位。剧情页乱序夹具仅测试展示身份，不修改Core进度。
- 矿洞UI最终使用实际PCK运行，headless44/窗口86检查，0失败；统一流水线时点的窗口计数为66，随后仅增强外部测试脚本，生产资源保持相同。真实走路遭遇、生命同步、模态时钟/怪物暂停、R装备、在960/1280/1920三个实际窗口尺寸下，点击可见文字控件内缩3px区域，通过真实viewport press/release创建路径，再经Main实际physics走到点击世界坐标，三次分别58/12/12步，目标与实到坐标一致；同时布局通过。电梯26停靠层的layout-fixture图只验证布局；实际120层解锁见mining流程与mine-elevator图。
- 真实键鼠UI闭环0失败（9.306秒），晴/雨/昼/夜4种实机渲染0失败。修复新提示条内部Control截住地图鼠标的回归，保留原点击测试断言。

58张本轮真实截图纳入shots，含22张新矿洞/装备/布局图；逐张目检新图。美术复核发现前景怪物遮住玩家，按最小冻结例外复用已有前景淡化规则，保持脚底排序与实际位置；该修复后再跑素材、真实窗口移动/矿洞/UI并更新对应图。普通短提示为固定高度，完整矿洞故事可在手账阅读；长结果全文入口另列下一轮UI工作，不宣称所有极长提示都能在窄条完整显示。FusionPixel检查当前1231个非空白字形，缺字0。

本机应用与ZIP的CFBundleVersion为20261107.3，交付路径codesign深度严格验证通过，旧版保留备份。实际PCK：素材1061检查、矿洞757检查/7132步、农场2822检查/15897步/28作物、矿洞UI44/86检查，全部0失败；普通启动/主街与背包截图/正常退出输出MOC_CAPTURE_OK。PCK SHA256：`9d37438a003c509ce57e16f6fbaf4f8e525a79261b37933935a9c2defd55ffe0`；源文件逐一哈希与交付证明保存在verification。当前BundleShortVersion仍0.1，构建版本为上述日期版本；最低macOS26.0与本机签名样板的边界不变。提交合并信息完成后记录于交付证明。本轮只接通镇上潮窟，畜牧/果树/暖棚、其余地图、完整社交/节日/后期等仍按agent.md继续推进。

以下保留已交付农场版本证据。

# Godot 样板更新：四季农场经营与手作加工

验证日期：2026-11-07。版本20261107.2。Apple M4 / macOS26.5.2 arm64；官方Godot4.7.2 + 固定godot-cpp4.5 API基线。完整游戏目标仍在推进，本轮接通样板农场、种苗补货、工作台及户外加工；前版四季、手账、故事与移动回归继续执行。

## 本轮实现与逻辑修复

- 48格菜畦接入真实翻地、选择种苗、播种、施肥、浇水、成长、品质收获与出货。生长天数/成熟、水分、肥料和下一步操作都来自Core；未耕地保持自然地表，只有当前可交互格显示角标。28种季节作物逐季可买、可种、可收，保留夏季水稻、冬季甜菜与额外古代水果/星之果实的原有数据和获取规则。
- 每周货郎用同一个Core函数提供预览和成交，优先出售缺少的品种；界面列出当季7种作物、实际持种数、生长期、当前报价与零钱。交易仍检查地点、日期、钱和背包容量；没有远程购买或复制一套种苗规则。
- 家中工作台按Core完整制作表显示材料/现有数量和可用按钮。院落六类机具使用原创图片、放置预览、加工/成品标识及状态提示；空机位是可查看真实配方的建造图牌，回家制作后带来放置。新增固定点移开家门；旧档已放机具仍按保存坐标显示和交互。
- 实际修复：成熟提示原先一律按第3天判断，与作物所需成长不符；重复施肥/安潮灌会误落到浇水或收获；收获后生长激素状态没有清除；重复扎稻草人会再耗材料；普通商店批量出售会卖掉26种非起始种苗。新增回归在旧行为上复现后修复；旧版play、sim、stress等断言不削弱。
- 新增三张ChatGPT内置生成原稿：30种作物、9件农具/种苗担/稻草人、15件机具/加工品；源PNG保持不变，尺寸、提示规格和SHA256保留。运行时使用54个审核整物件裁切框，解决均分切图截根和带入邻格碎片，再统一原生像素、色板与硬alpha。
- 窗口测试把无限等待绘制信号改为提交真实帧并在有限帧内核验。鼠标按下/松开在同一帧通过真实GUI链路派发，避免桌面光标在窗外时原生退出通知打断测试点击；完整保留原断言。输入测试在启动、窗口多尺寸检查后、行走前请求真实OS窗口前台，并核对实际焦点及正式通知状态，不直接改Main的焦点变量。
- 首次空缓存导入在多字体并行导入阶段复现引擎WorkerThread崩溃，字体字节与Git一致且FontTools解析正常；项目设置顺序导入后47项素材完整导入通过。该设置来自[官方ProjectSettings文档](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-editor-import-use-multiple-threads)，与[已确认的多字体导入问题](https://github.com/godotengine/godot/issues/111039)对应。

## 本轮验证

- Core Debug CTest **13/13通过（57.42秒）**，Release **13/13通过（182.73秒）**。保留旧sim/play/stress/playbook/auto等全部断言，新增种苗保留、施肥/洒水器防误操作、真实成熟提示、草人幂等、六种机具图牌→放置→交互及家门回归。
- 全新本地构建完成原生Core/扩展初态对照，桥接950步、兼容3045检查、移动headless和窗口各1794检查/869步、素材845检查，全部0失败。移动仍覆盖原有多帧率、墙角、路点、近点、失焦、镜头相位及旧档恢复。
- 四季与手账：headless439检查、真实窗口455检查，各1427步、0失败；原剧情、跨年和赠礼回忆断言保留，窗口多出的检查用于核验实际完成绘制。
- 新农场完整流程：headless **2386检查**，真实窗口及交付PCK各 **2822检查 / 15897步 / 28作物 / 0失败**。只用正常寻路/移动、真实E/鼠标工作台与货郎、床铺睡眠及原有存读档API；未注入物品、钱、日期、成长或站位。验证了四季7+7+7+7种真实买种/种植/收获、错季不扣资源、成熟与加工存读档、忙碌机具保留原料、收取成品，以及带品质的精确次晨结算。
- 真实键鼠UI闭环0失败（9.004秒），包括24槽交换元数据、手账鼠标切栏、场景行走、对话赠礼、交易、暂停/存读档和960×540/1920×1080背包；晴/雨/昼/夜4种真实渲染0失败。最终统一脚本退出0并输出GODOT_SAMPLE_VERIFIED，全部最终日志无ERROR/WARNING。
- 本轮36张实机图（原21张更新、15张新增农场图）已纳入shots；逐张目检15张新图，并检查大小窗口背包等既有画面。原稿裁切完整、图标与物品对应、四季一致、中文无乱码；不据此声称未迁移地区的全局美术完成。
- 本机应用 **20261107.2** 与ZIP已更新，上一版保留备份；交付路径深度严格签名验证通过。实际PCK农场回归2822检查0失败，独立正常启动/主街及背包截图/退出输出MOC_CAPTURE_OK；最低macOS按二进制检测为26.0，本机ad-hoc签名及Apple Silicon样板的发布边界保持。
- FusionPixel覆盖Godot四个GDScript、桥接及Core内容/目录/配方/世界相关源码的1291个非空白字符，缺字0。三张源图尺寸/哈希和54个边界均通过检查。

本轮开发目录已从Documents转到 `~/Developer/MidOfChaos-Godot`，工具链位于相邻的 `MidOfChaos-toolchain`。旧副本的iCloud占位导入配置实际读取超时，导致一次兼容测试无法加载字体及一次打包中断；未把这些失败算作通过。29个未提交文件先独立备份并逐字节校验，再应用到同一基线8905129的新本地副本，原目录和用户存档保留。C++ Debug/Release全套验证在迁移前完成，Core文件经过校验保持一致；Godot扩展在新目录重新构建和完整验证。

当前还需继续接入矿洞与第三段故事，以及畜牧、果树、暖棚、其余地图、完整社交/节日/后期界面等既定范围。农场基础循环通过不能代替完整游戏验收，长期目标继续进行。

以下保留20261107.1的已交付证据，避免将历史验证与本轮混为一谈。

# 前版证据：四季环境、手账与剧情闭环

验证日期：2026-11-07。版本20261107.1。Apple M4 / macOS26.5.2 arm64；官方Godot4.7.2 + 固定godot-cpp4.5 API基线。长期完整游戏目标仍在推进，本轮验证覆盖样板区的四季、手账、开篇剧情，以及原有移动与玩法闭环。

## 结果

- 画面按用户指定的《星露谷物语》方向重做为明亮16-bit像素：草绿/麦黄/土棕/蓝水，新增原创建筑、植被、家具、村民和四方向行走帧；木框UI与Fusion Pixel中文像素字体统一。
- 图像生成使用ChatGPT内置工具，四张新图集保留原稿与提示规格。小尺寸像素、共享色板、硬alpha与固定帧脚底在Art层统一，不以缩放高密度插画作为最终角色动画。
- 角色与镜头直接复用同一个半世界单位圆整方法；所有行走帧使用24×28画布，脚底线不随帧裁边改变。
- 新增夏、秋、冬三张原创环境图集与村长形象。Core日历驱动地面、屋顶、树冠和灌木；缓存同时考虑种子和季节，跨年重新生成相同春景。冬季保留海岸沙地与清理过的土路，不把海面变成可走冰面。
- J或HUD按钮可打开外婆手账，包含独立信件与22篇不重复正文、已认识乡邻的关系/生日/送礼余次/已触发回忆，以及只读委托进展；家中桌边也能打开。未解锁页隐藏内容，不预先剧透。
- 村长原Core日程接入可见与交互名单；前两段主线可通过告示板接取、拜访村长、赶海采海星和回板交付跑通。奖励只发一次，进度/解锁/回忆沿用原存档格式保存。
- 修复手账重复标题与C++字符串转Variant导致的中文/分隔符乱码，未改动原有存档结构或日历规则。

## 移动问题与回归

原实现已实际复现：长点击路线逐路点空停9次，终点误差1.90单位；1.5单位内点击不移动；失焦后按键残留且继续走0.8单位。修复后空停0次、准确到达近点和长路线，失焦停止并清旧路径。

- `test_movement.gd`：headless与真实OpenGL各 **1794 checks / 869 steps / 0失败**。覆盖20/60/120Hz、普通/疲劳/船/食物速度、墙角连续碰撞及沿墙滑动、失效路径有限重规划、键盘中断、两类失焦和旧档站位恢复。
- 镜头相位逐物理帧检查横/竖/斜向实际移动、四边界过渡与viewport变换，跟随区渲染脚底相对镜头恒为(0,10)。额外48个实际绘制帧取证，0失败，未以静止人物代替移动检查。
- 合法旧档落在新增建筑底座时，仅在候选World内寻找最近安全点后提交，失败保持当前世界；普通位置、海中和船位保持原样，库存数量/日期/品质继续保留。

## 整体验证

- 原生World/真实GDExtension初始状态对照通过，完整桥接闭环 **950步 / 0失败**。
- 旧档与控制器状态兼容 **3045检查 / 0失败**。
- 像素材质/动画契约 **449检查 / 0失败**：16帧一致画布与脚底线、真实姿态变化、独立图标尺寸、四季建筑/植物和村长可见内容、共享色板和干净透明边缘。
- 新增季节/手账回归：headless **439检查 / 1427步 / 0失败**，真实OpenGL **447检查 / 1427步 / 0失败**。不注入玩法状态或改档；通过真实走路、互动、送礼、床铺睡眠跨过112天，检查前两段主线、奖励幂等、手账暂停、只读、存读档、跨年后故事/回忆保留，以及新周赠礼余次。
- 真实OpenGL键鼠UI闭环 **0失败，7.53秒**；原断言保留，新增手账HUD与三个栏目的鼠标操作。21张实机图覆盖原13张流程/多尺寸/晴雨昼夜画面，以及四季、跨年春景、手账三个栏目。
- 鼠标回归初期出现刚开背包点击丢失，另有测试窗口失焦导致正确暂停。诊断后让测试等待新界面完成绘制，并通过实际viewport链路投递本地鼠标事件；未直接触发按钮信号，未绕过正式失焦处理。最终统一脚本完整通过。图形测试须在前台桌面按序运行，不能与抢焦点的其他窗口测试并行。
- FusionPixel覆盖当前Godot GDScript、桥接与Core内容/配方/目录源码的1213个非控制字符，缺字0；实际手账标题、正文、乡邻与委托分隔符截图无乱码。最终12/24/36像素字号沿用上一版验证；官方来源/校验/OFL许可证见字体README。
- 重新构建后的C++ Debug CTest **13/13通过，16.03秒**；Release **13/13通过，5.92秒**。包含新增手账标题唯一性断言；未跳过或删弱旧检查。
- 最终统一脚本输出GODOT_SAMPLE_VERIFIED；导入、桥接、移动、素材、兼容、UI、视觉日志无ERROR/WARNING。独立复审未发现新增阻塞。
- 本机应用独立启动/实机截图/正常退出（MOC_CAPTURE_OK）通过，交付路径codesign深度严格验证通过；最低macOS按实际二进制检测为26.0。另用交付应用的PCK与原生扩展实际运行整套季节/剧情测试，**447检查 / 1427步 / 0失败**，确认四季与故事资源已进入交付包。

## 复现与证据

统一命令见README。原始日志保存在忽略的 `verification/` 目录，截图在 `shots/`；CI未自动运行图形窗口测试，本轮图形结果来自这台Mac。应用在 `~/Applications/潮间带·海风新章.app`，另有同名ZIP。当前本机ad-hoc签名样板，完整发行流程另行完成。

样板存档继续使用独立MidOfChaos-Godot-sample目录。外盘SU700本轮恢复识别，但原工程仍在旧分支且agent.md有未提交修改；保留原样，当前开发和打包继续在内盘独立副本进行，没有覆盖外盘文件或旧slot1.txt。

## 完整目标的后续范围

本次交付延续已修复的行走卡顿/抖动与16-bit风格，补齐样板区四季和可操作的剧情/人物记录。其余地图、完整农牧加工/战斗/后期UI、设置、双人、窗口自动游玩，以及其余区域的四季与完整剧情仍需继续迁移和实际验收。第三段故事涉及的矿洞尚未接入本版Godot场景。长期目标保持完整游戏，不以这次样板更新作为完成判定。
