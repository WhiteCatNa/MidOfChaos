# 自然海浪与海鸟环境音 v1

`shore_real_loop.wav` 是用户认可方向的海边实录循环候选：44.1 kHz、双声道、16位 PCM，2,362,080 帧，53.561905 秒。SHA256 `cc441d297b1998afc2e68c9d21c8e3485cae4da1f20150fb288c34a17e77cd0b`。用户认可的是吉他与海声混合的短样氛围，完整循环、钢琴组合及游戏设备听感仍待确认。

来源：DenisChardonnet / LaSonothèque《Vagues et Sternes》，[原站](https://lasonotheque.org/mer-vagues-moyennes-et-mouettes-s0267.html)标记 CC0；[Wikimedia Commons 副本](https://commons.wikimedia.org/wiki/File:DenisChardonnet_-_Vagues_et_Sternes.ogg)的许可审查标签尚未完成。副本 SHA1 `44bee44e048db342768d1389f6611f0df731c89c`，SHA256 `04132a07cfc4b62578730df901a824309cac9ad14568bc9575bb42ea3e68a8e9`；CC0 文本见 LICENSE-CC0.txt。应保留作者与来源记录。

制作：`make_loop.py` 对源文件 `denis_source.ogg` 解码为44.1 kHz立体声，将尾首4秒线性叠化，峰值超过0.45时才衰减至0.45，未对较低峰值升增益；输出原16位PCM循环。源文件未纳入目录，可按上述哈希核对取得后在脚本同目录重建。原循环约 -30.4 LUFS / -6.7 dBTP，测量仅供参考。导入设置保留16位立体声、关闭裁切和归一化，`compress/mode=0` 保留PCM；资源本身不设循环，由 AudioDirector 的私有流设循环。

接线：在音频资源映射中将唯一 `sea` 的值由 `shore_ambience_candidate.wav` 替换为 `natural-sea-v1/shore_real_loop.wav`，最终路径 `res://assets/audio/natural-sea-v1/shore_real_loop.wav`。沿用现有 ambience 通道与音量，不叠加旧海浪。试听混音中额外的 +6 dB 不属于此资源或生产增益。实际场景切换、设备、包内混音与用户完整听感需在新候选中确认。

隔离 Godot 4.7.2、Dummy 后台自测：按上述实际资源路径导入后，AudioStreamWAV 的 9,448,320 PCM 字节与WAV数据一致；AudioDirector 私有循环流从曲尾回到开头、保持播放且 starts=1，退出0。证据见音频工作树 `.cache/natural-sea-v1-check/check.log`；该检查不等同设备播放、用户听感或实际交付包验收。
