"""Discussion-only school plans. Does not import or modify game runtime data."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[2] / 'docs/地图/学校Demo'
OUT.mkdir(parents=True, exist_ok=True)
FONT = 'C:/Windows/Fonts/msyh.ttc'
S, OX, OY = 18, 48, 164
BG, WALK, WALL = '#16232c', '#354653', '#c4d0d5'

def font(n): return ImageFont.truetype(FONT, n)
def p(x,y): return (OX+x*S, OY+y*S)
def text(x,y,t,n=20,c='#e7eff2'): d.text((x,y),t,font=font(n),fill=c)
def box(x,y,w,h,fill,outline=None,width=1): d.rectangle([p(x,y),p(x+w,y+h)], fill=fill, outline=outline,width=width)
def line(points,c,width=4): d.line([p(*a) for a in points],fill=c,width=width,joint='curve')
def room(x,y,w,h,name,sub,c='#435763'):
    box(x,y,w,h,c,WALL,6)
    text(*p(x+1,y+1),name,21)
    text(*p(x+1,y+3),sub,15,'#b7d0dc')
def door(x,y,vertical=False):
    a,b = (p(x,y-1.5),p(x,y+1.5)) if vertical else (p(x-1.5,y),p(x+1.5,y))
    d.line([a,b],fill=WALK,width=10)
    d.line([a,b],fill='#6fd6ce',width=3)
def item(x,y,cid):
    a,b=p(x,y),p(x+1,y+1)
    d.rectangle([a,b],fill='#f3ca68',outline='#16232c',width=2)
    text(a[0]+21,a[1]-5,cid,15,'#ffe2a1')
def enemy(x,y,kind='普'):
    xx,yy=p(x,y); col={'普':'#e77d71','疾':'#f3b655','壮':'#c895e8'}[kind]
    d.ellipse((xx-12,yy-12,xx+12,yy+12),fill=col,outline=BG,width=2)
    d.text((xx,yy),kind,font=font(14),fill=BG,anchor='mm')
def furniture(x,y,w,h): box(x,y,w,h,'#7b8988','#a0acaa',2)
def route(points,c):
    line(points,c,4)
    a,b=p(*points[-2]),p(*points[-1]); import math
    angle=math.atan2(b[1]-a[1],b[0]-a[0]); size=12
    d.polygon([b,(b[0]-size*math.cos(angle-.5),b[1]-size*math.sin(angle-.5)),(b[0]-size*math.cos(angle+.5),b[1]-size*math.sin(angle+.5))],fill=c)
def note(y,title,body):
    text(1240,y,title,21,'#f3ca68')
    for i,t in enumerate(body): text(1240,y+36+i*29,t,17)
def start(title,subtitle,axis=1):
    global im,d
    im=Image.new('RGB',(1650,1120),BG); d=ImageDraw.Draw(im)
    text(48,26,title,34); text(48,80,subtitle,18,'#b7cbd8')
    box(0,0,64,44,WALK,WALL,6)
    for x in range(0,65,4): text(p(x,0)[0]-6,134,str(x*axis),12,'#87a0af')
    for y in range(0,45,4): text(15,p(0,y)[1]-6,str(y*axis),12,'#87a0af')
    text(48,980,'图例：青线＝门/通口   黄方块＝容器   普/疾/壮＝敌人候选点   灰块＝不可穿越家具',17)
    text(48,1012,'路线：绿＝短途材料   蓝＝医疗   金＝二层深入   箭头仅用于讨论，不是游戏内指引',17)
    text(48,1050,'设计草案 A · 格数/门位/布点待讨论 · 1格拟沿用24世界像素 · 不代表美术完成或战斗验证',17,'#f3ca68')
def save(name): im.save(OUT/name)

def floor(one):
    start('学校 Demo / '+('一层：基础供给与撤退选择' if one else '二层：专业资源与持续追击'),
          '保留双楼梯与建筑包络；重新分房、增加重点资源房第二通路。北 ↑；同层统一比例。')
    if one:
        specs=[(0,0,18,12,'101 教室','C01 纸张 / 个人杂物'),(18,0,22,12,'教师办公室','C02 办公 / 少量贵重品'),(40,0,24,12,'102 教室','C03 布料 / 便携食品'),(0,16,18,14,'维修间','C04 材料 · C05 工具'),(22,16,22,14,'中庭大厅','花池分流 / 横向退路'),(48,16,16,14,'医务室','C06 医疗用品'),(0,34,22,10,'103 教室','C07 布料 / 丝线'),(22,34,20,10,'入口门厅','校名墙 / 分流观察'),(42,34,22,10,'后勤储物间','C08 食水 / 后勤用品')]
    else:
        specs=[(0,0,18,12,'201 自习室','C09 纸张 / 个人杂物'),(18,0,22,16,'电脑教室','C10 电子 / 零件'),(40,0,24,12,'化学实验室','C11 实验材料'),(0,16,18,18,'美术教室','C12 纸张 / 布料'),(22,20,22,10,'图书阅览室','C13 纸张 / 遗留物'),(48,16,16,14,'档案室','C14 贵重品'),(0,38,32,6,'202 教室','C15 个人 / 食品 / 急救'),(32,34,32,10,'实验准备室','C16 金属 / 器材零件')]
    for a in specs: room(*a)
    doors1=[(10,12,False),(29,12,False),(52,12,False),(18,21,True),(18,27,True),(22,23,True),(44,23,True),(32,16,False),(32,30,False),(48,20,True),(56,30,False),(10,34,False),(32,34,False),(52,34,False),(32,44,False),(0,26,True)]
    doors2=[(10,12,False),(18,14,True),(40,8,True),(52,12,False),(18,23,True),(8,34,False),(22,24,True),(44,24,True),(32,20,False),(32,30,False),(48,20,True),(56,30,False),(15,38,False),(32,41,True),(52,34,False)]
    for a in doors1 if one else doors2: door(*a)
    for x,y,label in [(2,13,'西梯'),(58,31,'东梯')]:
        box(x,y,4,2,'#668b9d','#c7eef5',2); text(*p(x+.2,y+.2),label,16)
    if one:
        for x,y in [(3,5),(10,5),(43,5),(53,5),(3,37),(13,37)]: furniture(x,y,4,1.4)
        furniture(22,5,6,2); furniture(2,19,8,2); furniture(12,23,3,2)
        furniture(29,21,8,5)
        for y in [22,26]: furniture(52,y,6,1.5)
        furniture(46,38,4,2); furniture(56,38,4,2)
        for a in [(13,9,'C01'),(35,9,'C02'),(58,9,'C03'),(3,27,'C04'),(13,28,'C05'),(60,27,'C06'),(17,41,'C07'),(59,41,'C08')]: item(*a)
        for a in [(7,8),(35,7),(55,7),(5,24),(13,20,'壮'),(16,32),(52,18),(55,36),(61,41),(42,14),(40,32,'疾')]: enemy(*a)
        route([(32,43),(32,32),(20,32),(20,21),(17,21),(11,21)],'#75d5a0')
        route([(34,43),(34,32),(46,32),(46,20),(51,20)],'#77bcf2')
        route([(29,43),(29,32),(20,32),(20,14),(5,14)],'#f5cc67')
        text(*p(0,27.7),'侧门→校园侧路',14,'#6fd6ce')
        note(170,'为什么这样改',['维修间双门形成小回路。','医务室可从南侧退回走廊。','大厅花池分隔视线，仍可绕行。','门厅先给观察与分流空间。'])
        note(365,'威胁候选：11只',['9 普通 + 1 疾行 + 1 壮硕。','疾行者放东南公共区，','影响医疗与东梯路线，','不是进门就强制触发。'])
        note(575,'需要你评审',['新增维修间室外侧门是否保留？','疾行者是否适合守公共路线？','基础材料路线长度是否合适？','家具位置和数量均可调整。'])
    else:
        for x,y,w,h in [(3,5,4,2),(10,5,4,2),(23,5,4,2),(31,5,4,2),(23,11,10,2),(44,5,6,2),(54,5,6,2),(3,21,6,2),(10,27,5,2),(26,23,6,1),(35,26,6,1),(53,22,7,2),(3,40,5,1),(20,40,5,1),(38,38,5,2),(51,38,6,2)]: furniture(x,y,w,h)
        for a in [(13,9,'C09'),(34,13,'C10'),(58,9,'C11'),(3,30,'C12'),(39,28,'C13'),(59,27,'C14'),(26,42,'C15'),(59,41,'C16')]: item(*a)
        for a in [(7,8),(24,8),(35,10,'疾'),(45,8),(58,7,'疾'),(6,25),(17,30),(27,27),(50,20),(59,25,'壮'),(16,36),(45,41),(59,36,'壮'),(46,31,'疾'),(43,18)]: enemy(*a)
        route([(5,14),(16,14),(16,18),(32,18),(33,20),(33,29),(46,29),(46,32),(60,32)],'#f5cc67')
        text(*p(20,16.5),'北侧分流厅',14,'#b7d0dc')
        note(170,'两层不同的走法',['电脑室向南延伸，改变北廊。','美术室加深，南侧绕行下移。','南侧改为两间，取消重复门厅。','楼梯位置与一层严格对应。'])
        note(380,'威胁候选：15只',['10 普通 + 3 疾行 + 2 壮硕。','电脑 / 实验 / 东侧通道有疾行。','壮硕守档案与器材纵深。','疾行仇恨可跨楼层延续。'])
        note(600,'观察与撤退',['入口不直接放敌人堵落点。','电脑室可从西侧进、东侧退。','档案室具备南侧第二通路。','近路经过阅览室，有家具遮挡。'])
    save('school-demo-'+('1f' if one else '2f')+'-A.png')

def campus():
    start('学校 Demo / 校园总平面','范围提案：校园128×88格；教学楼占64×44格，与室内严格同尺度。北 ↑；本页每大格＝2世界格。',axis=2)
    box(0,0,64,44,'#3d534c',WALL,6)
    box(15,0,32,22,'#667077',WALL,6)
    text(*p(22,6),'教学楼 · 两层',26)
    text(*p(20,9),'内部见一层 / 二层图',17)
    text(*p(20,12),'外壳64×44世界格＝室内64×44格',14)
    # Campus drawing coordinates are half world-cell coordinates; architectural scale is exact.
    door(31,22); door(15,13,True)
    box(27,22,10,18,'#526263')
    box(6,24,52,5,'#526263')
    box(7,9,8,19,'#526263')
    room(2,33,9,7,'门卫亭','静态地标','#53696a')
    room(49,9,13,12,'操场边缘','本轮不设资源点','#53654d')
    furniture(2,15,4,7); text(*p(1,12),'自行车棚',16)
    furniture(19,25,6,2); furniture(39,25,6,2)
    text(*p(21,30),'前庭 / 校名牌 / 宣传栏',19)
    box(2,40,12,3,'#47745d','#83d5aa',2); text(*p(2.5,40.5),'A 校门撤离',16)
    box(2,4,10,3,'#47745d','#83d5aa',2); text(*p(2.3,4.5),'B 侧门撤离',16)
    text(*p(25,41),'出生/进入校园',17,'#83d5aa')
    enemy(40,31); enemy(10,19)
    route([(30,40),(30,29),(30,23)],'#75d5a0')
    route([(15,13),(11,13),(11,8),(8,8)],'#f5cc67')
    route([(30,29),(16,29),(14,39),(9,40)],'#77bcf2')
    note(170,'三块明确用途',['校门：抵达 / 识别 / 撤离。','前庭：观察入口，绕花坛。','西侧：后勤通路与第二退路。','东侧：操场只做环境边界。'])
    note(380,'本轮范围控制',['不加可进入食堂 / 体育馆。','不加室外资源容器。','普通丧尸暂保留2只。','两个撤离点沿用原数量。'])
    note(590,'新增与待确认',['室外由36×22改为128×88格。','建筑外壳与室内同尺度。','西侧门连一层维修间。','B撤离点位置随路线重设。'])
    text(48,1080,'校园变大只为容纳真实建筑与必要退路；没有新增整片操场探索或资源区。',16,'#f3ca68')
    save('school-demo-campus-A.png')

if __name__=='__main__':
    campus(); floor(True); floor(False)
    print('Created 3 discussion PNG plans; runtime untouched.')
