# 两档院门美术 v1（2026-10-17）

模式：内置imagegen，单次生成两行静态素材；PixelSprite 0调用。wood-fence-v1.png为画风和落地视角参考。人物动作流程不变。

完整提示词：A game sprite sheet of EXACTLY TWO closed courtyard gates, in two rows with generous transparent separation. Match reference cartoon pixel art weathered fence, straight frontal slight overhead orthographic view, horizontal 3-to-1 width/height proportions. TOP ROW: one double-leaf reinforced wooden gate with dull grey iron cross braces and metal hinges, weathered brown planks. BOTTOM ROW: one double-leaf armored steel gate, faded dark olive grey solid metal panels, rusty edges, rivets and hinges, clearly heavier than first. Same overall width, identical front-facing ground plane and gatepost height in both rows. No surrounding fences, no scenery, no text, no labels, no ground shadow or floor. Transparent background. Chunky dark pixel outlines and restrained rusty details, readable when each gate downsamples to 120x48 pixels. Flat horizontal gate orientation, not isometric diagonal.

源图gate-upgrades-source-v1.png，SHA256 22B92DB6CAD347AA62D6B7138E5DAFEBC157FDE353261B1A591679A911250DC3。
prepare_gate_art.gd沿alpha0.38阈值、上下两半裁边、最近邻适配120×44并放120×48透明画布；输出gate-reinforced-v1.png、gate-armored-v1.png。home_site.GATE_ART持有纹理资源，院门绘制分支选择相应档位。原120×8物理门洞不变，开门/破门隐藏门体；基础木门继续原木围栏，不覆盖既有源素材。

实际OpenGL截图：evidence/gate-reinforced.png、gate-armored.png、gate-rebuilt-wood.png。D盘源图/运行图保留，C盘本次对应生成副本经SHA256核对后精确删除。
