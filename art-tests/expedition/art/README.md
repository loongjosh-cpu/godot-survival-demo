# 首批搜集资源

2026-10-11，GPT内置imagegen，以已认可丧尸参考统一卡通轮廓和低饱和色板。透明底，柜子略俯视正面，闭合/打开同柜两状态；不追求严格45度。

原图：`items-sheet.png` 1308×1202，`container-sheet.png` 1774×887。成品：`icons/` 16张64×64透明图标（内容最长56像素）；`container-closed.png`、`container-open.png` 同画布底部对齐，游戏显示32像素画布高度。

`prepare_assets.py` 用Pillow确定性切图，去除alpha低于96的残影和小于最大连通区域3%的跨格碎片；图标最近邻缩放，保留原图。仍需小尺寸美术验收，不视为最终发布素材。

SHA256：物品 `F98EE0C7C4EF3F54869E7DF986276604F381D51304BBC05CC75B8851F6D6E966`；柜子 `BE44A85C4BDE9155FE4005B22BCB813C3405729F088531638926CC95FD535215`。D盘副本一致后已删除对应两张C盘源文件。本轮没有使用PixelSprite额度。

## 实际生成提示词

物品：Use case: stylized-concept. Asset: 2D top-down survival game inventory icon sheet. Reference is only for cartoon pixel-art outlines, detail grouping and muted colors. EXACT 4x4 grid of sixteen isolated item icons, equal cells, centered and ample padding, transparent background, no text, no grid lines. Row1: wood planks, iron scrap bars, gold scrap nuggets, folded paper stack. Row2: spool of thread, folded cloth, mechanical gears/parts, circuit board. Row3: food tin can, wrapped dry food ration, rolled bandage, medicine bottle. Row4: seed packet with a small sprout symbol, short knife, wooden club, red-headed fire axe. Crisp dark outlines, readable miniature silhouettes, brown/olive/gray muted survival palette, same cartoon pixel style as reference. Item icons only, no characters, no scenery, no shadows outside icons, avoid photorealism.

柜子：Use case: stylized-concept. Asset: 2D game searchable storage cabinet closed/open sprite reference. Reference only for dark outlines, muted palette and cartoon pixel art. Two sprites side-by-side in equal cells, both same cabinet, same scale, same slightly elevated frontal camera suitable for a top-down RPG. LEFT cabinet CLOSED with two wooden doors. RIGHT cabinet OPEN with doors swung out revealing EMPTY dark shelves. Small squat battered wooden storage cupboard with olive metal braces, recognizable front, visible top surface, brown weathered wood, coherent simple pixel groups readable at 32 pixels tall. No characters, no items on shelves, no letters, no text, no scene, no cast shadow. Entire cabinets within respective cells and ample transparent margins. Genuine transparent background. The open version has identical body dimensions and feet baseline as closed version; only door state changes.
