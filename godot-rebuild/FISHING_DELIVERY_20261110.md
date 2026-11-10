# 2026-11-10 基础钓鱼正式交付

## 实际交付

- 安装应用：`/Users/jiangzhiwei/Applications/潮间带·海风新章.app`；ZIP在同目录；CFBundleVersion **20261110.3**，bundle ID `local.midofchaos.rebuild`。
- 正式 profile 为 `MidOfChaos-Godot-sample`。候选使用独立的 `MidOfChaos-Godot-candidate-fishing-20261110-1/2`，没有将候选改名当作正式版。
- 正式 PCK SHA-256：`8fa1e928ad57f67059aa76336fa8376c01308b2285236b8eca5fc7de9a3878fc`；ZIP：`6023dd26ed57ae326e666c5ec96f63b6ca3e320b99743f5ef123d277ae751361`。
- 旧20261108.2应用/ZIP已实际校验备份，路径：`/Users/jiangzhiwei/Applications/潮间带备份/20261110-钓鱼版升级前-145106`。含verified-backup.json及原件移动副本。本机正式slot/audio文件原本不存在，安装和隔离启动后仍不存在；没有迁移、生成或覆盖真实玩家进度。
- 装后实际运行安装目标的 `Contents/MacOS/Intertidal`，再进入其捆绑Main，私有save/audio覆盖下启动并正常退出：4/0，exit0，无错警，音频真实释放516.044ms。App关键文件起止相同，codesign深度严格校验0。此项是headless/Dummy受控启动，不是OS原生输入或真人游玩/试听。

## 来源与行为

基线main `1b692693c792f55c0072cf10add1254c008bf295`；后端固定673a458、界面2079203、客户端生产3351708及睡眠测试维护6abca5b；终态提示小修完整78891f1→2671e006。发布后继只增加验证工具/脚本兼容与文档，项目/Core/Bridge运行输入保持2671不变。

匹配源库为 `87b02e6ed564a15561ed8961b42e40ab5b647df44cbcffe958bcbff1caa8f3a9`；签后包库为 `863afe0374dce0eaeee3a9326ed9e2d5a80658b83835ecef60651177c84128c9`，raw hash不同。规范三处签名尺寸元数据后完整非签名前缀相同；不把签名后字节差异称作新逻辑。

接通钓鱼移动条、55%手动/100%自动、取消、暂停/失焦、P1保存失败保护、S11会话恢复；钓鱼活动只由Core Step推进一次。通过真实路线购买两钩后再次钓鱼。新后端还保留已冻NPC2场景/日程与供应原子事务。未混鱼饵v2选择/效用、额外音效、阿桃新素材或树木遮挡后继。

## 验证层次

- 后端与UI来源各有独立结果。UI204/0和记录DTO21/0不代替联合Main或PCK；后端原raw P1 92伴4个ObjectDB警告保原红。
- `.1` PCK `1ad006d8…`：资源97/API31/Main165/quit6、P1 92/17/14/8、两睡/零力还石74、legacy10→11写6/跨进程4/截断拒6均0失败/清洁退出。正常睡后和还石后实际写出的字节另留三个私有checkpoint，每个新进程经Main继续：新增15+14+16+14=59/0；仅8选定字段、完整preview DTO及重复E/文件不暗改，不冒完整世界快照。原74保持独立计数。
- `.1`实际窗口检验钓获/双钩/睡眠，通过范围保留；取消后旧“鱼咬了”仍可短暂显示的真实红另存，未安装此包。
- `.2` PCK `ae7ffe3a…`：同UI/库，仅Main终态通知变更；实际资源97、notice28、Main165、quit6清洁退出。notice包含实际终态路线及合成异常DTO防御，不能将合成输入说成真实后端故障。
- `.2` QA全12张三尺寸图受影响范围通过：terminal39/0、正常青菜种植睡前58/0。终态提示与结果一致；两睡卡、未知预报字段保护及取消状态可读。prep数组为空，非空准备事项未在该窗口覆盖；不能扩成完整睡前全场景已验。报告来自QA分支 `player-experience-qa-20261108/docs/player-experience/20261110/fishing-pck-2-review.md`，提交2b8436c。
- `.3`正式PCK独立身份/资源97/API31/notice28/quit6/P192及全资源清单通过；不是用候选结果直接代替正式包。实际安装后再核版本、全App复制一致、ZIP、签名、真实文件状态及启动退出。

### 正式与候选的精确场景差异

原“仅project.binary变化”比较器真实拒绝并保留。两包实际Main.scn均675bytes，除offset499..502外逐字相同，差值精确对应唯一根节点的 `_bundled.node_ids[0]`：1922859593→992159356。完整SceneState/其他bundled字段一致：单Node2D Intertidal、script res://Main.gd、0连接。规范这一特定字段后全675字节SHA为 `e66739a762d387f48f555ef69c045afa258cfd205528a9064d31927544e53924`。完整145资源另核，其余仅项目profile配置差，唯一设置变化custom_user_dir_name。例外严格绑定ae7ffe/8fa1两个包、确切路径/raw hashes/长度/单元素，不是未来导出或所有scene的通用白名单。

## 可复验工具与边界

正式P1测试已按真实时钟清理音频、使用私有配置，全部旧断言保留；e1b7测试维护注册钓鱼Main/退出/notice。客户端直接Python快速17组、完整23组已过；本发布树已通过macOS自带Bash3.2实际启动完整客户端入口，23组子测试全部passed/full、进程退出0，日志和源输入起止绑定在 publish-wrapper-full；这不等于更宽的默认verify_sample全部原生/窗口套件。argv派发测试仍单列，不当实际套件。macOS Bash3.2空数组展开原红保留，本次只修client分支一行；backend可选空数组同类问题保留另续，不混本轮锁外改动。

日志/源hash/失败图/PCK/安装收据保存在根 `.cache/fishing-delivery-prep-20261110/`；Root独立证据在 `.cache/coordinator-review-20261110/`，大图/缓存/玩家文件不上传Git。正式库不提交二进制；源码启动必须使用与Core/Bridge匹配的构建或已核87b02。安装后App可运行与根源码是否实际运行分别记录。

完整游戏目标保留。四季、更多地图/后期、完整剧情/角色、真人体验和长段听感仍须继续；延期的旧OS原生discard路径不因程序控制退出测试自动算通过。
