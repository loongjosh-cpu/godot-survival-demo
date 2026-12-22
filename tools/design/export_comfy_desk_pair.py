"""Restore protected body pixels and export a shared-transform 40x32-limit pair."""
from pathlib import Path
import json, hashlib
from collections import deque
from PIL import Image, ImageDraw, ImageFont, ImageChops

base=Path('D:/AI-Art/ComfyUI')
out=base/'output/desk-pair-v1';out.mkdir(exist_ok=True)
closed=Image.open(base/'input/school-desk-closed-alpha-v6.png').convert('RGBA')
report=json.loads((base/'logs/school_desk_i2i_v7-validation.json').read_text())
assert report['status']['status_str']=='success'
entry=report['outputs']['8']['images'][0]
raw=Image.open(base/'output'/entry['subfolder']/entry['filename']).convert('RGB')
mask=Image.open(base/'input/school-desk-edit-mask-v7.png').convert('L')
closed_rgb=Image.open(base/'output/local-test/i2i/school_desk_i2i_v6_00001_.png').convert('RGB')
composed=Image.composite(raw,closed_rgb,mask)
opened=composed.convert('RGBA'); px=opened.load();w,h=opened.size
bg=composed.getpixel((0,0));pending=deque([(0,0)]);visited=set()
while pending:
    x,y=pending.popleft()
    if (x,y) in visited or not(0<=x<w and 0<=y<h):continue
    visited.add((x,y)); color=px[x,y]
    if max(abs(color[i]-bg[i]) for i in range(3))>35:continue
    px[x,y]=(0,0,0,0)
    pending.extend(((x-1,y),(x+1,y),(x,y-1),(x,y+1)))
opened=Image.composite(opened,closed,mask)
protected_changes=sum(a!=b and m==0 for a,b,m in zip(closed.getdata(),opened.getdata(),mask.getdata()))
assert protected_changes==0
closed.save(out/'closed-source.png');opened.save(out/'open-source.png')
bounds=closed.getbbox();open_bounds=opened.getbbox()
union=(min(bounds[0],open_bounds[0]),min(bounds[1],open_bounds[1]),max(bounds[2],open_bounds[2]),max(bounds[3],open_bounds[3]))
scale=min(40/(bounds[2]-bounds[0]),32/(bounds[3]-bounds[1]))
body_size=(round((union[2]-union[0])*scale),round((union[3]-union[1])*scale))
canvas=(body_size[0]+8,body_size[1]+8)
runtime=[]
for state,image in [('closed',closed),('open',opened)]:
    target=Image.new('RGBA',canvas)
    target.paste(image.crop(union).resize(body_size,Image.Resampling.NEAREST),(4,4))
    assert set(target.getchannel('A').getdata())<={0,255}
    target.save(out/f'container-desk-{state}-v1.png');runtime.append(target)
runtime_mask=mask.crop(union).resize(body_size,Image.Resampling.NEAREST)
runtime_protected_changes=sum(a!=b and m==0 for a,b,m in zip(runtime[0].crop((4,4,4+body_size[0],4+body_size[1])).getdata(),runtime[1].crop((4,4,4+body_size[0],4+body_size[1])).getdata(),runtime_mask.getdata()))
assert runtime_protected_changes==0
assert runtime[0].getbbox()==runtime[1].getbbox(),'Shared body bounds changed'
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',16)
sheet=Image.new('RGB',(900,580),'#dfdfd4');draw=ImageDraw.Draw(sheet)
draw.text((15,12),'LOCAL DESK PAIR / MASKED DRAWER EDIT / SHARED BODY AND FOOT ANCHOR',font=font,fill='#222222')
for index,(label,image) in enumerate(zip(('Closed','Open'),(closed,opened))):
    x=index*450
    draw.text((x+18,45),label,font=font,fill='#222222')
    preview=image.crop(union);preview.thumbnail((360,280),Image.Resampling.NEAREST)
    sheet.paste(preview,(x+45,76),preview)
    actual=runtime[index]
    draw.text((x+18,370),'1x logical pixels       4x nearest-neighbor',font=font,fill='#222222')
    sheet.paste(actual,(x+42,405),actual)
    enlarged=actual.resize((actual.width*4,actual.height*4),Image.Resampling.NEAREST)
    sheet.paste(enlarged,(x+165,398),enlarged)
sheet.save(out/'pair-inspection.png')
frames=[]
for sprite in runtime:
    frame=Image.new('RGB',(256,240),'#7b826e')
    enlarged=sprite.resize((sprite.width*5,sprite.height*5),Image.Resampling.NEAREST)
    frame.paste(enlarged,((256-enlarged.width)//2,240-enlarged.height-12),enlarged)
    frames.append(frame)
frames[0].save(out/'pair-toggle.gif',save_all=True,append_images=frames[1:],duration=1000,loop=0,disposal=2)
result={'protected_source_pixel_changes':protected_changes,'protected_runtime_pixel_changes':runtime_protected_changes,
        'canvas':canvas,'closed_bounds':runtime[0].getbbox(),'open_bounds':runtime[1].getbbox(),
        'source_edit_box':mask.getbbox(),'body_limit':[40,32],'runtime_body_size':body_size,
        'anchor':[canvas[0]/2,4+body_size[1]],'alpha_values':[0,255],
        'note':'Review exports only. Shared crop and scale, closed body foot anchor. Mask preserves all other RGBA pixels exactly. No automatic production replacement.',
        'sha256':{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in out.glob('*.png')}}
(base/'logs/desk-pair-export-validation.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
print(json.dumps(result,indent=2))
