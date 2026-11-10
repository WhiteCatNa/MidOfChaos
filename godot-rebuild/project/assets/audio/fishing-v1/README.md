# 钓鱼音效 v1 候选

四条风格化提示，44.1 kHz、双声道16位 PCM，使用海浪实录和尼龙吉他单音裁切、滤波、包络、混合；并非鱼竿或水滴的实录。用户认可先前海浪与吉他短样的大方向，尚未认可这四个钓鱼提示或游戏内混音。默认按 Director 的 SFX -16 dB 使用，音乐/环境各 -10 dB；需实际设备确认音量、同时播放与用户听感。

来源：DenisChardonnet / LaSonothèque《Vagues et Sternes》[原站](https://lasonotheque.org/mer-vagues-moyennes-et-mouettes-s0267.html)标记 CC0；[Commons 副本](https://commons.wikimedia.org/wiki/File:DenisChardonnet_-_Vagues_et_Sternes.ogg)许可审查标签尚未完成，源 SHA256 `04132a07cfc4b62578730df901a824309cac9ad14568bc9575bb42ea3e68a8e9`。吉他为 Meta Open Sound，固定提交 `251c0be57d5d1b3242b91f53e0cde62ab1cb42d9` 的 Meta Nylon Guitar，CC0-1.0，`ogg/INSGuitarNylon_StringB_Vel01Finger_E4_01.ogg` SHA256 `40be3cd8a3e32e9f5da03d5a51dff7b4367df126a8dad5bd5cc929d9b22c971c`，与该提交上游 SHA256SUMS 一致。许可文本见邻近 `natural-sea-v1/LICENSE-CC0.txt` 和 `natural-v2/LICENSE-CC0.txt`；保留作者及来源。

`make_candidates.py SEA_OGG NYLON_OGG OUTPUT_DIRECTORY` 使用 Python、NumPy、SciPy、ffmpeg 生成；不同版本工具不保证逐字节重现。生产源文件的 SHA256 见 `SHA256SUMS`；默认 Godot WAV 导入 compress/mode=2，不改源PCM。播放器音量没有试听整体 +6 dB。

## 客户端接线契约

在 `_setup_audio` 将四键分别映射至 `fishing-v1/cast_water.wav`、`caught.wav`、`escaped.wav`、`cancel.wav`，键为 `fish_cast_water`、`fish_caught`、`fish_escaped`、`fish_cancel`。一次音效调用 `director.play_fishing_event(kind, epoch, session_id, fresh_cast, replayed)`，kind 取 AudioDirector.FishingSound 的 `CAST_WATER`、`CAUGHT`、`ESCAPED`、`CANCEL`。返回 true 才代表接受播放；无效 token、无资源、重复或关闭返回 false。声音通过现有 SFX 总线、音量和四个 voice 播放，不改音乐和环境。

客户端在真实新开始成功后发 CAST_WATER、fresh_cast=true；恢复存档不得发抛竿（fresh_cast=false 时接口也会拒绝）。实际接口没有分离入水、收线阶段，暂合为一次短提示。活跃会话转终态时依据结果 code=caught/escaped/cancelled 各发相应枚举，非重放且 fresh_cast=false；逃鱼即使 result.ok=false 仍是真实 escaped，不能把通用 ok 当发声依据。容量不足/上下文失败/暂停/失焦/重复结果不伪造这些事件；自动及手动收网共用终态路径。`replayed=true` 一律拒绝。不要解析中文提示。

每个 Bridge 实例的 fishing session_id 持续递增；epoch/session_id 需取自同一真实结果。同一 token 的重复起钓、重复/冲突终态拒绝，旧 token 和同 token 不同 epoch 拒绝。恢复后允许真实终态，不要求先播开始音；若未来重建 Bridge 并使 session_id 重置，需同步重建 Director 或另行设计实例边界。仅接受已验证的状态转移，不能用这个 API 判断游戏逻辑正确性。

隔离 Godot 4.7.2 Dummy 的专用测试：资源导入、4种声音接口、恢复/重放/旧会话/冲突终态/缺资源/原门声与关闭共30项0失败；测试不证明真实 Main/Bridge 联调、输出设备、混音和听感。专项 `godot-rebuild/tests/test_fishing_audio.gd` 在只含 AudioDirector、四WAV和 project.godot 的隔离工程执行，原始日志本工作树 `.cache/fishing-audio-test/`。
