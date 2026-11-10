# 2026-11-10 选饵与双钩版交付

## 已安装版本

本机 `/Users/jiangzhiwei/Applications/潮间带·海风新章.app` 和同名ZIP已实际更新为 **20261110.6**，正式profile为 `MidOfChaos-Godot-sample`，保存格式仍为11。

- 正式PCK：`1a544db2d9b95c54f76edbc74c3a5ea019c6a7422be7a06f53ae11016986f64c`
- ZIP：`d5f8761476be70313ea83c60784bb067bd59158ae2c897ed3d2e6e5bee94397e`
- 固定生产源码：`8590ee48bd5230a08221d7780b8c6bc094584682`，父提交为 `fe04153e9452313750fea85dc267da818f372798`。
- 原生源库：`65991a6fb6540704f9537d5be102d96e06c311aed4dd6e7b12bb85930ffffcd3`；签名包库为 `530e7187f098a6ccb3325fcb63381aba5a99f64e8949f3cceb44b857d59df76d`。差别来自签名，已核非签名内容，不以raw SHA相同描述。

## 实际行为

玩家从快捷栏明确选择这一杆使用的鱼饵。普通/精饵离开绿条后每秒分别回退12/6个百分点，无饵为18；留在绿条内的增长和55%手动、100%自动起网规则保持。成功奖励整批提交才精确扣所选堆一份；最后一份腾出的格子可用于奖励，仍不足时全部回滚。旧直接/Auto模拟规则保持。

工作台沙虫1换鱼饵1，货郎普通饵每份6金，倒钩40金/精钩80金，供应revision为2。面板分别显示本杆饵、该格真实余量和下一杆预选，不把原始锁定数量或奖励数量当剩余饵。四种钓鱼声音按typed会话事件播放，存档恢复/旧结果/重复终态不重播。两钩的灰色倒刺/金色平滑轮廓经生成素材、现有色板和原生24px输出接入共享Art入口，商店、背包与快捷栏一致。

Main终态消息严格门槛、P1存档保护、交易排版、客户端Bash兼容修订及原背景音乐保持；v3音乐试听、后续文物命名和未冻结其他工作不入本轮。

## 来源与验证范围

生产来自world `25a3b126`、UI `59387ff7`、audio `ac10599c`、client `35e53dd2`；以已发布b80基线并集为fa515，独立test-only退出维护后为fe041，最后Art双钩7文件为8590。维护仅消费874e914的五driver共21行新增，P1与既有版本逐字相同未覆盖，原断言保持。

- 作者35e53冻结源码：完整客户端入口23子测、正常选饵Main65、P1 92/17/14/8通过。独立固定Main输入61项/49physics通过，含程序键、直接焦点通知与合法双堆fixture；不是OS输入。
- 实际.4选饵候选PCK `a06f4c23…`：资源105、v2 API/DTO37、Mainbait65、notice28、Main183、quit11、P1 92/17/14/8、early4均零失败/exit0/无诊断，153资源profile已核。QA正常流程98项/15图确认选饵、三商品、双钩与捕获余量，发现两钩空图，原红保留。
- 首quit包检查误沿用v1的6项计数，实际v2新增5项音效断言后为11/0；原验证拒绝保留，新严格11项同包复核通过，没有删除游戏断言或改包。
- .5双钩修订PCK `11329b81…`：实际原钩专项12、Main真实共享icon及正常退出14、资源105、157资源profile通过。除Art外所有共同编译GDScript和签名native与.4逐字相同，未重跑无影响12组矩阵。QA新档正常捕鱼/售卖得139金，正常购买两钩后余19金，双钩各1、饵5，三尺寸商店/背包详情/快捷栏12张原图逐张通过，74项零失败，正常退出并释放窗口。`pending_image_review`是运行结束时历史字段，最终报告为准。
- .6正式包：资源105、钩12、Main共享icon/正常退出14、profile157及只读导出结构检查通过。对.5全157资源比较，只允许本对照中经解码证明的profile字段及675字节Main.scn中499–502的root node_id；值2123540316→1581854452，其余完整Bundled/原字节相同。UID缓存69条/3539字节逐字同；二进制配置19字段中仅profile变，另18字段encoded值相同。不是场景/UID整资源白名单。
- 实际安装后从 `Contents/MacOS/Intertidal` 启动包内Main，以测试私有slot/audio覆盖运行4项、exit0、无诊断，514.755ms真实时间音频关闭/流清，严格签名0，应用和ZIP身份稳定。

原后端full-regression的movement/husbandry退出警告由旧新库同脚本对照定位为测试生命周期，显式shutdown与真实500ms等待后，compat3045/movement1794/husbandry268/farming2386/seasons447及P1多进程定向clean。原full失败完整保存，未重新跑完整后端矩阵，两个optional Native fixture仍未运行。

## 备份与证据

旧正式.3 App与ZIP已实际复制并逐文件/哈希验证，保存在 `/Users/jiangzhiwei/Applications/潮间带备份/20261110-选饵版升级前-161351`，`verified-backup.json`含完整清单；原件另移入该目录，未覆盖此前11月10日备份。正式slot与audio-settings原不存在，备份、安装和隔离启动后仍不存在；不能称已备份一份原本不存在的存档。将来回退应用时须保护届时最新玩家进度，不能自动回滚玩家文件。

主要本地证据入口为根 `.cache/fishing-v2-delivery-prep-20261110/`：.4 `targeted-headless-handoff.json`，.5 `targeted-hook-handoff.json`，`candidate4-vs5-exact-metadata.json`、`formal6-vs-candidate5-exact.json`、`install-result.json`、`installed-launcher-smoke/verified.json`。安装阶段result的startup_pending是当时状态，最终启动状态以后者为准。独立QA正式报告在其工作树 `docs/player-experience/20261110/fishing-v2-pck-review.md` 与 `fishing-v2-hook-icon-review.md`，包含原图/DTO/正常取得与未测边界。

这些证据分别证明已述源码、实际PCK、程序操作画面及安装启动。完整游戏迁移、原生OS事件、真人长期游玩和真实设备听感仍未据此完成，完整游戏目标继续。
