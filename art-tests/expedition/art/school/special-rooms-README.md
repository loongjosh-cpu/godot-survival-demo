# 专用房间家具 v1

2026-10-12，内置GPT image_gen，参考classroom-atlas-v1.png统一卡通像素风。未使用PixelSprite额度。

原图special-rooms-atlas-v1.png，1536×1024 RGBA。SHA256 80BCA59E149424278D1A52E0D2A559098E871AEE59F50232E225B62DC0CF8462。D盘与C盘副本核对一致后，仅删除本次C盘源exec-d7cc5aee-6d4b-4f42-9f91-88805d9a5789.png。

成品/画布：office-desk-v1.png 144×112、clinic-bed-v1.png 144×96、library-shelf-v1.png 288×144、filing-cabinet-v1.png 96×112、medical-closed/open-v1.png均144×112，游戏均0.5缩放。裁切区office(20,125,517,460)、bed(540,171,992,455)、shelf(1010,211,1518,455)、filing(78,552,445,913)、medicalClosed(582,540,928,914)、medicalOpen(1010,540,1511,914)。alpha<96清零、其余设255，最近邻缩小、置底居中，保留原图。两药柜统一内容高度108，以尽量匹配柜体和脚底；仍不是完全像素一致的动画帧。

接入教师办公室、电脑教室（6办公桌）、医务室（4病床/药柜）、阅览室（4书架/资料柜）；地砖复用教室素材加轻微色调区分。脚底对齐原72×24桌/床与144×24书架碰撞，不扩展路线。药柜搜索完成显示打开；文件/资料柜目前只有闭合静态图，尚未制作抽屉动画。床、电脑、书架是环境物件，没有新增休息/电脑操作等玩法。

15项素材、层级初始化、切层、柜体与脚底检查，26项地图、29项楼层、17项暂停回归通过，共87项。实际截图evidence/clinic-art-v1.png、office-art-v1.png、library-art-v1.png。维修/美术/实验室/档案/储物专用美术、完整门窗与室外尚未完成。

## 实际生成提示

Use case: a production 2D top-down survival RPG SCHOOL specialized furniture atlas. Use reference solely to match cartoon pixel-art clusters, dark contours and muted brown / sage-green / warm gray school materials. EXACT three columns by two rows; six independent sprites centered inside equal cells, generous genuine transparent margins. Camera: slightly elevated frontal orthographic RPG, visible top surfaces and front faces, horizontal screen-aligned silhouettes, NO isometric diagonal rotation. Top left: wide battered teacher office desk with a small old beige CRT computer and keyboard on the LEFT half, warm wooden tabletop, olive steel legs, no chair; strong readable shape. Top middle: narrow school infirmary bed positioned horizontally left-to-right, white/gray worn blanket, pillow at LEFT end, olive metal head/foot rails, clearly a bed not a desk. Top right: very wide LOW library bookcase, width roughly THREE TIMES height, two shelves, muted green frame, rows of distinctly colored books in subdued ochre/olive/brown tones; top slightly visible, front face clear, low enough to read as floor furniture. Bottom left: squat teacher office metal filing cabinet with two wide drawers, dark sage gray finish and small handles; closed, isolated. Bottom middle: small infirmary metal supply cupboard CLOSED, pale sage gray doors with a simple small red medical cross (symbol only, no text), slightly elevated frontal angle. Bottom right: EXACT SAME infirmary cupboard OPEN with doors swung out showing EMPTY shelves, same body size and feet baseline. ALL six sprites in their own cells, clean transparency, no external cast shadows, no surrounding scene, no labels or letters, no characters, no gridlines or watermark. Crisp cartoon pixel clusters, restrained wear, strong simple silhouettes readable at 48 to 144 game pixels. Do not add new asset types. Maintain the same graphic style as the reference classroom atlas.

