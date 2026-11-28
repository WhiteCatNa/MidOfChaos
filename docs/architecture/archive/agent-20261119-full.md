# 当前执行硬规则：切片1单树集成（2026-11-19，覆盖下方全部旧授权）

用户最新明确：暂停新worktree与分阶段构建排队；布局4/切片2仅冻结坐标和迁移设计归档，此前v4 Core/Bridge/client实现授权全部撤销，不混入当前交付。已写WIP保留不可强回滚，未建树不建。
唯一集成树：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/coastal-style-unify-client-20261119`。客户端唯一WorldView/道路港场外滩显示；原Art唯一Art.gd/离线确定性脚本/受控生成资产，按精确patch迁入同树，不覆盖他人。停ImageGen；本地确定性32–48暖色、原生像素粒度、左上光、深暖褐轮廓，保alpha/feet/门位。Core保持32e3已验版本，拒任何布局4实现。
架构负责直接收口合main、一次完整构建并导出候选；用户本次已明确授权合main/出包，旧“无包”约束失效。QA在同固定构建做关键回归和五图：港/街/田、堤外低潮/涨水同点。无需逐阶段申请槽，禁止重复旧长链。
先交候选包与图，再收旧worktree≤5、agent.md≤50KB；保未合WIP与独有证据，先归档校验，不强删。各阶段实际状态分别报告。

---

# 《潮间带》agent.md — 唯一行动依据

后续所有 agent **先读本文件再动手**。不要另起一份计划、不要缩小目标、不要把星露谷原文系统硬搬成英文名。本文件同时是：完整玩法需求、现状对照、六路并行分工、共享基建锁、验收标准。

更新日期：2026-11-19。当前持续开发副本为 `~/Developer/MidOfChaos-Godot`，工具链位于相邻的 `MidOfChaos-toolchain`；Documents旧副本保留作迁移备份，不能继续在两处同时改代码。以仓库当前工作树为准，不以聊天记忆为准。动手前再扫一遍「进度板」和「文件所有权」。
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

### 已撤销生产授权：布局4仅保留设计归档（以下为旧记录）

PM已批准实体重排方向，架构已精确授原planner新`coastal-village-center-v4-core-20261119`/codex同名从32e3生产，非只读。独占Geometry.hpp/.cpp/CoastalGeometry.inc、LayoutMigration.cpp、Content.cpp、World.cpp、WorldPlay.cpp、必要Render.cpp family窄适配和定向tests/必要CMake注册。公所320222/board304252保位；museum/lab361232（旧365276），movie368276（旧330320）；馆新base342..380×220..229、电影348..388×264..273，新增墙约378平方，计划静态避田水桥钓与固定NPC/机器，任意旧摆放必须动态处理。27道路去south_lane/boatyard闭环、村心北沿街/电影南短巷；ground_areas[{id,polygon}]仅普通地面village_court/harbor_apron，不加walk_surfaces/覆盖潮水；田门44,260/W4圆端点触真田边y262，重叠面积0。

布局版本明确：保旧ID2 catalog原样，新增4；Known显式1/2/4，独立河口3/84af保留未消费，输入3明确unknown_layout且原档/World不换。1→2→4同一临时副本、2→4直接，4→4合法全文byte幂等。仅新增墙脚冲突的人/返回/第二玩家/overworld箱机器果树及必要门精确配对迁移，已占位预留、有限确定最近同域安全点（不进田桥水/服务净空、不碰已有物），无解整事务失败，不删/折价/重算进度或时钟；备份原字节、成功显式原子写。NPC冻结2时程/姿态，仅Lin旧住所/非低潮实验两语义到新锚，低潮赶海/节日访铺/婚后/隐藏/晨阿山等保持，禁通用最近地标和全量UpdateNpcs误挪8人。

Native门：完整新路/墙脚/出门点、旧7档/差集外XY保留、人工合法新墙冲突actor-return-box-machine-tree、占满无解原子、1链/4幂等/unknown3、无关存档字段不变。原main获临时Bridge唯一生产归属的layout ground_areas投影与Load成功后才关闭交互的必要窄修，先只读准备待Core固定合同；不动其他玩法。Geometry.hpp默认4影响全Core及Bridge依赖，须全新Core archive+匹配GDExtension按真实依赖重编，不能只换Geometry.o，已核godot-cpp可复用。原client style树并行，最终固定DTO后独立后继纳4 family/消费ground_areas/真田边圆端，旧2 fallback保；Main/UI/经济/睡眠不改。各新源独立，50a6/5cae原候选保，授权无新正式包/发布。

### 2026-11-19 最新追加：统一风格与堤外赶海滩，同一村镇批次

素材服务连续三次connection failed（两批+home单张），未产风格重绘，已停止同条件重试保红。PM明确授原Art采用可控原生像素绘制后路：同style树用CanvasItem/原生像素图元新建同尺寸home+boatyard灰蓝瓦块面/浅灰墙石脚/木柱船具，保原轮廓门锚feet/功能标识，1–2px轮廓/2–4层材质/左上光，缓存实际纹理不每帧整图重建，不全图调色/不回用旧b40高饱和素材冒统一。先两代表实际同屏4x再扩全9类，完整统一目标不缩，已通知client。Art外滩独立checkpoint15ba806（parentcdf）/Art SHA47a540d7eaa6935b636721c32ea34427233755e37cd131d7e944e1cffa4e9fbc，样本2–256finite、160段/24组完整排除框，现Art唯一最短无头槽可合并两新代表受影响测量与draw，结束排client。

用户最新“风格不统一，通一下风格”（原QA直接收到）及“还有外滩”（PM明确为堤外赶海滩），纳入现真实村心结构方案，不另计划/角色。原Art新`coastal-style-unify-art-20261119`从cdf06ad，原client新`coastal-style-unify-client-20261119`从50a6，分支均codex同名，已授立即可逆生产；Art独占Art/明确assets清单，client独占WorldView/自有测试cache。统一整个同屏场景的native像素尺度、描边、低细节密度、光向和暖东南海岸色板，覆盖新旧建筑含船棚/港物及路地院边植被，不能只换3图/全局调色。原比例/feet/门/旧档保持，列实际完成与剩余，港街田同机位4x实审。50a6整体视觉未验/不发/不复拍。

外滩可逆视觉先行：Art复用draw_coastal_flats与岸脚helper，贴堤湿泥/石脚、真实下滩落点过渡、沿权威干湿取样的湿区暗层和泥脊；client复用_coastal_decoration_exclusions的roads/walk_surfaces/非Ocean水体/钓点/动态赶海物，以及真实walk_surfaces投影，港晒网卸货到下滩视觉衔接。缺真实沟/路数据不得造假渠道/通路，功能CanWalk/潮线/挖点/坐标不改，赶海目标不遮。动态循环必须有固定小上限/视区裁剪或缓存，不能每帧满屏逐像素；优先既有素材/绘制，不另生整片大图。物理海岸变化另列影响/布局版本与旧档方案，河口V3仍独立。QA只读复用来源合法低潮/涨水checkpoint和具体机位，最终新组合低潮正常图1+涨水1短批，不改钟/伪造潮态、不跑长自然潮链。当前无QA窗口，所有生产Godot由架构排。

### 2026-11-19 最新方向：中国东南沿海村镇布局

PM已逐看refine三局部，整体50a6**视觉未验收/不发/不再复拍**；具体可辨改善不等于港场/村聚完成：船坞与网箱仍被草心椭圆隔开，田路末259到显示北边263有绿缝，村馆/电影仍独立草坪，新灰屋与旧橙屋细节密度不同。已把港场靠边路线/真实田门全幅连接加入planner真实村心只读方案，若需场地polygon列最小Core/DTO而不乱加water-overriding步面。静帧门对齐不冒实际所有门输入验收；港旧侧车缓存字段null，完整网箱由PNG实见、坐标单独引client draw。client保固定源，待新布局裁。

Refine三个4x机位补图已完成：QA `checkpoint-three-20261119/batch-01`15.17秒，headless合法公开路线/save1.88秒+三独立GUI continue各约4秒，4进程exit0/500msdrain/正式与输入保护同；非GUI长途步行/真人/PCK。架构逐看harbor/street/farm三图，接受具体改进：港网与两箱完整可辨、实际未耕田北入口/周界清楚（底部部分HUD覆盖）、三灰瓦代表门视觉对原入口。自然刚读档notice横幅保留未私清。仍不接受整体聚落：公所/标本屋/电影各立草坪、南弧空地大；只读真实村心重排方案继续。根`.cache/architecture-village-refine-review-20261119/review.json`绑定三图/结果与接受范围。当前QA已释放全部Godot，无新包安装许可扩展。

**最新PM裁决：真实村心重排先只读定范围。** 50a6新2x已见灰瓦/田界，公所—告示栏—标本屋仍无连续沿街面、南弧空地大，整体村镇布局未接受。原planner已领≤2具体坐标/足迹/门/广场可走边/road端点方案，优先公所/馆/电影围村心+短巷/收南弧，列NPC时程/返回点/机器家具/农田水桥钓点及旧档新增阻挡差集、迁移原子失败；layout3已被独立河口84af预留不可复用，拟4要明确2→4直接、1历史链及3边界/必要Core-Bridge-client家族判断/编译依赖。此项只读，不授移动建筑/写生产/新版本号；架构核范围后裁。QA同50a6合法机位checkpoint补3正常图继续，已有2x不重复，原所有源/红绿保留。

Refine window02续窗15.68秒exit1/正常drain，仅1张2x总览，港途失焦8秒未恢复；load-observation已证本次continue时day0/min600/player532260cart同，四自然帧后600.5332→601.1331，位置不变，Query变乘坐；证明测试精确600设计不可靠但不反推旧无值日志。本次路线1.53秒focus-out/清路为实证，正式输入保护同。**当前QA唯一槽继续、改合法机位checkpoint静态3图**：同来源晨档经公开path/move/tick合法到港/board/田候选，核canwalk/Query/未耕状态不变后公开save三独立私槽，来源/路径/XY/time/hash留证，禁止S12手改坐标/瞬移/倒拨；headless路线与GUI证据分开。三短GUI正常Main continue、4x camera/UI自然帧各1图，静态不强求持续焦点，不假设focus，侧车真实记录；单实例≤15秒/总≤60秒、500msdrain/正式保护。已有总览不重拍，无旧矿塘睡前长链，不改生产。

Refine图窗首红：QA50a6/5cae window01在旧driver“载入4自然帧后minute600且player==cart”组合断言停止，5.98秒exit1/0图/正常500msdrain、输入正式保护同。未记录两值，不能断言自然走时就是原因。当前唯一槽续授QA：只修driver拆分即时load/4帧后日期分钟XY/场景/路径/Query/焦点日志，fixture源600核，运行后允许自然单调时间，位置和加载身份仍严核；仅自然时间进可同冻结组合继续港街田3+1，不重无头整路线。位置/场景身份异常保首错停，不能强挪/冻物理/倒拨时间；若矿车仅无关旧路线前置，可用有来源合法村内checkpoint按同门核，生产与正式数据不改。

**当前唯一图窗：refine50a6fbe同机位3+1，已授原QA。** client50a6fbea8a554d352aff6241210145d848bc9957 clean/Artcdf06ad/Core32e/lib5cae。最终handoff44d603cef8959bae5a606e04f3f40375c125fb784e1485d4bd4ad948ab2bbd5f（refine-client树.cache/coastal-village-refine-client-20261119/handoff.json），架构独核22refs及4生产源/3新PNG Git-project同。实际Main17-0/28roads/2draw、三新texture真用/原门可走、港中心131256/footprint122250 18×12真实2draw避完整sprite、140石铺spans、farm5边北y263/x42..52入口，正常受控无头像素未验。client500ms清理释放并源冻结；QA独立cache/profile≤90秒正常4x港同boatyard/街同board/真实田门与前几排田界同镜（建议114.2617,243.8758需停稳Query非Farm），加必要2x诊断总览；真实焦点有界恢复、先图保留/正常drain、正式保护，无矿塘/睡前重跑，无摄影翻耕/包安装。

Refine Art最终cdf06ad91c4fd1c0abbba97ec2765feddcc57632 parent386913已固定clean；Art SHA4babffd3120c91fec02f35e06c50681d9439bf48d65f28e1854f8608ea9dbed4，3新PNG home-v2 acdca244…/shop-v3 396b5420…/saloon-v2 e820e00a…架构逐项Git/disk SHA核同，已亲看真实小图。实际Art画布92×88/98×88/98×110、alpha bbox(4,0,84,88)/(3,0,92,88)/(11,0,75,110)，等比满高；门偏约1nativepx为目测估计，未冒实际交互。灰瓦石墙木门三代表接入、港网箱原18×12内增强；石铺多边形因旧row契约仍未做，保持短横不能冒完成。宽版矮化/错误shop门位/首次缺PNG但import缓存仍加载的红证全保。Art500ms清理已释放，当前client独占5cae+最终Art实际Main联合，核三代表资源/原门/港完整sprite避让非零/farm真实边界门缺口，后续QA3+1图。

当前refine匹配库已核：ABI0b828831321428afb0e2471602c5be00c2565ab4 clean/Core32e/Bridge1fe，handoff36a690b3528c9381e8d7104bf413375788af45afedf46ba5d6530678ff2562cb架构核38refs+3依赖+9保护同；lib5cae52491f2f074d0ae0116833255df508d8d951b5f4e341b4ddf69c77bef739、archive3558317614326889ea667e35b89a1605ac18a4290f2efa60d3b03b583a7aa040。只Geometry新编，9成员同9f89，Bridge1500-0/28路对27252合同、非roads同、2代表旧档byte同，176旧refs保。main槽500ms清理释放，现Art获唯一最短无头import/纹理门槛测量。Art首批3图实体过宽，等比装旧框home/shop/saloon主体约58/65/62px（原框92×88/98×88/98×110）显矮，原图保留；已授重新imagegen窄主体接近原宽高比、同门锚，禁止非等比强拉或fallback冒接入。client等最终Art+5cae再Main联合。

Refine Core已固定32e3bf132d1c146022782a9188edd5f98fb26eb5 parente4f，原refine-core树clean；handoff34193b62ec2b81cddb64c06665116f3fde65ee113c41f1dc79d9c4e15a379ca7架构核27refs+3Git/disk源，roads28、合同27252c8d05dc69111f31f2126f7caa6ad2be7f27dd2b3b0fcffbbb633c079ee9。只roads，删movie_front_link；museum改321245经323255/329265/338274/348279/358280至原365276，civic W6/铁铺弧收439–440、堤侧压平；非roads全byte同。Native1009/349/229/47/60均0、7旧档byte同；新图断言对旧e4f362/2准确抓旧绕行，未弱门。Art生成三新素材时已500ms后无Godot释放，当前唯一槽正式授main精确32e增量/只Geometry、最短Bridge28合同与非road锚点/2代表旧档，保9f89和旧库；结束排Art。client已收最终合同。

**最新执行批：沿海建筑/院巷可见改造。** 110cd9d/e4f/9f89五局部与总览已看，未过聚落观感，原图/源/红绿固定保留。PM明确授立即可逆生产，不再等待许可：原planner新`coastal-village-refine-core-20261119`从e4f，独占roads及相应定向测试，先删movie_front_link北接（电影330320本在south_lane，370323为原交点），收告示栏后/馆铁铺旁大环为沿边路和短巷，保馆/木匠/各服务可达；原Art新`coastal-village-refine-art-20261119`从386913，独占Art和明确列名必要专用assets，三代表主屋/街商/公共屋统一沿海石灰白墙/灰石墙脚/瓦檐/深木门，保原交互锚和世界轮廓、实际接入，港18×12模块内提高辨识；原client新`coastal-village-refine-client-20261119`从110cd9d独占WorldView，短巷院边、门路缘石铺、港完整sprite视觉避让、真实farm[]未耕边界/田门可辨，不制造已耕作或碰撞。三分支均codex同名。当前Art获第一唯一Godot最短无头槽，Native/代码并行；QA只准备下一最终组合港/街/真实田界同镜3张4x+必要2x总览，矿塘已绿不无因复拍。若该可见批仍不足形成村聚，再裁标本屋西移的具体旧档冲突/另layout revision，不能因守锚点强制缩目标；当前未授物理移位。

用户最新“仿照下中国乡村城市的布局”，PM明确采用温岭石塘/泉州浔埔方向。当前504a+1ac已授图窗继续完成作为对照，严禁临时改冻结；后继须表现真实空间布局，不以中国纹理替换冒完成。核读参考：浙江宣传2024-11-01《海边的石头世界》（石屋集中、依地形、石街短巷、院落围墙、渔具晒网）；丰泽政府2025-08-14浔埔社区资料（民居集群/公共空间/码头并存）。参考链接：https://zjnews.zjol.com.cn/zjxc/202411/t20241101_30616770.shtml?v=1.0 ；https://www.qzfz.gov.cn/zwgk/ztzl/lhzt/jwgksxqd/dhjd_65990/xp/202508/t20250814_3200266.htm 。参考用于空间规律，不复制现实景点或新增未经定义的玩法。

验收：海侧卸货/晒网作业场→沿街商铺与告示栏围合公共街心→民居院巷→村口农路；矿口/公交生产动线沿生活区外缘。主街从场地一侧出入，街心用铺地、场边和现有公共地标形成尺度，避免宽土椭圆与工业穿村直道。巷口/门牌/石坎随真实门向与地势堤防；田门对真实田边。墙坎实物若有阻挡须Core可达/碰撞一致，不能显示层虚构碰撞或私移建筑/服务锚点。保暖复古像素。旧档/真实槽/正式包保护继续，河v3仍单独停放。

原planner在新`coastal-village-layout-20261119`从c2c、原Art在新`coastal-village-art-20261119`从cb1d、原client在新`coastal-village-client-20261119`从504a，分支均codex同名。先各自产出具体坐标/模块尺寸与接口/绘序mask方案和cache示意，当前不生产写入或构建；架构结合对照图批准精确生产范围。planner独占Core真实布局，Art独占Art模块，client独占WorldView布置，不新增角色，不建第二份总计划。必要建筑/锚点/碰撞移动须先列旧档策略和可达证据；优先现有DTO可表达布局，确需场地polygon再提schema。

**后继可逆生产追加授权：** 三树与当前QA固定资源路径隔离。原Art接口尺寸确定后立即做可接入石巷铺面/堤边晒网卸货模块，兼容旧helper，禁止跨真实通路实体墙；原planner具体坐标确认仅roads points/width、无建筑/服务锚点/水河/碰撞变化即可生产并一轮定向Native，坐标差分同步架构；原client可先做不改权威锚点的WorldView布置，收到Art接口/Core固定坐标即实际接入。无需等对照实拍才写生产。建筑移动/新不可走墙仍需精确旧档与可达裁决。当前QA独占Godot窗口，后继导入/无头待释放；Native独立运行可行。交固定commit/源SHA/实际接入及必要证据，不以计划或纹理换皮冒完成。

当前对照窗补充：504a/1ac新window-01在arrived quarry首错，6.03秒exit-15、0PNG，正式保护及19refs同；headless1406/0不替代GUI。QA保首红，独占runner修实际XY/path末点/焦点/Input/重规划状态诊断与正常500ms drain。已授修好后一次≤20秒矿口→采石GUI诊断，独立profile/cache、真实焦点、不放宽4世界距离、不改生产；后继三owner继续隔离生产，但Godot排后。后续实拍独立街心/港/田门/总览先取，采石首帧末阶段，任一错整窗仍如实不通过，避免采石前置使其余全无图。

路线诊断后续：原QA504a/1ac独立窗口6.90秒exit0/13-0，真实连续焦点400ms后自然Main矿口558286→采石586322，终距0，29帧焦点true/Input零/未重规划；500ms drain成功。原首红缺记录，不能反推原因已查明或称修游戏；无PNG/首帧像素。trace SHAa1a0a7e969cb4a385cadd89a367dd563d91053cc64dfe4a104259f9775e04419。原Art获下一唯一Godot短无头ab57914两helper解析/实际draw，完成即释放；QA准备正式12.8包睡前私槽证据，先不重504a六图，修正分阶段脚本用于村镇后继。

睡前面板用户新增交付授权：原planner实核正式12.8签名、PCKad5b、ZIPb127、真实槽ae812同；当前源已床边开板/取消/成功清板。旧101-0和74-0仅历史早包，不能冒当前包实测。排Art短无头后原QA稳定包专用私槽最小实机睡前/零力放石，先核复用脚本与fixture，正式槽不动；此授权不把未验村镇混入包，已装稳定版通过则无需无意义重装。

村镇隔离生产实况：架构现场核planner `coastal-village-layout-20261119`已建codex同名/c2c，开始roads-only。Art后继386913a57612fb14617ad6632f511b80313addb9（parentab57914/cb1d）已固定，Art SHA51c2ba22fb001f9c4d7371716c2ceb8431d892a1cf8049f0de2903c9b689c6ac；石铺/港网箱公共helper兼容，完整18×12场地/凹口/exclusion/mask门，真实_draw6-0、draws1，log SHAb4eff465a867c8f69674b53f89e1547b0dbc5cb444e5e6ac68b92d9b17992d56，不冒像素。client获精确386913a接入。Art500ms后无Godot已释放；当前原QA获稳定12.8睡前包独立槽最小实际窗口≤90秒及必要短解析，床板取消/正常睡独立进程读回/零力放石，保真实槽音频。结束后排client村镇联合，源生产并行，无新包安装。

**村镇29路Core已固定并授ABI增量：** e4f71dd8339aa88f91e91cd9b9fd15d71dd76d82 parentc2c，coastal-village-layout树clean。架构核handoff SHA19adcbb7f9bdb6ebe3756a90963c010884c26de0820af45d6b17daa8e2133264中23证据refs及3变更源Git/disk同；生产仅CoastalGeometry.inc SHAfb09a32b8779843468a215ac6252d16d9390e6cc5df6d2896ac2c89c8fbc31ae，Native1018/202/229/47/60均0，旧7档byte同。contract SHAe0bb4306fe8142091e9b0a1a693a1e0978e00ad5cfa4bc7d3f972fc4eaf85fd8：删inner/outer，单market_lane宽6，新增dike_service_lane宽4避生活公共场、chen_home_lane宽3接住宅，港场接路/田门/湖路调整。建筑/水/锚点不变，聚落围合效果仍需真图。原main获现ABI树精确e4f整合、只Geometry重编、保旧库；编译可并行，Godot Bridge29投影最短门必须等QA睡前槽释放。client获新DTO并须改旧双环outline为单侧开放公共场，实际港场18×12网箱须非零draw，不以helpers绿冒布置。

**正式12.8睡前专项已接受对应范围：** QA `.cache/installed-sleep-12-8-20261119/batch-01/result.json` SHA52dbe9a5bd0e840819f2d288107e6ee00ccd8c6648d56e5dd416874b57daffd0，13.37秒，写16/读8/零力放石365共389-0，三个独立OS进程exit0/500ms drain，正式包ZIP/槽/audio/输入前后同。使用安装App内Godot+实际PCK/lib、私有HOME，有来源旧S11床边checkpoint程序输入；非本轮launcher执行/真人/全自然开局。架构和PM逐看三原PNG，1280两睡卡/Esc全状态不变、清晨春2日05:30独立进程恢复、体力0“石头回家了”可见；PM产品接受此专项，无需重装。清晨词跨行完整为未来UI小项，非本轮阻断。已绿不重跑；KEY_2实际执行仍待最短独立追加（已令QA备，main29路Bridge释放后≤20秒再client），不把仅展示卡片冒该分支执行。当前唯一Godot槽为原main村镇Bridge。

村镇匹配库已独立核：ABIef7fab0b85869840a516a3e9bb27671416c4ff3f clean，Coree4f/Bridge1fe；handoff266a1d1252c9f7b507557edf2acf4149428612fce3404f0f4bb1f2a6e62fec7a的38refs+3复用依赖+9保护当前同。lib9f89d66659b952d9e4ec7c70f30fb4cfbfea395d7291ff91fc398e1ae8e0217a、archive44023ebf35b6fc1b846bd4815b06c9067dfa258f439460384050cb7988d954a4，只有Geometry新编，其余9成员同1ac。实际Bridge1521-0，29路全point/width对e0bb合同，非roads与1ac同，两代表S12全byte读写重读，原库137refs保全。main500ms清理已释放；现QA已授KEY_2≤20秒追加，之后client获实际Main新29路/开放场/港模块非零draw联合槽。无新PCK/安装。

**睡前专项缺证关闭：** 12.8 KEY_2追加tide-batch-01为24+8=32-0、9.47秒、两OS进程exit0/500ms drain；未知潮预览五精确字段缺席/中性文案，实际Main程序2与同库独立Core sleep(1)十字段同，私槽SHAad2b86a48a68c1629d4d7c6c556e1e237a2576b2ab40c2c36f1fb2abcbda0eb8新进程读回，实际春2日00:16/干潮。此追加用独立绝对save/audio/log路径，不改变系统HOME或PCK用户目录；正式槽/audio前后同。架构和PM已看两追加原图，合计421-0/5图，接受两个睡前选项/取消/睡后独立读回/零力还石正式包受控程序输入专项，不重装。根自有`.cache/architecture-sleep-review-20261119/acceptance.json`绑定5图/两结果哈希，原pending_visual_review自动结果保留不冒未审；清晨换行留后续UI小项，非真人/非本次launcher/非全尺寸仍明确。当前窗口已正式交client村镇9f89实际Main联合。

**当前唯一窗口：中国村镇110cd9d固定实景，已授原QA。** client110cd9d0c0be83e3f696e0f28bc429c55c3ef616 clean/Art386913/Coree4f/lib9f89，handoff e6a328a427a44721c0fcbcb3610d60308d9e3b61bf3a56bcb88e3879bd161419（client树.cache/coastal-village-client-20261119/handoff.json），架构核21refs和Main/WorldView/UI/Art四源Git与隔离project同。最终实际Main46-0/29roads/8draw、134石铺spans/5draw、港网箱170231（161225起18×12）5draw，首draw采石目标1064568/提示24538。首驱动covered类型解析红/exit0无marker保留，最后绿要求marker且无SCRIPT ERROR。client500ms清理后源冻结。原QA获独立profile/cache≤90秒2x诊断总览、正常4x港场/田门/街心（兼看陈家短巷）、矿外缘采石后项、鱼塘及自然首帧；400ms真实focus、每段route trace、2秒renderdeadline、首错正常drain，先图保留、整窗有错如实未过。无旧504a/睡前重跑、无包安装。像素尚未验收。

村镇实景window-01首红已保：10.57秒exit1、正常500ms drain，仅1张2x总览/sidecar，港途焦点OUT后Main清路（末323.6385,284，目标144214，Input0、未replan），首次有直接焦点记录；不反推旧504a红原因。架构实看总览：迷彩消退/粗直道拆分/港小网，但建筑仍疏离、馆院大环明显、空草地多，未接受中国村镇观感。已授QA同固定110cd9d/9f89仅补缺5局部+自然首帧window-02；driver遇真实失焦记取消并有界等真实focus-in稳定400ms，最多每段2次重新公共path_to同目标，总≤90秒，不硬设焦点/强行物理/放宽4距离。先港田街再采石鱼塘，原总览不重复；持续失焦留图正常drain，生产冻结。

**村镇实图技术通过、产品需修：** window02为35.39秒exit0/57-0/500ms drain，5正常4x图已由架构/QA/planner逐张实看，四路线终距0，无本次失焦/恢复，所有保护同；首3自然采石帧prompt24538/target1064568安全边20不重叠，晨采石图本身未解锁不能冒采石成功。加原window01的2x总览仍未接受中国村镇观感：绕馆/屋大环与孤立西式橙屋、场地空旷；港网小、箱被店铺sprite边挡；田图未见真实田格、陈家短巷终点无住宅界面；鱼塘左鱼可辨。根`.cache/architecture-village-review-20261119/review.json`绑定5图/技术结果，候选110cd9d/e4f/9f89保留不包。QA仅准备真实田块机位，client只读提出完整sprite避让/院落收边，Art核可执行沿海墙檐与港物模块。planner建议最小先删movie_front_link北接、电影屋由south_lane入以减大环；物理移标本屋365276→339276仅备选，须另ID及旧档冲突策略，未授生产。

### 2026-11-19 最新优先：用户再次否决道路规划，真实全路网重做

用户最新“道路规划还是太丑了”。六图证明四区地表有变化但整体道路未通过：横贯东西粗直带、梳齿门路、田门平截、暖棚/木匠裸路端、矿车发卡。当前唯一道路Core owner仍原planner01a1b68b，新独立`coastal-road-network-20261119`/codex同名从abcb创建；河v3在另一树保代码/红绿，现进程自然完成，最后3处当前layout header测试窄修后存checkpoint即转道路，不继续扩河阻优先项。

V3最后test_save11.cpp:15精确追加授权：仅World.Load真正S11默认目标期望改kCurrentLayoutId，sourceVersion11/Migrated和显式Legacy→2历史控制保持；husbandry354/0、mine497/0已回，save11原875/1保留后仅受影响重验，不扩阻道路。

河v3已在独立树保全未提交，parked handoff `.cache/coastal-river-v3-20261119/parked/handoff.json` SHAa4a643e2131b1072ea054d68e7cd63741597bafc0f484d4d908f3434fdf86a44，12生产源快照/patch/211-0与历史红存在；不冒冻结交付。planner已转新道路树。旧test_coastal_overhaul_roads.cpp追加窄授权仅上一版精确数量/节点/起点适配，业务全宽/碰撞/Query保持；新独立网络测试须真连通/服务终点/层级，旧abcb红/快照保留。

**新28路Core已固定核收，唯一后继ABI已授：** c2c92c3d79f426345b37283afd5e557261ba12bf parentabcb，road-network树clean；handoff SHAbe7efde2b70e3fc613bb8b80be239e5cdbcc4ff3024a687c850cb7977ccd278d核41refs+3源Git/disk同，几何源382df896b97d55599bc9ee1450e060aaada4993c7464bfeffb0e332d700d2b6b。仅roads，28条；最终街心为market_square_inner/outer同起265284终304252两线，已移酒馆东侧避屋顶（此前三线草案不用）。Native全幅1003/网络193/院田229/晨47/旧7档60均0；47计数为原不变晨测试起点路点变导致waypoint少2，无弱断言。原main现ABI树获精确c2c增量、仅Geometry重编、保2bc/52e，实际Bridge28路点宽投影/Query/必要旧档最小门，不重128长行走。河84af独立。clientc21/Artcb1d已固定道路材质/降迷彩，但三段合成合同需窄适配最终inner/outer后再新库实际联合；不拿旧22库冒28绿。

28路匹配ABI1ac已核，client最终实际Main联合已授：ABI8ccfda81deec0270e4e6b86a6c9ad68af9725b06 clean/Corec2c/Bridge1fe，`.cache/coastal-road-network-abi-prep/handoff.json` SHAf3a0db3950178d6e37eccf4840778578ecaf77db754452b66953db15735d9d2d核45refs；lib1ac10055a6561ba0b423fabf6df1963cc942bee425731f40dd78c2bad4df7c7d，archiveb860c02cfcf55e575a55352ecae08d3d3e0ae475b08d77b616c65a94e169e9b3，仅Geometry新编。Bridge1503/0全28路对Native/contract、非roads投影与2bc同；3代表旧S12byte同（余Native7档继承），晨Query/公共路径10/0不重128长走。9正式保护/旧库/41Core证据全同。client获新独立cache/profile真实双线街心面积/材质掩膜/新路植物及Main3ee首帧门，固定后才QA窗；河84af不混。

**最终28路整景联合已核，原QA唯一新窗口已授：** client504a3035c772349a308c084cb2f2cf42a7aed4f7 clean/Artcb1d/Corec2c/lib1ac；client `.cache/visual-polish-road-network-20261119/handoff.json` SHA09d71b27d074e696374a81be6052f2cacf653669ba434c7465afa7021d832862，架构独立核19refs及4生产源Git同。真实Main13/0、28路7draw，采石首draw目标1064,568/提示24,538；仍非窗口像素。原QA获独立新profile/cache一次≤90秒正常4x街心/港口/田门/矿区与采石、2x诊断总览及有鱼塘；有界自然首帧、500ms清理、实时正式保护，旧失败窗全保，不重旧长链。该组合源冻结直至图形窗口释放，无包/安装；下文旧“无新图窗”等仅历史记录，以本条为当前锁。

原planner首写只CoastalGeometry.inc的roads块及自有test_coastal_road_network*.cpp/cache，暂不改河/ID/服务点。实际重组酒馆/告示栏不规则街心，主街分段绕院落，西接村港/农场可读门口，东收窄碎石道到矿口/公交，矿车采石共享服务动线，码头短工作场；尽量用现points/width DTO表达真实结构，新增面/schema先报。全幅田格/底座/水/服务可达、晨NPC/车及7旧档定向检查，不删用途明确的支路、不造假门/施工状态。新路网固定再原main精确ABI。

原client现树独占WorldView材料/地表后继：与planner按新road id/width约定村街土路/矿区碎石/田边小径层级，稳定像素边/短磨损草侵；草沙大硬阈值迷彩降对比、细阶过渡，院落底色可绘到实际路下去绿缝，实体植被mask仍严格避真实路/水/田/基础。减少同款灌木重复。Main3eea972首帧同步（注释+force_update_scroll）已独立19refs核、真实Main11/0，待后继组合使用；原六图仍f2，不冒3ee像素。

原main保2bc所有产物证据，仅准备新固定roads的Geometry后继增量；此刻无新库构建/包。原Art继续独占Art与必要小模块，client不得改其文件。

**六图窗口边界：** coastal-overhaul-visual-20261119/window-01六PNG/sidecar已生成、实际已审，之后新增首帧观察等待frame_post_draw无界卡住，85.8秒超时exit-15，整体incomplete，无终态marker/采石观察json，最后实例未500ms正常drain。输入/正式保护前后同，但不能称整窗通过或首帧已验。农场farm[0]面板遮主田、矿口帧未处采石交互不能验采石。原QA仅修后继脚本所有wait deadline/退出drain、正常物理真实移动、选田边可见与真实采石目标机位，不再重旧窗/3574链；新候选固定后排主街/港/田门/矿区4x+2x总览，必要有鱼图。无新图窗，原红证全保。

### 2026-11-19 用户扩大范围：整张主地图整体画面改造（当前执行锁）

用户最新明确“画面太丑了，整体优化下”，PM已授权立即实施；本节优先于下方仅三设施收尾。保当前角色/模型配置与独占树，不另开角色，不打断已在运行的验证。Art297d801设施后继并入整体，不再单独复拍三设施；QA尚未开始的该轮准备取消，原所有红图保留。正式12.8、真实槽、audio继续保护，无包/安装/GitHub。

**道路独立检查点进入整景候选，河口红证不混：** Core道路abcb6b7cd9e25e90038bd4048eca2e328e9b3efa仅roads数据，20→22，加田门/矿车支路、去主街无址35端。架构/PM实读diff及原Native323/0、geometry951/0、晨49/0、7份7f9旧S12道路版60/0逐byte同。河候选旧船差集103/4真实红（255120旧干→新湿，242108旧湿→新干，同XY下船语义变）保留且不消费；同layout2无身份变化不通过，原planner继续只读最小可识别旧岸修订方案，不弱断言或搬动合法新档。

原main已获coastal-overhaul-abi树唯一实际道路ABI许可：从固定git abcb整合（禁止取未提交河实验），Bridge保持1fe，核复用52e未变对象、仅重编Geometry后新archive/link，旧产物保留；最小真实Bridge22路/点宽/服务点、晨车阿山和旧7档读回，独立profile/import/headless清理、实时正式文件保护，无图窗/包。client四区f2faca9待新库最终组合，通过后原QA一次四区正常图，河后继不阻首轮整体画面反馈。

河后继显式版本方案已审并独立授权：原planner在新`coastal-river-v3-core-20261119`/codex同名、从abcb起，独占Geometry.hpp/.cpp、CoastalGeometry.inc、LayoutMigration.cpp、Content.cpp、World.cpp、WorldPlay.cpp、Render.cpp及自有v3 Native测试/cache。保ID1/2旧目录、S12原layout字段增3，新河仅ID3，明确版本/家族判断，不改Types/经济/一般Save语法；旧bin拒未知3。1→2旧逻辑后接2→3；仅真实差集冲突迁移，船保旧水域和下船语义，有界确定寻址，无解原子失败保live/原档。原两船红→绿、合法旧档只layout变、新3再读全文byte同迁移0、unknown/无解、coop/return/物/潮滩可取及潮位桥钓点定向Native是冻结条件。原河WIP/103-4红保留，不影响道路ABI首候选；此授不含ABI/Godot/包。WorldView家族支持3待client单独后继，禁止planner跨文件。

**道路新库2bc已核，client最终联合无头已授：** main整合def820ac882a73bc06b5b0833601680dd1d82587 clean/Coreabcb/Bridge1fe，ABI树`.cache/coastal-overhaul-abi-prep/handoff.json` SHAeb0ea0adda21f90766589948d7694180f9bfa3f1ba829efde80154bcb57c741f，架构核42refs+3复用依赖+9保护同；新lib2bc92984ba286305febe16193afd78292a1d370e6dc3d5086e4d55a573c521f0、archive690a3c3cf3186c0909982dc68beb1fc1ebe72848a4b8d202ee6e6dafbe059ecd，仅Geometry新编，旧52e不动。实际Bridge1154/0含22路点宽与全投影/旧7档byte同、晨128/0 106步。client固定f2faca9/Art9729获独立cache/profile最小新22路实际Main绘制/掩膜植物/地表与相机提示门，不重旧功能链，无图窗。QA已只读准备6图最短路线（4x四区、2x诊断、独立有鱼塘），等最终组合再授窗。

联合Main提示时序红已保：roads-draw-final10/1，采石目标1064,568仍被950,566提示盖，私有重新计算诊断可移但非生产绿。原client额外窄授Main.gd仅相机设置后force_update_scroll或等价同步、再ui.refresh，先观察普通Main首可见帧/自然更新，必要才改；不得用测试私有布局调用冒通过，不改倍率/边界/规则。仅受影响定向绿和精确后继后授QA窗，初红不覆盖。

V3原planner测试窄授权追加test_geometry.cpp/test_coastal_world.cpp/test_layout_migration.cpp：仅ID3合法与默认3、显式旧2→3的精确契约期望；未知ID拒绝换为未定义ID保留控制，旧2fixture按测试目的显式构造，不能全局替换。明确Legacy→2/2→2原断言保留，Load报告/原子/幂等/字段业务约束不弱化，私有首红保留。

**整景固定组合核收，原QA唯一六图窗口已授：** clientf2faca9/Art9729/Coreabcb/lib2bc，client树`.cache/visual-polish-roads-20261119/handoff.json` SHA65b780f8e78a4c302892a32a72beacba4e4b32452e8ce48f9d5af2fdca40ddf5，架构核21refs+4生产Git/disk同。正常Main物理驱动10/0、22roads、15draw与四区/新路mask通过；Main未改，冻结物理首刷新10/1及私有诊断留存，不能当首帧已验。client停止追加该候选源改。QA在正常路线首真正渲染帧观察采石prompt短遮，不能私有重新布局掩盖；≤90秒六图（4x四区、2x隐HUD诊断并恢复、原有鱼塘补图），实时占用/正式保护、500ms清理、首错保留与侧车输入固定。架构开授时无Godot，旧图全保，不多尺寸/经济链/PCK/安装。河v3不混。

首写归属：原client继续`visual-polish-client-20261119`分支同名，独占WorldView.gd与自有测试/cache，已通过SampleUI提示避让保持；原Art继续`visual-polish-art-20261119`分支同名，独占Art.gd/必要小模块资产及自有测试/cache，起点297d801。两者即刻生产而非只提方案，接口同步由原owner协商，彼此不改对方文件，架构裁冲突。

- client：渔港/堤外、村街中心、农场边缘、矿区四区域的地表分区和空间组成，加入土色院落、街沿可读地面、成片疏密植被，减少满屏重复小草与无差异空白。WorldView负责区域布置/绘序/完整权威geometry避让，不能只调噪声参数冒整体优化；使用Core道路、桥/步面、建筑基础与地标，不凭绘制制造通路或碰撞。
- Art：统一暖海岸色板，堤坝海侧岸脚/湿沙/礁石聚落及可组合地物/植物helper；与client先明确调用及geometry传递。可按实际需要生成一批可入游戏模块，须统一像素比例/透明背景并真实接入，不交概念图或整图覆盖；优先利用现资产/绘制函数。
- 原planner：继续20路只读调查，尽快交首片真实道路/河口方案，逐一指明断头去向、解锁显隐、固定钓点、river_approach、旧档水陆与可达边界。架构评审后另授新隔离Core树实施及最小通行/迁移验证；当前7f9/Core与52e库仍冻结，不混改生产或擅自新ABI。
- 原QA：等待最终固定整体组合后一次正常4x港口/村街/农场/矿区至少4帧，可另1张2x诊断总览，兼顾三设施；最终源/库固定、实时保护、原图对照与侧车完整。此刻不启动新图窗/import；已运行过程可结束保记录。图窗需架构按最新候选单独排期。

Core首片已实际授权并创建`coastal-overhaul-core-20261119`/codex同名，起点7f9；原planner独占CoastalGeometry.inc、自有test_coastal_overhaul*.cpp/cache，test_geometry仅受影响精确目录期望。道路与河分别提交：田门/矿车小路先核全宽不穿田格/建筑/水/服务点；北河候选保y≥160、河脚230180/抛242180/river_approach和海连通，做新旧岸差集与旧S12玩家/物/潮滩/boat边界Native最小验证。LayoutMigration暂只读，真实冲突保红再裁，不删物或换档掩盖；此授权不含ABI/Godot/图窗/包。原Core树保留。client必须消费真实geometry，勿写死旧20roads；暖棚按真has_greenhouse，木匠/影院未接不能捏造施工状态或可用门。

匹配ABI预备独占临时移交原main01a19870（原Bridge对话provider故障，PM已同意）：新`coastal-overhaul-abi-20261119`/codex同名从backend1fe创建，仅新树cache/构建脚本/handoff归main，Bridge源码不改。先核52e依赖/精确输入与最小投影通行读档方案，旧对象/日志/库不得覆盖；Core固定且迁移边界架构核收后另发唯一实际构建许可，此刻仅准备，不ABI/import/Godot/包。临时构建归属不接管Core/Art/client。

两视觉owner允许独立cache/profile最小受影响parse/draw，不重旧经济链/全矩阵、不新ABI。整体完成必须看到四区空间层次与道路/海岸真实可读的大变化；局部接缝改善或三设施通过不等于总体通过。

### 2026-11-19 当前优先：道路、海岸与社区设施画面优化

用户要求画面优化；随后用户明确追加“看看给所有的模型根据人物调整下模型”，覆盖此前保留配置要求。总负责人负责设置并复核，架构记录下列后续调用目标；不打断正在执行进程，不因换模型重跑或另起任务。原QA window-01的31/0仅功能证据，三张原图已由架构/PM实看：道路交叉边线切割，矿车灰块、鱼塘被人物遮住且辨识差，采石点撞右下固定提示；视觉不通过。原图/原失败记录保留。旧11月12日图窗已经结束，以下分工与窗口规则优先。

**PM实审同结论，Art第二次窄修实施已授：** 保client3fbaa3e道路/提示；原Art在现独占树一次细化矿车可辨轮/铁框/矿石、鱼塘不规则上缘加深至左侧7.5world并侧鱼身尾眼、采石主体从人物两侧露出且有切面。塘候选world外轮廓154262/156260/165260/171261.5/178263.5/180264.5/180267.5/156267.5/154266到已知主路中心最近6.0>半宽4，须再核完整layout近邻道路/建筑。保持服务点/状态/碰撞/API，仅Art修改；client消费最小提交后最小受影响parse/draw，独立后继handoff，旧图/记录不覆盖。固定后原QA再有限三设施图，不重总览/经济链，不授包。

后继真实布局任务单列：原planner01a1b68b只读7f9几何和新全图sidecar，逐一映射断头road id/服务地标、直河原因及空区用途，给同源Core拓扑小方案与可达/碰撞/存档迁移/Bridge影响；仅自有cache分析，无Core修改/构建/新ABI，不混本设施组合。用户道路真实与布局目标尚未整体完成。

**首轮四图实审：局部改善，设施辨识未全过。** QA新`.cache/community-rewards-visual-20261119/window-01/`于2026-11-19窗口12.44秒exit0、36/0、四PNG/sidecar完整，架构独立核338输入+7保护项全同及4图sidecar SHA一致。架构/QA均实际逐张看：道路路口原横穿暗边消除，采石提示已避左下、Stone3清楚，阿山矿口左可见；塘虽不跨主路且脚在南缘，但约88×18屏幕像素细槽、鱼似白划线，鱼辨识不通过。采石人物遮中心石簇，两侧暗块辨识弱；矿车较灰块改善但仍木槽感。2x隐HUD白天总览仅诊断，不代4x正常视角全覆盖；真实断头路与直河拓扑不冒本轮渲染已修。原Art先只读真图准备塘/石簇最小改；道路、提示组合保留，未授新图窗/包，PM独立评审中。

**组合已核，原QA唯一实景窗口放行：** client3fbaa3ed26de2033fde02ccf2dc0dbe6d9499982 clean，Art最终f022419（已撤02e4跨路候选视觉），handoff `.cache/visual-polish-client-20261119/handoff.json` SHA99eb8c8e841aa3a11b08cf214c929996443f21791041564cbf9af859612a502b；架构核16refs+4生产Git/disk+Art原owner同。Main6dc1077未改/WVf28460b/UI645b3de/Art864a571，精确lib52e；合成交叉道路0失败，真实Main16/0、12draw，20路边缘重建单次48ms后缓存（非FPS结论），正式包/槽/audio前后同。原QA获新独立cache/profile复用原三设施受控真实Main路线，一次1280×720三图加白天道路/海岸诊断全图≤90秒；第4图缩放2x/隐HUD须标明诊断、恢复并核状态，不能冒4x正常游玩。开窗前再核无Godot/最新实际保护基线，不硬套历史hash；固定源侧车与图sidecar、500ms清理、首错保留，不多尺寸/全矩阵/经济链。未授包/安装。PM与架构逐张实图后裁视觉。

本轮角色模型目标（2026-11-19用户追加授权；实际生效层次由总负责人逐项回证）：

| 角色 | 模型 | 推理 |
| --- | --- | --- |
| 技术架构师 | gpt-6.2-astra | high |
| 总负责人 | gpt-6.2-sol | medium |
| 主程序集成、核心玩法、客户端、系统玩法策划 | gpt-6.2-sol | high |
| 世界观对话（当前承担C++ Bridge构建/联调） | gpt-6.2-sol | high |
| UI、自动化测试 | gpt-6.2-sol | medium |
| 美术、玩家体验验收 | gpt-6.1-terra | high |
| 音乐音频 | gpt-6.1-terra | medium |

世界观角色返回纯叙事职责时目标为gpt-6.1-terra/medium；当前Bridge工程职责保持sol/high。

总负责人实际回证：用户纠正已有6.2后，总负责人已用官方工具更新并实核10/12：架构6.2-astra/high，总负责人6.2-sol/medium，main/client/planner6.2-sol/high，UI/test6.2-sol/medium，Art/QA仍6.1-terra/high，audio仍6.1-terra/medium；且本地只读模型/effort记录吻合（含总负责人），不等于当前运行turn热切。核心玩法01a1b6a1与世界观01a1b6b2-9207两旧会话报`App-server task is not ready: model-provider`，provider字段为空；前者旧记录model虽为6.1-sol/high但任务未恢复，后者仍terra/high。两者目标配置保留，应用未成功，需用户在对应聊天手动选一次模型；未绕过CUA安全限制、未改内部DB，不阻本轮client/Art/QA。

固定功能基线client19b3b3117e6f6dbc05a977d0eb9157f9c5f87175、backend1fe24372d328e38c88a5fdf22f65da4e0199dd50/Core7f9da8e，精确库取community-rewards-backend-20261112/.cache/community-cart-morning-abi-20261112/libtide_game.dylib（SHA52e045891c81c8754f949b70bbef2ba2d273ef5cbc62496ab19d896165d90af1）。两新worktree均从client19b3创建，branch为codex/加目录名；旧树保留，不切共享树。

- 原client 01a1b693：`visual-polish-client-20261119`，独占WorldView.gd、自己的定向测试/cache；本轮额外窄授SampleUI.gd仅常态交互提示布局/避让。处理所有道路面先画后统一边缘/细节，交叉口不能留穿越路面的暗边；草地/海岸低频层次不得假造道路、陆地或碰撞。消费Art接口替换三设施占位绘制，位置/状态仍来自Core DTO。采石遮挡优先修提示安全区，保持Main相机4x与Core设施坐标，不为截图挪设施。SampleUI授权仅此owner，无另派UI；不得改面板流程、动作词/E键或经济逻辑。禁止编辑Art.gd/Core/Bridge。
- 原Art 01a1b68e：`visual-polish-art-20261119`，独占Art.gd、自有定向测试/cache及必要小资产目录`assets/art/community-polish-v1/`。现函数/资产细化暖木铁矿车、暖灰石簇、可辨岸线鱼塘，按真实world比例与锚点，避免玩家遮尽塘面；只显示现有解锁/鱼种/ready/upgrade状态，不发明到站/耗尽状态。道路暖米D1AA70/暗边A87E50可作起点，低频碎石/侵边、水岸窄分层。先与client约定分层道路/设施调用接口；不编辑WorldView/Main/SampleUI，不新批量生成图。
美术首版helper为6dc7171，塘鱼侧移504e270仍不作视觉通过。PM进一步授权塘采用Core原anchor作为底中服务锚，塘体纯视觉向北、南岸在脚前，按玩家14 world高度保留可见水面与鱼；不改Core点/半径/碰撞，由Art独占后继处理，client原样传anchor。最终实景须核玩家确在岸边且有鱼可见。 架构随后核原QA权威roads：main_street(150,254)→(170,254)→(188,260)，width8；Art02e4北移15导致塘y246..257跨路250..258，已否决该候选作为最终版本。Art后继须塘轮廓位于道路南侧，利用约9world浅纵深和横向侧水面/鱼避人，保原锚与真实道路，不再硬套整塘北移。

- 架构仅根agent.md协调、接口裁决、提交与证据复核；PM独立产品审图。Core/backend此轮保持冻结；若必须改真实拓扑，先交明确证据由架构单独裁决。

允许两owner在独立cache/profile最小parse/import与受影响绘制无头检查，不重旧55/9/128/鱼塘链或全矩阵，不新ABI。生产图形窗口暂未授；固定Art+client组合后原QA独占一次有限实景对比，使用原三图路线，必要补道路海岸一张；实际运行前再次核窗口占用与正式App/ZIP/真实sample槽/audio基线。正式12.8、真实存档与音乐不动，无包装/安装/GitHub。本轮完成标准是实机画面可辨、道路交叉自然、目标不被提示遮住且权威交互保持，不能以无头绿代替视觉通过。

### 2026-11-12 当前片：矿车、采石场、鱼塘真实回报（源码阶段）

**Main最终核收，原QA唯一三图≤90秒已授：** client19b3b3117e6f6dbc05a977d0eb9157f9c5f87175 clean，cache/community-client-morning-20261112/handoff SHA3a06c5ff8cbc304536642a5de71556e0be46648ac35f6aeab2295d1064b46273，架构核23refs+4Git同；匹配Core7f9/backend1fe/lib52e actualMain55/0 draws6+旧600档normal5ticks晨9/0，正式12.8与槽audio前后同。PM明确授权原QA新cache/community-rewards-visual-20261112/独立profile一次1280三图≤90秒：晨间乘车后矿口能看Shan与cart、采石成功实际提示/Stone+3、塘ready收取提示/有鱼。只最短同路线headless门、源与库固定、开窗前核实时无Godot（架构当前空/client idle）、500ms清理/首错保红；不重55/9/128/塘链/多尺寸。实审新设施清楚合现像素风、Shan未遮没，不以有图充通过；正式12.8/PCKad5b/ZIPb127/槽ae8120/audio缺省保护。未授PCK/包/12.9交付，图交PM后再裁。

**晨间新库52e已核，原client最终Main定向无头立即执行：** backend1fe24372d328e38c88a5fdf22f65da4e0199dd50/Core7f9，cache/community-cart-morning-abi-20261112/handoff SHAfe78125bc3c8ac60cfb0f25f709c121a107dd2cc17379977ca147056f550a134，架构核38refs全同，builda0f后继仅晨间测试。该cache/libtide_game.dylib SHA52e045891c81c8754f949b70bbef2ba2d273ef5cbc62496ab19d896165d90af1、archiveb1ce5e9335e399d776277b10a8a6d2fccf91486a07aba80d34f4190719474e64；实际原600档Load保旧pose532260，public5ticks到601正常刷新534280，再真实路线乘车落可走矿口DoorMine、ShanTalk/S12重载128/0，原红/旧94ab149refs保持。client当前19b3b31获匹配52e独立profile/cache最小import与实际Main晨间路径/相机/提示/三处draw定向无头，正式12.8及真实槽audio前后保护、500ms清理、首错窄修；不重旧99/128/塘采石长链，不图窗/包。固定Main后排有限实景，不能用headless冒像素验收。

**晨间Core7f9定稿核收，backend唯一匹配增量已授：** 7f9da8efe7dedf44f63ab9115441445d11f25d3f parent155 clean，planner.cache/community-cart-morning-20261112/handoff SHA ff26e3c128cb63495bff343121b3ceb6c08431642864831dd6294e30b010d3fc；架构核44refs+10objects+4源Git/disk同。晨49/0、geometry936/0，534280普通r0 shan_mine_work与Content旧work420300定向映射两生产新增行；cart532260/矿口558286/另外27NPC/5npcAnchors未变，三正常路线与Talk/车实际落点通过。原backend获精确消费7f9，保旧94ab/archive06ea及handoff不覆盖，独立cache仅Content/Geometry新编+archive/link匹配库；只真实10:00旧600红档私副本经public tick正常整分钟刷新（Load保旧NPC pose契约不改），再正常走车Query/Act→矿口与ShanTalk/可达、新S12/原件hash。新fresh600可作控制但不替代旧档刷新证据；旧99/塘/采石链不重跑，500ms清理，无图窗包。client待新身份再晨间最终Main。

**晨间矿车整圈阻断已证，Shan独立普通工作landmark窄修已授（534280候选待定向绿）：** 原155与backend600档均10:00 Shan同车532260，r14覆盖cart r12，7213合法点全QueryNPC，路径可到但无可乘站位；旧p420300精确映射cart导致二者随锚共同移动，因此不移cart、不跳NPC、不换时收口。原planner唯一新增Coastal普通landmark shan_mine_work（非npcAnchors观察域）、Content::NpcPlaceAt仅Shan旧工作目的420300分支，保7–16日程/Legacy/其他NPC/天气RNG/文本/矿车532260与矿口558286。548270私有候选逻辑通但client按sprite绘序估人物约80%被矿洞遮，已否决；仅替代534280（洞左侧）获单点CanWalk/道路/车与Talk/矿口探针，通过即落生产。planner拥有这两生产文件、自有晨测及test_geometry.cpp仅精确目录+2→+3/新id例外两处（不弱化其他约束）；未通过不冻结坐标。client其余无头可继续，矿车最终闭环暂缓。Core新定稿后仅Content/Geometry匹配增量与晨间真实Bridge/Main，不重塘/采石/跨OS、无图窗包。

**匹配新库94ab核收，client实际Main定向无头已授；晨间矿车仍单列待裁：** backend最终a2624bda4b4ef8f1b4694c7d73b29835aff5266b（build cd06c87，后继仅5测试文件），handoff backend树.cache/community-rewards-abi-20261112/handoff.json SHA91d580567931696f4d77e415874737be9e31d0fa0cda3115be2ccf5412ac526b，架构实核149refs全同与postbuild diff。该cache/libtide_game.dylib SHA94ab1f44f1ddf6dad77c2c1aac012c7e33aa6ac316371afb3c706b04773d54c4、Corearchive06ea680c7a3213e7bb3fa122a6411da4317d7508bc889bb1d8a6db2d3da0829b，旧1bb/archive保留。实际Bridge rewards99/0（1200分钟fixture）、context19/0、真实塘write193/read196独立OS、复合回滚8/投鱼10/存档XP核6均通过；首600min阿山同点的99/11红保留，不冒晨间可用，planner探针待返。client获冻结a48f8d6或自有后继+精确94ab独立cache/profile、运行前后12.8/真实槽/audio保护，最小import/实际Main动作词与路线相机/塘投鱼/真实draw headless，500ms清理，优先用planner晨间合法路线，未裁前可做不依赖部分；不重后端全链、不新图窗/包。backend仅运行后确认槽ae8120，未取得自身独立前hash，该边界保留。

**晨间矿车NPC重叠单独审查，不以移时绿掩体验缺口：** 新backend ABI首红为晨间阿山位于矿车中心，改人物离开时刻后99绿，仅视作三事务隔离证据。PM要求原planner自有新cache只读/最小Native核真实晨间NPC/半径、CanWalk/道路可达且Query==Minecart站位；若存在，backend用同库真实走该站位只补一case、不重99/鱼塘跨OS/ABI；若全域遮且无营业时间规则，保存红后架构裁最小站位/锚点修，不擅改Core、跳过NPC或宣称正常时段均通过。Core155和当前库先固定，原失败与移时绿分别保留。

**Core155窄修核收，原backend唯一新ABI及定向实际Bridge已授：** Core155f49ffd4da1c211e704cdf40a228990966162b clean，handoff planner树.cache/community-rewards-core-20261112/handoff.json SHA90a0f85f27d503f9782883d7a034e5aa0332f1b136992a3835ba9f9db7f00817；架构实核29refs+11objects+2源Git/disk全同，恰WorldPlay.cpp QuarryRock一行AddItem返回guard，原同体21/9红→21/0绿、新成功/锁定12/0，其他196/writer3/reader13按精确diff继承。backendb9ba848cb39dd4b7929dd92b9172cbb35e7a0c1d clean源码已审，prompt与query_at共用display_verb；获原树精确消费Core155后冻HEAD/inputs、独立cache一次新ABI，WorldPlay/Bridge新编，不复用旧Corearchive冒新Core。只新库实际Bridge读纯净/verbs中文、锁定/距离/scene拒绝、矿车合法落点、采石原子、基础塘真实投鱼sleep收成/升级量2/满包保产出及独立OS S12读回。最小隔离host/profile import/headless允许，500ms清理，首错保红窄修，仅重受影响；不重Core196/Hall/全矩阵，无图窗/PCK/包。client c506fdb/64e2a7f源码已定待匹配新库，旧1bb不验新接口。

**Core红证已核，Quarry唯一窄修已授；矿车无须Core改：** planner c867生产未动时Native --quarry-red21/9，容量0（24槽其他物满）、1/2（Stone堆INT_MAX-1/-2合法受控非自然边界），Stone不增但XP+4/仍报三石，原log保留。AddItem先CanAddItem全或无，无99上限/部分入包假设。架构已实读红和controls196/0，授权原planner仅WorldPlay.cpp QuarryRock完整3石成功才XP4、失败全部状态不变/明确背包满，数量经济随机Save不改；仅受影响红绿+必要成功/锁定控制。矿车实Act落558286可走且Query DoorMine、仍OW，无Core落点修复。鱼塘投鱼/真实睡眠/职业×升级×日期奇偶/复合满包回滚及S12独立reader13/0先前控制保持，不重全矩阵。

**最小Bridge合同及动作意图：** backend tests/community_rewards_backend/contract.json已核；OW places minecart/quarry由World.PlayPlace、pond由FishPondPlace，community_rewards投影minecart_unlocked/quarry_unlocked/pond_fish_id/pond_fish_name/pond_ready/pond_upgraded；interact kind minecart/quarry/fish_pond，ok依真实状态提交，中文UTF8，无收成预测规则副本。PM要求query显示verb由backend真实状态给：空塘投鱼、待产查看、ready收取，矿车乘坐/未修好，采石采石/未修好，client只消费不猜，不显示看看却扣鱼。仍单E触发Core，无新面板/确认层/稀有鱼特例。源码固定后再授ABI。

PM已批准延续完整Goal，基线为已正式安装12.8的c867a313066c296ed2ee4b658ccb966a92a9c26a。架构已从该SHA创建三个独立worktree `/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/community-rewards-{planner,backend,client}-20261112`，各branch为`codex/`+目录同名，严禁切共享树或覆盖上一片。仅三原owner启动；UI/Art/QA/main此阶段不新增派工。

- 原planner 01a1b68b：planner树只核三Core规则、正常来源、失败原子性，拥有`tests/test_community_rewards.cpp`及自有cache；先针对源码定位/最小Native复现。架构已读到WorldPlay.cpp QuarryRock无视AddItem返回仍加XP/报三石，须真实红证据后再授该case窄Core修；不得先改经济/数量/随机/Save。
- 原backend 01a1b6b2-9207：backend树唯一`godot-rebuild/bridge/tide_game_bridge.cpp/.hpp`及`godot-rebuild/tests/community_rewards_backend/`，接Core真实Query/Act与只读权威状态/位置DTO。先交字段合同再稳定实现；不得在Bridge假造资源/位置或先改Core。新源码不得用旧1bb声称功能通过；此阶段仅源码/测试准备，无ABI编译。
- 原client 01a1b693：client树唯一Main.gd/WorldView.gd及`godot-rebuild/tests/community_rewards_client/`，基于现素材与权威坐标接三目标可辨标识、交互反馈、矿车Core瞬移后路径/相机同步。沿用现interaction提示，不先新增面板或改SampleUI/Art。先按真实合同实施源码，未授Godot import/图窗/包。

验收边界：未修好/错误距离或场景拒绝；矿车由Core移动并落于合法可走矿口，客户端不能假移；采石满包不得虚报/吞资源/误加收益；鱼塘真实投鱼→睡眠→收成，升级前后数量按现Core规则（须分离职业和日期因素），满包保留产出，S12独立读回。持有物品/升级入口及正常取得路径核清；不改既有经济数量与随机。固定Core/Bridge/client后架构再排唯一新ABI及定向headless，不做全矩阵。正式12.8/PCKad5b/ZIPb127、真实sample槽ae8120与音频缺省保护；此阶段无图窗/PCK/安装/GitHub/音乐。

### 2026-11-12 下一片：公所六包与暖棚实际回报（源码阶段）

**12.8正式本机交付完成，架构独立复核：** 原main已将正式App/ZIP更新到20261112.8，release HEADc867a313066c296ed2ee4b658ccb966a92a9c26a（522输入/Core5ec不变）。receipt本release树.cache/hall-greenhouse-release-prep-20261112/DELIVERY-20261112.8.json SHAcb7dc576b85834c6d7be6e387df0b2cb063347371e47ca963d3ea616d58216db，架构实核11evidence refs全同、安装Info版本、PCKad5b4346bf3443e546af0b71c2ce964bbd21755428af7e251e813f6509f5940a、ZIPb1279a0ea186205f3dbb712fba233ef19f84ced0351a8d9fb916cb380a159abf及strict签名exit0。候选8gate333计数/0失败，正式两资源门绿，installed真实launcher/Main headless4/0、511.037ms清理，合337新计数；Hall48810→48822/GH48828→48840独立OS完整S12 bytes同。旧12.7完整备份在Applications/潮间带备份/20261112-公所暖棚升级前-164242，架构实核备份版本/PCKaf3d同。真实sample-slot1.txt本片始终ae8120ac257d9a23cf242cf44978296a1188e74f75d72165cfd01779cdddbbc8，audio-settings始终不存在。候选bundle已在独立bundlefix修为hall-greenhouse-candidate-20261112-8、identity998aa56ce4075598adde345a3202c291e086970df6ffbd4546624b7ac8e5363c，原PCK及8gate不动，首次deep签名被normalizer拒的原ZIP/log保留，后还原Godot根签名闭合。源实图验收继承window04，不冒实际包pixels/自然18取得/新跨季/真人试玩；没有新图窗/GitHub/音乐。

**12.8候选实际包窄门通过，正式交付进行中：** main新release源c867a313066c296ed2ee4b658ccb966a92a9c26a clean，Core/src对5ec零差；架构实核package identity79d3182024566a77ea2345fd4787943c33535727a3cc60b964870361f4ba8246的522source+4payload全同。候选PCKbbe94e1165f0bca08b2546fad899e4c1b9f1998009cf7ba401311f0edf88e8a0；actualPCK8stage exit0/verified，API110/Main135（连续两次显式单件捐与失焦/读档拒旧、GH域）、Hall writer18/reader26与GH writer18/reader26分别独立OS全0失败。原跨季与自然范围不扩大。候选profile新hall-12.8正确，但架构发现Info.plist bundle ID沿旧coastal候选12.7，已派main最小元数据更正/重签ZIP与身份链保原证据，PCK不重导/功能不重跑。formal/installed仍待main完成回证，不能把候选通过称正式安装。

**修后三图产品通过，原main唯一12.8差分交付已授：** window04位于QA树.cache/hall-greenhouse-visual-20261112/followup-5cde/window-04；QA38/0、7.97秒exit0无诊断，架构核336输入+6保护项全同并与PM逐张看三原图：公所第1/6组、选物反馈、末项/奖励/捐赠按钮可读，暖棚4×3土色格与正确标题可辨（角色正常遮首格部分）。review fc5213111b76787f063ac6e0e1c617abdf419f216209c95998279ef78f53e10f，原window03/前检红保。原main获唯一新hall-greenhouse-release-v1-20261112 worktree/codex同名，从正式5ec整合backend441+client5cde，精确raw1bb；Core不变，不重复UI合并。新APFS候选20261112.8/profile/bundle；只actualPCK必要资源字体/源库身份、Hall实际Main连续选捐及失焦读档旧请求拒绝、GH域与两scene S12独立OS读回/退出，不重源码26/跨季长链/道路/全矩阵或新图窗。PM已授权候选→正式差分/严格签名ZIP/installed launcher通过并备份12.7后恢复安装，无须再等确认；正式12.7及样本槽/audio在替换前保护，不碰音乐/GitHub。当前仅派工，未声称12.8已产出或安装。

**修正组合核收，原QA唯一三图复窗已授：** client5cde71607ceea6540745b979408ae74f7444723d clean；cache/hall-utf8-beds-20261112/handoff SHA5abd5241c6d7fb2d0ec7f8f2119e540525a9791cc27c9065c5114ea63d0b5efb，架构核11refs+4Git同。固定backend441/lib1bb、Maincc3a/WV1b6408a/UIe360d66/Art7dd；actualMain受控13/0、17draw、六组名/选物回执精确中文/暖棚标题/12DTO通过，无像素结论。架构当前main/client idle且无Godot；原QA获新window04/独立profile，复用原v3/capture同三张1280图一次≤90秒，启动前再核占用，500ms清理/正式12.7及slot/audio保护；只必要parse与身份门，不重全矩阵。先实图目检再议最小包，未授PCK/正式替换。

**三项显示修正已固定，授权client最小匹配联调：** backend441f94c97f6126c6d1c03b6d4cf9055f83faed0f clean；UTF8 handoff c42d628e0274acfb66e4337c0f80e1d6086188908159db798d0acce4a61dae2c，架构实核28refs全同，251输入稳定，原331精确Unicode25/17红保留，新26/0。新lib只取backend树.cache/hall-greenhouse-abi-20261112/hall-utf8-followup-20261112/libtide_game.dylib，SHA1bb95d5120e79f4de525a8d582925306a070fa8652a78bda01a0fec87907b698，Core archive5df不变。backend历史转向已自查为延迟旧回复，未改旧树/hash。client4e2bdb4已含26f8415十二格边界、6f1d120柔和土色与UI78422f9标题，源clean；现在唯一原client固定新lib1bb进行受影响实际Main中文/暖棚标题/绘制定向headless，500ms清理，不重复129/26全矩阵/18链/跨季。新handoff核收后原QA同3图一次≤90秒复验，开窗前核实时占用；formal12.7保持，尚不授包。

**首轮三图不通过，三owner窄修显示缺陷：** QA window-03真实31/0、8.94s exit0/保护稳但非视觉通过；架构/PM实看Hall组名与选物反馈乱码，QA侧车bundles.name已为UTF8误解码字符串，普通ItemName/reward正常，非字体推测。backend唯一修新hall中文String/Variant UTF8构造，真实DTO逐字精确红绿+最小增量匹配库，不改事务/Core/重全六跨季；UI不得以替代字符串掩坏数据。GH12畦像3条浅木块与地板混淆，client唯一WorldView改柔和土色/每格边界以辨12格，保Core坐标；UI唯一按真实farm_focus.domain修“暖棚菜畦”，外田原文保。review247f2f558bea48b4c78c5e4d02e0b7fcfa5c387a9585c81ba1629e455f9b69a2，inventory4badab4456c12bac64d30b349197c2a4a618d1b6c7fa999c41a2ced555d1f3ac。原前检01因整inventory顺序不变假设错误停；v3完整项多重集合仅忽略位置+money/bundles/completed/selected通过18/0，原红与错误路径import保留，不改生产掩过。先单写修并冻结匹配源码/库，再仅受影响DTO/Main/UI/同3图复验，复窗待实时排，暂不main包/正式替换12.7。

**PM已授唯一新室内三图短窗并派原QA：** 固定f0aef67/840/331/UIcf89，架构现场无Godot运行、main idle；QA现原树自有全新本机cache/hall-greenhouse-visual-20261112复制窄project/受控fixtures，独立profile槽音频/12.7保护、最短同capture路线parse-headless通过且启动前核无占用，即直接一次≤90秒1280×720：公所上段选物与提交、同页滚到末组六包下段、暖棚12畦/真实焦点。500ms清理、首错停保红原图逐审；不重129/26/8、多尺寸/地图/全链，不等二次PM确认；受控非自然解锁，无PCK/包装许可。原图交PM通过后才交main最小差分交付。

**Main/UI定向无头已核收，待最小室内像素验收：** client f0aef670d47fd44b6ac9315116a9e57929cd6919，handoff本树.cache/hall-client-final-20261112/handoff.json SHAe31f8319f51e9e439dc417121e86ebad261d4ffb6742a492c4930f87093825d8。架构核18refs+Main/WorldView/UI/Art四Git，精确backend840/lib331与独立profile；UI合成DTO129/0（3 SubViewport尺寸非像素）、farm显示8/0、actualMain受控26/0+24draw。实际开板只读/同页连续选两物再明确捐1/失焦-progress-new-load旧操作失效/两门公共入口出口/室内种植不改外田；500ms清理。main-attempt1/2分别11/23项阶段通过，非失败；最后26日志绑定。无自然取得全六、图窗/包/真人结论。新版暖棚入口按has_greenhouse显示，保12.7；下一仅确定公所面板与暖棚室内最小视觉，尚未授开窗或导包。

**最终840/331新库已核，client定向无头立即执行：** incremental-840/handoff SHA2fb7ee2f39a152dbdca893f1d5b7bded0518fef27a6ab2d4576a41f6eb94b1c1，固定backend84063d97b95abe263f02e2694dc9772e6ca5a1ae，新lib仅取该cache/incremental-840/libtide_game.dylib SHA331cb0911aacdbc9d4abc1300e09765a759e26bf027d442862f809e35ec8c610（worktree bin仍5ac）。架构核当前/旧保留lib、archive、起止250输入manifest、编译链接命令、smoke脚本/原log-result；新库15/0 exit0，Corearchive5df同，旧78f/5ac链明确继承。原client现在独立APFS固定自身+UIcf89+新331，parse/UI专项→实际Main开板连续选物显式捐/防重生命周期/两室域/真实draw，500ms清理；发现自有代码缺陷继续窄修，只重受影响，UI/后端交原owner，不等待重复批准。未授图窗/PCK/全矩阵。

**后端受控链已过、文案后继匹配增量已授：** 原backend ABI handoff79ffd6a88ba4d1174a1c1faff118602c2d6521e58284a4ba4f1582cc3279c6d1；build78f770221696ff88f77b93a90d534a06490292c9/lib5ac3ef7feee9be2b0537c76cbe83aa9193104a95155f117a845fd0623a2210c4/archive5dfb65d41c10702046b75d390132175c08c0bbec801bb373f9e012531863083d。架构实核identity/库/原logs/fixtures，basic19/全18捐献104/公所独立reader4/门8/拒9、暖棚writer501-reader500通过；writer35329/reader35332，公开播种浇水移动睡眠跨季再重读收成。受控日28与库存，不冒自然18取得；先前把自然day29与AbsDay比较的红断言保留，修后仅重受影响两阶段。当前84063d97b95abe263f02e2694dc9772e6ca5a1ae含c35奖励字符串一行生产差+tests，不与5ac冒一致。现授原backend先逐hash保留旧库/archive/identity到稳定路径，再一次最小Bridge增量编译固定840，新库仅实际文案6项/has_greenhouse/DTO smoke及完整来源身份；继承78f未影响绿，不重全链。新handoff架构核后client条件无头生效，无图窗/包。

**真实回报范围与文案裁定：** planner基线5ec只读事实handoff d9f353b521b08af3163222ab19ca24a199eacee4c8189487f53393da937a1a21（架构核11refs）明确：矿车/采石/鱼塘尚缺Godot公开执行；HasElevator不登记mineElevator到达楼层，不赠即时传层；cookLearned低8位变化不新增当前TryCook资格，既有菜谱原本可做。以上作为后继回报缺口保留，和本片正在接入的Hall/GH分开，不称全部设施已可用、不改经济或补造厨房门禁。UI/Bridge玩家文字只述真实完成捐献、资料记录和金额，不说此时才“新解锁可做菜”，不暴露flag/Godot等术语。该文案窄修不新开生产任务、不阻塞正在进行的新ABI定向验证；冻结构建中不改输入，安全阶段以真实后继身份收口。

**源码已核，唯一新ABI与定向无头阶段解冻：** backend b96d33de91f924893cb7c8e41ff9eceb3b0e6bd7/handoff099d7df316458f71af27e9b24ee11ee3d981e04b1a8526b5a7b141731e0a55ab架构核4Git/disk并读两场景/交易/ghFarm投影；UI cf89正revision后继已核，client已精确消费成54813f6。planner只读无需Core规则改动的实证。backend先窄增snapshot.has_greenhouse权威解锁bool，client按其画已建入口（恒存在place不代表解锁），各固定后直接授backend原owner一次本机APFS新ABI，Core保持5ec，合法受控S12与本片定向真实Bridge：查询选物零扣/明确捐与seq-rev防重、18项40/200奖励及会员互斥、两scene入口出口、暖棚种水/公开睡眠跨季收成与外田域不混、save独立OS重读。非自然全六，不全44/35/长链。新库架构核后client条件直接parse/UI专项+实际Main开板连续选捐/生命周期/暖棚绘制与域headless，独立profile槽音频/500ms清理；不旧771假验，不图窗/包/覆盖12.7。此前本片禁止build条款由本条窄范围覆盖。

道路/四建筑12.7已经交付，不重开旧门。PM继续全游戏迁移，明确优先公所六包可查看/明确捐献/结果/存读及暖棚真实入口与跨季种植；不改六包18物品、每件1个、完成每包40金/全六200金、潮贸价格互斥与S12。5ec源证：Bridge123/216缺Hall/Greenhouse，interact1023白名单缺三入口，load1291拒两scene；snapshot748仅外田；Main/UI无bundle，WorldView689无两室。Core World.cpp1116/1529/2530/3373已具规则。原owner现场planner/backend/client idle、UI上turn结束。本阶段仅源实现/静态检查/自有测试准备，无build/import/联合运行/图窗/包/正式覆盖；后续按固定源再排验证，不拿771旧库验证新API。

四个全新稀疏worktree均在 `/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/hall-greenhouse-{planner,backend,client,ui}-20261112`，branch `codex/同目录名`，唯一base5ecb10f4aa464c5712ac34d801573b83743d666b，保旧树和证据。所有者分别仍原planner01a1b68b/backend01a1b6b2-9207/client01a1b693/UI01a1b682，不另起角色。
- planner只读Core/既有Godot来源，独占本树cache事实清单与必要未执行测试草稿：18物品正常来源、跨季/厨房依赖、六包回报真实可用、TakeItem质量槽语义。先不改Core/经济/Save/枚举，实证缺陷报架构再窄授。
- backend唯一 `godot-rebuild/bridge/tide_game_bridge.{cpp,hpp}` 与自有 `godot-rebuild/tests/hall_greenhouse_backend/**`：Hall/Greenhouse scene_key/name/support、入口出口/合法load、权威场景places与ghFarm投影、公所只读DTO与明确单次捐赠事务。Core生产保持。
- client唯一 `Main.gd`/`WorldView.gd` 与自有 `godot-rebuild/tests/hall_greenhouse_client/**`：两场景消费、Hall木牌/暖棚畦实际权威位置绘制、农作反馈/相机/退出、面板与失焦/暂停/新档/读档生命周期；只复用现素材，不改Art/UI/Core。
- UI唯一 `SampleUI.gd` 与自有 `godot-rebuild/tests/hall_greenhouse_ui/**`：六包需求/已交/可交显示、明确交出当前手持物1件、结果/真实回报与禁用原因、关闭与pending/focus；不直接调用Core/Bridge、不改Main/Art。

**六包正常来源只读核查补充：** planner穿透5ec：所需ItemId::Fish不是FishItem(species)鱼种；Longline为PlotKind，Query2661/2686走InteractKind::Plot，Bridge1119/1122已有Act分支，World3108放桩/1010次日成熟/3124收原Fish（可35%空），snapshot plots与WorldView已有绘制；冬8第92天16h节礼为另一已绑定claim_festival来源。无需新增Longline白名单或替换捐献鱼规则。夏甜瓜籽/秋芋头种初始已有，原TryCook无厨房升级/learned门槛，不凭旧设计另加条件。此为planner静态公开链核查，未跑自然取得全六长链。

**公所交互v1.1补充（覆盖必须关页换手持的体验）：** PM要求避免18种物品逐次关页。UI在待交且库存有物需求行提供“选此物品”，发 `hall_select {item_id,revision}`；Main附同一正event_seq调用 `hall_select(item_id,revision,event_seq)`。backend同真实context/revision/fingerprint/共享seq守门，服务端找该未交需求item的首有效库存slot，复用现select_hotbar/swap_slot拿到手边语义；仅显式选物可改变手持/库存排列，不改数量、金钱、bundles或奖励，不自动捐。返回kind hall_selection/data/非空玩家消息与刷新revision；hall_data查询仍纯读，随后独立明确hall_donate才消耗。UI选物/捐献pending互斥，保滚动与焦点，可连续选下一物，无需关页；旧rev/重放/关闭失焦拒绝，不承诺指定品质。backend/client/UI原各自树窄续权，无新owner/build许可。回报文案只用玩家语言，删除“标记/功能待接入”等开发解释；未真正Godot可用设施仍在审计明确列缺口，不以文案代验收。

**窄接口v1：** `hall_data()`只在真实Hall木牌上下文返回 `{ok,code,message,revision,member,completed_count,bundles:[{id,name,done,items:[{item_id,name,required:1,donated,inventory_count}],reward_text}],donation:{item_id,name,bundle_id,slot_id,available,reason}}`；条目/持有量/完成来自World，原房名/奖励文字按源码核对，禁止UI自己编成本。`interact`到木牌只开context返回kind=`hall`及data，不调用旧Act自动交物。显式`hall_donate(revision,event_seq)`重验真实位置/scene/context、单调seq/有效revision及hotbar/inventory/bundles/会员等完整相关fingerprint，依现Core TryDonateBundle一次交当前手持item类型1件；不可按UI声明available认权、不可捐满/重复/旧rev/关闭失焦跨场景仍扣物。结果 `{ok,code,message,kind:hall_result,data}`，明确实际完成奖励；现close_interaction统一失效，查询/取消零变更。若Core当前消耗为首个同item库存堆而非所选品质堆，不能把UI说成消耗指定品质，先由planner实证裁定。

UI接口 `open_hall(data)` / `update_hall(data,message="")`，command `hall_donate {revision}` / `hall_close {}`；Main附唯一正event_seq，显示刷新只读，无选择即交易。Greenhouse `scene_key=greenhouse`，新增 `greenhouse_farm` 数组沿现farm DTO字段，用World.ghFarm/GhCellPos/FarmPlantingCrop(true)，保原`farm`外田合同；`farm_focus`按当前scene真实query选域并附domain，温室plant_allowed依据原四季规则。Hall/Greenhouse place坐标取Core既有函数（木牌InteriorBundle、出口InteriorDoor、入口GreenhouseRect），不写第二套几何。奖励矿车/采石等未Godot接的后继缺口单列，flag不冒实际可用；受控库存/日期夹具不冒正常全六完成。音乐仍原audio跟听感。

### 2026-11-12 新优先：堤坝外侧画面与全场地布局重新设计

**20261112.7正式已安装，架构实核交付闭合：** release HEAD5ecb10f4aa464c5712ac34d801573b83743d666b tracked clean，508输入；正式 /Users/jiangzhiwei/Applications/潮间带·海风新章.app 与同名ZIP已替换，CFBundleVersion20261112.7（ShortVersion仍0.1），PCKaf3d29eb2fae390d43c07b0c59922fbf50111da8353b2b6e3253c5d5084764a6，ZIP4bd79bb999753b4812a3760b00de8bbff0f2122359ebdd2309b857bf2260a8d9。安装前备份位于 Applications/潮间带备份/20261112-自然道路四建筑升级前-152457。最终receipt release/.cache/coastal-layout-release-prep-20261112/delivery12-7/DELIVERY-20261112.7.json SHA4acfa5ce263a8cdb9cd8d590399f939191c70f9e94eeb6ea9454651912e8d570；架构独立核9证据hash、installed PCK/ZIP/version/strict签名、HEAD/clean及sample槽/audio原不存在保持。候选5gate与formal资源/meta2gate全绿，新计数65=道路Main22+S12writer13/reader26+installed launcher4；formal/candidate171资源除明确profile与解码rootid4byte其余同，UID76逐byte同。actual installed launcher无头Dummy启动/515ms清理退出通过，不冒正式包像素/真人/试听。旧12.6及28保护项保持、正式5项更新/Godot本体同；无GitHub或新音乐，既有3源码图产品通过沿用。地图本轮交付完成，后续音乐听感由原audio跟进。

**地图交付与音乐直接反馈并行排期：** main报告本turn新收到人类“再轻柔轻快一点”，read_thread未展示该输入，不能以可见记录缺失判为无授权。main仅呈现已备gentle-light试听回应，未改生产或混新音频；音乐由原audio owner接听感反馈。12.7地图原授权保持，呈现试听后立即继续固定2fb/34b/771/7ebe整合与差分交付，不等待试听答复、不复造音轨、不让历史记忆替换当前地图任务。

**自然道路/四建筑三图PM通过，main唯一12.7交付解冻：** 7ebe/2fb/34b/771/b40同新档实际Main图窗6.03秒263步exit0，三PNG/侧车，原log2c4766f0，保护稳定；架构实看三图，QA review acd1768229efdee964e2c658d16f3df0b15ccfc11a239824e83be547f29abc44。PM实审缓弯开放田边、门前短岔、主支宽度与磨损草边、四栋风格脚点通过；正常HUD遮部分/全图观察相机/未逐四门交互边界保留，不再图窗。main原release树从2728572精确合Core2fb、backend34b新771、client634后4d8/afb/7ebe(已含Artb40)，本机APFS全新12.7保12.6及正式12.4/玩家保护。复用未影响绿证据，只新资源/源包身份差分/签名ZIP、新实际PCK20路四尺寸和最小Main农田告示板路线/S12控制；不重44/35/长链/全包矩阵或额外GitHub。按既有授权完成可交付集成及验证后可恢复正式更新，未实际更新前不得声称已装。

**7ebe四建筑/自然道路本地draw已核，授QA唯一条件短窗：** client本地handoff8bc49dc657a04eb4c9e931701510c15760985c08a652c0c12323a87a5e6df2a2，架构核11refs及4Git blobs；7ebe566e94eb4f884e06a91fbb108ba04051f74f/Core2fb/backend34b/raw771/Artb40，实际Main新档20道路、四原生尺寸、14draw、6/0，无像素结论。main实读idle，现场仅QA headless import。QA独立APFS parse/同3视角headless路线/身份与正式保护通过并启动前核无其他图窗，即直接一次90秒全图/田边/主街3图，80秒内部限及500ms清理、首错停、逐图审；不再等重复授权，不重复draw或矩阵。产出交PM实审后接main差分交付。

**新道路ABI核收与client本地APFS续权：** backend-roads树34b91750fa56e9235b5417b72989068336501d0a/Core2fb，handoff70b928bb8c10137e665cac9f7bf7cc4d25db756175e47ff57be98c0ea34b3629；架构核34生产文件/244输入不变、新lib771ecf880b6c43861a4a4f965d8beec941ab61c739fa87d2fda84ecebe6b6997及实际Bridge731/0。client四建筑锚点/路面固定后外盘复制I/O卡住，无新draw结果；现授原owner本机APFS自有cache新窄副本，仅git跟踪Godot生产/必要imports/771，禁止复拷历史cache/build或等外盘恢复。独立profile/save/audio定向Main draw，成功交QA完整身份/本地路径；QA可parse与同3视角headless路线，过后架构检查实时占用排唯一90秒实景3图。PM已实看Art native contact通过；不重复绿矩阵，不覆盖旧包。

**Art b40原生图/锚点核收，PM授固定后最小3图验收：** b40f79a5b96b9aef21bc164a1d5d3c25035f34bc(parent9af)五文件只四建筑新资源/Art映射/测试；架构实看native contact并核4PNG/contact hash。handoff外盘coastal-layout-art-v1-20261112/style-handoff.md SHAbd608b153beba757838c870f53d65a3f71e9caa2cae6fcd256592f931ef8af43，boat110x88脚55,87；hall66x66脚33,64；movie66x68脚33,67；joja83x64脚41.5,61，纵向目测1–2px误差，client按实际scale对齐Core而非沿用旧+1。20/9作者工具stdout通过但无独立原log，明确证据限制不借旧log补造。PM实读2fb道路方向通过，固定新库+client+b40完整组合后只一次最小全图/主街/田边3图短窗，QA准备，未固定前不运行；不重复三尺寸/自然/全绿矩阵，无需再等PM逐项确认。

**自然道路2fb已核收并授唯一匹配ABI：** Core2fb386a3862900ee6b5f75cb24f11fc8dce7b4d3(parent8c)仅CoastalGeometry roads块+test_geometry。handoffa48a73e311617375fbca44e0e0b6dad2e304af317cf33d35f603f595c47db41a，架构核29refs及2Git/disk，Native930/0、前后Save/Path131/0及5类保存逐byte同；原44/35不重复。20stroke保原8id/points-width合同，主街24节点最大转角18.4度，西环为开放田边lane，桥deck内直行，建筑门田水碰撞规则不变。backend唯一获新coastal-layout-backend-roads-20261112/codex同名从2028精确消费2fb一次构建，定向实际20DTO逐点宽度/主要桥门及代表S12原件控制，保385/12.6历史。不授图形/包；client等实际新库与Art四sprite集中，不另画大弯。

**四建筑唯一atlas产品通过并授Art窄接入：** PM已生成并实看根cache/coordinator-review-20261112/style-alignment/coastal-buildings-warm-v1.png，顺序船坞/公所/影院/潮贸，透明原图保留。Art唯一获原树新增assets/art/coastal-style-v1/buildings-warm-v1.png（只copy源）、regions.inc/必要元数据及Art.gd四key映射/窄测试；先view实测alpha ROI，不机械四等分，右下越线以真实分离内容裁切。现piece/_native最近邻/二值透明调色管线，禁止再生变体；保旧资源与其他helper。实际native尺寸/门槛/脚点/anchor/contact图交client，Core门base位置范围不变；BBox冲突报具体数。client只消费定稿Art、按视觉锚对齐。与自然roads集中一次真实预览，已封存逻辑/存档证据复用。

**用户追加自然道路（与4建筑集中一版）：** 用户要求“道路太规整了，让路更加真实点”。Core原owner在原coastal树唯一窄改权威road polyline/自有定向测试，主路地形缓弯、支路合理分叉接门田桥头、取消长直锐角矩形环感；保建筑/门/桥/48田身份位置与水体base碰撞/Save规则，优先现points/width合同。client原owner唯一WorldView消费，只在同corridor细化草边车辙磨损，不另画大弯、不改Art。一版固定后与PM+Art四sprite同批验；未授新ABI/图窗/包，12.6现有门完成封存后main待命，formal12.7等后继。仅道路/门/水/旧档少量影响控制，无关44/35/自然链复用，不扩功能或批量图鉴。

**用户新视觉指令覆盖美术收口：** 用户要求“不符合风格的重新画”。PM负责imagegen单张4格sheet，以真实farm-v4住宅/商店暖色清晰像素风为参照，仅boatyard/Hall/Movie/Joja四建筑；Art原owner唯一规格/接入，先自有cache交尺寸crop脚点，新位图独立路径后窄锁，不并行另画/扩图鉴/重布局。Core/碰撞/坐标/规则保持。12.6逻辑与无头证据保留；main仅完成已领S12四门后待命，暂不正式导出安装/发布。成本与无头优先继续，后续仅资产实际差异验证。

**用户进一步无头优先：** 用户询问测试能否无头，按PM裁定后续actualPCK功能/退出/跨进程存读均headless；QA最后图窗不自动执行，先固定源包资源差分与真实draw绑定既有实图，不重复三尺寸/自然链。仅具体新显示风险无法由已有证据覆盖时再排最小短窗；Dummy不冒像素，未目检farm角标/Mine-Desert新marker如实列边界，继续当前交付不扩方案。

**用户最新成本约束：** 按PM转达“节约点额度”，仅完成当前地图正式交付必要既有PCK gates、Core2已领S12脚本和QA最后必要实际包短窗；已完成owner待命，不扩功能/新切片，不重源44/旧35/经济长链，不重复唤醒/全会话轮询/文档与模型协同。仅关键结果或真实阻断汇报；任务继续，不新建Goal或询问确认。

**actualPCK减载立即执行分工：** main不等整套新S12脚本，立即分批执行既有适用resource/API/UI/font与Main退出17 runner，核本次contract12/profile、保500ms清理，不重造框架。Core2唯一在migration树全新cache/package12-6-save-gates准备S12新档save→新OS完整读回、合法S11私副本迁移原件/备份→显式S12→新OS/同版幂等脚本/spec/source manifest，复用main现prepare_delivery run-stage合同；只准check-only parse，不功能/图形运行，不覆盖main已写脚本。main唯一实际功能执行与包身份/index整合，Core2本地交接由架构转发，不因跨聊权限等待；独立35/长经济/跨季不重跑。QA视觉草稿并行，源/包证据范围分开，所有新目录独立slot/audio/log。

**12.6候选已实际产出，静态核验与运行验收分层：** source2728572afad712070a93ad916ade1b5693bd26e3；根cache/coastal-layout-delivery-prep-20261112/build-coastal-layout-20261112.6/package-identity.json SHA6ec3a0c78c8828e97fb3b30bba39109f0f5784d16e0dfd53fd1378b4afcb9bf4，潮间带·新海岸验收候选.app/PCK2eaa2b1e000ef728caa08d5f9e9e433a6c879bf1425c012f9569eb2375ad12a5。架构实算identity/PCK同；PM独立4payload/strict签名/ZIPCRC零._及18LC只归一3签名尺寸字段后完整4285344前缀相等，报告根cache/coordinator-review-20261112/coastal-layout/candidate-12.6-static-integrity.json；ZIP7628e18a80abc696685d3d1fedc71f0e70d46facf7ff01a0eb4b424ab2d78c55。仅静态通过，main继续actualPCK gates。QA获该固定包绑定/check-only parse而非功能/图形；没有现成12.6 S11/newOS脚本，main已获自有cache适配最小actualPCK writer/reader与Main支持出口权，不等QA交不存在成品、不拿旧source矩阵冒包通过。自然Skull c209为S11私副本，Mine/Desert c61/72cd为Core8c受控S12，来源分别标明。图窗及formal仍待运行证据。

**client634真实draw核收，12.6候选构建条件授权已生效：** client634ec1ba32d297f4c7ad2a33b3cbb1bc26f87af1(parent6ca1ffe→e7add)，final-8c-scene-client-handoff SHA8d356c641f3fecd27f984a1797228aefa7189b59a9a0e6c3a4d892fd954c3adb。架构实核四源Git/disk与7evidence；WorldView8044869142f89dbe1f1284968beba3fef72d3c172bc00953c56369dc5cf6fd9b，Art60c/Main19b/UI98a保持。匹配8c/2028/385真实Main受控Mine13/Desert12、新档15 draw callbacks+字体目标字存在，无诊断，非pixels/PCK。6ca按实际farm48 DTO四外角轻标、不假耕种；634读真实fish_mine cast与desert_qi_board，main只合这两后继不再合旧paper70e。main完成固定并集/源blob+raw核验、正式保护、S12任务工具检查/空间后可直接一次本地APFS12.6候选构建与actualPCK headless，最多900秒并持续阶段进展/独立临时/严格签名ZIP资源字体与native等价；首错保现场，不等另一轮批准。独立profile MidOfChaos-Godot-candidate-coastal-layout-20261112-6/bundle local.midofchaos.coastal-layout-candidate-20261112-6，图形及正式安装待实际包核收。计划Sewer/Movie Main项已要求纠正为Core-only，不能借验收扩支持。QA只备最终包最小视觉/存读/支持出口矩阵。

**最终Backend2028/385核收，实际DTO合同闭合供client：** backend-suite树2028feb277c85896db866c0d8ad06f9bbd1fe25d匹配Core8c；handoff cache/scene-place-followup-20261112/handoff.json SHAc48fab4fbc9fcc4c7c487fbac5dd0f9f021dad981e494ba310c316960aaf2b0a。架构实核36snapshot对Git及src对8c、lib/archive/engine/build identity和11新旧log。最终raw必须取cache/scene-place-followup-20261112/source/godot-rebuild/project/bin/libtide_game.dylib SHA385809a085d9791c134176df7c5bdaf4634dd36831db98d70a0f7a1f37e69506；worktree bin仍旧9dadd不可混。新投影仅Desert places.desert_qi_board=World.PlayPlace(QiBoard)80,72/r10/query70；Mine复用fish_sites fish_mine/scene3/standing40,80/cast32,80/r10/query36，不造mine_fish。真实Core场景夹具DTO35/0及newgame船坞545/0；前驱10ab/9dadd的geometry1332/backup63/load9/festival226/doors321/NPC829/Chen8证据保持但不冒新库重跑。Sewer/Movie尚非Bridge支持，仅Native验证。main获固定链与raw，client获真实消费/Main draw窄验并移除伪字段fallback；待farm/paper固定再授候选，暂无新图窗/正式覆盖。

**release源并集与paper真实DTO缺口：** main已从e7add独立整合8c为08a47fe641c8b9822b974f94bff0f3eba56bded3（双parent），自报29Core路径同源、UI710/Art9af已在client不重apply；未复制旧库/运行导包。candidate12.6与独立candidate-coastal-layout-20261112-6 profile获准备，formal12.7仅预留。paper70e合成lookup测试不能证明实际数据：a631 places无mine_fish/desert_qi_board，8c landmarks也无，已有fish_sites fish_mine standing40,80/cast32,80。client/backend需优先消费现有真实scene/domain字段；backend获本片最小只读牌子投影权，必须来自Core既有权威访问器与scene，不硬编码第二套坐标、不改Core/玩法/schema。新suite ABI及client函数补丁用实际snapshot/绘制闭合再冻结；不合旧paper整文件，不拿synthetic4/0充实际验收。

**Core最终8c完整44已架构核收，唯一freshABI解冻：** 8c011fbba53845c4cf32a26c0fbb57faa0178fab(parent469fe6a，含Core2四test-only)，handoff Core树.cache/coastal-suite-repair-20261112/handoff.json SHA1a190bd7c0f3e6b60b68a498e2df69e8a0ab6eb1454fb663a0a579ee11b5826f。架构实核85证据引用、804 Git archive与构建snapshot逐hash同；完整Release默认构建exit0/86.3s、CTest44/44零skip exit0/38.58s，原12红保留。Auto原80季100%/47，节日27在镇可见NPC合法/路径sweep/Query+Act，Legacy队列原样，Sewer354338/Movie348320可走不误门。仅已有raylib部署版本两link warning。backend唯一获新coastal-layout-backend-suite-20261112独立树从a631精确消费469fe6a+8c构建freshABI和支持场景出口/灯会/基本load备份/代表旧S11与sameS12窄验，不新扩Bridge场景，保9db不覆盖。main可消费固定Core链准备并集，待新ABI及client farm/paper固定后另授候选；Native门过不等actualPCK/安装。架构review根cache/coastal-layout-architect-review-20261112/core-8c011-review.json。

**PM产品通过与交付并集阶段启动：** PM实看新全图/河口/湖/晨陈，海岸与整体错层布局方向通过，停止额外美术/几何扩张，仅client在自有WorldView补权威48格西farm轻量边角地界提示（保草地、不假耕种/作物、不碰路径碰撞），固定后最小西farm可视补证，不重8图。main唯一获创建独立coastal-layout-release-v1-20261112树/codex同名，固定e7add起步，不覆盖已有目录/不切共享树；立即按函数/owner准备Core最终后继+匹配ABI+client/Art9af/UI710a+纸条矿水窄修+farm后继并集，禁paper旧整文件覆盖coastal。Core8c011fb完整44未交结果，backend仅准备新ABI消费而未授构建；QA准备受影响actualPCK/新旧档/Main出口/固定画面矩阵。旧35/144按输入差异评估复用，不重长经济跨季自然。正式更新授权沿既有用户授权：Native完整44与最终actualPCK受影响门槛都通过后由PM/架构核证据，再备份安装/GitHub整合，不再询问Goal。正式12.4、旧候选与原红保护；当前无窗口，准备不冒正式交付。

**本轮8图QA审查已封存核收：** 同目录visual-review-frozen-552826c5.md SHA552826c51800bbbe22a9d29b2c85f4203abb083db59503a0d17441064467c4e4；inventory f404384c8571fc485a7d2129e8d3f994f022ab4bea558d22ec40f770cbc4a871、provenance b0fd378a47f371a48a1fcee6aef4846703d5e6e535c2ee9cc54af004b26965f8，架构实算三文件hash一致并读审查。保睡后陈跨图补证、指定图遮头、湖真实涨潮/下缘遮挡及棚顶遮挡，未重窗；当前组合视觉记录冻结，不替代新Core完整suite/实际包验收。

**e7add组合8图已出、窗口释放并架构逐图实审：** QA final-c68-e7add/graphics-run-01，1115步8.97秒exit0、8PNG+8侧车、无WARNING/ERROR/SCRIPT ERROR、正式保护/输入稳定。架构实看全8并逐图hash对侧车一致；晨陈270194完整入镜。指定chen-after-sleep图头部被toast挡，不单独算完整可辨；同run low-river12:26与boatyard12:59的陈完整，侧车均id0=102220，可共同证明睡后家位陆地可见，无需重窗。湖12:40实际正在涨潮/flats仍可走，正常图南部被快捷栏挡、全图补完整轮廓；船棚局部toast遮顶，另全图/晨图补。河海连接可见，西farm未耕地仍无地界提示列产品后继。架构review根cache/coastal-layout-architect-review-20261112/graphics-e7add-review.json；已转PM产品实审。仅source Main程序输入视觉与路线，不冒抛竿/完整农场玩法/PCK/真人/原停滞根因已修，新Core全suite仍待。

**当前QA唯一8图窗已放行：** client e7add5c66812ffd39ac62182a4ca43ee8f93461a/c68/9db/Art60c，架构实核四源Git/disk与14实际draw log892a7bc/cache9log及原warning；handoff0d36c4ed6dae727b2ea803ef120cb722ede6da40fcb26bdf699f93321d898193。QA新路线1115步6.98秒exit0，logcf121e1d3bdd8a454c9d569c1b47eb0d36eb255392a459e8892cfefee980c5df及identity输入已核。现场ps无Godot/main idle后授QA固定47a611图脚本、私新档8图/总120秒且内留10秒退出（不超150），首错/失焦/无进展停保红，结束释放。湖12:40实际涨潮而flats=true必须如实标记，不能称干潮；晨/家陈须图中完整可辨无HUD遮挡。此为source Main视觉，不冒PCK/真人或原间歇停滞已修，未混Core新节日出口修复。

**最终8图runner已静态审，前检有权、图窗待排：** QA final_capture_next_draft/checklist采用实际走近晨陈、床睡后家陈、全图/西farm/低潮河口河湖/船坞8图。架构实读后要求统一≤150秒总预算并留退出、人物屏幕框在真实resize/refresh帧后检查、每个low水图各核实际潮位；画中完整且无HUD遮挡仍须目检。client固定Art9af/60c组合交接后，QA可直接parse+隔离headless同路线新档前检，headless只去尺寸/像素不换路线；仍待前检结果与实时排期再开一次图窗。不等待或混入未固定festival/exit后继，c68/9db原候选证据独立保留。

**四存档测试修复核收、完整suite待集中：** Core2提交277ce5ec101d4367e8733aa481d3009a9eef11c9(parentc6)，仅mine_save/husbandry_save/save11/incubation_phase四测试。架构实核53项源/objects/evidence hash及Git四文件，实读ASAN原栈：Load因旧降版器只认S11而拒畸形S12，测试仍取空Herd，SameAnimal34/HatchAndCare126空读；非生产Load崩溃。合法Legacy writer构造S9/10/11、S12正例/future13与失败前置停止保CHECK，固定c68 ASAN四绿497/354/875/3538，detect_leaks=0不冒泄漏检查。handoff migration树.cache/save-fixture-c68-20261112/handoff.json SHAfc617839f7188450e741654cb55d53e25bfea35a84dff83103e30f5c6aa494f9。planner获精确cherry-pick供集中44，原12红仍保留，不能提前报全suite绿。

**灯会队列几何验收补充：** PM据原Coastal公式指出Qiang id3=(238,194)落该处真实river内。已通知planner同本次队列修复检查全部实际Overworld、在镇且非隐藏/非负NPC的World.CanWalk、建筑占地与可达/Talk/摊门交互；不只消除Stall同点，室内/隐藏按域排除。候选统一+6必须通过全站位审计才采用，原/后坐标和失败点留证；Legacy/人数/时段/RNG与原80季目标保持，不新造系统，也不归因farm停滞。

**Auto与门出口窄修续权：** planner同c68/原80季诊断Auto98.30链为day71灯会NPC队列同点遮摊→未得红线→婚孩/完美缺项，潮贸互斥37非必须。授仅Coastal队列半步候选平移+6，必须实Query摊/可Talk/合法站点及原预算完整目标验，Legacy/人数/规则/RNG不变。Sewer出口采用权威exitNormal合法外点；Movie若probe确认被NPC/邻Sewer触发，可选权威安全方向但须普通与skipNPC Query及可走实验，不能盲用东向；无门坐标/优先级改动。原Glyph生成93新增0删仅既有Content文字，来源记录保留。

**短图形未复现停滞，Art缓存独立后继核收：** QA原固定组合PID91152/11.83秒exit0，真实三resize/五capture后farm→home69步通过，focus=true，未sample/未强改状态；log ea5bd41a9350697205af11d2ac87ed2db90e4373f0f72767dab43940aea1e4fb。原异常保留未定位，不宣称已修。Art9afbf079d330d9d3cc01c46b9aa2c3dac31314c0(parentd6)仅强持museum/smith源PNG+专测，Art内容60c1d45dcac855f95dd3fe3656f1261bc54f2088d7eb6297073f6bc32bd006f4；架构实核Git/disk两文件与before/after log，20次调用原各20实例/cache总40→各1/cache总2，RGBA两图全同，单次耗时非帧率基准。handoff5651fc885f449a410bd39c1f401810eab75cd9b4e1b736bf429ae7a6ab669661。client获精确消费与draw后新冻结，QA准备实际走近晨陈/睡后home陈、低潮河口河湖与船坞补图并保阶段标记；固定新身份与所改路径前检后再排≤150秒/≤10图单窗，当前无窗口占用。

**当前短图形诊断与Art缓存窄锁：** 架构实读精确farm→home headless日志bfc02aea，69步9.58秒exit0，path约2ms；不冒图形原因。现场ps无Godot后授QA唯一一次≤30秒原c68/9db/ee7/Art641图形诊断（含必要resize/截图/phase、自PID短sample和终止），不强行focus、不混后继，结束释放，非完整地图验收。Art原owner同时获自树无图形≤30秒museum/smith各20次资源诊断；若确证按source instance_id缓存但未持PNG导致重复加工，最小用既有piece强缓存或等价强持源，证明像素逐byte不变、重复同实例/cache有界再固定独立后继。PM观察原log约488/487重复load，不直接当停滞根因；client不得代改Art，旧d6/641保留。

**四NPC最终独立公开路由已核收：** c68/9db组合，test提交153e469f80cf49a4216208c53c44a98f88f4247e；HANDOFF在tests树.cache/coastal-layout-independent-run-20261112/final-c68-npc-bridge-direct/HANDOFF.json，SHAbbecaac28ae2cd4f43b23a21da95dff58655400622e80dec5a402cf8b9abb1ef。架构实核39引用hash全同及raw receipt/log/result，独立OS89431/11.084秒/exit0，8路144检查零失败，994公开移动/9316公开tick，五阳性文字对批准035930完整同、三阴性空观察。237输入及库/原资格档保持；最小non-editor host成功，原editor signal11与错误profile key smoke保红。此为受控all25资格档的Bridge交互，不冒Main/PCK/自然取得/真人，35 Native与全CTest分开。测试owner已报push和ls-remote同，未合main。

**图形停滞诊断路线勘误与续权：** QA首次headless 12.18秒/144步通过，但实际farm→chen_home→home，与故障farm→直接home不同，不能用作精确对照。原证据封存；已授仅修自有runner严格farm→home一次≤30秒headless阶段定位，记录path_to/步进/相机恢复耗时。headless无真实帧和OS resize，不能因此断言图形差异根因；暂无完整图窗重跑许可，client继续生产根因诊断。晨陈截图未将陈清楚拍入，不算视觉通过。

**当前两条发布阻断，按新归属修复：** 精确Gitc68全CTest44项32pass/12fail，原log在Core树.cache/coastal-full-suite-c68-20261112/attempt2。Core2唯一追加拥有test_mine_save/test_husbandry_save/test_save11/test_incubation_phase四测试+诊断；孵化SIGSEGV必须先定位不归fixture，不越改World。planner负责其他失败sim/play/regressions/playbook/auto/museum_building_bases/coastal_world与自有Core根因，coastal相对夹具路径可窄修；唯一可运行gen_glyphs更新Glyphs.inc并核字符差，不改文案。Auto98.30/43及出门不可走是真实业务待定位，不弱目标。改测试只实例语义/明确Legacy保CHECK，原红保留，受影响修后集中full suite。另QA最终c68/9db/ee7图窗仅5图后farm→home停滞，113.93秒人工SIGTERM exit-15，不能用wrapper reason null冒自然退出；client主诊断生产绘制/route，QA新phase标记最短链一次headless<=30秒，可sample自PID，暂无重开完整图窗许可。5图含全图诊断/西farm3/晨陈但陈不可辨，低潮河湖午陈未覆盖。

**发布前完整既有Native Suite补缺：** 已核c68定向Native/独立矩阵不能替代§9完整现有CMake CTest（sim/play/stress/game_input/secret_note_actions等）。Core原owner先查精确c68全suite记录，若无在隔离固定输入build一次完整注册suite，保原业务断言与原红证据；旧坐标fixture仅可用实例语义地标或明确Legacy对照修正，不删弱CHECK/降覆盖。不重独立35或自然长链，图形组合并行；发布/CI前必须明确结果与未覆盖项。

**最终集中Core c68已架构核收，最终组合执行放行：** c68b5d5c256171a15d0c8ad7d45433f9e56c641a含same-layout恢复/棚/NPC站/chen_home102220普通landmark/river真实向y0连海。架构实核37源Git+disk、30 evidence refs全同及HEAD clean，handoff core树.cache/coastal-home-river-final-20261112/handoff.json SHAc290d5b52ef9591f4487bc2d6a11bdef448a0dc3d4a7ee2c2e2f336e92642831。D/R Geometry719/World2030/helper133/原390反例12全0，非ABI或图形。backend唯一获完整链匹配最终库一次构建/定向验；独立35旧corpus+same3+既定typed拒绝最终Native组合一次验证；client接Artd6a73acd（Art.gd641a1810）实际draw并冻结；QA据c68新库/完整client准备全图、西farm、河湖、陈日程真实路线预算后最终单窗。旧3b8/6dbd/65eb与所有原图/红证据保留不覆盖，不再取旧live源混头。

**陈返家水上误映射已定位，采用明确home语义局部修：** 旧NpcHome88,200被generic最近旧Dock112,224映射新Dock104,84得到80,60，真实08:30后/12:25侧车一致，非出海日程。Core获独立chen_home普通landmark+Content Coastal NpcHome/返家分支同源窄修，Legacy/晨chen_dike/天气RNG文字不变；不能把home加npcAnchors导致Bridge #9 foreach扩大晨钓观察域。候选102,220需实际合法站位/门Query核后固定，不盲采。当前不改generic最近dock算法波及全部迁移，明确港口映射与原安全恢复保持；后续通用映射风险另评估，不扩船系统或以船sprite掩盖。

**NPC站点后继实测与时间语义更正：** planner已实际窄验Lin156,136邻真实西礁可走/可达，Chen270,194与SitDike286,194分开16且Query各选正确目标；Lin非低潮365,274与Museum365,276已有偏移，实际门点Query正确，不改门/优先级。待作者固定三文件后继；Geometry579/World1993为其当前Native范围，非已合图形。合法same-S12 Load未推进完整byte保持；正常NPC刷新按既有整游戏分钟或潮滩条件变化触发，纠正此前泛称“首Tick”不精确，不新增Load时强制重排。QA当前3b8视觉组合不临时混此后继。

**同Coastal占地冲突修复合同已定：** Core定位helper from==to直接Loaded早返。Core2唯一负责same-Coastal候选内validation/recovery，保合法已有坐标及所有非XY，仅几何冲突的actor/coop当前scene、overworldPos外域、外域owned物与habitat资源作确定性最小移位，不再次LegacyMap、不按潮搬岸/更改旧船陆地语义；无位false由World wrapper丢候选，live与原file不变，report如实、重复Load幂等。不撤内部390读支持，不改schema；planner只管World调用与受影响自测。旧390/3b8/exit19保留，新档视觉并行。另planner核Lin低潮锚430146与真实西礁生境是否不符；若真实rocks仍西，选合法不占桥的邻近锚同源修，不移礁区/改RNG或75文字时段天气奖励，不阻当前冻结视觉前检。 产品补充强制对照：合法当前S12新档及真实合法靠近可交互rock/machine档，Load前后XY与完整序列化必须不变，不能将Legacy occupied.Clear距离8无差别用于same版而搬动合法近资源位置；仅真正base/水域/桥面habitat冲突可恢复。layout2尚未正式发布，此次不承诺任意编辑器迁移，正式发布后拓扑身份与迁移另明确。

**3b8船坞新增占地发现同layout2旧预览档冲突，兼容结论暂红：** 独立由390 S12真实FindPath/146步走到154,184保存，390独立读回合法，3b8 Load成功但CanWalk(player)=false（棚base覆盖）。反例在tests树native-390-attempt2/boatyard-counterexample/390-actor-under-future-shed-s12.txt，原35已迁档3b8几何绿不抵消新增1红。Core负责提出actor/coop/return/放置物一致的原子拒绝或安全恢复最小合同；390/5de均内部预览未正式交付，可明确中间布局S12支持边界，但不得静默卡死或宣称兼容全绿。禁止移棚/弱可行走/换fixture凑绿；新档视觉组合可继续，兼容与正式发布不获通过。

**首轮实际地图已出图，视觉后继已派发：** QA5de+client ac0 source Main PID65865/14.82秒/exit0无诊断、148程序步至脚点104,84，7原图在QA树.cache/coastal-layout-early-preview-20261112/window-5de-ac0-01。架构逐张实看：村内主路/建筑分区可辨；海面浅青硬竖条、海水层次弱/栈桥细长，派client核水体投影裁切融合，Art仅同几何内海岸/浪线/桥边层次改进，不改碰撞。满潮晴天单时点、query为空只证路线不证码头交互；overview仅camera变化且下方HUD遮生产区，不冒全地图/低潮/河湖验收。后继QA准备明确camera-only南部无HUD诊断及正常视野低潮，等固定组合再单窗。原36构建输入前后相同，但当前目录35同+1测试后修已有handoff声明，不能写当前36全同。船坞base欠项仍单独后继；不是PCK/真人体验。

**最终迁移Core390已核收分发：** 390889be44fb0bc41c5da01e0c1362e08e365af9含Core2 20be7d9，架构实核37源Git+disk、82证据引用、HEAD及tracked clean全同；handoff core树.cache/coastal-final-native-20261112/handoff.json SHAebc0e254e8f5aef123ec98c3ee38dbef3a34c7b6a192770115173a0b19236ad6。Debug/Release各World1950/helper77全0，船旧陆地/资源避桥已纳入；不冒ABI/Main/图形/全部地图完成。backend立即精确消费完整链生成匹配库，保已在验5de早图组合独立冻结不覆盖，可新输出建390；35旧corpus eb75已实核全部文件，独立测试获直接390 Native矩阵权不等首图。船坞base仍后继欠项，不阻当前早图；额外2份all25交互资格档不混35迁移计数。

**首图明确欠项：船坞实体尚未完成（不阻新档早图）：** 当前5de Geometry13个building base缺boatyard，仅landmark144,214；client6cacea1正确按权威base存在才绘建筑，所以预览不会有船坞实体。client负责交实际Art缩放footprint/锚点与门前净空，planner后继同源Geometry补作业棚base，保Qiang站点、前街、shop邻接及道路可达无重叠。不得为补此项覆盖正在检验的36inputs/freshABI或等待全修再出图；QA如实列欠项，并观察当前Ocean mask、fruit_trees与堤外桥水实际画面。

**最新早期地图预览放行（覆盖必须等最终迁移freeze才可造任何库的限制）：** 总调度明确接受额外预览构建成本。backend唯一以固定Core5de7166e716f3a4d4a3d9ce0a1b3cfdcb56d27a0+固定Bridge/client/Art造preview-only freshABI，窄加godot-rebuild/CMakeLists Geometry/LayoutMigration编译单元，过newgame/几何DTO/桥水路径与parse前检后直接交QA300秒真实Main早图窗。严格仅新档，不加载任何旧档、不正式包/安装、不称迁移最终通过，manifest明确旧船态/资源避桥helper尚待后继；Core2已报77/0待固定提交，planner独立继续精确消费与影响复验。最终Core若及时到可用明确最终头节省构建，否则不让旧档边界阻首画面。当前纸条无窗口，地图ready优先；正常三尺寸与camera-only640总览分开标识，真实码头路线，程序输入非真人。完整源/库/profile固定隔离，不混纸条c178。

**纸条actual窗口发现地点误标，发布暂阻断但地图继续：** QA natural writer701/0与独立reader281/0均exit0，原图skull-discovery三尺寸scene_key=skull却左上显示潮窟；架构实看1280原图并定位SampleUI约767硬编码，横幅深穴形成实际误导。唯一UI owner在原secret-notes-ui-v1树仅修矿洞HUD按权威scene_key区分mine潮窟/skull深穴，保层数/生命等，补窄切场景测试后固定提交。QA继续审原图但暂不跑旧候选fixture；不覆盖旧12.5证据。release收到固定后继再按架构交接构建新候选，旧ABI复用，受影响包验证与三尺寸需重验；既有自然交易/存读链证据保留，不重经济长链。地图Core/backend/client独立推进，首真实地图窗优先不受此UI修复阻塞。 同组另见Town真实caught钓点附近无可辨水体（反馈遮右侧，未断言完整矿洞无水）；client在原纸条树核权威fishsite与_draw_mine，确认后仅WorldView补与真实交互一致的视觉提示，禁止改钓点/碰撞/规则或混入地图树改动。后继须无面板场景及三尺寸核验，当前不盲重窗。

**纸条12.5包核收并授QA当前独占窗口：** 架构实核handoff9bec9298全部167 raw refs、QA frozen-dependencies b353b6a3全部16依赖（后继仅正常Main等待06:10及最多8杆，已读代码核收）与index4aae3dd0一致，971断言/169资源通过；完整配置仅隔离profile差，Main.scn仅已解码根node id四字节差，163其他资源同。review根cache/secret-notes-architect-review-20261112/candidate-12-5-architect-acceptance.json。QA现在先actualPCK cc0aa自然组（春871eff私副本五笔购买→Skull首次发现→save→独立OS回Town caught，writer600/reader420秒），首错停并保原证据，逐图检查。组结束释放窗口；地图真实组合若ready优先其300秒早期图窗，否则可继续fixture组locked600/all600/museum420秒，分组前重查独占。沿用移动4万步/waypoint400/HP30停/体力20/最多8杆每杆4000限制；正式12.4及真实槽音频、原档和候选保持。程序输入非OS/真人，受控发现与合成展示非自然链，尚不许可正式安装。main保持候选冻结；地图生产并行不共用此库。

**Geometry首阶段已固定并分发：** Core8a97f7e3c0be04f492e1bff0665512974912c969 parent3f，仅Geometry.hpp/.cpp、Legacy/Coastal inc、test_geometry/CMake六文件；架构实核六Git与磁盘逐byte同、原log GEOMETRY_TESTS466/0，review在根cache/coastal-layout-architect-review-20261112/geometry-stage1-review.json。46地标/13建筑base/8路/3水/2桥/5NPCanchor/7fishsites，作者高低潮BFS检查各陆域地标/48田/三鱼脚/码头、桥外水拒/扫屋拒/旧台风184规则。湖cast最终280,328、polygon x268..288、standing292,328；dock104,84/104,64。backend/client/Core2/test已获精确消费，不取作者未提交World.hpp。此为几何Native阶段，非World/迁移/完整ABI/实际渲染；旧S11 fixture仍用固定旧3f/c733不混头。

**当前执行范围与阶段交付补充：** 用户完整持续授权有效，纸条与地图都在当前协作继续，不受历史Goal卡暂停文案影响，不要求另开聊天/重新选目标、不创建替代Goal。client当前5e6e1e2为geometry驱动海/路/水/桥原型，语法/5合成检查不是实际Core组合验证。Core优先固定Geometry.hpp/.cpp真实数据与纯函数+窄Native检查供三方稳定消费，不等全部S12迁移才交；再接World/Content/S12，Core2并行迁移helper。船保既有产品语义，不扩完整船系统；几何阶段不冒完整游戏ABI，不用dummy迁移/弱化旧档断言凑运行。

**立即实施授权，覆盖下方所有仅方案/生产冻结限制（纸条树仍冻结）：** PM已批准地图真实重排及S12+layout_id，旧程序无需读新档；新程序继续读S11及原受支持旧版，迁移前保原文件、失败不写回且不改变当前World、同版重复读取不二次迁移、未知future/layout拒绝。现在按640×360实施，不扩新玩法；旧v3多数门y234、hall/movie占地重叠及生产路线增距不获定稿。client按真实素材world footprint完成一版错层+短生产环，直接给Core/backend机器几何落位并确认可达/无占地冲突，不再多层方案审批；可立即进行不依赖最终坐标的生产接线。

**早期QA脚本准备已审（未运行）：** 外盘QA early_source_preview.gd SHA9abc01d7553dfefe25000813e3168683ed7c25fd5081700ce3cd2a8f42d867e8为真实Main/同一新档、正常三尺寸与仅camera overview/程序Main路径到码头原型。运行前须最终DTO适配、真实new-game入口、外置独立source project custom_user_dir+OS.get_user_data_dir断言（override slot/audio非完整profile隔离）、有效配置diff/源库/hash及frame_helper固定、import/tmp隔离。capture暂停模拟仅图像可比，非动态时间测试；程序事件不冒OS/真人，屏外坐标不冒可点击。当前无新固定组合与前检，故仍未授立即开窗；满足上条条件自动一次短窗。

**首个真实组合早期game-render窗口条件授权：** Core几何/newgame与匹配Bridge freshABI、client完整地图消费、Art固定组合及必要headless新档/几何/解析检查完成、输入身份记录且实核main无图形占用后，QA自动获一次唯一300秒source游戏渲染短窗，不等正式App/完整迁移矩阵/再次用户确认。用实际Main同一真实新档，禁合成DTO或改World/资源/潮位；正常玩法视角局部图+仅调观察camera的640×360总览（明确overview非可达证明），先完整场地/堤外/码头脚点，预算允许三尺寸。记源/lib/engine/profile/帧状态，隔离save/audio、原图逐审、首错或预算停并释放。实际路测与旧档迁移随后同组合分层完成，不冒本次截图已验；未有固定新组合前仍不能用旧Core跑假新布局。

**Load报告接口草案供直接对接：** LayoutLoadCode含Loaded/Migrated/InvalidSave/UnsupportedVersion/UnknownLayout/PlacementConflict/NoSafeActorPosition，LayoutLoadReport含sourceVersion/sourceLayout/destinationLayout/movedEntities/actorRepositioned；World.Load(path,report*=nullptr)保旧调用，S12独占layout_id <int>行。planner定义报告与唯一候选提交，Core2独立迁移helper直接对齐报告，避免文本解析/两份迁移源码；该草案尚未冻结或产生新ABI。

**已确认直接实现的Core几何/存档API：** Geometry.hpp只读WorldGeometry(LayoutId)，Legacy=1/Coastal=2，Landmark/CoastProfile/WaterBody/WalkSurface/ScenePort/FishSite/NpcAnchor/FarmCell及SurfaceWalkable/CanTraverse；World持实例layoutId，禁global可变layout。新档默认2；原受支持旧1..11按Legacy Init/解码后候选迁移；S12显式layout_id且未知future/layout拒。持World/旧解码路径必须显式实例layout，默认当前仅新游戏/无World只读，避免先错初始化。现World.Load本地loaded调用非原子的LoadInPlace，成功才move提交；迁移也在候选中完成。Bridge失败可能已关闭menu/journal epoch，因此保证World/原文件不变，不冒全UI字段回滚，不扩大生命周期改动。overworldPos始终Overworld域迁移，室内player按各自域独立。planner立即给具体签名供backend/client直接消费，compact-v4实footprint核后坐标入单一Core源。

**coop修正当前源码已刷新：** 架构实读Core2 LayoutMigration.cpp216–221已使用actor(coopPos,w.scene,...)并注明第二演员，planner关于仍按外域的早先快照不再作当前未修结论；最终等待提交与室内/Mine/Overworld独立域反例。World.hpp401 friend四参helper已真实落盘，Core2可绑定头hash临时验证，尚非冻结ABI。

**迁移域纠错（覆盖此前错误口述，已通知Core2/test/backend/client）：** coopPos是双人co-op第二演员位置，绝非鸡舍；与coopOn/coopFacing/coopMoving成组，必须与player按当前scene同域迁移。启用coopOn时第二演员需当前scene合法安全落点，不映射CoopRect、不始终按外域平移，也不把旧档无条件重置为新出生点。Legacy Init168,236保原默认，Coastal新档默认playerSpawn+8x。scene.overworldPos才始终Overworld。此前将coopPos认作鸡舍的口述已由World.hpp/Game.cpp实读否定，不再作为实现/测试依据。NPC可跨场景或隐藏哨兵，按适配布局日程/scene处理保其余状态；mineai等矿洞域保持。四参迁移接口不变。

**迁移helper最终锁定：** `bool MigrateWorldLayout(World& candidate, LayoutId from, LayoutId to, LayoutLoadReport* report = nullptr)`。Core2唯一声明/实现，planner在Geometry.hpp唯一定义报告并唯一Load调用；Load传已解码实例layout及Coastal目标，helper校验from与实例一致及合法方向，同Coastal幂等，成功更新实例layout。sourceVersion由Load先填，helper仅更新code/sourceLayout/destinationLayout/movedEntities/actorRepositioned、不清整个report。覆盖此前二参/from-to-error草案，接口固定，后续变更须有具体编译/实现原因，双方不自行切换。候选失败可局部改变但由caller丢弃，不操作live/原档。潮滩资源不按playerCanWalk搬岸，保taken/flipped；机器树箱确定性避重/无位拒，farm48保index，NPC适配布局UpdateNpcs且保其余状态，overworldPos外域/室内player分域。

**Core2迁移拆分立即生效（覆盖Core独占迁移helper范围）：** 架构先核planner当前仅Geometry.hpp新增、World无迁移diff；已建干净稀疏`coastal-layout-migration-v1-20261112`供原Core2 01a1b6a1独占src/LayoutMigration.hpp/.cpp与必要tests/test_layout_migration.cpp。planner继续唯一Geometry/Content/World/WorldPlay及S12读写/InitForLayout/候选调用/CMake，不再重复内联逐实体迁移；如已有未落盘实现直接给Core2复用。双方立即对齐MigrateWorldLayout(candidate,from,to,error)最小接口（可按实际头调整），helper只处理已解码候选，不操作live/原文件；失败丢候选，caller保证原子。处理farm index、全部持久实体/状态与player各域/overworldPos，明确layout判别与幂等、碰撞安全不丢物；独立test大矩阵不重复分配。所有者互不写热文件，源码实现立即进行。

**Art护坡/桥面后继已核供消费：** 0bcdef07c3c78d0c52e138349707b7c2746384ba parent41a6589，仅Art与自测，handoff dc329df54bd5a5254d729b33205caab71ad54953f2f84e44b6114dedbbaa5c67；架构核两Git/磁盘hash及clean，client获精确消费。draw_coastal_dike按真实beach/dike/village band画护坡无硬开口，draw_coastal_walk_surface只在真实Core polygon裁剪板纹（凹形支持）；画序堤后桥须实际核。作者32/0仅纹理/数学，非实际图形/路径。

**Art首个实施提交已交client：** 41a65896797db7942660df61499fda10c5320379 parent3f，只有Art.gd与test_coastal_art.gd，handoff168e711313a7cb3aaf4459a043b1125483cddd203bd6b7ada445b50a7afe64f1；新增hall/movie精确图块和权威samples水/滩纯绘制helper，作者资源/插值/排除/确定性27/0，未验绘图命令或实际场景。client获精确消费，须正确画序与资源/门/桥/角色padding排除，movie门槛约66而底部盆栽67不当脚点，实际渲染仍待新几何。

**原生持World调用窄锁已补Core：** planner在coastal-layout-core树获src/Path.cpp、src/Auto.cpp、src/Game.cpp、src/Render.cpp必要适配，持World坐标调用传实例layout，路径/移动线段使用统一CanTraverse，防切屋/桥外水；不改其余控制/Auto玩法/渲染风格/输入/概率、不动Godot Main/View/Art。可语法与必要Native路径回归，未授原生图形。当前World/Content/S12接线作者4cpp语法过，跨树-I双头pragma红保留；未声称完整迁移运行。Core2先交真实可链接helper阶段精确commit，标测试待匹配World的边界，planner不复制WIP或dummy冒冻结。

**本轮单写范围（四树均base3f241751）：**
- 原planner/Core在`coastal-layout-core-v1-20261112`唯一负责Core权威几何模块与必要Content/World/WorldPlay/Save及头文件、S12/layout迁移/场景与实体地标/桥水/门点、Native测试和CMake注册。Types仅必要布局元数据窄增，不改游戏枚举范围/内容冻结；允许隔离Native headless编译测试，其他人不写这些文件。
- 原world/backend在新`coastal-layout-backend-v1-20261112`唯一负责Bridge .cpp/.hpp地图投影、Path/Query/建筑碰撞同源、纸条NPC语义地标、load事务/备份接入与后端自有测试/runner；不代改Core/Main。与Core/client直接收敛最小DTO合同，现有字段兼容，几何数据只读来自Core。允许源码实现/静态检查，Core固定后唯一构建新地图ABI及定向headless；旧c178不得用于验证新结构。
- 原client在`coastal-layout-client-v1-20261112`唯一负责WorldView/Main地图消费、相机/道路水体/桥堤/建筑落位与自有测试/runner。真实footprint一版落位交Core后直接实现；禁止另维护独立权威坐标或只挪图掩碰撞。无ABI依赖的静态/纯脚本headless可跑，联合运行须匹配新ABI。
- 原Art在`coastal-layout-art-v1-20261112`仅Art.gd纯绘制helper与必要自有新素材/素材规格/独立测试，不能改WorldView/Main/几何/Core。按已定V2与client真实footprint供应，不再批量造方案。可隔离素材/纯helper headless；新素材按确切缺口最小制作，不覆盖他人现有图集。

**独立地图测试现在并行开工：** 原独立test owner在新`coastal-layout-tests-v1-20261112`/codex同名，base3f241751，节省空间采用src/tests/bridge/tests/tools稀疏检出。独占tests/independent/coastal_layout/**及自有cache/runner，不改生产/Core注册。准备支持旧档丰富实体→S12→独立OS二次load全部实体/非坐标字段保持与幂等、非法future/layout/故意冲突失败World/原槽字节不变、farm48格/index与tree/machine/chest/resource/NPC及室内player/overworldPos分域；桥高低潮/台风原限制/boat陆海配对、三鱼点actor与cast水体、#3东/#11主街/四NPC语义。可只读复制398933/871eff为有来源输入，原件不改；受控丰富档与自然取得证据明确区分。现在写测试/静态，运行旧匹配baseline的fixture准备可在外置独立build内做；新Core/ABI固定后再运行新端，不拿旧c178冒新图。QA另备实际画面/路测，不重复独立迁移矩阵，无图形权限。

所有人先核本树状态、保他人更改，只写授权文件，不改根agent。源码/Native/无图形检查按树隔离可并行；当前系统盘紧张，大型build/temp只可使用独立新任务目录且不清理既有资料，先核余量。实际窗口排在纸条headless之后，由架构统一；本次未授图形/包/正式覆盖。及时交最小接口/固定提交/测试原证据，依赖已满足直接继续，不因等待另一份计划停工。

用户最新明确要求“堤坝的外侧画面优化一下，然后整个场地的布局再重新设计一下”，PM已转架构。本项进入独立方案阶段，纸条冻结链与必要验收保留，不在纸条树覆盖地图。架构现场核release仍cc8 tracked clean；main已另询当前snapshot/export进程，未收到前不得称12.5候选已构建。

三新树共同从完整已核client3f2417512d474f3921d1b7ffedcf2440478982d8建立，位于MidOfChaos-worktrees，branch均codex/同名：`coastal-layout-art-v1-20261112`由原Art owner负责外海/堤身/堤脚/滩涂视觉方案、原资产可用性及现状/改版草图；`coastal-layout-client-v1-20261112`由原client负责当前WorldView布局读图、功能分区/视线/玩家动线/场景入口与整体布局建议；`coastal-layout-core-v1-20261112`由planner负责只读地图几何/碰撞/Query/Path/NPC日程/资源/场景门/旧档坐标依赖审计与统一几何迁移建议。每人仅写各自cache方案/图/清单，不改生产/agent，不运行Godot/import/ABI/包/图形；已有素材可只读分析。三方先交可合并的现状及最小完整布局方案供PM产品审，不能仅换色称重新设计。坐标可以按用户目标重设，需同一权威几何、可达性与旧档迁移一起裁定，不用旧坐标限制合理新布局。生产文件所有权与解冻待方案确定后另授；正式12.4、纸条client3f/181及QA自然档保护，音频试听独立。

**纸条12项实际PCK作者已全绿，最终差分核收进行中：** 同e34e/cc0a输入，12stage全部exit0/verified/零diagnostics，971计数断言另169inventory；font75字段534/0（397字符）、Art12/UI138/反馈48/lifecycle16/museum27/Main22/controlled33/Skull22/museumMain16/resource103，零._、隔离profile实读。与正式12.4资源均169无增删，仅4gdc+project.binary+Main.scn六hash变化；旧contract只有11配置key而新21，main正读完整有效配置/scene字段，缺键不冒真实新增。QA已通知绑定脚本/parse准备，最终raw_refs核收前无图形/安装，不重复绿矩阵/自然长链。

**纸条12.5候选实际产出已核，12项包检进行中：** 本机APFS attempt4-local44.49秒exit0，wrapper56038/packager56046；candidate位于根cache/secret-notes-delivery-prep-20261112/build-secret-notes-20261112.5-attempt4-local/candidate。架构实算identity e34e5371620322df9989a2bfbd7499dc3ce6ac27ece5e119e9943fa84bed927c/PCK cc0aa78df3043d7f11559aa4c7c921fdedb5d73097a2f0a4026f94fee685897b/ZIP b0c19679a5108961ed12199313905cc070f75b4713807e6e35a023449877c1c5，实读package/signature exit0无诊断与native-content-identity完整非签名前缀三字段归一同3f83845d。source3f/404、raw c178→signed00201e，独立candidate profile/bundle；原件hash不同明确记载。main实际PCK12前检已开始尚未完整交回；QA可绑定准备，不开图形/不正式覆盖，实际窗口待包检完再排。

**本机空间最新架构df约20GiB，覆盖强制外盘约束：** PM稍早约17GiB，架构随后df为20GiB，均为动态快照，未自行清理。Core/Core2/backend/test/QA下一编译运行可在各自全新本机APFS build/tmp/module-cache目录，启动前核峰值余量，不共用main候选，不为换盘中断重跑已在进行任务/搬删证据。无需等待映像挂载或继续受ExFAT I/O阻塞；原ABI/图形条件不变。main本地attempt4先小签名smoke再一次完整同源900秒候选，保全部旧红与原image不挂载。

**APFS映像挂载预检失败，本机APFS attempt4-local已授：** 新8GiB sparseimage创建成功15.7MB，但首次hdiutil attach权限拒绝、无已挂载image/虚拟device，未开始第四完整导包/签名smoke，不sudo/不二次attach，原image与receipt保留。main新现场系统盘约6.6GiB可用（未归因任何清理者），架构授重核APFS/峰值加安全余量后只一次全新本机cache build-secret-notes-20261112.5-attempt4-local，所有tmp/import/cache/output在任务目录，冻结404/ABI/修packer/900秒/真实活动/签名/actualPCK12/零metadata/正式保护继续。不覆盖旧目录、不删失败现场、不再挂载；空间不足停，无图形/正式覆盖。

**APFS基础设施单写补充：** main唯一创建/挂载新image并先签名smoke。可靠后交volume/device/image/余量供地图freshABI与QA各自新目录使用，不共享候选子目录、不自mount同image/不自动扩容、不挤占当前导包空间；未交卷前各owner原外盘准备保持，不重做已有检查。

**纸条attempt3签名失败，APFS映像条件attempt4已授：** attempt3 459.45秒exit1非timeout，log f6d481ad11e78116afd3a93d9b6d6351ac3c394bd8f81edd130ab253679e2d01。import/export与stage声明资源零AppleDouble审计过，但ExFAT在App执行签名产生Contents/MacOS/._Godot致codesign拒；无有效App/ZIP/identity，12实际包前检未执行，404源与正式保护不变。原TemporaryDirectory异常自动清理，三红log/process/result/source audit保留，不冒temp完整。架构授WIN10全新任务目录中唯一最大8GiB动态APFS sparseimage文件，仅初始化新image（禁止擦既有物理卷/覆盖image），nobrowse唯一挂载点并核实际APFS/虚拟device归属，先小文件/xattr/嵌套执行签名预检无._。满足后一次attempt4，同游戏源/ABI/修packer，所有temp/import/App组装签名/output/ZIP在APFS内，900秒包及真实活动门槛，资源零._/签名/12前检不降；App留APFS供验，ZIP单文件复制可逐byte核。挂载或预检失败即停，保三红/正式App/PCK/ZIP/launcher/槽/audio，不卸其他卷/不图形/不正式覆盖。

**纸条attempt3已实启动：** main核attempt2共369个._为AppleDouble magic0x00051607且paired存在，任务packer35be8dcec451f95969431091a3c258db601895831b76802ff20f31c8bb1bdfb6采用copyfile/只识别本次stage元数据/preset根与嵌套排除，11 profile+3真实目录/识别/实际Godot过滤测试绿；首次probe误用source path导致fallback误红已保。404游戏输入不变，仅新工具绑定；独立WIN10 attempt3 wrapper OS50477/900秒及进度监测已开始，无图形/正式覆盖，实际产物与前检待交。

**磁盘/打包约束最新补充：** Data仅约224MiB，四地图owner源码实现继续，大型Native/import与TMPDIR/clang模块cache等全部放各自全新 /Volumes/WIN10/MidOfChaos-Codex-Builds/coastal-layout-<role>-v1-20261112，先核可写/余量，不复用候选目录/不清旧资料/不隐式回系统盘。PM实核AppleDouble由ExFAT copy2/xattr及*.txt include进入资源；main任务专用packager可最小使用copyfile+必要权限、preset任意层._*排除，定向真实目录/过滤语义测试后固定新工具身份。attempt3包预算更新900秒，30秒进度/60秒沟通，有真实savepack推进不当死锁；actualPCK零metadata、签名/原资源/正式保护不降。

**12.5 attempt2超时与metadata红；最小打包修及条件attempt3：** WIN10单次180秒超时，wrapper46480/packager46485/import46689已结束，原log SHA5fe94976e29282baab43fde631f88a4ae0dbc63828df6f2480e1514f76c6c0ab保存，savepack98%不等完成，日志含res assets下._AppleDouble；无可用App/PCK/identity，12个actualPCK前检尚未执行，404/正式7项保护不变。main获任务专用packaging副本/runner最小修：先定位复制来源及AppleDouble类型，只处理新stage生成metadata、不删任意._用户文件/旧失败树；冻404游戏源/库不动，记录脚本diff/hash和有效export配置。导出前资源集无意外metadata、导出后actualPCK无额外._且声明资源/脚本/font/native身份保持、签名验证不降低后可一次新attempt3。包阶段600秒/总900秒，每30秒阶段进度、连续120秒无CPU/I/O/文件推进即停，空间不足不清资料。前两红/所有现场保留，无图形/正式覆盖。

**12.5首次导出空间失败，外置独立attempt2已授：** main wrapper exit1，headless import/export-pack后复制Godot引擎遇Errno28，原package.log SHA b843bce7e1cd23813ef3b74484a532801506bb26ea0ddf96618d9c5c723d51a4/失败receipt保留，无可用App/PCK/identity，正式7项保护及3f/404输入未变。系统剩约517MiB、SU700未挂载；main只读核WIN10实际ExFAT可写约20.7GB，架构授一次 /Volumes/WIN10/MidOfChaos-Codex-Candidates/secret-notes-20261112-5-attempt2 全新目录TMPDIR+output重导，先复核卷/空闲/不存在，所有大临时文件走该目录。版本/profile/输入/ABI不变，不删除现有文件/清理cache/格式化或改启动盘内容，不降低ExFAT签名/资源/权限验证，首错停保现场；仍无图形/正式覆盖。

**纸条12.5实际构建已启动（产物尚待验）：** main已40个client disk/Git与fd136清单及11关键owner逐blob核同，release精确ff至3f2417512d474f3921d1b7ffedcf2440478982d8，未纳可选aeb源码（原独立502证据继续有效）；c178/c733由根immutable复制核同，404输入snapshot完成。根.cache/secret-notes-delivery-prep-20261112/build-secret-notes-20261112.5唯一无图形构建运行，工具session31081不是OS PID，实际PID/退出待日志。正式12.4四payload/ZIP/真实槽audio事前清单在release.cache/secret-notes-release-prep-20261112/protected-formal-before.json；仍需事后同核。下一须产物hash/有效隔离profile及actualPCK资源字体/定向前检完成，不把启动构建称交付或窗口通过。

**纸条候选构建恢复，输入冻结继续：** main已完成独立音乐短样并按PM交回Audio，不另造版本；架构现明确恢复既有12.5隔离源集成/headless import/候选PCK与前检权限，无须二次回执。冻结指3f241751/181+c178/c733/UI ddc/Art ced已核输入不变，不再阻止构建。地图三新树仍只cache方案/不运行，故无生产或窗口冲突；不混地图/新音乐，不重ABI/经济/跨季，无图形和正式覆盖，产出身份后再排QA。

**地图产品方向已裁定，统一主案：** 海侧采用海水/浅水/湿滩/潮沟/礁滩层次与明确下滩路径；村内西侧生活生产（家/出货/田/畜舍）、中部公共服务空间、东侧探索交通，主路加短环路，消除一横线设施堆叠及入口重叠。海/河/湖钓点须有对应可辨水体，海钓/船坞真正朝海且板桥真实可走；#3贝壳床保持东侧、#11船坞连接主街，NPC与纸条同一几何。优先640×360内有效重排，需扩域须审计论证，不靠放大留空。旧档农田index/机器/动物/船/玩家安全迁移纳主案，可提布局版本元数据兼容方案。client负责机器可读主案+旧新映射与隔离游戏渲染preview执行计划，美术按新西中东分区修正旧草图，planner补桥/潮位/水体及迁移判据。最终预览用隔离游戏渲染图；此刻仍先cache方案/脚本准备，生产与游戏运行待统一几何合同及实时排期放行。

**几何/版本审计新增实施门槛：** Core现CanWalk按水线拒on-foot，ActualFishSpot也需CanWalk，朝海板桥须权威RaisedWalkSurface同时供Path/钓点，不只画桥；桥面水线覆盖与台风危险独立，boat另判。Dock须land-anchor/water-spawn配对，现Act仅切inBoat。BoatDock/BoatyardRect阿强船坞/CarpenterRect木工棚三个语义实体分别保留，#11指真实船坞并接主街朝海。鱼点拆actor脚点/cast-anchor/water polygon，核岸/桥面与对应水体。planner实核旧parser ver>11拒、ver>=9未知key拒，故S11追加layout字段不具旧程序兼容性；明确S12+layout_id、旧几何合法解码后原子迁移是待审主案，需报告现Load部分失败/Bridge事务保护实情、未知版本拒绝、幂等/全部对象及恢复边界，尚未改schema。

**地图兼容架构约束（首批Core审计，实施未解冻）：** 当前Core/Bridge/View/Main地图尺寸、水平带、海岸/墙/路/相机硬值分散；View104..128台阶仅视觉，不代表Core限行口。Save11持久化玩家、农田、NPC、资源、机器、树和箱等XY；完整npcx9加载不重算NPC日程，现Bridge建筑内24半径安全恢复不构成整村迁移。整体重排方案必须显式layout身份和一次性幂等迁移，禁止凭坐标猜版本；planner评估现Save11可选布局记录与新Save版本兼容/旧程序行为，分类对象语义anchor变换/安全回退，保持物品/状态、避免水中/重叠及失败部分加载。先给方案不改schema。Core权威geometry同时供门/碰撞/Path/资源/NPC/View，纸条四NPC条件读取同一语义地标，相对地理叙事另交PM核；客户端新落位必须列迁移依赖。

**Art V2现为当前方案（V1仅历史）：** Art新树cache/coastal-layout-plan-20261112/visual-direction-v2.md SHA f1939216df5e887e001e10507b72405f1cd6f46b1f24e670518f66f99fb96ed6、layout-concept-v2.svg SHA6123a25c6ce988b8306240ee4457b8d0e49b1251a1e4c4685ef19168b7bdee23，架构实读核hash并转PM/client。统一西生产/中公共/东探索交通及真实海河湖/朝海板桥、#3东贝壳/#11主街船坞、动态水线；三口数量/水体具体位置/通道宽度不先定，最终服从机器几何合同。保PIXEL0.5与角色尺度，优先原640×360/资产复用。尚非游戏渲染或可达性验收，生产仍待合同解冻。

**Art方案首轮已读，非布局终稿：** visual-direction.md SHAfea6c4009ec44b0d60a8e785a1a4a870baced8fbe1e6564a9d455687ae72d695、layout-concept.svg SHA1ea3946440ec5555ba292d952b65fc564204431c021d16faa06b4ee94ec89349，路径在Art新树cache/coastal-layout-plan-20261112。海—潮滩—护坡堤体—主街—生活生产分层作为整合方向转PM；三下滩口仅提案。当前概念标签图不足以验整体重设计，client须交具体设施旧新落位与住宅日常/农畜出货/服务/下滩返程/矿洞交通路线比较；planner统一几何/碰撞/旧档审计仍待。生产继续冻结。

### 2026-11-12 下一片：完整25纸条阅读、真实动作观察与第25张自然路径

**当前最高工作阶段。** 书页PR18已完成、正式12.4保护；完整25内容冻结03593021、准确handoff文件名为 `secret-notes-final-handoff.md`（SHA7d6cc977），位于world旧lost-books-backend树cache/secret-notes-planning-20261112。架构实读全文handoff并独立核25索引0..24/75UTF8字段hash。不能按实现方便改审定文字，不缩为3条样板；A方向可重读、发现后真实成功动作触发无物资可重复观察，无持久解答位/新奖励/概率或save迁移，notes9保持。

**新树与当前分工（架构已从cc8创建，各branch为codex/加目录名；下方后继锁覆盖历史只读阶段）：**
- planner/Core：`secret-notes-core-v1-20261112`。纯内容147ae3a已冻结，25/75实际Native字串对03593021精确；Debug/Release519/0、旧书279/0。当前唯一World.hpp/World.cpp/WorldPlay.cpp相关瞬时成功事实与真实发现提示后继、自有Native测试/CMake；Types.hpp冻结。
- world/backend：`secret-notes-backend-v1-20261112`。唯一Bridge .cpp/.hpp本片阅读投影、动作观察/发现、显式阅读查看鉴权、潮贸事务及Joja/Desert/Skull支持、自有测试/注册；后续唯一freshABI owner，未授运行前不得用旧库验证新端。
- UI：`secret-notes-ui-v1-20261112`。阅读+明确玩家意图ca99ab4已冻，纯UI138/0、旧书60/0；当前唯一SampleUI反馈全文/潮贸面板后继与自有测试，允许隔离UI headless。
- client：`secret-notes-client-v1-20261112`。唯一Main/WorldView本片事件接线、场景门/显示/退出及自有测试/注册；给完整自然赚钱→Bus→#25路线依赖，Art先交规格不越写。四owner不得改根agent或其他所有者文件，不撤他人改动。

**全25阅读投影v1已定，UI阅读部分解冻：** journal_data.pages保现有故事/矿洞/收藏书页顺序及全部字段，再追加25条 `kind=secret_note,note_id=0..24,content_key=secret_note:<id>,unlocked,title,body`；已发现使用审定访问器，未发现仅中性编号/原机制获取提示，不投影或构造真实标题正文/观察隐藏控件。增加独立 `notes_unlocked/notes_total=25`，原unlocked/total和collection_*语义保持，query纯只读。普通阅读不产生观察、奖励或状态变更；观察文字只在后续经鉴权真实动作结果返回，不放常规notes DTO泄题。UI owner现在可在自有新树实现这部分全25展示/独立计数/稳定key与末项及自己的纯UI测试，保现书页/旧页锁定语义；允许纯UI headless，仍无Main/ABI/图形/包。显式journal14/museum用户意图及观察容器协议待Bridge/Core事实提案后统一，不先自造命令。

**阅读v1写锁与显式意图命令补充：** backend现可只写Bridge journal_data的上述25投影及自有测试准备，未获ABI/运行权限，其他观察动作仍待事实合同。UI可同时接两条明确玩家意图命令：`journal_read_explicit {content_key}`，仅鼠标显式点页/键盘真正改变选中/对当前页确认重读；`museum_inspect_explicit {item_id}`，仅显式点项/真正导航变项/确认重看。开面板/渲染/refresh/恢复/initial_key/页签切换/边界夹取/滚动不发；当前项显式点击或确认允许再发，每个物理意图只发一次。现普通journal_read定位打开协议保持，不混用。UI不自行认定观察成功；Main将解析当前panel/context并由Bridge权威验证，再以独立观察结果显示。普通museum_select查询/预览路径保留、不得双触发捐赠；新显式路径需仍更新预览，Main具体handler在统一Bridge协议后接。可先测试信号精确计数/无自动事件，不跑生产Main。

**25动作/发现协议v1与生产锁现在生效：**
- Core/planner新增World.hpp临时 `ActionCommitKind/ActionCommitFact`，给 `World::Act` 第三可选out-param、ActFarmTile必要透传；ActPlayKind经事实审计无本片必要commit点，保持原签名。入口清None，只在原成功提交点写事实；包含kind和必要target/NPC/item/原scene位置等标量，不加World持久/last-event字段，不复制World，不改返回文字/成本/产物/RNG/调用次数。已有TryCook/TryCraft bool、OpenGeode typed、电梯bool、FishingResult沿原权威返回，不为纸条重走动作。Core获World.hpp/World.cpp/WorldPlay.cpp相关成功点与自有测试窄写，Types.hpp仍不动；在TryDiscoverNote现成功路径改为正确审定页名+中性重读提示，保去重/notes9/次数，旧Hint不再在真实发现路径使用。先独立冻结内容commit再事件后继，全部完成才交一次freshABI。
- Core精确接口已收：`ActionCommitKind {None,SatDown,RockReplaced,ShellBedGathered,BubbleDug,SandDug,DriftPicked,NpcTalked,TelevisionViewed,CropPlanted,CropWatered,CropHarvested,CatPetted,MineRockBroken,MineDescended}`；`ActionCommitFact {kind,targetKind,targetIndex,originScene,originMineKind,actor,target,npc,item,cropBefore,cropAfter,floorBefore,floorAfter}`，具体类型由冻结World.hpp权威。NPC target为动作前真实n.pos；嵌套Farm失败不得因补target字段变成功。发现文案为“发现纸条：<审定title>。可在手账重读。”只成功0→1调用一次Discover。
- backend拥有Bridge本片所有生产：同次动作响应附加 `note_observations:Array[{note_id,content_key,title,text}]` 与 `new_notes:Array[{note_id,content_key,title}]`，默认空且不覆盖任何旧字段/原消息/失败/对话/awards/new_books。观察取动作前已发现资格与Core成功事实，按note_id排序；不解析中文/泛化ok、失败无观察，Town caught只取真实非replayed终态且step与confirm均承接。new_notes仅真实玩家动作前后25位0→1全部差分，绝不在query/open/load/new_game/自动恢复补造。每次观察无物资/持久位，文案只取冻结访问器。
- 显式BridgeAPI定为 `journal_begin()`→{ok,code,epoch}、`journal_end(epoch)`、`journal_read_explicit(content_key,epoch,event_seq)`；begin仅建本进程短期上下文，不触世界；journal_data仍纯只读。epoch正单调，new/load/close_interaction/场景离开失效；end只关匹配epoch。read需当前session/context、合法页与权威解锁；只有journal:14且动作前note7发现才观察。`museum_inspect_explicit(item_id,revision,event_seq)`复用当前已开柜/选择/fingerprint/revision鉴权，世界实际donated且note22发现才观察；不捐赠、不造奖励。每context接受正单调seq一次，重复/过期返回ok=false/code=replayed或wrong_context且空数组；合法显式选择但未满足观察条件ok=true/code=no_observation，条件满足code=observed。UI数据/布尔值不当权威，token仅进程内来源/重放保护、不冒真人认证。
- client/Main现获上述UI命令路由与同次观察/发现数组承接、自有测试/正式入口窄写。所有journal打开路径明确begin，关闭/切modal/new/load/退出/失焦处理使context失效，重新操作需新epoch；museum显式先取合法预览更新，再带返回revision唯一seq调用inspect，保捐赠结果文字，不因普通preview刷新发观察。UI产生用户意图一次，Main按每意图新seq，不以当前选中或每帧轮询补事件。跨帧陈旧响应/guard丢弃。动作消息先按旧流程处理，独立追加观察/发现，不覆盖失败/原结果或抢模态。
- UI新增 `show_note_feedback(new_notes, note_observations)`：独立可见入口及可滚全文，不自动开模态/改焦点/关闭当前面板，不用裁剪短toast承担唯一正文；在当前面板并列/可展开完整查看，关闭观察回到原上下文，保原结果。空数组不生成新观察，历史若保留须明确“近期记录”不能冒当前失败结果；无永久完成计数/存档。具体布局由UI在此约束下最小实现并测试，完整25阅读和明确输入继续并行。
- NPC观察按实际成功Talk事实/真实可见/同Overworld及动作前位置条件校验：Chen forecast.chenFishes且距原堤站点(128,204)<=24；Lin tide.flatsWalkable且距原滩点(300,130)<=32；Qiang距船坞站点(340,228)<=24；Zhen距餐厅站点(248,220)或(248,236)<=24。这些采用已有日程地标附近，实际位置仍必须符合，不以NPC身份/关系增量或台词代替；节日/室内/婚姻改位不符合则空观察。Core只给事实，Bridge负责这些纸条资格。

**#25完整自然依赖当前决策：** 优先接原公开Joja顺序路径到HasBus（会员5000及8000/12000/10000/15000四设施，总50000），不能直调repair3跳前三项；保原六bundle替代路径与原互斥/经济规则，不删除另一选择。client主写Main/WorldView接Joja/Desert/Skull真实入口、场景、query可见、退出与存读；backend主写Bridge supported_scene/scene_key/interact/必要快照及合法公开事务，Core规则不改。Hall六包是否另接应据最小完整路径与保持原选择评估，未接部分如实列缺口，不因旧Core有规则冒Godot可达。HasBus正常赚钱全链仍待有限路线实证，所有受控资金/HasBus/notes夹具均不得充自然取得；#25发现与回Town钓鱼观察分验。新场景美术/基座依赖先交规格，未经单写分配不私改Art/碰撞。现在仅源实现与自有非ABI测试准备，无Godot联合/新ABI/窗口/包许可；Core+Bridge冻结并核后再授唯一freshABI。

**潮贸交易合同v1已锁（覆盖待提案状态）：** UI展示 `joja_data {member,balance,membership:{price,available,reason},next_repair:{id,name,price,available,reason}|null,hall_donations_disabled_after_join,revision}`，价格/名称/资格均来自Core。Bridge在真实近距柜台interact先截获旧Act(JojaCounter)，建立短期柜台上下文并只返回面板数据；开门、柜台、joja_data查询绝不消费。UI显式购买按钮清楚标价并呈现入会公所互斥后果，发 `joja_join {revision}` / `joja_repair {id,revision}`，Main附唯一正event_seq调用 `joja_join(revision,event_seq)` / `joja_repair(id,revision,event_seq)`。Bridge必须现场重验场景/距离/上下文/余额、会员卡容量、revision与顺序下一设施，成功单次Core事务并刷新DTO及revision；不从客户端available/balance认权威。重复seq/旧revision/跨场景/关闭/失焦失效拒绝，取消/查询零扣费；保Core失败消息与背包/资金原子语义。UI固定 `open_joja(data)` / `update_joja(data,message="")`，关闭意图 `joja_close {}` 由Main调用现close_interaction清柜台context，不另造关闭事务；UI只读query不更新选择或自动发购买；旧全局Act行为保留给原生，但Godot所有柜台路由需截获防旁路自动扣费。设施顺序是本次Godot明确公开路径，不能凭可直调Core的能力绕过。

**潮贸兼容/报价补充：** 顺序严格复用原柜台 `jojaBought` 六位中首个未购id0..5，不以等价设施flag补位、不迁移/补造购买历史；已有HasBus旧档仍可直接旅行，无须再次购物。第4/5项按原规则继续可买（8000/6000），#25自然路径前四项50000不是裁掉后两项，全六加会员共64000。Core增加只读静态 `World::JojaMembershipPrice()` / `World::JojaRepairPrice(int)`（非法id返回0），现TryJoin/TryBuy也读取同源值，Bridge只消费该getter避免第二套价格规则；无价格/交易语义变化。设施名为对应既有设施中文名，已等价解锁但未在潮贸购买不冒未解锁；UI可说明“潮贸购置记录”而非重复许诺新功能。

**本片辅助单写任务：** QA在新 `secret-notes-qa-v1-20261112` / codex同名树仅自有测试/runner/cache准备25动作与自然获取及三尺寸实际包验证，不运行图形/ABI；独立测试在 `secret-notes-tests-v1-20261112` 树审事件合同与反例、自有测试准备，尚无运行新ABI权限。美术在 `secret-notes-art-v1-20261112` 树先只读核Joja/Desert/Skull既有素材与Core可行走基座、给client规格建议，自有cache可写，Art/素材生产待具体规格锁。主程序在 `secret-notes-release-v1-20261112` 仅集成准备/cache，保正式12.4与旧树，不先合未冻源或运行新包。各树由架构从cc8建立；不是独占整个仓库，保其他作者改动。

**美术生产窄锁已授：** Art owner在secret-notes-art-v1树仅改Art.gd三个入口/自有测试：`building("joja")`复用landmarks-v3精确region(2,0) native高64；`travel_bus()`复用(2,1)高56；`deep_cave_entry()`复用(0,1)高62；必须走piece现regions.inc裁片与既有色板/native规则，无新图集或未知building回退。允许自有隔离headless取图/尺寸/透明与锚点证据，不改WorldView/碰撞、不用新ABI或开图形。client在WorldView消费并保Core真实入口；室内柜台用furniture(5)、荒滩回程清楚标记、Skull无电梯。以上尺寸为初始适配值，纹理预览/实际三尺寸要实验，尚非已通过美术验收；Hall另列后续不删原规则。

**架构对53a88 UI的必要窄修已授：** 单独打开反馈必须计入is_modal_open阻断Main的Input.get_vector/路线，modal_kind保底层；否则滚动方向键会让人物继续走。新增clear_note_feedback供新档/成功load/会话终结清历史（失败load保留），close_note_feedback供失焦只收起；切底层modal/进度guard收起并避免恢复失效焦点。入会未来后果布尔不能被未入会UI误解成“公所目前已关闭”，当前关闭按member判断。UI后继专项+client实际physics/会话生命周期合验前，53a88不是最终联合候选。

**内容冻结元数据勘误（文字快照不改）：** 03593021的75标题/正文/观察UTF8字串继续原hash冻结；其中第7张action元数据和早期handoff混入普通拾取容量/产物描述，不作为业务判据。Core Bottle真实路径为原Drift taken false→true并生态收益，未新增背包物品，满包也可成功；观察据真实成功事实，不要求背包变化。QA现矩阵已纠正，后续作者可另附errata但不得重写原冻结文件/文字。

**反馈输入补充裁定：** 活跃fishing期间禁止展开反馈（F8与按钮一致），因Main捕鱼分支先于普通modal gate；记录保留到捕鱼结束。只在关闭时焦点仍属反馈且原焦点/底层上下文有效未变才恢复，用户已移焦不抢回。失焦、clear及底层换modal收起均不恢复焦点。UI处理展示限制，client验证真实Main输入/physics；不把纯UI门禁冒捕鱼暂停证据。

**Art已冻结供client消费：** cedb8510406b7b1740d01289009eba1a2e3ba945(parentcc8)仅Art三个入口+自测；author source12/0与独立无rawPNG纹理最小PCK12/0，非全游戏候选。架构实看contact.png，潮贸88×64/车61×56/洞61×62可辨，较farm-v4细暗，实际场景/三尺寸风格尚待验。纹理reference SHA95ecdaa5，完整manifest7932a683；client获精确cherry-pick，不改Art。x=.5仅初估，轮胎/台阶最低像素不是入口锚，须对真实门点/碰撞验证，不移动Core坐标凑图。

**UI生命周期后继已冻结：** c040e4f（前驱53a88e2）落实反馈阻行、焦点安全、close/clear公共方法、钓鱼禁展开及潮贸当前关闭语义；作者隔离生命周期16/0，原始log SHA7d65672f，SampleUI SHA cac9f7415335ead4f350af676bb8cf0c724de42ba897a0edd9307c6f417815a0。client获精确消费，真实Main物理/成功与失败load/new/OS失焦仍待联合验。Art补导出纹理opening rect/ground阈线/normalized anchor仅cache图像测量，冻结helper不改，最终对齐Core门点后实窗验。

**最新静态交接索引：** UI最终handoff SHA fabb42f0f54b55b2ce29e535b2ff2471b6abbce984cc00bbe2f7b23d84dc222b明确c040为最终并保旧报告。Art opening-measurement SHA434f60cad669f219dd89030d2cdd7ea83f3479490b30c2407efcdeac3a20f096及opening-annotated.png已由架构实看并转client：Joja(44,62)/(88,64)、bus(30.5,51)/(61,56)、cave(32,60)/(61,62)，手工约1–2px误差，图像建议不作碰撞真值。main release-prep仅cache已核文字/源字体397可见码点0缺字，未合源/造库/导入/导包；不替代实际PCK与布局证明。

**春季资格档已核收，纸条候选尚未构建：** QA handoff1ab0c4ed0b538039cbb97c83691d3b2f49e6c8cc5cc68ad1060bc89cbf1e29ee，writer40477/reader40478不同OS、均exit0，56真实床夜到day112春，money50293/未会员未购/无Bus/25未发现，原notes全0；架构核全部16raw引用、56日序安全/余额及完整重序列化逐byte相同，immutable根.cache/secret-notes-architect-review-20261112/spring-prepurchase-181/slot.txt SHA871eff49034b480d67c28f4559042ba026beb803d9dcfab011f6c54259463854。仅source Bridge资格，不冒actual包/窗口。main最新确认release仍cc8 clean，12.5未snapshot/import/export、无构建PID/候选App或PCK；地图新优先方案中保持纸条冻结，音乐仅自有cache试听。

**春季购置前资格档现在放行一次source headless：** QA prepared-identity120343c83fadbde3075490c98fd93762430cde756143c9ca9b909a3bb7fb7361，架构实读writer/reader/runner并核6引用hash，固定181/c178/c733；授权自有cache一次正常床睡writer600秒/≤60夜/160000步/waypoint400/HP30停/体力20与独立reader120秒、完整Save11重序列化byte一致。只从原398933私副本，核50293/未会员未购/无Bus/25未发现，原始与正式槽音频及源库脚本前后稳定、PID/退出/日志完整，首错停保红不盲重跑。source-Bridge资格不冒actualPCK/Main窗口。main最新人类请求优先隔离音频试听，候选12.5授权保留但暂未继续执行，不占Godot窗口；音频不混本片生产，集成所有权仍main。

**候选窗口自然资格档准备（尚未执行）：** QA唯一在自有cache准备原immutable收入398933私副本正常床睡至首次春的生成与核验脚本，上限60夜，初终资金50293/未会员未购六项/无Bus/25未发现，其他notes仅记录真实规则差分。不能倒改已购3cd8或直接改时间RNG/档；完整记录源/库/脚本/输入输出hash及PID/exit。当前仅静态/parse准备，不运行长链/图形。待候选身份与执行门槛裁定后生成合法春季购置前档，实际PCK窗口从五笔购买→本次发现25→新OS读回→返Towncaught验，图形不重复经济/56夜；source资格与actualPCK范围分层记录。

**最终client冻结核收，main候选阶段现已开始：** client3f2417512d474f3921d1b7ffedcf2440478982d8，final-handoff SHAfd136794608b9a16f4098dbd95910cb7033fcb903bbfec217085b9eeb140a935；架构核40文件Git+磁盘、15证据、2库、tracked clean及ls-remote精确相同，review d95e4a084bfa8af100fe48beb8bc0b11b2238b90235caa377635ee716c87f526。旧自然执行未记OS PID/完整正式保护集，明列缺口不补造。main开始已授权隔离集成与20261112.5候选，profile MidOfChaos-Godot-candidate-secret-notes-20261112-5，新输出根.cache/secret-notes-delivery-prep-20261112/build-secret-notes-20261112.5，候选独立bundle，运行前核正式12.4/真实槽音频保护hash。自然及clientfreeze不再阻塞；无图形/正式安装覆盖，待候选实际身份与资源验证再交QA排窗。

**Main自然完整后半已核收，集成条件放行：** client测试HEAD3f24175，seasonal原log f53cc94172e6c8dd5355cef146d3fed26dd1a693f27bc9d1d544921b7aede366，1381/0；架构实读脚本及全部56夜日序/钱293/安全值，day56秋正常床睡至112春、第一杆caught并逐字观察、正常另槽保存，原writer3cd8及139红/诊断保留。根main-natural-continuation-review.json记录逐hash和源HEAD；结合已核经济398933/独立OS/五笔607，正常规则headless自然全链成立，不冒窗口/PCK。main获在release隔离树按已备配方条件集成：先收client最终完整冻结manifest并核所有者逐blob并集与clean，再精确合源+独立aeb源码；复制唯一c178/c733，不重建ABI。完成源身份核后可独占无图形import/导出隔离候选及实际PCK资源字体/定向headless回归，保护正式12.4/真实槽，失败保原log只归属owner最小修。不得覆盖正式App/ZIP或开图形窗口；QA实际候选窗口待本阶段产物身份再排。

**自然起钓诊断已定位，规则保持并授权正常跨季：** client0a61902诊断b9e90baa89d0536448831109826b2e1e11b1d15ce67a34f68407845b9f72f925实证day56秋06:43、Town floor1/钓点index3距离0、HP/体力100、竹竿可用、无modal/guard；Main真实返回no_fish。架构实核Play鱼表：Town仅春/夏季鱼，秋冬无候选，是原资格规则，不改鱼表凑通过。client现获从原writer3cd8私副本一次自然续验：正常回家床睡/确认到首次春季（预计56夜，上限60）、记录每夜，正常回Town最多8杆每杆4000步，合法hold/confirm获真实caught及审定观察；跨季总600秒/160000移动物理步/waypoint400/HP30停/体力20底线，首非预期错停。不得直接改时钟季节RNG/档、不得重赚钱购买、不得重置钓鱼碰运气。生产未发现缺陷，可先交Main/WorldView最终freeze、测试后继另列；仍无图形/包/新ABI。

**Main自然后半最新实测与诊断续权：** client固定源/181匹配c178，writer607/0、exit0：真实五笔50000后现金293，经Desert到Skull首次note24、正常save，writer档SHA3cd8ed5c7d103f45a7124e52f692e1276ce783acb011d1e5c2f80867e29dbe5f。独立OS reader已核钱/库存/实体/notes/位置、返回村庄明确读25并入Town，但实际起钓未开始，139/1、exit1原log e512d1070505afd102ba53ffb72c88049d2e70740dadfb7cbcab8311923d01d8保留；尚不能称自然caught观察全链通过。现仅授权client从该writer私副本一次reader诊断，记录E前后实际Query/位置/工具资格/时刻/HP体力/模态与原动作返回，不强制目标或改档/RNG、不重赚钱购买、不盲续杆，首异常停，仍reader240秒/waypoint400/HP30停/体力20底线。根收入原档和writer hash须保持；无图形/导包/新ABI。待原因证实按所属作者最小修。独立测试备份aeb883df6f89abc2074083c07374a90b04cacd4f仅六源码已交main，不重502。

**自然收入checkpoint已核收，Main后半链已实际放行：** reader2 PID31528 exit0/1.015秒，实证seed原生int与JSON float同值但旧stringify字面异；新比较无数值容差、未删字段。现金50293/day56/库存/journal等读回且无推进另路径diagnostic-reserialized.txt与原slot完整Save11逐byte同3989334b；原红保留，正式保护/输入稳定。架构实核原日志eafd5436/summary/两档，immutable复制到根 `.cache/secret-notes-architect-review-20261112/earned-checkpoint-181/slot.txt`，provenance SHA7b75b18a6701499fabdd4aa5936edd985990619c5b22c75f7a81be037b33010c。client现获最终ddc UI/Main固定源+c178一次Main headless后半执行：复制真实档五笔明确50000（应余额293）→真门到Skull首发现note24/主动阅读→正常save/quit→独立OS新Main load核实体/钱库存/notes/位置→安全回程Town真实caught正确观察。现原脚本同实例save/load不得代替新OS；writer180/reader240秒、总4万移动物理步、waypoint400、HP<=30停/体力留20、Town最多8杆每杆4000步不换seed/重置档，首非预期错停保红。不重赚钱、不运行图形/包，Bridge经济/Main后半证据分层。

**独立全25后端已核收：** 181/c178/c733有限独立502/0、26实际public Bridge路由覆盖note0..24及全审定标题/观察，Town confirm27步/step45步与终态双重放、四NPC真实地点、旧满日记/全108无库存、epoch/seq/revision/query/失败load/new失效、Joja六项64000/旧非前缀/等价flag/旧Bus/失败原子。HANDOFF397e60c82c0c9d291ce9b2a7d6a60bfcd6c5cd76587db7031ef19f24b39344e8、verificationab60393b、postchecka29275e，架构核全部raw_refs及输入/私归档/test/host/fixture前后稳定；原492/19因producer空legacy向量Load重建默认点，修仅producer显式offmap及加载后Query核验，原产品断言/红原记录保留。非Main/自然/窗口/PCK，未重549/519。测试owner可精确备份自有源码不批量stage cache、不扩跑。

**UI结果保留最终后继已交：** ddc846b82669fc9e8787bae307e04b7554407374(parentc040)，SampleUI64e40e5a954f7845db567ab0b814f7979e093dbacae74c59e09afe53f6262d9f，空preview保原status及新书入口、关柜新context清、新书key去重；架构实读diff，UI专项27/0原log71b2fb3f、既有status布局27/0原log6aecebb6。最终handoff4bb21bdc，client已授权精确消费并补Main实际同步选择/预览/观察顺序，UI合成信号不冒实际窗口。

**自然50k writer已完成、reader仅测试比较器窄修中：** QA181/c178 PID30948 exit0，56正常床夜/3253动作/46279步/50.79秒，cash50293/未HasBus/出货清零，正常save `secret-notes-qa-v1/.cache/economy-50k-run-20261112/slot.txt` SHA3989334b51698ce360b9e6c05e6d9528589d1e7c85ca5e551e0505ab5abc6a3d。reader PID31081 load已ok但首seed stringify比较失败，未比较后续不能称读回通过。架构实读reader确认原生值与JSON解析值分别stringify的表示差异风险；只授权保原reader/log/slot，新reader-2类型诊断+统一JSON结构语义比较、bool/string不混、无容差/无删除字段，120秒一次reader复验，仍须完整库存/journal/字段及无推进另路径Save11逐字节相同和原slot hash不变。禁止重跑writer/手改存档凑通过；尚不把该slot交Main作已验证checkpoint。

**博物馆原结果保留后继窄修已授UI：** c040的_select_museum_item仍清status、update_museum空message仍替换，Main显式inspect先preview会擦原捐赠结果。UI现在仅改纯selection/preview/inspect空message且无new_books时保原结果与新书入口；真实新结果替换，关柜/新context清，保持详情选择与去重，不冒新捐赠。client等固定后继后验真实Main顺序，不越改SampleUI。

**最高当前状态：181后端已核收，独立/client运行与完整自然经济前段并行。** backend1816148（7ea后继48ecb2d生产+181测试）handoffddfb6cd972e85119934b374faf0fd6b9f5c85c95b47cd136723432f216088a19，架构核64引用/205当前输入及起止稳定/各stage exit0无诊断；projection544/explicit21/Joja41/actions17/Skull33全0。review49e2eccba73f8e2090d4b33578331c00b89423d3c361b34d4a01b1806ec22291，immutable库c178a6c77a121e156f5bac68e6eb67b7cb6af8d02681fc6577816af4f68766c7/archivec733147cafc4d484820b103e3cd0bf6fe3adeb3a075c9fe0cc71528527d01d4a在根abi-1816148目录。Skull危险投影/无电梯/负场景NPC/loadkind已修，受控Desert进入/实体存读/返回与Town对照通过，不等于自然或实际包。client已获精确消费后继与场景Main定向headless，独立测试已获固定完整链+同archive头编译合法fixtures、全25Bridge映射及context/replay/旧满/Joja兼容运行，不另造ABI、不重549/519，无图形/包。

**经济pilot实测与长链授权：** QA7ea/0e首次PID29435 exit0、5.9秒、6真实床夜/321动作/5129步，真实孵化3虚空+3恐龙蛋，两棚各8非孵化态可照料；6晚197/234/234/354/654/834实际入账共2507，余额86→2593，末15份且一只刚出壳无产物，非954每日保证。原events7266756e3868f8cdc79f1ec8c804d941219a8f516c5ee917a491c9412c2db1b8共447条，架构实核summary/process/events；正式保护与输入稳定。pilot没有save/slot=null，不能假设可续。现QA已授新181/c178同seed20261106从零独立完整run，原pilot保留：最多80正常床夜/6000非move-tick动作/160000步/waypoint400/步长<=.05/writer300秒，无叠钓鱼/注入/改档时钟；真实cash>=50000且未入会未购买时公开save并正常结束，独立reader120秒正常load核完整钱/库存/动物/notes/位置/读前后文件hash。成功自然slot交client作Main明确五笔购买与旅行后半链，仍分Bridge经济/Main/窗口证据，不冒全程真人。首非预期错误或预算到停，不盲重跑。

**本片音频场景窄接：** PM产品定Joja复用既有室内night/no ambience，Desert/Skull沿Mine有意静音；client唯一Main补明确分支/注释，并在现联合测context/必要退出，不引新曲/混v4/整音频矩阵或设备试听。

**当前经济pilot已授权QA直接执行：** 架构已实读根economy-audit报告，选新档10动物→实收3虚空蛋+3恐龙蛋→快捷栏/真实孵化器扩各棚8→逐只care收产→明确产品出货→正常床睡结算，暂不叠钓鱼，954是全金全收条件值不是承诺。QA在secret-notes-qa树唯一runner/cache，可精确消费固定7ea完整链+匹配raw0e/archive6b做headless公开Bridge正常经济，不造ABI/改钱物/flags/RNG/存档内容/时钟，遵Main实际地点/距离/模态与睡眠资格。seed20261106独立空槽，最多10次正常过夜、2500非move/tick动作、120000移动/物理步、每waypoint400、步长<=0.05、实际运行300秒（准备另记）；首非预期错或预算到停保现场，不盲重跑换seed。记录6蛋真实消费、各棚total_animals/area/index/presence/epoch、库存品质/余额/真实次日shipping结算与源/库/slot hash，保护正式槽/audio。目标仅小规模可行性与一轮结算，不冒50000/全程Main/窗口/真人，后续依实测定长链预算。根 `.cache/secret-notes-architect-review-20261112/abi-7ea/` 已保存并实核不可变0e库与6b archive供client/QA，避免backend修后覆盖原路径；仅此阶段身份，不与新源混用。

**首个匹配ABI已产并定向通过；Skull缺口修复与client并行：** backend完整链640461e(content147等价)/40a2c55Bridge/7ea274e(Core209等价)，handoff4c2a57ddfb605935f0a463915de502d9d1bc19cd9ca670816b757da4538bd0ee；archive6b6958431104dabae5c20ac72e5bc47a8f8259482da74ad4d82dcb398775ec14、raw库0e14978e02d58adf8e3ac0cd27cd08d5975cbaf5737a212520ce6440b1c66cc4。受控headless投影544/显式21/潮贸41/代表动作17/旧书兼容228均0fail，架构核原结果与所有handoff引用hash，review460efbd6458e85bcf0b845017deba331da07597b9a2d5f8779053b1e5e74245b；非全25动作/自然收入/真实包结论。client发现且架构复核7ea snapshot仅Scene::Mine，Skull未投影楼层/怪物/矿石，属于真实危险显示缺口。backend已授窄修权威Skull数据/无电梯/必要NPC可见及load安全，定向entry/save/load/exit/非Town钓鱼与旧Town测试后唯一匹配后继库，不混原0e。client现在可固定自己源码，精确消费7ea链+匹配0e库（不造ABI），先运行Main/UI/Art不依赖Skull修复的定向headless，补真实physics/显式输入时序/Joja结果与生命周期；后继场景再换修后库定向验。无图形/导包/真实槽许可，首错保红、只自有源最小修，不以fixtures称自然。

**Core最终固定已核，backend唯一fresh构建现在放行：** 事件/发现/报价commit20914ab57b5d7b833eca925cf34f6c9c569ed84f单父147ae3；架构实核20 Git blobs/磁盘与db9f快照全部相同、tracked clean、handoff ee31c28a10a3de00fd2e700ac7d53dc21ab4d4095618a2831cbed4a65907ce2a匹配。最终核收 `.cache/secret-notes-architect-review-20261112/core-actions-final-accepted.json` SHA383d3e7732922e368439fb8cc115d4fec3db5269790f05f73c08c8de36a43c13。backend已通知立即消费固定链，冻结完整输入按下方方案构建/定向测试；无需再等回执。planner保持生产冻结，现仍无新ABI通过/图形/包声明。

**Core已核快照与下一唯一ABI条件授权：** 架构实读动作源码diff与原test日志，核20输入跑前后/磁盘一致、Debug/Release各549/0、save11 864/0；147精确归档旧头全8cpp对当前匹配头fresh对象47帧原Act返回/完整Save11一致，trace5f9a10dd，发现thought/toast预期文案变化另记。根 `.cache/secret-notes-architect-review-20261112/core-actions-snapshot-review.json` SHA db9f8fca64c8ad428cd4d9c31961a49db397db4a341cdf6a880c11c3802a908e，状态仍awaiting_commit。backend已准备40a2c55/12文件及pending-build-plan；现在条件授权：Core作者提交最终完整SHA并freeze，backend确认其20文件Git blob与此已核快照逐hash一致、保147前置后，可精确消费Core提交，冻结自己完整源/工具/测试/引擎输入并在自有fresh空build按pending-build-plan唯一构建与定向 `--secret-notes-only` headless测试。不用旧2d/旧archive；不等待自然路线/UI图形完成才编译。首次编译/断言失败保存原log、仅作者自有范围最小修并更新固定身份后重验受影响项；不运行全旧矩阵/窗口/导包/真实玩家槽。若Core输入不同或整合冲突，先交架构差异不覆盖其他作者；不把此条件授权写成ABI已产生/已通过。

**自然经济补充调查已分配：** 总调度安排原Core支持对话01a1b6a1只读cc8/Godot已接公开接口，独占根 `.cache/secret-notes-economy-audit-20261112/` 报告，核种植/养殖/售卖/委托组合及前置，补client钓鱼路线收益估算；不动planner生产、不运行新库/改变规则，候选经济路线非自然实证。

**当前已接收后继：** UI 53a88e2（前驱ca99ab4）已提交观察近期记录/F8全文与潮贸UI，作者隔离headless新专项48/0+阅读138/0+旧书60/0；实际输入/联合Core/交易/包仍待验。QA矩阵已纠正瓶子无库存与满包仍成功、空挖也算成功、满心首摸和重复放回须真实重翻等反例；准备不冒执行。PM产品复核NPC地域与同次观察/新发现/明确潮贸语义通过。

**Core已回只读发现事实（cc8）：** GenerateMineFloor中Town floor>=5按min(24,floor/5)调用TryDiscoverNote，120层覆盖前24；Skull生成调用索引24。WorldPlay TryDiscoverNote先按secretNotes去重，再置1并Discover(SecretNoteHint(i))，旧模板定义Play.cpp；notes9保存读取仍25个0/1。HasBus来源为全6bundle完成或TryBuyJojaRepair(which3)15000；Overworld SkullDoor校HasBus后到Desert，再由Desert进入Skull生成发现25。client负责核Godot实际可操作的Bus上游与完整往返；这些Core事实不证明Godot自然链已接通。第25张观察另为Town钓鱼caught，与发现gate分验。

**纸条发现提示产品补充：** 新25线索接入后不能继续将旧SecretNoteHint(i)统一“去滩东数步”模板当有效发现提示；真实发现文案须改为正确页名或中性“发现纸条，可在手账重读”。保TryDiscoverNote去重、notes9、发现次数及全部旧玩法/概率/存档语义。此为发现接线验收要求，当前Core纯内容锁不因此扩到Play.cpp/World调用点；后续动作事实协议裁定时由架构明确唯一owner和窄写范围，不允许作者自行越锁。

**接口裁定前边界：** 四owner不独占整个repo、不撤别人改动、只读根最新agent；旧author树只保存历史证据，不能整文件覆盖cc8。Core内容可并行，backend/UI/client先给具体文件/函数缺口与最小合同，架构随证据解锁生产；主程序本片发布已完成不擅开下一包，QA/独立测试只准备缺口清单。#8必须玩家明确重读已解锁journal:14，#23必须玩家明确查看donated标本，查询/打开/恢复选中都不能触发；#25发现需真实荒滩/深穴路径，观察目标是Town潮窟真实钓鱼成功，两者不能混为一项。全部25的标题正文/发现过滤/真实动作反馈、失败无误触、旧满状态兼容与新OS存读、实际字体/布局和#25自然获取都有门槛；fixture只覆盖对应边界，未知依赖显式列出，不冒完整完成。现在无人获新图形/完整包权限。

### 2026-11-12 书页发布与Git收口已完成：当前基线cc8

**本节为当前状态，覆盖下方Git待办与临时收口锁。** PR18已按expected head93a62390b868c1d61a1b85a8f23144e8e28d6063合并，merge/远端main/根HEAD均cc8d0fd3f3ac3a534a63c2708b4c4b491ed7f6ca。main已释放根与窗口，架构恢复唯一agent写。架构现场核根同步后tracked clean、agent31c351、raw2d509；root-sync-cc8/final-verified.json记录379输入匹配、原1485未跟踪逐hash保留、旧af库备份、安装与玩家保护不变。正式仍已核20261112.4/c051/ZIP1a15，launcher4/0；本片完成，完整游戏Goal继续。

下一片25纸条全量内容已获产品冻结：world自有cache secret-notes-planning-20261112/secret-notes-25-content-freeze.json SHA03593021d2ea8c3826e651967fd39766dce59403ed5ac30f3ff0196dcc376174、final-handoff.md SHA7d6cc977fa6032f33cbe65015cbcd5179c053deff473fcbceb9f5e7b1e2eb90c。总调度已完成25索引/75字段hash及前批60字段schema对照，根coordinator-review-20261112/secret-notes-content-freeze-review.json。技术生产锁尚未下发，须从当前cc8分配新树；全25发现可重读+真实动作后无物资可重复观察，不加解答持久位/奖励/概率/save迁移，notes9保持。#8主动重读journal14与#23主动查看已捐标本为旧满状态兼容，纯query/自动恢复不触发；#25荒滩/深穴自然可达仍须实际接入，不以fixture冒通过，不把少量样板称25完成。106图鉴/音乐保持独立后续。

### 2026-11-12 收藏书页正式12.4已安装：Git最终收口锁

**本节为当前最高优先级。** 21收藏书页本片正式App已安装并通过实际launcher隔离核验；完整§6游戏目标继续，非全部游戏完成。下方恢复、失败及候选记录保留精确过程，过去的未通过状态不再当当前阻塞。main当前唯一执行最终docs-only/PR18合并与根安全同步；QA窗口已释放，其他生产冻结，world25纸条仍仅cache只读提案，音乐/106独立图鉴不纳本片。

- **已安装实物：** `/Users/jiangzhiwei/Applications/潮间带·海风新章.app`及同名ZIP，正式build20261112.4、bundle local.midofchaos.rebuild、profile MidOfChaos-Godot-sample。架构现场读版本/实算PCK c051fa9346d1332982c87d915d418de3d7a5c801839041b631f68f2b351495ee；ZIP1a15f4711d0db8ce6a78004eb3961c863bc0fc0f309da91c137b784655097e9e。旧11.2 App/ZIP校验备份及原件moved保存在 `/Users/jiangzhiwei/Applications/潮间带备份/20261112-收藏阅读升级前-094607`，不删除。真实sample槽/audio前后均不存在，未写真实玩家文件。
- **安装与启动证据：** 根cache `lost-books-delivery-prep-20261112/install-result.json`为全App inventory/ZIP/签名匹配且startup_pending的历史快照，后继 `installed-launcher-smoke/verified.json`已明确actual installed Intertidal→bundled Main私有save/audio override 4/0 exit0，512.85ms真实drain/director_closed/streams_cleared、包/ZIP/签名与玩家存在hash稳定。headless/Dummy，不冒设备声音/OS原生或真人试玩；进程已结束释放。
- **固定源码与正式等价：** release f865f7ea21400ab260e6b7ee60fc5aa7f3da3516/379输入/raw2d509，UI c09只3几何修裁切，单行verify_unified_client注册status测试（源入口未因此冒全跑）。候选12.3→正式12.4完整169资源仅profile与本轮解析root nodeID4bytes不同；675bytes scene完整其余字段、75 UID记录3894bytes及project其余18编码一致。8项正式resource96/status27/Museum81/UI60/DTO30/退出17/payload/structure全部exit0零失败/无诊断/输入保护稳定，架构核原结果/loghash；启动器完整非签名前缀同候选。原12.1/12.3与各自证据保留。
- **已验范围：** 源Core/Backend/UI/Main与独立测试按下方固定证据；实际12.1自然真实五件170/222/171/186/172、显式首书、保存退出328/0，新OS32/0恢复逐槽库存/5ID/正文并离馆，slot82ce读后同。首次第6杆未知失败原红保留，后继诊断成功不倒推原因。12.1合法全书fixture75/9图证明21正文/锁页/末页/选择；真实最长正文未溢出，不冒真实滚动。12.1第五捐第二行裁切经UI窄修，12.3真实slot/侧写派生显示58/0/9图，三尺寸完整两行、缩高列表详情末项可达、显式首书/context关闭；QA逐图通过，架构/PM代表原图独立核，无新缺陷。重验非新一次自然捐赠，程序输入非真人。
- **Git收口尚待实回执：** PR18当前开发检查点，main纳架构最新固定本文件与发布记录为docs-only后继，精确push、按最终范围改PR标题正文、检查CI/diff/expected head后合并并核远端main，不能提前声称已合。根当前main e8ecc8f仅本agent修改；main可在本agent已按固定hash入目标提交且现场根仍逐字相同、无其他tracked修改时，先保副本，再仅定点restore agent.md→ff-only根到核实远端main；禁止reset/clean/批量stage，原未跟踪文件逐hash保留。根ignored raw库可从本次冻结来源安全复制匹配2d509并核hash，不向历史副本同步。若根出现额外修改或不可ff，立即停同步，不覆盖他人工作。最终agent冻结交付后架构暂停写根，等main释放再恢复唯一写。
- **下一阶段边界：** 25纸条只读规格/少量原创提案由world在已分配cache给总调度审，具体生产所有权须本片Git完成后以merged新基线另排；不沿旧author树开新生产，不改奖励/概率/存档，不批量生成106图。完整Goal继续，不以本次发布标全部完成；历史paused卡不阻塞已获用户授权的工作。

### 2026-11-12 恢复迭代：书页实际包、体验验收与正式交付

**本节为当前最高优先级。** 用户已明确“继续迭代”，撤销下方昨晚下班停止；完整§6目标继续。根agent由架构唯一写，生产作者冻结，main唯一集成/导包，QA唯一实际体验窗口；不因Goal卡历史paused等待用户重复确认、不新建/冒完成Goal。25纸条、106独立图鉴和音乐不混本片。

- **恢复现场核验：** 根main/e8ecc8faadf4ab57c4781f254e8c0e54928dcbe9，仅agent既有修改；release树 `lost-books-release-v1-20261111` / `codex/lost-books-release-v1-20261111` 为6ae329252a7940de6f5623c805114b571d38b4c0、tracked clean，现场ls-remote两分支同SHA。15源码绑定全部保持，raw库2d509df5da6525aa24cac429d78eb824cd691e77d834c971be777a96d5d1ea43。正式App现场仍20261111.2/PCK7f221e6c4bda07e259c6344d62b5396b5fd69c3d340a66e3c96f217ecb1ec02c，现场无Godot/Intertidal进程，无图形持有人。昨晚源码/测试证据按下方精确层级复用，不重Core281/后端203/独立307/源自然287+7或无关整矩阵。
- **main当前立即可执行：** 在既有release树冻结全部源/工具/导出输入，消费既有匹配2d509库与bb616 archive，不造第二ABI、不切共享根。唯一headless import/export独立候选设20261112.1、候选profile `MidOfChaos-Godot-candidate-lost-books-20261112-1`，候选名/标识/输出隔离；昨日.3仅预留未导出，作废。沿既有工具完成实际PCK资源ABI、21正文与审定投影逐字、包内FontFile.data提取/字形、UI60/真实DTO30、必要Main20/退出及包签名身份/源包起止稳定。未变Museum/Art用精确输入差分复用，旧JSON数字比较器用已修版；不能沿旧Main.scn偏移白名单或以source字体回退。初实错保红交对应owner窄修，禁止main私改其他模块。当前无main图形许可。
- **QA当前立即可执行：** 只在自身体验树制作本片实际包脚本/runner/继承依赖清单，沿client5ba自然route-for-qa.md与UI真实DTO夹具，允许必要headless parse/check-only；不提前开窗口。固定实际PCK身份、所有必需前检exit0/明确完成marker零失败/无诊断、源包/保护清单稳定，并向架构/QA交最小证据索引且现场无冲突时，QA自动获得下一唯一图形窗口，无需逐项再问用户。main在QA占窗时停止游戏运行。
- **QA范围与预算：** 1280真实新档第五捐保结果→显式首书→Main保存退出→独立OS继续校完整库存/五馆藏/正文→合书正常离馆；960/1280/1920代表布局、21全书/最长正文到底/书20列表末项/稳定选择与锁页无泄露可另合法fixture，分开标范围。图形writer总600秒，reader180秒；seed20261106最多7游戏日/56杆且每日8，30岩/开石、80采集、单杆4000物理步、继承更紧16000移动步/单路径点400不放宽，每日起杆公共时间等待>=370。HP<=30停止危险采集，耗体后保>=20；关键字段缺失/首次实际错误/预算到即停保现场释放窗口，不改时间/随机/物品/馆藏或换seed盲刷。脚本输入与真人验收分别记；结束逐原图审，不能仅截图存在报可读。
- **正式连续授权（有条件）：** QA实际包主链及原图所测范围明确通过、窗口释放且无未决缺陷后，main自动获得唯一正式20261112.2导包/必要短窗口权限，保原名称/正式profile/bundle。逐条比较本轮候选与正式PCK资源及有效配置，只接受实际证明的profile/非语义生成差异；若scene/UID变化须完整解码证明，不套旧偏移。正式只跑受影响资源/字体UI/必要Main退出，不重自然整链。前检绿后备份并核现正式.2 App/ZIP、真实槽/audio存在性hash，沿staging/inventory/signature/原子替换与回滚结构安装；隔离槽/audio核实际installed launcher身份/退出，不触真实档。
- **下一片只读准备单写：** world/backend可在自有 `lost-books-backend-v1-20261111/.cache/secret-notes-planning-20261112/` 只写盘点/提案；只读现Core25纸条规则、原文本、发现条件、地图线索、行动与兑现接口/存档，定位已有闭环和缺口，先给少量原创文本/线索方案交总调度产品审。不得改生产/奖励/概率/存档、不运行构建或游戏、不抢窗口、不把提案当已实现；106独立图鉴不批量生成。其他owner不写该cache，world不得动书页冻结源/库。
- **Git收口：** 正式交付成立后main接收架构最新固定agent副本，纳发布证据docs-only后继、精确push并建/更新本片PR，检查diff/CI/expected head后合并、核远端main。根仅在agent已保存入目标且现场仍匹配、无其他tracked修改、原未跟踪证据保留时安全ff-only，恢复匹配2d509库；不得reset/clean/批量stage/覆盖旧证据。以上是连续执行门槛，尚未声称候选已产、QA通过、安装或合并完成。

**2026-11-12 候选前检已核收，QA窗口生效：** 实际候选20261112.1 identity SHA cc037dc773e80d974166202453db9ca3038b68512e6606856fcf0c43b5a0573f，PCK d5621325acf8ef19710935d40e0cbf2d377e65e54e76e5b70118e928900dfc2f，ZIP6e0e2b66e07bba43494e5910f8b5918a7be1e2d8fcbefebe53da73339b3a3954；根cache lost-books-delivery-prep-20261112/candidate-20261112.1-verified-index.json。架构实核378当前源码绑定/4包hash、6项原stage结果/日志hash与markers：resource96、UI60、真实DTO30、实际21原文66+字形布局127、Main20、正常退出17，均exit0/无诊断/源包保护稳定；actual FontFile.data2de5无source字体回退。PM独立复核ZIP CRC/严格签名与18 load commands，仅3签名尺寸元数据规范化后3741856前缀逐字一致raw2d509/signeddad061。main已释放game，仅静态准备正式，QA现在独占下一窗口按固定依赖执行。

**QA脚本窄修许可：** 原manifest7c486126准备稿的“最长真实正文必须溢出”和resize后旧bar位置预设可能假红，架构已要求如未启动先按每尺寸实际布局测量：溢出则正常PageDown到底，不溢出则验证全文及末行可见并明确无真实滚动覆盖，保可见性/逐字断言；每尺寸重等布局并记录metrics，writer scope更正window_program_input。新manifest固定后可直接一次有限执行，无需再问；若已启动不得中途改依赖，保原run/初错现场不盲重跑自然。长synthetic合同与真实正文适配分开报告，不改生产来制造滚动。

**QA自然实际首错已停止，正式门槛尚未满足：** manifest7c4861的实际窗口writer PID10843在day1累计第6杆actual cast caught断言失败，原196/1、route2277/HP100体60，runner首错terminate exit-15/49.01秒，非正常exit。前三捐170/222/171与前5杆/12岩同源成功路线；失败前未打印fish.code/active，不能归因产品/逃鱼/焦点。无自然存档，reader与fixture均未运行；原证据体验树.cache/lost-books-player-acceptance-20261112/actual保留，包/依赖/正式保护稳定，窗口已释放。client原owner只读对照harness/物理推进和缺失诊断，不改生产/不运行；自然重试未授权。main仅静态准备，不提前正式export/install。

**独立fixture推进许可：** QA可在新独立cache复制并窄修真实overflow/resize前提，固定新manifest、同d562包身份及正式保护后，仅fixture一次180秒窗口，保21逐字、锁页、末页、选择与真实末行断言，按实际是否溢出报告；fixture-only runner不依赖不存在的自然slot、不触原run或自然目录。初错停保现场，不能顺带重跑自然。提交新manifest/命令即按此执行，不等重复许可；后续自然方案由架构依据client证据定。

**自然首错只读诊断与一次诊断重试：** client原owner核继承create_game已set_physics_process(false)，窗口脚本未重开自动physics，因此无源码依据称双推进。Main失焦/保护会pause，4000步无yield可能耗尽但原日志无fish状态，仍属假设而非根因。QA合法fixture新manifestc59696d6已独立执行，PID11779/75检查0失败/exit0无诊断，9原图待逐张审，不冒自然首书闭环。允许QA完成图审释放后一次自然attempt2，只新cache复制加每杆判定前完整DTO/实际循环步数/焦点/保护/physics开关/时间库存馆藏诊断，保原判定和步进；同d562/seed/600秒及原动作预算，新空槽，writer绿才reader180，已绿fixture不重跑。固定manifest/关键diff先交即可执行；不强写焦点/跳过未知状态、不改概率/存档/生产，初错停保现场，不自动第三跑。

**独立fixture原图已核收：** 同d562/新manifestc59696d6，合法all-books窗口75/0 exit0无诊断，QA逐9原图审通过；review fa3b35d3e33cf35f1de3931adc090ed89c64c8995d614102ffec8c287a6753d9、图/侧写manifest f374053c86a659b4067713631eba6bed09609e8fae2971821a67d52f89c8d310，体验树.cache/lost-books-fixture-only-20261112。架构亲看960最长正文、1920书20末页、1280锁页三代表原图，末行/标题可见无缺字裁切；21逐字/锁页与key保持通过。最长书2三尺寸bar均value0/max337/page337，全文可见但无溢出，不称真实滚动；列表末项2958=3312-354。窗口释放，正式仍等自然attempt2/新OS；fixture不重跑。PM另允许诊断后继仅实际失焦时请求真实窗口恢复并<=5秒等待实际focus事件，计入600预算，不强写Main焦点/禁pause/未知失败继续；若已固定仅诊断版可保持。

**自然attempt2运行通过，但第五捐状态文字裁切阻止发布：** 新manifest54e1ce20/natural8874/runner e79，仅诊断与scope差分架构已实读，未改步进/断言/焦点。实际d562 writer PID12796 328/0 exit0/100.89秒、独立reader PID13026 32/0 exit0/13.12秒，真实5件→显式首书→Main存退出→新OS逐柜5ID/逐槽库存/审定首书→合书正常离馆；slot82ce读前后同、包/依赖/正式保护稳定，窗释放。首红原因仍未知，不能由后继绿倒推。QA已逐11原图，首书/恢复/离馆可见，但第五捐三尺寸状态全文“小林收下了文物32。文物柜 4/53 矿物柜 1/53\n新发现：等潮的时候”第二行下半被裁。架构亲看1280原图确认，实际产品缺陷，不报全图绿，正式export/install/merge门槛尚未满足。

**UI窄后继唯一写锁：** 原UI owner在 `lost-books-ui-v1-20261111` 基于4fc，只可修改SampleUI.gd museum捐赠结果状态区及自己针对性测试，使完整实际结果/发现文字可见，保阅读入口/列表/捐赠语义，不以删短文字掩盖、不扩重构。允许自树纯UI headless定向布局与相关本模块回归，禁止Main/ABI/图形/包/根agent写；其他生产继续冻结。固定commit/hash及前后证据后main独家消费新候选，实际包仅针对受影响状态显示/阅读入口与必要关联回归重新验证，原自然完整链保旧UI范围，不自动重整条自然。QA原红图/11图/运行保留，新窗口另排。main当前只静态正式准备，Draft PR18 head6ae，不能ready/merge。

**自然与裁切缺陷交接已固定：** 体验树.cache/lost-books-natural-diagnostic-run-20261112/review.md SHA90433a03393ce3d8ba2ae073cf008bb3672f54224b476956a2f6ba72b7dff8d5，evidence-manifest SHA00edd7c63f38446782881c61e7328eee873f9e733fd0e7b782b1e370f995579e，架构核全部32引用hash匹配；defect-handoff SHA8582f29ef651669474ea59ba5b1e1865671a11dde24a35458740e584656481a4绑定三尺寸原图/完整两行状态与双进程结果。自然attempt2每杆134步caught，仅首杆末OS focus false/Main true，不解释attempt1未知失败。原图审明确未通过第五捐结果，不以328+32自动绿替代；等待UI窄后继与仅受影响实际包显示复验。

**UI裁切窄修几何裁决：** 允许同一museum面板列表/详情高度各减少60px为状态区让位，状态y445/h104（底549），保footer y558、既有字号/全文/阅读命令；不要求旧列表高度不变。须核真实两行默认完整、已有三行与超长状态可读/可滚、列表末项/详情末行可达及Tab焦点/入口/底栏不遮挡，固定前后bounds和内容证据。此为关联几何窄修，不扩合同或生产模块，不重无关矩阵。

**UI状态窄修已核收，新候选唯一导包放行：** UI c09ae467c11882645bd92c7615e7de6d0350cd76父4fc，tracked clean，handoff c3655df13404fe2c80d1e9752d9fd441e38f027290337123f13f303fd0ddafec。架构核2源disk/git/5日志hash与原marker，生产仅3处几何，SampleUI cbbd2eeef640020248f68ba3447333722e01a8b878536dd012fc5d291a1fd29e；真实两行修前21/3（67px内容对44区）、修后27/0（104区），关联Museum81/书页UI60/真实DTO30均0。新增test_museum_status_layout.gd含三行、超长到底、焦点/显式入口；非图形/PCK，原红保留。

main现在唯一消费c09两文件并固定新组合；可在自有集成工具verify_unified_client注册该窄测试供持续验证，不改其他生产。保持2d509库，不造ABI；新候选20261112.3/profile MidOfChaos-Godot-candidate-lost-books-20261112-3，旧12.1 d562原样保留，正式预留改20261112.4（原12.2未导出方案作废）。新包前检资源身份/签名/源包差分、实际包字体绑定status27、关联Museum81/书页UI60/DTO30、Main20/必要退出；21正文/Art/音乐/ABI等仅在逐输入/PCK资源证明不变后复用，不重源自然/全书fixture全矩阵。任何意外差异停对应gate。

QA现准备仅受影响短窗：使用已真实取得5件的slot82ce及原第五捐实际DTO/完整message派生显示输入，明确不是重新正常获得；三尺寸两行默认完整、列表末项/详情可达、显式阅读进入首书与必要关闭关联，原自然328+32/fixture75保对应旧UI证据，原图不改。新固定包前检全绿且无冲突即自动QA唯一窗口，单进程180秒首错停；main不抢窗。修后图审全绿才按前述连续正式流程发布12.4，正式门槛尚未预满足。

**修后12.3前检已核收，QA短窗已生效：** 源f865f7ea21400ab260e6b7ee60fc5aa7f3da3516（c09精确消费后单行持续测试注册），379输入；identity00960b2428a4319c474fe0a82adf4a186a025e854e633a6773cc8f9c40ca2d66，PCK15b6035d006e15fc8fd3cb540b133914b989327a049fbc8f3c61e885762bf61e，ZIP1ca14bd4d2df1616c9d357675abc80809063a6713ca2e56a97e3347b0cc8477d。根cache candidate-20261112.3-verified-index.json绑定九项；架构实核379当前源/四包hash及九result/verified/原loghash和marker，资源96/status27/Museum81/UI60/DTO30/Main20/退出17/payload169/structure均exit0零失败无诊断且源包/正式保护稳定。差分8468d49d证明169资源只SampleUI.gdc、profile及本轮解析nodeID字段不同，其余Native/字体/Core正文/Art/音乐保持；旧6ae按Git对象+raw库核，不篡旧identity。main已释放全部运行，QA按固定准备manifest5e6fee1ea8ef65ec77036b94ae7f0e2493404830005f9c63bbedf849a1eccf50获得唯一180秒受影响短窗；尚未声称修后图审通过或正式安装，只有QA图审全绿且窗释放后才启动12.4正式连续流程。

**12.3修后实际短窗已核收，12.4正式连续授权条件满足：** 同15b6035d/manifest5e6fee，QA PID15797正常exit0、134.41秒/58检查0失败，无诊断且包/依赖/正式保护稳定、窗口释放。QA逐9原图审全部所测通过；架构亲看960结果两行完整/阅读按钮可见并核原summary/log，review fe867183cdda59a9e517c83b9c67d4e453df29a562d3ff6943aec4e8a572e306、evidence-manifest91106448af4bb5f3e8e3ae55c5f09e0a0e747809bdacf88b7414208eab43c3b5，引用逐hash核对。三尺寸原message完整，末项ID14可达1331=1595-264、详情末行可见、显式首书并关闭馆藏context。输入为真实slot82ce/第五捐侧写d273派生显示，非新捐赠；真实短详情无溢出，不称长滚动。原12.1红图与自然328+32、fixture75各自范围保留，裁切实缺陷已在新包纠正。

main现在立即获唯一正式20261112.4导包/必要短窗口，按上方既定精确候选正式payload+配置比较、受影响前检、备份现正式11.2及玩家文件保护、staging安装/隔离launcher核验、PR18与根安全ff收口连续执行。无需等待报告排版或额外用户确认，不重自然/全书矩阵。当前正式仍11.2，安装/合并成功须后续真实回执；根agent仍架构唯一写，最终main需收最新固定副本。

### 2026-11-11 最新下班收口：书页源码备份，候选尚未导出

**本节为昨晚停工历史，已由上方2026-11-12恢复覆盖。** 当时用户指令“我要下班了，push到github”。立即停止新增开发、构建/import/export、测试与图形窗口；仅保存现有成果和证据、必要身份核验、提交及GitHub备份。已运行的有限进程安全结束保现场；恢复须等用户明确继续。完整游戏目标未完成，各角色收口后暂停，不标complete。

- **main唯一集成与推送：** `lost-books-release-v1-20261111` / `codex/lost-books-release-v1-20261111`，从e8独立建立且精确ff client `5ba1e478feeabed8cde5d46490e13cc878c60113`，15项源码/测试改动与各owner冻结逐文件一致，raw库2d509匹配。main只纳本架构固定agent副本与必要接续记录为docs-only后继，精确push开发分支并核远端SHA；不merge main、不更新安装、不快进共享根生产。最终push成功与SHA以实际回执为准，本文不预报。
- **已完成源码与测试：** 21页审定原文0c03/Core e6/后端3bf/UI4fc/Main5ba并集成立；Native Debug/Release各281/0（含2导出断言）、后端203/0、UI60/0/真实DTO30/0、Main20/0、独立后端307/0各保既有精确来源/层级。正常seed20261106五件170/222/171/186/172，第5件显式首书阅读与Main保存退出287/0；独立新OS继续读回完整库存/五馆藏/首书正文7/0，两个原执行exit0，slot82ce读前后相同。正常日志未直接dump完整new_books；reader未正常离馆，不能冒已验。原attempt1跨日过早起杆失败156/1保留，第二次仅harness公共等待窄修，生产无改。
- **候选准确状态：** main仅完成静态整合及source-consumption.json，尚未snapshot/import/build/export，未产生本轮完整候选App/PCK，未启动新Godot或图形进程。此前20261111.3/profile candidate-lost-books-20261111-3只是预留方案，不是已产包。QA仅完成静态路线方案，实际候选包专用脚本尚未制作，实际包字体、三尺寸、长正文底部、末页、选择保持和新OS合书离馆尚未验收；不能把源font.has_char、headless或旧Museum包窗口当本轮实际包证明。
- **安装与根保护：** 正式仍20261111.2/PCK7f221e6c4bda07e259c6344d62b5396b5fd69c3d340a66e3c96f217ecb1ec02c，ZIP3003e3bf62bb2c5bd80f91c083db502b8b9b790c4f08eed934fb7c8f28fcf183。根main/远端main仍e8基线，根agent架构单写修改保留，原未跟踪证据不reset/clean/批量stage；正式玩家槽/音频不触碰。源码开发检查点不是正式游戏发布。
- **恢复入口：** 先核main最后push精确SHA、开发树冻结清单与owner最终handoff，再按下方本片合同续唯一候选前检与QA；client `.cache/lost-books-client-v1/natural-attempt2/route-for-qa.md`给已实得路线。actualPCK前检后才授唯一QA窗口；普通第五捐→首书→Main存退出→独立OS继续→合书正常离馆，合法fixture21/最长正文/末页另记。不要重跑已验源自然链或无关整矩阵，不盲沿旧包hash/scene偏移/旧JSON数字比较器。各owner仅备份自有测试/WIP分支，不把旧树整合覆盖。
- **个人备份回执：** Core e6ec5f0、UI 4fc44e4、独立测试2a3c63b均已各自push且owner核远端一致；QA仅路线接续文档提交c414b2334d659b6f23fa03627e08c32eeef7935a，已push且工作区clean，未制作本片实际包脚本。旧测试树仅备份、不整树合入。
- **角色停止：** main完成开发检查点GitHub核验后暂停；client/QA保存各自代码/准备及未完成项后暂停；Core/backend/UI/独立测试维持已冻结成果，不启动新任务。本架构Goal卡已为paused，保持暂停；下方推进记录为本次停工前事实与恢复参考。

### 2026-11-11 下一阶段当前任务：21页收藏书页实际阅读

**本节记录本次下班前的开发阶段；执行权限已由上方最新下班收口撤销。** 标本屋正式20261111.2已安装，PR16(cb7e713→e4ff72f)与单行文档PR17(fdca704→e8ecc8f)已实际合并，远端main与根HEAD均 `e8ecc8faadf4ab57c4781f254e8c0e54928dcbe9`；根在新计划写入前tracked clean、raw af821、原1485未跟踪文件逐hash保留、371生产输入保持。main已释放根与窗口，架构恢复唯一agent写。下方“Git尚待”是冻结交付记录的历史状态，现已完成，不再等待。

**产品输入与范围：** world原museum-backend树`.cache/collection-content-review-20261111/lost-pages-v2.md` SHA `0c03eb8bf09a0d729bc9a17945b638d87cfd1acdc6557ff8af81eecf15f2fc65` 为产品审定完整21页，按索引0..20精确接标题正文；manifest及new-elements说明保新设定来源。维持lostBooks/books9、每5件馆藏发现一页、旧五篇剧情手账及矿洞故事规则/正文；不将纸条25/独立图鉴106/音乐混入本片。成功条件为21页可读且锁定不泄正文、正常真实第5件馆藏→发现首书→定位阅读→Main保存退出→新实例恢复阅读；实际字体/三尺寸/长正文底部/列表末页及选择保持。fixture可覆盖21/边界，但不冒正常获得闭环。

**独立树与单写（均由架构从e8基线创建，分支codex/加树名；不得切共享树）：**
- planner/Core：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/lost-books-core-v1-20261111`，唯一`src/Content.hpp`/`src/Content.cpp`新增收藏阅读内容访问器、AllContentStrings及本项Native测试/CMake注册。采用独立`LostBookReadingTitle(int)`/`LostBookReadingText(int)`，非法索引返回空，旧`LostBookTitle`发现提示不改；21条原文hash/映射完整，集中字体文本收集包含新标题正文。不改World/存档/掉率/奖励/旧内容。允许自树定向Native编译/测试，禁止GDExtension ABI/图形/完整包。交固定commit与输入/结果供backend精确消费。
- world/backend：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/lost-books-backend-v1-20261111`，唯一Bridge .hpp/.cpp的journal_data与museum_donate发现反馈、相关GDScript后端测试/verify_unified_backend本项。只能消费Core冻结明确增量；先实现源码/DTO约定，Core未冻时不造第二ABI。新API若需调整先报架构，不写UI/Main/Core。
- UI：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/lost-books-ui-v1-20261111`，唯一SampleUI.gd手账/收藏发现入口与自有UI测试。现可用合成DTO与已核字体headless纯UI定向验证，不启动生产Main/ABI/图形。按稳定key保持选择，真末页可达，长文本可滚到底；计数明确剧情与收藏独立，不把未发现正文塞隐藏控件。
- client：`/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/lost-books-client-v1-20261111`，唯一Main.gd的阅读定位路由与自有集成/正常路线测试、verify_unified_client本项。现在实现窄路由及准备合法有界真实5件收藏路线；不改概率/造物/重置成已解锁档，不用未冻ABI跑。需先交公开路线步骤/时间/体力预算，完整作者联合冻结后再按当前阶段授运行。

**Bridge/UI/Main协议v1：** `journal_data().pages`保原剧情/信/矿洞顺序与字段，再追加21条`kind=lost_book, book_id=0..20, content_key="lost_book:<id>", unlocked,title,body`；未发现仅中性编号标题/获得提示，不给真实标题正文。已有页补稳定key（`letter:intro`、`journal:<原索引>`、`mine_story:<id>`、`legacy_heart_archive`），原剧情unlocked/total语义保留，另给`collection_unlocked/collection_total=21`，UI明确区分。journal query只读，无新已读存档位。成功museum_donate比较此次前后lostBooks差异，结果顶层`new_books`只含这次新解锁页的book_id/content_key/title；普通失败/重复/重开不造新发现。`update_museum(data,message="",new_books:Array=[])`向后兼容，发现入口发`journal_read {content_key}`；Main沿既有关闭交互流程解除柜context再取真实journal_data打开。`show_journal(data,portraits=Callable(),initial_key="")`定位合法已解锁key，无效key安全保留原页；普通J打开保原习惯。UI可选择具体入口布局，但不自动夺走捐赠结果或隐式领取奖励。

**验收/冻结与后续排期：** 本阶段源开发已授权，根生产/已装.2/正式玩家文件保持，main不并写上述模块；backend第二ABI仅Core冻结且架构检查匹配后授权，实际PCK/图形另授唯一窗口。tester与QA先准备定向独立/体验验收（锁定页不泄露、旧页/计数不回归、4→5/重复无新奖励、新实例/长正文/末页、实际字体），不重无关整矩阵。实际新增功能纳正式验证入口，partial范围标清；作者来源/ABI/DTO/失败/最终证据必须绑定。各owner只读根最新agent，自己的旧agent快照不能覆盖当前计划，禁止另起总计划。

**21页Core已冻结核收，backend唯一freshABI已授权：** e6ec5f0d6eba8b85bbe1418f72e910a761bc7e95（单父e8），Core树`.cache/lost-books-core-20261111/handoff.json` SHA48040bcc1e1fae1837bb263113510a7bc1cc01eaea27599fe44acf68d2deb08f；架构实核4源码disk/git、20输入、32证据、3Native产物hash全符且tracked clean，自有build未跟踪保留。Debug/Release各281/0含2可选导出断言（无env为279），Release catalog通过；Native42实际字符串与审定0c03及总调度独立projection逐字相同，AllContentStrings589条收全21标题正文/479原文码点，不冒字体字形/PCK。world获精确消费4文件，自己Bridge固定后fresh全Core+Bridge唯一ABI、定向真实DTO/正式partial后端验证，绑定source/archive/lib/DTO并保起止稳定；不能用旧af/旧对象，无图形/完整包/根构建权限。

**UI与QA当前边界：** UI初版合成51/0和原文探针127/0仅纯UI/源字体，仍待窄修后冻结：新locked lost_book以合法book_id显示中性编号/获得提示且严判unlocked，不读潜在真实title/body；旧锁定剧情/矿洞页面保原已脱敏提示，不一律改通用占位造成引导回归。QA方案已明确捐后不自动切页，用户显式journal_read后正常关闭柜context并进入手账；旧页只补稳定key，不额外强制所有旧页kind。自然首书与合法fixture21/最长页分别计，现无新图形窗口。

**21阅读UI已冻结核收并交client：** UI树commit1333f7f61e4f3e2092586469d404c6a550c5afb8/单父e8，仅SampleUI与test_lost_books_ui；handoff`.cache/lost-books-ui-results/handoff.json` SHAc804c3339d4df86f8c1a0d3edbdf365adf0805da064afaecd4efc12c500570a6。架构实核2源disk/git、6日志、审定稿/21提取/probe hash与clean，最终合成60/0、审定21页源字体布局127/0原日志；21提取正文独立projection逐字同。旧锁定剧情/矿洞引导保持，新lost_book中性编号/每5馆藏提示且不构造真实locked正文控件，合法key定位/跨重排保持、三尺寸末页/长正文、显式发现入口/结果保留已定向验。旧museum81/fish204/unified19/audio属最终锁页窄修前snapshot，不称后继全矩阵；源font.has_char非实际PCK字形。client已获精确消费与路由静态接线；UI保持生产冻结，backend同固定库真实DTO后补一次有界展示合同，JSON整数roundtrip由测试合法规范化而非放宽生产。无新图形/完整包授权。

**21阅读backend与真实DTO/UI核收，client联合与独立后端余项已放行：** backend HEAD3bf9676a71633a7a25430a6cd7d43a98cce2511e（Core精确cherry752bd4a对应e6、Bridgea879、单测试typing后继3bf）；handoff62606fb52d6976a49f73087d0009414920b1a6a2a2a91e83efd3d3dfb71ba816，rawlib2d509df5da6525aa24cac429d78eb824cd691e77d834c971be777a96d5d1ea43/Corearchivebb6165477764177cc2d6c5180ebbaa536168ff9578f097d966470a49fa6ff18a固定。架构实读Bridge/测试/正式入口，核13交接引用与run2全部187输入起止一致/当前匹配、12夹具/DTO引用全符；lost_books_partial203/0，已跑Museum41/normal31/geometry574回归保其范围，不再重复。build起止唯一变更是测试old_count类型标注，run1语法失败未执行功能，原红保留，不冒生产曾失败。真实all-books21正文独立审稿projection精确相同；全书与第五件DTO为Core合法fixture修改档，非正常获得。

UI测试后继4fc44e4a2850eb48a54f055143f7ee33689ad8b9父1333只加记录DTO测试，SampleUI ce1不变；handoff-final f3accb33e222fd151fe94ff62361e5aafafeb3fbce48bf65751351c7b5807da9。架构实核3源disk/git/7日志，locked/all-books/fifth三同库DTO显示30/0、合同整数JSON合法规范化，无Main/PCK/窗声明。client现在获精确消费Core/backend/UI与该rawlib，不造第二ABI；固定联合源后可做有限headless Main联动和正式partial，真实五件路线仍须先交有限步骤预算再授执行。tester获两组独立最小后端余项：混合非连续flag/实际前后new_books差与旧页计数字段oracle；真实变化save→freshBridge完整正文/key/锁页递归恢复，沿作者203覆盖删重，不重全部作者矩阵；仅私有固定源/库合法夹具，不冒正常五件或UI。

**自然五件首书路线一次有界headless已放行：** 产品已认可client预算，架构实读client树`.cache/lost-books-client-v1/natural-route-budget.md` SHAaf5928aa103117d51009d6749364710a2301edc643d7e6a4fff9984cc0675797并现场核联合lib2d509/UIce1。client现可固自有脚本/继承依赖/联合源hash后执行一次，不再等预算交接：seed20261106真实新档day0..6最多7游戏日，累计≤56杆且每天≤8、30岩/30开石/80正常采集/30000个.025公共移动步，单路径点≤400、单杆≤4000物理步；主OS进程总180秒含等待退出，恢复新OS另180秒，不逐阶段重置。动作后体力保≥20，HP≤30停危险采集，允许安全返回提交/真实床睡眠跨日；关键字段缺失、第一真实失败或任一预算耗尽立即停并保现场，不写随机/时间/物品/馆藏/books9、不换seed盲刷。不承诺预算内必得5件；成功固定真实5个不同ID及出处/扣槽品质、第5次new_books→显式阅读→真实保存新实例恢复的精确路线供QA，失败如实保未覆盖边界。无图形/完整包/新ABI授权。

**独立阅读后端两组已核收：** tester自有husbandry-tests树`.cache/lost-books-independent-run-20261111/HANDOFF.json` SHAc8142f9f80c85feebe9a4f343b090bf77235355670018f29edaf715a3a0e23db，run-0iokr7cz verification f820ae632702ec04c21c2a62315bc6b0ed591c94ea49273056cee15961094f7a，固定3bf/2d509/bb616。架构实核188source+188私有归档/24引用及host/test/fixtures hash起止稳定，原日志307/0 exit0clean。混合books2/7/20：满包拒绝→公开swap12→旧rev stale→fresh同实例第五件只新增0；旧页按e8实际Content/10头oracle全字段顺序及混合mine/archive旧计数12/31保持。实际变化save→freshBridge完整snapshot/fish/写档bytes/journal正文key一致，锁页递归不泄；读回/重开/持剩余重复不重发，第六件成功new_books空。原307/31仅fixture JSON float页码类型误判，实读修前后diff只规范化fixture IDs，原红及setup失败保留；源备份2a3c63b只测试，不整树合旧Core。不冒自然五件/UI/Main/PCK/窗。

**自然attempt1失败已保留，允许一次等待时段窄修重试：** client真实捐170/222到2件并床睡至day1，minute342.9008钓点起杆失败，原156/1；架构实读脚本只初日等370，跨日未等。原日志未打印typed拒因，暂不预宣no_fish。仅授权harness起杆前公共physics等待到已知≥370、核同日/地点/公开可交互状态并记等待/真实拒因，不写时钟/随机/生产；固定新依赖后再一次同seed有界尝试，7天/56杆/各动作/180总墙钟等原预算保持且计等待。不以370保证成功，新实错或上限即停，不重联合partial。

**客户端真实首书链核收，唯一阅读候选已放行：** client最终HEAD `5ba1e478feeabed8cde5d46490e13cc878c60113`，tracked clean；架构核11自然输入当前hash、5联合源disk/git及fixture报告，Main20/0、UI60/0、真实DTO30/0、backend203/0。自然attempt2 handoff `d773d05df3aafd45d0e317bcc22f5da32c226e8b3194c78a168cf8a1e144fe3e`，287/0与独立OS reader7/0；总调度另实核原CLI两次独立launch/exit0（writer94.368秒含启动退出、reader3.127秒），不是仅marker。seed20261106真实170/222/171/186/172五件，15杆/12岩/3364移动，day2 HP100体52；存档82ce5b6f22767a3edc6630422431e9965706f868c2733ab550835fedb8d5d2ac读前后同，完整库存及首书正文恢复。正常日志未直接dump顶层new_books，保后端/受控Main/独立证据；reader读页后harness teardown，正常合书离馆留实际包QA收，不重源writer。

**当前集成/包/窗口单写：** main现获从e8建立 `lost-books-release-v1-20261111` / 同名codex分支，以client5ba并集逐文件核对Core e6、backend3bf、UI4fc，消费唯一raw2d509/archivebb616；可headless import/export独立阅读候选20261111.3/profile candidate-lost-books-20261111-3。生产作者冻结，无第二ABI、无共享根构建，根agent仍架构唯一写。先固定组合HEAD/输入，沿既有工具验证实际PCK资源ABI、UI60/真实DTO30/21正文与实际FontFile.data字形、必要Main20/退出；旧资源逐输入证明未变可复用，不重旧整矩阵或包自然链。正式已装.2/PCK7f221及真实槽音频保护，新候选不安装。

**QA实际包排期：** QA现按client natural-attempt2/route-for-qa.md准备冻结脚本/依赖，只准静态和必要check-only；前检及实际包identity核收后架构另发唯一前台。正常第五捐显式阅读→Main存退出→新OScontinue完整库存/馆藏/正文→合书正常离馆，1280主链一次，960/1280/1920代表尺寸与合法fixture21全书/最长正文底部/书20末项/选择保持分范围记。图形writer总600秒、reader180秒，原7游戏日/56杆/每杆4000/移动与HP体力上限保持（继承更紧16000移动上限不放宽），每日起杆正常物理等待>=370，初错停保现场不盲重试。当前无人持图形窗口，main不能重复跑自然，QA不得提前启动。

### 2026-11-11 标本屋正式版已安装：当前交付状态与收口锁

本节为当前状态；下方恢复/下班/历史分工均保留证据，不把过去的未完成阶段当当前阻塞。正式App版本 **20261111.2** 已安装并核验；本片并非完整游戏完成。当前main唯一执行最终docs-only记录/PR16收口与根安全fast-forward，其他生产仍冻结；QA已释放窗口，无新运行任务。总调度完整Goal继续，架构卡此前工具paused不冒已工具恢复或complete。

- **安装实物：** `/Users/jiangzhiwei/Applications/潮间带·海风新章.app` 与同名ZIP；bundle `local.midofchaos.rebuild`、build `20261111.2`、正式profile `MidOfChaos-Godot-sample`。架构现场读Info.plist/实算已装PCK `7f221e6c4bda07e259c6344d62b5396b5fd69c3d340a66e3c96f217ecb1ec02c`；ZIP `3003e3bf62bb2c5bd80f91c083db502b8b9b790c4f08eed934fb7c8f28fcf183`。原.9备份与moved originals在 `/Users/jiangzhiwei/Applications/潮间带备份/20261111-标本屋升级前-20261111-155624`，不删除。真实sample槽与音频配置前后均不存在，不声称加载过真实玩家档。
- **源码与正式等价：** 生产固定release4187/371输入/raw库af821，最终Git只允许文档后继。候选.1 PCK054f与正式.2全169 entries对比，仅project.binary的custom_user_dir_name及本轮Main.scn root node_ids[0]不同；675bytes scene只499..502、完整bundled其余字段及75记录3894bytes UID cache全同，project19字段其余18编码全同。正式8项必要stage（resource96、合同55、类别114、UI81/DTO66实际字体、font/Mainquit17、payload/structure）均exit0无诊断/输入保护稳定，原比较器55/5红保留，不以改golden过关。
- **实际体验证据：** .1正常获得文物170、潮石后开矿物222、两柜捐赠与Main保存退出writer251/0、独立OS continue恢复逐槽库存品质及两ID donated并正常离馆reader27/0；QA27原图全逐张所测通过，三尺寸两柜末项滚到底。QA报告体验树`.cache/museum-player-acceptance-20261111/review.md` SHA `5c71cc23fde01e6ce8c63cdcf7fdb9a0b4eac357e12f06334929789dadf34757`，manifest `26fb1dcd72d4cbde555fc45e6d8254d6d55e89d73da2130ee8eeb2b489717815`，架构实核64引用无差；自有QA归档commit a3c3c3f，不整树合生产。真实短描述无溢出不冒长描述滚动；捐后无第二份而not_owned不冒仍有第二份already_donated；类别图/编号不冒53独立造型/命名，程序输入不冒原生或真人。
- **安装后启动核验：** 根`.cache/museum-delivery-prep-20261111/install-result.json`是安装当时startup pending快照；后续`installed-launcher-smoke/verified.json`明确实际Intertidal启动bundled Main、隔离槽/audio override，4/0、exit0、509ms真实时间drain/streams cleared、签名0与包稳定。使用headless/Dummy，不冒设备声音/真人窗口。安装全Appinventory及ZIP与正式导出相同。
- **Git尚待最后精确收口：** 架构提供本文件固定副本/hash给main纳最终docs-only提交；PR16转ready/expectedhead合并与远端main核验以main最后回执为准，本冻结时不预写已合并。根main原03a858及其他证据暂保，main只有在最新冻结agent已保存并纳入目标提交、根agent仍逐字匹配冻结hash且无其他tracked修改时，才可用保副本后的定点还原agent→ff-only更新，禁止reset/clean/批量stage；原未跟踪资料逐项保留核对，根raw af库需恢复匹配。收口后后续生产分支以最终merged基线新分配，不延旧owner树污染正式源码。
- **下一片仍未接入：** 总负责人已审定21页收藏书页v2方向，world在自有cache做最后两处语义修订后冻结；全部21页需真实正文与原lostBooks发现→阅读→存读闭环，沿现每5件馆藏发现1页，不改books9/旧五篇剧情手账。预计复用手账，以kind/book_id/content_key稳定投影与选择、locked不泄正文，并纳AllContentStrings及实际PCK字体字形/长文到底验收。这里只记录后续方向，当前不授生产/ABI/窗口、不混音乐或25纸条/106独立图鉴，待本片Git收口后架构分文件与分支。

### 2026-11-11 恢复开发：Museum候选包与实际验收（本轮恢复过程记录）

用户已在总调度恢复完整Goal并明确要求继续；本次恢复撤销下方11月11日下班停止。架构按当前任务继续执行，不重建Goal；本聊天Goal工具仍显示paused，不冒已由工具恢复或完整目标已完成。唯一计划仍本文件，根agent架构单写，其他旧快照服从本节。

- **现场身份与冻结：** 架构复核根main03a858、只有本agent既有修改；发布树`museum-release-v1-20261111` / `codex/museum-release-v1-20261111` HEAD4187f42dd3f87d947fc50a920f87cdba3db73bc2且tracked clean，匹配库af8214281e35390acecac3b7754caa524d02db24f336e033a31788ac56fcf45c。git ls-remote证远端检查点4187/main03；PR16仍开发检查点，未合main。已验来源与范围见下方记录，不重Core/独立84/31/无关矩阵。实际进程只读未见Godot/Intertidal，main/QA均处准备阶段，无当前图形持有人。
- **main唯一导包与包内前检授权已生效：** 就现发布树4187冻结生产/资源/工具输入清单，更新candidate-plan的final_source_commit与manifest，不再使用旧c8c/null。允许本树隔离headless import/export唯一候选`20261111.1`，名称`潮间带·标本屋验收候选`，bundle `local.midofchaos.museum-candidate-20261111-1`，完整profile `MidOfChaos-Godot-candidate-museum-20261111-1`，输出根`.cache/museum-delivery-prep-20261111/build-museum-20261111.1`；输出若已有先核身份不得覆盖。禁止根构建/换branch/第二ABI，使用已核af库；保护正式.9/真实槽/音频，候选隔离不安装。
- **实际PCK最小门槛：** 固定App/PCK/ZIP/签名后，从实际包完成资源/配置profile/payload/必要退出，Museum五接口Art合同及类别图精确161..213/旧像素，UI合成81与记录DTO66使用实际PCK FontFile.data提取并核字体，无source字体回退；实际Main159且mapped108/unmapped0；实际正常路线marker126并最终cleanup127。图标direct441已验、新注册icons-only未运行的历史边界保留，包内通过不冒该源入口整套已跑。所有stage严格exit/marker/JSON/诊断/源包起止hash，第一实质失败保红交owner窄修，不压警告或重长矩阵。无完整P1/旧v3矩阵重跑要求；若新失败显示相关风险再定向补。
- **QA阶段与唯一窗口：** QA现在可在原体验树准备/保存包内runner、正常路线与真实Main保存退出/新OS进程读回流程及隔离槽、有限health/stamina预算；固定候选到位后可先headless parse/check-only。当前不启动图形。main上述实际包受影响门槛全部clean且源/PCK/库身份固定，并向架构/QA交最小verified索引后，QA自动获得下一唯一前台窗口，无需逐小项重复批准；QA启动前复核无其他game/window owner，冲突或门槛未齐不得启动。只对该固定候选做1280完整正常链一次、代表受影响布局三尺寸/列表末项，结束立即释放并逐原图审；非OS真人。原124/126正常步骤复用但新包实际重放，不用fixture冒普通获得。
- **QA执行预算与停止：** 正常种子20261106、公开等到minute370后捕获任一现代artifact；按固定真实路径12次敲岩可得Geo只是已证轨迹，非保证每次掉落。已有Geo即停采集，耗体动作后保≥20，拿到材料体力恰20可继续不耗体的安全步行/开石/捐赠，生命危险/关键字段缺失立即停。主窗口总600秒、单阶段120秒、新OS进程恢复出门另180秒；最终runner需给实际step/时间上限，不用headless7秒冒窗口时长。首次异常记录并释放窗口后回报，不盲刷或修改概率。
- **生产锁与后续边界：** Main/UI/Core/Bridge/Art维持冻结；发现实际包缺陷才给原owner独立窄后继，main不私修他人模块。client仅协助既有脚本/图标stage适配，不启动新玩法或长链。实际候选和QA通过后再安排正式profile比较、交付与PR16收口；本节不授权提前安装/merge，完整§6目标仍未完成。

- **恢复后的脚本与内容准备补充：** 架构已实读QA双进程runner，要求汇总显式纳入marker failures=0、最终reason写入阶段结果、继承脚本绑定已验commit预期hash及正式.9/槽/音频三文件保护；只改QA自有harness，生产仍冻。main独立音乐试听不得混入本候选或争用QA唯一窗口。world已交收藏内容只读审查：53+53仍编号通述，21书页只有发现标记无逐页正文，25纸条模板非完整谜题，旧五篇剧情手账与21标记无逐项对应。获授仅自有`.cache/collection-content-review-20261111`准备21页原创可读正文/编号映射提案，先前三页与全目录供审；全部标拟稿未接入，沿旧发现规则、不造新奖励或硬对应旧手账，不动生产/不build。下一片须真实发现→阅读→存读闭环，不以展示flag或“内容待整理”当完整阅读玩法；具体生产职责待本候选收口裁定。

- **实际候选已导出、前检仍在进行：** main报告且PM独立核验`.1` identity/版本/bundle/四载荷/ZIP CRC/严格签名通过，PCK `054f3947cf46c411ce1498f91e1cbe82edbd11eb4992654bbbdd7ec6b1835183`，ZIP `eea012845964617aa173f0429c7cc69a1a87f7b091b5121b2ca2eb36e258a928`，源4187/371输入与af库保持。resource-abi已过，Museum Art合同原55检查5失败保留；架构实读原观察和冻结f1009参考，五项尺寸/RGBA逐值全相等，已授main仅修cache比较器的JSON浮点/整数Dictionary相等边界，同包单stage复验，不改golden/生产/重导，绿前不预报通过。QA runner5dbd/scriptb3bd与依赖manifest1fcea481已静态核收，四继承源均核对169提交内容；QA报告实际PCK headless check-only exit0无诊断，仅解析，窗口尚未开始。

- **候选八项前检已过，QA唯一窗口现已生效：** 架构逐读8个verified/result、实算原stage.log hash并核markers：resource96/0、合同v2 55/0、类别114/0、UI81/0与DTO66/0（实际PCK字体2de5）、Main159/0且mapped108/unmapped0、图标441/0、自然marker126/0并最终cleanup127/0；全部exit0无诊断、同054f PCK、源包及保护文件稳定。identity SHA `fb6d74ae527401bb043958f9126a51c46f828f77e8a600e8c357a51fdd2db494`，路径根`.cache/museum-delivery-prep-20261111/build-museum-20261111.1/package-identity.json`；证据相邻`actual-pck-20261111.1`。原合同55/5与原比较器保留，修仅22fb cache比较器，包未改。QA自动窗口门槛已实满足，立即核无冲突后接唯一前台执行1fcea manifest；main仅收索引不再开game。此刻仍未声称QA运行/可读性/OS存读通过，更未安装/merge。

- **正式交付连续授权（以QA图审通过为执行条件）：** 总负责人已据用户既有继续迭代/测试后合并上传与更新正式版授权确定发布顺序。QA明确27原图所测通过且无新缺陷后，main自动获得唯一正式导包/必要窗口并连续执行，无需再问用户：固定4187生产/371输入/af，正式20261111.2、`潮间带·海风新章`、bundle`local.midofchaos.rebuild`、原`MidOfChaos-Godot-sample` profile；用既有工具在新输出隔离导出，候选.1保留。完整PCK entry路径/内容及有效配置精确比较，仅允许实际证明的profile差异；若Main.scn生成nodeID不同，必须对本轮两包逐字+解码完整bundled字段证明唯一非语义差异，不沿旧offset/整scene/UID白名单，任何意外资源变化停对应gate。比较成立后只跑正式资源96/合同55/类别114/UI81+DTO66实际字体与必要Main退出，不重已验自然链/Core/27图矩阵。
- **安装、Git与窗口限制：** 正式前检通过后新建时间戳备份并核.9 App/ZIP/真实槽音频存在性与hash，沿原staging/完整inventory/签名/rename回滚结构安装正式App+ZIP；安装后独占短launcher窗口，用明确隔离测试槽与音频override，校正式默认路径与实际installed身份/启动退出，绝不触碰真实档。失败保红/原包/备份，交原owner窄修。通过后只纳最终发布记录及架构提供的最新固定agent副本为docs-only后继，精确push/PR16ready/检查CI与scope/期望head merge/远端SHA核验，根仅安全fast-forward并匹配af库；根agent单写与原未跟踪证据继续保护，必须先收架构最新固定副本及hash并确认根未再变化，不自行丢弃根agent修改。新书页/音乐不纳此片，不冒原生输入/真人体验或完整游戏目标完成。

- **QA实际窗口与27原图已核收，正式连续授权条件满足：** 同054f候选writer PID92721 251/0、96.78秒，Main保存退出；独立reader PID92931 27/0、17.29秒，真实continue校artifact170/矿物222已藏与逐槽库存品质后正常离馆；两个exit0无诊断，槽SHA `200569fbfc5429103bcb05c1bedbbb3af1348dd5d40ec74970b0abb23c9e1413` 读后不变，包/测试依赖/正式三保护稳定，窗口已释放。QA明确27原图全逐张通过所测目标，三尺寸门提示/开石/两柜预览结果与末项可见，文物第14格普通/矿物第16格普通匹配DTO。文物柜末项稀有标本ID14滚动1271=1595−324，矿物柜末项矿物53 ID246滚动1213=1537−324；实际短描述无溢出，未证明长描述滚动。自然捐后已无第二份，已藏+按钮禁用但拒因为not_owned，不冒持第二份already_donated分支（后者保独立fixture范围）。程序输入非OS原生/真人；编号/类别图非独立命名53图。main现立即获唯一正式导包/必要短窗口连续执行，不等QA报告排版或用户再确认，最终发布成功仍待后续实际证据。

### 2026-11-11 下班收口历史（已被上方本次恢复覆盖）

用户在项目总负责人会话最新指令为“我要下班了，push到github”。立即停止新增迭代、测试、构建、导包、图形窗口与安装；已在运行的有限任务只收当前结果并退出。仅允许保存自有源码/测试/证据、必要身份核验、提交与GitHub备份。恢复开发须等用户后续明确恢复，完整§6目标未完成。

- **唯一GitHub集成者main：** `museum-release-v1-20261111` / `codex/museum-release-v1-20261111` 形成开发检查点并push，可建draft PR；不合入main、不更新安装、不同步根生产。架构唯一提供本agent固定副本，main核hash后纳入，其他owner不改根agent、不重复集成push。根现main03a858及原未跟踪证据全部保留，禁止reset/clean/批量stage。
- **已核收源码：** Core941/几何5c0、最终backend9c22+af821库、UIa9da、client169及Art1a+类别483。main当前已静态接收至ac83a7b（c8c并集+483）；最终checkpoint SHA与远端精确匹配以main收尾回执/PR为准，本文不预写上传成功。
- **已验范围：** Core存档46/0、save11 864/0；捐赠898/开石116保其明确旧snapshot复用；新基座Debug/Release各126/0。后端正式partial41/0、freshBridge正常文物31/0、几何574/0；UI81/0+最终记录DTO66/0；client正式partial Main159/0、正常文物/潮石/开石/两柜捐赠126/0（同Main实例保存重载）；独立后端G2–G4 84/0、Main G1 31/0。原红与各自范围/源库绑定保留，不冒整游戏无bug或包/真人验收。
- **类别图收尾：** 483只给显示161..213的53条文物共用类别标签，源码/ctex-only小资源包各114/0已核，原55及双钩像素保持；不是53独特造型。停工时client后继eaf9ba53f3e02354e5033d443d91b9aa4f4ebd07已本地提交，架构实读原日志`MUSEUM_ICONS_MAIN checks=441 failures=0`与108行/53共享图hash标记；仅接收既有有限执行结果/固定输入交接并push，不再新跑。是否纳入最终检查点由main精确核职责增量与回执记录。
- **尚未完成、不得推进：** 20261111.1只有静态候选身份/包适配准备，未导完整App/PCK、未开实际包图形窗口、未做保存退出后新OS进程继续/出门、未安装或正式发布。安装版仍20261110.9。所有本轮包内UI/Main/图标stage都只是准备，原最小资源PCK不等于完整候选。QA正常路线和保护预算仅准备，53独立造型/完整图鉴以及其他§6功能仍未完成。
- **备份与后续恢复点：** 各owner仅推被分配的自有codex分支并用ls-remote核精确SHA；旧测试树f84/ea1只备份自有测试，不整体合游戏。QA/音频及其他未验证WIP按各自分支单列，不混本片。原失败日志、cache、原图、真实存档与未跟踪资料保留。恢复时先读最终开发检查点/冻结manifest，再从实际候选包前检与QA未完项接续，不重复已验无关矩阵。
- **Goal状态：** 本架构聊天Goal工具当前已为paused，保持暂停；各会话完成必要下班备份后暂停自身Goal，不标complete。

### 11月11日开发过程摘要（以下推进许可已被上方下班停止覆盖）

#### 停工前执行摘要（2026-11-11；保留来源与依赖，非继续授权）

以下为下班前的执行快照，现已暂停；原接口、失败和验证证据保留，不代表继续工作许可。当前只按上方下班收口执行。

- **基线与边界：** 根main03a858、已安装20261110.9为上一交付。根agent架构唯一写，各owner只写已分配工作树；完整游戏目标继续。本轮无图形窗口/完整包/安装授权。
- **Core/planner现在可执行：** 941b1da已冻结核收，原save红已修，不再等待Core批准。几何后继5c0f346d88661e2f578a4508dc9d7219453f1073（父941）已核收：4源/19输入/54证据hash匹配、clean、Debug/Release各126/0，256动物输出旧新相同；SharedBuildingBases从5到7，旧五项不变；Museum(-19,+19,-12,-3)、Smith(-24.5,+18.5,-12,-3)相对原门点。planner源码已冻结交world消费，不再等批准；Native CanWalk/Path不变，无新迁移。
- **后端/world已最终核收：** 9c22ba64760672457cd8143b38592ed635f3438e（be630领域+5c0几何）/库af8214281e35390acecac3b7754caa524d02db24f336e033a31788ac56fcf45c / Core archive8a11b8900c54b490ae3f649f1e1238fe18445945fde0e9b2346c08a8a56bb63c固定，`.cache/museum-final-frozen/manifest.json` SHA217e2f4c7cb5f7a90b55fd12f3ee320cda87ae50b2ff35a9a7d07416144e5723。架构实核349源码disk/commit、28引用hash、clean；正式museum_partial各stage exit0/诊断空，领域41/0、正常现代文物→捐赠→馆内保存freshBridge重开出门31/0、几何574/0。同body旧库702/12红保留，采样点数随安全路线变化，非削断言。新库已消除前置几何等待，world保持源码/库/13DTO冻结；be630/4d3与旧28仅历史前置层。内部直接步出未单验、普通矿物正常获得链未验明确保留，不冒全客户端/实窗/PCK。
- **UI/client/art现在可执行：** UI最终a9da8d3baaae21bbd6b3e25d622aa7528bd8b524已核收（完整9967→5dcf→a0f8→a9da），handoff SHA5351f0c3dafdcce5115919293b09ee88744185e46cdfd797680527c98834d98c；架构核3源码disk/commit、3日志、9c22最终13DTO及clean，合成81/0/记录DTO66/0。已交client消费最终测试；孤立UI无icon provider，不冒图标呈现，联合Main/Art与实际包另验。client现已明确获最终Core/Bridge/匹配库+UIa0f8/Art1a联合Main/WorldView与正式partial入口运行，负责普通潮石获得→Smith开石→矿物捐赠及QA有界路线，不可fixture冒正常获取。Art1a3643b资源冻结保持；scale/anchor若变须重核基座。
- **独立/体验/发布当前权限：** tester后端G2–G4已核收84/0、110公共移动步、exit0 clean/stable，verification SHAa4c955bc4d07f57fbad024901a283b26a71ab015ffb42cd2111af88d1ecc78dc；架构核42引用+3日志及349源码前后/私归档清单一致，限fixture起点的容量revision/真实变化freshBridge存读坏档/开石失败不误升级。G1已核收31/0两组、exit0 clean/stable，verification SHAeba0bcdb26fdcc815ae59b3adfd3564dc8857eda2091cd77508208f3f1b9bbbb；架构核40引用/log、363源/私归档与365运行清单起止同，实际Main首堆品质/数量、明确ID按钮提交、总N含legacy与分柜计数及缺货不fallback。固定169+Art1a，图标排除，后继纯Art精确差分可复用，不重31/84/正常链。QA备固定实际包路线，尚无窗口；正常链末体力20已获潮石后可继续不耗体的安全步行/开石/捐赠，停止继续耗体采集与健康危险立即停止分开，禁止全局<=20误截链；已有材料即停采集，各阶段按client冻结轨迹留Main退出/新OS进程恢复出门预算。main发布树c8c7faf7d080f87dc6ef5ec3d64057fc39bf8206已静态整合后端9c22+Art1a+UIa9da+client169及匹配af库，架构核HEAD/clean；main记366组合输入一致，未运行/import。G1已过，待类别图后继与client图标定向冻结后首次候选；main可静态准备20261111.1/profile candidate-museum-20261111-1/独立输出，不整文件覆盖、不提前导包；待客户端联合、必要独立与前检后另授唯一候选导包/图形。当前无人持有图形前台。

- **client联合候选已核收：** 169bf229036097c0e1da2af123cf677a60ce9338/handoff SHAfa2f4e6a8a25907fe003894f0cf4bca67dc210b7c623d2609ee873f9e4daf60b，架构核8绑定disk/git、8日志、6fixture、13DTO与363起止快照一致。正式museum_partial Main159/0、正常全链126/0；seed20261106正常等minute370后首杆artifact170，矿洞1层7岩+2层5岩得Geo1→Smith矿物222→矿柜捐献，1162walk/134cast步、末HP100/stamina20、08:12，headless墙钟7.14秒。Main保存重载为同实例，实际包新OS进程恢复仍QA后续。当前108图标55有/53空单列，类别图修后只受影响重验。
- **文物类别图后继已核收：** 新art树4833436f94e16ed43c62fcbb6360e53d9bb03a4d/父1a，manifest SHA5322db42ef2bd172334eb957869b46a02849a9a866643f00d519f529bde8192f。架构亲看contact并核5源disk/commit、ctex7f8a/PCKdfcde及clean，源码与ctex-only最小包各114/0。Art.item仅161..213两行精确类别fallback，旧55映射/双钩像素及范围外null保持；实际图27×24（高24保比例），RGBA8 SHA48c32caa271db7dfa910237437ba26fdcfc48a9c613f14509b6be7bc877ce937。53共享类别标签不冒个体造型，独立造型/完整命名图鉴仍全Goal待办。client现授精确消费后只验108实际UI条目/53类别/旧55pixel/边界与必要退出、正式本模块注册，不重正常126/Core/ABI/独立84/31；main可静态接收并准备新资源PCK专项。待client最小冻结即安排首次.1候选，当前尚无完整包/图形授权。

#### 11月11日过程快照与详细合同（按形成时序保留，旧等待不再生效）

**当前已交付基线与恢复：** 用户已在总调度及主程序会话显式恢复完整Goal并要求继续；2026-11-10下班停止撤销。架构现场核根main `03a8582624aa82c3c7ba9af9bf7098dc157871ee`、tracked clean，PR15合并/已装20261110.9及6c1ac7 PCK为上一轮已交付成果；旧Git短冻已结束，下面f5/pending/旧窗口锁均是历史。完整§6继续，不能局部完成冒完整Goal；不重建或擅改其他会话Goal状态。根agent仍架构唯一写，根生产不直接改，不运行根/旧库或重验已交付v3。

**本轮优先：收集与标本屋完整可玩闭环。** 产品负责人已明确从钓鱼宝箱文物编号接到真实收集用途：迁移现有Core文物53/矿物53分柜、捐献/阶梯奖励/存读语义与普通获得/可达交互；不能仅重命名文物30，不凭空造新Museum场景，不缩减其他§6范围。未合npc-town-batch2及其他WIP保留，不混入本片或整体覆盖。

**当前只读分工与预留锁：** main只读Godot场景可达/query/interact/UI/Main/WorldView缺口与正常获得路线；planner只读Core捐献、扣库存、拒绝/奖励幂等、计数与save规则；world只读既有名称/描述/来源/真实用途与图标。三方先交实际文件函数与最小建议，生产写锁待架构定唯一契约后立即下发，其他角色不默认继承旧v3生产锁。main可建预留 `museum-release-v1-20261111` / `codex/museum-release-v1-20261111`、base03a858仅clean树/静态cache，不build/import/export。当前无图形前台持有人、无人获授窗口。作者冻结→独立受影响验证→唯一候选实际包验收→正式交付，范围对应，不重无关矩阵。

**博物馆生产单写锁（11月11日，覆盖前述只读阶段）：** 全部新树base `03a858`、分支`codex/`同名；先核status，不切共享根。planner独占`museum-core-v1-20261111`的World.hpp/World.cpp博物馆typed纯预览/事务与museum存档合法性、必要WorldPlay计数、自有Native测试/CMake本模块。world独占`museum-backend-v1-20261111`的Bridge hpp/cpp/Museum场景支持/方法与DTO、自有测试/注册及最终完整freshABI，Core只消费planner冻结。UI独占`museum-ui-v1-20261111` SampleUI博物馆面板/自有UI测试；client独占`museum-client-v1-20261111` Main博物馆路由+WorldView本馆渲染/自有Main测试，Art/资源不改。美术预留`museum-art-v1-20261111` Art.gd映射/必要原创资源/import/来源与专项，现先实据定资产规格不生产。main最终`museum-release-v1-20261111`仅独立消费各冻源。UI/client可先无接口假定的结构/缓存准备，精确DTO由world快速交架构定版；运行新ABI必须等匹配fresh库，无任何图形或完整包授权。根agent仍架构单写，其他原角色不继承旧锁。

**Core接口合同已定：** enum MuseumDonationCode包含Ready/Donated/InvalidCabinet/InvalidItem/WrongCabinet/NotOwned/AlreadyDonated/CabinetFull/RewardInventoryFull；public `PreviewMuseumDonation(int cabinet,ItemId item) const` 与 `DonateMuseum(int cabinet,ItemId item)`，新cabinet仅0/1。Preview含code/cabinet/item、consume_slot/consume_count_before/consume_quality/consume_day、reward_item/reward_count、total_before/artifacts_before/minerals_before；Result含code/实际preview事实/total_after/artifacts_after/minerals_after/xp_delta（成功8失败0）。按明确ItemId捐一种，实际扣inv首同ID堆1份，UI显示实际槽/品质，不伪装指定堆捐赠；旧TryDonateMuseum的hotbar/首匹配fallback、cabinet all与原中文保留，共享内部inv staging与commit而不临时改hotbar/全局TakeItem。总奖依museumN（含Starfish/RareSpecimen），53+53计数另列；5/10/20/40/80捐入当次给奖，不显示历史阈值可再领。仅当前候选复制必要inv数组模拟奖励，不复制World或为106条每帧模拟。Bridge绑定菜单临时revision/完整库存与museum指纹，提交重比变化拒stale；上下文、位置、柜与busy现场核，new/load/close失效，无新save/globaltoken。

**读档不变量验证与修补获授：** planner静态发现museum记录只做全物品范围校验，重复ID/Clam可能被接纳（当前未实测）。先合法S11仅改museum记录复现，再增标本白名单（53+53及两旧标本）与唯一性校验；异常档明确拒绝且保原World，不静默删重/迁移/补奖、不改格式。合法历史收藏兼容，原失败证据保留。用户实际自然文物30获得链可复用旧QA种子/步骤但新并集须重新正常实跑；全106/阈值边界fixture另列，不冒正常获得全收藏。

**正常矿物获得链窄扩（PM产品已确认）：** Core已有TrySmelt Geode分支但Godot未接，因此仅开矿物柜不算完整正常可玩。planner同树授把旧Geode分支抽共享typed `OpenGeode()`，GeodeOpenCode Opened/NotOwned/InventoryFull、result code/item/message；新显式开一块只耗Geode1，保seed/AbsDay/forageCount局部RNG、未持有未捐矿物优先、53齐后原矿料fallback、MiningXP6与失败库存回滚。旧TrySmelt仍保Crystal5/Gold5/Iron4/Copper3矿锭优先后共享开石，不改旧行为。world扩已有Smith场景/key/name/load/door/exit/铁砧data/typed调用，当前Scene/Query/距离/busy校验；绝不调用Act(SmithAnvil)的失败后升级fallback。UI最小明确开一块/消耗1/可能类别/取消，查询与打开不生成随机结果；client加Smith渲染与typed路由。整锻造/工具升级/NPC后续保留，不任意地点开石。InteriorAnvil以Core当前(80,48)投影为准，不采用简报误写坐标。

**美术实际生产获授：** `museum-art-v1-20261111`唯一Art.gd/新资源/import/来源/资源测试；building('museum') native高88、门脚底x0.5，两柜museum_case(0/1) native高约46（非法null），形状分别器皿/矿晶不只靠颜色、不假装已捐内容。保旧映射，只另补必要building('smith')/anvil()复用或同风格素材，不做106种新图；WorldView由client按Bridge实际坐标/manifest尺寸消费，不重写Core碰撞。允许自树headless import专项、无图形/完整包。

**读档旧源红已实测：** planner原03a858完整合法S11仅替museum行，重复ID与Clam均Load accepted=1；原test_museum_save 36检查8失败含拒绝前活World/覆盖保存保护，cache museum-core-audit-20261111/save-before-fix.log及red-fixtures保留。先前静态推导现已有最小复现，修后须同测转绿及正常旧档兼容，不报未运行成果。

**Bridge/UI/Main协议v1已冻结可并行实现：** 架构实读world `museum-backend-v1-20261111/.cache/museum-content-audit-20261111/bridge-contract-proposed.md`批准其字段，补充如下（文件草案名不代表等待批准）：interact在柜返回kind museum/cabinet/data，`museum_data(selected_item_id:int64)`（-1未选）、`museum_donate(item_id,revision)`、`museum_close()`；铁砧interact仅开kind geode/data，`geode_data()`/`open_geode()`。donate/open结果kind固定museum_result/geode_result、ok/code/message/data；成功/普通拒绝/stale均给权威页面，context失效data.ok=false须关模态按现notice报因。museum data字段cabinet/cabinet_name/revision/artifact_count/artifact_total53/mineral_count/mineral_total53/total_count/milestones/entries/selected；entries每柜53及文物柜额外两legacy，item_id/category/name/description/icon/owned_count/donated；selected仅该项Core预览、consume_slot/count_before/quality/day及新增consume_quality_name、奖励item/name/count、code/can_donate/reason_message。milestone reached只表示进度非可重复领奖。revision同时绑定柜/selectedID/完整库存与馆藏，A预览不可交B；close/new/load失效，溢出failclosed。geode须本次明确打开的临时上下文，关闭后同位置旧open也not_open。

UI方法固定open_museum(data)/update_museum(data,message="")/open_geode(data)/update_geode(data,message="")；command固定museum_select {item_id}（Main只读query/update）、museum_donate {item_id,revision}、museum_close {}、open_geode {}、geode_close {}。槽0基仅显示+1，token原样回传；普通失败保有效选择，关闭沿既有close_interaction并幂等，不加每帧106列表查询。UI按固定协议可直接实现，无需等功能结果；真实DTO/ABI验收另计。client Main室内音景列表同时加museum/smith复用原室内曲/空ambience，不改Director/新试听曲目。

**独立与体验准备已分派：** tester仅准备删重关键组（stale/首堆/奖励容量/坏档拒绝与合法跨新Bridge恢复/OpenGeode不误升级），完整作者冻结后才独立运行；QA仅备自然钓鱼文物30+矿洞潮石/Smith开石→两柜捐献→保存新进程恢复/正常出门与三尺寸可读性路线。两者当前无窗口/无新ABI运行；图形待固定候选与前检后架构授唯一窗口。普通获得与106/阈值fixture分开，所有源/ABI/包身份固定，不复跑无关v3矩阵。

**QA正常路线准备已核收（尚未运行）：** 架构实读体验树 `.cache/museum-player-acceptance-prep-20261111/route-plan.md`（SHA256 12c0f38085be7587d887f9d883c052d280c8b30062c29ae7cd96ace944424354）。自然文物/潮石→开石→两柜捐赠→实际Main保存退出→新OS进程继续读回/出门；实际末项可见及滚动值/原图，真实短文不冒长文滚到底，夹具另列。执行前需client冻结联合源公开交互证明最短正常获取路线并给seed/步骤/有界次数步数墙钟与健康体力条件，QA固定实包重放，不在唯一窗口盲刷。功能全链1280一次、仅代表受影响布局三尺寸，不把全部动作重复乘3；当前仍无新ABI/窗口授权。

**美术候选资源层初核（尚未冻结）：** 架构已亲看art树museum-review/contact.png，并实读新增Art14行/实际接口preview和23/0日志：Museum86×88、Smith95×88、文物柜36×46/矿物柜34×46、铁砧29×30，两空柜类别牌形状不同、不冒已捐物。Smith门非严格居中，原owner须量实际native门槛中心/框/anchor并写manifest；client使用现WorldView._add_object第五anchor参数锚到真实Core门点，不改Core坐标、不加位置算法。固定五接口RGBA8像素/宽高JSON交main包适配，当前口述候选hash不能代替最终commit/manifest/最小PCK，真实场景三尺寸仍未验。

**独立验证分批准备：** tester已准备最多4组，最终按作者冻结覆盖删重；G2库存其他槽交换使首同ID堆/奖励容量变化后旧revision拒绝，G3同坏档拒绝+真实变化后freshBridge存读，G4显式开石及失败不能落Act升级，可在完整Core/Bridge冻结与freshABI匹配并获架构放行后先做后端组，不必等美术。G1真实UI/Main首槽品质/总N接线另等联合固定，分别标scope，不用后端绿替UI并集。当前只准备，Core save报告仍4红未冻，不放ABI/功能运行；完整作者提交后再按实际证据解锁。

**Art已最终冻结核收：** `1a3643b3c68e8c926d53e99ef48a41712765e80b`/parent03，架构实读manifest SHA201baef63346f78fdcefcb1efc449ae0e455e4b7ed05646b26e81adfe032fad4，实核13 tracked源hash/clean与原Art去新增14行逐字保持，已亲看contact。source23/0、ctex-only无raw PNG最小PCK23/0（72b9548df8348a7f57db1320b80130c5905e9b6102668fbf2ffcb3f4db009cba）仅资源层。texture-reference.json SHA f1009f461998f4dcf03512fce8848880a7f4695b05de75714aa4aa74f3ff40fc可固定复制给main包适配；client获精确消费13文件。Museum门槛底行[32,87,22,1]/中心43/86=.5，Smith[41,87,21,1]/中心51.5/95=.5421052631578948，底88；仅门槛单行非整门框，使用已有anchor绘制对齐Core，无坐标改动。实际场景/窗口/可达性仍未验。

**Core Debug3实读通过但冻结前范围回归被架构拦下：** 已读debug-test-3原日志save36/0、donation898/0、geode116/0；Save仅加专用ValidMuseumCollection范围合约符合。架构实读diff发现LoadInPlace删除原SavedItem(id)，直接cast到ItemId:uint16_t再判specimen，65542/-65530可能截成Starfish6；静态路径已明确，已授planner当前修版完整S11正负越界样本留红，再恢复cast前原始范围校验+现specimen/去重同测转绿，原Debug3及中间红保留。不取此在研源构交付ABI，Release和固定commit仍待最终回执。

**发布树仅美术增量已接收（静态）：** main museum-release-v1-20261111现HEAD83d73b083abdfa3d2d25a674fbb643de4cfdcfe9，架构现场核tracked clean/13文件增量并实读stage spec，固定received/art-1a3643b manifest/ref与copy_input/dependency已绑定；脚本8f13ab29保持，运行状态明确等最终Core/Bridge及联合源冻结。没有复制新ABI/运行/import/完整包或安装；不因本接收解除Core原始整数cast前范围回归阻塞。

**收藏列表可用性窄修已授UI原owner：** PM指出owned_count未展示，架构实读当前update_museum确认。museum-ui-v1原锁追加列表/详情权威持有数，合法正owned_count且donated明确false的条目稳定置前、其他保持原顺序全量可查；按item_id保持选中与metadata/原revision，捐后重排不能沿旧行号串ID。不据持有推可捐，仍依Core selected preview完整字段，不新增自动选择/query/donate；缺数量明确不可用不伪0。追加后段ID有货首屏可见/同组稳定/53与55全列表末项/刷新重排不串ID与命令不增定向UI验证；候选9967非最终冻，后继连真实DTO再冻结。Main接口不变无需排序补偿。

**正式验证入口新增单写锁：** planner原CMake三Native museum_save/donation/geode注册；world唯一verify_sample.sh与verify_unified_backend.py本模块，client唯一verify_unified_client.py纳本模块UI/真实DTO/Art/Main与正常路线（UI/art供脚本env/markers不并写工具）。默认正式入口必须实际纳入新增项，museum-only同实现标museum_partial；quick跳长路线需not_run明确，不称full。fixture/真实DTO只用最终同Core archive/冻结头/匹配Bridge在隔离output生成并hash，不依赖作者可变cache/玩家档；严格退出/marker/诊断。可分纯工具后继、不拖生产冻结或为工具重导，不重无关全矩阵。实际PCK字体保包内资源绑定。

**Core最终冻结已核收，world完整freshABI已放行（覆盖前述阻塞）：** 941b1da080160e959bca897df776845700599ccc/单父03，handoff SHAfe304be114e18e5ec0e4c9a886bbea7ec46706dabd86bb55e303d3962abe2611。架构实核6源/24 Native输入/116证据hash、tracked clean，实读范围回归46/4→Debug与Release46/0、Release save11 864/0，确认Load SavedItem在所有ItemId cast前。原duplicate/Clam36/8与截断新红保留；正常S11/legacy8全108允许种类兼容。此前完整Release5/5 donation898/geode116/catalog等保其明确snapshot；最终仅Load原始range条件及save新增断言变，按影响重跑save/save11，不称最终整套重跑。world现获精确消费6文件并全fresh Core+Bridge、定向实际Bridge及正式partial入口运行，before/after源/hash及archive/library绑定；不得用旧451/旧对象，无图形/完整包。固定实际DTO先交UI，后端冻结后tester另授G2–G4，真实Main/UI联合仍后续。

**真实获得与UI后继状态：** 普通获得链验收为53现代文物中实际取得任一ID并记录/捐献，旧文物30仅历史路线线索；不能以普通鱼/矿物/legacy代替，也不为固定30盲刷或造物。UI后继5dcf618e（父9967）仅SampleUI/专项，作者报合成81/0、持有前置/全条目/按ID保选择；尚待同fresh库真实DTO，不作为最终冻或实际三尺寸可读性通过。world先交同库身份/源指纹/实际DTO供展示并行，正常路线交client整理有界步骤。

**新建筑共享阻挡缺口进入本片门槛：** main只读发现、架构实读backend World.cpp SharedBuildingBases确仅旧五项，新Museum/Smith尚无该共享基座阻挡；运行穿透尚待world现fresh库合法ground/公开移动红复现，不以正常E进屋替代实体移动验证。world只复现/保存当前ABI与DTO，不抢Core写；art与client只读量冻结贴图、实际scale/anchor对应地面实体基座相对门点bounds，不用整屋顶包围盒、不改门点；planner为唯一Core owner准备941后继及相关测试，确定bounds经架构裁定再最小加两项，保旧五项和Native CanWalk语义，不加GDScript第二碰撞。须核门前可达、斜切/寻路、旧档内部脱出与同表动物reserve影响；最终生产冻结/独立/路线需匹配后继freshABI，现41专项报告不冒最终碰撞验收。当前仍无图形/完整包授权。

**两新基座最小后继已裁定获授：** 架构实读art building-footprint-proposal及client WorldView SHA9b43b4187db4811e8eade0c50a3943a14ae44ce2f806786a6459b60017b4c88e的_add_object/_paint_object/_snap。当前max64×44、native高88均scale0.5；Museum相对原门点bounds=(-19,+19,-12,-3)，Smith=(-24.5,+18.5,-12,-3)。Smith首报[-25,+18]错误已由art更正，架构独立核绝对472−25.75=446.25按半格round至446.5，再加alpha[2,88)×0.5；不得对负偏移先snap。横界来自贴图基座，纵深[-12,-3]是沿旧建筑约定，不冒实测深度/可达性。planner现在获941原树后继仅共享表/声明5→7与自有定向测试，旧五项逐值/顺序保持、原门点不改；world收到冻结增量即可精确消费fresh全Core+Bridge并验键盘/斜切/path/门前/内部步出/旧档恢复。已有can_traverse/load安全点逻辑读同表，无需第二碰撞或迁移。原41/normal28保前置源库范围，不冒后继执行；最终独立与实包仅绑定几何后继fresh库，后继须重放受影响正常IsArtifact获得/行走进出馆/屋内保存freshBridge恢复与几何负面探针，不硬编码文物1或30，不重无关领域矩阵；client若改scale/anchor须重核几何。

### 2026-11-10 交付与排期历史（以下均服从11月11日当前锁）

**最新正式交付（2026-11-10）：起钓前提示版20261110.9已实际安装并受控启动通过；GitHub发布正在收口。** App `/Users/jiangzhiwei/Applications/潮间带·海风新章.app` 及同名ZIP；生产源c8ea2a254050131bdd2dfaae9d8ee5ed02997d6f，PCK6c1ac73f6935b3a5ed2c6c0861338da0c59defb96fc474ac4b7a2a01760bb9f0，ZIP10d7d6f0a4e0517b7627e2def9da1453884625cd0ba9bc918e814e51837a8b10。架构实核安装Info.plist/PCK/ZIP，实读installed-launcher-smoke/verified.json：实际Intertidal→包内Main 4/0、exit0、严格签名0、真实512.941ms清理/streams空/director关/包不变；headless/Dummy私有override，非OS/真人/设备听感。正式slot/audio前后均不存在，未读写玩家档；install-result启动pending仅安装阶段历史，由本smoke回执取代。

**当前Git发布短冻结：** main唯一 `fishing-precast-publish-v3-20261110` / codex同名、basec8ea，只消费a8ea工具注册后继及交付文档/本架构冻结agent；已验生产保持，不为文档重导包。根此刻main f5ba030/raw659，尚非合v3；架构agent交固定副本后短冻至merge/root同步回执。main已获用户Git合并上传授权，执行push/PR/merge，根只在保存此已消费agent后安全ff并逐hash保1485未跟踪证据，旧raw659另备后换匹配451、核24CoreBridge及生产绑定，不运行根、不reset/clean/换共享分支。Git状态须最终固定远端SHA核后另报，不提前写已合并；完整游戏目标仍未完成。

**当前可恢复备份：** 本次替换前实际.6 App/ZIP已独立存 `/Users/jiangzhiwei/Applications/潮间带备份/20261110-起钓提示版升级前-172748`，原件original-app-moved.app/original-zip-moved.zip。架构实核版本.6、PCK1a544db2及ZIPd5f87614等于旧正式；不是历史161351的.3备份。正式.9与候选.8实际157资源精确对照仅profile和Main.scn499–502本次node359702511→774946907，余raw/Bundled/69UID/18配置值同，必要资源105/UI117/Main字体与退出17/profile157clean；QA.8六图34/0、.7七阶段109/0、独立45/0分别保范围，不把程序输入冒真人验收。

**.8六图视觉已通过，正式.9交付放行：** QA .cache/fishing-precast-font-window-20261110/review.md逐6原图接受，正常新档有/无饵×三尺寸34/0、exit0无诊断/包依赖稳定/window_released，字更清楚且不挡HUD/E/快捷栏。架构实读report/run并亲看960两图，普通说明自然两行完整、无饵完整。仅本次两状态字号复查，旧.7七阶段109/独立45保各自范围，非OS/真人。main现获同c8ea生产导正式20261110.9/sample、精确.8→正式资源/本次元数据比较、必要字体资源与退出/签名ZIP；绿后自动新timestamp备当前.6 App+ZIP并校验/保护正式slot音频，安装与实际launcher受控验证，随后Git发布收口。当前放行不当已安装，agent最终发布短冻待真实安装回执。

**.8包受影响前检已核，QA唯一六图短窗已授：** source c8ea2a254050131bdd2dfaae9d8ee5ed02997d6f/PCK72d4270ca991eacd9b4755dbe38a8ef32ea1df8fe4b2c16295748e1c3f68ac9c，ZIP5769ddd97c1e8cd3b2efdbf41074ed7fed3e2f72723675e069fcb45f25aac550。架构实读targeted-font-handoff SHA5ec46039399639349168c8450916c7fc5dfed3c9ad9541d22333d5f69a2beb4d并核5stage hash/exit0/无诊断/源包及保护文件稳定：资源105/UI117/实际Main16+y350与退出17（1085.651ms）/profile157。旧字体ENV缺失ERROR留存，新stage取实际包FontFile.data核SHA后117clean，不过滤原红。精确.7→.8仅UI.gdc/profile字段/Main.scn675字节499–502 node1940710152→359702511，其余raw/Bundled、69UID、Native签名相同。QA现在唯一前台仅正常新档有/无饵三尺寸6帧，结束释放逐原图审；main正式.9静态准备，已装.6保持。

**字号修订已冻结核收，.8候选导出获授：** UI152eb5b2c48aabaf5abce6f0daea7a53a81da2b1/parent209e；架构实读2文件diff及handoff-font16.json SHA515e2c641f48059fe546b900c10273ddad116295c3f0b0a100322e6ee9ed1941，核3源/3日志hash与tracked clean。SampleUI768d3f6130154c8fdf307a964b0233a363ffcc48cb37e55677438f4abd2ec610，仅y350与两实际16，原合成105保留并加12检查=117/0，六记录DTO66/0；无动态callback。真实16原3红、已弃动态实验异常保范围，不当最终生产。main唯一新fishing-precast-font-release-v3-20261110/codex同名、base698仅消费152后继，库451固定；获授直接headless导候选20261110.8/profile candidate-precast-v3-20261110-2及受影响UI/资源/退出/profile检查与.7精确差分，当前QA尚无新窗口。正式版本20261110.9待新实际6图绿后沿授权接续。

**字号布局最终裁定（覆盖下条动态展开提议）：** UI实际量测正常16字号面板高190、长文高204，旧y365使长文底569比E提示y566多3。采纳PM静态上移许可，最终仅面板y365→350（上移15），保x/width/min190，两个标签局部actual16；不加resized/动态锚定。正常底540、已测长文底554，须作者原长文/六DTO及新实际字号/上下边界测试和新包六帧证据确认，其余范围不变。

**字号窄修实际量化补充裁定：** UI实测全局_pixel_font_size将请求16量化为12；仅字面12→16无视觉变化。局部实际16的六真实DTO66/0，但原合成六重复长文三尺寸均碰下方E提示（3红）已保留。现授UI仅两标签局部actual16 override，不改全局量化；面板x830/width426/min高190/底边555固定，随内容自然增高仅向上展开，用resized同步位置，保文案/标题/签名/交互。原长文断言不削弱，新增实际字号与长文上界/HUD检查，原105/六DTO66按原义复验；若仍碰上方HUD则带geometry回报，不擅扩范围。

**v3最小窗可读性窄修（当前最高优先，覆盖旧.8正式排期）：** .7实际包正常新档七阶段109/0、21原图逐张复核通过功能/无遮挡，QA已释放窗口；架构实读review并亲看960有饵原图，效果与帮助字偏小。采纳PM产品裁定，本轮由UI唯一在原209e后继只把precast effect/help两处字号12→16，title18/尺寸位置/文案/签名/行为不变，先验长文本及六实际DTO布局；不改Main/Core/Bridge。原698/.7/45独立及109/21图证据固定保留。main获后继消费与新候选20261110.8（正式改为20261110.9），须报独立树/源/包身份，沿用匹配451库且不重Core/45/183/P1整矩阵；实际受影响UI资源/退出过后，QA仅有饵/无饵三尺寸6帧定向可读性和裁切复查，当前尚未授新窗。绿后沿既有用户授权正式profile精确比较、另备当前.6、安装与GitHub交付，无需二次确认；当前已装仍.6。两处字号若引起裁切须带实际证据回架构，不自行扩尺寸/功能范围。

**上一交付检查点（2026-11-10，历史）：选饵与双钩图标版20261110.6已实际安装，受控启动退出通过。** 原路径 `/Users/jiangzhiwei/Applications/潮间带·海风新章.app` 和同名ZIP；正式PCK `1a544db2d9b95c54f76edbc74c3a5ea019c6a7422be7a06f53ae11016986f64c`，ZIP `d5f8761476be70313ea83c60784bb067bd59158ae2c897ed3d2e6e5bee94397e`，生产源8590ee48。旧.3 App+ZIP已独立备份到 `/Users/jiangzhiwei/Applications/潮间带备份/20261110-选饵版升级前-161351`，原件分别original-app-moved.app/original-zip-moved.zip。架构现场核安装Info.plist版本/PCK，并实读根cache fishing-v2-delivery-prep-20261110/installed-launcher-smoke/verified.json：实际Intertidal→包内Main，4/0、exit0、真实514.755ms清理、streams清空/director关闭、包不变/严格签名0。正式slot/audio前后均不存在，未读写真实玩家数据。install-result的startup_pending仅安装阶段历史，最终以smoke verified为准；非OS/真人/设备听感，完整游戏Goal未完成。

**当前主线与v3实施（覆盖下方已结束的短冻记录）：** PR #14已MERGED，架构实际gh/ls-remote核远端main、根main同 `f5ba030294d4143a872a637b7c3d394275622cac`，publish head e08edc3；根tracked clean核后本次更新agent。旧raw87已备份、根库现匹配 `65991a6fb6540704f9537d5be102d96e06c311aed4dd6e7b12bb85930ffffcd3`，1485原未跟踪hash保留/零碰撞、24CoreBridge及331输入匹配；无根运行/重编译声称。v2短冻已解除，正式.6/生产8590/各候选证据固定，完整游戏Goal继续。

**v3最小合同：起钓前非模态下一杆准备提示。** Core新增纯 `PreparedFishingBaitEffectText()` 与原本杆effect共用kind映射，原本杆/终态语义不改；Bridge fishing追加 `prepared_bait_effect_text`（UTF8），沿原prepared名称/该格实际数。snapshot.prompt追加 `is_fishing_precast_target`：本次q为FishSpot、支持场景、当前位置可行走且非active/paused；仅展示上下文，不保证鱼/体力可起钓。不读历史session.spot猜当前目标，不调用begin或推进/RNG作探测。UI读权威prepared显示本格数量/效果/准确选栏途径，终态旧杆不冒next；不加确认/抢焦点/阻E移动。Main复用现有刷新，模态关闭即时一次、选栏交换/最后1份耗尽/load及时更新，仅显示签名变化更新布局，无第二轮每帧snapshot。只读预览不改时间/体力/钱/库存/会话/RNG；不改经济/ID/存档/文物说明。

- **v3独立两组通过，QA唯一实际包短窗已授**：架构实读tester precast-independent-run-20261110/run-0f07qdwh/verification.json SHA8e0c0166f663693d87b5ebdfd020db1d5fd15326caa8400909382d4678d1a23d及原log/result，固定698/e183/451/c9fb，两组45/0、49鱼步34移动步、exit0 clean complete stable。精饵末1奖励占槽/nextNone18→普通所选2/12及后排7换栏、当前q/同签名显隐/活动部分load，有限close+due1/未due0刷新计数；不冒持续profiling/隐藏RNG全证。作者liveHEAD a8ea工具后继导致预启动绑定拒绝已保，随后精确archive698且排除未执行工具，非功能失败。现QA获固定9defcae .7唯一七阶段×三尺寸正常新档窗口；首错停/结束立即释放后逐图核。main只继续formal.8/Git静态准备，待最终视觉结果再执行正式交付，不重导候选。
- **v3 .7实际包必要检查已核，仍待独立门槛**：source698/PCK9defcae63e7f72e4f1b149a246082b0abb3aa1ad2a86970f77df88af81dfaa5a、ZIP2c4e4d9e5697cad82519bdf043017d31d4de9df93bd46ceef889598e1c6db2db，338绑定。架构实读handoff e6ed0ed7并核11个verified hash/run均exit0无诊断/源包及正式保护文件稳定；资源105/profile157、precast live最终28/modal12（原marker27/11与最终清理多1同时严格要求）、旧Main183/quit11/P1 92/17/14/8/early4，早退514.194ms。独立两组仍进行中，QA未开窗；已装.6保持。
- **新专项正式入口注册已核**：a8ea13c5690ee3acc22fa045cfdc70f793438b1d/parent698仅verify_unified_client.py；架构实读diff及handoff b2bcb68c，normal/quick纳两新项，precast-only同实现标precast_partial。实际fixture构建/生成+modal11/live27通过、起止绑定同，非full/quick整套运行。main获授后续发布树消费，不改变698候选源/生产，不为纯工具后继重导。
- **v3联合固定，独立与候选并行获授**：架构实读PM会话原人类消息 `01a1c4ab-71a3-7002-aee1-436bb3ffea17`：“继续把起钓前提示联调完，测试没问题就合并上传 GitHub，更新到正式版。”完整交付已授权，无需二次用户确认。client698fa1d01a4f025194c5686d7cb80a5ca45884ad/handoff e183a45a，架构实核6绑定文件+4日志hash/clean及Main差分；live27/modal11/旧Main183clean，仅fixture程序输入/headless。tester已获删重后2小组执行：精饵末1caught旧6/nextNone18→普通该格2/12（另堆7），实际active部分存档载入隐藏/返回与同签名显隐；静态snapshot调用+子类_refresh计数验证close+due1次/静止未due0次。不重Native11197/P0循环/作者27/旧矩阵。
- main新唯一 `fishing-precast-release-v3-20261110` / codex同名/base698，匹配451，授静态来源热修核对后headless import/export与实际候选定向检查，可与独立测试并行。版本20261110.7/profile `MidOfChaos-Godot-candidate-precast-v3-20261110-1`，输出根cache fishing-precast-delivery-prep-20261110/build-precast-v3-20261110.1。QA先备正常钓点/选栏/模态/离点/活动隐藏及三尺寸HUD遮挡脚本，须独立通过+固定包受影响Main/P1/退出clean后才授图形，当前无窗口。
- client额外获正式verify_unified_client本模块注册锁：生产698保持固定，只test/tool后继纳入新modal11/live27与合法fixture准备，真实正常入口定向证明，保原断言与隔离；不冒full/不重无关全矩阵，纯注册后继可后续消费不重导生产包。安装.6/发布f5保持，最终v3按已授正式profile精确差分/当前.6备份/实际安装启动/GitHub合并与安全同步收口。
- **v3后端与UI已冻，Main联合已解锁**：world5d9f26eebe42f75c7fbb21ea14c29c9e900e7d3a，manifest a7caa672、lib451ddb4bc0de2c4403023a763698da49a9818a71eb10b82c5ed4cbf1eac9557d/core c9fb3100；架构实读Bridge差分/manifest，核产物/6DTO/日志hash与tracked clean，source清单后构记录且与提交比对，无独立首构前指纹。Native11197/precastDTO25/旧bait27零失败限后端。UI末209e4a4879c84460af2159114b15605ccd10aad0（完整cb401+209），handoff d3458270、SampleUI82eb08d4，3源hash/clean已核；固定6记录DTO66/0、合成105/旧204/54/75，仅headless展示非实时Main。client获固定来源与匹配451库实际Main联调，不重稳定v2矩阵；最终作者覆盖/源库冻结后tester删重有限独立，当前无窗口/包授权。
- **v3 Core冻结已核交world**：f6883c486a8d15317f0887e47881d04d8d0e08ec/basef5；handoff0b0dcda5、patch43e14c97及4改文件hash架构实核，tracked clean（两本地Native build目录未跟踪保留，不消费）。纯helper统一kind→rate/text，新增PreparedFishingBaitEffectText只读Prepared，原Selected语义与18/12/6文本保持，无布局/ID/save变。作者Debug/Release各2/2，prepared11197/0+旧bait1321/0，重复读全Save11/临时会话/空槽与query-control后续真实捕获/RNG结果对照；missingAPI编译红非运行红。world已获完整增量并集/freshABI放行；UI cb40142合成105/0+旧204/54/75仅headless候选，真实DTO未验、尚非最终冻结。
- planner唯一Core：新 `fishing-precast-core-v3-20261110` / codex同名，base f5ba030，World.hpp/WorldPlay effect helper与prepared访问器、定向Native测试/CMake本模块段。固定后交world精确消费，不产第二交付ABI。
- world唯一Bridge/最终ABI：新 `fishing-precast-backend-v3-20261110` / codex同名，base f5ba030，仅Bridge DTO/当前q展示门槛/本模块测试注册；Core只消费planner冻结增量。完整头/全部Core+Bridge fresh构建，交sourcehash/库/实际DTO与有限验证，不重v2全矩阵。
- UI唯一SampleUI：新 `fishing-precast-ui-v3-20261110` / codex同名，base f5ba030，非模态预览一次建控件与自有测试；先明确合成DTO、再真实DTO核冻。现有双钩Art保持，不写Main/Core/Bridge，不占图形。
- client唯一Main：既有 `fishing-precast-client-v3-20261110` 私树由fe安全ff f5ba030并保cache后，最小接线/模态关闭刷新/自有Main测试。固定world/UI到后自动消费；旧659不能与新Core头混跑，真实联调绑定完整新ABI。当前不导包/安装/推主线。
- 全角色独立树，不切共享分支/不整文件覆盖、不改他人层；根agent继续架构单写。图形前台当前空闲但未授v3；独立测试在作者冻结后做有限并集验证，当前不重旧231/209/12stage。

**本轮Git发布短冻结（已结束，历史）：** main唯一 `fishing-v2-publish-20261110` / `codex/fishing-v2-publish-20261110`，base8590，仅README/VALIDATION/本轮delivery文档与本次架构冻结agent，不变331已验生产/测试输入及候选/正式源树。根当前main b80、raw87待安全同步，不能把当前根当已合v2。main按授权push/PR/merge、根ff/未跟踪证据校验、旧raw87备份后换匹配659及Core/Bridge输入核对；不跑根或冒根运行验收。架构agent在本冻结副本交接后短冻，至merge/root同步回执再解除；不可旧d180覆盖，保全部历史证据/WIP。第三版客户端仅静态方案，当前交付不夹其生产变更。

**上一交付检查点（2026-11-10，历史）：基础钓鱼版20261110.3已实际安装并完成受控启动退出。** 安装路径 `/Users/jiangzhiwei/Applications/潮间带·海风新章.app`，同名ZIP；正式PCK `8fa1e928ad57f67059aa76336fa8376c01308b2285236b8eca5fc7de9a3878fc`、ZIP `6023dd26ed57ae326e666c5ec96f63b6ca3e320b99743f5ef123d277ae751361`。旧App/ZIP已实际备份到`/Users/jiangzhiwei/Applications/潮间带备份/20261110-钓鱼版升级前-145106`。架构已实读installed-launcher-smoke/verified.json：实际已装Intertidal启动器→包内Main，headless/Dummy隔离override 4/0、exit0、实际516.044ms干净关闭、音频流清空、App身份稳定且严格签名0；正式slot/audio前后均不存在，未读写真实玩家数据。install-result.json仍保安装阶段pending历史，最终启动状态以verified.json为准。不是OS原生输入、真人试玩或设备试听验收，也不是完整游戏Goal完成。

**当前源码基线与下一轮锁（v1收尾已完成）：** PR #13已合并；root main、origin/main均为 `b80eb74c651befd4b837282f5b54fe0b681edf11`，tracked clean核查后由架构师更新本文件。根ignored库已恢复为匹配v1的 `87b02e6ed564a15561ed8961b42e40ab5b647df44cbcffe958bcbff1caa8f3a9`，旧296库及1485份原未跟踪证据已保留；未执行根源码运行，不能称根运行验收。旧发布短冻结已结束；下方1b/296等记录是当时快照。已装20261110.3与其发布源/包固定，v2继续独立工作树，不直接替换已装版。

**v2当前交接与调度：** client `fishing-client-v2-20261110` 固定 `35e53dd2666604b2b6c05aa90632ddf4afbb0b11`，handoff-v2-final.json SHA `149d3545f840baed0b2fb66a215e673c8aa805d86d38989670318ef227456bc8`，架构已实读并核source_hashes全匹配、tracked clean。来源world25a/lib65991、UI593/SampleUI341b、audio ac10599/b1接线，保2671终态修复、e1b正式P1清理/注册及仅客户端Bash兼容修订。作者完整客户端入口23子测通过、自然选饵Main65/0、正式P1 92/17/14/8 clean；旧源睡眠2048/0、九DTO93/0分别保范围。仅headless程序输入，不等于窗口/PCK/OS/设备听感。 总负责人另独立核325输入/9日志SHA/匹配库均一致、所查日志无ERROR/WARNING；架构已实读根 `.cache/coordinator-review-20261110/v2-35e53-handoff-integrity.json`。这是交接完整性证据，不替代独立交互验收或关闭后端原红。

- tester现在独立固定35e53/lib659/Main/UI有限输入与失焦/暂停/存读后held清理、所选堆扣饵/终态提示/音效去重验证；复用已完成231 Native与209 Bridge，不重无关全矩阵，不改生产。
- world现在负责固定25a后端原full-regression警告的有限归因：movement/husbandry资源in-use及ObjectDB，分清测试生命周期与实际产品退出。保存原红；只修自己负责的测试清理/注册时另提交并定向证明，不改Main/UI/压警告；需要生产变化回报架构并交对应owner。client正式P1绿不自动覆盖此原红。
- main独占已建 `fishing-v2-release-prep-20261110` / `codex/fishing-v2-release-prep-20261110`（base b80；静态并集 `fa515e2070147172b690a992a04e5d780b157960` 两父b80/35e53），检查35e53相对已交付b80的来源与热修保持、准备独立profile和候选检查清单；Main唯一终态附近冲突已解决，架构实核Main逐字等于35e53（SHA `0b4f57d97505ff56059c544aca8ef32520c0da10fc38948ab90f94f736219382`）、无未解决冲突，保2671严格通知门槛与typed音效。当前只静态准备，不build/import/export/窗口；架构已实读根 `.cache/fishing-v2-delivery-prep-20261110/preparation-handoff.json` / source-review并核artifact/source hash一致，325交接输入含190运行输入匹配35e53；后继 `fe04153e9452313750fea85dc267da818f372798` 已消费下条5测试维护：相对fa515恰5文件21行新增、无生产差异、P1逐字不变；架构实读preparation-handoff-cleanup.json并核其5份附件hash/clean。原fa515的325全匹配记录保为当时快照，新源仅5测试授权差异。候选导出须先收到上述独立输入结果与后端警告明确结论，不能靠专项通过宣布全回归绿。不得改已有v1发布树或当前安装版。
- 后端退出警告有限归因已核：world测试维护 `874e914e8d31048ccc5867a3db87b097858fcf83`，handoff SHA `5a86042e9bc8fbe40de4082fb02a0b786fffb442d565e1f7a0bcd7ada2a388ce`。架构实读v1/v2同脚本对照，两库均复现movement/husbandry音频残留；shutdown+真实500ms等待派生对照clean。正式6测试/9日志hash核对通过，compat3045/movement1794/husbandry268/farming2386/seasons447/P1 92/17/14/8均零失败无诊断；无生产变。main获授只消费新增5测试清理（P1已与35e53逐字相同），不合整world分支。原full失败保留，未重完整回归、可选Native fixture仍未跑；候选导出尚等tester独立输入结果。
- **v2独立输入已核，候选导出正式放行**：tester HANDOFF SHA `c95a3d73278b8268b94d8976632536491507feb92e3e5bacdd7ebf3af23e749f` / verification `cb525e771aa6b6bebb13f13cbff21a8f1d0fd94a3533272c9518a604ba4d2308`，架构实读原结果及log，35e53/lib659固定61/0、4组49physics、exit0 clean stable。覆盖混合方向键/聚焦Enter释放、held存读/失焦与P1嵌套、合法双堆所选末1份真caught后奖励占槽余饵0、迟到旧结果和音效去重；程序输入/直接focus通知+受控fixture，非OS/PCK/真人。准备设施archive/parse失败原证据保留，未执行功能断言；首功能跑61绿。现授main以fe04153独立导版本20261110.4、profile candidate-fishing-v2-20261110-1、输出build-fishing-v2-20261110.1，仅专属树headless导出/必要实包检查，不动已装.3。QA先备脚本，main固定PCK及资源/选饵Main/notice/必要退出等headless clean后下一唯一三尺寸短窗自动解锁；首错停并释放，不再重复请求批准。此前等待tester/禁止导出是当时状态，由本条取代；不等于正式安装通过。
- **v2 .4候选已生成，运行验收尚在进行**：PCK `a06f4c23d49358552e7364d65bc958d5924f0c8ba4ab26dd437a0c520d59c5e9`，source fe04153。架构实读PM根 `.cache/coordinator-review-20261110/v2-candidate4-integrity.json`：325输入与包identity匹配、包内启动器/引擎/PCK/库四实际hash一致；已装仍.3/PCK8fa1。仅字节完整性，不等于运行/图形/听感；main正在实际包检查。QA私有脚本类型预检失败发生在游戏流程前，修自身脚本并保原日志，不记产品失败或提前开窗。
- **正式.6已导出并通过候选精确差分，安装正在执行**：source8590，正式PCK `1a544db2d9b95c54f76edbc74c3a5ea019c6a7422be7a06f53ae11016986f64c`、ZIP `d5f8761476be70313ea83c60784bb067bd59158ae2c897ed3d2e6e5bee94397e`。架构实读formal6-vs-candidate5-exact.json：157资源仅Main.scn与project.binary；675字节scene仅499–502 node_ids[0]2123540316→1581854452，其他raw/Bundled相同；69 UID/3539字节完全同；19配置字段仅user-dir由candidate-v2-2→sample、另18编码相同。main报告正式资源105/钩12/sharedMainquit14/profile157均clean稳定。正执行当前.3独立timestamp备份校验后安装与实际launcher受控启动，未先记安装完成；Git收尾agent待架构最终冻结。
- **.4→.5精确导出元数据差分已核读**：根cache candidate4-vs5-exact-metadata.json固定a06/113两包，Main.scn675字节仅499–502的node_ids[0]为1924087136→2123540316，其他完整Bundled相同；UID67→69仅新增两钩PNG、原67 ID/path/顺序保持；ECFG19字段仅candidate user-dir v2-1→v2-2。原文件/解码保留，不作跨包通用白名单；正式.6需对新身份独立精确比较。
- **.5图标最终视觉通过，正式.6交付执行获授**：QA fad58aa8报告12图三尺寸逐张通过；架构实读报告/74项0失败/exit0/绑定稳定，并亲看960vendor/hotbar，灰倒钩金精钩及饵图可辨、目标无裁切。正常新档捕鱼售卖得139金、40+80购双钩余19，两钩各1饵5，经正常交换到快捷栏。原run-summary pending仅运行阶段历史，最终以报告为准；窗口已释放。main立即同859生产导正式20261110.6/profile sample，精确.5→formal资源/配置/本次scene字段差分及签名ZIP/必要图标退出过后，自动单独备份现装.3 App+ZIP并验hash、保正式玩家状态、安装.6并实际launcher受控启动退出与身份/保护文件核验。遇非预期差异停对应项留证，正常条件无需二次批准。后续按授权commit/push/PR/merge/root安全同步与固定SHA远端核；agent最终冻结副本由架构在接收点提供。未把当前放行当已安装/已合并，不混v3/文物建议，不重12stage。
- **.5图标实际包前检通过，QA获定向唯一短窗**：PCK `11329b8106b59624b620ee5410a0e91d03d77fff72b6262d556f2f3c15e7b61e`、ZIP `65f40da022b2a0c757389c5c8ec812b09072f0a687dfd64028b38a07d8edd0ab`，source8590。架构实读targeted-hook-handoff并核4 verified-stage hash/run：资源105/钩12/实际Main共享icon与quit14/profile157，全exit0无诊断、源包及保护文件稳定，退出实际1060.077ms。Main/UI/Director/WorldView编译字节及signed库同.4，其他12stage按未变范围复用。Main.scn/uid_cache/project.binary实际差异由main在等QA期间精确记录，不把整个资源白名单或套旧scene例外。QA fa43752正常新档最短购买路线核vendor/背包/快捷栏三尺寸；当前唯一短窗归QA，.3保持未安装替换。
- **双钩美术冻结已核，修订候选.5获授**：8590ee48bd5230a08221d7780b8c6bc094584682/parentfe，架构核manifest7源hash/clean，Art SHA1a46a281…去新增4行后全文逐字等fe，并亲看contact原生17×24灰倒刺/16×24金平滑与饵并排可辨。作者source12/0+最小无raw PNG PCK12/0限资源层。main现获新 `fishing-v2-hook-release-20261110` / codex同名、固定8590ee4/lib659，导版本20261110.5/profile candidate-fishing-v2-20261110-2/输出build-fishing-v2-20261110.2；保fe/a06.4原红和98/15图。实际资源两ID/饵1/unknown/共享入口、身份profile签名ZIP及必要退出后，QA下一唯一vendor三尺寸+背包/快捷栏短窗自动解锁。其他运行源不变，不重12stage/长链；正式profile安装待定向视觉结果。
- **双钩图标修复已分单写锁**：UI只读确诊Bridge icon152/153经Main→WorldView.icon→Art.item落null，既有图集中无已审独立双钩素材，整竿替代不合语义。现授美术新 `fishing-hook-art-20261110` / `codex/fishing-hook-art-20261110`，base fe04153，仅Art.gd的两ID映射/必要helper、新assets/art/fishing-tackle-v1/两透明像素图标与来源/import、自有test_fishing_hook_art.gd。遵既有ChatGPT绘图风格要求，24像素原生轮廓可辨，保未知ID返回null、饵1、其他Art及Core/Bridge/UI/交易不变。允许独立headless import/专项，不占候选窗口或完整包；作者冻后main另新候选，QA只定向商店三尺寸与共享背包入口、资源/身份/必要退出，不重12stage全矩阵。
- **下一可玩性片候选已排序，未混入本次图标修复**：planner只读三项实据已收。优先开杆前只读“下一杆所选饵/该格数量/效果”与选择提示，prepared效果必须Core单独权威输出，不能套终态旧杆效果；文物编号的既有描述/真实开放用途次之，商店钩/饵效果消耗说明再后。新档已有6饵不误报缺饵，未开放Museum不承诺可立即捐赠；具体后继待当前交付后另定接口/单写锁，不改经济。 PM已同意第一项优先，现授client独立 `fishing-precast-client-v3-20261110` / `codex/fishing-precast-client-v3-20261110`、base fe04153仅静态方案/专属cache：明确Main展示入口、additive prepared API需求、更新与零副作用/性能边界、有限验收；不生产写入/build/import/窗口。Main未来client单写，UI/Core/Bridge待架构定锁；v2交付后才增量集成，不覆盖本次Art修复。
- **v2完整审图新增视觉缺口，正式发布暂不放行**：QA已核15原图，逻辑98/0及饵6→5一致；三尺寸货郎渔具页倒钩/精钩图标为空、鱼饵有图，名称价格购买正常。架构已亲看1920原图确认现象。UI获唯一只读SampleUI→Art/资源窄诊断，当前不授改冻源或新素材；main不重复诊断、不正式导出/安装/发布合main，仅备发布资料。收到原因即分最小后继owner，其他已过矩阵不重。当前无前台占用。正式交付顺序需先新候选定向视觉复验（若需修）再固定源码/正式profile精确差分/签名及实际包退出，替换前另备现装.3 App+ZIP并验；145106旧备份为.2不能冒作.3备份。
- **v2 QA短窗已结束并释放，原图审核待收**：架构实读QA actual/run-summary.json及process，固定a06f4包正常捕鱼/售卖/营业买三商品、携双钩选饵开钓/自动caught与结果首尾，98/0、15帧、exit0/flags空、notes空、包及脚本绑定稳定。当前无前台持有人；QA逐张原图/同帧DTO复核尚在进行。架构已抽看960活跃和结果底部两原图，所看文字完整：鱼饵6→5、两钩、效果与本杆/下一杆余量、结果通知一致；仅两图结论，不先报15图视觉通过，未含OS/真人/设备听感。 QA初审另明确本次结果全文已容纳、PageDown前后scroll均0，故不称长结果滚动已验。自然额外奖励“文物30（普通）×1”编号命名已交planner现只读评审作可理解性建议，非本轮数值/截断失败，不扩大候选修复或改经济。
- **v2实包短窗授予记录（已结束）**：main必要12stage已齐，架构实读targeted-headless-handoff SHA `304c5a37a7cb5447b2b07aed3446f238f29490a125fa906883bd0aa9927ed0d6`并核12个verified-stage hash及run：全exit0/diagnostics空/source-package-protected稳定。实际资源105/API37/payload153/Mainbait65/notice28/Main183/quit11/P1 92/17/14/8/early4通过；early真实515.397ms。quit初stage按旧6计数拒绝是harness元数据错误，原红留存、新严格11通过，包不变。QA aa7aa63脚本可按先前条件立即用固定a06f4候选运行正常采集/售卖/购饵/选饵/caught及三尺寸短批次，首真错停并释放；双钩仅正常可达才计入，不注入凑正常。其他角色不得抢窗口或重导候选；仍未安装/提交主线，非OS/听感/真人验收。

架构师已实际读取总负责人chat中人类消息 `01a1c3f1-78c1-7211-bfcd-5ff5263cec54`：“继续开发，把各个会话的 goal 恢复，接着做钓鱼联调。继续迭代”。本段撤销11月8日下班暂停并优先于下方历史状态；完整游戏目标与§6不缩减。实际角色会话已经恢复执行；Goal卡片若仍paused，现有工具无resume接口，不假称已恢复卡片、不重建目标或直接改应用数据库。

- **恢复时主线历史快照**：当时根工程main `1b692693c792f55c0072cf10add1254c008bf295`、ignored dylib为旧产物；现状已由上方b80/87b02记录替代。保main已合UTF8、交易布局、sleep测试维护和候选profile隔离。根agent.md仍架构师单写；生产实现仅在下述原分配工作树，禁止切共享分支、旧整文件覆盖新并集或清理他人WIP。
- **接力顺序**：先冻结fish v1统一后端 → UI冻结及client真实Main联调 → 独立受影响验证 → main统一候选与QA实际包；鱼饵后继并行完成Native验证，随后按明确版本增量接入，不移动已交付v1源/库。后继继续在world自树开发前，先为client保留可独立消费的v1提交、匹配库和完整manifest。已完成的独立Native106/Bridge142是原3f10范围证据；并集仍须验证改动影响，不重复无关全矩阵。
- **world：唯一后端集成与ABI生产者**，`fishing-backend-20261108`，原1389部分并集，现已报告三方合入main并增量消费9c/5b5/3f10。仅Core/Bridge/CMake及相关测试注册；保NPC2/供应和UTF8。完整Core头/对象与Bridge fresh构建，提交、源文件hash、库hash、API/实际DTO、原始测试日志一并交client。active/paused的移动、供货、种苗及配置命令在修改前拒绝，拒绝保持钱/库存/会话/时钟。v1先交，后续按冻结bait增量接入及S1/S4，不让client自拼活库。最终新增中文字符统一在本树生成/检查Glyphs.inc。
- **planner：鱼饵后继Native单写**，`fishing-bait-core-20261108`，478be98恢复点；World.hpp非持久Session/只读选饵API、WorldPlay人工分支、自有测试/CMake。69ba合同不变；已报告Debug四专项4/4、bait1152/0与session19930/0，Release尚待结果。继续有限fresh Release与API冻结，不改Bridge/Main/UI。glyph stale原始证据保留，所需字符及生成命令交world最终并集处理，不为规避字形改业务文案。
- **鱼饵分堆补充裁定（11月10日PM）**：人工caught事务扣玩家锁定的快捷栏那一堆，不能按同类第一堆扣。planner仅在staged奖励事务校验baitSlot/id/count，精确所选槽扣1及正常清空，再放全批奖励，容量任一失败全回滚；旧Auto/直接模拟不变。新增满包双堆、所选仅1份时一格奖成功腾格及多奖仍不足全回滚边界；Core/tester保现状探针与独立复验，world消费修订冻结后继，不阻v1。 planner已报告新增1302旧红8及修后Debug四专项4/4，fresh Release尚待完成，不记最终冻结。`baitSlotCount`为开钓捕获值，仅供配置校验，终态剩余量须查实际slot/item；耗尽槽可能被奖励占用，不能把奖励数量误投影为饵。
- **client：唯一Main接线者**，`fishing-client-20261108`，d5a恢复点；只改Main钓鱼输入/帧推进/暂停/P1/买钩接线及自有专项。收到world v1与UI冻结后自动增量消费，保main已合改动；活动钓鱼只调用Step，不另tick/move。核55%手动、100%自动、失败保存保护、暂停/失焦/重入清held、成功/失败load token及正常钓鱼→买钩→再钓鱼。Main联调树可消费已冻UI和后端，不代改作者生产职责；发现缺陷回原owner。
- **UI：唯一SampleUI钓鱼/供应面板者**，`fishing-ui-20261108`，5d87恢复点；保23cdf布局、reason_message/quality_name、不可用但合法的两条供货显示。横向轨道主键A/←为-1、D/→为+1，W/↑与S/↓保既有别名；主按钮/说明为向左/向右。同向多键、反向中立、单键释放、失焦/模态/重入清held以及输入不穿透移动由UI与client分层验证。鱼标可加强轮廓/形状，但中心/判定宽度来自Core，不泄露鱼种。
- **Core原作者**维持3f10冻结交接、按最小复现支持world修复，不在另一条树同时生产第二套并集ABI。**tester**独立测并集影响与bait原子性/旧Auto，复用原106/142证据，生产缺陷回owner。**美术/音频**分别做三尺寸可读性与声音事件生命周期审查，具体生产变更另分锁，不抢SampleUI/Main。
- **audio独立音效后继**：新工作树 `fishing-audio-20261110`、分支 `codex/fishing-audio-20261110`、base main1b；仅四类钓鱼声音的新资源及来源说明、AudioDirector必要事件播放函数和自有测试，保既有音乐/总线/生命周期。typed事件由client单写Main接入，恢复存档不重播起钓、重复终态不重播结果；离线/工程绿不冒试听通过，不挡v1先接通。旧audio-engineering的混合WIP保留，不整体复制。main可在专属cache执行一次有界旧.8 headless API拒绝对照，隔离存档profile、不启动Main或窗口，新包同探针另绑定身份。
- **main唯一最终合并/打包者**：先做来源、热修复保持与打包预检；待client和world版本冻结后以main1b为基础创建已预留的 `/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/fishing-release-20261110`（分支 `codex/fishing-release-20261110`，现已创建并快进6abca5b，tracked clean），记录具体冻结提交，不占用作者树、不提前运行根旧库。保真实存档、现安装版20261108.2与旧候选。未验WIP不合main；正式安装以实际候选结果及既有交付授权执行。
- **v1联调交接裁定**：world候选 `777c600` 已报告joint40/0、钩品质对照10/0、Native19930/0、Bridge57/0；raw P1 92/0伴4个ObjectDB警告，`.cache/fishing-v1-20261110-owner/result.json` 的 `ok:false` 已由架构师实读，原红保留。允许world以明确限制manifest交client固定源码/匹配库继续联调，不等清理问题阻塞全部接线；这不是发布通过。client单写正常Main/P1/audio生命周期定位与必要修复，world不越界改Main；最终受影响正常退出仍须clean。
- **旧包身份负对照已核**：main实际旧.8/PCK89e3的18检查中精确缺9个Bridge与6个UI钓鱼入口，15项预期拒绝、exit1，报告无运行错误/警告且旧包未变；架构师实读根 `.cache/fishing-delivery-prep-20261110/old8-runtime-negative/negative-control.json`。固定probe SHA `2d049ccd1eb1d35fe3560d73f0304bba3703324742447ac8bfea7ac5ae5767cd` 待新包同测。此为旧包缺新功能的预期对照，不是产品钓鱼失败，也不证明新包功能通过；无Main ready/存档/窗口。
- **鱼饵独立历史反例已核**：tester自树 `.cache/bait-independent-20261110/historical-wnoel17a/HANDOFF.md` / `verification.json` 已由架构师实读；同一174 body SHA `cf42ad8952d118eddff912ce5c62916bf3e969880efcfa28aea8a9d6673288a3`，归档9c为174/23、478为174/8，后者八红均为11月10日所选堆语义，非v1回归。原9c writer11三份部分进度fixture及测试/源/对象起止稳定；待planner最终冻结同body回验，当前非新实现绿。仅Native，不替代Main失焦、Bridge、包或真人；不重原106/142。
- **v1固定交接已核收**：最终候选 `673a4581e05007b7b4875534f83bec52a1fb2f9e`（777c600后测试前提修订），lib SHA `87b02e6ed564a15561ed8961b42e40ab5b647df44cbcffe958bcbff1caa8f3a9`。main根cache `fishing-delivery-prep-20261110/backend-v1-received/` 保存manifest/source-hashes/库/四DTO原字节；架构师实读manifest与consumption，main报告24项源对提交匹配、engine c7cc匹配当前工具链。manifest `overall_pass:false` 保P1四警告；尚未Main联合/PCK/窗口，不称发布绿。main实际包驱动准备仅继承冻结Main及audio测试全断言、退出导出结果，不在WIP运行，不弱化断言。
- **UI冻结与Main联调已解锁**：UI `2079203da1dd83cd452fe5d31586ad7fef6c7d66` / SampleUI SHA `e32bfe1b5118662025ccdb3603877db696d7e9f7404e2e1ef00b92ca82bf29b2`；架构实读handoff SHA `7c517aa7cc8e1dc6981f15f26ad8ffe88fbd988fd0dbb2f16d955656301c4774` 及tracked clean。UI204/0、记录3f10 DTO展示21/0及受影响UI回归通过；sleep2042/P1 92 clean仅旧c7本地库，不是联合87b02验证。client已获完整UI链+673a458固定后端立即headless联调；Main按下/释放双向转发，Enter聚焦方向按钮hold/release、hold只存轴且physics唯一Step。实际Main/PCK/三尺寸/OS仍待验，窗口未分配。
- **鱼饵Native最终冻与后继解锁**：`bf753b265b18af20362459b6c594ccd384032919`，架构核HEAD/tracked clean及handoff SHA `5a6a64ed90ec317c3e4211ab533ea76c60088eb6e5cea374f1f667f376af0520`，API SHA `32dfa662f0874730525d181855c443c12b88399f6dbf2a27d059242e0fcc691f`。最终作者Debug/Release四专项4/4、bait1321/0、session19930/0，独立174未跑新源。tester现获固定归档完整头/8Core fresh同body复验；world在保留673a458/lib87b02固定v1之后获9c→bf四文件patch（SHA32afb40d…，含初版与注册）增量接入，不能只cherry最后提交或整World覆盖。新ABI全Core+Bridge fresh；Glyph秒耗脱在实际并集生成/check。world以Core Selected/rate/FishingBaitEffectText UTF8投影，允许additive bait_effect_text，剩余使用FishingBaitRemaining、下一杆预览Prepared分开。UI207保持v1固定，待真实v2 DTO另提交适配；独立绿/实际效用与S1/S4验收仍待，不把Native完成当完整后继完成。
- **联合sleep测试临时编号维护获授**：PM与架构实读client `.cache/fishing-client/resume-20261110/final-sleep-diff.log`，原2042/6六差全部且仅 `/fishing/epoch`（actual3..8/reference2）。client仅自树test_sleep_ui.expect_one_sleep捕获实际实例睡前epoch、睡后严格不变，再跨实例比较前只擦两侧fishing.epoch，保整个fishing其他键/session_id/phase及原全部断言；保原红诊断。不改生产，定向sleep重跑并据实记新增计数，未变165+6/92不重跑。单列提交交main，尚未记录修后通过。
- **v1真实Main通过，QA短窗现授**：架构实读client `.cache/fishing-client/resume-20261110/main-v1-01/result.json`：实际Main/UI/Bridge suite165/0+quit6/0、exit0、输入稳定；PM另实读final P1 92/0 clean。当前client `6abca5b12f3873930b92a1f50edf3be3493a7056` tracked clean，其中6ab为sleep临时epoch测试维护，生产继承3351708联合输入/lib87b02。架构检查无Godot进程，现将唯一图形前台分配QA一次有界source三尺寸（960×540/1280×720/1920×1080），正常公共移动/E起钓，真实held/release/取消或自然结算、主键方向/轮廓/多钩文案/边界完整显示及有限退出；不状态注入、不扩OS/真人/PCK声称。QA使用固定commit/库与candidate-before/after清单独立快照或锁定原项目，起止hash，首真错停并立即释放；client此期间不改生产/导入该项目，main可独立headless准备不抢图形。音频/bait后继不穿插当前画面候选。
- **QA v1短窗已结束并释放**：6ab/lib87b02正常移动/E起钓、A/D held/release、Esc取消，74/0、5阶段×3尺寸15帧、exit0无警告、234输入及脚本/引擎稳定；架构实读QA `.cache/fishing-v1-window-20261110/result.json` / process并看960起钓与1280向右原图，所看操作/说明/轮廓完整。QA全15原图与bounds复核仍待，不先报全面视觉绿；当前帧未证明多钩，须按DTO列未覆盖，不状态注入凑图。前台无当前持有人，client生产窗口冻结解除但v1提交/库保持固定，后继另版本；source程序输入非OS/PCK/真人。
- **两项后续证据已收口**：架构实读tester NATIVE-BAIT-HANDOFF.md/json，bf753同body174/0+remaining getter57/0=231/0，8Core fresh与原writer11 fixtures稳定；world已获底层独立通过通知，Bridge/Main/S1S4仍待。架构实读QA `fishing-v1-window-review.md`（2c7321a），全15原图已看、9活跃帧bounds匹配，三尺寸所测文字/轮廓通过；没有动态流畅/成功/自动/购买/失焦结论。hooks全部空，多钩未覆盖；正常新档86金/两钩共120须实际赚34金，准备正常路径留到新PCK短窗，不重复source窗或注入。睡前/取消不推进/零力还石/重开存档列本轮新包保留验收，不用旧包通过替安装证据。
- **本轮候选包已启动**：main已创建预留fishing-release树，从main1b快进client `6abca5b12f3873930b92a1f50edf3be3493a7056`，架构核branch/HEAD/tracked clean。main报告235 tracked输入逐项匹配、87b02库固定、client manifest与10证据日志复制；新source manifest/功能契约/Main bound suite+quit预检后导独立profile `20261110.1`。目前仅开始导包，未记新PCK验收或安装；图形前台仍空闲但未授main。
- **直接交付授权已核原文**：架构只读核策划原会话记录人类消息 `msg_01a1b6d8-c97d-7941-bba2-100bac46cf65`（2026-11-07T16:30:23.102Z）：“继续和统筹、客户端协调，把睡前面板接好，完成实机和安装包验证后交付给我，不用再等我确认。”这不是11月10日新消息；11月10日另有已核恢复指令撤暂停。已授权范围内继续新包实际验证后交付，无需重复确认；实际安装仍由main按既有备份/真实存档保护与新版本验证执行，不能以授权当完成。下一QA实际PCK短窗优先补caught名称/品质/数量/耗饵/XP、正常买钩再钓与双钩三尺寸、睡前/零力还石必要范围，固定身份/必要headless后自动排；首真错停，未自然取得双钩则列缺项。
- **后继布局与实包路线准备**：QA双钩正常采集/售卖/足额购买/再钓路线已报36aa1ae，营业依据实际Clock/availability，不把AbsDay>=4冒可见第四天。UI合成量测竿饵双钩+效果64px，叠加旧自动政策96px超72仅为风险非实窗缺陷。架构裁定v2既有bait_policy/label必须更新为真实hotbar显式策略，不同时保留v1自动优先误导文案；Core效果UTF8单列，真实v2 DTO后UI再定换行/滚读，v1固定不改。
- **睡前新包验收分责已落定**：架构实读策划sleep-package-gap-review.json SHA `ea1d645f7eef51852eb5297cf0d94893119a37e6e8a2fba785225ac8968466a0`。main复用旧sleep-rock stage（脚本4dbe8a44…）原样跑新PCK，注意指纹仅12选定字段非全snapshot；自有cache单列追加正常睡后/零力还石后私槽保存→退出→新进程同PCK加载，核日期分钟/石状态/预览/重复无奖。QA准备未知预报不泄漏精确值、两卡机会/准备全文及睡前三尺寸；鱼15图不充睡前。新候选输出根cache/fishing-delivery-prep-20261110/build-fishing-20261110.1，独立profile `MidOfChaos-Godot-candidate-fishing-20261110-1`，现仍签名ZIP中，未记完成/安装。
- **20261110.1包身份已核**：新PCK `1ad006d80b6b1aa3e05f7c1645f2062022445977de7570024254e30923b6b90c`，包签名库 `863afe0374dce0eaeee3a9326ed9e2d5a80658b83835ecef60651177c84128c9`。架构实读PM fishing1-package-integrity.json：App四文件身份相符、ZIP哈希/CRC/五关键文件对App一致；source87b02与signed库只规范三处签名尺寸字段后完整870544字节非签名前缀相等（SHA1e028433…）。原件未修改，raw hashes不同属已说明签名差异；仅身份审计，实际PCK必要headless待main交结果后再授QA短窗，未安装。
- **实际PCK基础通过，QA实包窗口现授**：架构实读1ad006的actual-pck四stage：resource97/API31/Main165/quit6均0失败、exit0、diagnostics空，candidate保存/音频路径隔离。现授QA唯一前台按固定App/PCK执行一次有界实包批次：先私有host验证新脚本语法，再正常路线caught结果/赚足资金买双钩再钓三尺寸，及睡前两卡全文/未知wake精确字段缺席/取消不推进/三尺寸。QA准备01fa1c3脚本尚未运行，不能先报绿；首真错停并释放，正常到达不了则留缺项。main独立headless sleep-rock/跨进程重开可继续，仅在测试私槽和音频路径互不冲突时并行，否则延后其冲突阶段；PCK/App冻结不重导，当前无安装。
- **v2与音频接力正式分锁**：架构核client后继 `b1ab9bc31890a86d9bccaed1f9f0b5ffa0015ca9` clean、6ab为祖先，实读audio-followup-handoff：ac10599资源/AudioDirector typed接口已接Main，183/0+退出11/0、旧音频99/0、组件30/0均clean；仅headless Dummy，非实际混音/包。现授client新 `fishing-client-v2-20261110` / `codex/fishing-client-v2-20261110`，base固定b1，唯一Main v2与自有专项，world/UI最终冻后自动消费统一ABI；不重接已验音频，不写他人层。UI保现未提交工作在原fishing-ui树的207后继，唯一SampleUI v2及专项，不移动WIP；已报记录DTO87/0及旧UI回归，仅headless未绑最终world。世界后端原树v2继续冻，v1 release/6ab/207/PCK1ad006不改；main只交当前v1，QA图形占用不受后继影响。
- **v2固定ABI有限放行与明确红项**：架构实读world manifest SHA7ff8a270…，commit `25a3b1267a08d75bcfbd726a26f4c4f3bdf0603a` / lib `65991a6fb6540704f9537d5be102d96e06c311aed4dd6e7b12bb85930ffffcd3`，实际policy `selected_hotbar_optional`、rev2三商品。Native1321/供货32/制作6/并集12、DTO27/供货DTO28/正常供货33/交叉42报告绿；raw P1四ObjectDB及full-regression的movement/husbandry资源in-use、多阶段ObjectDB使整体exit1，不能称全回归通过。client新v2树/UI26c候选获固定交接联调，tester既授旧writer/选饵/前置拒绝独立；world先原红最小归因，跨层生产修复回owner，不压日志/不重无关全矩阵。冻结后编译输入hash索引待world补，非发布通过，不影响v1包。独立测试备份b434仅测试源不整分支合游戏。
- **实包图形结束与v1提示窄修获授**：QA报告固定1ad006实包fish88/0（真实caught/售鱼/买双钩/再钓/4秒取消，15帧）与sleep101/0（正常老陈E/G未知→已知、两卡三尺寸12帧），exit0/身份稳定，前台已释放；全原图审阅待收。架构已看960caught/双钩/未知卡/已知卡四图，所看内容完整，非全27结论。QA物理推进四时点仍见旧“鱼咬了”与已收竿矛盾；UI本有5秒提示寿命且_process正常计时，此证据不证明壁钟4秒或永久滞留，准确缺陷为终态与旧提示在剩余显示期矛盾；不是库存缺陷。架构读Main._fish_publish终态未更新show_message，授client新fishing-v1-notice-fix-20261110/codex同名/base6ab，仅该终态同token/was_active提示同步+专项（cancel/early/caught/auto/旧token），不改UI/Core/全局通知，不夹audio/bait。main保20261110.1原包/红，修冻后新.2实际包定向复验再安装，其他sleep/reopen可继续。
- **v2界面与独立进展**：UI末59387ff（26c父，生产字节不变）handoff-nine SHA88a455…覆盖固定九DTO93/0；tester报告固定25a/lib659有限Bridge148/0 clean（旧writer三模式恢复/重读/前置拒绝/真实捕获），尚待架构实读，不能覆盖owner full-regression红。client已获消费信息，v1提示小修先交main后继续v2。
- **1ad006实际包27帧最终审阅**：QA a2bd552报告逐张所测结果/双钩/睡前文字无裁切；fish88/0：银星海鲤1+垃圾1、饵-1/XP+10，正常售3件+53（86→139），day4/春5日00:05购买40+80各一钩后19金，再钓双钩DTO/文字齐（该双钩杆未成功结算）。sleep101/0：未知五精确字段缺席，自然老陈E/G后显示已知实际预览，preparation全部空、非空/个性作物未覆盖。仅终态旧起钓提示在剩余显示期矛盾列确定小修；不称永久滞留/壁钟四秒。原包/原图保留，.2只定向修复与必要影响复验，不重正常赚钱全链；仍非OS/真人。
- **睡前投入场景最小补证已安排**：策划报告本轮1ad006实际sleep-rock74/0/678步（4体力翻到0仍可还石），私槽新进程重开仍待main结果；checkpoint文件存在不算重开成功。下一提示修复.2包定向QA窗加正常种菜/浇水→床边farm opportunity短路线（复用test_sleep_farm合法入口），核真实作物投入提醒；若prep自然非空核完整显示，否则列未覆盖，不注入、不重112天/Native矩阵。现仅准备，.2冻结后再发窗。
- **toast时间证据最终精确化**：QA报告a456236核脚本使用Time.get_ticks_msec与SceneTree计时器，采样的是终态出现后约0.991/1.995/3.000/3.999秒visible，非消息自创建总寿命、非逐帧录像；仅4秒点原图。上文“不能证明壁钟4秒”保守判断由此更正为有结果后采样时钟记录，但仍不能称永久滞留或全局计时器失效。确定修复目标仍仅终态与旧begin消息剩余显示期矛盾，原日志/图保留。
- **.2种植睡前QA准备**：efc4ade包含sleep-farm-pck-card-check.gd/runner，正常新档Main锄地/已有青菜籽swap/种植/浇水后床边两卡farm:0:1与青菜全文、未知五字段、两焦点三尺寸6帧及取消快照不变。Python静态过，GD与实包未执行；.2固定身份后先隔离check-only再与终态提示定向窗一起运行，不先记通过，不重112天/双钩长链。
- **提示修订包独立树预留与最后窄边界**：client初修78891f1仅Main四行+专项24/0；架构实读diff及handoff。UI只读提出异常DTO非terminal/paused也可能触新提示（无实际发生证据），已授client只将新增通知门槛对齐active明确false/paused明确false/phase terminal，并保session/非replayed，三个合成防御例后重新冻结；不改旧状态流/UI/Core。main预留fishing-release-notice-20261110/codex同名/base6ab+最终小修，新.2不漂移.1树。main报告当前包sleep74与checkpoint原74+新增15、三重开14/16/14（新增59单列）、P1 92/17/14/8、迁移6/4/截断6/early4均clean，具体索引待架构读，不拿复制槽存在冒重开。
- **v2独立Bridge有限验收已核收**：架构实读BRIDGE-V2-HANDOFF.json，固定25a/lib659/manifest7ff8，session148/0+正常无fixture供饵61/0共209/0、768步、有限输入稳定。正常路线真实挖沙虫/家中1换1/货郎6金购1/存读/选饵/实际caught扣1；午夜假定有鱼首55/1为测试前提，原红保留→加入no_fish不扣费与等晨且保caught断言，最终61/0。源清单25项对应归档已由tester核，post-build局限仍保；world全回归红不被此覆盖。测试备份e428仅三文件，b434/e428不整旧分支合生产。下一待client v2固定Main/UI测input/focus，不重原231/106/142/209。
- **提示最终小修已放行main新.2**：`2671e00671c79d01d23e24af10644d8458b8a925`（完整788+267链），架构实读最终handoff SHA `2c14a3f7b5b301e4675fb97ead5bda83b94fcd096cf771a095b6b36546cf4dc0`及四行生产diff。Main56e4a775…/原UIe32/库87b02；notice28/0、Main165/0、quit6/0 clean稳定。仅同token、非replayed、明确active=false/paused=false/phase terminal转发真实message一次。main现自动建独立notice-release树导.2，保.1不变；实际包身份/资源/notice专项/必要退出后QA短窗terminal一致+正常farm sleep，不重完整双钩/迁移。异常DTO仅合成防御，不声称实际Core缺陷。
- **.2提示QA脚本准备**：5f1f056的fishing-terminal-pck-check/runner拟正常cancel及自然阈值手动E起网，真Bridge重复终态交Main核文字不变/age不重置，两状态三尺寸；Python静态过、GD与PCK未执行，待.2固定身份/前检后与efc4ade农田sleep合一次有限图形批次。不得提前记绿，不重双钩长链。
- **.2独立导包已实启**：main已建fishing-release-notice-20261110/codex同名并ff2671，架构核HEAD/branch/tracked clean，.1源树不动。main报告完整238输入preflight通过，差异仅Main56e4+新test eedd，原lib87b02/UIe32；独立profile candidate-fishing-20261110-2，输出build-fishing-20261110.2。当前导包运行中，待实际notice28/资源/必要quit再授QA，未记包完成/安装，不重.1赚钱/59checkpoint。
- **.2包身份与QA自动解锁条件**：架构实读fishing2-package-integrity：PCK `ae7ffe3a192beef464970cf861d0b6f689fcd728318b9b01c3e4c7b88eb1af62` / commit2671，较.1仅Main生产+notice测试变、signed库863afe逐字同.1，App/ZIP/CRC一致。现预留QA下一唯一前台，main实际notice28/资源/必要quit固定stage exit0/无诊断后QA自动启动5f终态+efc农田sleep短批次，无需架构二次批准；条件未达不运行图形。包固定、独立槽音频、首错停/释放，不重复.1长链，未安装。
- **正式验证入口维护独立锁**：架构实读verify_unified_client未注册fish Main/notice、P1 destroy_main直接free/finish直接quit；授client新fishing-verifier-maintenance-20261110/codex同名/base2671，仅verify_unified_client注册段与test_progress_safety生命周期，保全92/17/14/8断言/坏档语义，将已证实际wall-time音频shutdown/drain迁正式harness，不压WARN/不改生产。QA原progress文件锁本次窄范围让client，其他QA脚本不动。原raw红保留，同固定库正式phase和受影响统一入口验证，full是否另红据实记；测试元数据后继不阻.2包/窗口，runtime hash不变可后并而不重导。
- **.2实际前检齐，QA短窗启动**：main报告notice28/resource97/Main165/quit6/payload五stage均exit0/diagnostics空，架构实读实际stage结果；另PM私有actual-notice2独立28同ae7ffe stable已读，勿重复。QA已直接获固定身份启动终态+farm短窗。main同步准备正式profile .3、旧App/真实槽备份与验证；QA明确所测通过后沿已有交付授权直接继续，非新审批。正式包必须核相对.2仅profile允许差异、独立必要运行、备份及安装后实际版本/路径/包身份/启动，不能把命令准备当已执行，.1/.2保留。
- **.2定向图形进程结束**：QA报告terminal39/0六帧、farm58/0六帧，exit0/无诊断、包依赖起止稳定、前台已释放；全12与prep值目检待QA终稿。架构已看取消960/手动caught1280/农田第一卡960：终态底部与结果一致、银星海鲤1/饵1/XP10完整，正常种青菜两卡提醒全文完整、未知退潮不显示精确时刻。此仅架构3图，不冒全12或真人。QA审完直接通知main继续既授formal.3，不额外审批。
- **.2全12图所测通过，正式交付执行解锁**：QA逐张确认terminal39/0与farm58/0画面完整、取消/手动鱼获底栏一致、真实重复终态不重置提示年龄，正常青菜farm:0:1两卡全文、unknown五字段/取消状态正确；prep两卡空，非空未覆盖保留。ae7ffe/依赖稳定、exit0无诊断、前台释放。main已获直接继续formal.3 profile差异/必要smoke/备份原App及真实槽/安装后版本身份与启动验证，不再等审批；当前尚未收到安装完成证据，不写交付完成。
- **formal.3场景差异安装gate未过**：main正式profile .3已导出，但planner报告并独立只读复现formal3-vs-candidate2比较exit1，差异为project.binary及导出Main.scn，超原仅profile允许范围。架构已通知main暂不替换旧App/真实槽，保原红并定点核Main.scn节点/脚本/依赖与精确序列化字段、源Main.tscn/Main.gd身份；可隔离诊断，不允许笼统忽略所有scene或用启动绿代身份。待具体非语义差异证据裁定，当前未安装，不需用户新确认。
- **formal.3 Main.scn差异精确裁定**：PM实际两PCK Resource-only证两场景675bytes、单Node2D Intertidal/script res://Main.gd、无连接，全SceneState及bundled除node_ids同。架构实读报告并独立读两raw bin，原SHA1450f23…/a2c491…，仅499..502 uint32从1922859593变992159356，恰匹配decoded唯一node_ids；只规范四字节后完整675相等 SHA `e66739a762d387f48f555ef69c045afa258cfd205528a9064d31927544e53924`。授main本轮candidate ae7ffe/formal `8fa1e928ad57f67059aa76336fa8376c01308b2285236b8eca5fc7de9a3878fc`+唯一resource/rawhash/长度/offset/值精确例外，保原严格红，其他资源仍只允许profile配置差；禁止泛化scene白名单。完整后继比较通过即可按已授备份安装，不需二批，当前仍待安装实证。
- **formal.3完整比较gate已过**：架构实读PM formal3-vs-candidate2-exact-comparison.json，固定ae7ffe/8fa1、2671、145资源，源脚本相等；唯一setting custom_user_dir_name、唯一另scene精确4byte node-id例外，其他SceneState/bundled同、原严格红保留，脚本compare_formal3_exact可复验且PM已exit0。main已获直接消费此完整证据执行既授实际备份/安装/装后启动身份核验，不再等待归因审批；尚未收到安装完成证据。
- **正式.3已实际安装，启动验证仍待**：架构实读install-result与策划installed-static-audit：`/Users/jiangzhiwei/Applications/潮间带·海风新章.app` / 同名ZIP，CFBundleVersion20261110.3，PCK8fa1、ZIP6023dd26…，App关键文件/全CRC/严格签名一致。原App/ZIP实际移入`潮间带备份/20261110-钓鱼版升级前-145106`，被保护正式slot/audio前后均不存在，没有真实玩家读写。当前status installed_identity_verified_startup_pending，不把静态安装核证写启动绿；main继续实际安装launcher隔离smoke，架构不重复开进程。
- **QA分阶段清单已核**：`player-experience-qa-20261108` 提交 `518e64b`，`docs/player-experience/20261110/fishing-player-acceptance.md`；架构师已核提交范围及tracked clean。v1现有选饵策略/两钩正常购买再钓，v2才验买饵/显式选择/效果；三尺寸真实bounds/文案/输入与证据层级保留。尚无本轮窗口/PCK验收结果。
- **构建/窗口**：world自树fresh后端、planner自树有限Native、UI/client各自隔离headless允许按上述范围执行；不在同一输出目录互改。图形窗口目前无本轮持有人，QA在接到冻结client或实际PCK、源/库身份后由架构师分配一次有界前台，未分配前只准备路线，不自行开窗。source/headless、实际PCK、OS输入和真人体验分别记录，任何局部绿不代表整游戏完成。

### 下班收尾与暂停点（2026-11-08 历史，已被11月10日恢复覆盖）

用户在项目总负责人chat直接要求“我马上要下班了，整理下上传代码合并代码，下班吧”（消息01a1b7f5-5787-78b2-8596-216737454b24）；架构师已实际读取确认。**历史说明：当日曾覆盖下方所有继续开发、前台、新包、安装排期，现已由上方11月10日恢复段取代。** 当时只保存、上传和合并已验证成果；不得再启动新功能、新工作树、长验证或自动化。已运行有限进程收当前结果后退出。所有角色完成自有改动/日志/WIP说明、本地commit和对应codex分支push后停止；未验证内容不合main，长期Goal按用户要求暂停而非标完整完成。

- **唯一主线收尾者main**：unified-release-20261108当前434c9ba27f4f2e8e5a78c8b4c1f7e6e8365ecf7b = 已验hotfix23cdf + e82两包装工具文件；179运行project/Core/Bridge输入逐字同已验候选。负责最新agent、精简真实验证文档与已验源码push/PR/merge，保留依赖关系，不把fish/bait/NPC等未完成集成夹带进去。
- **交付实况**：.8候选PCK89e3c1a09c4bb59aa390494b9776518d9e180dbd303b9ffef9b21fc20528b457，QA动物68/0十二帧+交易66/0九帧，21张三尺寸原图已复核受影响范围通过；实际资源82/P1正确cleanup92/early4/payload145+20通过。原作者P1 92有4ObjectDB警告单列，不伪称clean。候选使用独立profile，**.9正式包未启动、安装未发生**（main确认）；仍保留原20261108.2安装版与真实存档。下班指令撤销本轮继续正式导包/安装的排期，待用户恢复后再按两profile各自身份/必要验证推进。
- **已冻结但不代表整游戏完成**：hotfix23cdf/fresh库b6c5，交接在unified-ui-fixes/.cache/unified-hotfix-handoff（079e4baa）；NPC2 3059126独立交互已验；阿桃edb静帧和c3c树遮挡source实窗37/0，职业辨识不冒真人验证，均不混当前UI-only包。
- **钓鱼恢复点**：Native9c独立106/0（日期测试fixture111→112/0→1纠正透明留证）；Core/Bridge最终代码3f10bdd（native父9c/Bridge5b5，含quality_name），作者57/0和P1验证，最终库/manifest由Core owner保管；独立Bridge五组是否已实启/完成由tester收尾记录，未有证据不写绿。world fishing-backend已合NPC/供应61bad/UTF8的部分并集，完整fish接入仍待最终交接与验证；client fishing-client Main是预备/WIP，UI fishing-ui正在DTO+hotfix对齐，均只分支备份不合main。
- **鱼饵后继恢复点**：planner fishing-bait-core/base9c按69ba合同实施中，World.hpp非持久Session/WorldPlay人工分支+自有专项；不可冒完成。hotbar显式选饵，离区.18/.12/.06，caught全事务才扣；active/paused入口必须在修改前拒绝，Core条件变化取消仅兜底。ABI变化后整Core+Bridge重编；S1/S4只有真实效用冻结并接入后才上，不影响本轮收尾。
- **记录与保护**：各owner负责自有branch/HEAD/push/dirty/live handle清单和续做点；不删除他人WIP/原素材/实际失败证据/真实槽，不为收尾清全盘缓存。不做OS原生输入、真人试玩或完整游戏完成的虚假结论。

### 历史执行状态（2026-11-08：统一客户端集成、候选包隔离与实包验收）

**本段仅保留11月8日证据与当时安排；当前执行以顶部11月10日段为准。** 技术架构师唯一维护本文件、接口/树/函数锁及前台；总负责人负责产品取舍和关键交付独立核验，不逐小片二次批准。依赖解锁后已授权负责人自动继续下一明确范围；模块作者负责常规自测/注册，独立测试聚焦关键缺陷，不把所有接线和测试回塞主程序。完整十二角色目标与§6范围不缩减，局部交付不等于整体Goal完成。

- **根工程/正式基线**：唯一根`/Users/jiangzhiwei/Developer/MidOfChaos-Godot`当前main `f44aeb9156c810a1559d0a730118a9934c9081ca`，P1 PR#9已合并（source6f95ef2、runtime83d496e），正式证据§15.14。根docs/player-experience已单独补入sparse，本地可读且原始未跟踪资料保留。旧外盘/Documents不开发。M2本地候选`46501d53bcad887ee182609e2f73d0390b7377a8`以f44为祖先，相对正式P1为16文件范围；已推draft PR#10（当前文档后补561f860a，仍draft未merge），native discard未证。465的agent是当时快照，Root继续动态协调，不能用旧快照覆盖新锁。
- **统一.7实际包已跑、UI问题修复中；阿桃短验已退出，前台释放**：ab96/afedfab82428700b54025c62bfda7a9068d4018fde86f0795b1d0cee08ceb7bf实际cross59/0、pasture132/0与sale154/0各24帧，退出0、起止hash稳定；程序输入非OS/真人/试听。QA review位于docs/player-experience/20261107/unified-package-20261108/actual-unified-20261108.7/review.md。动物首次红status明确UTF8乱码；交易半行须验证滚到末尾再定丢信息，金额单位落单可窄修。UI获独立unified-ui-fixes-20261108/base ab96的SampleUI相关函数+专项锁；PM定位Bridge pasture_reason含中文char*直接赋Variant，已扩UI仅该赋值包现有str(...)UTF8转换+projection中文exact专项，条件/文案/其他Bridge不变，不在UI二次转码。新候选需同base fresh匹配Core+Bridge，不消费在研fish ABI。main继续现有headless/P1/零体力还石缺项，.7原包和失败证据保留，修复新候选实际包定向复验后再依已有授权备份交付；不重复问权限、不重延期native discard。PM实际PCK S11独立20/0证据另列，不替完整Main体验。
- **当前hotfix交付接续**：PM已读作者UTF815/sale54/layout54/audio69/social114/husbandry67/P192均0及独立旧包红→新库绿，UI正localfreeze，main待clean commit/fresh库manifest直接出.8独立profile候选；下一前台优先QA同位动物中文/交易首屏及滚至末尾三尺寸小回归。候选视觉过后同冻源不传candidate-user-dir另导正式sample profile新build（候选/正式PCK各自身份和必要验证，不能同hash混称），显式隔离槽/音频跑烟测，备份旧App/ZIP/正式槽再安装沿已有授权无需再问。不混fish/NPC/树后继，不重无关长矩阵。
- **.8固定实包视觉已通过，前台释放，main正式.9交付**：23cdf/b6c源已导root.cache/unified-delivery-prep/build-unified-20261108.8/潮间带·统一验收候选.app；PCK89e3c1a09c4bb59aa390494b9776518d9e180dbd303b9ffef9b21fc20528b457，ZIP16f8d94d…，signedlibbb1591db…；strict/ZIP/源228稳定/完整非签名前缀等已验、Root实读identity。profile MidOfChaos-Godot-candidate-unified-20261108-2，未安装。QA现立即动物首次/选放收、sale首屏统计+滚到底三尺寸，独立slot/audio/hash/current snapshots/有界退出和原图检查，不重长链/不native。main并行headless资源/P1正确cleanup/early/payload，不抢前台；通过后正式profile另包另hash。
- **正式交付源归main唯一写入**：新unified-release-20261108/base23cdf，只cherry-pick e82f9d7两pack工具/测试文件，ignored库copy核b6c、已验project/Core/Bridge逐字不变；供正式.9及最终PR，不写UI冻结树，无其他owner冲突。main报告.8 actual resource82/P1安全cleanup92/early4(514.385ms)/payload145资源+20配置全exit0clean，原作者rawP1 4ObjectDB单列；QA窗口仍待图复核，过后main自动导正式profile/备份安装，不再等权限确认。
- **.8受影响视觉gate已关**：QA动物68/0十二帧+交易66/0九帧，三尺寸全原图复核首次‘走近棚舍门。’/选择/放收正常，成功3/拒收95随身/超时0/13金完整，PageDown最后海星1完整；Root亲看960四关键帧一致，PM独立actualUTF8 probe闭环绿。仅candidate实际图形程序输入，非正式profile/OS/真人。已正式通知main立即导.9正式sample并核identity/config/payload仅profile差异及必要P1/resource/early，随后依既有授权备份App/ZIP/正式槽安装验证，无再审批、不重长链，原.7/.8证据保留。
- **hotfix正式source已冻并交main**：23cdf0374d268c6e2f6fadd600ffa3f1553b662b/baseab96，Bridge5100ebbf仅UTF8行，UI023fcb76布局760×252四统计分行，fresh库b6c5ad9bb39099f02247d476271abe974d22a26f4749d65971df0f08c5216a0a；handoff079e4baa已原字节归档本树.cache/unified-hotfix-handoff，14日志索引一致，原/tmp保留。最终layout75/UTF815/sleep2042clean，source P1 92/0有4ObjectDB不称clean，actual新包需小烟测分辨。main已解锁.8，world只取Bridge行不覆NPC/鱼，UI回fish分支消费布局及reason_message对齐。
- **c3c树窗口复验已退出**：近处.20/远处原树1.0，三近景+一远景、两人E、source/lib稳定、exit0clean；Root已看near960/1920/far1280，人物轮廓与脚底分开可见，原树恢复；QA完成37/0：头身脚底/工具围裙可见，不能声称新玩家必能识别木匠职业；非PCK/OS/动画。前台归.8；证据docs/player-experience/20261107/tao-tree-followup-20261108。
- **M2实际包身份**：`/Users/jiangzhiwei/Applications/潮间带·海风新章.app`/同名.zip，build **20261108.2**；PCK61569008bytes SHA`a80aa57a509a20eac605c72b12f97cd036f540bfb5da921f663ddb51c85c465e`，ZIP`b58e6baa6fc54dcac32cc7d48e7c24019300d7def010a5bf7406d718afce7289`，包库`b94f72693d9e275ae3aeace6c9a9016f7db8c9348ec4d1a9e76cd1d75bbf5609`、源库`6fbff883f1c7faa76a46736fa4a2e023efcea93c629c325fbd8ba19fccd57955`。strict签名/ZIP对App/实际基本capture退出0；P1备份可恢复。源包库重签后hash不同；普通去签仍有metadata一字节差，不能写成直接相等。Main同identifier私副本重签全字节等，架构另核UUID/各section/18命令与734112byte完整非签名前缀（只规范签名和LINKEDIT尺寸）一致，原件未动。proof在M2树`.cache/sleep-ui-integration/m2-delivery-20261108.2/`。**实际包完整门槛未全结束，不提前报新版本已最终验收。**
- **M2已验源码/规则**：World `d361f350b7b04fc2b4eaf70658e394892b76816cda6246fd07d5a1a595b43aba`，Main`cc04aada…`/UI`0f9e96b…`，9运行源/库与交接相等，P1保存/退出函数不变。shipping79红21→绿0、preview292/rock26，Debug/Release18/18；新source窗口108/1307/0，QA新原链83/1117/0+19/209/0。实际6鱼饵出货两卡shipping、跨日清箱+18、下次不重付；未知低潮同日/跨日text/id相同且目标五字段缺失，投苗优先。原9case manifest真实160已补，96普通/111小manifest不混名；旧2344/2808/60/71及rest/rest失败保留各自来源。1清晨/2低潮，Tab选择EEnter当前焦点、Esc取消、失败留模态，零力免费还石。UX04醒后账单/真人体验仍未实现，不因提醒关闭。
- **M2发布接续**：QA关键实际包/正常launcher全过并明确释放后，客户端只补本树README/VALIDATION/verify三文件事实/真实注册，架构给最小QA小文本与最新agent，main直接按既有授权最终提交/push/PR/merge，无第二轮权限等待、不重建未变包。排除cache/pyc/大图，不混audio/sale/husbandry/orchard/social。下一前台优先已冻结的声音/一日棚舍；QA最新包农场/矿洞返程/手账完整体验另按段排，旧程序数和旧版本不能顶替，真人未开展。
- **音频实际私有候选20261108.3**：主程序已生成audio-delivery树cache/audio-delivery/潮间带·声音验收候选.app及ZIP，未替换安装版；PCK dc0a0a4a9da99fa2048463d0a121f9e4a8691895e5e9de3001a29e0403ae0ecf /68908256bytes，source6fbf→包b94。导出无ERROR/WARNING、strict签名0、ZIP四关键文件相等，包资源入口12/0但未运行Main_ready，不等播放。Main实际CoreAudio2ch/44100Hz/512帧11ms，dc0a包99/17/9/9/8=142/0、5进程exit0/clean，33.3秒后释放；作者脚本停physics/Director自动process，非长曲实时听验。实时第一探针37/5/22.82s失败并释放，未完整loop/piano，960误测逻辑/物理坐标已离线定位不改UI；key提前转shop无输入原证不归因loop，route仍待修。完整loop可用同PCK Director组件固定key技术场景，Main自然时钟换曲应按真实期望，不能混层；下一实际窗在M3完成后再交，采样非人耳。QA按总负责人指令做sale正常路线，不重复两项；冻结结果后独立绑定。长曲最终听感与M2未证native discard仍各自保留。
- **自然海浪接入遗漏已派修**：用户已在音频会话认可自然海浪+海鸟短样“合适，继续完善”，当前c264仍合成shore占位。音频作者已localcommit510cd3f六资源文件，实际project/assets/audio/natural-sea-v1，原PCM53.561905s SHA cc441d297b1998afc2e68c9d21c8e3485cae4da1f20150fb288c34a17e77cd0b，来源/制作/import/hash齐；Godot导入9448320 PCM字节一致、private流回绕且starts=1、exit0，非设备验。Root已读README/commit，Main消费唯一sea映射，旧Director不动。Main在当前已live有限运行结束后消费唯一ambient映射，尚未开长loop则先收该短交付再导下一包；禁止cache长混音/+6dB进入生产、禁止双叠海浪。旧c264早退/P1证据保来源，新包只验受影响资源/loop/场景混音与关键退出，不重复稳定142，长版审美仍待反馈。 总负责人已独立核五hash/WAV2362080帧及原作者页面CC0来源，记录root cache/coordinator-review-20261108/natural-sea-resource-review.json；主程序直接消费，不再等第二次批准。 Main已cherry-pick资源df6c031，唯一sea路径替换、Director/曲目/增益/exit不变；新私有20261108.5 PCK fe5d54f01db416e2536f26e771847556c87ff6fa4fb9f521e51c413dc1e0b59f、ZIP06853c2c…，资源14/0含PCM数据等同原WAV、early4/0真实508.841ms clean，strict/CRC/四文件相等且绑定稳定；设备/场景受影响窗当前进行。
- **声音v2已接入，进入audio-delivery**：audio-engineering-20261108树冻结Director/资源，客户端Main a70f与完整M2依赖/源库6fbf、UI7028f601及四通道独立配置已结合。v2自然吉他85.333秒SHA31a4d37c…与钢琴96秒SHA4969238e…，不再使用旧v1时长；作者142项与私副本99/17/9/9/8按各自scope保留。用户要求两种音乐并再轻柔轻快，两长曲最终听感仍未认可。主程序已建立audio-delivery-20261108/base561并localcommit83bfea4（27音频/退出/早退回归与注册文件，未push/安装），原样消费冻结来源，Core/Bridge与M2同hash，负责技术/设备/实际候选包验（当前前台见顶部），不重复原生discard。音频作者协助来源/loop/具体缺陷，不同时开窗。最终退出shutdown、取消保播放；SFX仅明确成功场景事件，禁止generic ok猜测。UI字体专项69/0不等听感。
- **M3生产来源与孵化已独立解锁**：原`husbandry-integration-20261108`由核心工程师负责Core/Bridge/Art/WorldView来源；资源13文件/Art已冻，美术不改生产。旧5e源库4045证据保留（baseline已备份）；孵化新7f452c96来源同测试Native2508/275→2508/0、Bridge2418/306→2418/0（166正常+2252合法fixture），原1536/340/1260/637/249/P1token23也绿，共8971/0，权威测试树`.cache/incubation-phase/final-summary.json`。只限Core/Bridge/Art/Token，不扩Main/UI/窗口/PCK。合法旧脏flags仍读，孵化只查看不care/pet/collect/pasture；出壳转换以Animal默认唯一新生状态、保kind/pos/真实到期，不继承异常产量/品质；混群成体照常。新can_care/can_collect是Core谓词，raw字段保持兼容，WorldView不画孵化可收badge。UI最新a6b758a…，测试8525b419…67/0，孵化仅剩余、成体读许可，仍未实际窗口。
- **M3完整M2依赖已在952形成，不重复合并**：客户端已完成完整并集/正常Main日流程，本地952956e755be724c3abb78114604f8d618d173f9，库a81ca60c04a3dd8ade48c8571df0e1d3dea9c9fcd42234f65b3cfbcc69ee8931。Debug/Release21/21，Main304=正常268+合法fixture36/1691公开Bridge移动步，E/Enter走生产Main；独立复验4642（304+2418+1260+637+23）和另移动1794/869步全绿且绑定稳定，scope不含OS/实际帧率/窗口/包。原producer源M2并集712bd另保来源，不再各树重做相同合并。床旧disabled只为历史旧7f树，不阻952。
- **唯一M3可玩集成树已建**：`husbandry-client-integration-20261108` / `codex/husbandry-client-integration-20261108`，base465。客户端独占Main最小接线、新test_husbandry_gameplay与本模块CMake/verify/文档；以原Core树完成上条的新冻结源为producer，原样消费Core/Bridge/Art/WorldView/资源/UI，不另写一遍相同Core合并。依赖未齐先准备Main/正常日测试，hash到自动接续。通用E链若已足够就不凑生产改动；正常两门→照料/收取/机器→出货→回家睡→次日/孵化，拒绝/满包合法fixture单列，不改World字段假正常。S允许注册两husbandry+一incubation native和对应GD/Art/UI/Main常规入口，作者自测后才交独立验证。仅可迁orchard已绿三guard，不混sale/audio/social；新树独立bin/headless，可local候选commit，不push/PR/App。原Core树不被客户端提交或覆盖，UI仍原主人，必要补丁源头修后再消费。
- **M3-V01/P2动物状态标签已修并在指定六帧范围验收**：QA原63布局图联系图+关键原尺寸抽核发现06孵化2天在960/1280场景文字为粗方块、1920可辨，16出壳960同类；详情状态正确，非Core数据丢失。证据docs/player-experience/20261107/m3-visual-20261108/actual-layout-window/review.md。Core仅WorldView动物label字体/字号/缩放/排布后继修复，保身体/脚底/邻动物、无Core/Art资源改动；单独增量给unified-gameplay消费，原855/5ae及63图不覆盖。修复40bb8c3e06702df93cfe3c2ebaa7696a31aa9534已冻，QA同06/16三尺寸6帧实际重放已过，详情见顶部typed记录；窗口已释放。原587逻辑绿不掩P2；63图非逐原尺寸全审，正常OS/PCK/真人仍未验。
- **M3附加语义/遮挡处理**：美术六原图审查发现牛HUD产物“羊奶”；Root源码核WorldPlay Cow/Goat均返回共享Milk，Content把该ID命名羊奶，已授unified-gameplay唯一Content writer按总负责人最终产品裁定改中性“鲜奶”，ID/描述/图标/价格/配方/产量不变、最终字形与两物种映射验。玩家同坐标遮动物保为待侧向实际场景复现，不能由静帧推操作失败，不在标签修复顺改碰撞/站位。Core自动重叠照料后继61dc3c2仅Auto+test_pasture已localcommit，已读cache/pasture-auto-overlap/freeze-manifest：同新专项旧855 archive8241/1红→61dc8241/0、native22/22/auto长循环、Bridge326/P192绿，fresh archive55c5565e…；dylib仍d547因AutoAct未被Bridge引用未链接，明确同hash原因。统一树可消费61dc精确两文件，独立855证据不套后继。
- **完整放牧已授实现，不再等树**：实际husbandry-pasture-20261108/base952已建，Core唯一实现者，按已读contract29cce918及产品06–18/非雨冬蛋/今日收回/原经济不变。World.hpp追加AnimalRef/Presence及Interactable默认area哨兵，不动Types/ID；共享原五几何供Core分配/Bridge使用，不顺改Native旧CanWalk。确定性有界位分配，点不足回舍，超额分组/分页同ref可选不丢4096×2，原设施优先/NPC不每帧重排；Core Query/Act、双人actor_pos/Auto、Bridge临时session-epoch及室内外renderer同源。Core已落AnimalRef/Presence/共享几何与位置/距离校验，Bridge epoch/分页/召回在实现；Art新增白鸡reader现归美术，Core只WorldView消费。只成功new/load刷新临时选择，P1 token独立复验；Main/UI/资源/格式11不动，先交稳定DTO后原owner接玩家入口。Core已localfreeze855f734663a3ea5c64e4f90b7bf307c2a342053c，cache/pasture-handoff/api与manifest为准；正常Bridge实际移动/放出/室外交互/召回已自测，独立者已用git855只读快照+匹配库d547e5a9…fresh8源复验native8235/0、实际Bridge326/0（普通移动放出/交互/召回、8192group/page/末index、epoch失败保/成功new/load失效），输入/fixture稳定clean，cache/pasture-independent/run-_6_fqahe；剩余已收口：原1255/3load后epoch差红保留，仅机械剔husbandry/animal epoch三行的派生1255/0（1041普通+214fixture/923步），其他完整JSON断言不变，与作者派生逐字一致，P1 token23/0稳定clean；证据remaining/run-gi7v1h6c。有限Core/Bridge独立通过，未含Art/渲染/Main/UI。旧3snapshot因临时epoch差保红，仅剔epoch派生1255/0不称原formal全绿。Core855不含尚未commit的美术依赖，Art独立commit已收5ae39d847d2eb640449cb37530b5034345bac6e6 parent855，六文件仅reader/asset，freeze hash匹配，完整放牧玩家UI候选8240已冻，最终Main联动/实际动态/安装包仍由统一client阶段完成。
- **sale候选已完整M2源整合，待后续窗口**：树sale-feedback，HEAD`c9f9a863f6ecf52ce925582a3c33560bfde74efa`，465祖先；库`ad5ea533828a73a703c90aabd9f42b17929029b76b3786754521060e78c375f5`。main有限Core/Bridge/Main/标准入口已冻，Release19/19、完整headless与251输入stable；native5767、Main合法Core档143、UI54，全部旧headless/P1与sleep/shipping/rock过，Glyphs全源check。单一拒收原因、typed真实批次与整批容量预检，不改价格/接受范围/上限；无法完整入账则钱/全部库存/副作用保持，不自动部分卖。旧hugeZhen两条已独立更新更强规则全回归过。UIae9e384…，测试最终9ea5bed…（缺/坏字体反向明确），滚读完整结果、禁用商家键不emit。QA已补正常新生活原链58check/886step/0、4.01s exit0 clean且7绑定稳定：真床低潮/E翻石与放石→步行阿珍对话/启用button回调及1键经Main售3，86→99；fresh海星not_bought拒收0/0且24格/钱不变；再采集重访售1，99→113，恢复正常。非World注入、非fixture/viewport/native，证据docs/player-experience/20261107/sale-20261108/normal-route-run。OS窗口/实际PCK/human仍未验，“不收95”密度待窗口，不直接判bug；声音与M3优先，不回main包办全部新功能。
- **三人社交已从契约转实际实现**：world唯一负责新social-player-integration-20261108/base4fa工作树，按root cache《三人玩家社交完整链接入契约》定约。精确消费Content727e四职业/18专属、既有三NPC可见/query/dialog/gift与12心婚后本人门禁，不整World覆盖M3。拥有本树节庆typed事务及旧Act共用路径，完整失败不变库存/钱/领日/成就；Bridge date/propose做active/scene/visible/distance/int64复核，ok/code/message和只读关系/材料/婚期DTO，成功dated/engaged、拒绝invalid_context/rule_rejected。节庆claimed/already_claimed/inventory_full/balance_full/unavailable等稳定码；不得解析中文。仅两处8改12文案、最终Glyphs和自身模块测试注册；Main/UI/Art/WorldView/Types/S11不动。真实bind date(npc)/propose(npc)/claim_festival已核；world已localcommit53feee008af5f0d5b576a6e1f7adbcac73feb765/base4fa，cache/social-core-bridge-freeze-manifest.md实读；277输入稳定、native23/23、verify exit0、social-player80/0、bridge349/0、旧文本布局233/0，Root现场17源/测hash匹配。husbandry/incubation fixture此轮not_run；Core/Bridge已freeze，最终验证库764687dbf411a642e7c5aeb61d0291db7e8206a7276189a61d6ba4dc94cb2a3f（social-verify-commit2前后manifest同），旧6e5a引用不可作最终库；独立快照social-frozen-d6eavh2f排除在途Main/UI。 独立有限关键已过：typed节庆141/0、Bridge80/0、新三人int64/active/closed/moved上下文拒绝108/0且snapshot不变、Core直接12心求婚与真实2+1天婚期39/0；证据测试树cache/social-independent/run-o6k22quz及context-ezw8fhyy，非普通新档全链/Main/UI/窗口/S11并集。解除Main/UI互等。客户端已获同树Main.gd+test_social_gameplay唯一锁，UI当前M3窗口后获SampleUI对话及test_social_player_ui锁，freeze到自动接；command(action,payload)用date/propose和npc，关系/结果更新不重Talk/重置正文。UI已freeze SampleUI934e98ad…/新test73cf7096…，114/0+旧233/M367/fonts缺失负测；Main当前新date/propose路由刷新后原位更新不重Talk，已首轮真实UI集成96/0（含合法关系fixture，正常跨日全链仍继续），移位求婚保留未读正文。CMake/verify仍world单写，已授即注册UI专项，再收客户端完整测试，三人不抢同文件。旧349/0和文本233/0不是完整恋爱/婚后/PCK证据，正常新档材料→赠礼升心→约会/求婚→三日婚礼→本人事件/存读仍需验证。
- **独立测试分工**：五旧formal+两新孵化formal按test-freeze原SHA保留；旧regressions/playbook仅明确产品预期块已更新且块外字节不变。当前孵化8971已全交回，下一只独立复验客户端新合并来源/关键状态，不让作者把日常测试全部转给该角色。未注册的旧模块测试由获S的模块集成人纳常规入口，不能只cache手跑。各层结论区分normal/合法fixture/headless/window/PCK/真人。 M3退出关键差分已证：同Main/music/cleanup，SceneTreeTimer0.1在首大帧后实际0.117ms/1frame结束仍4Ogg/2resources，monotonic累计104.769ms/16frames等待clean（clock-uef_k8a5）；最小独立AudioStreamPlayer四模式均clean，不能归因Dummy/Ogg必泄漏。客户端唯一修正式harness并新testhash，Main已用精确旧dc0a包复现900ms首大帧+Director门声+_quit_cleanly：真实只1.262ms，8ObjectDB/2resources，exit0但非clean。已授仅delivery Main._quit_cleanly真实500ms deadline+await process_frame最小修订，已定点旧dc0a实际包4.690ms红→新Main b01b686源码513.159ms、私有20261108.4新PCK c264a87b1b6c685c38f5cb8a9df1b4aa7300b1a256737fce8b87f34fbe6d78fa实际531.003ms均4/0 clean，正常quit8/0 clean；签名/ZIP/源绑定过，总负责人另独立同c264 early4/0真实512.226ms clean稳定（Dummy非设备），新包关键P1 92/17/14/8均exit0 clean，旧a70f/dc0a及142不追溯称新修已验；其他Main后继复用真实deadline等待块并保本树清理对象/意图时长，禁止整拷audio函数引入尚无的Director字段；完整audio并集后统一函数，新Main另绑退出/P1验证；不提前关闭或篡改旧142/268scope。
- **orchard后继关键复验已闭环，S11正在实现**：客户端独立husbandry-guard-integration commit4fa59fe60851b06ceeebc2c583af9b6a37d6fcd4，World6450e684…/库c10d0b…；恰tree9三bool guard，正式原SHA366/36→366/0+P1token23=389/0，16拒绝/17合法控制与37绑定验证稳定，原952/a81及其4642/1794不冒称新库全验。证据测试树orchard-successor-16g3gtka。S11 rev2合同91151cd0ad032845aa59c9d020e60e55815b8767404d17e4ecc7f4f5cf32e951正式冻结，save11-integration-20261108/base952由策划唯一实现，已local commit391ad8397245445387011031698b2a1eb8e322d7（未push/PR/App），World6481876e…/fresh库bddbf91f…；权威cache/save11/handoff.json/source-hashes.json：已落World布局/四required parser/sap deadline/typed pending/defer-first，Content727e原样同步，三bool guard同时落实；初轮旧计数837/148仅当时，以下最终freeze计数为准。最终作者Debug/Release各24/24、新native1251/0，真实新Bridge两个独立进程各S11 152/0、orchard366、sleep96、P1progress92均clean/stable；后补writer内存一致性保护已重跑，源码/库已freeze并保持，独立关键验收已正式交测试者立即实施：严格11语法/真实1..10迁移/原子回滚/sap deadline/legacy及新pending交付/跨进程与P1 token，不重复全24套。独立已跑原native1251/0、两进程各152/0+token23、matching旧reader14样本全收（v1–9重建非历史档），新增Bridge六坏档27/0验证拒绝/当前快照/文件SHA保持，源库稳定；新增独立Core三人fixture69/0（真实Talk返回首行才mask/坏revision完整Bytes回滚/存读不重发）及合同逐条证据已收口，HANDOFF测试树cache/s11-independent-heart/run-2u992kgc。S11有限关键独立验收通过可供并集，仍非三人真实玩家路径/窗口/PCK/App/正式格式交付；vector分配失败注入未验。匹配完整旧952头+8源oracle已重新编，14旧fixtures先经旧reader绿；新增World/FruitTree布局须fresh全重编Core/Bridge，禁旧objects ABI混用。合法1..10一次迁移，旧heartSeen保留；Talk真正返回新专属首行才标交付，旧错配archive不猜人不阻active，12条件失效延后可重排、离婚不消历史。receipt/UX04账单未实施，App仍10，其他树不升11。
- **UX05-B农田睡前回应已授实际迭代**：策划保持S11冻结，同时独占新sleep-farm-followup-20261108/base561，只改World::PreviewSleep机会选择/必要纯helper/本模块测试与注册。正常只farm种浇必须有经营回应，已有更紧迫潮时/投苗/明确到期收获/安全和shipping优先保持，farm在generic rest前；用当前已知真实作物/照料/确定目标状态，不假称今天种、不承诺未成熟可收、不预言天气/随机/隐藏潮，preview纯读。优先复用DTO，新kind先裁定不自行Bridge/Main/UI；纯crop红绿及雨/跨季/空田/成熟/混合控制，保M2原专项。独立树local候选可，非PR10新gate，不混S11/经济/Types/App。 作者已freeze ee40f625b4f691af172b1a07320aeb2ca8417717，World5b6dc1e9…/fresh库7c149612…；红261/5→最终351/0，Debug/Release19/19，实际Bridge正常种浇到床18/251步/0。独立ee40关键验已过：同最终formal c85旧561完整头+8源351/19红→新World351/0，实际Bridge18/251步/0 clean且绑定稳定；核只PreviewSleep shipping后fallback，雨干/跨季/空田/成熟/优先/未知潮等价/序列化与RNG纯读。证据测试树cache/farm-preview-independent/run-a3xqqta9，作者早期261/5与最终formal351/19分开。独立者现按固定队列转social53后端快照关键验，不重复全23/19套；窗口/PCK/并集未验。
- **白鸡六帧已授生产读取接入**：husbandry-pasture同树godot-rebuild/project/assets/art/livestock-motion-v1新目录与Art.gd白鸡新增motion读取函数归美术唯一writer；已查Art未有Core编辑，Core交回Art读者锁、继续WorldView/Core/Bridge。原样消费已接受PNG ecad77c1…/regions，144×20=6个24×20、feet12,19、0.5world/px，idle0/1、walk2..5，不逐帧缩放重心；原livestock-v1/原函数保留。先稳定接口/reader自测，核心WorldView消费，真实位移才walk，单south不伪称全方向/动画验收。美术自身测试/资源文件单独暂存，禁止add-A同树他人改动；不改WorldView/Main/UI/Bridge/Core。此前M2现成PNG新审已停止，不做第三轮静态重复。 美术reader已冻结交Core：Art25f36bec…仅追加112行、原字节前缀不变，PNG/regions原样；源62/0、最小无rawPNG导入资源PCK63/0、四负例各3/0，clean稳定，证据pasture cache/chicken-motion-reader/result.json。Core已收接口及feet索引/边界区别；美术六文件已独立commit5ae39d847d2eb640449cb37530b5034345bac6e6/parent855，不夹带Core。其后活树Auto/test_pasture新增未提交改动，统一树仅按855+5ae commit消费，等Core后继再增量，禁止拷活树混源；未等于完整游戏PCK/动态观感验收。

- **当前模型分工（用户最新要求优先）**：用户最新“给各个角色合适的模型”替代此前统一降档。总负责人已下发：架构gpt-6-astra/high；总调度、主程序、核心、自动化测试、策划为gpt-6.1-sol/high；客户端、UI、QA、音频、世界观为gpt-6.1-terra/high；美术gpt-6.1-terra/medium。理由与工具回执清单在root cache/coordinator-review-20261108/role-model-assignment.json，总负责人已实际Sol/high，其余11次配置工具已接受、新轮次再核生效。在途任务/Goal/文件锁/进程不重启，检查不因模型变化重跑。后续派工默认不带model/thinking，保留最新配置；旧统一降档及下方模型标注仅历史。

- **统一UI并集已授UI工程师**：social两文件已独立localcommit0acc507ae2bc01baa9a0ced6c34a68150d485eb4，新unified-ui-20261108实际创建/base0acc；同一M3/social UI按共同M2祖先合audio7028设置与saleae9反馈的函数增量，保sleep/P1/孵化/社交正文焦点。唯一SampleUI/自身UI测试writer，不动Main/Core/Bridge/资源/Types，不占窗；已localfreeze3547ac44a21405edcd91d8256aa296a8a9e3cab9/base0acc，SampleUI af90ae4…；audio69/sale54/social114/M367/正文233/跨模态19及自行构建匹配库后的sleep2036/802步均0，构建前缺库失败log另保，正式sleep log为built；UI-only非最终Main/后端/PCK，供客户端集成，CMake/verify最终writer注册。3547后继放牧UI已授同owner：独占unified-ui树新codex/pasture-ui分支，SampleUI+test_pasture_ui，命令animal_targets{offset,limit}/animal_select{area,index,epoch}/animal_action{area,index,epoch,action care|pet}/let_out_animals/bring_in_animals；分页精确Ref不从group_count猜index，Core epoch拒绝保错误，available=false门口可放/收仍给入口。Main由客户端在最终统一树接，不改Core，不占窗，不互等完整实现。
- **真正后端并集已授策划立即开工**：实际新unified-backend-20261108/base53feee008af5f0d5b576a6e1f7adbcac73feb765已创建并正合并，策划唯一Core/Bridge/Content/Glyphs/模块测试/CMake/verify writer；消费S11391ad、farm ee40九行函数patch、sale c9相对465的售卖函数/typed投影原子规则增量，保53 M3孵化/三guard/三NPC/date/propose/typed节庆及12心文案。禁止整World/Bridge/测试覆盖；S11五测试与sale余额批准块、53节庆actor准备均保留。Main/UI/Art/WorldView/资源/Types不改，原owner接线后冻结再消费；不等pasture，之后另增量。新ABI fresh全部Core+Bridge，重点同一库实际三NPC稳定content key/交付mask/legacy存读、sale原子及sleep/farm优先/纯读/P1 tokens。首次统一实测Debug28/28，fresh库4ad705ba…，同库三人真实interact key/revision/mask/legacy/坏revision84/0；schema152×2、orchard366、sale120、farm18、social80/349、sleep96、P1 92/17/14/8均0且源库稳定clean，cache/unified/backend-run-1/result.json。Release28/28已过，已localfreeze c10b46b799c8a29886665f42196abcdb1421381e/fresh4ad705ba…，权威cache/unified/handoff.json/source-hashes.json，独立者完成855后自动联合关键验，Main/UI专项明确未跑不冒称全客户端完成；本地候选可不push/App，原来源freeze不动。 c10有限同库关键独立已收口：三可见近距NPC真实interact/key/mask/legacy/存读坏revision84、typed sale120、普通farm18/251步、原P1token23，四组exit0 clean稳定，cache/unified-independent/run-jvp6552o；追加同新头8源farm351/0及同库social80/0稳定；TryClaimFestival和Bridge date/propose全文与已验53逐字一致（旧141不冒新库运行），remaining-p4__alie及merge-contract-review.json。有限联合已过，合法关系fixture非新档73夜/正常OS/MainUI/PCK，pasture不在c10，不重复全28。
- **放牧后继并集已授同一S作者**：保持c10统一后端树冻结供独立验，新unified-gameplay-20261108/base c10由策划继续三方消费Core855放牧+即将独立提交的Art/白鸡资源/reader，禁止只拿855靠fallback漏动画。允许对应Core/Bridge/Game/Auto及原样WorldView/Art资产和注册，Main/UI仍各原owner；保S11布局与AnimalRef共存、三NPC可见/Query设施优先、临时epoch与P1token分离、sale/farm/节庆。新ABI fresh编译，独立855真实问题须来源修freeze再消费，原c10/855树不回写；最终manifest列c10/855/art三来源。
- **最终统一客户端已授客户端工程师**：当前三人正常73夜原链补实际Label等于冻结12心正文+重开不重发收口后，独占新unified-client-20261108/base c10b46b。消费audio最终ae116f4092df3908f7e82fd168966c90047b3590的Main/Director/所需自然音乐海声与门声资源、统一UI3547及后续pasture UI、social命令路由、sale结果回传；unified-gameplay最终freeze按c10增量随后接，不等其label才开始Main。本最终树Main/客户端测试/CMake/verify/文档唯一writer，UI和规则缺陷回各源owner，按commit/manifest而非脏工作树取源，原树不变。完整audio依赖后保单Director/真实deadline与P1/sleep；Root实查原audio仅home/shop/saloon室内映射，最终Main须加coop/barn沿night钢琴且sea空，same-key不重启/真实门切换才SFX，已授少量受影响Main专项，S11/presence ABI变化fresh全编；实际跨模块链+明确fixture scope，local候选可，push/PR/App仍main。
- **主程序最终交付准备已授实际工具任务**：专属cache/unified-delivery-prep复用既有packager准备可执行wrapper/实际包预检，参数final树/commit/runtime manifest，拒绝漂移，不在final未冻时打包。收全audio自然资源/Director、统一UI/WorldView/Art白鸡/字体和匹配S11+presence库，真实bundle+PCK+Resources隔离槽运行；重点合法10→写11→跨进程、坏/未来档回滚与P1、跨模块一日与既有正常社交driver，不把fixtures当normal。准备真实user://升级备份/恢复说明（旧10App拒11），最终安装依既有授权备份旧App/ZIP/槽，当前不改真实槽/不覆盖安装版；M2人工defer保留。实际包和push/交付仍main，前端代码不抢client。 已实包只读证实a80与fe5默认userdir/slot相同：私有候选暂存project配置单独custom_user_dir_name，记录source/effective配置SHA与明确delta，同时隔离存档/音量；正式安装保正式profile并备份旧档，不能仅靠bundle ID声称隔离。
- **当前最终冻结与独立队列更新**：unified-gameplay已冻d35cdcd2ccbb7b50a49b588396bc1bd097ca30b7/base c10，Root实际读handoff且SHA61a8aa7477873db6faa428317b08e3b617061bbd82865a5baa388eb2be41d093匹配，fresh库0a3d7d62a4b4fa3849aab9f504dac3394ae01c9878c8035c8f890c8e98df4ca3。完整来源855/5ae/61dc/40bb及Milk鲜奶；作者最终专项Debug/Release各4/4、同库联合全绿，原全29/29限早期scope。独立有限交叉已过：测试树.cache/gameplay-joint-independent/run-70nzatvn，manifest全核且输入前后不变；fresh匹配头8源Core9/0（原重叠fixture6+鲜奶3）、同0a3库delivery96/0与P1token23/0 clean，非重复8244/全矩阵。限后端交叉，不套最终Main/UI/屏幕/PCK。
- **放牧UI最终候选**：8240a95fbe31ffadefe7055e5a9fe18484f14389/parent3547，SampleUI dfcc49755ff07ce7d47b70e38a18f24b7ce75ff9606221c0ed23616c55609487；每页6项，update_animal_targets/selection/action协议，release/recall先refresh再action结果，Main透传limit。作者专项26/0及既有关键UI绿，合成SubViewport鼠标入口/放出/精确Ref绿；非真实Bridge/OS。已交client消费冻结两路和最终audio，fresh ABI；主程序负责最终App/ZIP，QA负责实际包窗口。
- **标签短窗初始化阻塞**：40bb原树类型缓存/扩展未就绪导致Main parse失败、0图，90秒结束释放、源库hash不变；不判断label产品好坏。Core已完成原树headless import和Main实例化预检：source-runtime-ready.json记140生产绑定不变、import/preflight退出0、日志无error/warning，源码冻结未改；QA已接原路径/argv继续两阶段三尺寸6图短复验，首次parse error即停。其后第二次2.3秒首错停/0图为QA replay设施坐标文本未还原Vector2，源未变；已授QA修自身driver并headless两阶段渲染预检后一次六图，生产不改、保失败证据，最终标注冻结Core记录重放scope。QA已完成typed六原图实际视觉复验：两阶段三尺寸可辨、无边缘裁切或邻动物身体遮挡；此标签范围内问题关闭。邻产物图标紧邻未扩称全部密集布局；其余HUD重放基底不一致，不作正常流程证据。
- **社交正常链新增独立证据**：454c97b1b9ac9007f72ed60589c945635b768c89同冻结Main/UI/lib独立546/571/621各73夜全0，阿海未约会直接求婚；首次12心实际Label、材料扣减和存读不重复已验，输入hash稳定。测试树.cache/social-normal-independent/run-y0xzrz8s。限旧social的headless公开正常路径，不套最终统一库/OS/PCK；不再重复旧链。

- **后续并集规则**：pasture、social-player、S11均从共同M3来源独立实现；三orchard guard在所有后继保留。模块完成先交本地commit/差分/输入manifest/已验层次，按共同祖先做三方函数增量消费，禁止以某树整份World/Bridge覆盖另一树。新统一候选先消费已冻玩法/社交，S11 parser与布局冲突由S实现者收口，Main/对话UI分别由客户端/UI原owner接，不把生产和常规测试全塞回主程序。World/FruitTree ABI变化必须最终Core+Bridge全新编译；只读投影与动作源同一World。原冻结候选不原地漂移，新改动建后继并更新hash/受影响验证；最终push/PR/App仍主程序负责，Root只写本agent。

- **最终客户端当前真实红项**：d35+8240+ae116已经合入且fresh Core/Bridge构建。社交三人婚后fixture6断言失败与fixture直接释放Main音频资源警告分别保留；实际三人正常新档长链通过不覆盖fixture红。client唯一修测试/接线，S11作者只读核版本/pending legacy/dedicated队列，先证明场景意图和合法迁移再修，禁止为绿跳pending/删实际首行Label断言/过滤日志。其他受影响批次按实际结果，不提前全绿。
- **打包工具新单写锁**：main独立candidate-profile-isolation最终base ae116（初建f44后ff至音频冻结源），独占pack_macos.py显式候选profile参数和非法名/源配置保持专项；允许只读ae116项目产一个隔离样例包并实际PCK只读核userdir/slot/settings分离，不等最终client冻，不冒作最终并集。Root.cache/unified-delivery-prep wrapper复用此选项，避免双层覆写；默认正式无参数行为保持，当前不触真实槽/安装App。
- **下一批NPC只读准备已授world**：自有cache/npc-next-batch，以d35/既有Content与场景为源，优先阿梅/小云/阿山/阿涛，核ID/职业/场景日程与Core定义、Bridge可见、玩家操作、正文触发四层及素材缺口，给分批建议，不改生产/不新造日程。不是本轮交付gate，具体后继实现待明确owner和范围。

- **乡邻第二批实施已授world，独立于当前交付**：盘点实读d35还19人未放行；优先准确ID12阿梅/13小云/14阿山/16阿桃（不是阿涛，阿桃不可婚），已有普通/专属正文与atlas映射。新npc-town-batch2-20261108/base d35/codex同名，world只Bridge npc_visible/必要helper及新专项注册/handoff；新四人严格访店/配偶home场景时段，不改Core日程/Content/Types/S11/Main/UI/Art。普通新档真实公共移动到场→Query/interact/对白/赠礼，补明确合法fixture事件/婚后/存读与旧9人/设施优先，位置素材映射不冒充可玩证据。新批local候选可，暂不消费进正在收口的统一client，不新增当前包gate。
- **统一社交fixture失败因果已核**：三人输入皆CHAOjian10/heartSeen31，S11迁移新dedicated0，婚前首次Talk2心/婚后首次4心，保存mask3；非已证丢12。S11作者逐个实件确认。client获准保原‘已读2..10再婚’意图，用真实Core Act/Talk逐篇比首行与mask1/3/7/15/31后Save11，再保真实求婚/三夜/12首行Label/重开不重；旧10另作真实E逐篇补播控制。生产迁移不改，不直接setmask/清pending换绿。

- **下一玩法钓鱼迁移合同已授策划**：Root实读d35 Bridge仅7场景且interact无FishSpot、无鱼状态/命令，default明确后续开放；原Game已有Start/Tick绿条，但TryCatchFish再调用SimulateFishGame，必须核人工控制与结算一致性。策划自有cache/fishing-port-contract只读产可实施合同：钓点/竿饵钩获得、季时天气/传奇一次、Core体力与typed原子结算、Main/UI输入/失焦暂停/取消/存读、真实条宽/鱼标/饵钩显示；保原鱼表/经济/ID，现存矛盾给依据后裁定，不复制或改点击即出鱼。合同fc5873ea已读且D1–D9已裁定，Core/UI现已获实际后继实施锁（见下），不加当前统一包gate，后续岛等场景依赖仍保完整要求。

- **第二批阿桃白天重叠已授窄修**：world实际发现08–17阿桃/阿强同(340,228)，Query总选阿强；早间正常72/0不能证明全天。总负责人产品裁定允许阿桃站师傅旁，Root已授world仅新batch2 Content::NpcPlaceAt阿桃08–17坐标，优先(348,228)先实证可走与两人分别近距Query/E/G，不可走才给最近合法替代；Core唯一位置，时段/职业/婚恋/阿强不动，不放宽距离、不造渲染偏移。验08/17边界及旧阿强赠浮木解锁船链，当前统一包不混。 旧social-dialog整Content SHA门禁被坐标及继承鲜奶改动触发，Root实读仅Tao x变化并与53核完整HeartEventText逐字相等（aea58f63…），已授world仅本树test_social_dialog_ui.gd SOURCE_SHA一行更新为当前Content dd06979c…；保18正文/字形/layout与起止hash断言及原红，不改UI/不回填旧Content。只读证据cache/architecture-review-20261108/batch2-content-contract.json。

- **候选profile实际包隔离已证**：Root实读cache/unified-delivery-prep/profile-sample/verified-isolation.json/source-after.json；main以冻结ae116制私有样例20261108.6（不是最终并集），PCK0dda7f9fd94a293446c0488a4f534b44bb84ca93a4c96b2edd82621eaf9a4b51，实际包只读probe显示userdir/slot/audio-settings均指独立MidOfChaos-Godot-candidate-profile-20261108-1，与安装版sample不同。源runtime/配置未改，effective配置导出前后同，strict签名0、ZIP CRC和五文件匹配；Main未入树ready、不读写真实槽。pack工具已localfreeze e82f9d72057cb0e267a3abef6104e3eb22fd9f3c/base ae116，恰pack_macos.py与专项两文件、11 unittest绿；--candidate-user-dir显式选项，缺省原配置bytes不变，wrapper绑定此工具commit/SHA复用不双改配置。勿把此样例当最终client包或安装版。
- **client执行接续已解除Goal卡片混淆**：修订社交日志已出515/0（normal24/边界108/真实旧10婚后补播205/预读S11婚后178），仍待最终冻结独立。曾因尝试新Goal被旧blocked卡拒而停，Root已按既有授权直接唤醒继续原睡前目标所需统一集成/交付，不新建/假完成Goal，无需用户再选；live新turn已确认在做runtime/test/fixture冻结，原任务与文件锁不变。

- **统一客户端关键输入冻结及正常链进展**：Root实读unified-client/.cache/unified-client/critical-handoff.json，明确是dirty工作树字节冻结非commit/非整版发布；Main422674cd0bceba77a383e055c60b0d08de7ec000c5ee4129e55004fce5e8f09c，新fresh库330d3a16f5d9b3e492bceff1d916d5a47fec3858fe1b5d08d40cf17997c9ed2c，UI仍8240 dfcc，后端所列八文件逐字d35；原真实10三个fixture与fresh11输入按头/哈希分列。作者同Main/Director新档跨系统初56/0后补好感持久化正式59/0；独立原样同新脚本3bb386…在cache/unified-client-independent/cross-y0oqjzcu实跑59/0，真实普通新档养殖收取→周赠礼→低潮采集→阿珍UI交易→睡眠→S11存读，slot11/周relation8、单Director，155源runtime/旧218快照/新两脚本前后稳定，无fixture注入；不重579旧scope或73夜。统一源三人正常73夜546/571/621作者绿。独立者自有快照正式收口：测试树.cache/unified-client-independent/run-9fzulqq7/HANDOFF.md与verification.json，social515/pasture27/棚舍audio33/慢帧early4共579/0、early真实513.514ms；103源测+155runtime/218快照前后稳定，20来源绑定匹配；六终档皆11/本人mask63/pending空/他二人mask0。限真实Main/Bridge/UI headless非OS/PCK；不可把critical dirty hash当最终可打包commit。client尚完成注册入口试跑并localfreeze，main仅最终commit+完整manifest后打统一包。

- **旧社交正文测试hash双树维护锁**：总负责人另实读old53、unified-client、batch2的HeartEventText至IntroLetter边界区域逐字同，记录cache/coordinator-review-20261108/social-text-hash-drift.json。client获其本树test_social_dialog_ui.gd SOURCE_SHA单行精确更新Content6691fdf…并跑原233，world本树更新dd06979c…；不删起止hash/18文本/字形/layout断言，不改生产。已验579 runtime不变，不因测试维护重复四项；client registered-run-03 PID83575已确认在跑，不重启。

- **最终统一source后继UID补齐**：client已localcommit c7ad94a1e7b38a772789a49ba9ba7289067fb490，Root475输入匹配记录cache/architecture-review-20261108/unified-client-final-source.json；其后ab96b05a524555bcd5eb581814a6edbaa09cacf2仅新增AudioDirector.gd.uid，独立者核字节与579快照原UID同、155runtime全同、gitclean。最终manifest已另存.cache/unified-client/final-handoff-ab96b05.json SHAba556970002980526c8d6be48567e97f60bf07be88d162d00b5842ddc38b532b，绑定ab96+外部库330d；旧final-handoff.json仍c7保历史，不用它匹配新HEAD；仅metadata不重复579/59。main已获直接新candidate profile打包/实PCK关键验授权，完成身份/预检后QA唯一实际窗；旧延期native discard保持不重试。
- **钓鱼Core/Bridge实际实施已授，不再待合同确认**：Core唯一拥有新fishing-core-20261108/codex同名/base d35，World.hpp会话typed类型、WorldPlay鱼函数、World仅鱼交互恢复窄段、Catalog两个FishAvailable共用时间谓词、Game仅旧人工钓鱼输入/显示适配、Bridge鱼接口和必要new/load/tick、test_fishing_session.cpp/test_fishing_bridge.gd及本树注册。Types/ID/格式11/鱼表/价格不改，Main/UI/Art/音频不动，当前d35/c7/ab96原树冻结不回写。新ABI全Core+Bridge fresh编译，先交具体DTO/schema让UI并行，local候选commit可，push/包仍main。
- **钓鱼产品D1–D9最终裁定**：v1合同unified-gameplay/.cache/fishing-port-contract/contract.json SHAfc5873ea6eed893f2450a742635cbc0880f49164db3070c39ff257a6eeaca951保持，planner追加decisions-final绑定。人工>=.55确认或>=1自动同一earned结算不再Simulate，<.55早收逃鱼；Auto/旧直接模拟保判定成本不二扣。真实合法有候选且stamina>0起钓一次8*RodScale可扣至0，无候选/零力不扣；取消/早收不返已付体力且无饵XP。鱼+宝物+垃圾整批原子，容量失败库存/lastFish等/XP/传奇不变（已耗体力和时不返）。Catalog end26是次日02:00，双overload单谓词含端点/当前日季节天气。合法saved4字段恢复新token不重扣/不发奖；非法Bridge候选显式recovery_cancelled，纯World parser保roundtrip，badload保session。有效鱼帧先世界Tick一次再鱼/条件复核，4游戏分钟/秒，暂停失焦双冻/回焦中立。真实条宽与实际竿饵钩DTO，不泄露未获鱼名；供应/后期场景继续另批，四水域不宣称全迁移。
- **钓鱼UI与独立测试实施锁**：UI独占新fishing-ui-20261108/codex同名/base c7（UID后继仅元数据），仅SampleUI钓鱼面板/helpers/专属键与test_fishing_ui.gd，合同和以上D6/7/9已定可直接做，不互等全模块。command fishing_hold{session_id,axis}/release/confirm/cancel，状态/结果原位绘DTO，不推进Core；Main后续由客户端整合。独立测试者自有cache/fishing-independent及自己测试树tests/test_fishing_contract.cpp，对d35固定旧三红→最终同测新源，session/原子/跨午夜/恢复补边界，不改作者formal/生产、无窗口。UI和Core都保既有其他改动，当前ab96包不混钓鱼。

- **NPC2功能冻结与正式snapshot测试维护**：world3059126a999f0badc997c5e5afcc21bd4fec451e/base d35，manifest npc-town-batch2/.cache/npc-batch2-handoff/manifest.json，库8f22dbc35d781d70b05ec60e6a5c86347ff6d855a81777e3a9d787868973220f。作者普通四人200/旧六126/scene250/时段144/事件72/旧阿强船11/social349/pasture331/正文233皆0；不把fixture/Bridge当Main窗口。Root实读epoch递归报告，原Main268/15仅husbandry.epoch与animals[n].epoch，16比较其余字段同；已授world本树正式persistent_snapshot只剔这两类临时字段，保focused和全其他断言，保原红→定向268重跑/local测试后继，不重复其他生产矩阵、不回写ab96。tester鱼baseline结束后接有限NPC2正常/旧船独立链，不冲当前包。
- **NPC2美术一致性独立后继**：美术实际Art.npc裁片审查12医生/13书店/14矿工具象一致，16旧水果篮与造船学徒不符；总负责人已授自有cache透明正面静帧候选（围裙/木工道具/木料、保28px/脚底/风格），未生产接入、不改Core职业，非多向动画，不挡当前ab96包。V2已产品选定并实审：13×28透明PNG SHA6d1e9122094a9a8644ea60599ed0c92dfb0b7cfdd8d97b55014990b9c9f15d29，234像素单连通/alpha0或255、Art._native幂等/脚底(6.5,28)。Root现授美术新npc-tao-art-20261108/base3059126，仅Art.npc id16窄分支和assets/art/npc-batch2/tao_carpenter.png/import/来源说明/最小reader测试；原字节接入不再生成、不改通用_native或其他NPC/坐标。先headless实际API及最小PCK导入资源验证，真实同屏窗在QA统一包后排，local候选可，仍只静帧非动画。
- **钓鱼供应提案已读待产品裁定**：同合同目录supply-proposal.json SHAa2d458d737122259ade69c874f79c6399b2599c07263d4ae0c31acbd868efbe5。S2/S3货郎两钩新买价40/80为提案（旧卖20/40），S1沙虫1→饵1与S4买饵6也仅提案；实查饵仅消耗无现成正向作用，不将可获取冒称有效用。Root建议先两钩供应，饵新供应先定合理作用再实施，无饵可钓保留。供应新Core typed原子事务/真实货郎日/scene/query/距离、旧种苗不变由下轮world接，当前未授生产，不塞当前包。

- **两钩供应实际实施已授**：PM批准S2倒钩40/S3精钩80，各1件，保旧卖20/40/库存被动效果，无限购耐久装备位；S1/S4饵新供应暂停实施待有实际收益合同，保无饵可钓与完整后续目标。world完成NPC2 helper后新fishing-supplies-20261108/base3059126/codex同名，只新增World Supply类型/事务、Bridge新offers/buy及本树测试注册，不碰Core作者鱼会话/结算/Catalog，不改Main/UI/Art/Types/format。接口fishing_supply_offers与buy_fishing_supply(offer_id,revision)，0倒钩/1精钩/rev1白名单、固定1件；真实货郎日/scene/距离/query、精确容量/钱原子、fishGameId活动busy；保种苗24价原入口。UI同fishing-ui独占现种苗面板渔具分区与buy_fishing_supply命令、update_fishing_supplies/result原位，DTO价/状态、不另造钩效果/鱼饵入口。正常筹钱购买/S11往返与fixture边界分列，当前ab96包不混。
- **供应冻结与钓鱼后端并集已授world**：供应61bad5d95e3149b4500a9db3e0a5ca352fb36442/test-only parent bb58c39；最新库5898132，reason_message中文DTO21/0，旧正常32/边界28/native32及完整headless在增量前单列，manifest已读。新fishing-backend-20261108/base ab96，world独占Core/Bridge/CMake/注册合并，先NPC305+epoch维护+供应，待Core最终冻后自动消费v1并fresh全Core+Bridge；保hotfix pasture_reason UTF8一行，不覆盖Main/UI/Art/audio，不混饵后继。新增active/paused供货/种苗拒绝保钱库存sessionclock有限并集测试，client消费最终单一ABI库，不自拼live树。
- **统一.7包身份差异已定点独立核**：main已导出ab96私有.7、strict/ZIP源476绑定稳定，原同ID重签全文件相等检查红保留。Root独立只读现两私副本：LC_CODE_SIGNATURE offset802608/size19808，完整[0,802608)逐字相等，22差均804416..804437全在签名blob；报告cache/architecture-review-20261108/unified7-signature-prefix.json。PM另核原件仅LINKEDIT两尺寸与codesig.datasize三字段归一后整个802608前缀相同（UUID/18commands/全sections同），strict0/ZIP五文件/新profile通过；Root已裁定身份可继续，不再以签名blob逐字相同为gate。PCK afedfab82428700b54025c62bfda7a9068d4018fde86f0795b1d0cee08ceb7bf、ZIP c5fa48e287ab4e6c7763fa0a52cccb31d7dfc3abe4252e13b87084a4d9571266。main现包resource/S11/P1必要headless后交QA，保rawhash不同/旧误拒，不重导/不降为仅text段相等。

- **sleep测试维护已收口**：unified-client-test-maintenance-20261108/base ab96，e4c530684f47d61b2fd697476cc84335d2f628b3仅test_sleep_ui.gd；逐字段六差只有/husbandry/epoch，去该跨实例比较同时新增六个同实例sleep不变断言。生产不变、lib330d；显式Main音频shutdown+真实500ms退出消除资源泄漏，原2036/6+10 ObjectDB/2resources留证→2042/0/clean。handoff在.cache/sleep-maintenance/handoff.json，Root已读diff；钓鱼UI尚未消费时不能称该树已绿。

- **钓鱼客户端接线已授client**：先自有cache只读函数设计，空间余量由PM确认后新fishing-client-20261108/base ab96/codex同名；独占Main钓鱼输入/physics/模态/P1恢复与货郎buy接线、新test_fishing_main.gd，不写Core/Bridge/UI/Art/audio。消费Core .cache/fishing-core-prep-20261108/api.md revision1，最终用fresh冻结库与真实DTO；World::StepFishing唯一tick，Main活动/暂停不再tick/move，失焦与guard清held，invalid/stale不据文本关闭，终态看state。UI预备d4b03794 fixture51/0，后续须合独立UI修复避免倒退；未证完整钓鱼、无窗口分配。
- **NPC第二批独立交互已验**：绑定3059126/lib8f22，测试树.cache/npc2-independent/HANDOFF.md与NPC2-HANDOFF.json：五人Bridge正常路线100/0、原阿强船11/0、真实Main输入队列E/G五人71/0；阿桃348,228/阿强340,228分别正确对白与赠礼，139tracked源对blob、库/快照起止稳定。限source headless synthetic，非OS/PCK/艺术，尚不混ab96当前包。
- **旧playbook钓鱼前提维护已授Core**：Root实读三红482/771/1339，旧直接dt .5/.35/.1/.2、无有效session只写fishGameId及Home起钓与已定新入口冲突；仅三块建立真实合法session/钓点/时天、等总时长拆<=.05，buff fixture保同session固定bar/pos/prog隔离比较。保原进度回退/buff有效/有效ID与条位置断言，新增非法dt/Home拒绝由session专项覆盖，留原红，不以删断言换绿。
- **接口实际产物联查已作**：Root实读Core首actual-active/terminal DTO，发现bait_policy_label已有乱码，交Core显式UTF8+exact回归且保原红；重建后bridge-utf8专项29/0含exact中文，Root实读新active/terminal DTO均正确，旧红保留，尚非最终Core冻结。供应schema offers.reason为稳定code而UI直接展示，已授world additive reason_message中文字段、UI显示该字段不据文本决策；合法available=false仍展示两钩/禁购，不提前丢行。相关证据cache/architecture-review-20261108/interface-review-fishing-supplies.json，均不混当前hotfix。client已收到真实DTO与TravelCart result.fishing_supplies准确位置。
- **阿桃静帧已冻，前台QA短验已授**：npc-tao-art-20261108/edb254d66ce34c8c492e26fc825243fef35054da parent3059126；五文件仅Art id16、approved PNG/import/README/reader，Art7e574e…/PNG6d1e…；实际source7/0、无raw PNG最小PCK7/0，其他27NPC像素对基线一致，manifest已读。QA现独占短前台，用匹配NPC2 lib8f22、真实Main公共移动到阿桃348,228/阿强340,228白天同屏，三尺寸至多六帧、current snapshot/hash、有限退出，核脚底/职业辨识/遮挡，非OS/PCK/动画，不重复71/100矩阵；完毕立即释放，当前hotfix未进入图形阶段。
- **阿桃同屏实际画面发现遮挡**：QA三尺寸真实Main/WorldView/Art+lib8f22、公共移动/两人E均过、source/lib hash稳定且exit0clean，前台已释放；Root已看三张原图，中央师徒被树冠明显遮盖，职业特征尚不可认定清楚。已派QA只读定位具体树/遮挡规则，PM裁处理后再给WorldView唯一owner；禁止偷偷移Core NPC/无故重生PNG。source/PCK reader绿保留，实际艺术辨识不先报绿。证据docs/player-experience/20261107/tao-same-scene-20261108。
- **树遮挡显示后继已授美术**：PM裁仅decorative plant id>=3后绘矩形盖实际身体bounds时alpha .20，保护player或snapshot可见且距player<=32的NPC，远处/隐藏不触发；保持树/NPC位置/碰撞/Query/Art/大小及其他建筑家具规则，离开恢复、边缘稳定，必要仅显示小滞回。新npc-occlusion-20261108/base edb254d，美术独占WorldView相关片段与专项，先headless/localfreeze后QA三尺寸+离开/远处控制。复验公开侧向接近，避免player348,233自身盖Tao下身，不能挪NPC凑截图；不混当前UI-only包，前台待架构另排。
- **树遮挡后继c3c已冻、QA短窗已授**：c3c625f63a3606ae394b51099e14dd1a76538561 parentedb，仅WorldView073ee7f…与专项；Root已读diff/manifest，真实纹理bounds helper15/0（非Main）。.8尚未出包时授QA立即一次有界新子目录同景三尺寸/公开侧向接近/两人E+离开远处控制，保持Art/NPC2库原绑定，首真错停后释放。.8若先就绪则优先，主程序打包不受影响，不混本次UI修复包。
- **afed实际包必要缺项补证**：main P1 suite92/save17/reopen14/startup-close8、migration fresh reopen4、early4（516.652ms关闭/流清）报告0；Root实读actual-pck/sleep-rock verified-stage与result：正常程序E/1/2/Esc两睡+零力还石74/0、678步、afed绑定/源包/受保护文件stable、exit0clean，非OS/真人。该原包不改/不安装，等UI hotfix新包定向复验。
- **鱼饵产品后继已批准但不混v1**：策划.cache/fishing-port-contract/bait-decisions-final.json SHA69ba6aa67bbc3e691a051958008dd5732aab464f6728e0b97f4ee7bb8e8bfad9；v1冻后人工无饵/普通/精饵离区每秒回退.18/.12/.06、在区+.45，按已选hotbar明确选择，caught全批事务才扣，active锁配置，原4字段+hotbar/inv恢复，旧Auto不变。实际效用落地才实施S1沙虫1换饵1/S4货郎购饵6，当前world仅S2/S3钩。不同progress影响旧RNG轨迹，不声称每局固定加速；文案‘脱离时进度流失更慢’，收益比例仅模型。完整鱼场景目标保留。
- **鱼Native冻结与后继实施已解锁**：native9c433f6a1a3036b3a7b97d9117b3b06188c107d3/fishing-core cache native-freeze已读，作者19930/0，Bridge未最终冻。独立tester获精确commit私有8Core/头fresh快照跑原24+72+10共106预期，session GD仍待Bridge，不等无关元数据。planner获新fishing-bait-core-20261108/base9c，独占World.hpp非持久Session选饵/只读效果API与WorldPlay人工Begin/Step/Confirm/Recover/事务必要manual分支、新native专项/CMake；依69ba合同实际实现hotbar选饵/.18 .12 .06/成功原子扣所选，保Auto/表/ID/格式，无Bridge/UI/Art改动，不写v1作者树。world先收v1并集，后继另冻再消费freshABI及S1S4，当前UI-only包不等。
- **独立鱼Native106已验**：husbandry-tests-20261107/.cache/fishing-independent/NATIVE-HANDOFF.md与native-independent-handoff.json已实读，9c私有完整头/8Core fresh同对象三测24/0+reward10/0+corrected time72/0。原24/10 SHA不变；time原fixture误用yearend111/newyear0，原72/2留证，仅日期改112/1、布尔预期不变，同修正版旧d35仍72/18→新9c72/0，不能称原fc307原字节绿。限Native，Bridge session五组仍待最终冻，Main/PCK/真人未由此证明。
- **磁盘余量协调**：已发生239MiB时新树检出/编译ENOSPC；PM统一派audio/main仅清其自建已停可再生cache，保原素材/试听/日志/manifest/正式槽/安装App/当前.7，其他人不重复删除。PM最新实测9.7GiB已放行，Root已通知UI hotfix/client fishing/Main/美术按既定独立树和必要fresh构建恢复；只读余量不作为永久容量保证，避免全量复制/导入争用。


- **.7签名尾差最终原因已闭环**：main解析同ID私副本SuperBlob有效length1808，slot0 CodeDirectory1752/slot2 Requirements12/CMS8均逐字同，22差恰signature+1808起落在预留19808内有效槽之外的尾部余留；不是代码或有效签名差。signature-slot-analysis.json保证据，原件三尺寸字段规范后非签名前缀SHA7d65b0ff…相同。wrapper新增audit-existing复用原afed PCK，保false-negative，现main做资源/Schema11/migration/P1关键包检后交QA，无重导/旧链。

### 架构决定：延续 C++ Core + 原生桥接 + Godot 表现层

- **Core：** `World`、`WorldPlay`、`Sim`、`Content`、`Catalog`、`Play`、`Path`、`Auto` 决定日期、潮汐、农牧、战斗、随机、关系、任务、奖励和持久化。保留现有文件与函数边界，不新建被§14否决的模拟模块树，不在GDScript复制成长/价格/掉落/任务规则。
- **Bridge：** `godot-rebuild/bridge/tide_game_bridge.*` 负责受校验的玩家命令、Godot类型转换、只读快照、可见场景与服务入口。执行时重新核对地点、距离、当前状态、物品和索引；不能仅依赖UI按钮的可用状态。移动统一经过现有 `walkable_in` / `can_traverse`（Core可走规则加样板建筑底座），Godot渲染和点击寻路使用同一结果；新增场景几何须同步验证，不再各写一套碰撞。
- **Godot：** `Main.gd` 编排真实输入、模态/失焦暂停、路线与场景刷新；`WorldView.gd` 只表现世界快照；`SampleUI.gd` 显示信息并发出命令；`Art.gd` 管像素资源裁切、色板、原生尺寸和缓存。界面与绘制不能直接修改Core字段。
- **剧情：** 触发条件、解锁位、任务状态和一次性奖励归Core，正文沿用Content，Bridge只投影已解锁内容。UI按稳定的内容类别/ID识别剧情，不用“最后8页”等数组位置当含义。手账正文、战斗提示、实际委托必须对应同一状态；已读页可重读，不靠反复弹窗增加剧情量。
- **存档：** 接手时正式HEAD写 `CHAOjian 9`，本轮矿洞升级为 `10`，验收与交付见§15.13。继续兼容合法旧档（包括8/9），10保存怪物AI、一次性逃跑判定、战斗冷却与剧情解锁。Load先在候选World完成解析/校验/安全站位处理，成功才提交；坏档、未来版本、未迁移场景或写失败均保留当前状态/旧文件。测试独立存档，保留 `user://saves/sample-slot1.txt` 与旧版存档隔离。
- **接口变化：** 公共命令沿用 `ok/message` 结果与快照刷新约定。新增字段先说明来源、类型和失败语义，由当前Bridge单一负责人加入；不要让多个对话同时重排大字典、枚举或UI面板。改存档须同步原格式与新格式回归、Core和真实扩展验证。

### 接手基线盘点与验收差异（历史只读核查，2026-11-07；修复状态见顶部）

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

**2026-11-12 已核的Godot待迁移项（归上列第4项，尚未派工）：** 只读检查绑定正式12.8源码c867a313066c296ed2ee4b658ccb966a92a9c26a；证据`.cache/coordinator-review-20261112/full-game-followup/player-choice-gaps.json` SHA `c69f2aa5402a5f3853ae8a96c3f36c166a003738e3534e3d0403a536edf04b18`，架构已逐一核6源Git blob一致。

- [ ] **开局七种农场选择及说明接入Godot。** Core已有farmLayout、相应存读与海滩规则；该正式版Bridge new_game仅seed，Main/UI开局只有继续/新建/退出，没有七农场选择流程。§6与§10.1 F-UI既有完成勾选属于原Core/raylib证据，不代表Godot已接。
- [ ] **技能5/10级职业分支选择与下水道重置接入Godot。** Core已有TryChooseProfession/PendingProfession/TryResetSkills；该正式版Bridge/Main/UI没有职业选择接口，SceneSewer不在支持场景中。现Core技能效果和§6完成项保留，玩家选择/重置入口及Godot闭环仍欠。

上述仅归入既有完整范围的迁移欠项，不构成新总计划或本轮实施授权。当前矿车/采石场/鱼塘三图QA保留同一任务；等待期间原因未知，随后同turn已开始固定输入与最短无头检查，未重启/另派。不为这些后继欠项唤新owner或另开窗/包，正式12.8保持。后续具体优先级与单写派工仍由现协调入口裁定。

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
