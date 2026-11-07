# 自然音乐 v2 技术候选 · 2026-11-08

两首独立主题、实录单音拼接编排，使用 Meta Open Sound 的 CC0 Meta Nylon Guitar / Meta Piano；固定版本、单音清单、校验和以及可复现生成器见 `godot-rebuild/tests/audio/natural-source/`，许可副本 `LICENSE-CC0.txt`。两曲仅为技术接入候选，不代表完整听感、场景和最终混音已获用户认可。

- `coastal_guitar_light_v2.wav`：85.333 秒，90 BPM，SHA256 `31a4d37c58c219f3786b0edc0e4efd01088a97619b9bfd2c5b012fd737b1e14e`。v1 的 84 BPM 提至 90，伴奏相对旋律更轻，保留空拍；用户认可其 25 秒短样方向，完整曲尚未获得最终反馈。
- `coastal_piano_gentle_v2.wav`：96 秒，80 BPM，SHA256 `4969238e8fc5ea86ed170fc514679bf2fe1a5a557d38e1b0682441cf93dc691a`。基于更轻柔短样的独立钢琴旋律扩写，伴奏及旋律音符较稀疏，35ms起音、较长释放、高频柔化，并有低音区段变化；两端40ms淡入淡出。相比旧 v1 独立钢琴 74 BPM，节奏提高但力度和空间感重新安排；用户已认可短样方向，完整曲待试听确认。生成器 `tests/audio/natural-source/compose_piano_gentle_full.py`，后处理 `lowpass=f=3600,volume=20dB,afade=t=in:st=0:d=0.04,afade=t=out:st=95.96:d=0.04`，16位 PCM。

建议客户端在后续授权的音频集成窗口分别映射 day / night；具体场景仍需确认，不修改 Main、v1 或当前 M2 出货候选。隔离 Godot 4.7.2 导入和 AudioDirector 完整曲尾回绕两首均 0 失败；固定时刻与合成海声及四路拾取声叠加录音，吉他/钢琴峰值分别 -2.9 / -3.0 dBTP，证据和输入哈希在 `.cache/natural-v2-check/`。该测试不证明所有片段无削波、不证明自然海声或接缝听感，不是设备/PCK验收。

精确路径导入复验：在 `.cache/natural-v2-path/` 用与接入相同的 `res://assets/audio/natural-v2/` 路径独立导入，Godot 4.7.2 的默认 QOA 导入 metadata 已复制到本目录；两曲使用该路径经控制器完整曲尾回绕 0 失败。资源与 import 文件哈希见 `SHA256SUMS`，正式工程仍须重新导入、绑定结果并做实际设备/PCK验收。

钢琴长版已在 `.cache/piano-full-rebuild/` 以固定单音与存档生成器重建，输出 SHA256 与上述成品一致；此结论仅适用于本机工具版本和所用素材，不能替代听感。

用户后续对25秒柔和钢琴短样反馈“可以，继续完善长版”，方向已获认可；96秒长曲仍待完整试听。客户端隔离副本切换至 v2 后 suite 99、keyboard 17、write/read 各9、quit 8 项均0失败，具体版本与限制见 `tests/audio/客户端接线契约.md`；正式 Main 未变更。

钢琴 QOA 解码检查：`.cache/natural-v2-check/piano-qoa-comparison.json` 记录 Godot 隔离导入数据与原 PCM 同为 4,233,600 帧，解码首尾差各约 2 个16位采样单位；8秒曲尾→曲首 `piano-qoa-join.wav` 的接点在第4秒。数值与试听供后续参考，不能代替真实设备和完整听感确认。

补充全曲采样峰值上界估算：`.cache/v2-gain-bound/` 用 ffmpeg 解码原 PCM 音乐/海声及 pickup OGG，在音乐/海声各 -10 dB、4 个 pickup 各 -16 dB、各 bus 与 master 为1的假设下，对输入全曲最大绝对采样值做三角不等式相加，得到吉他组合 ≤0.890（-1.01 dBFS）、钢琴组合 ≤0.917（-0.75 dBFS）。这是此四路同一种效果且这些输入的保守数学采样上界，覆盖任意相位位置；不保证 Godot QOA/Vorbis 解码误差、重采样、真峰值、其他声音、真实设备或未来增益无削波，也不是人耳听验。注意 ffmpeg 解码 pickup 峰值超过1，不能假定 OGG 每个浮点采样都在满幅内。
