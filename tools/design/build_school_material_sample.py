"""Native SVG alternatives for the existing school assets; no runtime replacement."""
from pathlib import Path
import random
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'art-tests/expedition/art/school/material-study'
OUT.mkdir(exist_ok=True)
def rect(x,y,w,h,c):return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>'
def save(name,w,h,parts):
    (OUT/(name+'.svg')).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" shape-rendering="crispEdges">'+''.join(parts)+'</svg>',encoding='utf-8')
p=[rect(6,43,6,21,'#3e4941'),rect(84,43,6,21,'#3e4941'),rect(4,63,10,3,'#303c36'),rect(82,63,10,3,'#303c36'),rect(2,28,92,26,'#514c3e'),rect(4,29,88,3,'#ac9065'),rect(5,32,86,16,'#99805a'),rect(5,48,86,5,'#726047'),rect(47,32,2,20,'#5c5141'),rect(10,51,76,3,'#5b5342'),rect(15,55,66,3,'#505143')]
for x in [7,55]:
    p += [rect(x,4,32,10,'#3e4d43'),rect(x+2,4,28,3,'#82917a'),rect(x+3,14,3,10,'#4b5446'),rect(x+26,14,3,10,'#4b5446'),rect(x+4,18,24,16,'#40534c'),rect(x+5,18,22,13,'#c3c2a0'),rect(x+16,20,1,10,'#8b8d78'),rect(x+7,21,6,1,'#9c9e83'),rect(x+19,24,6,1,'#9c9e83'),rect(x+2,42,10,2,'#b79b6b'),rect(x+24,38,4,2,'#76664f')]
save('desk',96,66,p)
p=[rect(0,0,144,56,'#343f3c'),rect(2,2,140,50,'#77684f'),rect(4,3,136,2,'#b29b70'),rect(7,7,130,38,'#2f4b40'),rect(9,9,126,2,'#3a574a'),rect(6,46,132,5,'#a39069'),rect(6,51,132,3,'#4e4c3e')]
for x,y,w in [(18,16,36),(18,23,22),(82,17,28),(82,24,18),(96,32,16)]:p.append(rect(x,y,w,1,'#81947e'))
p += [rect(22,46,6,2,'#d3cdb1'),rect(106,45,12,4,'#5a6557'),rect(121,47,8,2,'#c5b890')]
save('blackboard',144,56,p)
for variant in range(8):
    rng=random.Random(4120+variant)
    p=[rect(0,0,48,48,'#7d826e')]
    for y in [0,24]:
        for x in [0,24]:
            p.append(rect(x+1,y+1,23,23,rng.choice(['#94977f','#989b82','#969980'])))
            for _ in range(3):
                dx=rng.randrange(2,17,2);dy=rng.randrange(2,17,2)
                p += [rect(x+dx,y+dy,6,4,'#90947c'),rect(x+dx+2,y+dy+4,4,2,'#92967e')]
            if rng.random()<.4:p.append(rect(x+2,y+21,6,2,'#868d76'))
    save('floor-'+str(variant),48,48,p)
    if variant==0:save('floor',48,48,p)
p=[rect(0,0,288,164,'#3d4d43'),rect(2,2,284,150,'#7b8575'),rect(4,3,280,5,'#a5ab94'),rect(8,10,272,138,'#485b46'),rect(12,14,264,130,'#55513b'),rect(2,150,284,12,'#5e6c59'),rect(6,151,276,3,'#87917b')]
for x in range(4,288,48):
    p += [rect(x,4,2,6,'#646f60'),rect(x,152,2,9,'#414f43')]
rng=random.Random(527)
for row,y in enumerate(range(24,134,24)):
    for x in range(26,266,28):
        xx=min(x+(8 if row%2 else 0)+rng.randrange(-4,5,2),264)
        yy=y+rng.randrange(-4,5,2);width=rng.choice([20,24,28])
        light=rng.choice(['#6c8155','#718759','#788b5c'])
        p += [rect(xx-width//2,yy+4,width,14,'#334a38'),rect(xx-width//2-2,yy+6,width+4,6,'#3b563e'),rect(xx-width//2+2,yy,width-2,12,'#58734b'),rect(xx-width//2+4,yy-2,width-8,10,'#627b4f'),rect(xx-4,yy,8,4,light),rect(xx+4,yy+8,6,4,'#496540')]
p += [rect(20,152,18,2,'#b0ad90'),rect(246,156,12,2,'#4b594b')]
save('planter',288,164,p)
print('Created native SVG material study with eight stable floor variants in',OUT)
