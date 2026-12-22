"""Render a measurable schematic from Godot's exported collision geometry."""
import json
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle
from matplotlib.font_manager import FontProperties

root = Path(__file__).resolve().parents[1]
folder = root / "docs" / "地图"
data = json.loads((folder / "家园防御坐标-v1.json").read_text(encoding="utf-8-sig"))
font = FontProperties(fname="C:/Windows/Fonts/msyh.ttc")
plt.rcParams.update({"font.family": font.get_name(), "svg.fonttype": "none", "axes.unicode_minus": False})
fig = plt.figure(figsize=(16, 12), facecolor="#f7f8f4")
ax = fig.add_axes([.06, .105, .685, .80])
ax.set_aspect("equal")
ax.set_xlim(-65, 1793); ax.set_ylim(1610, -95)
ax.set_facecolor("#f7f8f4")
def rect(r, **kwargs):
    ax.add_patch(Rectangle(r[:2], r[2], r[3], **kwargs))
def label(x, y, text, size=11, **kwargs):
    ax.text(x, y, text, fontsize=size, fontproperties=font, **kwargs)
def note(xy, point, text, color="#304b40", size=10):
    ax.annotate(text, xy=xy, xytext=point, fontsize=size, fontproperties=font,
                color=color, bbox=dict(boxstyle="round,pad=.3", fc="#ffffff", ec="#ccd6cd"),
                arrowprops=dict(arrowstyle="->", color=color, lw=1.2))
def dimension(a, b, text, offset=(0, -12)):
    ax.annotate("", xy=a, xytext=b, arrowprops=dict(arrowstyle="|-|", color="#496457", lw=1.1))
    label((a[0]+b[0])/2+offset[0], (a[1]+b[1])/2+offset[1], text, 10, ha="center", color="#304b40")

rect([0, 0, *data["size"]], fc="#e4e6dd", ec="#304b40", lw=1.8)
rect(data["compound"], fc="#f2efd9", ec="none")
rect(data["house"], fc="#e3eadd", ec="none")
for x in range(0, 1729, 24): ax.plot([x,x],[0,1536], color="#a9b9aa", lw=.25, alpha=.4, zorder=1)
for y in range(0, 1537, 24): ax.plot([0,1728],[y,y], color="#a9b9aa", lw=.25, alpha=.4, zorder=1)
for r in data["walls"]: rect(r, fc="#384f44", ec="none", zorder=3)
for r in data["fences"]: rect(r, fc="#99764e", ec="none", zorder=3)
tags = {"bed":"A", "workbench":"B", "storage":"C", "stairs_up":"D", "stairs_down":"E",
        "test_defense_turret":"T", "test_defense_battery":"P"}
gate = None
for station in data["stations"]:
    r=station["rect"]; sid=station["id"]
    if sid=="gate": gate=r; rect(r,fc="#d86441",ec="#b9472b",lw=2,zorder=6);continue
    color="#bdc6b7"; tag=tags.get(sid, "S" if sid.startswith("test_supply_") else "")
    if sid=="test_defense_turret":
        color="#d97650"
        ax.add_patch(Circle((r[0]+r[2]/2,r[1]+r[3]/2),192,fill=False,ls="--",lw=1.4,ec="#c76443",zorder=2))
    if sid=="test_defense_battery":color="#659498"
    rect(r,fc=color,ec="#44584d",lw=.8,zorder=4)
    label(r[0]+r[2]/2,r[1]+r[3]/2,tag,9,ha="center",va="center",weight="bold",zorder=7)
label(840,680,"房屋 · 一楼\n34 × 26格\n816 × 624像素",13,ha="center",va="center",color="#344d3d")
label(1280,1100,"院内空地",12,ha="center",color="#7c7958")
label(936,370,"测试材料架（4座）",9,ha="center",color="#586956")
label(96,750,"外围空地 · 8格",10,ha="center",rotation=90,color="#747b72")
label(1632,750,"外围空地 · 8格",10,ha="center",rotation=90,color="#747b72")
dimension((192,142),(1536,142),"围院宽 56格 / 1344像素")
dimension((432,288),(1248,288),"房屋宽 34格 / 816像素")
dimension((1356,960),(1356,1236),"",(0,0))
label(1390,1100,"房后至南围栏\n约12格 / 288像素",9,ha="left",color="#52634f")
note((876,954),(1110,989),"房屋入口：宽5格\nx=816–936")
note((876,1244),(300,1360),"当前院门 G：宽5格\n中心 (876, 1244)","#b34e32")
note((960,1320),(1152,1438),"T 测试炮塔\n射程8格（虚线）", "#b34e32")
for point in data["first_spawn"]:ax.plot(*point,marker="v",ms=7,color="#d08531",zorder=8)
note((852,1368),(520,1510),"当前首批来袭起点", "#996126", 9)
ax.set_xticks(range(0,1729,192)); ax.set_yticks(range(0,1537,192))
ax.tick_params(labelsize=9)
ax.set_xlabel("X 像素坐标 →  向右",fontproperties=font,fontsize=11)
ax.set_ylabel("Y 像素坐标 →  向下",fontproperties=font,fontsize=11)
for spine in ax.spines.values():spine.set_visible(False)
fig.text(.065,.96,"家园一楼 · 防御布局俯视图",fontproperties=font,fontsize=21,color="#2c493a")
fig.text(.065,.928,"从当前防御测试场景导出｜门尚未移动｜1格＝24像素｜上北下南",fontproperties=font,fontsize=11,color="#667769")
side=fig.add_axes([.78,.12,.205,.78]);side.axis("off")
lines=[("尺寸（宽X × 纵深Y）",13),("全地图：72 × 64格",12),("1728 × 1536像素",10),
       ("围院：56 × 44格",12),("1344 × 1056像素",10),("房屋：34 × 26格",12),("816 × 624像素",10),
       ("当前院门",13),("门洞 x：816–936",10),("门洞 y：1240–1248",10),("宽120像素＝5格",10),("交互锚点：(876,1248)",10),
       ("设施图例",13),("A 木床　B 制造台",10),("C 共享材料柜",10),("D 上楼　E 地下室",10),("S 测试共享材料架",10),("T 测试炮塔（2×2格）",10),("P 测试蓄电箱（2×1格）",10),
       ("炮塔与来袭",13),("炮塔左上：(936,1296)",10),("蓄电箱预充2000Wh",10),("首批：(840,1368)",10),("　　　(864,1368)",10),
       ("灰绿：建筑墙；棕：围栏",9),("红：院门；橙▼：来袭点",9),("虚线只表示最大射程，",9),("墙、关门仍阻挡射击。",9)]
y=1
for text,size in lines:
    side.text(0,y,text,fontproperties=font,fontsize=size,va="top",color="#314e40")
    y-=.045 if size==13 else .031
fig.text(.065,.035,"说明：这是等比例规划图，设施画的是碰撞占地，不是角色视角贴图。坐标原点在地图左上角。",fontproperties=font,fontsize=10,color="#667769")
for ext in ("png","svg"):fig.savefig(folder/f"家园防御俯视图-v1.{ext}",dpi=160,facecolor=fig.get_facecolor())
plt.close(fig)
print("Exported home defense plan PNG + SVG")
