# 电磁炮与铁丝网素材生产

2026-10-19，imagegen技能/内置image_gen共2次，PixelSprite0。先定义俯视规格：电磁炮是正上视可旋转炮头，双轨/铜线圈/暗青电容，运行40×60适配；底座复用既有炮塔素材并加大，投影0.65，组合为3×3格设施，图标由同一实际节点渲染，避免图标与场景造型不同。铁丝网为低矮水平锈色盘线/透明缝隙的单格素材，不使用墙或高围栏造型，运行单格26×16+透明边距。

源提示词要点：railgun rotating HEAD ONLY perfectly overhead, barrel UP, paired steel rails/copper coils/muted teal capacitors, worn olive edges, pixel RPG, transparent, no base/no beam/no text；wire LOW flat concertina coil, small anchors, sparse barbs, muted rusty brown-grey pixel art, transparent gaps, no ground/scenery/text。

prepare_defense_expansion.gd沿现有alpha阈值与nearest处理；源细长铁丝网比例直接等比缩图时识别性差，改为固定单格运行比例26×16，不改变物理24×24占地。prepare_railgun_preview.gd渲染实际railgun_visual生成建造图标。后坐/转向/闪光均程序机械动画，无独立角色动作生产，不加蓄力或延迟。

两源保存D盘，SHA256核对后只删除C盘对应两个源。完整哈希见defense-expansion-manifest-v1.json。四张最终OpenGL960×540场景/电磁炮目录/铁丝网目录/组合开火图保存在evidence/defense-expansion-*.png；已检查比例、透明区域、目录布局与开火实际枪口。
