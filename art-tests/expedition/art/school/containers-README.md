# 学校容器开关图集 v1

最新行为：打开图仅在玩家查看该容器物品界面期间显示，关闭页面/B切背包/离开后用关闭图；搜索进度与剩余物资保留。此前搜索完成一直打开的说明与截图为旧行为。素材本身不变。

2026-10-12，内置GPT image_gen，参考first-floor-atlas-v1.png统一材料与像素风。

原图containers-atlas-v1.png，1536×1024 RGBA，SHA256 D2C9C73830CA057347D3877844697B88489DEBCFB42EBF0B11C35B21A7283796。D盘核对一致后只删除此次C盘源exec-c59b464d-3f33-4510-ab3e-32909d05f545.png。

新成品：container-file-closed/open-v1.png、container-tool-closed/open-v1.png、container-supply-closed/open-v1.png，共6图，统一144×112画布，游戏0.5缩放。每对使用同一缩放率，置底居中；alpha<96清零，其余设255，最近邻缩小；原图保留。实际裁切框fileClosed(88,127,423,436)、fileOpen(85,572,426,923)、toolClosed(545,175,996,436)、toolOpen(548,508,993,919)、supplyClosed(1110,106,1450,439)、supplyOpen(1110,496,1478,935)。AI两状态柜体细节/投影仍有微小差异，不声称逐像素一致。

集中配置school_container_types.gd，16点9类型。新文件柜2点、工具箱2点、补给箱1点接入新图；学生柜与药柜复用已有开关素材。课桌抽屉/材料柜/实验柜/保险柜暂用现有柜体，其中实验柜/保险柜有轻微色调区分，专属形状未生产。24×10碰撞、位置、容量、原物资与搜索时长不变。界面增加类型标签；搜索完成打开，取空加小勾，放回物品取消小勾。没有连续抽屉/箱盖动画，未加锁/钥匙/警报。

22项新类型/开关/空标记检查，15项专用家具、13项一层、17项暂停、22项容量回归通过，共89项。实际图file-cabinet-open-v1.png、tool-chest-open-v1.png、supply-crate-open-v1.png、typed-container-ui-v1.png见evidence目录。

## 实际生成提示

ONE production sprite atlas for a cartoon pixel-art top-down school survival RPG. Reference image for dark clean outlines, restrained warm brown wood and sage-gray metal, slightly elevated frontal camera. EXACT THREE COLUMNS BY TWO ROWS, six independent assets with ample transparent margins. IMPORTANT: each column is one matched CLOSED/OPEN pair: top-left closed two-drawer office filing cabinet, bottom-left SAME filing cabinet OPEN with upper drawer pulled toward camera and empty dark interior, same body size and bottom feet baseline. Top-middle CLOSED rugged squat wooden tool chest with sage metal braces and small clasps; bottom-middle SAME chest OPEN with hinged lid lifted at rear and EMPTY interior, identical base dimensions and baseline. Top-right CLOSED stout wooden supply crate with removable broad lid; bottom-right SAME supply crate OPEN with lid propped up at rear and EMPTY interior, identical base size and baseline. Camera is screen-aligned elevated frontal orthographic RPG, visible top faces and vertical front faces, NO isometric rotation, no diagonal arrangement. Consistent paired scale: exact same base/body and grounding within each pair; only movable drawer/lid changes, ample headroom in the open cells. No objects inside, no characters, no letters/text/labels, no gridlines, no ground planes, no cast shadows outside sprites, no watermark. Real transparent background. Crisp simplified coherent pixel-art clusters, recognizable silhouettes at 48-72 game pixels. SIX assets only. Leave wide blank margins around each cell so no sprite touches another.

## 2026-10-12 四类容器专属外貌补齐（已实施）

用户授权完善剩余专属外貌。内置GPT image_gen按现有容器图集风格分别生成课桌抽屉、材料柜、实验器材柜、保险柜开关对，共4原图/8成品。透明正面略俯视、木色/灰绿铁皮/米白玻璃门、暗轮廓；成品144×112、脚底y108、游戏0.5缩放；每对共用缩放率，透明边缘阈值96、最近邻缩放，原图/提示/裁切记录保留在D盘。课桌为桌腿与单抽屉、材料柜双铁门、实验柜上玻璃门下实体门、保险柜厚门旋钮。school_container_types.gd四类改专属prefix，container_appearance.gd移除临时实验/保险柜色调。开关状态仍由查看物品界面决定；原搜索点、物资、容量、碰撞、搜索时长保持。AI两状态纹理与侧投影有细微差异，不声称逐像素完全一致；未新增锁/密码玩法或连续开门动画。

38项类型/专属开关/尺寸/脚底/物资不变、11项会话关闭复位、15项关门安全与容器遮挡淡化通过，共64项。真实OpenGL 480×270预览container-complete-preview.png已检查。四原图D盘副本逐份SHA256一致后仅删除对应C源，不消耗PixelSprite Token。9类16点均已有相应外貌，尚待用户审美验收；正常不存档。

