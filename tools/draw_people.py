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
        jackets=["#5b7d77","#b86d47","#6e5c7d","#c1d9b8","#ad557d","#9c4947"]
        lit=["#8eaa8b","#da9257","#a68ba3","#e4edcf","#da87a8","#cd7760"]
        s=["#c99174","#a66c52","#d7ac8e","#a9795b","#a76d56","#bb8568"][course]
        h=["#e7b79a","#ca8d65","#efd0aa","#d6a77b","#d79b7c","#e2af8a"][course]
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
        elif course==2:
            # Literature teacher wears hair in a bun and carries a red clothbound book.
            box(5,2,10,7,INK);box(6,2,10,5,"#916756")
            box(10,2,20,4,"#614c49");box(9,4,14,6,"#775951");box(9,6,12,11,"#70544d")
            box(16,7,22,7,"#61535b")
            box(10,14,13,20,"#c18a65");box(12,19,14,24,"#dbaf7c")
            box(sx-2,20,sx+4,27,"#753e43");box(sx-1,21,sx+3,26,"#b26155");box(sx,25,sx+3,25,"#dcc19a")
            d.line((sx+.5,22,sx+2.5,22),fill="#e3ae82",width=.5)
        elif course==3:
            # Lab coat, safety goggles and a bone from the anatomy model.
            poly([(9,4),(12,1),(18,1),(22,4),(20,6),(12,6),(10,9)],"#514d43")
            box(12,2,18,3,"#80705b")
            box(14,6,23,9,INK);box(15,7,17,8,"#a3d8ce");box(19,7,22,8,"#b7e5d6")
            poly([(12,10),(15,12),(21,11),(20,14),(15,14)],"#584b3f")
            box(8,28,21,30,jackets[course]);box(10,24,13,26,"#7f9b72")
            d.line((sx,22,sx+6,19),fill="#fff0cc",width=1.5)
            for dx,dy in [(0,2),(1,3),(5,-1),(6,0)]:
                d.ellipse((sx+dx-1,20+dy-1,sx+dx+1,20+dy+1),fill="#fff0cc")
        elif course==4:
            # Wavy hair, a silk scarf and a tiny tower souvenir.
            poly([(7,5),(11,1),(19,1),(23,4),(22,6),(14,6),(12,11),(14,15),(10,18),(6,16)],"#503744")
            poly([(8,5),(12,2),(19,2),(21,4),(13,5),(10,12),(11,15),(8,16)],"#82524f")
            box(20,12,21,13,"#a55565")
            poly([(11,15),(17,16),(21,14),(21,17),(17,19),(17,24),(14,22),(14,18)],"#f0a8ba")
            d.line((sx,23,sx+2,20,sx+3,15,sx+4,20,sx+6,23),fill="#f9d1af",width=1)
            d.line((sx+2,20,sx+4,20),fill="#f9d1af",width=.75)
        else:
            # Side-parted hair, a mustache, and an alphabet flash card.
            poly([(8,5),(12,1),(20,1),(23,3),(21,5),(14,4),(12,8),(9,9)],"#563f37")
            box(12,2,18,3,"#987259")
            box(13,10,14,12,"#664b3e");box(17,10,18,11,"#664b3e");box(19,10,22,11,"#513a35")
            box(16,16,19,18,"#e1ba86");box(9,24,12,26,"#d28c72")
            box(sx-1,18,sx+5,25,INK);box(sx,19,sx+4,24,"#ebc4a0")
            d.line((sx+.5,23,sx+2,20,sx+3.5,23),fill="#9c4947",width=.75)
            d.line((sx+1,22,sx+3,22),fill="#9c4947",width=.5)
    return im

if __name__ == "__main__":
    teachers = ("math", "music", "literature", "science", "french", "german")
    actors = [(False, 0, "student"), *((True, course, name+"_teacher") for course,name in enumerate(teachers))]
    for teacher,course,name in actors:
        sheet=Image.new("RGBA",(FRAME_WIDTH*3,FRAME_HEIGHT))
        for step in range(3): sheet.paste(person(teacher,course,step),(FRAME_WIDTH*step,0))
        save_art(sheet,name+".png")
    from facility_art import ROOMS, draw_actor
    for facility in ROOMS:
        draw_actor(facility)
    from pupil_art import draw_pupils
    draw_pupils()
