"""Version-two vertical home layout; all geometry comes from Godot export."""
import json
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle
from matplotlib.font_manager import FontProperties

folder=Path(__file__).resolve().parents[1]/"docs"/"地图"
data=json.loads((folder/"家园防御坐标-v2.json").read_text(encoding="utf-8-sig"))
font=FontProperties(fname="C:/Windows/Fonts/msyh.ttc")
plt.rcParams.update({"font.family":font.get_name(),"svg.fonttype":"none","axes.unicode_minus":False})
w,h=data["size"]; cell=data["cell"]
fig=plt.figure(figsize=(16,18),facecolor="#f7f8f4")
ax=fig.add_axes([.06,.085,.68,.83]);ax.set_aspect("equal");ax.set_xlim(-65,w+65);ax.set_ylim(h+65,-95)
def box(r,**kw):ax.add_patch(Rectangle(r[:2],r[2],r[3],**kw))
def text(x,y,value,size=11,**kw):ax.text(x,y,value,fontproperties=font,fontsize=size,**kw)
def note(point,at,value,color="#355243"):
    ax.annotate(value,xy=point,xytext=at,fontproperties=font,fontsize=10,color=color,
                bbox=dict(boxstyle="round,pad=.3",fc="white",ec="#ccd6cd"),arrowprops=dict(arrowstyle="->",lw=1,color=color))
box([0,0,w,h],fc="#e3e6df",ec="#3e5b4c",lw=1.5)
box(data["house"],fc="#dce8de",ec="none")
box(data["compound"],fc="#f2ecd1",ec="none")
box(data["defense"],fc="#ebddd0",ec="#be9b80",lw=.8,ls="--")
for x in range(0,w+1,cell):ax.plot([x,x],[0,h],lw=.25,color="#a4b1a3",alpha=.4,zorder=1)
for y in range(0,h+1,cell):ax.plot([0,w],[y,y],lw=.25,color="#a4b1a3",alpha=.4,zorder=1)
for r in data["walls"]:box(r,fc="#384f44",ec="none",zorder=3)
for r in data["fences"]:box(r,fc="#98754d",ec="none",zorder=3)
tags={"bed":"A","workbench":"B","storage":"C","stairs_up":"D","stairs_down":"E","test_defense_turret":"T","test_defense_battery":"P"}
gate=None
for station in data["stations"]:
    r=station["rect"];sid=station["id"]
    if sid=="gate":gate=r;box(r,fc="#cd6242",ec="#b14a2e",lw=2,zorder=6);continue
    color="#b9c6b7"
    if sid=="test_defense_turret":
        color="#d87550";ax.add_patch(Circle((r[0]+r[2]/2,r[1]+r[3]/2),192,fill=False,ls="--",lw=1.3,ec="#c76443",zorder=2))
    if sid=="test_defense_battery":color="#719da1"
    box(r,fc=color,ec="#45604e",lw=.8,zorder=4)
    text(r[0]+r[2]/2,r[1]+r[3]/2,tags.get(sid,"S"),9,ha="center",va="center",zorder=7)
text(850,200,"房屋侧后为外围景观\n不再设置环绕房屋的院围栏",11,ha="center",color="#6b7d6e")
text(840,675,"① 室内房屋\n34×26格 · 816×624px",14,ha="center",color="#355340")
text(920,1190,"② 院内空地\n56×20格 · 1344×480px",13,ha="center",color="#7d754d")
text(860,1870,"③ 门外防御部署区\n56×30格 · 1344×720px\n比原门外纵深扩大至2.5倍",14,ha="center",color="#925c40")
text(940,2270,"来袭缓冲带 · 6格",11,ha="center",color="#8e714c")
note((876,954),(1110,995),"房屋入口\n宽5格")
note((gate[0]+gate[2]/2,gate[1]+gate[3]/2),(300,1520),"院门 G · 宽5格\n中心(876,1436)","#ad4e34")
note((960,1512),(1190,1660),"测试炮塔 T\n最大射程8格", "#ad4e34")
for p in data["first_spawn"]:ax.plot(*p,marker="v",ms=7,color="#c18a35",zorder=8)
note(data["first_spawn"][0],(420,2150),"来袭点下移\n(840,2208)","#916630")
ax.set_xticks(range(0,w+1,192));ax.set_yticks(range(0,h+1,192));ax.tick_params(labelsize=9)
ax.set_xlabel("X 像素坐标 →",fontproperties=font,fontsize=11);ax.set_ylabel("Y 像素坐标 → 向下",fontproperties=font,fontsize=11)
for s in ax.spines.values():s.set_visible(False)
fig.text(.065,.962,"家园布局 v2 · 室内 → 院内 → 门外防御区",fontproperties=font,fontsize=22,color="#2f4d3d")
fig.text(.065,.936,"2026-10-19 实际场景导出｜1格＝24像素｜左上原点，上北下南",fontproperties=font,fontsize=12,color="#6b7b6c")
side=fig.add_axes([.78,.11,.2,.79]);side.axis("off")
lines=[("整体尺寸",14),("72×96格",13),("1728×2304像素",11),
       ("纵向结构",14),("房屋：y=336–960",11),("院内：y=960–1440",11),("部署：y=1440–2160",11),("缓冲：y=2160–2304",11),
       ("院门",14),("门洞 x=816–936",11),("碰撞 y=1432–1440",11),("宽120px＝5格",11),("交互锚点(876,1440)",11),
       ("保留与同步",14),("房屋内部、楼梯保留",11),("围栏只围房屋下方院子",11),("来袭点、寻路、碰撞同步",11),("室内和院内可正常建造",11),
       ("测试设施",14),("T 炮塔：2×2格",11),("左上(936,1488)",11),("P 蓄电箱：2×1格",11),("左上(1104,1080)",11),("预充2000Wh",11),
       ("室内图例",14),("A 木床　B 制造台",11),("C 材料柜　S 测试材料架",11),("D 上楼　E 地下室",11),
       ("部署说明",14),("虚线圈只表示射程。",10),("墙、关门仍阻挡射击。",10),("下方留出较长布置纵深，",10),("不代表炮塔可远程覆盖全区。",10)]
y=1
for value,size in lines:
    side.text(0,y,value,fontproperties=font,fontsize=size,va="top",color="#355243");y-=.044 if size==14 else .026
fig.text(.065,.032,"等比例规划图：色块为实际碰撞占地；部署区边界虚线为规划/建造范围，不是新增实体围墙。",fontproperties=font,fontsize=11,color="#6b7b6c")
for ext in ("png","svg"):fig.savefig(folder/f"家园防御俯视图-v2.{ext}",dpi=160,facecolor=fig.get_facecolor())
plt.close(fig)
print("Rendered home layout v2 PNG/SVG")
