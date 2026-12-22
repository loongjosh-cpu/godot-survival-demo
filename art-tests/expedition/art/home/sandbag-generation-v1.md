# 沙包静态素材 v1

2026-10-19，imagegen技能/内置image_gen调用1次，透明背景。需求：单个旧卡其帆布沙包堆，低矮方形占地，正面略俯视，暗轮廓、克制像素细节；无人物/背景/文字，26×28运行尺寸清晰。与现有家园锈旧/橄榄色环境搭配，不使用角色逐帧动画流程。PixelSprite调用0。

源sandbag-source-v1.png；prepare_sandbag.gd复用prepare_advanced的透明清理/适配流程，输出sandbag-runtime-v1.png。运行物理占地24×24，图像26×28，底边接地，表现尺寸不替换碰撞。世界四个沙包截图为手工测试布置，不进入默认存档。

源SHA256：0BAEEC54D089249DAE5FF17B777DD3D8E0EAF43F70E79C34E484206E9E2E1AA2。D盘核对一致后精确删除C盘本次exec-0e2a2aca-a9f8-4323-8bad-080eeef49328.png，未清理其它文件。

验收：sandbag-world.png与sandbag-catalogue.png实际OpenGL960×540已查看；目录描述压行已缩短；实际碰撞/耐久/攻击/清障/维修由verify_sandbag.gd验证。
