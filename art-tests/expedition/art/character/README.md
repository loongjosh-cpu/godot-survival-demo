# 人物页立绘 v1

2026-10-11。使用内置 GPT image_gen 工具与 imagegen 技能生成，参考原有 `art-tests/reference/survivor-gpt.png` 的身份/衣着。立绘仅用于人物页，不替代 PixelSprite 四向角色动作。

资产：`survivor-paperdoll-v1.png`，1234×1275 RGBA，透明背景；SHA256：E1022211D6665F291B2E459C8D91A81FB13D60E03D2B3B85807CEA6DE002B486。D盘副本SHA256与C盘源相同，按用户既有要求仅删除本轮对应C盘源PNG。

界面使用AtlasTexture区域 `(370,58,496,1158)` 去掉透明留白，源PNG保留完整；UI显示84×102，线性过滤，完整头部/靴子，不裁切身体。人物页实际截图：`art-tests/evidence/character-screen-v1.png`。

## 实际生成提示

Use case: stylized-concept. Asset type: transparent full-body character portrait for an actual post-apocalyptic cartoon survival game's inventory UI. Reference image 1 specifies the SAME survivor identity and outfit: young adult male, tousled dark brown hair, olive green field jacket open over charcoal shirt, dark grey cargo pants, brown hiking boots, brown backpack straps. Create an attractive polished hand-painted cartoon game paper-doll illustration of that same character, frontal view with only slight 3/4 turn, neutral standing pose, relaxed separated empty hands, no weapon, whole body including boots, balanced human proportions (head not oversized), readable clear silhouette and restrained crisp outlines. Match earthy olive/charcoal/brown palette; soft warm lighting. The image will be shown quite small so avoid busy tiny surface detail. Centered isolated single character, 10 percent padding around all sides, genuine transparent alpha background. No floor, shadow, scene, frame, UI elements, letters, logos or watermark. This is a UI portrait, not a sprite animation or mockup.
