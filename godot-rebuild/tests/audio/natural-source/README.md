# 乐器采样来源与重建

来源：Meta Open Sound `https://github.com/facebookincubator/Meta-open-sound` 固定提交 `251c0be57d5d1b3242b91f53e0cde62ab1cb42d9`。所用 Meta Nylon Guitar / Meta Piano 上游清单标记 CC0-1.0，`LICENSE-CC0.txt` 是两目录共同许可文本。其他上游集合可能有不同许可，本候选未使用其他集合。

`download-manifest.json` 记录每份使用的单音及获取 URL/SHA256；URL 使用 main，不应不加校验直接信任最新文件。两个 `*-upstream-SHA256SUMS` 来自上述固定提交，必须与下载单音的 `ogg/<文件名>` 哈希逐项匹配；每种19个 OGG、LICENSE 和 manifest 已各21项核对通过。单音文件留在本机 `.cache/natural-audio/nylon/` / `piano/`，未复制到发行项目；若须在其他机器复现，请按清单下载到本脚本旁相应目录并核对固定提交的 SHA256SUMS。

`compose_full.py` 需要 Python、NumPy、ffmpeg，生成 `nylon_full_raw.wav` 和 `piano_full_raw.wav`；分别使用 ffmpeg `volume=16.3dB` / `volume=12.9dB`、`pcm_s16le` 生成候选。已在当前环境重建并确认两份母版与候选的 SHA256 均一致，不保证其他版本工具逐字节一致。源采样、用户听感、实际游戏音量、导入和包验收情况以主来源说明为准。

`compose_piano_distinct.py` 使用相同 piano 单音，生成独立旋律 `piano_distinct_raw.wav`；后处理 `ffmpeg -i piano_distinct_raw.wav -af volume=12.7dB -c:a pcm_s16le coastal_piano_distinct_candidate.wav`。旧同主题钢琴候选保留供比较；明确资源选择仍由最终试听与集成决定。

`compose_guitar_light.py` 是用户认可短样方向的较轻快吉他长稿生成器（90 BPM，85.33 秒），在脚本旁准备上述核验过的 `nylon/` 后执行；用 `ffmpeg -i nylon_full_raw.wav -af volume=17.9dB -c:a pcm_s16le nylon_light_candidate.wav` 生成候选。本机隔离重建的成品 SHA256 为 `31a4d37c58c219f3786b0edc0e4efd01088a97619b9bfd2c5b012fd737b1e14e`。仅短试听方向获得用户认可，不代表完整曲、游戏内混音或交付包通过听感验收；该稿尚未替换当前冻结资源。原始 PCM 首尾采样差值为左右声道各 0，8 秒接缝样本位于 `.cache/natural-light-v2/nylon_light_loop_join.wav`；这不证明导入压缩或实际设备听起来无缝。

2026-11-08 补充导入接缝检查：在 `.cache/natural-light-test/` 使用 Godot 4.7.2 对相同 SHA256 吉他长稿的隔离导入（`compress/mode=2`）提取 QOA 数据，经 ffmpeg 解码后仍为 44.1 kHz、双声道、3,763,200 帧；解码文件 SHA256 `a8b75b4bafca63a2ce218ff6380c7eb19d135dc6472a10a4acc845110cbeb24f`，首尾采样差左右分别 0 / 1 个 16 位量化单位，原 PCM 为 0 / 0。全曲逐采样解码误差 RMS 约 4.33 / 4.20、最大绝对值 311 / 343（16 位单位）。`day_qoa_loop_join.wav` 为解码后尾 4 秒加头 4 秒，供后续听验。数值并不证明无感接缝或实际设备播放质量；正式导入参数、实际游戏、整曲及设备仍须复验。

隔离混音补充：`.cache/natural-light-mixed-events/` 使用上述吉他长稿、海声与四路不同音效（pickup、door、till、fest）同时触发，在冻结 AudioDirector 默认衰减下以 Godot headless 捕获一次 2.32 秒混音，捕获脚本 0 失败，ffmpeg 测得真峰值 -9.3 dBTP；资源/脚本/录音哈希见 `manifest.txt`，导入、捕获和测量日志同目录。这是指定时刻的一次组合，不能证明所有时间点、未来资源或实际设备无削波；四个事件同时发生也仅为压力样例，并非宣称游戏目前全部已接入。

`compose_piano_gentle_preview.py` 保存用户要求“还要更轻柔”后制作的 25 秒钢琴短样脚本（80 BPM）。准备已校验的 `piano/` 单音后运行，生成 `piano_gentle_raw.wav`；再以 `ffmpeg -i piano_gentle_raw.wav -af 'lowpass=f=3600,volume=20dB,afade=t=in:st=0:d=0.7,afade=t=out:st=22.8:d=2.2' piano_gentle_preview.wav` 后处理。本机隔离重建与试听稿 SHA256 均为 `f503312737a8107fabcb3bdc2d25c9eaf8bfa90b98adeb99011828133db6f3d4`。用户尚未反馈此版；它带淡出且不是完整循环或游戏资源，不能据此宣称钢琴方向已被认可。
