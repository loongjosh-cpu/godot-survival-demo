"""Prepare local generated material samples, with reproducible seam/color treatment.

Periodic component follows Lionel Moisan, Periodic plus Smooth Image Decomposition
(JMIV 2011), https://helios2.mi.parisdescartes.fr/~moisan/p%2Bs/ .
Independent NumPy implementation of the boundary Poisson solve, not copied code.
"""
from pathlib import Path
import json, hashlib
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from material_processing import periodic_component as periodic

base=Path('D:/AI-Art/ComfyUI')
out=base/'output/outdoor-material-study-v1';out.mkdir(exist_ok=True)
targets={'concrete':([151,149,138],9),'asphalt':([80,83,80],8),'grass':([91,108,65],16)}
def seam_measure(a):
    return {'horizontal_mae':float(np.abs(a[:,0].astype(float)-a[:,-1]).mean()),
            'vertical_mae':float(np.abs(a[0].astype(float)-a[-1]).mean())}
def material_atlas(pixels):
    # A larger periodic atlas changes the phase continuously across neighbouring
    # repeats. It reuses generated texels; it does not invent higher-resolution detail.
    size=1024;yy,xx=np.meshgrid(np.arange(size),np.arange(size),indexing='ij')
    u=xx+25*np.sin(2*np.pi*yy/size)+17*np.sin(2*np.pi*(xx+yy)/size)
    v=yy+21*np.sin(2*np.pi*xx/size)+13*np.cos(2*np.pi*(xx-yy)/size)
    x0=np.floor(u).astype(int);y0=np.floor(v).astype(int)
    fx=(u-x0)[:,:,None];fy=(v-y0)[:,:,None]
    a=pixels[y0%256,x0%256].astype(float);b=pixels[y0%256,(x0+1)%256].astype(float)
    c=pixels[(y0+1)%256,x0%256].astype(float);d=pixels[(y0+1)%256,(x0+1)%256].astype(float)
    atlas=(a*(1-fx)+b*fx)*(1-fy)+(c*(1-fx)+d*fx)*fy
    atlas=np.rint(atlas).clip(0,255).astype('uint8')
    border=np.rint((atlas[:,0].astype(float)+atlas[:,-1])/2).astype('uint8')
    atlas[:,0]=border;atlas[:,-1]=border
    border=np.rint((atlas[0].astype(float)+atlas[-1])/2).astype('uint8')
    atlas[0]=border;atlas[-1]=border
    return atlas
records=[]
for kind,(mean,cap) in targets.items():
    report=json.loads((base/'logs'/f'school_outdoor_{kind}_v2-validation.json').read_text())
    assert report['status']['status_str']=='success'
    entry=report['outputs']['8']['images'][0]
    source=base/'output'/entry['subfolder']/entry['filename']
    raw=np.asarray(Image.open(source).convert('RGB'),dtype=float)
    fixed=periodic(raw)
    luma=fixed@np.array([.2126,.7152,.0722])
    fixed=luma[:,:,None]+(fixed-luma[:,:,None])*(.80 if kind=='grass' else .92)
    delta=fixed-fixed.mean(axis=(0,1));delta*=min(1,cap/max(float(luma.std()),.01))
    fixed=np.clip(delta+np.array(mean),0,255)
    tile=Image.fromarray(np.rint(fixed).astype('uint8')).resize((256,256),Image.Resampling.LANCZOS)
    a=np.asarray(tile,dtype=float).copy()
    # Narrow symmetric edge correction after resampling. Shared values at opposite
    # edges avoid introducing a final one-pixel color step during tiling.
    for offset in range(8):
        weight=(1-offset/8)**2
        average=(a[:,offset]+a[:,-1-offset])/2
        a[:,offset]=(1-weight)*a[:,offset]+weight*average
        a[:,-1-offset]=(1-weight)*a[:,-1-offset]+weight*average
    for offset in range(8):
        weight=(1-offset/8)**2
        average=(a[offset]+a[-1-offset])/2
        a[offset]=(1-weight)*a[offset]+weight*average
        a[-1-offset]=(1-weight)*a[-1-offset]+weight*average
    pixels=np.rint(a).clip(0,255).astype('uint8')
    tile=Image.fromarray(pixels);tile.save(out/f'{kind}.png')
    atlas=material_atlas(pixels)
    Image.fromarray(atlas).save(out/f'{kind}-atlas.png')
    assert np.array_equal(atlas[:,0],atlas[:,-1]) and np.array_equal(atlas[0],atlas[-1])
    repeat=Image.new('RGB',(768,768))
    for y in range(3):
        for x in range(3):repeat.paste(tile,(x*256,y*256))
    repeat.save(out/f'{kind}-repeat-3x3.png')
    assert np.array_equal(pixels[:,0],pixels[:,-1]) and np.array_equal(pixels[0],pixels[-1])
    records.append({'kind':kind,'source':str(source),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),
                    'source_size':list(raw.shape[:2]),'texture_size':[256,256],'world_repeat':[96,96],
                    'raw_seams':seam_measure(raw),'export_seams':seam_measure(pixels),
                    'export_mean':pixels.mean(axis=(0,1)).tolist(),'export_std':pixels.std(axis=(0,1)).tolist(),
                    'atlas_pixels':[1024,1024],'atlas_world_repeat':[384,384],'atlas_seams':seam_measure(atlas),
                    'atlas_note':'Continuous periodic phase variation of the 256px generated tile; same texels-per-world-unit, not AI upscaling or four new unique samples.'})
grass=Image.open(out/'grass.png').convert('RGBA')
fringe=grass.crop((0,0,256,64))
alpha=np.zeros((64,256),dtype='uint8')
for x in range(256):
    reach=30+int(9*np.sin(x*.13)+5*np.sin(x*.41))
    for y in range(64):alpha[y,x]=int(255*max(0,min(1,(reach-y)/14)))
fringe.putalpha(Image.fromarray(alpha))
for direction,image in [('n',fringe),('s',fringe.transpose(Image.Transpose.FLIP_TOP_BOTTOM)),
                        ('w',fringe.transpose(Image.Transpose.ROTATE_90)),('e',fringe.transpose(Image.Transpose.ROTATE_270))]:
    image.save(out/f'grass-fringe-{direction}.png')
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',18)
sheet=Image.new('RGB',(900,356),'#e7e4d9');draw=ImageDraw.Draw(sheet)
draw.text((14,10),'LOCAL SDXL BASE MATERIAL STUDY / NO STYLE LoRA / NOT FINAL GAME ART',font=font,fill='#222222')
for i,kind in enumerate(targets):
    draw.text((i*300+16,48),kind,font=font,fill='#222222')
    sheet.paste(Image.open(out/f'{kind}.png'),(i*300+16,84))
sheet.save(out/'material-contact-sheet.png')
(base/'logs/outdoor-material-export-validation.json').write_text(json.dumps({'records':records,
 'method':'Moisan periodic component + restrained color/contrast + 256px export + narrow shared-edge correction',
 'scope':'Image preparation only. World positions, collision, patrols and default game assets unchanged.'},indent=2),encoding='utf-8')
print('Exported concrete/asphalt/grass and fringe samples; opposite-edge pixel differences are zero.')
