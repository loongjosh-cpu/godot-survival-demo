# 炮塔分层机械动画素材 v1（2026-10-17）

生产方式：内置imagegen，1次静态组件图生成；PixelSprite 0调用。旧turret-source-v1.png只作画风参考。动画由turret_visual.gd驱动，不请求AI生成帧序列；原图保留。

完整提示词：Game sprite COMPONENT KIT, exactly TWO separated objects side by side on transparent background, no labels. Match reference weathered olive rusty cartoon pixel-art automated gun turret. LEFT HALF: ONLY the squat square stationary turret pedestal base, seen from slight top-down frontal orthographic view, no turret head, no barrel, circular pivot mounting plate on its top, heavy olive metal base with bolts, rusty edges, dark pixel outlines. RIGHT HALF: ONLY the rotating gun head from DIRECTLY OVERHEAD, barrel pointing straight UP at 12 o'clock, squat olive armored rounded rectangular housing, long clearly readable narrow barrel, rusty edges, bolts, vents and small metal highlights, NO base or stand. Both independent components fully visible, similar scale, separated by a wide transparent gap, absolutely NO ground or cast shadow or text. Low-resolution sprite-friendly chunky details; no smooth rendering. This is a static mechanical component kit for code-driven animation, head must be TOP VIEW so it can rotate without its perspective flipping.

源图：turret-parts-source-v1.png。SHA256 B2409A7E804A3F9C4BBAB5482384D236C76BE0294F42EC231D1DDC2628C8BB63。
后处理：prepare_turret_parts.gd沿项目alpha0.38阈值去除透明边噪点，左右等分组件、各自裁边、最近邻适配底座44×24/炮头28×40，仍保留透明。prepare_turret_preview.gd用真实组件SubViewport渲染64×64的turret-runtime-v2.png，供建造目录和工地使用。

验收：基地固定，顶视炮头旋转后压缩纵轴保持俯视平面，补向下厚度；枪口与射线共用变换，避免从底座中心出弹。0.18秒后坐回位、0.09秒闪光为表现参数，不改变每秒1发。和平不扫描，不加入瞄准等待/伤害/电力数值。四向及断电截图见evidence/raid-turret-animated-*.png。

本次C盘对应源图经SHA256核对后精确删除，D盘源图与运行组件保留。
