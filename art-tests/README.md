# AI 美术服务实测

## 当前可运行版本：搜打撤闭环（2026-10-11）

F5启动 `expedition/run.tscn`。已完成搜索→5×8背包→5秒撤离→仓库→再出发和D盘存档；37项闭环检查、22项战斗回归通过。操作与测试限制见 [闭环原型说明](expedition/README.md)，最新进度见 `../docs/开发状态.md`。丧尸现为已认可AI卡通四向行走/攻击，柜子和16图标已接入。下文为原美术服务实测与旧阶段记录，旧主场景/操作不代表当前入口。

## 历史：近战原型

F5当前启动 `combat/arena.tscn`，旧移动验证保留为 `playable.tscn`。

WASD移动；Shift切换奔跑/行走；Caps Lock切换潜行/行走；左键或J单次攻击；1/2/3切换短刀/棍棒/消防斧；R重开；F1显示仇恨范围。跟随镜头，小地图显示地形和玩家。

已验证模式互斥、体力耗尽、单目标/有限群攻、攻击缓存、遮挡和搜寻等22项行为。运行检查：Godot `--headless --path art-tests --script res://combat/verify.gd`。

主角使用已验证AI四向行走；丧尸 `combat/zombie.png` 复用旧工程curt CC0资源。攻击与受击以程序效果验证，尚无最终攻击动画；没有新增订阅额度消耗。本版本不含搜集、撤离或家园系统。

首轮日期：2026-10-10，仅使用试用额度。2026-10-11 用户充值后继续最小可玩验证。

## 统一输入

`reference/survivor-gpt.png` 由内置 GPT 图像生成工具生成。提示词要求：单个成年幸存者、略俯视正面、深色短发、橄榄绿夹克、黑灰长裤、棕靴、紧凑背包、空手、全身站立、透明背景、清晰像素块，无场景、阴影、文字或多视图。

实际文件为 1234×1275 RGBA，存在透明 alpha。它是像素风参考图，不是严格 64×64 原生像素精灵。

## PixelSprite

初始余额 10 Token。选择四方向及像素化，界面费用 3 Token；已成功生成四方向。第一轮 Walk 使用了网站默认的前左 45°（3 Token），第二轮明确选择正面 Walk（3 Token）。两轮均导出 9 帧 PNG，最终剩余 1 Token。

前左帧为 337×347 RGBA；正面帧为 337×358 RGBA，透明背景。正面帧中 alpha>128 的主体底部均位于 y=342，说明导出具有一定脚底稳定性；完整 alpha 边界有零散低透明度像素。动画保留衣服和背包，但头身比例被重绘，且导出属于高分辨率像素风图，并非严格的 64×64 精灵。帧序、循环及最终像素网格仍需筛选整理。

已将原始帧放进独立 Godot 4.7.2 工程。旧资源对照仍在 `preview.tscn`，当前主场景是 `playable.tscn`。用项目根目录的 `运行角色验证.cmd` 启动，或导入此目录的 `project.godot` 后 F6/F5 运行。

## 2026-10-11 最小可玩验证

充值后余额 31 Token。通过“我的图片”复用已有多方向角色图，补生成左、右、后三方向 Walk，各 3 Token，共消耗 9 Token，结束余额 22 Token。未重复生成多方向图，未生成独立 Idle。

`playable.gd` 支持物理 WASD 键、四向动画切换、斜向速度归一化、房间边界限制、松键停止。斜向使用前/后朝向；速度 90 逻辑像素/秒，9帧、8fps。停步用行走第1帧。角色画布高度缩放至48逻辑像素，最近邻过滤；素材仍属于像素风而非原生低分辨率像素网格。当前测试房间由代码绘制，专门验证角色资源与控制。

`verify_movement.gd` 在实际 Godot SceneTree 中注入物理按键事件，检查36张帧图、四向移动与朝向、动画推进、松键停止、斜向速度。已通过。`evidence/godot-playable.png` 为实际引擎渲染截图。

本次和上次下载的 ZIP/GIF，以及 GPT 原图的 C 盘副本均在 SHA256 与 D 盘归档一致后删除。原始图与动画 ZIP、解压帧保存在本工程中。

付款实测：点击体验包进入扫码支付弹窗，明确显示支付宝及 ¥9.90。未付款，已关闭弹窗。未看到微信选项。充值套餐显示：¥9.9 /30 Token，¥29.9 /105，¥59.9 /225，¥99.9 /405；以之后实际页面为准。按体验包单价，单方向动作 3 Token≈¥0.99；四方向动作 12 Token≈¥3.96，不含多朝向生成、失败重试或额外动作。

## RunningHub

账户显示 100 RH 币及 0 元钱包。应用：像素风格图生视频（Leon），应用 ID 1957741051702341633。上传相同参考图，选择 5 秒视频，Standard。

测试提示词：

> A clean pixel art game sprite walking in place toward the camera (south-facing). Keep the exact survivor identity, dark short hair, olive jacket, backpack straps, charcoal trousers and brown boots from the reference. Full body visible throughout, fixed camera, fixed character position and scale, alternating footsteps and natural opposite arm swing, one seamless repeating walk cycle. Preserve crisp square pixels, plain background, no camera motion, no zoom, no added objects, no turning, no scene or effects.

计费弹窗显示 Standard 按运行秒数收取 0.2 RH 币/秒；若工作流含付费 API 则另计钱包费用。

首次任务 ID 2108946998613999617，页面显示耗时 43 秒并失败；重试任务 ID 2108947375388319745 曾显示生成中，随后仍无可用输出，界面回到失败记录。页面余额仍显示 100 RH 币及钱包 0 元，未独立核对账单。无详细错误原因，不能据此断言整个平台不可用；该社区应用本轮未通过验证。

本次建议：PixelSprite 优先小额继续测试；RunningHub 此工作流暂不作为批量生产依据。

## 验收

检查身份、服装、视角、比例、帧数、透明通道、脚底锚点、像素网格及循环。视频模型输出不应默认视为透明精灵或可直接使用的动画图集。
