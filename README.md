<div align="center">

# 潮间带 · Intertidal

**外婆留下的渔具铺，和一片跟着潮水呼吸的滩涂。没有主线，没有倒计时，跟着潮汐过日子。**

[![Engine](https://img.shields.io/badge/Godot%204%20%2B%20GDExtension-C%2B%2B17%20Core-478cbf?style=flat-square&logo=godotengine&logoColor=white)](#godot-4-新版推荐)
[![Classic](https://img.shields.io/badge/Classic%20Edition-C%2B%2B17%20%2B%20raylib-2d3748?style=flat-square)](#c17--raylib-完整旧版)
[![Code License: MIT](https://img.shields.io/badge/Code-MIT-2ea44f?style=flat-square)](./LICENSE)
[![Assets License: CC BY-NC-SA 4.0](https://img.shields.io/badge/Original%20Assets-CC%20BY--NC--SA%204.0-e07a5f?style=flat-square)](./LICENSE-ASSETS.md)

</div>

---

## 实机画面（Godot 4 像素重建版）

<table>
  <tr>
    <td><img src="godot-rebuild/shots/clear-day.png" alt="春日晴天 · 潮间村与滩涂" width="100%" /><br/><sub>春日干潮 · 渔具铺、外婆小屋与滩涂</sub></td>
    <td><img src="godot-rebuild/shots/clear-night.png" alt="夜色退潮 · 潮间村" width="100%" /><br/><sub>夜晚退潮 · 海岸与暖灯</sub></td>
  </tr>
  <tr>
    <td><img src="godot-rebuild/shots/season-autumn.png" alt="金秋 · 潮间村" width="100%" /><br/><sub>真实日历驱动的四季变化（秋）</sub></td>
    <td><img src="godot-rebuild/shots/season-winter.png" alt="覆雪冬日 · 潮间村" width="100%" /><br/><sub>冬日落雪与菜畦系统</sub></td>
  </tr>
</table>

<p align="center">
  <img src="godot-rebuild/shots/home.png" alt="外婆的小屋" width="76%" /><br/>
  <sub>外婆的小屋：灶台、工作台、手账与橘猫</sub>
</p>

---

## 游戏特色

- **潮汐即节奏**：以真实涨潮 / 退潮周期而不是单纯昼夜驱动日常——涨潮时整理渔具铺、做饭、种田、拜访邻居，退潮后下滩赶海。
- **赶海与钓鱼**：蛤蜊床、牡蛎架、海藻绳、礁石、沙地挖掘、雨后气泡、漂流瓶与手动选饵钓鱼系统。
- **四季农耕与加工**：春夏秋冬 28 种季节作物、工作台制作农具与户外加工机具（酿酒桶、制罐机、蜂箱、树液机、蘑菇箱、回收机），隔夜出货结账。
- **畜牧与 120 层潮窟**：鸡舍/畜棚照料与孵化、户外放牧与召回；东侧潮窟 120 层采矿与战斗，每 5 层解锁电梯停靠点。
- **手账与海边邻里**：外婆留下的手账记录信件、菜谱、见闻与乡邻回忆；每位居民有独立日程与好感事件，秋夜灯会可求红线成亲。
- **纯净 C++ Core 架构**：时间、潮汐、经济、社交、任务与存档均由纯 C++17 核心（`src/`）驱动，并通过 GDExtension 桥接至 Godot 4 表现层，自带完整自动化回归测试套件。

---

## 两个版本入口

本仓库同时包含两个可运行版本，共用同一套 C++17 核心玩法引擎：

| 版本 | 目录 | 技术栈 | 说明 |
|---|---|---|---|
| **Godot 4 像素重建版**（主线） | [`godot-rebuild/`](./godot-rebuild/README.md) | Godot 4 + `godot-cpp` GDExtension + C++17 Core | 全新 16-bit 像素美术、四季场景、手账/背包 UI、钓鱼/农耕/畜牧/120 层潮窟与自然海浪/吉他/钢琴音景 |
| **C++17 + raylib 原版**（完整版） | [`src/`](./src) | C++17 + CMake + raylib 5/6 | 轻量零引擎依赖的完整玩法原版（含双人模式、灯会、全部地图与 CTest 套件） |

---

## 快速构建与运行

### Godot 4 新版（推荐）

需要官方 **Godot 4.7+**、**Xcode Command Line Tools / C++17 编译器**、**CMake**、**Python 3**（详细构建与验证说明见 [godot-rebuild/README.md](./godot-rebuild/README.md)）：

```bash
# 1. 编译 GDExtension 动态库（未设置 GODOT_CPP_DIR 时会自动拉取官方 godot-cpp）
GODOT_CPP_DIR=/path/to/godot-cpp bash godot-rebuild/tools/build_sample.sh

# 2. 导入资源并启动游戏
/path/to/Godot --path godot-rebuild/project --editor --import --quit
/path/to/Godot --path godot-rebuild/project
```

### C++17 + raylib 完整旧版

需要 **C++17**、**CMake**、**raylib 5/6**（macOS：`brew install cmake raylib pkg-config`）：

```bash
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j
./build/intertidal
```

或使用 `Makefile` 并运行 C++ 单元测试：

```bash
make -j
make test
./intertidal
```

> 常用启动参数：`--shots` 导出场景截图；`--benchmark` 运行村落/雨天/夜晚/高潮四场景静态渲染帧耗基准。窗口支持自由拖动缩放（最小 `960×540`）。

---

## 操作说明

| 按键 | 作用 |
|---|---|
| `WASD` / 方向键 / 鼠标点击地面 | 移动 / 寻路走近（Godot 版支持点击寻路） |
| `E` / `空格` | 与眼前对象互动 / 赶海 / 起钓 / 对话推进 |
| `1` – `9` | 切换快捷栏 |
| `Tab` | 打开 / 关闭竹筐背包（方向键或点击选格，`E` 选为手持或交换） |
| `J` / `B` | 打开外婆的手账（双人模式使用 `B`） |
| `R` | 装备手持武器、鞋或戒指（Godot 版） |
| `C` | 灶台料理 |
| `G` / `M` | 对话时赠礼 / 成亲（八颗心 + 灯会红线） |
| `X` / 双击 `Z` | 吃手里的菜 / 丢弃当前格物品 |
| `T` | 展开或收起潮汐预报（解锁后） |
| `Esc` | 暂停（`S` 存档，`L` 读档，`Q` 离开） |

---

## 仓库结构

```text
MidOfChaos/
├── src/                  # 共享 C++17 核心游戏模拟引擎与 raylib 原版前端
├── tests/                # C++ Core 单元测试与完整游玩回归（CTest）
├── godot-rebuild/
│   ├── bridge/           # GDExtension C++ Bridge（连接 Core 与 Godot）
│   ├── project/          # Godot 4 工程（GDScript、场景、像素美术、音景、字体）
│   ├── tests/            # Godot headless / UI 自动化测试套件
│   ├── tools/            # 构建、验证与打包脚本
│   └── shots/            # 实机画面截图
├── assets/               # 原版美术、音效、Noto Sans SC 字体与图集生成脚本
├── docs/                 # 架构与版本验收文档
├── LICENSE               # 源代码许可（MIT）
├── LICENSE-ASSETS.md     # 原创美术/剧情/音频许可（CC BY-NC-SA 4.0）
└── ATTRIBUTION.md        # 第三方 CC0 / SIL OFL 1.1 素材与字体致谢
```

---

## 开源许可与致谢

本项目采用**代码与素材分离许可**：

- **源代码**：遵循 [MIT License](./LICENSE)，可自由学习、修改、衍生与使用。
- **原创美术、剧情、对话文本与原创编曲素材**：遵循 [CC BY-NC-SA 4.0](./LICENSE-ASSETS.md)（署名-非商业性使用-相同方式共享），如需商业使用请联系作者授权。
- **第三方字体与素材**：Kenney (CC0)、Meta Open Sound (CC0)、LaSonothèque (CC0)、Fusion Pixel (SIL OFL 1.1)、Noto Sans SC (SIL OFL 1.1) 等均保留其原许可证，详见 [ATTRIBUTION.md](./ATTRIBUTION.md)。

把这片滩涂照顾好，它会回报你的。
