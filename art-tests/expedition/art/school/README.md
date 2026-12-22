# 101教室美术样板 v1

最新扩展：已接入1F 101/102/103、2F 201/202五间教室，复用本图集。按房间与门洞数据铺地砖、布置北墙/黑板/桌体，学生柜统一开关纹理。15项素材与26项地图检查通过。以下仅101样板描述为历史阶段，原PNG与提示保持不变。

2026-10-12。使用内置 image_gen；主角图仅作卡通像素风与色板参考。不是PixelSprite生成，不使用其额度。

## 规范与实际产物

略俯视、正面立面可见、非等距斜向。样板仅接入1F 101教室，未冻结教学楼正式美术。保持既有课桌48×24、柜体24×10碰撞；家具脚底按原地面坐标排序。地面48×48，桌子画布96×80（游戏缩放0.5），北墙168×48，黑板192×96（缩放0.5），开/关柜同画布96×96（缩放0.5）。两状态闭合柜体与展开柜门略有生成误差，不能声称像素完全一致。

原图classroom-atlas-v1.png：1536×1024 RGBA，SHA256 5A4195CA7330115B647AB5218D6F98BF98526F50B279C14AB38FFDF668F78467。D盘与C盘副本哈希一致后，只删除此次C盘源文件exec-06328dda-d28e-49af-b804-8193167a1512.png。

成品：floor-v1.png、wall-v1.png、desk-v1.png、chalkboard-v1.png、cabinet-closed-v1.png、cabinet-open-v1.png。确定性切图保留原图；alpha<96清零，其余设255，最近邻缩小；原图布局没有严格等分，使用实际资产矩形。北墙为适应水平模块做宽高缩放；地砖原始边缘不保证数学无缝，拼接表现需继续人工验收。

原图裁切区域(x0,y0,x1,y1)：floor(78,96,426,452)，wall(502,160,1006,454)，desk(1050,166,1520,460)，chalkboard(40,595,580,900)，closed(620,550,962,946)，open(1028,550,1516,946)。去透明边后家具等比置底居中，wall/floor铺满指定画布。

实际OpenGL证据：evidence/classroom-art-v1.png（正常界面）、classroom-art-review-v1.png（仅验收截图临时隐藏UI、相机缩放0.8；游戏操作入口不改变相机）。11项素材加载/透明/柜子状态/楼层隐藏检查、26项地图、29项楼层回归通过，共66项。其它房间和101侧墙仍为测试图形，椅子、窗户、完整墙角/门洞/损坏变化尚未生产。

## 实际生成提示

Use case: game-asset sprite atlas. Create ONE production-oriented school classroom kit atlas, exactly 3 columns by 2 rows, six equally sized cells, each object fully within its cell with generous transparent margins. Reference image only for muted olive/brown palette, crisp cartoon pixel clusters, dark outlines and hand-crafted RPG style; do not include any characters. Orthographic 2D top-down RPG with slightly elevated front-facing objects, VERTICAL fronts and visible top surfaces, horizontal screen-aligned furniture, NOT isometric, NOT diagonally rotated, NOT perspective scene. TOP ROW left: one flat square seamless gray-green classroom linoleum floor texture tile, straight overhead view, subtle 4x4 square seams, low contrast wear, flat edges no border/frame, opaque square on transparency. TOP ROW middle: one horizontal school wall segment, muted ivory upper plaster and faded sage green lower paint, straight front face with a thin top cap visible, weathered subtly, simple rectangular horizontal band, no windows. TOP ROW right: one isolated battered wooden double-width student desk, warm medium-brown tabletop, dark olive steel legs, elevated frontal view top surface wide and rectangular, large clear pixel clusters, width roughly twice ground depth, no chair or surrounding items. BOTTOM ROW left: one wide green chalkboard in worn brown wooden frame, a few faint illegible chalk strokes but no text or letters, isolated front elevation. BOTTOM ROW middle: squat gray-green metal classroom storage cupboard CLOSED, two doors, elevated frontal orthographic view visible top. BOTTOM ROW right: EXACT SAME cupboard OPEN, door leaves swung outward and empty shelves, same body dimensions, camera angle and feet baseline as closed. Consistent lighting from upper left, modest dark outlines, readable at 40-96 game pixels. Genuine transparent background behind assets, no scene, no characters, no cast ground shadows, no labels, no grid lines, no watermarks, no floor planes beneath furniture. Crisp cohesive cartoon pixel-art asset sheet rather than concept illustration. Each cell is independent and centered. Save quality emphasizing clean silhouettes and simple detail.

