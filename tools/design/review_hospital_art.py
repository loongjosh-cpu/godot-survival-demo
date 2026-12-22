"""Compose review sheets from real Godot captures; no replacement/mock gameplay."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import sys
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'art-tests/evidence'
FONT=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',18)
def frame(canvas,path,at,size=(480,270)):
    im=Image.open(path).convert('RGB').resize(size,Image.Resampling.NEAREST)
    canvas.paste(im,at)
def label(canvas,at,text):ImageDraw.Draw(canvas).text(at,text,font=FONT,fill='#d9dfcc')

if '--ward-trim' in sys.argv:
    sheet = Image.new('RGB', (1920, 1716), '#1e2b25')
    for row, (key, name) in enumerate([('interior', '202病房墙脚与地坪'), ('closed', '走廊看关闭的门'), ('open', '同位置看打开的门')]):
        for col, (state, title) in enumerate([('before', '上一版'), ('after', '本轮样板')]):
            label(sheet, (col * 960 + 12, row * 572 + 5), name + ' · ' + title)
            frame(sheet, OUT / f'hospital-art-ward-trim-{state}-{key}.png', (col * 960, row * 572 + 32), size=(960, 540))
    sheet.save(OUT / 'hospital-ward-trim-comparison.png')
    sys.exit(0)

if '--ward-polish' in sys.argv:
    sheet=Image.new('RGB',(1920,1716),'#1e2b25')
    for row,(key,name) in enumerate([('pair','202病房 · 同屏'),('east','202病房 · 东侧'),('bag','旅行袋与接地')]):
        for col,(state,title) in enumerate([('bed-polish-before','上一版'),('bed-polish-after','局部精修样板')]):
            label(sheet,(col*960+12,row*572+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*960,row*572+32),size=(960,540))
    sheet.save(OUT/'hospital-ward-polish-comparison.png')
    print('Saved normal-resolution ward comparison.')
    sys.exit(0)

if '--storage' in sys.argv:
    sheet=Image.new('RGB',(960,1208),'#1e2b25')
    for row,(key,name) in enumerate([('equipment','后勤机组与工具箱'),('linen','连续布草柜'),('archive','连续档案柜'),('maintenance','维修柜与周转箱')]):
        for col,(state,title) in enumerate([('finish-storage-before','上一版'),('finish-storage-after','本轮整理')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-storage-comparison.png')
    sheet=Image.new('RGB',(1440,302),'#1e2b25')
    for i in range(3):
        label(sheet,(i*480+12,5),f'医院{i+1}F · 审查俯视（关闭遮罩）')
        frame(sheet,OUT/f'hospital-art-finish-storage-after-overview-{i+1}.png',(i*480,32))
    sheet.save(OUT/'hospital-storage-overviews.png')
    print('Saved storage/contact comparison and refreshed three-floor overview.')
    sys.exit(0)

if '--imaging' in sys.argv:
    sheet=Image.new('RGB',(960,906),'#1e2b25')
    for row,(key,name) in enumerate([('imaging','影像检查室'),('lab','检验室南侧'),('lab-near','长短检验台')]):
        for col,(state,title) in enumerate([('imaging-before','上一版'),('imaging-after','本轮样板')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-imaging-comparison.png')
    print('Saved imaging/laboratory comparison from actual captures.')
    sys.exit(0)

if '--surgery' in sys.argv:
    sheet=Image.new('RGB',(960,1208),'#1e2b25')
    for row,(key,name) in enumerate([('operating','手术床与器械柜'),('prep','准备室 · 宽/深柜体'),('sterile','消毒备品台'),('reserve','医疗储备间')]):
        for col,(state,title) in enumerate([('surgery-before','上一版'),('surgery-after','本轮样板')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-surgery-comparison.png')
    print('Saved surgical/sterile specimen comparison.')
    sys.exit(0)

if '--bed-angle' in sys.argv:
    sheet=Image.new('RGB',(960,604),'#1e2b25')
    for row,(key,name) in enumerate([('pair','同屏床面与立面'),('east','东侧正常镜头')]):
        for col,(state,title) in enumerate([('bed-before','修正前'),('bed-after','投影修正')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-bed-angle-comparison.png')
    print('Saved bed projection comparison from actual viewport captures.')
    sys.exit(0)

if '--ward' in sys.argv:
    sheet=Image.new('RGB',(960,1208),'#1e2b25')
    for row,(key,name) in enumerate([('ward202','202病房 · 横竖床'),('single-ward','单人病房 · 床柜'),('nursing','护理工作站'),('medicine','护理药柜')]):
        for col,(state,title) in enumerate([('ward-before','上一版'),('ward-after','本轮样板')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-ward-comparison.png')
    print('Saved ward/nursing comparison from actual viewport captures.')
    sys.exit(0)

if '--finish' in sys.argv:
    sheet=Image.new('RGB',(960,906),'#1e2b25')
    for row,(key,name) in enumerate([('vertical-waiting','竖向候诊椅'),('entry-near','门诊正门与墙体'),('registration','前厅整体')]):
        for col,(state,title) in enumerate([('finish-before','上一版'),('finish-after','本轮整理')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-finish-comparison.png')
    print('Saved vertical seating and entrance comparison.')
    sys.exit(0)

if '--details' in sys.argv:
    sheet=Image.new('RGB',(960,906),'#1e2b25')
    for row,(key,name) in enumerate([('triage','分诊台与候诊椅'),('equipment','设备机组'),('ward-hall','病区护墙带')]):
        for col,(state,title) in enumerate([('detail-before','细化前'),('detail-after','细化后')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-detail-comparison.png')
    sheet=Image.new('RGB',(1440,302),'#1e2b25')
    for i in range(3):
        label(sheet,(i*480+12,5),f'细化后医院{i+1}F · 审查俯视（关闭遮罩）')
        frame(sheet,OUT/f'hospital-art-detail-after-overview-{i+1}.png',(i*480,32))
    sheet.save(OUT/'hospital-detail-overviews.png')
    print('Saved detail comparison and three-floor overview sheets.')
    sys.exit(0)

if '--sample' in sys.argv:
    sheet=Image.new('RGB',(960,906),'#1e2b25')
    for row,(key,name) in enumerate([('registration','入口挂号区'),('triage','分诊岛与等候区'),('emergency','急诊开间')]):
        for col,(state,title) in enumerate([('sample-before','样板前'),('sample-after','本地生成样板')]):
            label(sheet,(col*480+12,row*302+5),name+' · '+title)
            frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
    sheet.save(OUT/'hospital-sample-comparison.png')
    print('Saved specimen comparison from actual viewports.')
    sys.exit(0)

pairs=[('clinic','普通诊室'),('ward','病房'),('ambulance','救护车回转场'),('surgery','手术区')]
sheet=Image.new('RGB',(960,4*302),'#1e2b25')
for row,(key,name) in enumerate(pairs):
    label(sheet,(12,row*302+5),name+' · 原型占位');label(sheet,(492,row*302+5),name+' · 医院试行')
    for col,state in enumerate(['before','after']):frame(sheet,OUT/f'hospital-art-{state}-{key}.png',(col*480,row*302+32))
sheet.save(OUT/'hospital-art-comparison.png')
views=[('entrance-sign','入口雨棚'),('clinic','旧门诊'),('garden-landmark','银杏庭院'),('triage','急诊分诊'),('ambulance','救护车场'),('equipment','设备机组'),('ward','普通病房'),('archive','病历档案'),('ward-hall','公共南廊'),('surgery','手术室'),('reserve','医疗储备'),('clinic-hall','旧诊廊')]
sheet=Image.new('RGB',(1440,4*302),'#1e2b25')
for i,(key,name) in enumerate(views):
    x,y=(i%3)*480,(i//3)*302
    label(sheet,(x+12,y+5),name);frame(sheet,OUT/f'hospital-art-after-{key}.png',(x,y+32))
sheet.save(OUT/'hospital-art-contact.png')
sheet=Image.new('RGB',(1440,302),'#1e2b25')
for i in range(3):
    label(sheet,(i*480+12,5),f'医院{i+1}F · 审查俯视（关闭视野遮罩）')
    frame(sheet,OUT/f'hospital-art-after-overview-{i+1}.png',(i*480,32))
sheet.save(OUT/'hospital-art-overviews.png')
print('Saved comparison, twelve-view contact and three-floor overview sheets.')
