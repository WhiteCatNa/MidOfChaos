# ChatGPT 画图提示词（《潮间带》2× 美术）

游戏画面现在是 1280×720，地砖 32px、人物 64px。地形、道具、房子已经用原有图重切成 2×（`assets/art/*@2x.png`），**下面这些还是旧的 1× 图，需要重画**。

## 怎么用

1. **所有图在同一个 ChatGPT 对话里画**，这样画风能保持一致。第一条消息先上传两张参考图：`assets/art/buildings@2x.png` 和一张游戏截图，并说一句：「后面所有图都按这个画风、这个色调画」。
2. 每张图复制对应的整段英文提示词（含开头的 STYLE 段）。尺寸选 **1024×1024**（人物行走图选 1536×1024 横图）。
3. 画出来先检查下面的「验收」几条，不合格就让它按那条重画。
4. 存成文中写的文件名，放进 `assets/art/gen/hd/`，然后告诉我，我来切图、放进游戏、截图核对。

背景统一用**纯品红 #FF00FF**：黑色和白色都会和描边、高光撞色，切图时会被误删（之前餐馆墙被删掉就是这个原因）。

---

## 通用 STYLE 段（每条提示词开头都要带）

```text
STYLE: polished 2D pixel art for a cozy coastal-village life game set on the Fujian tidal flats of southern China. Clean 1-pixel dark brown outline (#2A1C14), 3-tone cel shading per material, light from the upper left, warm afternoon colour. Crisp hard pixels: no blur, no soft gradients, no anti-aliased edges, no photorealism, no 3D render look. Camera: orthographic top-down 3/4 view, the south face of every object faces the viewer; NOT isometric, NOT a 2:1 diamond. Palette anchors: lime grass #84A72A, wet mud #6B5125, sand #DEBB78, sea teal #035458, oyster-white plaster #E8D4B8, dark wood #604020, red clay roof tile #B84438, indigo cloth #2F5A8A, straw #C8A44A.
LAYOUT RULES: flat solid pure magenta #FF00FF background everywhere outside the sprites. Every sprite is fully separated from its neighbours by at least 40 px of magenta; nothing touches another cell or the image edge. No ground patch, no grass strip and no cast shadow under the sprites; the feet / base sit on an invisible floor line. No text, no numbers, no labels, no grid lines, no frame, no watermark.
```

---

## 1. 主角行走图（4 张，优先级最高）

文件名：`walk_down.png`、`walk_left.png`、`walk_up.png`（向右由向左镜像，不用画）。

```text
[STYLE 段]
SUBJECT: one game character, the same person in every frame: a young fisher, chibi proportions about 3 heads tall, round head, short messy black hair under a conical straw douli hat (#C8A44A), indigo short jacket (#2F5A8A) with two brown buttons, rolled-up dark grey trousers, brown cloth shoes, peach skin, small dot eyes. No tools, no backpack.
SHEET: 8 frames of a looping walk cycle, arranged 4 columns x 2 rows, read left-to-right then top-to-bottom. Every frame is the same size and the same height on the floor line; only the legs, arms and a 1-2 px body bob change. Frames: 1 contact (left foot forward), 2 down, 3 passing, 4 up, 5 contact (right foot forward), 6 down, 7 passing, 8 up.
DIRECTION: {下面三选一}
```

DIRECTION 三句分别替换：
- `walk_down.png`：`facing SOUTH toward the viewer: we see the face, both eyes and the front of the jacket.`
- `walk_left.png`：`facing WEST in a true side profile: nose points to the left edge of the image, one eye visible, we see the left arm.`
- `walk_up.png`：`facing NORTH, walking away: we see the back of the straw hat and the back of the jacket; no face, no eyes.`

验收：8 帧是同一个人、同样大小；帽子每帧都在头上；`walk_left` 的侧脸朝左。

---

## 2. 村民立绘（2 张）

文件名：`npcs_a.png`（12 人）和 `npcs_b.png`（16 人）。每人一个格子，**全身正面朝南站立**，脚底对齐，人人身高相近（小孩矮一些）。

`npcs_a.png`：

```text
[STYLE 段]
SHEET: 12 different villagers, the same chibi proportions as a 3-heads-tall game sprite, each standing still facing SOUTH toward the viewer, full body, arranged 4 columns x 3 rows, left-to-right then top-to-bottom:
1 old fisherman Chen: white beard, bamboo fishing rod over his shoulder, faded blue jacket, straw hat.
2 fishmonger Zhen: woman in her 30s, red headscarf, red apron over a white blouse.
3 student Lin: teenage boy, school satchel, holding a book.
4 carpenter Qiang: strong young man, white headband, carrying a wooden plank on his shoulder.
5 grandmother Po: grey hair bun, purple traditional jacket, small bamboo basket.
6 farmer Fu: middle-aged man, straw hat, sickle and a bundle of greens.
7 young man Zhou: no hat, blue work jacket, hands in pockets.
8 teacher Aunt Lin: round glasses, dark long dress, holding chalk.
9 village head: older man, dark-blue vest, paper fan.
10 summer painter: young woman, beret, paint palette and brush.
11 lighthouse keeper Ji: white sailor cap, navy coat, brass lantern.
12 dock worker Hai: head wrap, sleeveless shirt, coil of rope over one shoulder.
```

`npcs_b.png`：

```text
[STYLE 段]
SHEET: 16 different villagers, same chibi proportions and scale as before, each standing still facing SOUTH, full body, arranged 4 columns x 4 rows, left-to-right then top-to-bottom:
1 village doctor Mei: white coat over a teal blouse, small medicine box.
2 bookish girl Yun: long braid, light-blue dress, notebook.
3 quarry miner Shan: hard cap with a small lamp, dusty grey overalls, pickaxe.
4 herb farmer He: green scarf, woven basket of herbs.
5 fruit seller Tao: pink blouse, basket of peaches.
6 coast guard Jun: dark red uniform, cap, whistle.
7 old fortune teller: hunched old woman, dark purple shawl, string of wooden beads.
8 shop clerk at the trading store: teal shop apron, name badge without text, cardboard box.
9 travelling peddler: wide straw hat, wooden carrying pole with two baskets.
10 village kid Lele: small child about two thirds the height of the others, yellow shirt, paper pinwheel.
11 blacksmith: leather apron, thick arms, hammer.
12 innkeeper: plump man, white cook's cap, tray with a teapot.
13 diver: wetsuit, diving mask pushed up on the forehead, flippers in hand.
14 bird keeper: green vest with a small parrot on the shoulder.
15 old shopkeeper by the sea: elderly man, cardigan, walking stick.
16 mysterious stranger: long dark coat, wide hat brim hiding the eyes, lantern.
```

验收：每格正好一个人，正面，脚底在同一水平线；人和人之间不粘连。

---

## 3. 农舍类大物件（1 张）

文件名：`structures.png`

```text
[STYLE 段]
SHEET: 8 farm structures, each one fills most of its cell, arranged 4 columns x 2 rows, left-to-right then top-to-bottom. All share one scale where a door is as tall as a villager:
1 chicken coop: small wooden hut with red clay tile roof, little ramp to a hen door.
2 barn: larger red-roofed timber barn, double sliding door.
3 rabbit hutch: raised wooden box with wire-mesh front, small tiled roof.
4 greenhouse: glass panes in a white wooden frame, green plants visible inside.
5 smithy: stone-walled workshop with a chimney, warm orange glow through the doorway.
6 fruit tree: round lychee tree with dark-green leaves and clusters of red fruit, short trunk.
7 travelling merchant cart: two-wheeled wooden cart with a blue-and-white striped canopy and goods.
8 fish pond: oval pond with a stone rim, blue-green water, two orange carp and a lily pad, seen from slightly above.
```

验收：鱼塘要像池塘（之前那个像电视机）；每样东西都完整，没有被格子截断。

---

## 4. 小物件与机器（1 张）

文件名：`objects.png`

```text
[STYLE 段]
SHEET: 15 small objects, arranged 5 columns x 3 rows, left-to-right then top-to-bottom, each centred in its cell, sized so a villager would be 2x taller than the barrel:
1 brown horse with a simple saddle, side view facing left.
2 scarecrow wearing a straw douli hat and a torn indigo jacket.
3 small ginger cat sitting.
4 wooden ladder leaning upright.
5 iron anvil on a tree stump.
6 carpenter's workbench with a saw and wood shavings.
7 small wooden animal pen with a hay corner.
8 oak barrel cask lying on a wooden rack.
9 wooden brewing keg with a tap.
10 glazed brown ceramic pickling jar with a lid.
11 wooden beehive box with a few bees.
12 tree tap: small bucket hanging under a wooden spout.
13 wooden box with shiitake mushrooms growing out of logs.
14 stone recycling bin with a woven lid.
15 egg incubator: wooden box with a glass top and a warm lamp inside.
```

---

## 5. 家禽家畜（1 张）

文件名：`animals.png`

```text
[STYLE 段]
SHEET: 10 farm animals, each small and cute, all facing SOUTH-WEST in 3/4 view, arranged 5 columns x 2 rows, left-to-right then top-to-bottom:
1 white hen, 2 duck with green head, 3 brown-and-white dairy cow, 4 white goat with small horns, 5 brown hen, 6 black silkie chicken with fluffy feathers, 7 white rabbit, 8 fluffy cream sheep, 9 pink pig, 10 baby sea turtle.
Same scale relationships as real animals but chibi: the cow is the largest, the hens the smallest.
```

---

## 6. 洞穴里的怪（1 张）

文件名：`creatures.png`。这是本作自己的海边洞穴生物，不要照搬其它游戏里的怪。

```text
[STYLE 段]
SHEET: 13 original cave creatures for a seaside cave, cute-spooky rather than scary, arranged 5 columns x 3 rows (last row has 3), left-to-right then top-to-bottom:
1 green jelly blob, 2 blue jelly blob, 3 red jelly blob, 4 purple jelly blob, 5 yellow jelly blob (all five the same round jelly shape with two dot eyes, only colour changes, translucent highlight on top),
6 cave bat with brown wings spread,
7 drowned-lantern spirit: pale blue ghost holding a tiny paper lantern,
8 fish-bone skeleton walking upright,
9 figure wrapped head to toe in dried seaweed,
10 grey hermit crab in a stone shell,
11 long green sea eel coiled,
12 small red lava crab with glowing cracks,
13 fluffy grey rabbit-like burrow critter.
```

---

## 7. 餐馆重画（1 张）

文件名：`restaurant.png`。现在餐馆的墙在切图时被抠掉了。

```text
[STYLE 段]
SUBJECT: one building only, centred: a two-storey seaside restaurant. Oyster-white plaster walls (#E8D4B8), red clay tile roof, a wooden balcony on the upper floor with two red paper lanterns, the ground floor has an open wooden shopfront with a blue cloth curtain and one table with two stools outside. South face toward the viewer. The walls must be solid and opaque.
```

---

## 拿到图以后我做的事

- 写 `assets/art/build_hd.py` 的切图函数：按连通区域找每个物体，按行列顺序对应到游戏里的编号，缩到 2× 尺寸，输出 `actors@2x.png` 和 `world_objects@2x.png`。
- 游戏会自动优先读 `@2x` 图，旧的 1× 图保留作备份。
- 截图核对后提交。
