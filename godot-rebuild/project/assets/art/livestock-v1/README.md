# 潮间带农牧素材 v1 · 隔离接入资源契约

2026-11-08，依据总架构正式“农牧资源迁入”信号迁入 husbandry-integration-20261108。美术只拥有本目录，运行读取与渲染由 Core 工程师在 Art.gd / WorldView.gd 接入。根目录 P1 和 M2 未迁入本资源。

## 来源与当前完成范围

三张 PNG 为内置 imagegen 原稿，逐字节复制，未抠图、改色、裁切或缩放；Python 仅测量与校验。共10种动物、9种真实产物、2座棚舍，动物每种只有一个静止姿态，无四向行走或照料动画。尚未完成原生尺寸辨识、实际入口、三尺寸窗口或安装包验收。

- animals-v1.png：imagegen exec-a3b7589c-80f7-4b9d-9e83-3b99d50dd902，以现有 farm-v4/player.png 为参考。
- products-v1.png：imagegen exec-553eebf6-04f7-4fd8-94e9-ae7235a69133，同一人物素材为参考。
- buildings-v1.png：imagegen exec-fa3d374e-4cf0-4251-bf76-7a68ac92e43d，以现有 farm-v4/environment.png 为参考。

完整提示保存于 prompt-animal.txt / prompt-products.txt / prompt-buildings.txt。沿用项目已有原创风格参考；没有导入第三方游戏图。原始生成文件另保留在本会话 generated_images 下。

## 实际读取接口

regions.json 为 schema_version=1。sources[文件名]含同目录path、source_size、sha256、完整xywh边界rects和entries。顶层 animals[AnimalKind名称] / products[ItemId名称] / buildings[coop或barn] 给出 source、entry_index；它们是语义索引，不能用动物容器下标猜种类。以每条entry的kind_id/item_id核对Bridge快照。index只表示原图内的位置。

动物kind_id为0..9：Chicken、Duck、Cow、Goat、BrownChicken、VoidChicken、Rabbit、Sheep、Pig、Dinosaur。牛与山羊都产Milk，不新增羊奶ID。产物ItemId→既有Bridge icon：Egg51→71、Milk52→72、Wool53→73、DuckEgg70→90、BrownEgg71→91、VoidEgg72→92、DinoEgg73→93、RabbitFoot74→94、Truffle75→95。桥接沿用20+ItemId编码；Art.item应在通用prop回退之前按本语义映射取图。

## 像素与坐标

运行先按alpha>=200保留完整主体，其余透明；保留像素设255。原稿主体多为251–254，不能直接使用alpha==255测边界。清理后依现有Art.PIXEL_PALETTE量化，最近邻采样、无mipmap。原图不受运行转换影响。PNG.import沿现有无损texture导入配置，.godot缓存由引擎生成；本次未启动引擎导入。

世界每原生像素0.5单位。source_rect_xywh是右/下边界不含的整数原图坐标。动物native_feet是固定画布内的像素索引：将完整主体按native_content_height等比缩放，宽=round(source_width*height/source_height)，x=floor((canvas_width-width)/2)，y=feet_y-content_height+1。原生画布再按feet放世界，禁止再次get_used_rect裁紧或按高度归一化。后续动画必须共用画布/脚底。

小型24×20；牛/山羊40×28；绵羊40×28内主体高26；猪40×28内主体高22；恐龙32×28。每种完整参数以JSON为准。产物图标等比适配24×24包围框；状态徽章适配12×12并配文字，只有Core produceReady时展示。

棚舍等比适配最大48×48：鸡舍实际48×37、牲口棚48×36。不能调用只按高度48缩放的_native。native_door_ground_anchor为测得门槛中心/底边坐标边界，分别[23.0595,37]和[24.0334,36]，应放到Core门(100,256)/(100,288)。最终绘制可吸附0.5world像素网格（误差≤半原生像素）；对应top-left约(88.5,237.5)/(88,270)，避免亚像素模糊，且不压菜畦右边界x88。建筑碰撞仍由Core/Bridge统一，不从图像推导独立规则。

孵化器复用farm-v4/farm-machines-v1.png index6；本目录没有重复生成。室内出生(80,72)到出口(80,88)通道、动物和设施查询优先级由Core/Bridge处理，不能在绘制层挪交互坐标。

## 校验与交接

运行 python3 verify_sources.py --repo <当前工作树绝对路径>。需要Python+Pillow，只读核对三PNG原始SHA/RGBA/尺寸、21边界不相交和完整主体覆盖、画布/feet/门锚、当前Core十AnimalKind及九AnimalProduct、ItemId/icon码与语义lookup。source-audit.json为本次结果，不证明运行已接好。错误hash/种类或映射必须拒绝，不静默回退成别的物种。

导入后独立headless专项由测试工程师负责；真正完成仍需三尺寸实际窗口：种类/中文名正确、脚底与玩家比例、门和菜畦通行、室内前后遮挡、喂养/抚摸/产出标记、满包不丢产物、收取→出货→次日→读档。原稿与图集通过不能代替这些验收。
