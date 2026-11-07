# 《潮间带》agent.md — 唯一行动依据

后续所有 agent **先读本文件再动手**。不要另起一份计划、不要缩小目标、不要把星露谷原文系统硬搬成英文名。本文件同时是：完整玩法需求、现状对照、六路并行分工、共享基建锁、验收标准。

更新日期：2026-11-08。当前持续开发副本为 `~/Developer/MidOfChaos-Godot`，工具链位于相邻的 `MidOfChaos-toolchain`；Documents旧副本保留作迁移备份，不能继续在两处同时改代码。以仓库当前工作树为准，不以聊天记忆为准。动手前再扫一遍「进度板」和「文件所有权」。
2026-09-01：游戏开发工程师收口 B 光戒世界效果、E 博物馆分柜/成就列表、S8 守门核对。

---

## 0. 开场必做（每个 agent 每一轮）

1. 读完本文件，确认自己领的是哪一路（A–F）或共享基建（S）。在 §10 认领表填 `进行中 · <短名>`。同一任务只允许一个 agent 改。
2. `git status` + **重新打开磁盘上的源文件**。并行时别人会覆盖你记忆里的版本。尤其是 `Types.hpp` 的 `CropId`、`Play.cpp` 的 `kCrops`。
3. 做完一项：补测试 → 跑 §9 全套命令 → 把该项改成 `已完成`，并写清证据（测试名 / 函数 / 文件）。
4. 共享文件（见 §4）没有轮到你时，**不准改**。需要的枚举/字段写进 §4.3「待 S 合并」，不要直接改 `Types.hpp`。
5. **禁止缩目标。** 日历是 28 天季 / 112 天年。`CropId::COUNT == 31`（28 季节作物 + 古代水果 + 星之果实）。不要删 `Rice`/`Beet` 把每季凑成 6。不要把 `test_sim` / `test_play` / `test_stress` 的旧断言改弱来过关。

旧版为 **C++17 + raylib**，入口 `./build/intertidal`。2026-11-06 用户明确授权按重建计划实施 Godot 第一版可玩样板：新增 `godot-rebuild/` 正式重建工程，通过 GDExtension 接入现有 C++ Core；`godot/` 旧原型保留参考。旧版完整玩法范围继续作为最终迁移验收基线。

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

## 0.2 总架构与跨对话调度（2026-11-07 当前约定）

用户指定技术架构师负责技术架构、接口裁决、任务依赖、文件单写与窗口排期；项目总负责人负责整体优先级、跨角色协调和最终交付核验。本节是当前 Godot 重建的协调入口；§6完整玩法与锁定数据继续有效，§15保留各轮交付证据。计划、认领和架构决定都更新本文件，不另起相互竞争的总计划。

**当前工程与基线：** 唯一持续开发副本 `/Users/jiangzhiwei/Developer/MidOfChaos-Godot`；工具链 `/Users/jiangzhiwei/Developer/MidOfChaos-toolchain`。2026-11-07接手核查时，HEAD为 `7feb1d6`（已合并农场与指引），工作分支为 `codex/mine-story-20261107`，有三方未提交的矿洞改动。`/Volumes/SU700/MidOfChaos` 与 Documents 旧副本保留，不向其中同步本轮开发改动。接手时已交付App版本为 `20261107.2`；本轮矿洞的验收与交付以§15.13为准。

### 当前唯一执行状态（2026-11-08：P1已交付，M2补真实出货机会）

**开始工作先读本段。下方历史调度/交接中的“当前”“冻结”“等待”只记录当时时点，不是现时锁；本段与直接新指令优先。** 十二角色完整目标保持有效，具体范围以这里和已下发的树/函数锁为准。只有技术架构师更新根构建/前台占用；角色完成后明确释放。

- **P1正式交付**：根目录`/Users/jiangzhiwei/Developer/MidOfChaos-Godot`已回main `f44aeb9156c810a1559d0a730118a9934c9081ca`。PR #9已合并，reviewed source `6f95ef206b6af14d137b0d1ae828228d13532a29`，runtime仍`83d496e8040dfbf9a3314b7697c28fae056891b8`；后补仅15份测试/编排/必要文档，merge/source tree相同，runtime与已验包无变动。20261108.1 App/PCK/ZIP已实际验收，详§15.14。GitHub无status/关联PR workflow，不能称CI绿。agent提交锁已交回架构师；本地稀疏目录仅补docs/player-experience，正式10文本已恢复可见，原始未跟踪证据保留。P1无后续运行/提交等待，不重建或混入下轮代码。
- **当前唯一前台：M2独立QA最终source复验**：客户端新shipping窗口108/1307/0后明确build/window_released，实际9源/库稳定，原9fixture已真跑160（96普通/111小manifest另记，不能按文件名混计）。架构师已直读handoff并正式交QA同原完整赶海→交易→出货→睡前流程，正常退出/hashstable/结论后立即释放；接着main新App/PCK/ZIP，再QA实际包。美术浏览器试样已明确释放，无任何引擎/播放器/预览tab；file安全策略失败不绕过，未播放审图不算通过。其他树只独立headless/build，不抢窗。
- **M2最终交互**：1固定清晨、2固定退潮；Tab/Shift+Tab选择，E/Enter执行当前焦点（默认清晨），Esc取消，无新确认。两卡分别显示Core机会/准备；wake_display只由Bridge调用Core格式化，未知潮kind1无精确时刻；预览非逐帧调用，失败留模态。单/双无效卡仍可键盘滚读全文，禁用选项不执行；Q/退出取消恢复原睡眠选择/焦点。旧E固定清晨指令已替代。
- **M2 shipping新源码已冻**：旧候选2344headless/2808三尺寸与QA60/71原链输入0fail保留旧来源；其原箱货6件rest/rest语义失败已证。策划仅PreviewSleep helper/fallback、新test_sleep_shipping/CMake一行/Glyphs窄合新源，79红21→绿0、原292/26全过、Debug/Release18/18；World d361f350b7b04fc2b4eaf70658e394892b76816cda6246fd07d5a1a595b43aba。客户端已在M2实际重建库6fbff883f1c7faa76a46736fa4a2e023efcea93c629c325fbd8ba19fccd57955，Main cc04aada2866cd85410e4a50a1fe2e810d5681d8c76bbce7d7c6332800689fa9/UI0f9e…保持；shipping-window/handoff.json为108checks/1307steps/0fail、errors[]/9hash稳定，实际原链鱼饵6件→两卡回应→清晨清箱金额同独立Core、米酒同日低潮未结、投苗优先、三尺寸6图。美术实际审7新图/策划2图无阻塞，不扩文件名为known同日全部截图。headless鼠标交易失败样本排除。当前QA独立原链复验，源绿后必须新build/App/PCK/ZIP，仍未包验，不因旧Goal卡结束本轮。
- **棚舍唯一新呈现树**：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/husbandry-integration-20261108` / `codex/husbandry-integration-20261108` / base83d496e。核心玩法工程师窄合入原husbandry-core稳定Core/Bridge，保留P1 save/token；复制测试者三份原SHA正式测试；独占Art.gd农牧资源helper、WorldView棚舍建筑/室内动物设施与状态。可补read-only focused_index/product_icon及Bridge统一建筑底座表中的Coop/Barn，旧三建筑范围不变，门口/农场通行与查询统一。禁止Main/SampleUI/M2睡眠/P1保存功能改动；Main最小接线之后给客户端，不退回主程序全包。
- **棚舍资源单写**：美术总监现在获准仅写上述新树`godot-rebuild/project/assets/art/livestock-v1/`，迁三张原始PNG及regions.json/来源README/prompts/hash/import元数据，不改Art/WorldView/Main/UI，不写root/M2。固定原生画布/脚底/alpha>=200、实际kind/ItemId与语义door anchors；与核心工程师对齐schema。当前每动物单idle，不能声称动画齐备。
- **棚舍独立复验已过限定层**：husbandry-tests树原三测试SHA未动，对新冻结5e7067db库native1536/0、animal-save340/0、Bridge1260/0（1041正常+219fixture、923移动步），新Art637/0、坏档事务249/0、原QA token函数复用23/0，共4045/0。权威其.cache/husbandry-integration-review/final-summary.json；最终153输入/55fixtures稳定，无ERROR/WARNING。工具草稿错路径/缩进/原PNG导出警告均不算通过，修后仅补受影响专项。UI03→50为授权依赖外窄改，这些测试未加载Main/UI，不扩称窗口/PCK通过、不因其变化重跑无关native。正式test_husbandry_art.gd SHA531ce90ea8e9532239504ac4feeffd7778f517f102fcb7388c4b948dec4ca1eb可原样复制。
- **棚舍UI阶段局部解冻**：UI工程师已获上下文helper+自己的test_husbandry_ui窄锁，incubating只显示种类/真实剩余、隐藏成体喂摸/心情/产物，成体按Core can_care/can_collect门控真实状态，不把阶段许可当当天未照料；缺字段中性未知。新hash/回归待交。前阶段SHA50e574d1852ae7d0fe7831a17fa84d6ddf11da1327ec69816fec2c7a01e7b996，新test_husbandry_ui SHA f91cd3ddcdd96d3bfcd8fc577e5c8f1be723a34d719da2949bc217f3fefb7d70，check-only/fixture47/0。outside不显示给玩家，不用虚假“外出”或实现术语；incubating显示孵化剩余N天。无新摸摸/放出入口，E沿Core照料/收取；真实Bridge/窗口未验。03f旧hash作废；孵化实体可Query/照料是另一个Core待审项，不靠UI遮掩。
- **世界观可写三条文本**：worldbuilding-content-20261108树，仅Content.cpp秋蟹/鹦鹉十枚/矿洞ID6三字符串+Glyphs派生，不动规则/其他叙事状态；不再等目录，树已存在。P1不插入。
- **音频实际接线已启动**：audio-engineering-20261108树/base83d496e；音频工程师独占AudioDirector.gd/assets/audio来源与循环资源/模块专项，客户端独占Main.gd（先原样基于M2冻Main）+test_audio_main.gd，移除旧_music双播、幂等真实场景/昼夜context、最终确认退出shutdown而取消保留。UI同树SampleUI基于M2冻结UI，只增暂停声音设置/专属helper与test_audio_ui.gd，现错误/焦点窄修后fixture68/0+check-only已冻（UI SHA7028f6013875370074d73c2b7d7c0db02a8ea14905ae3061e0d0346a487d5068；test SHA509c38aa5c561bf0f48b2267e75472f0740c9ddb28648c2d948f8cd7a7a16cf1）；Main与实际音频/持久化未验。命令audio_settings/audio_volume{channel,value0..1}/audio_back；Main独占独立ConfigFile持久化并传当前四通道值，0静音，UI不直写AudioServer/Core。初次show_audio_settings，变动/失败用update_audio_settings(settings,error)无信号更新真实值/可滚完整错误，不重建/丢焦点，成功清错。门声只在actual interact场景变化时；其他SFX无明确成功契约暂不接，不信generic ok/不猜中文。两方只headless，不抢M2前台，不混M2冻包。总负责人转达用户对87秒coastal_day_candidate实际否定“仍然诡异或电子感太重，需要换音色”：旧日夜数学合成仅工程占位，未获音乐认可；音频工程师改自然温暖音源，先两种20–30秒短样再扩循环，工程接线不停。调低音量不能关闭此反馈，实际混音听感与新包听验仍未过。
- **果树后续缺陷登记**：独立cache探针确认tree9的tapped/harvested/blocked对-1/2非法bool被接受并替换当前世界（256检查36失败；合法/旧版本控制通过），以及FruitTree挂碗/取脂无生产等待可即时重复物品/XP。两项不是同一修复：前者只限三bool语法0/1，可不改格式；后者需独立树液ready时间/事务与持久化设计。策划建议下一游戏日一批、单碗最多一批、自动留碗同样等待；尚未实施/未定兼容格式，禁止插入M2或棚舍冻结候选。Godot目前无FruitTree入口，不冒称当前M2玩家可刷，不阻塞睡前交付。
- **社交内容下一树**：social-content-20261108 / codex/social-content-20261108已实际建好，base6f95ef2。世界观工程师先原树三条文本独立冻结，再仅改新树Content.cpp kNpcRoles四项（阿梅医生/小云书店经营者/阿山矿工/阿桃造船学徒）与HeartEventText三ID Zhou/Ji/Hai×六档18分支、Glyphs派生；阿海10心按总负责人定稿。“12心婚后本人”、旧heartSeen补看/兼容、三人真实可达是整批合入前未完成依赖，不改World/flags/日程/ID，不宣称72事件闭环，不插P1/M2。
- **后续树液持久化S裁决**：按策划10规则/18场景，安装D→D+1、普通取后重挂/专精2保碗自动次日、单碗一批、满包+附加硬木原事务、水果harvested独立。成熟初始/旧挂碗保留一份预存，只在初始化/legacy迁移时转为明确deadline。后续独立CHAOjian11显式保存每树计时，缺失/重复/越界记录拒绝，不能新档缺字段回落legacyready；保留合法8/9/10并更新等价未来12拒绝矩阵。未授实现，不插M2/棚舍；tree9三bool语法可先独立修、不改版本。测试者正式test_orchard_save.gd已冻SHA bacc1d4f506482001895e8a348ce3e9e137dca8208a9e01f168bd53227d96930，33案例基线366/36红（17合法8/9/10控制/4非法stage正确），待核心棚舍源冻结后另树给LoadInPlace限定锁，用同测试转绿。

- **果树语法限定修复已独立绿**：orchard-validation树/basef44，Core仅LoadInPlace.tree9三bool SavedRange(0,1)，原格式/组合语义不变。原bacc1d4f同测366/36→366/0，16非法全拒/17合法8/9/10全受；P1token23/0，共389/0，来源/槽/全序列化稳定。库b31574a3c70dc3f5154965829f28672368fe42eec2f24f727fe859c2608395f4，World cdf1f43647ee1251baf46805b5f51c08f407ac6fd3700e489b7427e7569c4391。可后续仅迁三guard，不能整World覆盖M2/棚舍；当前App未集成，不继续重复独立审计。
- **完整可见放牧下一触发点**：责任核心玩法工程师。当前先完成下条已授权孵化阶段窄修/独立红绿并冻结，立即给Core统一scene/pos/Query/Act、Bridge校验/DTO、室内外同源渲染方案，含雨/冬/夜/返回/存读档、两群area/index与门/农田通行；架构裁决即授隔离实现。当前let_out绿只为旧逻辑状态，完整放牧、全量棚舍与总体Goal均未完成，不以室内照料替代，不让仅Godot挪/隐藏仍可Query的动物。
- **UX03实际修复树**：sale-feedback-20261108/basef44已建；主程序有限产品修复Core SellToZhen/Sim单一拒收分类、World.hpp必要非持久化批次report、Bridge inventory/sell投影与定向测试，不改接受集合/单价/格式。zhen_sale_status四值accepted/not_bought/not_fresh/empty，zhen_sale_text同源；UI工程师独占该树SampleUI详情/交易说明（基于M2冻UI）及test_sale_ui.gd，仅在有效阿珍/柜台交易上下文展示收购理由，普通背包不由fresh推可卖。整包/混合/部分成交须反映实际售出与拒留，不由gained0推无交易；总负责人已裁定整批应得收入无法完整入账即整次拒绝，钱/所有库存/附带状态全不变，无部分出售/吞差额，不改价格/上限；主程序已实现可靠预检，最新native5767/0、实际合法档Bridge120/0，库767195081db8dfd03158aa65350e7d4f95f53cd5033b22a6f57a9f9e4c6daee8。旧hugeZhen两条截断预期已给独立测试者更新为更强全保留/边界成功，其余断言不动，未更正前不称全套绿。UI新完整结果滚读/禁用交易快捷键已冻ae9e384a0bd7d4178190b5d66956b94154f2c1c9f5b93b51fa3629191668c91f，53红5→绿0；set_trade_result保留Core全文，合法1/2才emit。Main仅trade_result派发，完整M2 Core/Bridge sleep API后续窄合，不因只拷M2 Main/UI算整Game通过。M2包gate到后main优先，两个树不夹写。
- **后续结算账单仍未实施**：UX04真实出货→睡眠只见天亮，睡前新shipping回应不能替代实际账单。UI已只读提出Core实际SettleBin产生日期/稳定ID/行品名数量品质实际单价与应得/实际到账的receipt，Bridge只投影，含自然跨日/睡眠、重读与存档未读策略需S统一设计；不能从睡前估价/中文/余额差反算。当前无实现锁/不改版本/不称已修复。
- **白鸡动作试样**：美术仅.cache/art-staging-chicken-motion-20261108单正面6帧（2idle/4walk）24×20同脚底，生产livestock-v1保持冻结；现获短浏览器槽逐帧/循环审，结束明确释放。不把素材试样当Core移动或完整方向动画，后续再授接入。

- **M3孵化阶段已正式局部解冻**：Core工程师单写同husbandry-integration树World.cpp QueryAt动物/Act Animal、WorldPlay TryPet/TryLetOut/TickAnimals、必要World.hpp只读阶段谓词/Bridge动物命令DTO、WorldView孵化badge及Glyphs。Art/资源/Main/Load/格式不动；UI仅上条阶段显示局部锁。旧5e库+5生产源已逐字节备份`.cache/husbandry-phase-20261108/baseline/manifest.json`，旧4045只属旧来源。测试者已证喂/摸/放牧作用于孵化蛋且喂蛋状态穿出壳带来day3额外产出。产品规则：孵化期仅查看真实剩余，不care/pet/collect/pasture收益，混群成体照常；合法旧脏flags/high mood仍读，**出壳转换**用Animal默认唯一来源初始化新生、仅保留kind/pos/占位/真实到期，清异常fed/petted/outside/ready/mood，不在Load重置时间/成体。新can_care/can_collect由Core阶段谓词投影，旧raw状态不因Load语义拒绝；E可返回inspect_incubation信息，不假报care，蛋不画可收badge。独立测试者唯一新增test_incubation_phase.cpp/test_incubation_bridge.gd旧5e红→新同SHA绿，原5正式测试冻结；源码/库冻后复验相关旧动物/保存/P1。此锁已下发可立即执行，不等待新树/许可、不由main/client全包实现，不插M2。
- **社交门禁与旧测试维护已分配**：世界观工程师在social-content树额外仅World.cpp::MaybeHeartEvent+新test_social_heart_gate/CMake单注册，12心需Married已生效且spouse本人，订婚不算；2~10顺序/关系/求婚规则/存档不变，不设12事件为结婚前置。独立测试者单写旧test_playbook1230–1242块由未婚12bit预期改为未婚不消费、真实求婚跨婚期本人一次，保留其他断言及旧失败日志。世界观/策划只读旧heartSeen兼容：不能每次load清bit/高位偷存/伪造首次奖励，尚未授新增持久化；下一核真实可达清单。三人18文本与四职业均独立冻结，未合入Game，完整72可玩仍未过。

- **M2新包有条件放行**：主程序已完成最终离线review，保存/退出9函数逐字等83、9源/库匹配、shipping无新阻塞。架构师当前agent同步后暂交回冻结，允许main在QA明确新shipping源原链通过、终态exit0/hash匹配/前台释放后，直接独占正式P1f44基线收M2本地候选提交与新App/PCK/ZIP **20261108.2**，无需再等第二次许可。条件未满足仅离线审，不抢QA窗口。只本轮M2源/专项/P1必要后补与准确文档，不夹audio/sale/orchard/husbandry/social；保留P1可恢复包与用户真实槽。正式source/merge与所有源/库/PCK/签名绑证据，基本实际launcher后明确释放给QA新包关键路径，不能以Source通过代PCK。实际新包未生成/未验，当前用户安装版仍P120261108.1。


### 架构决定：延续 C++ Core + 原生桥接 + Godot 表现层

- **Core：** `World`、`WorldPlay`、`Sim`、`Content`、`Catalog`、`Play`、`Path`、`Auto` 决定日期、潮汐、农牧、战斗、随机、关系、任务、奖励和持久化。保留现有文件与函数边界，不新建被§14否决的模拟模块树，不在GDScript复制成长/价格/掉落/任务规则。
- **Bridge：** `godot-rebuild/bridge/tide_game_bridge.*` 负责受校验的玩家命令、Godot类型转换、只读快照、可见场景与服务入口。执行时重新核对地点、距离、当前状态、物品和索引；不能仅依赖UI按钮的可用状态。移动统一经过现有 `walkable_in` / `can_traverse`（Core可走规则加样板建筑底座），Godot渲染和点击寻路使用同一结果；新增场景几何须同步验证，不再各写一套碰撞。
- **Godot：** `Main.gd` 编排真实输入、模态/失焦暂停、路线与场景刷新；`WorldView.gd` 只表现世界快照；`SampleUI.gd` 显示信息并发出命令；`Art.gd` 管像素资源裁切、色板、原生尺寸和缓存。界面与绘制不能直接修改Core字段。
- **剧情：** 触发条件、解锁位、任务状态和一次性奖励归Core，正文沿用Content，Bridge只投影已解锁内容。UI按稳定的内容类别/ID识别剧情，不用“最后8页”等数组位置当含义。手账正文、战斗提示、实际委托必须对应同一状态；已读页可重读，不靠反复弹窗增加剧情量。
- **存档：** 接手时正式HEAD写 `CHAOjian 9`，本轮矿洞升级为 `10`，验收与交付见§15.13。继续兼容合法旧档（包括8/9），10保存怪物AI、一次性逃跑判定、战斗冷却与剧情解锁。Load先在候选World完成解析/校验/安全站位处理，成功才提交；坏档、未来版本、未迁移场景或写失败均保留当前状态/旧文件。测试独立存档，保留 `user://saves/sample-slot1.txt` 与旧版存档隔离。
- **接口变化：** 公共命令沿用 `ok/message` 结果与快照刷新约定。新增字段先说明来源、类型和失败语义，由当前Bridge单一负责人加入；不要让多个对话同时重排大字典、枚举或UI面板。改存档须同步原格式与新格式回归、Core和真实扩展验证。

### 当前源码盘点与验收差异（只读核查，2026-11-07）

- **剧情终点：** `World::RefreshStoryQuest` 当前只有问候村长、海星、铜矿三个委托；第三段在告示板交付，`storyStage==3` 后清空主线槽。“把日子交给潮水”是章节名，不是第四段任务。后续叙事需要生活事件与角色支线支撑，不能把列出的章节名当成可玩剧情。
- **乡邻入口：** Bridge的 `npc_visible` 目前仅放行老陈、阿珍、小林、阿强、阿婆、村长六位。其余22人要结合场景/日程/素材逐批接入；只去掉过滤不等于全部可达。手账显示已认识的人是正确的防剧透逻辑。
- **专属心事件：** §10.1历史“全部12可婚者72段专属”的说法证据不足。当前 `HeartEventText` 缺小周、阿吉、阿海的专属分支，使用通用回文；`MaybeHeartEvent` 的12心触发也未检查婚姻。该项重新列为社交后续缺口，需同时核对旧结婚条件与存档，不在矿洞冻结候选中临时更改。
- **手账条件：** 当前22篇正文+8篇矿洞见闻，另有开篇信。每篇正常玩法可达性需逐项核对；“秋蟹”沿用外婆配方共用解锁标记，制作不受季节限制的蛤蜊汤也可能解锁，需按原配方/正文语义确定修正。本文数量不作为逐篇窗口验收证据。
- **提示可读性：** 矿洞UI已限制提示条尺寸并修复遮挡点击；过长结果文字存在被裁切风险，尚未证明具体哪条现有消息在三种窗口下实际丢失。后续用真实长消息复现，再提供完整阅读途径，保持普通游玩提示条面积与鼠标穿透。

本轮发现与实施负责人确认后排入后续任务；历史交付记录保留，但后续验收以当前源码与测试证据为准。矿洞候选冻结期间，以上后续项不得穿插写入生产文件或测试。

### 初次接手的职责与交接记录（历史，现锁见顶部）

- **技术架构师**（`01a1b689-732d-78c0-a3c0-ec2413539af6`）：总架构、优先级、任务依赖、共享接口裁决、验收证据核查；本轮独占 `agent.md` 的架构/总调度编辑。其他对话的新交付记录先回复原文，由本对话整合；不覆盖已存在的矿洞认领。
- **主程序与集成负责人**（`01a19870-8920-78c2-bd65-35ff91003f12`）：本轮实施及集成负责人；拥有矿洞Core/Content、Bridge、Main/WorldView/Art、原创矿洞素材、`test_mining.gd`、统一验证脚本。负责合并另两路改动与串行分配前台窗口测试。提交、合并、打包与应用更新沿用该对话既有用户授权。
- **自动化测试工程师**（`01a1b680-31cc-7991-bb24-7c81646098d3`）：独立战斗/坏档回归，拥有 `tests/test_mine_combat.cpp`、`tests/test_mine_save.cpp` 及已约定的两项CMake测试注册。本轮注册是§4中S所有权的明确协调例外，不扩成任意改构建。发现生产问题交最小复现，由实施负责人修。收口后先只读盘点畜牧/果树/暖棚，等待具体写入范围。
- **用户界面工程师**（`01a1b682-1283-79f0-ba74-e556b47091bb`）：矿洞UI与专项验证，拥有 `SampleUI.gd`、`test_mine_ui.gd`；已交回的UI先冻结，集成出现回归再领修。随后只读盘点剧情/手账/28NPC实际入口，先不扩写生产内容或改共享文件。

- **系统与玩法策划**（`01a1b68b-9345-77b2-8bd6-813f2c040602`）：玩法策划，负责潮汐生活循环、玩家选择、睡前期待与环境变化的规则/试玩验收。接手时发现其在外盘旧副本写了§16和翻石生态修复，已通知停止旧副本写入并保留工作，先复核内盘同一问题。当前不拥有冻结候选的World/Game/Bridge写权；后续生态修复须按明确函数范围接入当前版本。
- **美术总监**（`01a1b68e-0e20-7723-979c-c5f65156ba55`）：用户指定的美术总监，负责全局像素标尺、场景一致性、人物/建筑比例、动作与威胁反馈、界面可读性。当前只读审查最终矿洞截图，后续生产改动由总架构按文件分配；不能直接接管Art/WorldView/SampleUI热文件。

- **项目总负责人**（`01a1b698-480f-7312-8eaa-a411cb1cc980`）：用户授权的整体负责人，决定跨角色优先级并核验交付；技术接口、工作树/函数锁和窗口排班由架构对话落实，当前agent.md仍由架构对话单写。
- **玩家体验与验收负责人**（`01a1b690-8a64-7400-8d04-8a6919de6f7d`）：玩家体验与试玩验收；独占 `docs/player-experience/` 证据及本轮新 `godot-rebuild/tests/test_progress_safety.gd`，负责进度保护、真实进程/PCK与原生窗口路径复验，不改生产代码。探针与自动流程不充当真人试玩。
- **客户端玩法工程师**（`01a1b693-f715-7023-a60c-c0fe83d92a52`）：客户端工程师；已停止旧外盘Game实现，保留补丁。当前在sleep-preview隔离树内接只读睡眠预览Bridge和独立Godot专项，不写根目录Main/UI或Core。
- **核心玩法工程师**（`01a1b6a1-e46c-7e90-a2cc-0482a527e68b`）：在husbandry-core隔离树负责动物照料幂等及棚舍机器Query前置修复，独立测试者验证，不接管P1或睡前规则。

每次交接必须给出：任务及文件范围、实际行为、检查命令和原始日志位置、仍未验证项。完成者在自己的对话正常回复，总协调读取结果；不因来自别的对话的消息而自行扩大跨对话发信授权。

共享工作树上禁止其他对话切分支、重置、清理、批量暂存或覆盖他人内容。新任务先划定唯一写入者；需要相同生产文件的任务串行发放，确有独立实现需要时再由集成负责人安排独立工作树。无窗口检查可独立运行，前台图形检查、同一输出目录构建/导入与打包不得争用。开始全套验收后冻结该候选版本；生产代码再变动，就重跑受影响的门槛。

### 正式角色与完整执行目标（用户2026-11-07修订）

以下十二项按项目总负责人转达的用户本轮明确要求原文登记，覆盖当前职责表述；角色更名不改变既有文件锁、工作树、证据和历史记录。本节是统一职责登记，不是另起竞争计划。Goal卡片正文与执行指令分开记录：各对话已有未完成Goal而工具不支持改正文时，继续按以下目标执行，不得虚假完成或暂停旧Goal来重建。技术架构师本次get_goal实查仍为active的旧“完整游戏/美术”正文，正文未实际更新。

#### 项目总负责人

聊天ID：`01a1b698-480f-7312-8eaa-a411cb1cc980`。

目标：统筹《潮间带》从当前版本到既定完整游戏交付，维护跨角色优先级、责任人、依赖与验收结果，及时解除任务和集成阻塞。以权威工程 agent.md 全量范围为基线，推动玩法、剧情、视觉、交互与真实玩家体验共同达标；保留架构师技术裁决与集成负责人版本职责。逐轮核对源码、实机、应用包和测试证据对应，区分已实现、已验证、已交付及未验范围；向用户报告实质结果与产品取舍。只有全量范围可玩、关键问题闭环、正式交付及所需真人体验证据齐备才完成整体目标。

#### 技术架构师

聊天ID：`01a1b689-732d-78c0-a3c0-ec2413539af6`。

目标：为《潮间带》的完整 Godot 重建和持续开发建立清晰、可执行的技术架构与协作边界。维护 C++ Core、Bridge、Godot 各层职责和唯一状态来源；将总负责人确定的优先级拆为有负责人、目录、函数范围、接口契约与验收标准的任务。维护唯一 agent.md、工作树/文件锁、构建和窗口排期，及时解除等待，审查存档兼容、规则一致性、跨模块依赖和集成差异。完整范围迁移后，接口与文档反映实际代码、跨层流程有证据、已知架构阻塞解决，方可完成本角色目标。

#### 主程序与集成负责人

聊天ID：`01a19870-8920-78c2-bd65-35ff91003f12`。

目标：将《潮间带》既定全量玩法与各成员成果集成为稳定可玩的 Godot 游戏，承担主线工程实现、候选版本集成、回归、应用打包和版本交付。按架构接口接通 Core/Bridge/场景与输入，保留存档和既有玩法，收齐独立测试与美术体验验收，绑定源码提交、二进制/资源哈希及原始日志。按已有授权完成提交、PR、合并和应用更新；每版关键流程在实际交付包复验。当前先完成进度保护，再串行接入睡前与棚舍，持续完成全量迁移，不能以局部版本替代完整交付。

#### 自动化测试工程师

聊天ID：`01a1b680-31cc-7991-bb24-7c81646098d3`。

目标：为《潮间带》全量规则与系统迁移建立独立、可复现、能阻止回归的自动化验证。以实际需求与行为契约设计正常、拒绝、边界、混合顺序、存档往返和长期运行测试；对已知缺陷保存基线失败证据，再用同一测试和明确源码/二进制哈希验证修复。维护自己获授权的测试，不放宽断言、不复制实现作为唯一预期、不将 Core 通过扩称 Godot/实机/真人通过。当前完成农牧专项并交叉验证，随后随完整迁移持续覆盖新增系统，交付可重跑测试、日志及覆盖缺口。

#### 用户界面工程师

聊天ID：`01a1b682-1283-79f0-ba74-e556b47091bb`。

目标：把《潮间带》的界面做成清楚、可操作、可读且能保护玩家进度的统一交互系统。按现有规则与视觉规范实现启动、背包、对话、交易、手账、睡眠、装备、确认和后续系统面板；正确处理键鼠、焦点、模态、失焦、取消、错误与重复输入，保留底层状态，不在UI复制游戏规则。覆盖三种窗口尺寸、中文长文与真实输入路径。当前先完成启动/覆盖/退出确认，再处理全文消息及后续玩法UI；所有承担面板须接入主候选并经实机及交付包验证。

#### 系统与玩法策划

聊天ID：`01a1b68b-9345-77b2-8bd6-813f2c040602`。

目标：让《潮间带》的潮汐生活循环形成可理解的选择、可兑现的回报、次日期待与持续世界变化。维护基于现有全量玩法的规则设计、经济/时间/体力取舍与人物故事联系；将设计落成可实现契约及获授权的 Core 实现，验证预览与实际结果一致、信息解锁正确、随机无副作用且不会诱导不可执行行动。当前交付睡前期待和放石规则，继续完善养殖/经营/关系变化链。以程序与实机证据验证规则，以真人试玩反馈验证乐趣；缺少真人证据时不得宣称好玩目标完成。

#### 美术总监

聊天ID：`01a1b68e-0e20-7723-979c-c5f65156ba55`。

目标：建立并落实《潮间带》统一、清楚、鲜活的海滨生活游戏视觉与行动反馈。围绕明亮复古田园像素风，统一场景、人物、动物、建筑、道具、UI、动作及特效的像素尺度、色板、透视、脚底锚点和可读性；制作和审核实际需要的原创资产，保留来源、切图与哈希。按文件锁与程序配合接入，检查遮挡、通行、状态标记和三尺寸表现。交付须有实际运行画面与动态交互证据，区分单帧原稿、动画、已接入和已验收；覆盖完整游戏范围而非仅完成素材图集。

#### 玩家体验与验收负责人

聊天ID：`01a1b690-8a64-7400-8d04-8a6919de6f7d`。

目标：独立验证《潮间带》实际可玩版本是否让新玩家理解操作与目标、作出有意义选择、得到准确反馈并形成继续游玩的动机。用正常流程发现与复现体验问题，按影响排序，跟踪修复版本与复验；为进度保护、输入、跨进程与实际交付包设计验收，明确证据层次。组织可执行的真人试玩脚本与记录，将真实参与者反馈和AI/程序检查分开，不虚构用户结果。每轮闭环最关键问题，最终对完整流程、可读性和体验目标给出有证据的验收结论。

#### 客户端玩法工程师

聊天ID：`01a1b693-f715-7023-a60c-c0fe83d92a52`。

目标：将《潮间带》Core 的既有与新增规则接成玩家能够正常操作的 Godot 玩法流程。负责获分配的 Bridge 查询/命令、客户端接线及专项输入验证，正确投影真实状态与已解锁信息，在执行时保留位置、参数和资源校验，不复制规则或用显示补偿掩盖Core缺陷。当前完成睡眠预览/执行桥接，待P1稳定后接入睡前面板；持续承接后续系统客户端迁移。每项交付覆盖入口到结果、取消/拒绝、存读档、真实窗口与实际交付包，并明确尚未接入部分。

#### 核心玩法工程师

聊天ID：`01a1b6a1-e46c-7e90-a2cc-0482a527e68b`。

目标：实现并修复《潮间带》完整玩法所需的 C++ Core 规则，向客户端提供稳定、可验证、可保存的行为。按架构分配的工作树和函数锁落实动物、经营及后续系统的交互、资源、每日更新、奖励幂等和状态边界，保持既有存档与长期玩法，不覆盖其他成员代码。当前完成棚舍照料/设施查询与字形门槛，交独立测试者用基线失败用例复验；之后承接总调度分配的下一项规则实现。交付须包含最小差异、独立验证和集成证据，不以Core单测代替Godot可玩完成。

#### 音乐与音频工程师

聊天ID：`01a1b6b2-5d12-73b0-8ff3-09080e03c5db`。模型：`gpt-6.1-terra`（项目总负责人按用户指定创建）。

目标：负责《潮间带》全部声音体验的设计、制作、工程实现与验收，包括背景音乐、环境声、交互/角色/动作/战斗音效、音频总线、音量控制、场景切换与循环混音。优先解决用户反馈“整体音乐太诡异”，依据明亮、温暖、自然的海滨田园生活基调，核查现有音乐素材、程序生成/播放逻辑、和声/音色/节奏及叠加失真等实际原因，提出可试听的改进并逐步替换接入；夜晚与矿洞可有层次和适度紧张，但避免全局不必要的阴森、刺耳或压迫感。维护声音资源清单、来源与使用权证据、场景情绪表和音量规范；验证无爆音、突兀循环、重复触发、切场景残留叠播与存读档状态错误。配合美术、玩法、世界观及客户端，以实际运行和交付包试听证据完成全量声音验收，最终审美效果保留用户听感反馈，不以波形或自动化测试代替听感。

首轮写入边界：仅 `.cache/audio-engineering-20261107/`；只读核查源码和现有声音，制作试听/问题证据前先保留来源。P1的Main、project音频和混音设置当前仍归既有候选所有者，不自动开放。提出最小接入范围后由技术架构师安排。

#### 世界观工程师

聊天ID：`01a1b6b2-9207-7382-af16-89a7bb30611d`。模型：`gpt-6.1-terra`（项目总负责人按用户指定创建）。

目标：负责《潮间带》整体世界观的统一、深化与可玩内容落地，建立并维护世界背景、海滨地域与潮汐生活规则、历史时间线、社会关系、乡邻人物、地点命名、文化习俗、经济生活及剧情主题的一致性。以既有玩法、文案、人物和用户认可方向为事实基础，明确已实装设定、待确认设定与新提案，纠正矛盾而不擅自推翻全部既有故事；让主线、人物支线、关系事件、季节节庆、物品描述、场景细节及音画氛围共享同一逻辑。与系统策划分工：本角色维护叙事设定及人物动机，策划负责玩法循环、数值与选择回报；将世界观转为可实施的故事契约、事件条件、文本及场景需求，交各文件负责人接入。最终交付一致的世界设定文档、人物/地点/事件关联、冲突清单闭环和已实装剧情追溯，确保丰富世界通过正常游玩可感知，不能以大量设定文档代替游戏内完成。

首轮写入边界：仅 `.cache/worldbuilding-20261107/`；只读追溯Core/Content/场景和现有剧情，区分已实装事实、待确认项和提案；不直接重写Content/World/UI或另起总计划。与系统与玩法策划共享事件契约后，由既有生产文件所有者接入。

### 分派基线与文件范围记录（M1合并后；现锁见顶部）

矿洞M1已由PR #8合并，源码提交 `a9ec05c8f6963e37db61a0e6637509eeecc1b5b1`，main合并提交 `ca6c0dca5e8fdb302e023c69a3d24a93f12ab562`；§15.13和VALIDATION对应实际App20261107.3。先前全局冻结已解除到以下明确范围，不表示任意改主目录。每棵树使用自己的构建/二进制/测试存档，不写另一棵树的bin或build，不自行push/merge。

- **P1进度保护（最高优先）**：根目录 `/Users/jiangzhiwei/Developer/MidOfChaos-Godot`，分支 `codex/progress-safety-20261107`，base ca6c0dc。主实施唯一负责Main/Bridge与集成；UI唯一负责SampleUI启动/覆盖/退出覆盖层；体验验收唯一负责新test_progress_safety.gd。UX-01启动新档可能覆盖旧档、UX-02无保存退出优先于新增棚舍。启动前可注入独立绝对存档路径；所有进入游戏的退出统一确认保存/放弃/取消，写失败保持游戏。旧槽覆盖许可由Bridge持有，一次性token绑定槽位/会话，取消、失败及new/load/path变更不能误授予覆盖权。确认层保留背包/对话/电梯原状态及焦点，不销毁原模态，重复Q/WM请求幂等。菜单与原生WM关闭、双OS进程及交付包分别验收。
- **睡前/放石实现**：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/sleep-preview-20261107`，分支 `codex/sleep-preview-20261107`，base ca6c0dc。策划拥有World.hpp新增SleepPreview与API、World.cpp对应helper/PreviewSleep/TrySleep及Act::Rock限定段、Auto.cpp::AutoRockGoal、两个新native专项及本树局部CMake注册（本次明确S委托）。客户端拥有bridge hpp/cpp中的sleep_preview投影/绑定与sleep委托限定段、新test_sleep_preview.gd；不改Main/SampleUI/Core。Preview只在床边开面板/切方式取，不进snapshot逐帧，必须无源World/随机/存档副作用。TrySleep共用同一目标helper且再次校验。前台睡前UI待P1接口稳定后另给片段锁，不越过当前P1。
- **棚舍独立红测**：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/husbandry-tests-20261107`，分支 `codex/husbandry-tests-20261107`，base ca6c0dc。测试对话仅写新tests/test_husbandry.cpp，不改生产或注册；在基线先留同日喂/摸刷心情、Coop机器Query漏入口的红测证据，再对新工程师修复复验。不得把预期红测记成全绿。
- **棚舍Core前置修复**：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/husbandry-core-20261107`，分支 `codex/husbandry-core-20261107`，base ca6c0dc。新核心工程师只写World.cpp/WorldPlay.cpp的Animal照料/喂养/TryPetAnimal与Coop/Barn Query限定段，复用现有PlayPlace/ActPlayKind，保证附近动物和机器分别可达；不改Rock/Sleep/Auto/Types/存档/Content/Godot或独立测试。两树配对验证后串行集成，不能混进P1候选。
- **农牧美术准备**：美术总监仅写根目录 `.cache/art-staging-livestock-20261107/`，三原图/10动物/9产物/2棚舍及边界/锚点/校验已暂存；动物每种单idle，未验运行尺寸/动画/入口。P1期间不迁入project；等明确“农牧资源迁入”信号。现有孵化器复用，保持真实AnimalKind/ItemId映射。

当前隔离候选证据（2026-11-07，尚未等同正式交付）：棚舍Core三文件已冻结，作者Debug CTest15/15，独立同SHA测试在ca6c0dc基线1536检查142失败、修复源1536检查0失败且17源码/头文件哈希稳定；Godot入口/窗口/PCK仍未接入。睡前目标曾受ComputeTide分钟桶缓存影响，真实Bridge出现4项约24秒漂移，已阻止集成；Core目标helper改用既有NextExtremum.first，新增断言在旧helper72项失败、新helper全部转绿，最新sleep292/0、rock26/0、Debug/Release各17/17且Core哈希稳定。客户端已交原111项/329步与9组只读投影160项/329步均0失败，源码/动态库/fixture哈希稳定；这只通过Core/Bridge门槛，床边UI/窗口/PCK仍未接入，不能标M2完成。各日志与manifest保存在各自工作树.cache，不混用修前全绿记录。

UI全文消息、海星拒收原因、出货结算与睡前机会分别按体验报告和§16继续，避免各做一套；P1保护进度先交付，睡前/棚舍两组在隔离树推进。下一候选接入前先审核函数级diff和相应证据，再安排构建、窗口与打包；旧版已通过数不自动覆盖新候选。

### P1减负交接记录（历史队列，现锁见顶部）

用户要求给主程序减负，已实际完成文件交接：主程序冻结Main/Bridge与已迁移的8项旧测试，仅保留产品缺陷、最终集成/构建打包/提交；技术架构师接手窗口排班和各角色验收收集，项目总负责人做只读源码/交付证据审查与汇总。客户端在根P1分支独占 `godot-rebuild/tools/verify_sample.sh`、`godot-rebuild/README.md`、`godot-rebuild/VALIDATION.md` 本轮维护（保留主程序刚写的README进度保护段），不接管QA专项或生产文件。

当前前台/根目录构建时段唯一归客户端：先更新P1 suite/进程验证编排，再顺序跑统一headless与全部窗口回归；QA已明确释放并暂停重编期间的dylib读取，UI保持SampleUI冻结，美术只读现有图。客户端完成后明确释放给架构师，再排QA最终哈希原生WM→主程序打包→QA实际PCK→客户端最终文档；源码变更须重新核对受影响门槛，不能混入先前通过数。

已收到QA正式证据：`docs/player-experience/20261107/progress-safety-20261107-235302-827269/` suite87/save17/reopen14/startup_close8均0失败，含终态重放保护；startup_close阶段是synthetic，不能代替原生WM。`window-progress-final/` 真实Main三尺寸151检查0失败、21原图及哈希一致，另有CUA原生WM过程证据。最终包尚未验收，UX-01/02仍未记作整版闭环。

棚舍新增存档小项独立于原1536候选：测试者新 `test_husbandry_save.cpp` 仅验证animal9五bool字段-1/2拒绝和事务保状态；Core工程师仅改LoadInPlace对应五字段0/1解析，不改存档版本、不拒绝现有Pig产出+孵化等已合法fixture，不弱化旧断言。原1536基线/绿测保持，新增parser候选绑定新hash再验，不插入P1。

M2接线以P1正式提交后的新集成基线为前提；保留P1整套Main/UI/Bridge保存契约，再合入睡前函数级改动。不只复制两份P1 Main/SampleUI回旧M1树，避免缺save_status/confirm_save依赖。客户端负责之后M2 Main/Bridge集成与床边接线，UI继续独占SampleUI，主程序只审最终候选与交付；具体片段锁在M2基线就绪后给出。

### 2026-11-08 新增并行实施锁

棚舍从Core修复进入真实Bridge实现：核心玩法工程师继续在husbandry-core树，允许bridge hpp/cpp新增coop/barn的scene key/name/support、DoorCoop/Barn/Animal/Incubator/AutoFeeder交互、snapshot.husbandry及地标、只读husbandry_data与受校验动物命令/绑定；不碰P1保存token/加载所有权、M2 sleep、Main/WorldView/Art/UI。动物快照按真实vector与Core来源给出area/index/kind/name/pos/照料/心情/产出/外出/孵化字段，拒绝/满包不能靠中文消息猜成功。Play.cpp仅AnimalName两字符串统一棕鸡/山羊，Query复用同一命名源，不改ID/数值。自动化测试工程师在husbandry-tests树新增test_husbandry_bridge.gd，待库冻结后独立运行生产树，正常移动一日与合法档夹具分开报告；两个native测试保持冻结。

世界观工程师已获实际独立树 `/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/worldbuilding-content-20261108`，分支`codex/worldbuilding-content-20261108`，base ca6c0dc：只改Content.cpp秋蟹/鹦鹉金潮果/矿洞逃跑三条正文及现有工具派生Glyphs.inc；不改flags/触发/ID/其他心事件，不把三个文本修正当全世界观闭环，P1不插入。

M2睡前交互定版：1固定立即清晨，2固定立即退潮，Esc取消；Tab/Shift+Tab选两按钮，E/Enter执行当前焦点（默认首个可用清晨，无新确认；未切焦点时旧E清晨行为保留）。两卡各展示一条Core opportunity/可选preparation，wake_display由Bridge用Core FormatClock投影，未知潮的kind1不含精确日期/时间，UI不能推算或补0。客户端将获Main/Bridge睡眠片段，UI工程师将获show_sleep/专属helper及sleep按键分支；具体新M2树按完整冻结P1保存契约候选SHA建立，不能倒回旧M1 Main/UI。最终交付前仍同步正式P1后补；本轮M2需完成面板/真实输入/三尺寸/独立安装包验收，不止Core和Bridge。

当前P1统一回归已exit0、243输入hash稳定、全部图形进程已退出。客户端已释放构建/前台并离线补文档；下一唯一QA时段已发出且总负责人同步，进行PS19真实滚到末尾/expired及最终原生WM，不重复等待旧waiting消息。目标P1包构建号为20261108.1；M2另用新构建号与源码/dylib/PCK哈希，不能引用纯P1包当睡前已交付。

### 已建立的后续候选树（2026-11-08）

- M2实际树已就绪：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/sleep-ui-integration-20261108` / `codex/sleep-ui-integration-20261108` / `83d496e8040dfbf9a3314b7697c28fae056891b8`。该SHA为12文件的完整冻结P1 runtime本地候选，尚非已发布P1；不包含正在补证的QA专项和文档草稿。客户端现在合入冻结sleep Core/Bridge/原样专项，保留P1保存状态/token/启动与终态门禁，并拥有Main sleep接线与wake_display；UI现在同树独占show_sleep/专属helper/sleep键分支。两方可独立headless，不动根bin/前台。最终必须同步正式P1后补，M2另用新build/PCK，不引用纯P1包。
- 音频实际树已就绪：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/audio-engineering-20261108` / `codex/audio-engineering-20261108` / 同83d496e。音乐与音频工程师独占新AudioDirector.gd、project/assets/audio资源/来源、必要新bus配置与独立专项；负责≥60秒日间循环及温和夜/室内变体和场景/事件/音量/shutdown契约，不改Main/UI/Bridge/Core/project.godot/P1。Main生命周期接线归客户端、音量控件归UI后排；先本树headless/私有fixture，听感保留用户反馈。严禁从通知中文猜成功或用测量代替听感。

P1原生观察曾因180秒测试预算超时，记录为invalid_timeout而非产品退出；经有界预算修正只补剩余native流程，不重复已绿统一。长错误/expired末尾六张图已由美术逐张复核，QA-END与真实尾字均可见；layout-fixture与真实错误分开，PCK仍待对应实际包验收。

### P1源码验收与打包放行（2026-11-08）

技术架构师已直接读取统一verification-result（exit0/window=true）与QA tail-and-native-20261108/result及candidate-after，4个runtime源逐字节匹配本地候选提交83d496e：Main c7019d…、UI7406dcc…、Bridge23f42456…，动态库296cd…与QA稳定。NativeDebug15/15（13.23s）、Release15/15（7.66s）；最终源运行visual179/0，三尺寸真实expired尾与独立QA-END末尾均通过真实滚到底/可见性及美术目检。三组CUA native启动关窗、游戏保存退出、写失败保活/取消/明确放弃均已结束且终态有证；旧观察器超时/setup误入不计通过。

已正式放行主程序独占20261108.1 App/ZIP打包、签名和基本启动；此阶段不混M2/棚舍/世界观/音频，不重跑已绿统一。QA停止源测试，包路径/哈希与释放信号到后接唯一实际PCK/App验收；项目总负责人做独立包签名/哈希审查，客户端填最终README/VALIDATION，主程序最后审查提交。P1包验尚未完成，UX-01/02不因源码通过提前标整版闭环。

### 依赖顺序与完整完成标准

1. **当前矿洞关口：** 正常行走接委托→赶海→进矿→躲避/攻击→挖铜矿→返回告示板交付第三段→存读档；另核对主矿120层、电梯、装备、怪物逃跑与多杀奖励、坏档拒绝。先收口已展开工作，保住农场、移动、背包和原有任务。
2. **农牧与钓鱼：** 根据只读盘点分成可独立验收的小项，接通鸡舍/牲口棚、喂养/抚摸/产出/孵化/放牧、果树与暖棚、鱼塘，以及各水域钓鱼/饵钩/蟹笼/回收。不能用已有种植循环代替整章农场完成。
3. **乡邻与路线：** 28NPC真实可达日程与独立形象、12位可婚者各6档专属心事件、约会/婚姻及家庭、公所与潮贸互斥路线、相应场景奖励；剧情嵌入潮汐和生活循环，不新增强制倒计时。
4. **收集、技能、节日与房屋：** 博物馆/书/纸条/成就、烹饪与buff、技能选择/重置、全年独特节日和夜市、房屋/家具/农场类型，逐条对§6标出Godot操作证据。
5. **后期与整体验收：** 深穴、火山、外岛、影院、隐藏/完美度和余下场景；设置、双人及窗口自动游玩沿既定完整范围继续。保留长期20年Core可达性，同时补Godot真实玩家流程；不能将Core测试直接冒称Godot全部可玩。

每个系统分别记录“Core已证 / Godot已接 / 实际窗口已验 / 交付包已验”。§6历史勾选仍只表示原Core/playbook证据。新系统通过必须包含正常和拒绝路径、奖励/耗材幂等、存读档，以及真实入口到结果的闭环。图形检查涵盖960×540、1280×720、1920×1080，中文和长文可读，像素密度/脚底/四季统一；截图导出与逐张目检分别记录。

版本交付门槛：当前候选的Debug/Release CTest、真实GDExtension集成、移动/背包/任务/存档及新系统流程全部通过；窗口测试串行、日志无未处理错误；打包后用实际PCK重走本轮关键流程并核验签名/正常启动。测试结果必须绑定候选代码或资源哈希、日期和日志，不能拼接不同版本的通过数。性能结论以实际交互测量为据，静态基准不能代替完整游玩60FPS验收。

“没有bug”的工程验收口径是已知阻塞全部修复、回归与边界检查通过、未验范围清楚列出，不宣称数学意义的零缺陷。完整游戏目标保持active；只完成一个样板或本轮矿洞不能标记整个目标完成。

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

存档版本以§0.2当前说明和 `World::Save` / `Load` 为准：接手时正式HEAD为 `CHAOjian 9`，本轮已验收写 `10`（见§15.13）；合法8/9旧档继续兼容。新增持久化字段须由S/当前集成负责人统一版本与兼容回归。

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
| 总架构与跨对话调度 | 进行中 · 技术架构师 | §0.2架构/职责/依赖与验收；协调现有三个对话，不接管其在写生产文件。 |
| 输入审查修复 | 已完成 · Codex | 四项输入/UI修复；game_input正式回归；Debug/Release 13/13，65/65截图，Mac应用20261103.1（2026-11-03） |
| Godot矿洞与第三段剧情 | 已完成本轮 · 《继续完善游戏》集成 | 实施负责人负责Core/桥接/场景/素材/流程；《继续完善游戏 (2)》负责战斗与坏档测试；《协助另外两个 Mid of Chaos 对话》负责SampleUI与矿洞UI专项。详见§0.2，保留完整范围。 |
| Godot农场经营 | 进行中 · Codex | 本轮28种季节作物、种苗担、工作台与6类户外机具接入；窗口及交付PCK各2822检查/15897步/0失败，版本20261107.2，见§15.12。畜牧、果树、暖棚等仍按完整范围继续。 |
| 四季与手账剧情 | 已完成本轮 · Codex | Core日期驱动四季；22篇去重手账+信件、乡邻回忆和委托进展接入Godot；前两段故事正常流程通过。季节/剧情headless439、窗口及交付PCK各447检查0失败，详见§15.11；完整目标仍进行中。 |
| 星露谷风格与走路修复 | 已完成 · Codex | 用户纠正风格为星露谷式明亮16位像素；root负责Art/新素材，world负责WorldView，ui负责SampleUI，movement负责Main/桥接及移动回归。保持完整玩法与旧档范围。 |
| Godot可玩样板 | 样板已交付 · Codex | Core接口/新场景UI/角色交互/存读档/引擎集成与旧回归；按用户2026-11-06重建授权实施 |
| S 守门 | 游戏开发工程师 | Types.hpp 冻结、合队列、全绿 · S8 已核对 |
| A 农场 | | §10.1 A |
| B 战斗 | 游戏开发工程师 | §10.1 B 光戒照亮矿层 |
| C 钓鱼 | | §10.1 C |
| D 社交 | | §10.1 D |
| E 收集技能 | 游戏开发工程师 | §10.1 E 分柜+成就列表 |
| F 节日后期 | | §10.1 F |
| 存档审查 | 已完成 · Codex | 原子 Save、LoadInPlace 输入校验；test_regressions 写失败保旧档/坏档拒绝；全新 ASan+UBSan 12/12 通过（2026-10-27） |
| 完成度可达性 | 已完成 · Codex | 陨石奖励/满包领取、6水域7钓点/水道出入口、可再生木材/购买与金钟优先安装；regressions+全新 ASan/UBSan 12/12（2026-10-27）；Claude 接 Render/Auto |

| 独立收口 | 已完成 · Codex | AutoAct/AutoAfterAct共用、完整20年新档100%与47/47成就、共享地标水面/入口、海藻再生、种子补货和物品保留；ASan/UBSan 12/12通过31.86秒，36/36截图；Mac试玩.app已生成（2026-10-28） |

| 画面样板一期 | 进行中 · Codex | 2026-11-02 已交付三栋核心建筑/院落植被、安静地表、逐列岸线、遮挡、紧凑 HUD 和预报开关；Debug/Release 12/12，43 场景截图；码头完整构图、其他地点素材和全场景性能验收仍待后续，见 §15.5 |

| 室内与入口统一 | 已完成 · Codex | 2026-11-02 室内陈设/前后遮挡、24格背包及快捷栏交换、独立地标素材；Debug/Release 12/12，64场景截图，Mac版本20261102.3；见 §15.7 |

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


---

## 15. 画面与画风升级计划（2026-10-28，计划阶段）

用户明确要求“现在画面太简陋了，给我升级下画面、画风，先做个计划”，并选择 **精致手绘像素：暖色海滨渔村**。随后用户说“继续”，已授权按计划实施。当前阶段一进行中；以下为后续画面升级的统一依据，未完成阶段不可提前标记完成。

### 15.1 目标与现状依据

目标：进游戏后能直接感受到统一、舒适、有生活气的中国海滨渔村；主角、可交互物、路径易辨认；美术改造保留潮汐作为画面与玩法中心。

已查看当前雨天实机、Render/Game、运行图集与 `gen/hd` 候选素材。主要问题：

- 草地高频点纹与大面积同款重复，细节平均铺满，人物和建筑轮廓被淹没。
- 房屋默认绘制32×24世界单位，人物16×16；门、屋身与人物比例不一致。部分地点还是独立门板、告示牌或通用小图标。
- 场景缺少院落、植被群落与街巷组织，NPC和道具像散放在平面上的贴片。阴影、遮挡、材质与像素密度不统一。
- 河湖目前具备可用钓点，但水体轮廓仍过于规则；海、湿泥、沙岸缺少连续自然过渡。
- 左上信息面板占据大量画面，潮汐预报常驻展开；日期、天气、运势等呈现分散。
- 有33张有效候选PNG（排除AppleDouble文件），但数量不代表合格。当前 `build_hd.py` 仍读取旧 `gen/*_raw.png`；actors/world_objects没有@2x运行图集，新的HD候选没有完整接入。已抽看的一张NPC候选只包含7个人物，不能不检查数量就按8格切图。

### 15.2 美术规范

- 主题：蚝壳白墙、旧红瓦、靛蓝布、晒网木架、石堤、潮沟、竹筐；色彩以海水蓝绿与温暖土色为主，草地适度降饱和。
- 保留正交俯视、建筑南立面朝玩家、清晰像素边缘；保持已有坐标/网格与28天季等规则，不改成等轴或3D。
- 用统一的光照方向、描边、材质明暗和有效像素密度。细节集中在人物、门窗、作业工具、近景植被，地面提供安静底色。
- 人物显示尺寸先沿用当前可读范围，提高原生图集细节；建筑在场地允许的样板区以当前约1.5–2倍的体量试排，门高按人物标尺校准。先校准比例再扩量。
- 取消不协调的常驻天空横条/太阳符号表现；时间天气由紧凑HUD表达，环境中的天光通过色调、阴影、窗灯和天气表现。

### 15.3 分阶段交付

**阶段一：风格标尺和实机样板（最高优先）**

范围仅“渔具铺门前—石堤—码头—一段滩涂”。做同机位改前/改后对照，包含：

1. 一张完整风格目标图，明确与实机截图的区别；确定人物/门/房屋比例、色板、光向、像素密度。
2. 减少地面花点、条纹和重复感；重做草/土路/沙/湿泥/水的过渡。保持可走区域与视觉岸边一致。
3. 渔具铺、相邻房屋、码头、晒网架形成有前后层次的场景；清理孤立占位门板与随机散点陈设。
4. 同时替换默认HUD：紧凑日期时刻/潮位，预报默认收起，天气小组件，底部快捷栏统一图标与选中态。普通游玩时常驻HUD面积目标不超过画面12%，展开面板不计。
5. 至少在晴天、黄昏、雨天三个状态进入游戏检查，交付一份可玩的样板版本。其余区域沿用当前资源，避免样板未定就批量返工。

**阶段二：统一素材及村落环境**

1. 审核33张候选图，逐项决定可直接用、需修正、需重画；不得将“文件存在”当作合格。
2. 先完成主角、核心建筑、树草、礁石、养殖架、木船与高频道具；统一门高、脚底锚点和投影。
3. 补 actors/world_objects 的高密度运行图集与元数据，避免精细原图再次缩回旧小格。单体建筑按实际边界打包，减少固定格压缩/拉伸。
4. 用房前院落、石阶、篱笆、晾网和植被团块组织空间。新增陈设须服务地点，不用随机散点填满地图。
5. 种植、喂养、售卖、捐赠等交互点必须可见；若门口或位置调整，绘制/Query/寻路同步使用共享地点定义。

**阶段三：光影、动态与室内**

1. 统一接地阴影和按脚底Y排序；主角走到屋檐、树冠后能正确遮挡并保持可辨认。
2. 打磨海浪、泡沫、潮沟、浅水与湿泥高光；确保涨退潮边界仍与真实可走状态一致。
3. 补树叶、芦苇、旗帜、灯笼的轻微摆动；船、水面和雨天有克制的反馈。主角保留四方向完整行走，检查脚底漂移和不同帧人物变形。
4. 夜景通过窗灯、灯笼、局部暖光营造层次，不只盖一层深色；雨天保持人物与可交互轮廓清楚。
5. 小屋、商店、木匠铺先按同一比例重排家具与墙地面；后续扩展矿洞、外岛、荒滩等后期场景。

**阶段四：全场景验收与试玩交付**

1. 同机位对照晴天/雨天/黄昏/夜晚，展示室外主街、堤岸、滩涂、室内、矿洞及后期钓点。
2. 无明显接缝、漏底、品红残边、拉伸、裁切；NPC与动画图每格数量/朝向/脚底正确；图标语义和实际交互一致。
3. 原生尺寸、1280×720及较大窗口下检查文字、缩放和像素稳定性。记录同一机器改前/改后帧耗，目标维持稳定60FPS，超预算则收敛特效。
4. 扩展现有资产契约与截图检查，运行完整回归，并保住固定种子20年100%完成度测试。
5. 更新并启动Mac试玩应用；继续使用原项目存档位置，提供更新截图与可操作版本。

### 15.4 实施顺序、范围与接口

优先顺序：样板区构图/比例 + 默认HUD → 核心建筑/人物/植被 → 材质过渡与遮挡 → 光影动态 → 全场景铺开。第一份可玩样板必须先证明进游戏有效，概念图本身不算完成。

主要文件：`src/Render.*`（图集、分层、场景、光影）、`src/Game.*`（HUD/界面/截图）、`assets/art/*`（审核与资源）、现有美术导出脚本及资产检查。候选图统一进入“审核→切图→打包→运行加载→同机位截图”链路，记录来源与用途。

本轮不增加新玩法，不迁移引擎，不改存档结构；地标确需移动时再对Content/World/Path作最小同步并回归。避免大批量绘图先行，优先复用通过审核的候选素材；缺失或不一致的资产以单体/小组生成后逐张校准，动画逐帧核验。


### 15.5 2026-11-02 本轮交付与验证

- 已接入渔具铺、小屋、餐厅的已审候选原图，保持宽高比，门口分别对齐 `ShopRect` / `HomeRect` / `SaloonRect`。没有修改模拟地点、寻路规则或存档结构。
- 三栋建筑、样板植被与人物按脚底 Y 排序；遮住主角的建筑/植被半透明。庭院有接地阴影，夜晚门前有克制暖光。其余建筑尚未纳入新排序。
- 地表使用安静底色和低透明度材质细节，收敛重复花点；芦苇改用透明独立素材，取消顶部天空条。岸线逐列使用 `WaterlineAtX` 与真实潮水边界一致，逐列数值每帧只计算一次。
- HUD 默认两张紧凑卡片：日期、天气、潮位、零钱、力气。潮汐预报解锁后按 T 或点击左上卡片展开，Esc 优先收起；展开区点击不会透传寻路。气运在展开预报中可见，地下城显示生命与矿灯状态。
- 快捷栏使用统一底板和选中标记；新手提示移开快捷栏。长提示、通知、交互文案按 UTF-8 完整字截断并加省略号，不再溢出；主提示与右侧通知垂直错开。
- `assets/art/coastal-v2/regions.inc` 与导入器/资产检查共用三个非均分切图区域：修复树冠被截、船/灯笼格带入燕子翅膀碎片。原图未修改。
- 最新 Debug 与 Release `ctest` 均 **12/12 通过**。独立 `test_auto` 输出 `auto20 day=2240 perfection=100.00 achievements=47 legend=31`；仍然只是无头 20 年证明，不能写成窗口逐帧 20 年。
- `--shots` **43/43 导出成功**；新增同机位晴天/黄昏/雨/夜、预报、遮挡、长提示场景。已目检这些新增场景及矿洞 HUD；不能把导出成功等同于全场景美术验收。
- 已在真实 Mac 窗口验证新档、O 全自动、T 展开、Esc 收起和点击卡片；测试新档未写入 `slot1.txt`。更新 `build-release/潮间带.app`（20261102），继续使用项目存档目录。
- 后续仍需完成码头场景组织、其余地点/人物/世界物件统一，以及多窗口尺寸和同机帧耗对比。本轮不将整个四阶段美术升级标为完成。

### 15.6 2026-11-02 第二轮观感打磨与验证

- 主角四方向、28 位 NPC、七栋主要建筑、畜舍/工作家具/常见动物接入已审核的原尺寸候选素材。NPC 每张只有七人，跳过空白第八格；按统一原图像素比例显示，保留儿童身高差。西向图第二排实际朝东，西向仅选第一排四姿态，东向镜像对应姿态，避免行走突然转身。
- `regions.inc` 增加畜舍、NPC 行商、马/稻草人/猫的真实轮廓边界，导入和检查共用；原始 PNG 不改写。修正实际越格轮廓，而不是放宽检查。
- 村落草地与弯曲土路生成一次缓存，路边采用细噪声过渡，分支连接门口；低矮院墙、灌木和花丛组织院落。七栋主建筑及户外世界物件进入脚底 Y 排序，遮住主角的主要物件淡化。田土减弱重复纹理，耕种时显示垄线。
- 小水池轮廓在原边界内圆润化，钓位采用小平台/鱼竿；鱼塘图像移到交互岸边旁，避免与鸡舍重叠。未修改模拟坐标、碰撞、寻路或存档结构。
- 面板改为蚝壳白底与细蓝绿边框；雨夜保留夜色而非被雨天底色覆盖；修复岸线最右一列取样边缘。
- Debug、Release `ctest` 各 **12/12 通过**，包括固定种子 20 年完成度测试与资产/字形检查；`--shots` **46/46** 场景导出成功。已目检主街、东村、农场、雨夜、东西行走及室内，未宣称全部场景美术完工。
- 新增 `--benchmark`：四个固定场景，各预热 30 帧、采样 240 帧；关闭 VSync/帧率限制，不推进模拟、不存档。同机新版 mean/P95(ms)：村落 3.314/5.330，雨天 2.650/4.425，夜晚 3.411/4.389，高潮 2.439/3.861。用本轮改前 Render.cpp 配合同一基准程序复测，均值分别 3.231、2.341、2.489、2.073ms。细节增加有渲染成本；静态渲染低于 16.7ms 预算，不等同完整游玩稳定 60FPS 证明。
- 默认构建、Release 与 Mac 应用已同步。应用版本 `20261102.2`，可执行文件 SHA256 与 Release 一致。启动实测发现原资产目录外链在字体读取处阻塞；改为将运行 PNG、字体、音频直接装入应用后，重新启动成功。原链接保留为 `assets.previous-link`，旧应用二进制与 plist 在本轮备份中。
- 已在真实 Mac 窗口检查新档、左右移动、Tab 背包开合及 Esc 暂停。交付时停在暂停页，按 Esc 继续；测试未存档。原有存档路径查找逻辑保留。
- 改前截图：`shots/polish2_before.png`；改后：`shots/coastal_clear.png`，另有 `village_east`、`farmyard`、`coastal_rain_night`。验证日志存于 `build-release/verification-polish2-20261102/`；本轮备份在 `build-release/backup-polish-20261102-031801/`。
- 仍待完善：室内墙地面/家具组织、背包与其他大面板的信息布局、后期地点占位入口、海面/植被细微动态及多窗口尺寸验收。本轮是村落与人物统一，不将整个四阶段升级标为完成。


### 15.7 2026-11-02 室内、背包与入口统一交付

- 复用审核过的 props_c/d/e/f 原图，接入床、灶、手账桌、碗柜、柜台、椅子、木箱、粮袋、布棚等。小屋、商店、餐厅、公所、标本屋、木工棚等采用蚝壳白墙、木地板、蓝绿布艺；影院补银幕、座椅和中间过道，潮贸/巫师房间按用途布置。室内家具与人物按脚底 Y 排序，主要家具遮人时淡化，出门位置改为地面门槛，酱窖入口改为地板舱盖。
- 背包由纵向文字列表改为 6×4 网格，保留 24 槽及原槽位顺序。鼠标点击/方向键选格，详情显示类型、名称、品质、数量、估值、新鲜提示；名称限宽，空包有空状态。前 9 格标快捷键；E/Enter 对前 9 格选择手持物，对其余格与当前快捷栏交换完整 InvSlot（包括数量、品质、日期）。空格不会交换。
- 1/2 仍调用原有批量出售 API，按钮明确写“批量”，避免误以为只卖选中物品；增加鼠标按钮与关闭按钮。Tab/Esc 可关闭。未改售卖、模拟、存档结构。
- 新生成并审核一张 8 地标透明图，替换公所、影院、潮贸、巫师塔、潮窟、水道、荒滩车、采石场的占位外观；远礁船显示船与木平台；木工棚、标本屋采用邻屋布棚附属入口。深穴/火礁使用洞口素材。全部位置仍取自原共享 Place / PlayPlace，绘制遮挡与角色共用队列。
- 新地标原稿及第二次分隔修正由 imagegen 生成，最终源 `landmarks-v3.png` 纳入项目。间距不均匀已逐格写入 `regions.inc`；家具碗柜越格问题同样修正。运行加载与资产检查同时丢弃 alpha<26 的极淡生成光晕，与原 .1 alpha 裁边阈值一致；原 PNG 不修改。
- 窗口可调整大小，最小 960×540。截图 **64/64 成功**，新增房间、村落入口、普通/满格/空包及 960×540、1920×1080 背包。目检主要新增房间、两处村落全景、普通/满格/空包、小窗口及大窗口。截图通过不等于逐个后期任务实机走完。
- 最终 Debug `ctest` **12/12 通过（10.21秒）**，Release **12/12 通过（6.71秒）**；包括长期自动模拟、资产、中文字形；`git diff --check` 通过。默认 build 同步。
- 渲染基准在关闭旧试玩窗口后单独复测：village/rain/night/high_tide 均值 2.689/2.459/3.198/2.306ms，P95 4.642/3.983/4.903/3.978ms。先前后台还有旧游戏窗口时夜景出现 max 55.903ms 的尖峰，该原始记录也保留；不声称稳定60FPS或完整游玩性能证明。
- Mac 应用更新至 **20261102.3**，完整运行资产内置；应用二进制 SHA256 与 Release 一致。真实窗口验证启动、新档、Tab 背包、点击第12格工具后详情和交换按钮正确显示；随后用户接管游玩，未继续自动操作或重启。快捷栏交换分支已代码审查，本轮未将其写成完成实机交换验证。
- 本轮备份 `build-release/backup-polish3-20261102-052732/`；日志 `build-release/verification-polish3-20261102/`；代表截图 `shots/room_home.png`、`bag_default.png`、`bag_full.png`、`village_civic.png`、`village_gates.png`。
- 范围：本轮完成主要室内陈设、背包布局/操作和既有占位入口替换。后期场景的完整环境重绘、每种工具独立物品图标、其他大型菜单和环境细微动画仍属于后续美术深化，不将四阶段整体计划标成全部完成。


### 15.8 2026-11-02 地表与环境自然化

- 用户反馈“地面看着不对劲，各种地方太规整”。本轮定位并去掉未耕地的整块矩形底色、滩涂按 tile 切换底色、固定间距芦苇、格点散布装饰及大方形门前铺地。
- 地表缓存扩大到 kFlatsTop 至地图底部，泥滩/沙地连续过渡；草地采用成片色差和小像素色簇。主路宽窄变化，细小支路连接现有门口，未耕地保留柔和旧土痕迹，已耕格仍显示垄线和作物。
- 装饰以固定种子形成不等距小簇，避让门口、主路、农田和钓点。芦苇不再按行种植，被实时潮水淹没时隐藏；院墙碎石和门前踏石错落。湖岸改为非对称轮廓，范围不扩出原水体绘制区域。
- 海面减弱重复网纹，深浅渐变连续，泡沫变为疏密变化的断续浪沿。绘制仍使用 WaterlineAtX，与原海潮通行规则同源。将水底色与纹理分开批量绘制，消除逐条纹理切换导致的性能回退。
- 本轮仅修改 Render.cpp 和交付记录；主要建筑/交互点坐标、模拟与存档结构保持现状。不是重新规划整个村落布局。
- 最终 Debug / Release ctest 各12/12通过（11.02秒 / 6.76秒），64/64截图导出成功，无截图日志警告；目检晴天主街、农场、高潮、雨夜。默认构建与App同步，版本20261102.4，App二进制与Release SHA256一致。
- 优化水绘制后四场景平均耗时 3.089/2.862/3.817/2.608ms，P95 5.387/4.735/5.296/4.636ms（村落/雨/夜/高潮）；最后只补芦苇涨潮隐藏判断，此数据不作为完整游玩60FPS保证。
- 真实Mac应用验证启动、新档和移动，测试未存档；交付时按Esc暂停。改前截图 shots/ground_before.png，改后 shots/coastal_clear.png、farmyard.png、high_tide.png。备份 build-release/backup-ground-20261102-211911/，日志 build-release/verification-ground-20261102/。


### 15.9 2026-11-06 Godot 第一版可玩样板

用户明确授权按重建计划实施第一版，并要求画风统一、全套界面重做、缺失素材用ChatGPT绘制、流程与角色交互完整。外置SU700本轮未被系统识别，因此从GitHub已合并main在内盘建立独立副本；旧盘上的未提交内容未被覆盖。

- 正式重建工程为 godot-rebuild/，通过GDExtension把原8个SIM_SOURCES编译为tide_core，与raylib绘制独立；Godot持有场景与输入，Core唯一持有玩法状态。旧 godot/ 原型保留参考，未替代当前玩法。
- 引擎官方4.7.2、godot-cpp固定godot-4.5-stable/e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77，4.5 API兼容基线。当前构建和本机包面向macOS arm64，尚未宣称其他平台。
- 样板覆盖主街/潮滩/home/shop/saloon、新HUD/24槽背包/9槽快捷栏/对话赠礼/当面交易/睡眠/暂停存读档，并提供灶台配方和告示板委托入口。五位核心角色显示与交互同步，日程、关系和奖励沿用Core。
- 新场景采用统一原尺寸海滨素材、脚底排序、遮挡淡化、自然地表与道路、暖木室内和共享采样潮线；主街整数4倍镜头，室内放大展示。新增ChatGPT原始items(12枚)、tools(4枚)与seafood(8枚)图集及提示规范，按统一配色/光照裁切导入；原素材按Git blob哈希恢复并保持不变。
- 采集事务修复限World::Act五个case：满包保留资源、体力、每日次数及经验；气泡主收获与蛤苗整体提交；重复采集不重复给奖；已采放回石头不再刷生态。新增回归先在原实现复现30项失败，再修复通过。
- 集成审查修复成功读档/新档残留路线、旧档hotbar9..23完整物品迁入第0快捷槽、打开面板时Core与显示同步停步、室内可见NPC可就近交互、初次开交易读取最新服务状态。重新开始增加确认；不在地点的售卖/睡眠/赠礼会拒绝。
- 验证：旧Debug13/13（24.73秒）与Release13/13（9.84秒）通过；扩展与原生Core初态对比、1008次真实move/tick闭环通过；旧档/状态兼容3045项检查通过。真实键鼠/UI闭环0失败，9张流程/界面及4张晴雨昼夜实机截图通过检查；导入/桥接/兼容/UI/视觉日志无ERROR或WARNING。记录见godot-rebuild/VALIDATION.md、verification与shots。
- 本机应用位于 ~/Applications/潮间带·海风新章.app，独立MidOfChaos-Godot-sample用户目录；不覆盖旧slot1.txt。打包使用现有Godot运行时+PCK及本机ad-hoc签名，包体较大；正式发行签名、公证和release export template属于后续发布阶段。
- 范围：这是第一版可玩样板，不是全游戏迁移完成。其余地图、完整农牧/战斗/后期界面、设置、双人及窗口自动模式仍按原完整玩法清单逐项迁移；不缩减最终范围。


### 15.10 本轮视觉基准纠正与人物移动排查

用户反馈整体风格不对，明确要求模仿《星露谷物语》；同时反馈人物走路有bug。本轮按明亮、清晰像素格、暖木像素界面、可辨地表边缘和统一人物/建筑尺度重做首版样板区，保留汉语海滨题材与原有潮汐玩法。文件所有权：root修改Art.gd与新增素材/文档；world修改WorldView.gd；ui修改SampleUI.gd；movement修改Main.gd、桥接中可复现移动缺陷及测试，涉及Art的帧锚点由root协作处理。不得削弱已通过的流程回归，不覆盖旧存档。


本轮交付：v20261106.2；新增farm-v4四张原创图集、同色板小尺寸像素、固定24×28行走画布/脚底线、明亮地表/暖木室内/木框UI与FusionPixel中文字。修复逐路点停顿（原9次→0）、近点不走/终点提前停、墙角连续碰撞、失焦残留输入、失效路径顶墙，镜头直接复用角色圆整方法。新增移动回归1794项/869步（headless与真实OpenGL各0失败），Art契约317项0失败，完整桥接950步0失败、旧档兼容3045项0失败，真实键鼠闭环与13张实机图无错误警告。新建筑内合法旧档位置在候选World中恢复，保留库存日期品质。详细结果见godot-rebuild/VALIDATION.md。

用户本轮另设长期完整游戏目标：可玩、有趣、丰富剧情、完整玩法，以及16-bit复古田园画面、四季环境与合理角色交互。该长期目标仍在进行；当前只交付已验证的本轮风格/移动修复，不把首版样板更新当作全游戏迁移完成。完整范围继续以§6及既有Godot迁移清单为准。

### 15.11 2026-11-07 四季环境与剧情手账

本轮由root单独实施。Core仍是日历、关系、委托、解锁和存档的唯一状态来源；Godot新增journal_data只读展示，不另建剧情存档。

- 新增ChatGPT绘制的夏/秋/冬环境图集和村长原画，原稿/提示规格/哈希保留在farm-v4。四季同时切换地表、植物和屋顶，维持同一像素尺度与色板；海水不变成冰面，既有碰撞与潮汐规则保留。
- 外婆手账由J、HUD按钮和家中桌边打开。独立信件+22篇去重正文，已认识乡邻/生日/每周赠礼余次/已触发心事件，及只读委托进展；未解锁正文不剧透。修复重复标题与UTF-8转Variant的乱码。
- 原有村长NPC按真实日程可见；前两段故事通过告示板接取→问候村长→赶海采集海星→回板交付完成，重复问候不重复奖励，存读档及跨年保留进度与回忆。
- 最终统一验证：bridge950步、compat3045、movement headless/窗口各1794检查869步、art449、季节手账headless439检查1427步/窗口447检查1427步，均0失败；真实键鼠UI含手账鼠标切栏0失败，四种晴雨昼夜0失败。旧C++ Debug13/13（16.03秒）、Release13/13（5.92秒）。21张实机图及详细结果见godot-rebuild/shots与VALIDATION.md。
- Mac样板20261107.1已打包，交付PCK也实际跑完447检查/1427步，正常启动截图/退出与深度严格签名验证通过。用户存档和外盘旧工程未被覆盖；SU700现在可识别，但原目录留有未提交修改，当前工作继续在内盘副本。

完整Godot迁移尚未完成。下一阶段应接通农场经营与矿洞探索，使第三段故事的实际矿石需求可达，并继续按§6迁移其他系统和地图、补充相应原创像素材质及流程验证。不能把手账中列出章节当作这些玩法已经可玩。


### 15.12 2026-11-07 Godot种植与户外加工

本轮由root单独实施。48格菜畦接通翻土、选种、播种、施肥、浇水、成熟提示、品质收成和出货结算；每周货郎以同一Core报价/库存规则补齐当季种苗，28种季节作物包含水稻和甜菜均已实际种收。家中工作台使用完整Core制作表，六类户外机具提供建造图牌、材料、放置预览、加工状态与收取反馈；新固定点移离家门，旧档机具坐标保留。

- ChatGPT内置生成三张原创作物/农具/机具图集，原图和提示规格/SHA256保留；54个审核边界解决均分切图裁断及邻格碎片，运行时统一小尺寸像素、共享色板和硬alpha。
- 发现并修复成熟提示与实际生长期不一致、重复施肥/潮灌误收获、生长激素残留、重复消耗草人、26种非起始种苗被商店批量卖掉。新增回归保留旧play等断言；机位保留可查询的真实建造图牌，家门冲突由实际院落布局解决。
- 最终Debug/Release CTest各13/13；桥接950步、兼容3045、移动headless/窗口各1794检查869步、素材845、季节手账439/455检查1427步全部0失败。新农场headless2386检查，窗口及交付PCK各2822检查15897步，逐季28种作物和加工/读档/品质结账0失败。真实键鼠UI与晴雨昼夜通过；36张实机图及日志见VALIDATION.md。
- Documents目录的iCloud占位配置实际读取超时，迁移前把29个未提交文件独立备份并逐字节核验，新副本同基线8905129，旧副本和用户存档保留。开发/工具链现在位于~/Developer；首次全量导入另复现Godot多字体并行导入崩溃，顺序导入后47项素材清缓存导入和实际打包通过。测试只请求真实OS焦点和核验正式通知，未关闭失焦停步规则。
- 本机程序~/Applications/潮间带·海风新章.app及ZIP版本20261107.2，严格签名、真实PCK农场流程及普通启动/截图/退出通过，上一版留备份。

完整游戏目标继续进行。下一阶段接入矿洞探索与第三段故事，再继续畜牧、果树、暖棚、其余地图和全套社交/节日/后期；§6范围与原Core规则不缩减。


### 15.13 2026-11-07 矿洞、怪物行动与战斗故事

主街潮窟120层、采矿、背包R装备/生命面板、每五层电梯与真正出井、告示板第三段铜矿委托已接通。Core增加巡游/追击/带可躲避落点的蓄力攻击；12类×3矿洞专项通过，但本轮Godot只开放镇上潮窟，不把Core种类测试写成样板全部遇敌。重伤存活时只判定一次0.5%逃跑，20,000样本87次触发（0.435%）；逃跑中受非致命追击不反击，逃走无击败奖励，锤主/次目标各结算一次且溅射范围14。

- 8段原创见闻进手账，Bridge以kind/story_id稳定识别，UI不依赖最后8页位置。CHAOjian10保存AI状态、逃跑一次性判定、玩家攻击冷却和剧情；真实8/9合法语法兼容，48类非法存档事务性拒绝。
- 原生Debug **15/15（19.89秒）**、Release **15/15（13.24秒）**；combat **40,673检查**、save **493检查**。旧13项与20年Auto断言保留。旧Render的fled隐藏已参与最终Debug/Release完整构建，不能据CTest冒称旧渲染窗口全部复验。
- 统一Godot验证：桥接950步、兼容3045、移动headless/窗口各1794检查869步、素材1061、四季手账447/463检查、农场2386/2822检查（15897步、28作物）、矿洞733/757检查（7132步），以及真实键鼠与四天气，全部0失败。矿洞UI在统一流水线时headless44/窗口66检查0失败；提交前已修强可能落边框的穿透断言，实际PCK最终headless44/窗口86检查0失败，三个OS窗口实际达到960×540/1280×720/1920×1080。分别在可见_notice_text内部内容点经真实viewport按下/释放创建路线，并通过Main真实physics以58/12/12步走到对应世界坐标；只证明这三个内容点，不扩称文字区域所有像素。最终日志见`.cache/mine-ui-label-20261107/{headless-final,window-final}.log`。
- 修复提示条新增Control拦地图点击；美术指出前景怪物遮玩家后，按最小冻结例外复用既有淡化。随后定向重跑素材1061、窗口移动1794/869步、矿洞757/7132步和UI66，全部0失败；修后22张矿洞/UI图替换进本轮58张实机图。美术接受范围只覆盖三尺寸同机位单怪静帧，动态/多怪等后续继续。
- 本机App与ZIP版本 **20261107.3**，交付路径严格签名通过。实际PCK素材1061、矿洞757、农场2822（28作物）均0失败；普通启动capture/正常退出输出MOC_CAPTURE_OK。PCK SHA256：`9d37438a003c509ce57e16f6fbaf4f8e525a79261b37933935a9c2defd55ffe0`。上一版App保留备份，用户存档保持独立测试目录约定。
- 58张实机图见 `godot-rebuild/shots/`；日志、逐文件源码哈希和交付证明见忽略的verification目录及`.cache`；详细口径见 `godot-rebuild/VALIDATION.md`。源码提交a9ec05c已通过PR #8合并至main ca6c0dc；本地已ff同步，28文件runtime manifest与已测源码一致。tracked无差异时仍保留其他会话未跟踪docs/player-experience，不能据此声称整个目录没有其他文件。

完整目标继续active。下一轮首切片为现有棚舍一天：照料→收蛋奶→出货→睡眠→次日产出→存读档；其余农牧、果树、暖棚、场景、完整社交/节日/后期等仍按§6推进。当前UI全文阅读、美术深化和策划生态/睡前期待仍为后续工作，不能因本轮矿洞交付而标全游戏完成。


### 15.14 2026-11-08 进度保护实际包验收

正式交付已合并[PR #9](https://github.com/WhiteCatNa/MidOfChaos/pull/9)：source head `6f95ef206b6af14d137b0d1ae828228d13532a29`，main/merge `f44aeb9156c810a1559d0a730118a9934c9081ca`。source与merge tree一致；相对运行候选`83d496e8040dfbf9a3314b7697c28fae056891b8`仅15份QA/编排/正式文档后补，src/bridge/project runtime无差异。GitHub未返回status或关联PR workflow，本轮依据实际本地与交付包证据，不称CI绿。新增save_path_override及CLI独立槽、missing/present/unavailable区分、启动继续/新生活、会话与路径绑定覆盖确认、保存失败保留、保存退出/不保存退出/取消、原生关窗同路由与退出终态门禁。旧8专项仅迁独立存档，未弱化旧断言。

- 正式本地包：`/Users/jiangzhiwei/Applications/潮间带·海风新章.app`，CFBundleVersion `20261108.1`；ZIP同目录同名。实际PCK SHA256 `26c411576f085347ceaebb9d275f43bbe74ae158004229f3d9b554f9769c1de0`；ZIP `f1c60e35d0bcf2799ab0bc8b2944dcc7f5192969add63c02155eecdb5febac76`；包内dylib `4d94b30032bea3506d693f7c62377c88c77e75c3e17b1e8a4a40944cc6bbc2ca`。codesign deep/strict通过；包库和源库整体hash因重签不同，独立去签payload核对相同，不能据此误报代码漂移。
- 源码统一`/tmp/moc-p1-unified-20261107-client-final/verification-result.json` exit0且窗口全套运行，243输入前后hash稳定；Native Debug/Release各15/15。后续真实长错误与expired尾部源窗口179/0、三组真实native路径结束。旧预算超时/setup错误明确无效，不计通过。
- 实际包权威`docs/player-experience/20261107/package-20261108.1/result.json`：status=critical_package_paths_passed，window_released=true；实际包内引擎/PCK专项92/0、窗口179/0，独立保存/重开/启动关窗17/14/8均0fail。App四文件before/after一致；真实错误末尾和标记fixture三尺寸截图分别审阅，不能将布局fixture当正常游戏进度。
- `package-20261108.1/normal-launcher/result.json`：真实Intertidal正常Main、无外部测试脚本，两进程73263/75214均exit0；N新生活保留旧档、默认Enter取消覆盖、Tab明确覆盖、原生关窗取消、原生保存退出、新进程L继续不写盘、明确不保存退出保持文件逐字节一致，共七项true。CLI隔离路径在add_child之前验证，未操作真实玩家槽。
- 项目总负责人独立核源码四文件对应83d496e、App/ZIP内PCK一致与去签库内容；美术只读接受实际检查的三尺寸startup/expired末尾/长文fixture共9帧，UI复核相关画面。QA明确释放所有引擎与前台，无本轮必要包路径等待。

验收结论：UX-01/02已识别进度丢失关键路径修复通过，20261108.1实际App/PCK证据齐备；不宣称穷举所有上下文、完整游戏通过或真人好玩。真人试玩尚未开始；UX03拒收语义、UX04出货结算与UX05睡前机会仍在后续队列。M2必须新源码/库/PCK与build，不引用纯P1包证明睡眠面板交付。

## 16. 2026-11-07 玩法策划：发现、期待与渔村变化

**策划对话的持续目标：让玩家今天的发现，变成明天的期待；让今天的选择，逐渐改变他生活的地方。**

状态：策划规则已写入；下述新增机制尚未实现，尚无新玩家试玩证据。沿用本文件作为唯一行动依据，不另起冲突的计划。既有十章玩法范围继续保留；前七日用于验证核心体验，不代表整体目标缩减为七日教程。当前已按用户2026-11-06授权实施Godot重建，架构、主工程和冻结规则以§0.2为准；本节源自外盘旧副本的策划，已迁入当前行动依据，不能据其旧路径或旧引擎判断恢复外盘开发。

### 16.1 机制与缺口（策划对话对旧副本的源码核查，当前工程待逐项复核）

- `World::TideForecastUnlocked`：老陈告知潮汐或达到三心才开放预报。新手不能依赖尚未解锁的精确预报完成首次赶海；保留知识成长，初期通过当前可见水线与自然语言提示行动。
- `ForecastLows`：提供从每日06:00起的下一次低潮，不保证就是日历内第一次低潮，也不直接证明该次可下滩。提示必须使用实际目标时刻、对应天气及 `ComputeTide` 判断；台风等阻断必须覆盖普通低潮推荐。
- `Game::DrawHud`：已有三日低潮预报。`Panel::Sleep` 只有睡眠选项和恢复力气说明，没有个性化的近期机会。
- `World::Act(Plot)`、`TickPlotsDaily`：已有投苗、等生长、收获，以及天气/生态影响。可作为“今天投入，之后回来”的基础；现有“等三天”文案不能作为实际成熟承诺，成熟仍由真实生长状态判定。
- `World::Act(Rock)`：放回石头增加0.01生态；同一块可反复翻放刷生态。`PutBackForgottenRocks` 会扣0.08生态；当前生态不是充分可靠的长期选择反馈，先修复重复记功，再接成长展示。
- `RandomHide` 与 `TickPlotsDaily`：生态已影响部分石下生物概率与养殖生长。不能在此基础上声称现有场景已经表现完整的生态恢复。
- `Discover`、手账解锁与心事件已有基础；发现提示不等于可追踪的未来线索，心事件文字不等于渔村发生了永久变化。

### 16.2 体验承诺与核心循环

玩家逐渐学会这片海的规律，拥有自己的生活安排。核心循环为：观察潮水和线索 → 自选今日打算 → 探索与收获 → 决定用途 → 看见后果 → 留下一条值得回来的线索。

每轮循环至少形成一条可解释的因果关系，例如“把蛤苗留下养殖，之后多一处可收获的蛤床”。不要求玩家每天做完所有活动；忽略线索不扣关系、不损失唯一剧情物、不让主线失败。短时机会在之后同类潮汐或季节再来，手账说明重遇条件。

三层节奏：一次出门有可观察的差异；数日内完成一个自选目标并看见结果；一季到多年中，铺子、滩涂和关系持续发展。成长应扩大安排生活的自由，避免养殖越多、关系越多就必须完成更多日常清单。

### 16.3 明日期待：睡前的一条具体机会

玩家打开睡眠面板时，可阅读一条近期机会；它不能挡住原有睡眠操作，关闭面板后不推进时间、不扣物品。

选取顺序：安全与天气限制 → 与玩家实际投入关联且已可兑现的事项 → 已发现地点的潮汐机会 → 已知人物/委托的可行动后续 → 普通休息提示。最多一条主机会，允许附一条简短原因。多条候选以紧迫性和近期未重复为序，不只推荐最高售价。

规则：

1. 区分“下一次退潮”和“明天”，按实际年份、日期、时间展示，深夜跨日与年末不能错称今天/明天。
2. 未解锁精确预报时只展示玩家已知道的事实，例如自己已经投苗、阿强明确说过的约定；自然征兆只做概括，不能泄露完整精确预报。
3. 成熟、天气、地点开放、船、工具及剧情条件以当前真实规则推算；无法证明则描述检查机会，不承诺收成或稀有掉落。
4. 满包、无船、天气禁行时给出准备事项或替代活动；不引导玩家奔向无法执行的目标。
5. 随机机会表达为线索与概率，确定性机会才可以承诺；反复开关面板、存读档不得改变随机结果。
6. 台风时可以提示整理铺子、做饭或休息，不用每天必须出门维持期待。

验收：固定状态下提示稳定；跨年日期正确；台风不推荐下滩；未解锁不泄露；未成熟不承诺收获；有真实个人投入时提示能引用这项投入。真实窗口验证睡到天亮和睡到下次退潮两条操作，确认文案与醒来后的世界一致。

### 16.4 今日选择：收益用途与投入的回报

围绕既有渔获、蛤苗、浮木和海藻先构造选择，避免另起一套与现有物品脱节的任务币。

- 渔获：即时卖出获得零钱；保留用于已知料理、委托或关系。详情按已解锁知识解释用途和新鲜限制，允许自由卖出，不替玩家做决定。
- 蛤苗/海藻：卖掉或用于养殖，养殖占用精力并等待未来可收获机会。预期回报按真实规则说明，不写固定三天必熟。
- 浮木：用于已有修船相关交互或加工用途，提示必须跟随实际解锁状态；不得凭策划假设所有浮木均能直接完成修船。
- 石头：拿取之后放回维护生境；付出时间和力气，收益来自后续生境改善。保留轻微可恢复的后果，并在离滩前提供容易理解的放回反馈。

同一交互不能无成本反复提高长期状态。石头记功应有明确的潮次/刷新周期边界，存读档保留记功，重复打开面板不结算，自动补放不获得玩家照料奖励。修复时检验旧存档和现有生态下限。

验收：至少三种选择各有可理解的不同收益；卖出与保留都可继续推进；背包满不吞关键物品；同周期重复翻放不刷生态；跨潮、跨日和存读档行为一致。

### 16.5 地方变化：让因果进入画面

滩涂、铺子、村民关系各建立一条能持续观察的变化链。优先连接已有规则与既有解锁，不把所有变化都归因于一个生态数值。

1. 滩涂：照料行为 → 生境逐步改善 → 可见生物/环境迹象与已实现的物种、生长规则共同变化。实际资源分布、绘制和文字引用同一状态；不使用纯装饰假装采集资源增加。阶段门槛和恢复速度先通过模拟及试玩校准，避免一天刷满或长期无法修复。
2. 铺子：玩家完成经营/修缮投入 → 对应陈设或服务出现 → 后续有实际使用价值。先核对现有升级，再选可复用的一条；零钱增加本身不算铺子变化。
3. 村民：帮助一位已知人物 → 后续对话承认具体帮助 → 地点、服务或日程至少有一项变化。优先利用阿强修船的现有链条，避免重复奖励和新增互相冲突的解锁。

所有长期变化须存读档保留，界面说明原因；生态可恢复变化与建筑永久修复分开。漏一天照料不撤销已完成的人物故事或建筑。

验收：三条链分别有触发前、触发后、读档后证据；至少一条在前七日可自主达成，其余允许长期目标；对照未做该选择的世界，差异确实来自玩家行动。仅有通知、数字上涨或成就弹窗不足以验收画面变化。

### 16.6 前七日体验安排（机会顺序，不锁定玩家日程）

- 初到：从铺子/外婆手账得到生活语境，观察涨潮，认识可做的岸上活动。退潮后可独立获得第一次收获。
- 第一次收获后：展示一种收获的已知用途，第一次卖出/保留有明确反馈，建立可支配的小目标。
- 第一次睡前：由玩家已发生的行动产生具体近期期待。未赶海的玩家也能正常睡觉，第二天仍有入口。
- 数日内：提供可选养殖或修船线索；养殖由实际成熟触发回访，人物线由真实关系与材料条件触发，禁止强制第几天发奖。
- 首次回访：验证昨天的投入有没有后果，呈现一处与自己相关的变化，并开放后续目标。
- 第七日前后：玩家能回顾至少一个自主完成的小目标，并说出下一次想做的事情。快慢路线均能继续，跳过一天或错过潮窗不锁死。

首30分钟应可完成观察→赶海→用途选择→回报→未来打算；实际分钟数必须试玩测量，不能用自动瞬移流程证明。

### 16.7 实施队列与完成证据

- 进行中 · 《规划游戏乐趣目标》：规则已迁入本节；当前工程的可达性与差异待复核。
- P1 · 旧副本已有未提交修复，当前工程未接入：先复核生态重复记功，再迁入最小修复。旧改动拟复用looted限制同一刷新周期重复翻石、放回不耗力气；需验证原有刷新、跨潮/跨日、存读档与现有自动玩法，不直接覆盖当前World.cpp。
- P2：接入真实状态驱动的睡前机会，兼顾预报解锁和安全限制；通过输入与真实窗口检查。
- P3：手账保留已发现线索，物品展示已知用途；能主动找回目标，而非只等弹窗。
- P4：接通滩涂、铺子、村民三条变化链并表现于场景；保留现有系统范围、旧存档与自动玩法。
- P5：校准首七日机会、经济/精力成本、重复频率与恢复速度；验证快慢两种路线及整季回访。
- P6（策划建议的真人验证门槛，尚未安排）：至少5名未接触项目的新玩家独立试玩30–45分钟，记录而不代操作；试玩者由真实用户提供，代理模拟不可充当真人。

软件门槛：依 §9 构建与跑完整测试；涉及输入添加真实生产输入路径覆盖，涉及存档证明往返与旧档兼容，涉及画面导出并目检相关状态。测试通过只证明相应行为，不证明“好玩”。

试玩首轮门槛：至少4/5独立完成首次赶海收益循环；至少4/5说明潮汐如何影响行动；至少3/5描述一次考虑过的取舍；至少3/5主动说出下次想做的具体事情。对未达项记录原因并迭代，不能只重写目标。样本用于原型反馈，不推断长期留存。

整体完成还需：在真实游玩中证实发现→未来期待→自主回访→持续变化的完整链；三条变化链均有状态、可见表现和存读档证据；前七日及更长周期不存在同一最佳重复劳动压过其他选择的问题。缺少真人证据时目标继续保留，不能以自动模式100%或代码全绿宣告实现了“好玩”。


### 16.8 美术与体验审查的接入（2026-11-07）

美术总监首轮为离线截图/源码审查，未改候选、未进行实机操作。当前建议在矿洞交付后按文件串行处理：

- 玩家近战辨识：首轮遭遇截图发现前景潮沫遮住玩家大半。本轮已由实施负责人复用WorldView既有前景淡化，保持脚底排序/位置/Core/输入；重跑素材与窗口移动/矿洞/UI并替换截图。美术总监复核三尺寸同机位单怪静帧可接受；其他方向、多怪、动态透明切换和全部怪型的实机审查仍列后续，不扩称已全部通过。
- 关键提示阅读：小窗口下辅助字较小；与UI对话的长结果全文阅读合并处理，避免两路同时改SampleUI。已接入桥接中找到33字的实际读档恢复提示，但未穷举动态消息、未证明该提示真实裁切。新入口应保存完整原文、保留当前模态选择与焦点，并维持通知条鼠标穿透和固定面积。

当前视觉基准为farm-v4明亮复古像素、暖木界面、角色固定脚底与四季自然色。截图结论只覆盖实际检查画面；实际战斗手感、前台输入及三尺寸可读性另留窗口证据。
