# 楼梯v2

2026-10-12，用户要求替换别扭的旧楼梯。内置image_gen新生成两种楼梯；旧v1保留为历史资产，不继续加载。静态图，不新增上下楼行走动作。

原图stairs-atlas-v2.png：1619×971，SHA256 7F728DFC2741A0721172188650AFC3BB52CB94A98B88259885D25DE20C9ED026。对应C盘源PNG已与D盘副本校验一致后精确删除。

按左右半图透明通道裁切：左bbox(170,103,721,868)，右bbox(92,103,643,868)，右坐标以右半图为原点。alpha>=128设255，否则0；最近邻缩放，图像46×64置于72×72透明画布，顶部留4像素。stairs-up-v2.png、stairs-down-v2.png；原图保留。中心仍对齐原楼梯触发区，不新增护栏碰撞。

## 实际生成提示

Create a production sprite atlas, TWO isolated separate stairway sprites side by side with wide transparent gutter, left UP staircase and right DOWN staircase. No words, no arrows, no labels, no scenery. Each object same footprint, orthographic elevated top-down front view for a 2D cartoon pixel-art school survival game, screen horizontal parallel straight step edges, NO isometric diagonals or trapezoid distortion. Muted cream concrete steps, desaturated green thin metal railings, modest wear, clean pleasing chunky pixel edges, restrained texture. Left: straight flight of 8 clearly readable narrow steps rising toward screen north, small simple landing at near end, slender rails without bulky pedestals. Right: matching rectangular stairwell opening, 8 steps descending into dark recess toward screen north, safe slender handrails, a subtle cream border around the dark opening. Both must read as architecture, not a bench or freestanding wooden ramp. Top-down footprint approximately 60 wide by 72 tall, long axis vertical. Beautiful coherent color palette. Transparent background, no cast shadow outside object, no cut off elements. Pixel art raster style with crisp square pixels, not photorealistic.

## 验收

生成物仍带有轻微透视缩短，不能把提示中的正交要求当作像素级实现保证。实际游戏中上下行能区分、占用不超过原通道、触发区与切层不变。截图evidence/stairs-v2-0.png、stairs-v2-1.png。13项走廊/楼梯检查通过。
