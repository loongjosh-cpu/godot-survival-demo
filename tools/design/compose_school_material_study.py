from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[2]/'art-tests/evidence'
font=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',22)
for stem,rows in [('school-material-study',[('classroom','教室'),('planter','校园花坛')]),('school-edge-comparison',[('shelter-north','车棚北侧'),('planter-range','花坛视野边缘')])]:
    board=Image.new('RGB',(1920,1160),'#242d2a');draw=ImageDraw.Draw(board)
    for row,(name,label) in enumerate(rows):
        for col,state in enumerate(['current','candidate'] if 'material' in stem else ['before','after']):
            filename=('material-study-'+name+'-'+state if 'material' in stem else 'school-edge-'+name+'-'+state)+'.png'
            picture=Image.open(root/filename).convert('RGB')
            assert picture.size==(960,540),picture.size
            y=row*580
            draw.text((col*960+18,y+7),label+' · '+({'current':'现有表现','candidate':'材质候选（仅小样）','before':'修复前','after':'修复后'}[state]),font=font,fill='#e5e9de')
            board.paste(picture,(col*960,y+40))
    board.save(root/(stem+'.png'))
print('Composed material and visibility comparison boards from actual runtime captures')
board=Image.new('RGB',(1920,1160),'#242d2a');draw=ImageDraw.Draw(board)
for row,(name,label) in enumerate([('classroom','教室'),('planter','校园花坛')]):
    for col,state in enumerate(['v1','candidate']):
        y=row*580
        draw.text((col*960+18,y+7),label+' · '+('上轮小样' if state=='v1' else '本轮修订小样'),font=font,fill='#e5e9de')
        picture=Image.open(root/('material-study-'+name+'-'+state+'.png')).convert('RGB')
        board.paste(picture,(col*960,y+40))
board.save(root/'school-material-revision.png')
