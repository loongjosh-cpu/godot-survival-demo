import json
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle
from matplotlib.font_manager import FontProperties
folder=Path(__file__).resolve().parents[1]/"docs"/"地图"
d=json.loads((folder/"家园防御坐标-v3.json").read_text(encoding="utf-8-sig"))
f=FontProperties(fname="C:/Windows/Fonts/msyh.ttc")
fig,ax=plt.subplots(figsize=(9,12),facecolor="#f8f8f3")
ax.set_aspect("equal");ax.set_xlim(300,1380);ax.set_ylim(1900,250)
def rect(r,**kw):ax.add_patch(Rectangle(r[:2],r[2],r[3],**kw))
def txt(x,y,t,size=12):ax.text(x,y,t,fontproperties=f,fontsize=size,ha="center",va="center",color="#31493e")
for key,col in [("house","#dce8de"),("compound","#f1ecd0"),("defense","#ecdccc")]:rect(d[key],facecolor=col,edgecolor="#a4ad9f")
for x in range(432,1249,24):ax.plot([x,x],[336,1680],color="#a8b4a1",alpha=.25,lw=.4)
for y in range(336,1681,24):ax.plot([432,1248],[y,y],color="#a8b4a1",alpha=.25,lw=.4)
for r in d["walls"]:rect(r,facecolor="#42594a")
for r in d["fences"]:rect(r,facecolor="#99764f")
for s in d["stations"]:
 r=s["rect"]
 if s["id"]=="gate":rect(r,facecolor="#c96746");continue
 rect(r,facecolor="#b6c2ae",edgecolor="#63755c",lw=.6)
 if s["id"]=="test_defense_turret":txt(r[0]+24,r[1]+24,"T",10)
txt(840,660,"室内房屋\n34×26格 · 816×624px",16)
txt(840,1170,"院内空地\n34×20格 · 816×480px",16)
txt(840,1600,"门外防御部署\n34×10格 · 816×240px",14)
txt(840,1810,"来袭缓冲区（非部署区）",12)
for p in d["first_spawn"]:ax.plot(*p,"v",color="#bd7135",ms=8)
ax.annotate("院门 · 5格",xy=(876,1436),xytext=(1070,1400),fontproperties=f,arrowprops=dict(arrowstyle="->"))
ax.set_title("家园布局 v3 · 三个区域等宽\n门外部署面积＝院内空地的 1/2",fontproperties=f,fontsize=18,pad=18)
ax.set_xlabel("X 像素坐标",fontproperties=f);ax.set_ylabel("Y 像素坐标（向下）",fontproperties=f)
fig.text(.5,.02,"地图72×80格｜1格24px｜T为测试炮塔｜按实际场景导出",fontproperties=f,ha="center",fontsize=11)
fig.tight_layout(rect=(0,.04,1,1))
for ext in ["png","svg"]:fig.savefig(folder/f"家园防御俯视图-v3.{ext}",dpi=150)
