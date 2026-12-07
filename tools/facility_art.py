"""The non-classroom wings of After Class. Coordinates use the 960×540 game view."""
import math
import random

from PIL import Image
from pixel_art import BACKGROUND_SCALE, BACKGROUND_SIZE, SPRITE_SCALE, SPRITE_SIZE, PixelDraw, save_art

ROOMS = ("auditorium", "team_sports", "athletics", "secretary", "infirmary",
         "canteen", "headmaster", "janitor", "alien")

CREAM = "#eadab7"
INK = "#26383e"
OAK = "#856a52"


def draw_room(key):
    from draw_art import font, mix
    rng = random.Random(ROOMS.index(key) + 398)
    palettes = {
        "auditorium": ("#b58d71", "#776462", "#493f49"),
        "team_sports": ("#a9b79f", "#668a7b", "#435f60"),
        "athletics": ("#91b0ad", "#658486", "#405b62"),
        "secretary": ("#cab69c", "#898f79", "#58675c"),
        "infirmary": ("#d5d4bd", "#a0b7ad", "#6f8e8d"),
        "canteen": ("#e0c49d", "#a37059", "#685552"),
        "headmaster": ("#9fa68e", "#6c7669", "#424e4b"),
        "janitor": ("#788788", "#546467", "#38494d"),
        "alien": ("#4e4e67", "#343849", "#272f42"),
    }
    wall, mid, deep = palettes[key]
    im = Image.new("RGB", tuple(a * BACKGROUND_SCALE for a in BACKGROUND_SIZE), wall)
    d = PixelDraw(im, BACKGROUND_SCALE)

    def rect(x,y,r,b,fill,outline=None,w=1):
        d.rectangle((x,y,r,b),fill=fill,outline=outline,width=w)
    def line(points,color,w=2):
        d.line(points,fill=color,width=w)
    def poly(pts,color):
        d.polygon(pts,fill=color)
    def oval(x,y,r,b,fill,outline=None,w=1):
        d.ellipse((x,y,r,b),fill=fill,outline=outline,width=w)
    def txt(x,y,text,size,color):
        d.text((x,y),text,font=font(size),fill=color)
    def cabinet(x,y,w,h,panels,base):
        rect(x,y,x+w,y+h,deep)
        for i in range(panels):
            a=x+4+i*(w-8)/panels
            b=x+2+(i+1)*(w-8)/panels
            rect(a,y+4,b,y+h-5,base)
            rect(a+3,y+8,b-3,y+h-8,None,mid)
            rect(b-8,y+h*.51,b-4,y+h*.51+2,CREAM)
    def window(x,y,w,h):
        rect(x-5,y-6,x+w+5,y+h+5,deep)
        for sy in range(h):
            line([(x,y+sy),(x+w,y+sy)],mix("83adae","edcf9f",sy/h),1)
        for sx in range(x+2,x+w,19):
            top=y+h-rng.randrange(12,38)
            rect(sx,top,min(sx+15,x+w),y+h,"#95a79c")
        for a in [1,2]:
            rect(x+a*w/3-2,y,x+a*w/3+2,y+h,"#d1c7ad")
        rect(x,y+h*.42,x+w,y+h*.42+5,"#dbd0b2")
        rect(x-9,y+h+2,x+w+9,y+h+9,CREAM)
    def lamp(x,y):
        line([(x,4),(x,y-3)],deep,3)
        poly([(x-26,y+11),(x-12,y-4),(x+12,y-4),(x+26,y+11)],deep)
        rect(x-21,y+12,x+21,y+15,"#ecd5a0")
    def notice(x,y,w,h,heading):
        rect(x,y,x+w,y+h,OAK)
        rect(x+4,y+4,x+w-4,y+h-4,"#bf9e79")
        txt(x+9,y+8,heading,10,deep)
        for i in range(3):
            a=x+9+i*(w-18)/3
            rect(a,y+29,a+17,y+h-10,CREAM)
            line([(a+4,y+38),(a+13,y+38)],"#b4aa91")
    def crest(x,y,scale):
        def pts(co):
            return [(x+dx*scale,y+dy*scale) for dx,dy in co]
        poly(pts([(-12,-10),(12,-10),(11,4),(0,14),(-11,4)]),"#d0b27a")
        poly(pts([(-9,-7),(9,-7),(8,3),(0,10),(-8,3)]),deep)
        line(pts([(-5,1),(-1,5),(6,-4)]),"#d8c59d",max(1,2*scale))

    # Architecture: the foreground tile band is shared with the playable floor.
    for y in range(396):
        line([(0,y),(960,y)],mix(wall,mid,.13*abs(y-162)/234),1)
    rect(0,0,960,45,deep)
    rect(0,42,960,48,mid)
    rect(0,49,960,53,CREAM if key not in ("janitor","alien") else mid)
    rect(0,298,960,391,mid)
    rect(0,296,960,301,deep)
    rect(0,385,960,392,deep)
    rect(0,393,960,540,mix(deep,INK,.28))
    for yy in range(400,540,20):
        line([(0,yy),(960,yy)],deep,1)
    if key == "auditorium":
        rect(94,71,866,351,"#70434a")
        rect(137,90,823,335,"#473f4a")
        for x in range(157,821,20):
            poly([(x,92),(x+15,92),(x+9,332),(x-3,332)],"#54414b")
        for x,sg in [(89,1),(871,-1)]:
            poly([(x,72),(x+190*sg,72),(x+94*sg,190),(x+63*sg,210),
                  (x+96*sg,331),(x+6*sg,331)],"#975455")
            for z in [19,39,62]:
                line([(x+z*sg,73),(x+(z+4)*sg,171),(x+55*sg,204),
                      (x+z*sg,327)],"#b06a60",5)
            line([(x+32*sg,203),(x+72*sg,213)],"#d2a35f",5)
        for x in range(125,848,85):
            oval(x-18,62,x+74,101,"#935357")
        rect(77,59,883,74,"#ba956d")
        for x in (350,481,612):
            lamp(x,97)
        poly([(420,249),(491,238),(493,248),(420,262)],"#bd9773")
        rect(436,256,480,328,"#816554")
        crest(458,282,1)
        line([(478,246),(479,231),(486,227)],"#928579",3)
        for x in (57,903):
            rect(x-22,235,x+21,334,deep)
            for y in (254,301):
                oval(x-13,y-13,x+13,y+13,None,"#98836f",3)
        rect(47,330,913,344,"#977454")
        rect(29,345,931,354,"#bb976d")
        for x in range(42,938,49):
            rect(x,370,x+32,388,"#75545a")
            oval(x,358,x+32,377,"#916267")
    elif key in ("team_sports","athletics"):
        for x in (60,245,665,852):
            window(x-36,83,74,63)
        for x in range(0,961,96):
            rect(x,157,x+4,292,mix(wall,mid,.52))
        rect(0,215,960,229,deep)
        rect(0,219,960,224,"#cf995f" if key=="team_sports" else "#cab26b")
        if key == "team_sports":
            rect(355,78,604,199,deep)
            rect(362,85,597,192,"#354b4a")
            txt(376,96,"HOME     AWAY",21,"#a6b397")
            txt(384,130,"08 : 04",32,"#e1c281")
            for x in (138,822):
                rect(x-48,169,x+48,221,"#ddd1b8",mid,3)
                rect(x-18,187,x+18,207,None,"#b77559",3)
                line([(x-21,211),(x-11,239),(x+11,239),(x+21,211)],CREAM,2)
                for k in (-11,0,11):
                    line([(x+k,211),(x+k*.6,238)],CREAM)
                line([(x-24,210),(x+24,210)],"#c88255",4)
            for row in range(3):
                x=265-row*18;y=312+row*20
                rect(x,y,960-x,y+7,"#a98561")
                rect(x+4,y+8,956-x,y+17,"#786851")
            for i in range(4):
                x=67+i*14
                oval(x,352,x+20,372,"#bc8b60",deep)
                line([(x+2,364),(x+18,360)],deep,1)
        else:
            rect(363,79,597,190,deep)
            rect(370,86,590,183,"#526e6b")
            txt(389,96,"RELAY RECORD",18,CREAM)
            txt(398,128,"00:48.2",27,"#ddc47e")
            for i in range(5):
                x=163+i*131
                line([(x,378),(x+10,331),(x+72,331),(x+77,378)],deep,5)
                for dx in range(0,60,15):
                    rect(x+11+dx,326,x+24+dx,334,CREAM if dx%30==0 else "#bc8067")
            for x in (42,797):
                for i in range(4):
                    rect(x,269+i*15,x+95,280+i*15,"#74968d")
                    rect(x,279+i*15,x+95,282+i*15,deep)
    elif key == "secretary":
        rect(170,93,790,313,OAK)
        rect(178,100,782,304,"#738b80")
        for i in range(2):
            x=191+i*292
            rect(x,113,x+282,281,"#a4b7aa")
            cabinet(x+10,196,94,83,3,"#8d9b8c")
            rect(x+122,185,x+231,250,"#596e6c")
            rect(x+129,192,x+224,243,"#95ada3")
            rect(x+168,251,x+178,265,deep)
            rect(x+145,265,x+204,271,deep)
            poly([(x+4,119),(x+52,119),(x+4,167)],"#b7c8b7")
        rect(158,281,803,297,"#bd9b74")
        txt(374,68,"SCHOOL OFFICE",16,deep)
        notice(35,170,102,92,"MESSAGES")
        for x in (834,889):
            cabinet(x,225,48,153,1,"#a6ad99")
    elif key == "infirmary":
        window(58,94,159,118)
        for x in (490,658):
            rect(x,107,x+146,292,"#94b1a6")
            for i in range(6):
                rect(x+i*24+3,111,x+i*24+7,287,"#abc3b3")
            line([(x-6,99),(x+151,99)],deep,3)
            for edge in (x+3,x+141):
                line([(edge,285),(edge,378)],deep,3)
        rect(264,117,371,235,CREAM,mid,4)
        rect(304,142,331,208,"#62948a")
        rect(284,162,352,188,"#62948a")
        for x in (240,543):
            for leg in (x+3,x+175):
                line([(leg,345),(leg,381)],deep,4)
                oval(leg-3,378,leg+4,385,deep)
            rect(x,329,x+185,348,CREAM,mid,3)
            rect(x+34,325,x+183,341,"#a4baac")
            oval(x+3,314,x+49,330,"#e5e3c9")
            line([(x-3,306),(x-3,354)],deep,4)
        lamp(450,88)
    elif key == "canteen":
        rect(77,92,881,310,OAK)
        rect(85,101,873,294,"#87998d")
        for x in range(90,865,32):
            for y in range(107,283,31):
                rect(x,y,x+29,y+28,"#a9b7a4")
        for x in (150,302,553,724): lamp(x,142)
        for x in (127,297,563,731):
            rect(x,274,x+89,292,"#788984")
            oval(x,263,x+90,282,"#bcbfb0")
            for i in range(11):
                xx=x+7+rng.randint(0,62);yy=263+rng.randint(0,8)
                oval(xx,yy,xx+9,yy+6,rng.choice(["#cc9566","#bea765","#89a174"]))
        rect(54,292,903,303,"#d5be91")
        cabinet(65,305,829,76,8,"#a88a6e")
        rect(378,94,551,203,deep)
        txt(406,110,"TODAY",21,CREAM)
        for i,w in enumerate((101,81,92)):
            line([(411,148+i*12),(411+w,148+i*12)],"#bdcbb4",2)
    elif key == "headmaster":
        for x in (133,644):
            rect(x,89,x+174,323,"#6e594b")
            for y in range(98,307,47):
                rect(x+7,y,x+166,y+40,"#64594c")
                z=x+10
                while z<x+155:
                    w=rng.randint(5,11); h=rng.randint(19,34)
                    rect(z,y+37-h,z+w,y+37,rng.choice(["#84736b","#7c8b7b","#b19b7c","#6b737a"]))
                    z+=w+2
                rect(x+4,y+40,x+171,y+45,"#ac8c68")
        poly([(400,73),(560,73),(560,225),(479,265),(400,225)],"#546960")
        line([(408,77),(408,219),(479,254),(552,219),(552,77)],"#c2a371",3)
        crest(480,165,3)
        cabinet(353,325,262,56,4,"#8b7763")
        rect(336,316,632,327,"#ba9873")
        oval(374,275,408,307,"#a1af89",deep,2)
        line([(388,307),(388,315)],deep,3)
        rect(538,305,591,312,CREAM)
    elif key == "janitor":
        for y in range(69,300,17):
            line([(0,y),(960,y)],mid,1)
            for x in range((y%2)*35,960,70):line([(x,y),(x,y+17)],mid,1)
        for ix,col in enumerate(("#89948b","#ac8c72","#829999")):
            y=92+ix*19
            line([(0,y),(310+ix*18,y),(310+ix*18,282),(452,282)],deep,9)
            line([(0,y-1),(309+ix*18,y-1),(309+ix*18,280),(452,280)],col,5)
        for x in (427,594):
            rect(x,181,x+117,341,"#667e7d",deep,4)
            oval(x,148,x+117,211,"#849a92",deep,4)
            rect(x+4,184,x+112,305,"#7f938a")
            oval(x+38,220,x+73,255,CREAM,deep,3)
            line([(x+55,237),(x+64,226)],deep,2)
            line([(x+12,345),(x+7,379)],deep,5)
            line([(x+102,345),(x+108,379)],deep,5)
        for x in (70,108,151,758,790):
            line([(x,371),(x+18,251)],"#bca281",3)
            poly([(x-10,359),(x+6,359),(x+10,378),(x-16,378)],"#9a9b83")
        lamp(239,126);lamp(810,112)
    else:
        rect(0,51,960,381,"#313547")
        for x in range(0,961,104):
            line([(x,51),(x,378)],"#433f4b",3)
        for y in range(81,379,31):
            line([(0,y),(960,y)],"#494351",2)
        for x in (25,272,660,905):
            line([(x-94,42),(x+88,220)],"#705951",15)
            line([(x,42),(x,377)],"#67574f",13)
        # Broken skylight with an active aperture; the creature shares its sea-glass palette.
        aperture=[(390,191),(414,106),(453,83),(505,82),(550,110),(574,178),(551,239),(511,272),(455,268),(406,242)]
        poly(aperture,"#667e82")
        inner=[(480+(x-480)*.88,177+(y-177)*.9) for x,y in aperture]
        poly(inner,"#263d55")
        for i in range(64):
            ang=rng.random()*math.tau;rr=math.sqrt(rng.random())
            x=482+72*rr*math.cos(ang);y=175+76*rr*math.sin(ang)
            rect(x,y,x+1,y+1,rng.choice(["#97b6b5","#c3c4ad","#7a92a4"]))
        for radius in (27,39,52):
            oval(483-radius,171-radius/2,483+radius,171+radius/2,None,"#658c95",2)
        oval(469,155,497,184,"#80b7ac")
        oval(477,162,491,177,"#d6e0ad")
        for x,top in [(92,305),(152,327),(689,308),(752,281)]:
            rect(x,top,x+63,375,"#76665b",deep,3)
            line([(x+3,top+3),(x+59,371)],"#9a8269",4)
            line([(x+59,top+3),(x+4,371)],"#8d7964",3)
        for x in (47,861):
            oval(x,274,x+47,312,"#6c8c8a",deep,3)
            line([(x+23,310),(x+23,369)],"#819284",4)
    save_art(im,key+".png")


def draw_actor(key):
    """Three frames in the same strip convention as the existing teacher art."""
    width,height=(n*SPRITE_SCALE for n in SPRITE_SIZE)
    sheet=Image.new("RGBA",(width*3,height))
    # Uniform, highlight, skin, hair, trouser, prop accent.
    palettes={
        "auditorium":("#814b58","#bb7780","#ca936c","#473d48","#3d4854","#ddae72"),
        "team_sports":("#387d77","#74ac91","#aa765b","#443638","#455266","#e8a159"),
        "athletics":("#ab623e","#dd945a","#d7a778","#59433e","#5c5a73","#e4c487"),
        "secretary":("#85678a","#b393aa","#b67a61","#694741","#61576a","#dbbc8a"),
        "infirmary":("#91b4a7","#d1e4ce","#b7836a","#514f51","#5b7472","#c27768"),
        "canteen":("#b5b4a2","#ebe1c6","#986b51","#4c4143","#5c6466","#ae705b"),
        "headmaster":("#48566a","#71808b","#ce9779","#98948c","#454755","#d7b577"),
        "janitor":("#637c72","#90a18a","#b77f63","#6a5347","#505c62","#e5b155"),
    }
    for frame,phase in enumerate((0,-2,2)):
        im=Image.new("RGBA",(width,height))
        d=PixelDraw(im,SPRITE_SCALE)
        def rect(x,y,r,b,fill):
            d.rectangle((x,y,r,b),fill=fill)
        def poly(points,fill):
            d.polygon(points,fill=fill)
        def line(points,fill,w=1):
            d.line(points,fill=fill,width=w)
        def oval(x,y,r,b,fill,outline=None,w=1):
            d.ellipse((x,y,r,b),fill=fill,outline=outline,width=w)
        if key=="alien":
            # Broad luminous crown, dark compound eyes and three bent landing tendrils.
            for x,dx in [(8,-5),(15,0),(22,5)]:
                bend=phase if dx else -phase
                pts=[(x,24),(x+dx+2,29),(x+dx+bend,35),(x+dx+bend-2,38)]
                line(pts,"#314b60",4); line(pts,"#75a69a",2)
                rect(x+dx+bend-3,37,x+dx+bend,38,"#b8c892")
            poly([(7,20),(11,17),(19,17),(25,20),(24,24),(18,28),(12,28),(6,24)],INK)
            poly([(8,20),(13,18),(20,18),(23,21),(20,24),(14,26),(8,23)],"#69968a")
            for x in (11,15,19):rect(x,20,x+1,22,"#c4d69f")
            poly([(2,7),(6,3),(10,1),(24,1),(29,4),(30,9),(28,14),(20,18),(14,18),(7,16),(4,12)],INK)
            poly([(4,7),(9,3),(23,2),(27,5),(29,8),(26,13),(20,16),(13,16),(7,13)],"#86b39f")
            poly([(7,5),(12,3),(22,3),(25,5),(16,6)],"#bad4a5")
            poly([(7,8),(14,10),(15,13),(10,13),(7,11)],"#324557")
            poly([(18,10),(28,7),(26,12),(21,14),(18,13)],"#324557")
            rect(22,10,24,11,"#efcc86");rect(11,10,12,10,"#efcc86")
            line([(13,17),(17,18),(20,17)],"#526e72")
        else:
            uniform,bright,skin,hair,pants,prop=palettes[key]
            # Hands and clothing are drawn separately so equipment stays identifiable in motion.
            for x,delta in ((10,phase),(16,-phase)):
                poly([(x,26),(x+5,26),(x+5+delta,36),(x+delta,36)],pants)
                rect(x+delta-1,36,x+delta+6,38,INK)
                rect(x+delta+2,36,x+delta+6,36,bright)
            poly([(10,15),(18,14),(22,16),(24,22),(22,28),(8,29),(6,24),(8,18)],INK)
            poly([(9,17),(13,15),(19,16),(21,18),(21,27),(8,27)],uniform)
            rect(9,18,11,24,bright)
            rect(12,12,17,15,skin)
            poly([(9,5),(14,2),(20,3),(23,6),(22,11),(20,14),(13,14),(9,11)],INK)
            rect(12,5,21,11,skin);rect(14,11,20,13,skin);rect(21,9,23,10,skin)
            rect(19,7,21,8,INK)
            poly([(8,7),(9,4),(13,2),(19,2),(22,4),(20,6),(13,5),(11,10),(9,10)],hair)
            hand=22+phase/2
            rect(19,18,hand,24,uniform)
            rect(hand-1,23,hand+2,25,skin)
            if key=="auditorium":
                poly([(6,6),(10,1),(20,1),(22,5),(17,5),(13,4),(10,9),(12,14),(8,16),(5,13)],hair)
                poly([(12,15),(16,17),(19,15),(17,21)],"#e5d7b7")
                rect(13,17,16,18,prop)
                line([(hand+1,23),(26,13)],INK,2)
                oval(25,11,28,15,"#a4a8a2",INK)
            elif key in ("team_sports","athletics"):
                rect(9,4,21,5,bright)
                for x in (10,12):line([(x,16),(x-2,23)],CREAM,1)
                if key=="team_sports":
                    rect(15,18,18,21,CREAM)
                    oval(18,20,28,30,prop,INK)
                    line([(19,24),(27,26)],"#88644b")
                    line([(22,21),(24,29)],"#88644b")
                else:
                    line([(hand-1,25),(27,17)],CREAM,3)
                    line([(hand-1,25),(27,17)],"#c87d5c",1)
                    rect(8,28,21,30,"#3e5b61")
            elif key=="secretary":
                oval(5,2,12,9,hair)
                rect(14,7,22,7,INK)
                rect(15,8,17,9,"#d1c6ac")
                rect(19,8,21,9,"#d1c6ac")
                poly([(12,15),(18,16),(19,20),(16,19)],prop)
                rect(hand-3,18,hand+4,28,"#775c56")
                rect(hand-2,19,hand+3,26,CREAM)
                rect(hand,18,hand+2,19,"#a2a19a")
            elif key=="infirmary":
                rect(10,2,20,5,CREAM);rect(14,2,15,4,prop);rect(13,3,16,3,prop)
                poly([(11,15),(17,18),(20,15),(18,20),(15,20)],CREAM)
                line([(12,17),(13,23),(16,23),(18,18)],"#596d70")
                oval(17,21,19,23,prop)
                rect(hand-1,21,hand+4,27,bright)
                rect(hand+1,23,hand+2,25,prop)
            elif key=="canteen":
                oval(7,0,14,5,CREAM);oval(13,0,20,4,CREAM);oval(17,0,23,5,CREAM)
                rect(10,3,21,6,bright)
                poly([(11,15),(14,17),(19,16),(20,28),(9,28)],CREAM)
                rect(12,21,17,24,"#b9a98c")
                line([(hand,24),(27,14)],INK,2)
                oval(25,11,29,16,"#bac0ae",INK)
            elif key=="headmaster":
                rect(8,5,11,11,hair)
                poly([(12,15),(18,15),(17,23)],CREAM)
                poly([(15,16),(17,16),(18,21),(17,23)],prop)
                rect(19,7,22,8,"#a6bab2")
                line([(20,15),(20,18)],prop)
                rect(hand-3,22,hand+4,28,"#744c4b")
                rect(hand-1,27,hand+4,28,CREAM)
            elif key=="janitor":
                rect(9,2,19,4,prop);rect(8,4,23,5,"#ac8455")
                poly([(10,15),(12,15),(13,20),(18,20),(18,16),(20,16),(21,28),(9,28)],"#4e6766")
                rect(12,22,17,24,bright)
                line([(24,36),(27,11)],"#bf986b",2)
                poly([(22,32),(25,33),(28,39),(19,39)],"#bbab79")
        sheet.paste(im,(frame*width,0))
    save_art(sheet,key+"_teacher.png")


if __name__=="__main__":
    for key in ROOMS:
        draw_room(key)
        draw_actor(key)
