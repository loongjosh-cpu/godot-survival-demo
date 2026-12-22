# 主角连续动画：PixelSprite（2026-10-11）

复用网站“我的图片”中10月11日00:03的原幸存者四向图，没有重绘多向参考。原始ZIP和PNG在 survivor-idle-raw、survivor-club-raw、survivor-club-v2-raw、survivor-club-v3-raw。prepare_survivor.py输出 survivor-idle、survivor-club，manifest.json记录原图边界、靴底锚点与固定缩放；selection.json记录最终来源和战斗阶段索引。

Idle选择内置待机、前/左/右/后、简单2×2，4帧/向，共12 Token。待机使用4fps循环，帧间轻微呼吸，双脚固定。

攻击选择自定义、复杂3×3，9帧/向。初批四向12 Token，正背面竖劈修正6 Token，背面严格朝向修正3 Token。实际总消耗33，412→379。最终前向来自v2；左向v1；右向镜像完整左向，拒绝v1右向断棍帧；背向v3，拒绝v2攻击时转身帧。没有把所有生成帧直接顺序播放：wind/active/recover明确映射原武器0.20/0.10/0.35秒，不改变碰撞或伤害。

统一96×88透明画布，参考身体44逻辑像素，地面锚点(48,80)。使用alpha阈值96与连通区域筛除小碎屑；每方向固定缩放、最近邻；检测靴底排除中央向下木棍，防止武器低于脚底造成悬空。原始帧完整保留，处理资源52份且无画布边界裁切。

11份C盘下载ZIP复制到D盘并逐一核对SHA256，核对后只删除对应源副本。哈希与对应路径见 survivor-transfer-records.json。

## 提示词记录

初批攻击：原地单次木棍近战攻击，始终保持当前参考朝向，不转向镜头。保留原人物深短发、橄榄夹克、棕背包、深色裤子棕靴、小头身比例与略俯视像素风。新增且始终清楚可见同一根普通棕色木棍，双手握棍。连续动作从持棍准备开始，拉棍至肩后蓄力，快速挥向角色面朝方向前方的目标，伸臂完成击打，再收棍恢复准备。向背面攻击也必须在身体侧边或头上清楚看到木棍，不可完全藏在背包后。双脚固定，只有躯干转动和手臂挥动，不能走路、跳跃、转身或新增敌人。武器和全身不裁切。不生成弧光火花或场景。

正背面v2：俯视游戏的原地单次木棍竖劈攻击，只生成正面和背面。攻击目标始终在角色面朝的正前方。正面朝向的角色：向屏幕下方攻击，双手把一根完整棕色木棍竖直举过头顶，然后从头顶向下砸到身体正前方，棍尖朝屏幕下边。背面朝向的角色：向屏幕上方攻击，同样举棍过头顶，然后向屏幕上方砸出，棍尖朝屏幕上边，背包两侧和头顶始终可见武器。绝对不要向屏幕左或右横扫，不要转身，不要改变参考朝向。九帧单次攻击：持棍准备、举棍、头顶蓄力、开始下劈、正前方击打、击打结束、收棍、恢复、准备。固定双脚，不走动，不跳跃。保持参考幸存者服装、背包、比例、卡通像素风。木棍始终只有一根且连续完整，不能断开、伸缩或复制。完整身体和武器不裁切，无特效无背景。

背面v3：Only BACK VIEW, facing screen UP in every frame. The camera sees the BACK of the dark-haired head and the brown BACKPACK for ALL nine frames. NEVER show eyes, face, chest, jacket front or front-facing body. A single continuous wooden club attack straight toward screen UP: hold club beside right shoulder, pull it back, raise arms, then extend both arms straight AWAY from camera toward the TOP of the image, wooden club tip points UP above the head, retract arms and return to ready. Do not swing left or right. Feet remain planted and the character NEVER turns around. Preserve the reference olive jacket, dark pants, boots, backpack and cartoon pixel art. The club must remain visible above or beside the head, intact, no extra club or detached tip. No effects or background. Complete body and club with generous padding.

Idle前曾填入轻呼吸/不迈步的角色描述，但选择内置Idle后页面隐藏该栏；不能声称平台实际采用了该描述。最终确定使用的是主角参考＋内置Idle。

## 验证与预览

Godot实际OpenGL序列：../evidence/survivor-idle-club-engine.gif（selected stages）；浏览器证据 survivor-back-pixelsprite.png；实机上下攻击截图 club-up-feedback.png / club-down-feedback.png。prepare_survivor.py输出的单动作GIF是原帧资源浏览，不代表完整战斗阶段播放。

独立运行 ../expedition/animation_lab.tscn：默认棍棒，WASD移动和改变朝向，右键/J攻击，R恢复靶子，不读写正式存档。正式run.tscn也已接入。20项动画/反馈检查＋22战斗＋37闭环＋27背包均通过。静态空手Idle/旧行走仍不显示装备在手，专用持武器待机/行走、其它武器动作和受击/死亡待后续制作。


2026-10-15：expedition运行入口将既有高分辨率walk原帧统一为96×88、身体44像素、脚底80的最近邻运行纹理，alpha阈值96；不再运行时直接缩放高分辨率帧。待机/移动显示比例与锚点一致。原始资源保留，PixelSprite新增消费0。对比与回归见开发状态。
