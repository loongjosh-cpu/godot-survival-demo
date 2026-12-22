# 走廊与楼梯素材 v1

2026-10-12，内置GPT image_gen，以classroom-atlas-v1.png作风格参考；未使用PixelSprite额度。

原始图集corridor-atlas-v1.png，1536×1024 RGBA，SHA256 865A2EA8F13228BE56A47623E88E276C3ED9016D4DEF9586E8241EDEE2B7BD1E。D盘副本核对一致后，仅删除本次C盘源exec-23acd481-7f3d-4cfb-8ba7-198772bcf3c2.png。

成品：corridor-north/south/link-v1.png均48×48，stairs-up/down-v1.png均72×72，noticeboard-v1.png为96×64（游戏0.5缩放）。透明边alpha<96清零，其余设255；最近邻切图缩放，保留原图。裁切框north(104,88,458,446)、south(597,88,945,445)、link(1080,88,1436,445)、up(54,529,486,936)、down(553,527,984,936)、notice(1046,580,1496,890)。地砖铺满画布，其它素材等比置底居中。地砖重复边缘仍为样板，需要人工验收。

两层蓝灰北走廊、土黄南走廊、灰绿连接通道使用同一套规范。上/下楼梯按目标层编号选择图像，中心对齐既有Area2D，E文字在台阶下方。公告板是装饰，不新增搜索物资。楼梯/扶手仍是静态转场图形，无连续攀爬动作或独立扶手碰撞；现有上下楼与96宽通道不改变。

验证：13项走廊素材/切层/连接点、29项楼层、26项地图、15项教室、5项像素镜头通过，共88项。实际截图evidence/corridor-stairs-up-v1.png、corridor-stairs-down-v1.png。学校专用房间家具、完整墙角/门窗与室外美术尚未完成。

## 实际生成提示

Use case: production 2D game sprite atlas, one school corridor-and-stairs kit. Reference image only for cohesive worn school materials, muted olive/brown palette, simple readable pixel-art clusters and dark outlines. EXACT 3 columns x 2 rows of six separated assets, centered in equal cells with generous transparent margins, no other assets. Top left: flat square seamless blue-gray terrazzo corridor floor tile, straight overhead, low-contrast square seams and mild wear, no frame or bevel. Top middle: same floor in muted ochre-beige for south corridor. Top right: same floor in neutral gray-green for connecting corridor. Floor squares fully opaque, outside each square genuinely transparent. Bottom left: isolated UP stairwell icon/sprite for a top-down orthographic RPG, rectangular screen-aligned flight of 6 worn concrete steps receding UP the screen, dark sage metal handrails on both sides, 1 short level landing at bottom, visible top surfaces from an elevated frontal camera, NOT isometric, no diagonal rotation. Bottom middle: isolated matching DOWN stairwell opening: rectangular recess descending DOWN the screen, top landing and rim clearly visible, 6 matching concrete steps descending into darker inset, same width scale and rail style as UP. Bottom right: one isolated school wall bulletin board in dark wooden frame with muted paper notes and small green heading panel, NO legible letters or text, straight frontal elevation. All six cells independent, no captions, no grid lines, no room scene, no characters, no shadows outside assets, no text or watermark. Clean genuine alpha background. Stair silhouette must fit 72x72 game pixels, substantial stairs not a single narrow ladder. Style should match the provided classroom kit, crisp simplified cartoon pixel art, no painterly smooth gradients, light from upper left.

