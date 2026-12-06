"""Redraw the original characters on a 128×160 grid per animation frame."""
from PIL import Image

from pixel_art import PixelDraw, SPRITE_SCALE as SCALE, SPRITE_SIZE, save_art

FRAME_WIDTH, FRAME_HEIGHT = (value * SCALE for value in SPRITE_SIZE)
INK="#273242"

def person(teacher,course,step):
    im=Image.new("RGBA",(FRAME_WIDTH,FRAME_HEIGHT))
    d=PixelDraw(im,SCALE)
    def box(x,y,r,b,c):
        d.rectangle((x,y,r,b),fill=c)
    def poly(pts,c):
        d.polygon(pts,fill=c)
    phase=[0,-2,2][step]
    if not teacher:
        # Chunky sneakers, corduroy trousers, bright varsity jacket and canvas backpack.
        box(10+phase,30,15+phase,36,"#303a4a")
        box(15-phase,29,20-phase,36,INK)
        box(12+phase,36,17+phase,38,"#b7b6a1")
        box(16-phase,36,23-phase,38,"#e2d5b8")
        box(12+phase,38,18+phase,39,INK);box(16-phase,38,24-phase,39,INK)
        poly([(10,17),(17,16),(22,18),(22,28),(20,32),(9,31),(8,25)],INK)
        box(10,19,20,29,"#c36143");box(12,18,18,27,"#fa9762")
        box(15,18,19,21,"#eedba9");box(16,21,17,28,"#ab7753")
        box(9,27,19,29,"#a34c3a");box(10,30,18,31,"#ecad74")
        box(9,19,10,27,"#517670");box(6,19,9,29,INK)
        box(5,20,9,27,"#41615f");box(5,23,8,27,"#678f77")
        box(6,25,7,25,"#c2af79")
        sx=20+phase
        box(sx-1,21,sx+2,27,"#af533d");box(sx,21,sx+1,25,"#ed8651")
        box(sx,27,sx+2,29,"#d4a47f")
        box(13,14,18,18,"#96684e")
        poly([(9,7),(13,4),(20,5),(23,8),(22,14),(20,16),(13,16),(10,13)],INK)
        box(12,8,21,13,"#d39b6d");box(16,8,21,14,"#e4b27c")
        box(20,10,21,11,INK);box(21,12,23,12,"#d49c69");box(17,14,20,15,"#be855e")
        box(8,6,12,12,"#5a3f3c");box(10,4,21,7,"#614438");box(9,6,19,8,"#765040")
        box(11,7,14,10,"#664839")
        box(9,3,13,5,INK);box(13,2,18,4,INK);box(17,3,21,5,INK)
        box(10,5,17,6,"#956142")
        d.line((6,23.5,8,23.5),fill="#8fb393",width=.5)
        d.line((12.5,19,12.5,25),fill="#ffad72",width=.5)
        d.line((19-phase,36.5,22-phase,36.5),fill="#faf0ce",width=.5)
    else:
        jackets=["#5b7d77","#b86d47","#6e5c7d"]
        lit=["#8eaa8b","#da9257","#a68ba3"]
        s=["#c99174","#a66c52","#d7ac8e"][course];h=["#e7b79a","#ca8d65","#efd0aa"][course]
        box(8+phase,26,14+phase,36,INK);box(15-phase,26,21-phase,36,INK)
        box(9+phase,29,12+phase,36,"#46515b");box(16-phase,30,18-phase,36,"#47505b")
        box(8+phase,37,15+phase,39,INK);box(15-phase,36,24-phase,39,INK)
        box(10+phase,37,15+phase,37,"#75817f");box(18-phase,36,22-phase,36,"#78817b")
        poly([(10,14),(19,13),(23,16),(24,22),(22,25),(22,30),(6,30),(7,18)],INK)
        poly([(10,15),(19,15),(21,19),(21,28),(8,28),(9,19)],jackets[course])
        poly([(12,15),(20,15),(18,24)],"#e5d6b3")
        poly([(11,15),(16,19),(15,21),(18,25),(11,19)],lit[course])
        box(17,17,18,21,"#894c42");box(18,21,19,24,"#a6604b")
        box(9,26,12,27,lit[course]);box(19,25,19,26,"#e3bf85")
        box(12,12,18,15,s)
        poly([(9,4),(14,2),(21,3),(23,6),(23,11),(20,14),(12,13),(10,10)],INK)
        box(11,5,21,11,s);box(15,5,22,11,h);box(17,11,20,13,s)
        box(21,9,23,10,h);box(13,8,13,10,h);box(20,7,21,8,INK)
        sx=22+phase
        box(sx-2,18,sx+1,25,jackets[course]);box(sx,23,sx+2,25,h)
        if course==0:
            # Professor with white hair, round glasses and a measuring ruler.
            box(10,2,20,4,"#9caaa2");box(12,1,18,2,"#d4d2bc");box(8,4,12,9,"#d8d1b9")
            box(13,6,17,7,INK);box(18,6,22,7,INK);box(15,7,16,8,"#b2d3c8");box(20,7,21,8,"#c1d6c6")
            box(sx,16,sx+5,18,"#d1af73");box(sx+1,16,sx+1,17,INK)
            for mark in (2,3,4):
                d.line((sx+mark,16,sx+mark,16.75),fill="#886b55",width=.25)
        elif course==1:
            # Bandleader with a swept pompadour, bow tie, tails and a baton.
            poly([(8,3),(12,1),(21,0),(24,2),(21,4),(13,5),(11,10),(8,8)],"#433f4b")
            box(14,1,19,2,"#81756e")
            poly([(7,25),(11,28),(7,33)],jackets[course])
            box(15,16,16,17,"#753e39");box(18,16,19,17,"#753e39")
            d.line((sx+1,24,29,15),fill="#f3e8c1",width=1)
            d.line((14,1.5,18,1.5),fill="#9b8a79",width=.5)
        else:
            # Literature teacher wears hair in a bun and carries a red clothbound book.
            box(5,2,10,7,INK);box(6,2,10,5,"#916756")
            box(10,2,20,4,"#614c49");box(9,4,14,6,"#775951");box(9,6,12,11,"#70544d")
            box(16,7,22,7,"#61535b")
            box(10,14,13,20,"#c18a65");box(12,19,14,24,"#dbaf7c")
            box(sx-2,20,sx+4,27,"#753e43");box(sx-1,21,sx+3,26,"#b26155");box(sx,25,sx+3,25,"#dcc19a")
            d.line((sx+.5,22,sx+2.5,22),fill="#e3ae82",width=.5)
    return im

if __name__ == "__main__":
    for teacher,course,name in [(False,0,"student"),(True,0,"math_teacher"),(True,1,"music_teacher"),(True,2,"literature_teacher")]:
        sheet=Image.new("RGBA",(FRAME_WIDTH*3,FRAME_HEIGHT))
        for step in range(3): sheet.paste(person(teacher,course,step),(FRAME_WIDTH*step,0))
        save_art(sheet,name+".png")
