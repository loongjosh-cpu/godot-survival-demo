# 第一层剩余区域素材 v1

2026-10-12，使用内置GPT image_gen，参考classroom-atlas-v1.png统一卡通像素风。

原图first-floor-atlas-v1.png，1536×1024 RGBA。SHA256 2ECDF060B06136BAD31CE43AD0FD809E1C95059EF78AEBE674213AE1590660FA。D盘与C盘核对一致后，仅删除本轮源exec-5f55316c-0c6e-479b-9bf8-e70f15e358bb.png。

成品画布：maintenance-bench-v1.png 288×128、maintenance-rack-v1.png 96×112、supply-crates-v1.png 96×112、atrium-planter-v1.png 288×224、entrance-sign-v1.png 144×128、tool-chest-v1.png 96×80。均0.5缩放。alpha<96清零、其余设255，最近邻等比缩放、置底居中，保留原图。图集没有严格等分布局，实际裁切框分别(24,192,672,461)、(680,168,1117,465)、(1136,145,1508,466)、(46,572,514,875)、(561,548,1040,890)、(1084,634,1510,883)。

维修间、储物间、中庭与入口门厅接入对应家具和既有地砖。维修台/材料架/箱体/花池保留原矩形碰撞；入口新增导览牌72×12碰撞，位于600,900，不在主入口动线上。导览图目前为装饰示意，不是精确教学楼战术地图。维修工具箱和后勤搜索柜改为相应箱体外观，当前仅闭合静态，未生产打开箱盖动画。

第一层9个房间已全部具备基础地面/家具表现；完整侧墙、墙角、门窗、椅子与破损变化未完成，不代表第一层达到发行美术质量。13项新家具/碰撞/覆盖、26项地图路线、29项楼层回归通过，共68项。实际截图workshop-art-v1.png、store-art-v1.png、atrium-art-v1.png、lobby-art-v1.png在evidence目录。

## 实际生成提示

Create ONE cohesive production game sprite atlas for the remaining FIRST FLOOR school rooms. Reference for muted brown, olive and gray cartoon pixel-art, dark clean outlines. EXACT 3 columns x 2 rows, six independent isolated sprites, ample genuine transparent margin around each. Elevated frontal orthographic top-down RPG camera, visible tops and front faces, horizontal screen-aligned objects, NOT isometric or diagonally rotated. Top LEFT: very wide LOW battered maintenance workbench, wooden worktop, olive steel base, a small vise at left and two simple tools on top, width three times height. Top MIDDLE: low maintenance rack, worn green metal shelving with a few folded cloths and a small toolbox, wide squat silhouette. Top RIGHT: cluster of TWO stout wooden supply crates side-by-side with one small closed box above, compact square ground footprint, no scattered objects. Bottom LEFT: low square stone indoor planter, pale gray concrete rim, dense restrained green foliage, slightly elevated front so square top and thin front face visible, no tall tree. Bottom MIDDLE: school entrance information board on two short feet, battered dark wood/green frame, simple abstract campus diagram with NO words, no readable letters, low broad silhouette. Bottom RIGHT: low rugged wooden maintenance tool chest with dark olive corner brackets, CLOSED, two small metal clasps, clear visible top, compact width twice height. All match the provided school assets. No scene, no characters, no captions, no grid lines, no watermark, no cast shadows outside sprites. Clean genuine transparent background, crisp simplified pixel clusters readable at 24-144 game pixels. Do not add extra assets.

