# godot 项目尝试

末世丧尸题材、俯视搜打撤（extraction shooter）游戏的开发工作区。

当前处于**家园与搜打撤可玩原型实施阶段**。独立 `art-tests/` 工程已接入三种移动模式、近战武器、丧尸感知/追击、体力和跟随镜头；`game/` 保留旧视角实验。长期目标是完善末日家园与搜打撤游戏，争取达到 Steam 发布的完成度。

工作入口：[开发状态与接续任务](docs/开发状态.md) → [规则索引](docs/文档索引.md) → [未决字段](docs/文档冲突与待定清单.md)。玩法正文见[游戏规则](docs/游戏规则.md)。当前可玩工程导入 `art-tests/project.godot`，运行主场景 `res://expedition/expedition_demo.tscn`，院门选择学校或医院（原school_demo.tscn和旧school.tscn保留回归），测试不存档。

---

## 目录结构

```
.
├── tools/                      工具区（不入 git）
│   ├── godot/4.7.2/            Godot 引擎（免安装绿色版）
│   ├── fetch_godot.py          引擎下载脚本
│   ├── downloads/              素材包（原始 zip + 解压结果）
│   └── preview/                素材预览图、瓦片速查图
├── art-tests/                  当前家园/学校可玩原型与资源验证
├── game/                       旧视角实验（保留）
│   ├── project.godot
│   ├── scenes/                 场景
│   ├── scripts/                脚本
│   │   └── tools/              一次性脚本（生成场景、离线截图）
│   └── assets/                 美术资源
├── docs/                       设计文档、调研记录、demo 对比图
└── .workbuddy/                 助手工作数据
```

---

## 环境

| 项目 | 值 |
|---|---|
| 引擎版本 | Godot 4.7.2 stable（`4.7.2.stable.official.ed1daf0bf`） |
| 安装位置 | `tools/godot/4.7.2/`（工作区内，不占 C 盘） |
| 脚本语言 | GDScript |
| 渲染后端 | GL Compatibility |
| 视口 | 480 × 270（窗口 3 倍整数放大） |
| 纹理过滤 | Nearest（像素画必需） |

启动编辑器：

```
tools\godot\4.7.2\Godot_v4.7.2-stable_win64.exe
```

当前游戏导入 `art-tests\project.godot`；`game\project.godot` 仅用于下方旧视角实验。

---

## 两个旧视角 demo（历史实验）

| 场景 | 视角 | 素材 | 用途 |
|---|---|---|---|
| `scenes/demo_topdown.tscn` | 纯正俯视（从上往下看） | Kenney Topdown Shooter（CC0） | 主场景，F5 直接运行 |
| `scenes/demo_3q.tscn` | 3/4 斜俯视（能看到角色正面） | curt 的角色包（CC0） | 在编辑器里 F6 运行 |

**操作**：WASD 或方向键移动，丧尸会自动朝你逼近。

**演示 B 特别之处**：场景里放了带高度的墙，绕到墙后面能看到 y 排序造成的遮挡 —— 这是 3/4 视角的典型特征，也是它比纯正俯视多出来的实现成本。

对比截图见 `docs/demo对比_正俯视vs3-4.png`。

---

## 素材来源与许可

| 素材 | 作者 | 许可 | 位置 |
|---|---|---|---|
| 角色、丧尸、瓦片 | Kenney | **CC0** | `game/assets/demo_topdown/` |
| 主角、丧尸 | curt | **CC0** | `game/assets/demo_3q/` |
| （备选）幸存者全套 | rileygombart | CC-BY 3.0，需署名 | `tools/downloads/` |
| （备选）丧尸动画 | rileygombart | CC0 | `tools/downloads/` |

**署名提醒**：rileygombart 的素材是 CC-BY 3.0，若最终采用，需要在游戏内标注
"Top Down Survivor by rileygombart"。Kenney 和 curt 的都是 CC0，无署名义务。

---

## 一次性脚本

放在 `game/scripts/tools/`，都是"用完可删"的性质，保留是为了方便重做。

```bash
GODOT=tools/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe

# 重新生成两个 demo 场景（改完布局参数后跑）
$GODOT --headless --path game --script res://scripts/tools/gen_demos.gd

# 离线截图某个场景（会短暂弹出窗口，约 2 秒）
$GODOT --path game --resolution 480x270 \
  --script res://scripts/tools/shot.gd -- res://scenes/demo_topdown.tscn res://shot.png
```

**注意**：新增素材后，必须先让引擎扫描导入，否则 `load()` 会报
`No loader found for resource`：

```bash
$GODOT --headless --path game --editor --quit
```

---

## 路径与已知问题

- 工作区路径含中文，Godot 4.7 本体实测正常（扫描、导入、渲染、截图均无问题）。
- 截图功能不能在 `--headless` 下用（headless 走 dummy 渲染器，取不到图像），
  必须用真实渲染，因此会短暂弹窗。
- 版本升级：解压新版到 `tools/godot/<版本号>/`，用项目管理器打开同一份
  `game/project.godot`，引擎会自动完成资源升级。


## 家园防御测试

双击工作空间根目录的 `运行家园防御测试.cmd`，或在 Godot 中运行 `art-tests/expedition/raid_test.tscn`。测试从第6日17:50开始，约100未暂停现实秒后来袭；工作会推进日历，因而可能更早开战。院门旁战时按E开关（1.5秒），右键/J攻击、F换武器，B背包暂停。正常学校场景仍从第1日开始，按正式日程预警、封锁和来袭；测试存档关闭。剩余功能与验证看开发状态，不把这个测试入口作为发行版。
