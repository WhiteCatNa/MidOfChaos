# 《潮间带》agent.md — 唯一行动依据

后续所有 agent **先读本文件再动手**。不要另起一份计划、不要缩小目标、不要把星露谷原文系统硬搬成英文名。本文件同时是：完整玩法需求、现状对照、六路并行分工、共享基建锁、验收标准。

更新日期：2026-09-01。以仓库当前工作树为准，不以聊天记忆为准。动手前再扫一遍「进度板」和「文件所有权」。
2026-09-01：游戏开发工程师收口 B 光戒世界效果、E 博物馆分柜/成就列表、S8 守门核对。

---

## 0. 开场必做（每个 agent 每一轮）

1. 读完本文件，确认自己领的是哪一路（A–F）或共享基建（S）。在 §10 认领表填 `进行中 · <短名>`。同一任务只允许一个 agent 改。
2. `git status` + **重新打开磁盘上的源文件**。并行时别人会覆盖你记忆里的版本。尤其是 `Types.hpp` 的 `CropId`、`Play.cpp` 的 `kCrops`。
3. 做完一项：补测试 → 跑 §9 全套命令 → 把该项改成 `已完成`，并写清证据（测试名 / 函数 / 文件）。
4. 共享文件（见 §4）没有轮到你时，**不准改**。需要的枚举/字段写进 §4.3「待 S 合并」，不要直接改 `Types.hpp`。
5. **禁止缩目标。** 日历是 28 天季 / 112 天年。`CropId::COUNT == 31`（28 季节作物 + 古代水果 + 星之果实）。不要删 `Rice`/`Beet` 把每季凑成 6。不要把 `test_sim` / `test_play` / `test_stress` 的旧断言改弱来过关。

主工程是 **C++17 + raylib**，入口 `./build/intertidal`。`godot/` 是旧原型，**不要往 Godot 加玩法**。

---

## 0.1 六路同时开着时怎么活下来

用户会一次开 6 个 agent。已经发生过的事故：`Rice`/`Beet` 被另一路从 `CropId` 和 `kCrops` 里抹掉；`kExtraCropN` 在 22/24 间跳动；巨型作物测写成 `farm[0..8]`（农田是 8 列，格子不连续）；两路同时改 `World.hpp` 同一段声明。

硬规则：

- **动手前再读磁盘。** 不要凭上一轮上下文改。
- **只改自己路的函数和自己的测试块。** 别人加的 `case` / `CHECK` / 作物行一律保留。
- **`Types.hpp` 冻结。** 缺 ID 去 §4.3 排队，等 S 合并。例外：你就是正在做 S 的那一个。
- **巨型 3×3** 必须用 `farm[r * kFarmCols + c]`，禁止 `farm[0]`…`farm[8]` 当九宫格。
- **`CropsInSeason` 必须跳过 `Ancient` 和 `Starfruit`。** 否则夏季会计成 8 或把星之果实算进「每季 7」。
- **`TryGift` 要能从背包任意格拿出 `PreferredGift`。** 只扣快捷栏会让阿强+浮木解锁船的旧测失败。
- **不要新建 `src/play/` 六模块树**（`FarmSim.cpp` / `Dungeon.cpp` 等）。那是被否决的并行计划。现架构就是 `Catalog` + `Play.cpp` 表 + `World.cpp` + `WorldPlay.cpp`。

---

## 1. 产品身份（不可牺牲）

这是海边小镇渔具铺 + 潮汐滩涂的沙盒，不是星露谷换皮。

- 节奏核心仍是 **潮汐**（每天高低潮漂移），不是纯昼夜。
- 文案、地名、NPC、物品名走汉语渔村：蛤蜊、堤坝、潮窟、暖棚、公所、酱窖、潮贸。
- 清单里的系统要 **机制齐全、可玩可测**；名字按潮间带映射（§7），数值和规则按清单。
- 已有循环必须继续绿：赶海、翻石放回、出货箱、铺子、告示板、灯会红线、潮汐预告。
- `test_sim`、`test_play`、`test_stress` 必须保持通过。新系统加新测试，不要删旧断言来「过关」。

画风：正交俯视 16px，南立面朝玩家。禁止等轴菱形屋顶。色板见 `assets/art/STYLE_AUDIT.md`。

---

## 2. 总目标（完成标准）

把下面十章玩法 **全部做到仓库里可玩或可用测试证明**，不能只写文档或只留 TODO。

完成 = 对 §6 每一条：

- 有权威证据（测试断言 / 可调用的 `World` API / 实际交互），并且
- 证据覆盖该条的范围（不能用「种过一种菜」证明「28 种作物」）。

未完成时不要把目标改成「先做子集」。可以分路并行，但成功标准仍是全清单。

**表锁 ≠ 可玩完成。** `CropCount()==28` 只证明目录在。玩家要能在 `Game` 里种、收、看见品质星、用对应面板。下一轮六路的主战场是：**把已证模拟接到手感、日程、节日小游戏、HUD**，而不是重做枚举。

---

## 3. 仓库地图（当前真实架构）

不要按聊天里的旧地图改。下面以 2026-08-29 工作树为准。

| 路径 | 职责 | 谁可以改 |
|------|------|----------|
| `src/Types.hpp` | 常量、枚举、`Flag`/`Flag2`、`ItemId`、`CropId` | **仅 S** |
| `src/Catalog.hpp` `.cpp` | 只读查询：作物季、鱼、博物馆计数、农场类型、武器种类 | S 骨架；各路只追加**自己 ID 段**的查询，不改别人的公式 |
| `src/Play.cpp` | `kCrops` / `kFish` / `CanMarry` / 额外配方名 / 作物中文名 | **极热。** A 改作物行；C 改鱼行；D 改婚姻；E 改配方。同一数组不要两路同时插行 |
| `src/Content.hpp` `.cpp` | 物品名、对话、地点、配方字符串 | 各路按 §4 分段 |
| `src/World.hpp` | `World` 字段与 API 声明 | 只在**自己结构体 / 自己函数声明**末尾追加。禁止重排已有成员 |
| `src/World.cpp` | 日更、存档、交互、NPC、矿层、送礼、结婚 | 按 §4.2 函数所有权 |
| `src/WorldPlay.cpp` | 副业机、钓鱼状态机、公所/潮贸、后期、节日 Act 钩子 | 按 §4.2 |
| `src/Sim.hpp` `.cpp` | 潮汐、天气、售价、海鲜判定 | S + C 可扩 `IsSeafood` |
| `src/Game.cpp` `.hpp` | 输入、面板、HUD | 交互/UI 跟玩法路走，冲突时 **模拟先合、UI 后合** |
| `src/Render.cpp` `.hpp` | 绘制 | 画风与新实体表现 |
| `src/Auto.cpp` `.hpp` | 键 O 全自动 | 不要为了过 `test_auto` 削弱脑子；缺交互就补 `Act` |
| `src/Path.cpp` | 寻路 | 一般不动 |
| `tests/test_sim.cpp` | 回归 | 只 **追加** 自己章节的 CHECK |
| `tests/test_play.cpp` | 走路玩一遍 | 追加新交互覆盖 |
| `tests/test_playbook.cpp` | 十章对照 | 各路追加，禁止删旧 CHECK |
| `tests/test_catalog.cpp` | 计数与规则 | 各路追加 |
| `tests/test_auto.cpp` | 无头自动 | 保持绿 |
| `tests/test_stress.cpp` | 压力 | 保持绿 |
| `CMakeLists.txt` | `SIM_SOURCES` | **仅 S** |
| `assets/` | 像素图 | 画风任务；不要为了占位破坏色板 |

`ItemId` **已经是 `uint16_t`。** 不要改回 `uint8_t`。新编号从原 `COUNT` **只追加、不插入中间**。

`InteractKind` 已超过 63。覆盖测试必须用数组/集合，**禁止 `1ull << k`。**

存档头是 `CHAOjian 8`。再破坏字段时升到 `9`，并在 `Load` 里兼容 8。

日历锁：`kDaysPerSeason = 28`，`kDaysPerYear = 112`。灯会仍是秋 15（绝对日 71）。**禁止改回 21 天季。**

---

## 4. 六路并行 + 共享基建

按下表认领。**禁止抢别人的文件区间。**

六路 = **S + A–F**。用户开 6 个会话时：一人守 S（或 S 已完成后改做自己路的 UI），另外五人各领 A–F；多出来的人去领进度板上仍为 `待领` 的项，或去做 §10.1「可玩深度」。

### 4.1 S — 共享基建（骨架已完成，现为守门）

下列曾经阻塞全员的项 **已经在树里**：

1. `ItemId` → `uint16_t`；`sizeof(ItemId)==2`（`test_playbook`）。
2. `src/Catalog.hpp` / `Catalog.cpp` 已进 `SIM_SOURCES`。
3. `Quality` 四档 + `InvSlot.quality` + `QualityPriceMul` 1 / 1.25 / 1.5 / 2。
4. `FarmTile`：品质、肥、生长激素、洒水器档、巨型。
5. `CropId`：28 季节 + `Ancient` + `Starfruit`，`COUNT==31`。`static_assert` 在 `Types.hpp`。
6. `NpcId` 28；`Scene` 含 Skull / Volcano / Joja / Wizard / Cinema / Island / Sewer 等。
7. 存档 `CHAOjian 8`；品质槽读回有 playbook 覆盖。
8. 旧三套 + playbook / catalog / auto 必须继续绿。

S 现在的工作 **不是重做枚举**，而是：

- 拒绝任何把 `CropId::COUNT` 改回 29、删 `Rice`/`Beet`、把 `kDaysPerSeason` 改成 21 的补丁。
- 合并 §4.3 队列：一次追加一段枚举，跑全套测试，再让各路继续。
- `CMakeLists.txt` 只有 S 改。

`kExtraCropN == 24`（Potato…Beet）。`kSeasonCropN == 28`。`PlantableCropCount() == 30`。

### 4.2 文件所有权（函数级）

| 路 | 玩法章节 | 主改函数 / 文件 | 可追加 | 禁止 |
|----|----------|-----------------|--------|------|
| **A 农场** | 一、种植畜牧副业 | `TickFarmDaily` `ActFarmTile` `TickAnimalsDaily` `InitAnimals` `ApplySprinklers` `TryFormGiantCrops` `GrowNeed` `RollQuality` `FruitTreeSpaceClear`；`WorldPlay` 的机/孵/放牧 | `Play.cpp` 的 `kCrops` / `kExtraCropNames`；`Content` 作物名 | 矿层、NPC 人数、节日日期 |
| **B 战斗** | 二、矿井装备怪物 | `GenerateMineFloor` `KnockOut` `RefreshCombatHp`；`WorldPlay` 浇熔岩/打造；`Game` 战斗手感 | `Catalog` 武器/怪物查询；`Scene::Volcano` | 农田日更、钓鱼绿条公式 |
| **C 钓鱼** | 三、钓鱼 | `TryCatchFish` `SimulateFishGame` `StartFishGame` `TickFishGame`；`Play.cpp` `kFish` | `Sim.cpp` 地点/海鲜；`Game` 绿条键位 | 社交心数、作物生长 |
| **D 社交** | 四、NPC 婚姻 公所/潮贸 | `Talk` `TryGift` `TryMarry` `TryDate` `MaybeHeartEvent` `UpdateNpcs` `TryJoinJoja` `TryBuyJojaRepair` `TryBuyKeepsake` `TryDivorce` `TryEraseMemory`；`Content.cpp` 对话 | 28 人日程文案 | 矿层生成、作物表 |
| **E 收集技能烹饪** | 五、六 | `TryDonateMuseum` `TryDiscoverBook/Note` `UnlockAchievement` `Perfection` `TryCook` `TryChooseProfession` `TryResetSkills` `ValueOf` | `kRecipes` 额外行；成就名 | 节日日期（归 F） |
| **F 节日房屋后期隐藏** | 七–十 | `IsFestivalDay` / `FestivalName`（在 `Types.hpp`，**改日期只能 F+S 一起**）；节日摊 `Act`；房屋升级；`GrandpaScore`；核桃/岛；`TryQiQuest` `TryInviteMovie` `TriggerSecret` | 新 Scene 交互、农场类型 UI | 作物生长公式（归 A） |

`World.hpp` 加字段：只在文件末尾、自己的结构体里加。冲突时 **A 的 `FarmTile` / D 的 `Npc` / B 的 `MineMob` 各管各的**。

`Game.cpp` 面板：A 品质与农具 HUD；B 矿井电梯 UI；C 钓鱼条；D 好感/求婚；E 技能重置与图鉴；F 节日与农场选择。不要重排整个 `Panel` 枚举除非你是正在改 UI 的那一路，改了要在进度板注明。

`Play.cpp` 分段：大约 `kCrops`/`CropName` → A；`kFish` → C；`CanMarry`/`GiftTasteOf`/`NpcBirthdayDay` → D；额外配方 → E。改前确认没有别人正在插同一数组。

### 4.3 待 S 合并（各路把需要的 ID 写在这里，不要自己改 Types.hpp）

（空则写「无」。格式：`路 · 类型 · 建议名 · 用途一句`）

- 无。

---

## 5. 现状对照（2026-08-29 晚 · 工作树）

**口径：** `表锁` = 计数/枚举对；`API已证` = `test_playbook` 或 `World` 函数测过；`可玩` = `Game` 里玩家能完成该循环。细目见进度板。不要把表锁当成 §6 完成。

权威测试（2026-08-29 本轮 `ctest` 全绿；`./build/test_play -q` BUG=0 OK=74）：

```
test_playbook  ok  crops=28 npc=28 fest=12 marry=12 recipes>=80
test_catalog   ok
test_sim       all checks passed
test_play      BUG=0 WARN=0
test_auto      ok
test_stress    ok
```

| 清单项 | 现状 | 下一轮缺口（可玩深度） |
|--------|------|------------------------|
| 28 种季节作物 | **API已证** 每季 7；过季枯死；温室例外；Rice 夏 / Beet 冬 | 标题选农场后种满一季；HUD 品质星；禁止再删 Rice/Beet |
| 普通/银/金/铱 | 收获写入 quality；售价倍率；肥影响掷骰 | HUD 显示档位；商店看出价差 |
| 巨型作物 3×3 | playbook 用正确下标强制合成 | 收获巨物的玩家反馈（不只 `giant` 旗） |
| 温室 / 稻草人 | 已证 | 保留 |
| 洒水器三级 | 范围 + 海滩农场禁止 | 放置预览（浇哪些格） |
| 肥料 + 生长激素 | `GrowNeed` / `speedGro` 日更 | 快捷栏提示本格已施肥 |
| 果树 8 格 + 三树液 | `FruitTreeSpaceClear`；枫/橡/松 | 未空置停滞的屏幕提示 |
| 畜牧全种类 | 产出映射 + 孵化 + 自动喂 + 放牧 API | 心情条 HUD；冬雨关棚表现 |
| 蜂箱/酒桶/制罐/鱼塘/蘑菇 | 机日更 API | 花旁蜂蜜差价；制罐输入输出的玩家流程 |
| 主矿 120 / 电梯 / 宝箱层 | 生成规则已证 | 电梯面板选层；矿车作为移动 |
| 骷髅洞穴 | 无电梯、蛇/龙层 | 每次从 1 层进的玩家流程 |
| 火山地牢 | 10 层、浇熔岩、顶层打造 | 熔岩壶 HUD |
| 武器/鞋/双戒指 | 种类与升级 API | **磁铁/发光戒指要有世界效果**；弹弓别走近战 |
| 五色史莱姆 + BOSS | 层刷 + DustSprite / Serpent\|Dragon | 行为差异（伤害/移动），不只枚举 |
| 钓鱼绿条 | `StartFishGame`/`TickFishGame`；Game 已 tick | 难度手感；饵钩 HUD；竿三级展示名 |
| 5 传奇只一次 | playbook 钓齐 | 第二次拒绝的屏幕文案 |
| 28 NPC × 心 | 人数与送礼上限已证 | **每人独特日程和 2/4/6/8/10/12 心事件文案** |
| 12 可结婚 | 6 男 6 女；雨天 5000 潮誓坠；3 日婚礼 | 家务表现；鸽子/离婚/巫师抹记忆的场景，不只 API |
| 公所 vs 潮贸 | 六包与会员互斥 API | 六室解锁的玩家可见奖励；潮贸仓库外观 |
| 博物馆 53+53 | 捐满计数 | 分柜阶梯奖励演出 |
| 21 书 / 25 纸条 / 40+ 成就 | 计数已证 | 图鉴面板 |
| 80+ 菜 + buff + 摆盘 | 表锁 + 部分 buff 字段 | **吃下去要改攻防/速度/钓/矿/幸** |
| 五技能分支 + 重置 | 售价/生命/品质效果已证 | 下水道雕像价格递增的 UI |
| 12 节日 + 夜市 15–17 | 日历锁；摊都有 Act 文案 | **每个节日独特小游戏/奖励，不要只换日历名** |
| 房屋三次 + 家具 100+ | 升级与目录 | 面积手感、地下室放桶 |
| 7 种农场 | 目录 + 海滩禁洒水器；标题键 1–7 | 开局说明文案 |
| 祖父 / 完美 / 外岛 | 4 烛、130 核桃、岛田 | 雕像每日砗磲；金钟作为完美最后一项的说明 |
| QQ / 巫师 / 影院 / 幸运 / 稀有 | API 旗与 `TriggerSecret` | 影院四季片单演出；开发者房；种子可强制稀有事件 |

已有、必须保留的骨架：潮汐、`World::Act` 交互网、存读档、技能 XP、公所木牌、暖棚、鸡舍牲口棚、潮窟 120+ 深穴、酱窖、灯会红线、成亲、键 O 全自动。

---

## 6. 完整玩法清单（需求原文 + 验收）

下面每条都是完成条件。潮间带用名写在括号里。进度板上的「API已证」仍要继续接到 Game。

### 一、农场经营

#### 种植

- [x] **28 种季节作物**，春夏秋冬各 7 种，过季枯死（温室除外）。证据：`CropCount()==28`，每季 7，`TickFarmDaily` 过季清田。**锁：Rice 夏、Beet 冬。**
- [x] **品质四档** 普通/银星/金星/铱星。收获写入 `InvSlot.quality`；售价倍率 1 / 1.25 / 1.5 / 2。肥料与农事等级影响掷骰。
- [x] **巨型作物**：花菜、南瓜、甜瓜在 3×3 同种且成熟时有概率合成一格巨型（占 9 格）。证据：`farm[r * kFarmCols + c]`，禁止作弊直接 `giant=true`。
- [x] **温室**：解锁后任意季节、全年生长。
- [x] **稻草人**：无草人时乌鸦可吃苗；有则不吃。
- [x] **洒水器三级**：基础邻 4、优质周围 8、铱质 5×5 除自身。海滩农场不能放。
- [x] **肥料**：基础/优质/高级改品质权重；生长激素减少生长天数。
- [x] **果树**：周围 8 格空才能升级；三种树液。

#### 畜牧

- [x] 种类：白鸡、棕鸡、虚空鸡、恐龙、鸭、兔、牛、羊、猪。
- [x] 产出随种类（蛋/奶/毛/兔脚/松露等）。
- [x] 心情、抚摸、自动喂/收、孵化器、放牧 API。

#### 副业

- [x] 蜂箱、树液、酿酒桶、制罐机、鱼塘、蘑菇箱/洞穴日更 API。

### 二、战斗与探险

- [x] 主矿井 120 层；每 5 层电梯记录；每 10 层宝箱层。
- [x] 骷髅洞穴：无电梯直达高层；危险层；远古相关掉落方向。
- [x] 火山地牢 10 层；熔岩用水壶；顶层打造。
- [x] 武器剑/匕/锤/弹弓；铜铁金砗磲升级；潮光刃/圣剑/黑曜石刃。
- [x] 双戒指槽、鞋。**深度：** 磁铁/发光未完全变成世界规则。
- [x] 史莱姆多色；尘埃精灵（主矿）、飞龙/蛇（深穴）；史莱姆棚产球。

### 三、钓鱼

- [x] 可测状态机 + Game 已调用 `TickFishGame`。
- [x] 饵、钩、季/时/天气/地点表、5 传奇各一次、蟹笼隔夜、垃圾回收方向。

### 四、社交

- [x] 28 NPC；每周 2 次礼物；五档口味骨架；生日加成。
- [x] 12 可结婚（6 男 6 女）；雨天 5000 潮誓坠；婚礼延迟 3 天；家务旗；二孩/鸽子；离婚；抹记忆。
- [x] 公所 6 包 vs 潮贸会员 5000 互斥。

**当前婚姻锁（以代码与 `test_sim` 为准）：** `CanMarry` 为真的 6 男：老陈、小林、阿强、阿吉、阿海、阿山；6 女：阿珍、小周、画家、阿梅、小云、阿禾。**阿军不可婚。** 不要改成「老陈不可婚、阿军可婚」，除非同时改 `test_sim` 并保持 12 人、6/6。

### 五、收集

- [x] 文物 53、矿物 53、书 21、纸条 25、成就 40+、完美度公式、烹饪 80+ 与 buff/摆盘字段。

### 六、技能

- [x] 0–10；5/10 分支售价与生命效果；下水道重置价格递增。

### 七、节日

- [x] 每年 12 个节日日 + 冬 15–17 夜市算进日历。每个节日摊至少有 Act 文案。

季节 **28** 天。日期锁定：

| 季 | 日 | 潮间带用名 |
|----|----|-----------|
| 春 | 13 | 蛋节 |
| 春 | 24 | 花舞 |
| 夏 | 11 | 海宴 |
| 夏 | 28 | 水母夜 |
| 秋 | 15 | 灯会（红线仍在这天） |
| 秋 | 16 | 农展 |
| 秋 | 27 | 鬼潮 |
| 冬 | 8 | 冰钓 |
| 冬 | 15–17 | 夜市 |
| 冬 | 25 | 冬宴 |

F 路若改日期：必须同步 `IsFestivalDay` / `FestivalName` / 所有写死日期的测试 / 灯会绝对日 71。

每个节日要有 **可交互的独特奖励或小游戏钩子**。下一轮不要只改日历名字。

### 八、房屋与装饰

- [x] 房屋三次升级 API；家具目录 ≥100；7 种农场类型；海滩禁洒水器。

### 九、后期

- [x] 三年春 1 祖父评估（由年终推进触发）；4 烛；130 核桃；岛田；古代水果/星之果实/棱镜开光/恐龙孵。

### 十、隐藏

- [x] QQ、巫师变身/神殿、影院邀请、每日幸运字段、UFO/女巫/陨石/石猫头鹰可 `TriggerSecret` 强制。

**§6 打勾 = 模拟与 playbook 已证，不是 Game 手感已完成。** 总目标要可玩，见 §10.1。

---

## 7. 锁定数据（禁止各路自己起一套名字）

### 7.1 作物

`CropId` 从 1 连续。已有四种 **不要改 ID 含义**。`COUNT` 必须为 **31**。

| ID | 枚举 | 季 | 巨型 | 备注 |
|----|------|----|------|------|
| 1 | Greens | 春 | | 原有 |
| 2 | Melon | 夏 | 是 | 原有 |
| 3 | Taro | 秋 | | 原有 |
| 4 | Radish | 冬 | | 原有 |
| 5 | Potato | 春 | | |
| 6 | Cauli | 春 | 是 | |
| 7 | Straw | 春 | | |
| 8 | Garlic | 春 | | |
| 9 | Bean | 春 | | |
| 10 | Kale | 春 | | |
| 11 | Blue | 夏 | | |
| 12 | Tomato | 夏 | | |
| 13 | Pepper | 夏 | | |
| 14 | Corn | 夏 | | |
| 15 | Hops | 夏 | | |
| 16 | Pumpkin | 秋 | 是 | |
| 17 | Yam | 秋 | | |
| 18 | Eggplant | 秋 | | |
| 19 | Cran | 秋 | | |
| 20 | Grape | 秋 | | |
| 21 | Wheat | 秋 | | |
| 22 | Cabbage | 冬 | | |
| 23 | Leek | 冬 | | |
| 24 | WinterRoot | 冬 | | |
| 25 | CrystalFruit | 冬 | | |
| 26 | SnowYam | 冬 | | |
| 27 | Rice | **夏** | | **第 7 个夏季季节作物。禁止删除。** |
| 28 | Beet | **冬** | | **第 7 个冬季季节作物。禁止删除。** |
| 29 | Ancient | 四季（`any`） | | **不算进 `CropsInSeason`** |
| 30 | Starfruit | 夏（高利润） | | **不算进 `CropsInSeason`** |

春 7：青菜 土豆 花菜 草莓 蒜 豆 芥蓝  
夏 7：甜瓜 蓝莓 番茄 辣椒 玉米 酒花 **水稻**  
秋 7：芋头 南瓜 山药 茄子 蔓越莓 葡萄 麦  
冬 7：萝卜 白菜 葱 冬根 冰晶果 雪芋 **甜菜**

中文：青菜、甜瓜、芋头、萝卜、土豆、花菜、草莓、蒜、豆、芥蓝、蓝莓、番茄、辣椒、玉米、酒花、南瓜、山药、茄子、蔓越莓、葡萄、麦、白菜、葱、冬根、冰晶果、雪芋、水稻、甜菜、古代水果、星之果实。

`kExtraCropNames` 从土豆到甜菜共 24 个，与 `kExtraCropN` 对齐。

### 7.2 二十八位 NPC

前 12 个 **ID 与现有一致**。后 16 个已追加。

| ID | 枚举 | 名 | 角色 | 可结婚 |
|----|------|----|------|--------|
| 0 | Chen | 老陈 | 渔夫 | 男 |
| 1 | Zhen | 阿珍 | 餐厅 | 女 |
| 2 | Lin | 小林 | 研究生 | 男 |
| 3 | Qiang | 阿强 | 修船 | 男 |
| 4 | Po | 阿婆 | 邻居 | |
| 5 | Fu | 阿福 | 卖菜 | |
| 6 | Zhou | 小周 | 邮局 | 女 |
| 7 | Teacher | 林姨 | 小学 | |
| 8 | Mayor | 村长 | 村长 | |
| 9 | Painter | 画家 | 夏日 | 女 |
| 10 | Ji | 阿吉 | 灯塔 | 男 |
| 11 | Hai | 阿海 | 码头 | 男 |
| 12 | Mei | 阿梅 | 诊所 | 女 |
| 13 | Yun | 小云 | 书店 | 女 |
| 14 | Shan | 阿山 | 矿工 | 男 |
| 15 | He | 阿禾 | 田 | 女 |
| 16 | Tao | 阿桃 | 木工学徒 | |
| 17 | Jun | 阿军 | 卫兵 | **不可婚** |
| 18 | Xian | 仙婆 | 巫师（塔） | |
| 19 | JojaClerk | 潮贸店员 | 潮贸 | |
| 20 | Cart | 行商 | 旅行货车 | |
| 21 | Kid | 乐乐 | 孩子NPC | |
| 22 | SmithNpc | 铁匠 | 铁匠铺 | |
| 23 | Inn | 客栈老板 | 酒馆 | |
| 24 | Diver | 潜水员 | 夜市/外岛 | |
| 25 | Parrot | 鹦鹉人 | 外岛 | |
| 26 | GrannyShop | 海边老人 | 卖潮誓坠 | |
| 27 | QQ | 雾灯人 | 赌场/任务 | |

### 7.3 六大收集包（公所）

保持 `kBundleCount==6`：

0 工艺室 → 矿车  
1 茶水间 → 配方/厨房类  
2 金库 → 温室  
3 公告栏 → 友谊/采石场  
4 鱼缸 → 渔场/鱼塘  
5 锅炉房 → 矿井电梯或矿车辅助  

潮贸：`ItemId::JojaMember`（显示名用潮贸会员卡），5000 金；`Flag::JojaPath` 与社区路线互斥。

### 7.4 传奇鱼（5）

潮王、堤坝鲈、暴雨鳗、矿脉鱼、沙漠骨鱼。`legendCaught` 位图，钓到后该 ID 不再生成。

### 7.5 博物馆

`kArtifactN = 53`，`kMineralN = 53`。不要把旧的 24 格柜当完成。

### 7.6 技能分支（效果按第六节，测试按 branch 编号）

耕种 5：1 畦主=Tiller 作物 +10% / 2 牧养=Rancher 动物产品 +20%；10：1 工匠=Artisan 加工 +40% / 2 早熟=Agriculturist 生长 −10%  
采矿 5：1 多矿=Miner / 2 地质=Geologist；10：1 锻锤=Blacksmith 锭 +50% / 2 深挖=Excavator  
觅食 5：1 林场=Forester 木材 +25% / 2 双拾=Gatherer；10：1 硬木=Lumberjack / 2 植物=Botanist 觅食全铱  
钓鱼 5：1 渔获=Fisher 鱼 +25% / 2 笼手=Trapper；10：1 钓手=Angler +50% / 2 海盗=Pirate 宝箱  
战斗 5：1 狠手=Fighter 攻 +10% 且生命 +15 / 2 侦察=Scout 暴击；10：1 蛮力=Brute 伤害 +15% / 2 厚气=Defender 生命 +25  

同支再选一次必须返回 true（`TryChooseProfession`），`Discover` 不得解引用空 `msg`。

### 7.7 外岛与祖父

- 核桃目标 130，计数 `walnuts`。外岛不要叫姜岛。
- 祖父：第三年春 1（年 2 的冬末推进）；蜡烛 0–4。显示名用外婆龛，不要 grandpa 原文。
- 金钟塔：完美度 100% 的最后一项，避免循环依赖。
- 潮光刃 ← 棱镜碎片开光；砗磲 ← 铱。

### 7.8 潮间带用名（禁止 UI 出现星露谷专有词）

| 不要用 | 用 |
|--------|-----|
| Joja / 乔家 | 潮贸 |
| Iridium / 铱（对外文案） | 砗磲 |
| Ginger Island | 外岛 |
| Grandpa | 外婆龛 |
| Mr. Qi | 雾灯人 |
| Galaxy Sword | 潮光刃 |
| Mermaid Pendant | 潮誓坠 / 红线 / Keepsake |
| Skull Cavern | 深穴 |
| Community Center | 公所 |
| Stardew / Pelican Town | 不要出现 |

代码标识符可以保留 `Joja`/`Qi`/`GalaxyBlade`，玩家可见字符串必须汉语渔村。

---

## 8. 实施顺序（单路内部）

1. 读本文件 + 磁盘上的源文件
2. 数据表只在自己的段追加
3. `World` / `WorldPlay` 模拟与 `Act`
4. 存读档若动字段找 S
5. 测试追加（playbook / sim / play）
6. `Game`/`Render` 让玩家摸到
7. `test_play` 走到新交互

禁止：只加字符串和 HUD、模拟层仍是旧 4 作物。  
禁止：为了「架构更干净」把现有函数搬进新的 `src/play/*` 文件——合并冲突会爆。

---

## 9. 测试命令

```bash
cmake -B build -DCMAKE_BUILD_TYPE=Debug
cmake --build build -j
ctest --test-dir build --output-on-failure
./build/test_sim
./build/test_play
./build/test_stress
./build/test_playbook
./build/test_catalog
./build/test_auto
```

主程序：`./build/intertidal`。标题画面可选农场类型（键 1–7）。键 **O** 全自动，与 `test_auto` 同源 `Game::AutoThink`。

`test_play` 里 `InteractKind` 覆盖：每加一种交互，必须能 `Query` 到并 `Act` 一次。种类超过 63 禁止用 `uint64_t` 位移。

---

## 10. 进度板（做完就改状态）

状态用：`待领` / `进行中 · 名字` / `已完成 · 证据`。

### 认领表（开干前先改这里）

| 路 | 谁 | 本轮主攻 |
|----|----|----------|
| S 守门 | 游戏开发工程师 | Types.hpp 冻结、合队列、全绿 · S8 已核对 |
| A 农场 | | §10.1 A |
| B 战斗 | 游戏开发工程师 | §10.1 B 光戒照亮矿层 |
| C 钓鱼 | | §10.1 C |
| D 社交 | | §10.1 D |
| E 收集技能 | 游戏开发工程师 | §10.1 E 分柜+成就列表 |
| F 节日后期 | | §10.1 F |
| 存档审查 | 已完成 · Codex | 原子 Save、LoadInPlace 输入校验；test_regressions 写失败保旧档/坏档拒绝；全新 ASan+UBSan 12/12 通过（2026-10-27） |

### S 共享

- [x] S1 ItemId uint16_t — **已完成 ·** `test_playbook sizeof(ItemId)==2`
- [x] S2 Catalog + CMake — **已完成 ·** `SIM_SOURCES`
- [x] S3 Quality + 售价 — **已完成 ·** playbook 倍率与收获 quality
- [x] S4 FarmTile + 存档 v8 — **已完成 ·** `CHAOjian 8` + quality 读回
- [x] S5 CropId 28 季节 + Ancient/Starfruit — **已完成 ·** `COUNT==31`，每季 7
- [x] S6 AnimalKind / NpcId 28 / Scene — **已完成 ·**
- [x] S7 测试全绿 — **已完成 ·** 六套测试（以最新 `ctest` 为准；你改完必须再跑）
- [x] S8 守门 — **已完成 ·** 2026-09-01 工作树 `CropId::COUNT==31`，Rice=夏、Beet=冬，`kDaysPerSeason=28`；§4.3 无队列；test_playbook 追加同断言

### A–F 模拟层（playbook 已证，不要重做一遍空壳）

- [x] A1–A10 种植畜牧副业 API
- [x] B1–B10 矿井装备怪物 API（磁铁拾取 + 光戒矿灯已接到世界规则）
- [x] C1–C5 钓鱼 API
- [x] D1–D6 社交婚姻公所 API（独特日程仍弱）
- [x] E1–E6 博物馆成就烹饪技能 API（分柜进度与成就列表已接到 Game）
- [x] F1–F8 节日房屋后期隐藏 API（节日小游戏仍弱）

### 10.1 可玩深度（六路下一轮真正要做的）

这些才是「后续看 agent.md 去行动」的主队列。做完把状态改掉，并在 `test_play` 或 Game 流程里留证据。

#### A 农场 · 待领

- [x] A-UI1 快捷栏/收成显示品质星（0–3） — **已完成 ·** `Game.cpp` 背包 `QualityName(s.quality)`
- [x] A-UI2 放洒水器时提示将浇哪些格；海滩仍拒绝 — **已完成 ·** `DrawHud` 洒水器预览提示：铱级5×5/优质周围8格/基础邻4格
- [x] A-UI3 本格已有肥/激素的提示，禁止重复盖错类型除非设计允许替换 — **已完成 ·** `DrawHud` 已施肥提示：生长激素/高级肥/优质肥/基础肥
- [x] A-PLAY 花旁蜂箱蜂蜜售价高于无花（测 + 可见文案） — **已完成 ·** `hiveHasFlower` 收成品质 2；`CropIsFlower`
- [x] A-PLAY 果树 8 格被占时日更停滞并告诉玩家 — **已完成 ·** playbook 重叠 `stage` 不涨；Act「周围八格要空着」

#### B 战斗 · 已完成

- [x] B-UI1 电梯：已到过的 5 的倍数层可在面板直达 — **已完成 ·** `Panel::Elevator` + `WorldPlay.cpp` 返回"elevator"；上下选层E确认
- [x] B-PLAY `WeaponSpeedMul` / `WeaponRangeMul` 真正改攻击间隔与范围 — **已完成 ·** `MineMob` 伤害乘速度/弹弓射程
- [x] B-PLAY 弹弓走远程，不要当近战 — **已完成 ·** 弹弓 Act「弹子打出去」；射程倍率
- [x] B-PLAY 磁铁戒指扩大拾取；发光戒指照亮矿层 — **已完成 ·** `PickupRadius` 10/22；`MineLightRadius` 18/38；无光戒 28 格外 Query 不到梯子、戴上光戒可以；`Render` `DrawDungeonShade`/`DrawGlowRing` 与矿石可见距离；HUD「矿灯光戒」；test_play `glow-light`；test_playbook 2014
- [x] B-PLAY 至少两种怪的移动/伤害公式不同（测 + 注释对齐 MobKind） — **已完成 ·** 锤溅射；史莱姆掉黏液；BOSS 砗磲晶

#### C 钓鱼 · 待领

- [x] C-UI1 绿条、鱼标、进度条画清楚；饵钩数量 HUD — **已完成 ·** `Game.cpp` 绿条/鱼标/进度
- [x] C-UI2 竿三级展示名：竹 / 玻纤 / 砗磲（可映射现有 toolTier） — **已完成 ·** HUD `RodTierDisplay`
- [x] C-PLAY 传奇已钓过的第二次明确拒绝文案 — **已完成 ·** 「这条已经进过一次网。」
- [x] C-PLAY 钓中宝箱与垃圾进回收机的玩家循环 — **已完成 ·** `lastFishTreasure` / RecycleBin

#### D 社交 · 已完成

- [x] D-PLAY 28 人**不同**的日程（地点随时刻变，不要 28 人同一点） — **已完成 ·** `NpcPlaceAt` 为全部28人添加独特时间表：医生/书店/矿工/农民/木工/卫兵/巫师/店员/行商/孩子/铁匠/客栈/潜水员/鹦鹉/海边老人/雾灯人，各有工作时间、天气条件、潮汐响应
- [x] D-PLAY 2/4/6/8/10（已婚 12）心事件各有独特 `Talk` 文案，`heartSeen` 位记录 — **已完成 ·** `HeartEventText` 为全部12可婚NPC编写完整心事件（2/4/6/8/10/12心，共72段文案）
- [x] D-UI 好感心、本周已送次数、生日当天提示 — **已完成 ·** 对话面板显示「本周已送 X/2」+ 生日标记🎂
- [x] D-PLAY 潮贸路线进店外观/木牌不可捐的提示 — **已完成 ·** JojaDoor 提示会员制度；BundleBoard 已入会时说明改去柜台购买
- [x] D-PLAY 送礼优先 `PreferredGift`（整包搜索），保住阿强浮木修船 — **已完成 ·** `TryGift`/`TakeAnyGift`；`test_play` boat-unlock

#### E 收集技能烹饪 · 已完成

- [x] E-PLAY 吃带 buff 的菜：攻/防/速/钓/矿/幸至少改一帧可见数值或状态 — **已完成 ·** `foodBuff` 攻×1.2 / 防减伤；烹饪写入
- [x] E-PLAY 摆盘菜效果强于未摆盘（同配方对照测） — **已完成 ·** `plated` 持续 2 日 vs 1 日
- [x] E-UI 博物馆分柜进度；成就列表；完美度百分比 — **已完成 ·** 标本屋 Query「文物柜 a/53」「矿物柜 b/53」；捐献回文带分柜计数；手账末页「收集与成就」列表+滚动；HUD「完美 %.0f」；DumpShots `collection`；test_play `museum-cabinets`；test_playbook 2015
- [x] D-UI 好感心、本周已送次数、生日当天提示 — **已完成 ·**（与 D 节同一项）`Game.cpp` 对话面板心格 +「本周已送 X/2」+「🎂生日」；DumpShots `hearts`；test_playbook 2017 生日 `TryGift` 后 `giftsThisWeek==1`

#### F 节日房屋后期 · 待领

- [x] F-PLAY 12 个节日 **各有独特** 奖励或小游戏，禁止 12 摊同一句「买到了」 — **已完成 ·** 按日奖草帽/花/金南瓜等；文案带节日名
- [x] F-PLAY 夜市三天：人鱼/潜水/稀有商至少三种 Act — **已完成 ·** 冬 15 人鱼精饵 / 16 潜水壶 / 17 稀有籽
- [x] F-UI 开局 7 农场类型说明（耕地/钓鱼/矿/夜怪/海滩） — **已完成 ·** 标题键 1–7；`FarmLayoutName` + 夜怪/渔获差
- [x] F-PLAY 外婆 4 烛后雕像每日砗磲/铱向产出 — **已完成 ·** `TickPlayDaily` 四烛加 `CrystalOre`
- [x] F-PLAY 影院四季不同片名；开发者房或隐藏地图可进 — **已完成 ·** `MovieTitle`；`TriggerSecret(5)` DevHouse
- [x] F-PLAY 电视看明日幸运；稀有事件可用种子强制且 Game 有一条可见反馈 — **已完成 ·** 小屋 Journal index 1；`TriggerSecret` 1–4

---

## 11. 冲突与合并

- 不要 `git push --force`。不要改 git config。不要在没被要求时 commit。
- 两路都要动 `World.cpp` 时：只改自己的函数。冲突里 **不要删别人新加的 case**。
- `switch (InteractKind)` / `switch (ItemId)` 必须有新分支；新增枚举值要补安全路径。
- 发现清单与潮汐核心冲突时：**潮汐优先**，把清单系统接到涨退潮上。
- 本文件的锁定表优先于临场发挥。
- 若你发现 `Rice`/`Beet` 消失：立刻从 git/本文件 §7.1 恢复，不要「先编过再说」。

---

## 12. 给审查路

1. 按 §6 打开代码与测试，标 `已完成` / `未完成` / `证据不足`。
2. 证据不足的不要改成完成。表锁不能冒充可玩完成。
3. 未完成的派回对应路，不要砍范围。
4. 六套测试全绿 **且** §10.1 可玩深度勾完，才算总目标达成。

---

## 13. 短期 / 中期 / 长期循环（设计约束）

- **每天**：浇水→喂动物→赶海/采集→钓鱼或挖矿或社交→睡觉。涨潮不能下滩。
- **每季**：换作物、过节日、交收集包、升级工具。一季 28 天。
- **多年**：满技能、公所或潮贸、结婚、完美度、外岛。

没有强制主线倒计时。潮贸与公所是可选路线，不是必做教程。

---

## 14. 废弃计划（看到请忽略，不要执行）

并行会话里出现过、**已经否决**的方案：

1. **新建 `src/play/FarmSim.cpp` `Dungeon.cpp` `FishSim.cpp` `SocialSim.cpp` `MetaSim.cpp`。** 现树没有这些文件。再拆会让 6 路无法合并。
2. **把畜牧从 A 拆成独立「B 轨」、战斗变成 C。** 本文件的 A–F 以现有函数边界为准（农场含畜牧，战斗是 B，钓鱼是 C）。
3. **季节改回 21 天 / 一年 8 节日。** 日历已锁 28×4 与 12 节日。
4. **28 作物 = 26 季节 + Ancient + Starfruit 塞进 COUNT。** 错误。季节必须 28，Ancient/Starfruit 额外。
5. **把 `CropsInSeason(Summer)` 算上 Starfruit。** 夏季会变成 8。
6. **缩小 `test_sim`/`test_play` 语义来过关。**

把计划写进本文件，不要写进聊天里的第二份 markdown。
}
