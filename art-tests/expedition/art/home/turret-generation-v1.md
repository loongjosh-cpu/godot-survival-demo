# 自动炮塔素材 v1

模式：内置 imagegen，单次静态素材生成；PixelSprite 0调用。参考：generator-runtime-v1.png，仅作画风参考。

提示词：Create ONE isolated automatic defensive turret game prop matching the reference muted olive/rust metal pixel-art cartoon style and slightly top-down front-oblique orthographic view. Small compact squat gun turret on square heavy base, short visible gun barrel pointing upper-right, mechanical pivot, chunky readable silhouette, dark outlines, weathered olive grey and rust, restrained detail. NOT military realistic rendering. Designed to downsample to a 48x64 pixel sprite for a 2x2 tile footprint. Entire prop centered with ample transparent margin, transparent background, no floor, no shadow plane, no text, no people, no extra objects.

源图：turret-source-v1.png；SHA256 3762F8D8BD6C14C328BE3CDEC1DD1EADA00D972B5F3480BBF908310828C1FD1F。
Godot prepare_turret.gd裁透明边，最近邻适配46×48主体，置于48×64透明画布底部。保持透明；世界尺寸沿现有设施Grounding换算，不加入地面背景。实际截图见evidence/raid-turret-exterior.png与raid-turret-catalogue.png。当前为静态炮塔配代码枪口/射线闪光，未宣称转向动画完成。

本次C盘对应生成源图SHA256核对一致后精确删除，D盘源图和运行图保留。
