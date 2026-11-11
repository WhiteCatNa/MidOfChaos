# 标本屋与铁匠铺视觉资源

五个透明 PNG 均为 2026-11-11 使用 OpenAI 内置 imagegen 生成的原图，以项目 `farm-v4/environment.png` 和 `farm-v4/furniture.png` 为像素风格参考。文物柜与矿物柜由首次生成的有物陈列稿修订为空柜，仅保留顶部类别标志；柜内图案不表示玩家收藏或捐献状态。

- `museum.png`：标本屋外观，`Art.building("museum")`；实际原生纹理 86×88，门位于底部中央。
- `smith.png`：铁匠铺外观，`Art.building("smith")`；实际 95×88，左侧炉房使门偏离纹理中心，实景需核对门与入口的视觉锚点。
- `artifact-case.png`：文物空柜，`Art.museum_case(0)`，36×46。
- `mineral-case.png`：矿物空柜，`Art.museum_case(1)`，34×46；非法柜号返回 null。
- `anvil.png`：铁砧，`Art.anvil()`，29×30。

尺寸为现有 `Art._native` 在运行时进行 alpha 阈值、内容裁切、最近邻缩放和项目共享调色板处理后的像素尺寸；WorldView 的放置、脚点与画面遮挡由客户端负责。本资源没有实现捐献、入口、碰撞或收藏展示逻辑，实际场景和发布包需另行验收。
