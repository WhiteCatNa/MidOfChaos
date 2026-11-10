# 2026-11-10 起钓前准备提示交付

## 已安装版本与行为

本机 `/Users/jiangzhiwei/Applications/潮间带·海风新章.app` 与同名ZIP已实际更新为 **20261110.9**，正式profile为 `MidOfChaos-Godot-sample`，存档仍为11。

- 正式PCK：`6c1ac73f6935b3a5ed2c6c0861338da0c59defb96fc474ac4b7a2a01760bb9f0`
- ZIP：`10d7d6f0a4e0517b7627e2def9da1453884625cd0ba9bc918e814e51837a8b10`
- 固定生产：`c8ea2a254050131bdd2dfaae9d8ee5ed02997d6f`，为Main并集 `698fa1d01a4f025194c5686d7cb80a5ca45884ad` 精确消费UI窄修 `152eb5b2`。
- 原生源库：`451ddb4bc0de2c4403023a763698da49a9818a71eb10b82c5ed4cbf1eac9557d`；签名包库为 `1804c5dc5da1dd8b7e4c1f99bdcc392203fcfdcb03e1019b02b1a0347e07e4cb`。已核非签名内容身份，不以raw SHA相同描述。

走到支持的钓点后，界面非模态显示下一杆选中的鱼饵、本格数量、效果与准确选栏途径。只有当前query是合法钓点、场景/站位支持且非active/paused才展示，不根据历史session.spot猜位置，不保证有鱼/体力足够。Core纯prepared helper与本杆效果共用规则映射，上一杆与下一杆保持分离。

换栏、背包交换/关闭、末一份耗尽、读档会更新，离点与模态/起钓时隐藏。Main使用原刷新入口并合并关闭后立即刷新，不增加每帧snapshot，不通过begin、时间推进或RNG探测预览。选饵扣堆、交易/经济/ID、双钩图标、音效去重、P1与持久化保持。

## 来源与验证层次

来源world `5d9f26ee`（Core `f6883c48`、归档c9fb3100）、UI `209e4a48`、client `698fa1d0`；最终UI局部字号后继 `152eb5b2` 精确接至c8ea。UI仅两说明实际字号16与面板y365→350，标题/宽度/最小高度/原文/数据/全局字体量化保持，无动态resized回调。

- 后端作者限定Native prepared11197、precastDTO25、旧baitDTO27通过；来源指纹是fresh构建后记录并对提交校验，无独立首构前指纹。不扩称全部后端回归。
- 作者Main live27/modal11、旧Main183通过；live为合法双堆样本起点。原打印27/11在最终destroy_game之前，实际PCK adapter另外核最后原清理断言，所以最终计28/12；没有新增游戏断言或重复计为额外玩法覆盖。
- 独立两组45/0固定698/451，原Main合法精饵末一份/普通饵分堆/读档及上一杆/下一杆语义；另test-only Main派生只观察两个合成帧的刷新次数，不冒原Main性能、持续性能或隐藏RNG证明。作者已覆盖普通路径不重复全矩阵。
- 实际.7候选PCK `9defcae6…`：资源105/profile157、新live27/modal11原标记与最终28/12、旧Main183/quit11、P1 92/17/14/8及early4共11组通过，exit0/无诊断/源包与受保护文件稳定。QA正常新档七阶段109项/三尺寸21图完成，普通饵6→5、无饵、选栏/关包/离点显隐及不挡E/HUD正确，960下辅助字偏小。
- .8字号候选PCK `72d4270c…`：原UI与长文117、真实Main字体/共享图标/正常退出17、资源105/profile157及metadata通过。实际PCK字体经ResourceLoader取FontFile.data，导私有OTF后SHA等原冻结字体，再执行原117断言；没有源码字体回退。QA正常到钓点，仅有饵/无饵两阶段×三尺寸六图34项最终通过：字体改善、全文/效果/操作帮助完整且不挡交互。
- .9正式包：全157资源和338来源对.8精确核对，只变profile及Main.scn单root node_id359702511→774946907；675字节仅499–502差，其他整raw/完整Bundled相同，UID缓存69条3539字节逐字同。ECFG完整19字段中仅custom_user_dir_name变，另18 encoded值相同。仅此固定对照，不给整场景或UID缓存白名单。
- 正式资源105、字体117、Main字体/共享图标/退出17、profile157/metadata通过。安装后实际Intertidal→包内Main用私有slot/audio覆盖，4项/exit0/无诊断，真实512.941ms清理、流清空/Director关闭、严格签名0、App/ZIP和正式玩家状态稳定。

统一验证入口后继 `a8ea13c5` 仅改verify_unified_client.py，normal/quick注册新两Main；实际专项fixture构建/生成+11/27四子项通过，结果明确 `precast_partial`，未宣称已运行全套normal/quick。该纯工具改动在发布树消费，已验候选/正式源不移动、不为注册重导。

## 保留的失败、备份及边界

原UI真实16但未移位置的长文三红保留；动态resize实验导致过度扩展后已移除，不进入最终源码。初打包UI检查遗漏MOC_PRECAST_FONT，原117/0伴empty-path ERROR被严格诊断拦下，原日志保留；修实际PCK字体适配后新stage通过，未滤诊断/改游戏。准备脚本最初误读source_hashes引用与files封装，在任何引擎运行前拒绝，按显式path/SHA/commit解析纠正；不是产品运行失败。

旧正式.6 App与ZIP已独立复制、逐文件/哈希验证，位于 `/Users/jiangzhiwei/Applications/潮间带备份/20261110-起钓提示版升级前-172748`，`verified-backup.json`有完整清单；原件也移入该目录。正式slot与audio原不存在，备份/安装/隔离启动后仍不存在，不冒原本存在的存档备份。未来回退应用须保届时最新玩家进度，不能自动回滚玩家文件。

根 `.cache/fishing-precast-delivery-prep-20261110/` 的source-review、两candidate targeted handoff、font8-vs-candidate7-exact、formal9-vs-candidate8-exact、install-result及installed-launcher-smoke/verified为主证据。install-result的startup_pending是安装阶段历史，以smoke最终状态为准。QA原图/对应状态/最终报告在QA树 `.cache/fishing-precast-window-20261110/` 与 `fishing-precast-font-window-20261110/`；自动pending_image_review早于最终逐图报告。

窗口用正常新档程序输入，精饵/末一份由另层合法fixture覆盖，不混作同一次正常路线。未重v2/Native整矩阵，旧原生OS输入、真人长期游玩、设备听感及完整游戏目标不据此完成。音乐试听和文物命名不入本轮。
