# PixelSprite短刀与斧头攻击

2026-10-12。正式角色动作由https://sprite.cocona.art/zh-CN/studio生成，复用已有幸存者角色。使用原图风格、四正交方向、3×3九帧自定义动作。网站初始379Token，最终346；费用：角色四视图3、短刀四向12、斧头四向12、短刀背向修正3、斧头背向修正3，共33。没有追加GPT角色动作生成。

源ZIP在survivor-knife-raw与survivor-axe-raw，原始背向失败版本留back-v1.zip，最终背向为back.zip；SHA256见weapon-source-hashes.json。下载C副本全部逐份核对后删除，不清理无关下载。正式PNG位于survivor-knife和survivor-axe，每种36帧；透明alpha>=100设255否则0，最近邻缩放，统一128×88画布，boots平均中心x64、脚底y80。依据准备帧的真实头顶至脚底定44像素身体尺寸，避免抬起武器影响角色尺度。prepare_weapon.py记录处理方法，selection.json保留体高/脚底/缩放和各方向wind/active/recover索引。

## 实际自定义动作提示

短刀四向：Preserve the same survivor, short brown hair, olive jacket, brown backpack, dark trousers and brown boots, unchanged body proportions. Add a SHORT steel survival knife with black handle held in the right hand. ONE stationary knife attack cycle in the selected facing direction: ready blade near waist, draw elbow back, quick forward stabbing thrust at chest height, pull blade back and return to ready. Knife must be visibly held in every frame, including front/back views. Compact blade, not a sword. Fixed planted feet and common ground baseline, no walking or spinning, no extra limbs, no motion trails or impact effects. Distinct anticipation, contact and recovery, clean transparent pixel-art sprites.

斧头四向：Preserve the same survivor: short brown hair, olive jacket, brown backpack, dark trousers, brown boots, unchanged proportions. Hold ONE wooden-handled steel HATCHET / AXE, grey broad wedge head and brown handle, in BOTH hands. One stationary heavy axe attack cycle facing the selected direction: ready axe beside waist, raise it above shoulder in strong anticipation, decisive forward/downward chop, follow through, settle back into ready. Axe head must remain clearly visible beside arms/body in front and back views, and beyond hands in side views. Feet planted, soles on fixed ground baseline. No walking, turning away from selected direction, spinning, oversized head, extra limbs, extra weapons, or visual effects. Keep all parts inside transparent frame. Readable windup/contact/recovery.

短刀背向修正：BACK VIEW ONLY, facing SCREEN NORTH / UP for the entire cycle. Same olive-jacket survivor with brown backpack. Right hand holds a short steel KNIFE. Perform an UPWARD jab AWAY from the camera, NOT a sideways slash: lift right hand beside head, draw back briefly, extend hand and blade toward the TOP edge of the frame, knife tip points vertically UP and remains visible above/beside the head at contact, then withdraw. Torso leans forward/up slightly at contact. No movement or turning to left/right, never extend arm horizontally to the right edge. Keep backpack and boots unchanged, feet planted and baseline fixed. One clear anticipation-contact-recovery cycle. Transparent pixel art, no effects.

斧头背向修正：BACK VIEW ONLY: face SCREEN NORTH / UP, backpack visible at all times. Same survivor clothing and proportions. BOTH hands hold a wooden-handled steel AXE. One heavy attack AWAY from the viewer toward the TOP EDGE. Ready axe upright near right shoulder, windup lift axe straight above head, ACTIVE CONTACT extend both hands forward/up beyond the head with axe blade visible ABOVE the head, lean torso forward toward north, then retract to shoulder. Axe should sweep from upper-right above head to upper-center, never down toward the boots and never horizontally toward right edge. Fixed feet, no turning to the side or walking. Keep grey axe head visible through whole action. No extra limbs, effects, or background. Clean transparent pixel-art frames.

## 验证与限制

9源帧非全部均匀播放；按原战斗阶段重排选帧，体现刀刺与重砍差异。前/后有投影缩短，背向专门重做以确保武器朝上；下/上不是严格3D透视模型。尚无持械待机和移动，非全新角色动画系统。姿势美术仍需用户试玩观感验收；不以提示词当结果保证。

运行截图：evidence/knife-preview-contact.png、axe-preview-contact.png、knife-combat.png、axe-combat.png。真实Godot OpenGL生成40帧循环各一份：knife-four-direction-preview.gif、axe-four-direction-preview.gif。网站生成证据pixelsprite-knife-result.png、pixelsprite-axe-result.png、pixelsprite-weapons-final.png。新39资源检查及26特效检查通过，整体177项相关检查通过。
