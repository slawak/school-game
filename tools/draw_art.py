"""Render the original backgrounds directly at 1920×1080 without smoothing."""
import math
import random
from functools import lru_cache
from PIL import Image, ImageFont

from pixel_art import BACKGROUND_SCALE as SCALE, BACKGROUND_SIZE, PixelDraw, save_art

@lru_cache(maxsize=None)
def font(size):
    name = "DejaVuSansMono-Bold.ttf"
    for path in (name, f"/usr/share/fonts/truetype/dejavu/{name}", f"/usr/share/fonts/TTF/{name}"):
        try:
            return ImageFont.truetype(path, size * SCALE)
        except OSError:
            continue
    raise SystemExit("Install DejaVu Sans Mono Bold to render the original lettering.")

def mix(first, second, t):
    a=bytes.fromhex(first.lstrip("#"))
    b=bytes.fromhex(second.lstrip("#"))
    return tuple(round(x+(y-x)*t) for x,y in zip(a,b))

def line(draw,points,color,width=2):
    draw.line(points, fill=color,width=width)

def background():
    im = Image.new("RGB", tuple(value * SCALE for value in BACKGROUND_SIZE))
    return im, PixelDraw(im, SCALE)

def hall():
    im,d=background()
    for y in range(540):
        line(d,[(0,y),(960,y)],mix("142332","273c48",y/540),1)
    # Floating chalk dust, subdued drafting grid and long cast shadow.
    rng=random.Random(741)
    for x in range(-1200,1200,52):
        line(d,[(x,0),(x+990,540)],"#243643",1)
        line(d,[(x,0),(x-990,540)],"#243643",1)
    def p(x,z,h=0):
        return (int(x-z*.64),int(162+x*.247+z-h))
    def tile(x1,x2,z1,z2,color):
        d.polygon([p(x1,z1),p(x2,z1),p(x2,z2),p(x1,z2)],fill=color)
    def panel(x1,x2,bt,tp,color,z=0):
        d.polygon([p(x1,z,bt),p(x2,z,bt),p(x2,z,tp),p(x1,z,tp)],fill=color)
    def face(x,z1,z2,bt,tp,color):
        d.polygon([p(x,z1,bt),p(x,z2,bt),p(x,z2,tp),p(x,z1,tp)],fill=color)
    def label(x,z,h,text,size,color):
        ft=font(size)
        # Render the lettering in the wall plane.
        tex=Image.new("RGBA",(round(ft.getlength(text))+5*SCALE,(size+5)*SCALE))
        PixelDraw(tex,SCALE).text((1,-1),text,font=ft,fill=color)
        x0,y0=p(x,z,h)
        for sx in range(tex.width):
            col=tex.crop((sx,0,sx+1,tex.height))
            im.paste(col,(x0*SCALE+sx,y0*SCALE+int(sx*.247)),col)
    low,high=110,875
    depth=139
    d.polygon([(x+14,y+13) for x,y in [p(low,0),p(high,0),p(high,depth),p(low,depth)]],fill="#172632")
    panel(low,high,-11,0,"#42515a",depth)
    face(high,0,depth,-11,0,"#323f46")
    for iz in range(5):
        for ix in range(26):
            x1=low+ix*32
            if x1>=high: break
            z1=iz*29
            tile(x1,min(x1+32,high),z1,min(z1+29,depth),["#adaba0","#b9b5a2","#a4a79a","#bab7a6"][(ix+iz*3)%4])
            line(d,[p(x1,z1),p(min(x1+32,high),z1)],"#8e968f",1)
            if (ix + iz) % 3 == 0 and x1 + 23 < high and z1 + 22 < depth:
                tile(x1+10,x1+17,z1+17,z1+18,"#bcb8a7")
                tile(x1+19,x1+23,z1+21,z1+22,"#9ea398")
    tile(low,high,9,13,"#848f88")
    tile(low,high,115,119,"#6e827e")
    tile(low,high,121,123,"#c4c0aa")
    # Brick and wood trim on the main wall.
    panel(low,high,0,157,"#233945")
    panel(low+4,high-4,9,150,"#a3aea6")
    panel(low+4,high-4,53,142,"#d4c8ad")
    for h in range(63,142,18):
        for x in range(low+(h%7)*4,high,42):
            panel(x,min(high-4,x+2),h-2,h+5,"#c8bea7")
    for h1,h2,c in [(0,8,"#3d4d4c"),(8,12,"#778880"),(45,50,"#435d56"),(49,54,"#82968a"),(140,145,"#929c91"),(146,153,"#ded2b5"),(154,159,"#708a85")]:
        panel(low,high,h1,h2,c)
    for x in range(low+8,high-14,22):
        panel(x,x+3,12,44,"#81978c")
    # Left-end wall and its windows. 
    face(low,0,depth,0,156,"#8a958b")
    face(low+1,3,depth-2,46,141,"#b7b7a3")
    face(low+2,1,depth,146,153,"#c7c7ad")
    face(low+2,0,depth,0,8,"#465e56")
    for z in [24,66,108]:
        face(low+3,z-13,z+13,61,125,"#405e61")
        face(low+4,z-10,z+10,65,122,"#a0b6aa")
        face(low+5,z-8,z+8,70,118,"#e9d8a2")
        face(low+5,z-8,z+8,92,95,"#849c91")
        face(low+5,z-13,z+14,60,64,"#e1d6b8")
    # Interior doors. Room numbers on enamel plates, subjects printed on transoms.
    courses=[("MATH","101","#57897f","#d4e5ac"),("MUSIC","102","#ad7350","#ffce8b"),("LITERATURE","103","#816e8e","#e8c6e7")]
    for cx,(subject,num,accent,highlight) in zip([275,465,655],courses):
        tile(cx-28,cx+34,0,18,"#838c7f")
        panel(cx-35,cx+38,0,118,"#485951")
        panel(cx-32,cx+34,1,115,"#e0cba6")
        panel(cx-28,cx+29,1,111,"#34464b")
        panel(cx-25,cx+25,3,106,accent)
        panel(cx-19,cx+15,57,99,"#394b4f")
        panel(cx-16,cx+12,61,95,"#aab5a4")
        panel(cx-14,cx+9,64,92,"#d2d3ab")
        panel(cx-12,cx-7,65,91,highlight)
        panel(cx-18,cx+18,10,40,"#506461")
        panel(cx-15,cx+15,13,37,accent)
        panel(cx+16,cx+20,42,52,"#edcc88")
        panel(cx-44,cx+43,117,138,"#455b58")
        panel(cx-42,cx+40,119,135,"#253d41")
        label(cx-int(font(12).getlength(subject)/(2*SCALE)),0,134,subject,12,"#fff2c8")
        panel(cx+40,cx+64,75,92,"#c3ba9a")
        label(cx+42,0,90,num,10,"#48575a")
    # Tall divided windows cast pools of light across the floor.
    for cx in [166,369,554,747]:
        panel(cx-23,cx+25,54,132,"#6f766b")
        panel(cx-21,cx+22,57,130,"#f1deb2")
        panel(cx-17,cx+18,62,126,"#819d99")
        for idx,(bot,top) in enumerate([(65,91),(96,123)]):
            for x1,x2 in [(cx-15,cx-2),(cx+2,cx+15)]:
                panel(x1,x2,bot,top,["#ddcc96","#e8dca9"][idx])
                panel(x1,x1+3,bot,top,"#abc0ae")
        panel(cx-26,cx+27,52,57,"#ecd5ac")
        tile(cx-12,cx+26,26,29,"#c9bfa0")
        tile(cx-9,cx+30,31,45,"#cfcaab")
        tile(cx-7,cx+32,49,61,"#c9c4a8")
    # Noticeboard with clipped assignment cards.
    panel(799,852,49,120,"#4d615d")
    panel(803,848,54,116,"#bb9872")
    for x,h in [(807,109),(829,98),(815,85)]:
        panel(x,x+12,h-21,h,"#e8dbb8")
        panel(x+3,x+8,h-7,h-5,"#bd7460")
    for cx in [212,405,593,787]:
        panel(cx-8,cx+12,131,136,"#78897d")
        panel(cx-6,cx+10,130,133,"#f4dea0")
    # Low bench, front edge at right.
    for x in [746,810]:
        face(x,81,90,0,21,"#465a59")
        face(x,103,109,0,20,"#465a59")
    for z in [83,91,99]:
        d.polygon([p(736,z,20),p(822,z,20),p(822,z+6,20),p(736,z+6,20)],fill="#986b50")
        line(d,[p(736,z,21),p(822,z,21)],"#c79969",3)
    save_art(im,"hall.png")

def classroom(course):
    rng=random.Random(500+course)
    im,d=background()
    base=["#b0bba6","#c6aa93","#b8a4ac"][course]
    rail=["#648983","#9b7868","#817084"][course]
    deep=["#355b5b","#715c59","#5a5265"][course]
    paper="#e8dcc0"
    d.rectangle((0,0,960,540),fill=base)
    d.rectangle((0,0,960,55),fill=deep)
    d.rectangle((0,54,960,65),fill="#d6c9a9")
    for x in range(0,960,80):
        d.rectangle((x,65,x+2,310),fill=mix(base,"3c4b50",.07))
    for y in range(85,300,32):
        line(d,[(0,y),(960,y)],mix(base,"3c4b50",.05),2)
    d.rectangle((0,293,960,386),fill=rail)
    for x in range(0,960,28):
        d.rectangle((x+3,306,x+23,375),outline=deep,width=2)
        line(d,[(x+6,309),(x+6,370)],mix(rail,paper,.15),1)
        line(d,[(x+8,371),(x+19,371)],mix(rail,paper,.15),1)
    for y,h,c in [(289,6,deep),(295,5,"#ccbaa0"),(379,8,deep),(388,2,"#d2c2a4")]:
        d.rectangle((0,y,960,y+h),fill=c)
    d.rectangle((0,391,960,540),fill=mix(deep,"1c2a38",.40))
    for y in range(395,540,17):
        line(d,[(0,y),(960,y)],mix(deep,"172433",.35))
    # Skylight windows with dusk skyline and curtains.
    for cx in [105,858]:
        d.rectangle((cx-72,90,cx+74,264),fill="#737e76")
        d.rectangle((cx-70,85,cx+71,257),fill=paper)
        for y in range(92,248):
            line(d,[(cx-62,y),(cx+62,y)],mix("83ada7","f5ce92",(y-92)/157),1)
        d.ellipse((cx+21,121,cx+44,144),fill="#ffdfae")
        for x in range(cx-62,cx+60,14):
            yt=225-rng.randrange(8,30)
            d.rectangle((x,yt,x+11,247),fill="#a0aca0")
        d.rectangle((cx-64,245,cx+64,249),fill="#849b90")
        for x in [cx-23,cx+22]:
            d.rectangle((x,90,x+4,250),fill="#ded2b4")
        d.rectangle((cx-64,158,cx+64,163),fill="#ddd4b5")
        d.rectangle((cx-78,255,cx+78,263),fill=paper)
        d.polygon([(cx-73,84),(cx-45,84),(cx-58,154),(cx-69,165)],fill=rail)
        d.polygon([(cx+45,84),(cx+73,84),(cx+69,165),(cx+57,155)],fill=rail)
    # Blackboard and classroom-specific lessons.
    d.rectangle((257,95,702,267),fill=deep)
    d.rectangle((250,87,696,260),fill="#9a816a")
    d.rectangle((255,92,691,253),fill="#dac5a0")
    board=["#345e59","#465c57","#485857"][course]
    d.rectangle((260,97,687,247),fill=board)
    for _ in range(110):
        x,y=rng.randint(262,680),rng.randint(99,243)
        line(d,[(x,y),(x+rng.randint(1,7),y)],mix(board,"a8b49b",.12),1)
    chalk="#d5ddc2"; tint=["#d9c590","#f2c997","#e5c6cd"][course]
    def tx(x,y,txt,size,col=chalk):
        d.text((x,y),txt,font=font(size),fill=col)
    tx(286,111,["GEOMETRY","RHYTHM STUDIES","THE READING ROOM"][course],17,tint)
    line(d,[(286,137),(475,137)],tint,2)
    if course==0:
        tx(289,158,"a² + b² = c²",23)
        tx(299,205,"y = mx + b",13)
        line(d,[(522,215),(648,215),(648,143),(522,215)],chalk,3)
        line(d,[(636,215),(636,203),(648,203)],chalk,2)
        tx(582,219,"b",12);tx(654,177,"a",12);tx(574,160,"c",12)
    elif course==1:
        for i in range(5): line(d,[(298,163+i*12),(651,163+i*12)],"#7e9a89",2)
        for i in range(9):
            x=318+i*38;y=193+int(math.sin(i)*17)
            d.ellipse((x-8,y-4,x+7,y+4),fill=chalk)
            line(d,[(x+6,y),(x+6,y-29),(x+15,y-24)],chalk,3)
    else:
        tx(292,157,"CHAPTER III",20)
        tx(292,193,"The curious traveller",14)
        line(d,[(516,174),(555,160),(589,175),(627,160),(649,169),(649,212),(589,223),(519,210),(516,174)],chalk,3)
        line(d,[(589,176),(589,220)],chalk)
    d.rectangle((244,253,703,260),fill="#a78b6e")
    d.rectangle((280,249,303,253),fill="#e1dec7")
    d.rectangle((617,244,639,253),fill="#887d68")
    # Teacher's clock and subject-specific furniture in the midground.
    d.ellipse((729,103,777,151),fill=deep);d.ellipse((734,108,772,146),fill="#dccfb0")
    line(d,[(754,114),(754,127),(767,130)],deep,3)
    for x in [210,722]:
        d.rectangle((x,315,x+65,371),fill=deep)
        d.rectangle((x+4,319,x+61,368),fill="#ab8d70")
        if course==2:
            for i in range(9):
                top=rng.randint(321,336);c=rng.choice(["#796564","#c1ad81","#607a72","#8b7888"])
                d.rectangle((x+6+i*6,top,x+10+i*6,353),fill=c)
        else:
            for i in [0,1]:
                d.rectangle((x+8,324+i*19,x+56,338+i*19),outline=deep,width=2)
                line(d,[(x+25,330+i*19),(x+38,330+i*19)],deep)
        d.rectangle((x-3,310,x+69,316),fill="#d2af84")
    for x in [84,846]:
        d.line([(x,344),(x,321)],fill=deep,width=4)
        for i in range(8):
            dx,dy=rng.randint(-23,19),rng.randint(-20,10)
            d.ellipse((x+dx-5,321+dy-5,x+dx+6,321+dy+5), fill=rng.choice(["#6b8974","#728b73","#4b7263"]))
        d.polygon([(x-12,340),(x+13,340),(x+9,359),(x-8,359)],fill="#af816b")
    # Subject equipment adds a second visual cue below the chalkboard.
    if course == 0:
        # Wooden drafting table and a wire-frame geometric solid.
        d.polygon([(355,332),(516,317),(537,332),(373,351)],fill="#58665c")
        d.polygon([(355,326),(516,312),(537,326),(373,344)],fill="#bb9d76")
        for a,b in [(376,394),(513,496)]:
            line(d,[(a,339),(b,385)],"#56645e",6)
        for offset in range(7):
            line(d,[(402+offset*11,326-offset),(405+offset*11,331-offset)],"#816d55",1)
        for ox,oy in [(0,0),(13,-7)]:
            line(d,[(435+ox,284+oy),(465+ox,284+oy),(465+ox,314+oy),(435+ox,314+oy),(435+ox,284+oy)],"#c8ae7e",3)
        for x,y in [(435,284),(465,284),(465,314),(435,314)]:
            line(d,[(x,y),(x+13,y-7)],"#72847b",3)
    elif course == 1:
        # Walnut upright piano and its keyboard, with a folded music score.
        d.rectangle((381,287,551,376),fill="#4b4446")
        d.rectangle((385,290,546,324),fill="#8d6856")
        d.rectangle((392,295,540,319),outline="#b18d6a",width=2)
        d.rectangle((373,326,554,341),fill="#715448")
        d.rectangle((381,326,546,337),fill="#e8dcc0")
        for k in range(22):
            x=382+k*7
            line(d,[(x,326),(x,336)],"#7a7567",1)
            if k%7 not in (2,6):d.rectangle((x+4,326,x+7,332),fill="#413f3e")
        for x in (385,539):
            d.rectangle((x,341,x+7,385),fill="#514944")
        for x in (382,541):
            d.rectangle((x,382,x+13,385),fill="#a89475")
        d.polygon([(432,320),(433,304),(449,302),(456,306),(459,321)],fill="#ded4b5")
        d.polygon([(456,306),(474,301),(479,316),(460,322)],fill="#eee0bf")
        for x in (436,462):
            for y in (309,313,317):line(d,[(x,y),(x+10,y-2)],"#b6ab8f",1)
        d.rectangle((430,358,489,366),fill="#73594d")
        for x in (435,479):d.rectangle((x,366,x+4,384),fill="#5d514b")
    else:
        # Low bookcases hold several dozen different leather and cloth volumes.
        d.rectangle((339,285,586,383),fill="#534a4e")
        for y in (292,337):
            d.rectangle((345,y,581,y+36),fill="#75695e")
            x=349
            while x<571:
                w=rng.randint(5,12);h=rng.randint(19,33)
                c=rng.choice(["#a57c70","#b9a17c","#718e89","#967f91","#536f71","#a18d6e"])
                d.rectangle((x,y+35-h,x+w,y+35),fill=c)
                line(d,[(x+1,y+38-h),(x+w-1,y+38-h)],"#c3b294",1)
                x+=w+2
        for y in (283,329,376):
            d.rectangle((335,y,591,y+5),fill="#a2846c")
    save_art(im,["math.png","music.png","literature.png"][course])

if __name__=="__main__":
    hall()
    for subject in range(3):
        classroom(subject)
