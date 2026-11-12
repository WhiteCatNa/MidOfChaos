> 历史下班检查点。之后已完成实际包验收、结果栏裁切修复及正式安装 `20261112.4`，见 [本次交付记录](LOST_BOOKS_DELIVERY_20261112.md)。下文保留当时状态。

# 21页收藏阅读开发检查点 · 2026-11-11

用户下班要求上传 GitHub。当前仅保存已冻结的源码、必要测试和接续记录，不合并 main、不安装新版本。正式安装仍为 `20261111.2`，PCK `7f221e6c4bda07e259c6344d62b5396b5fd69c3d340a66e3c96f217ecb1ec02c`；上一轮 PR16/17 已合并，根 main 基线为 `e8ecc8faadf4ab57c4781f254e8c0e54928dcbe9`。

## 本检查点保存的源码

开发分支 `codex/lost-books-release-v1-20261111`，独立工作树 `/Users/jiangzhiwei/Developer/MidOfChaos-worktrees/lost-books-release-v1-20261111`。源码主体精确为 client `5ba1e478feeabed8cde5d46490e13cc878c60113`，在 e8 基线上15个路径变化。发布者逐文件核对 Core、Backend、UI 各自冻结磁盘及提交内容均一致，正式后端与客户端验证入口均包含，本检查点后继只增加文档与架构提供的唯一计划快照。

- Core `e6ec5f0d6eba8b85bbe1418f72e910a761bc7e95`：21篇收藏阅读标题和正文、访问器、AllContentStrings 与专项 Native 测试。
- Backend `3bf9676a71633a7a25430a6cd7d43a98cce2511e`：在 journal_data 追加稳定 key 的21页，未发现不泄真实正文；第五件捐赠发现反馈 new_books，保旧剧情页与计数语义。
- UI `4fc44e4a2850eb48a54f055143f7ee33689ad8b9`：手账按稳定 key 定位与保留选择、收藏独立计数、长正文滚动、发现后的显式阅读入口，以及合成/真实记录 DTO 测试。
- Client `5ba1e478feeabed8cde5d46490e13cc878c60113`：Main 关闭柜上下文后显式打开阅读、联合受控 Main 测试、正式 partial 入口与有界正常首书路线。自然重试仅修测试起杆前的正常等待，不修改时钟、概率或生产状态。

只消费匹配的原始 Native 库 SHA256 `2d509df5da6525aa24cac429d78eb824cd691e77d834c971be777a96d5d1ea43`，对应 Core archive `bb6165477764177cc2d6c5180ebbaa536168ff9578f097d966470a49fa6ff18a`，未构建第二 ABI。库为忽略产物，不属于 Git 源码；本机发布树和原 Backend 冻结产物保留，恢复时必须核对，不可使用旧标本屋 af 库。

## 已验证来源与范围

以下是原作者与独立验证的冻结证据，经架构核收，发布者没有为本检查点重跑源矩阵：

- Core Debug/Release 各281/0（含两项可选导出断言），21标题/正文与审定稿精确一致；AllContentStrings 包含全部新文本，不等于实际包字体字形验收。
- Backend 正式 lost_books_partial 203/0，UI 合成60/0和三份同库记录 DTO30/0，受控 Main20/0；记录 DTO 和受控四件馆藏夹具不冒正常获得。
- 独立 Backend307/0：混合发现 flag、容量/过期 revision、第五件只新增首书、旧页计数字段、保存后 fresh Bridge 恢复完整正文/key，以及重复不重发。原 JSON 数字类型比较误红和 setup 失败保留。
- Client 正常 attempt2：真实新档 seed20261106，五件不同标本170/222/171/186/172，15杆、12岩、3364公共移动步，到day2生命100/体力52。writer287/0并实际 Main 保存退出，独立 OS reader7/0从继续入口恢复逐槽库存及首书正文；两个命令退出0。存档 SHA256 `82ce5b6f22767a3edc6630422431e9965706f868c2733ab550835fedb8d5d2ac`，读前后相同。源运行不冒实际PCK、窗口或真人输入；reader读后是测试清理，正常合书离馆仍待实际包QA。
- 正常 attempt1 的156/1因跨日起杆前未等待而失败，原日志未输出 typed 拒因，不预宣具体生产原因；原证据保留。attempt2只补每次起杆前公共physics正常等待和拒因记录，既定7日/56杆/动作/体力/时间预算保持。

## 本机冻结证据入口

- 发布树 `.cache/lost-books-release-prep-20261111/source-consumption.json`：15条源码摘要、owner、精确并集身份与匹配库；只静态消费，没有运行游戏。
- Core树 `.cache/lost-books-core-20261111/handoff.json` SHA `48040bcc1e1fae1837bb263113510a7bc1cc01eaea27599fe44acf68d2deb08f`。
- Backend树 `.cache/lost-books-backend-evidence-20261111/handoff.json` SHA `62606fb52d6976a49f73087d0009414920b1a6a2a2a91e83efd3d3dfb71ba816`。
- UI树 `.cache/lost-books-ui-results/handoff-final.json` SHA `f3accb33e222fd151fe94ff62361e5aafafeb3fbce48bf65751351c7b5807da9`。
- Client树 `.cache/lost-books-client-v1/natural-attempt2/handoff.json` SHA `d773d05df3aafd45d0e317bcc22f5da32c226e8b3194c78a168cf8a1e144fe3e`；attempt1失败索引和11项起止输入由此定位。
- 独立测试树 `.cache/lost-books-independent-run-20261111/HANDOFF.json` SHA `c8142f9f80c85feebe9a4f343b090bf77235355670018f29edaf715a3a0e23db`。

## 尚未执行与恢复入口

截至本次下班，发布树没有执行 snapshot、Godot import、build/export、任何实际新包 stage 或图形窗口，没有生成20261111.3完整候选，也没有安装或合并该阅读片。旧正式App、真实存档、音频设置及旧证据保留。

恢复后先读唯一根 `agent.md` 和当前角色/窗口锁，核分支、最终 docs-only HEAD、15源码与2d509库；沿既有 prepare_delivery.py 框架冻结组合输入，再按新的实时授权导独立候选。预留 build20261111.3、profile `MidOfChaos-Godot-candidate-lost-books-20261111-3`，不是已生成包。待验证实际PCK资源/API、UI60/记录DTO30、21正文与实际FontFile.data字形、必要Main20及退出；新依赖和正式partial入口必须绑定。旧Museum资源可按明确逐输入差分复用已验范围，不重整套旧自然矩阵。固定候选前检后再交QA唯一窗口验证真实第五件→阅读→保存新进程恢复→正常合书出门，以及三尺寸、长正文末尾和列表末页。不重复源正常writer，不把fixtures冒普通获得。

本轮不混独立音乐试听、25纸条、106独立图鉴或其他NPC WIP。完整游戏目标尚未完成，下班后保持暂停。
