"""Role silhouettes for the pupils. Rows are junior/senior; columns are rest and two strides."""
from PIL import Image
from pixel_art import PixelDraw, SPRITE_SCALE, SPRITE_SIZE, save_art

ROLES = ("athlete", "scientist", "musician", "actor")
INK = "#263841"
CREAM = "#f4e3ba"


def pupil(role, senior, stride):
    width, height = (n * SPRITE_SCALE for n in SPRITE_SIZE)
    image = Image.new("RGBA", (width, height))
    d = PixelDraw(image, SPRITE_SCALE)
    def box(x,y,r,b,colour): d.rectangle((x,y,r,b),fill=colour)
    def line(points,colour,w=1): d.line(points,fill=colour,width=w)
    def shape(points,colour): d.polygon(points,fill=colour)
    def oval(x,y,r,b,colour,outline=None,w=1): d.ellipse((x,y,r,b),fill=colour,outline=outline,width=w)
    phase = (0, -2, 2)[stride]
    # Dark contour kept clear of the shared eye anchor for the cure animation.
    skin, light, hair, shine = {
        "athlete":("#a56748","#c68a5d","#493c3c","#775342"),
        "scientist":("#c39172","#e5b896","#59464a","#856151"),
        "musician":("#ad7759","#d59c71","#373c4a","#68616a"),
        "actor":("#bd846c","#e7ae89","#684346","#975e56"),
    }[role]
    jacket, trim, trousers = {
        "athlete":("#356f69","#79b399","#374f59"),
        "scientist":("#d3dfd1","#86afa8","#5a6674"),
        "musician":("#9b645a","#e3aa70","#574f66"),
        "actor":("#715b83","#b592bd","#4e495e"),
    }[role]

    for leg,shift in ((10,phase),(16,-phase)):
        shape([(leg,27),(leg+5,27),(leg+5+shift,36),(leg+shift,36)],INK)
        box(leg+1+shift,30,leg+3+shift,36,light if role=="athlete" else trousers)
        if role=="athlete": box(leg+shift,34,leg+4+shift,36,CREAM)
        box(leg+shift-1,36,leg+shift+5,38,INK)
        box(leg+shift+1,36,leg+shift+5,37,trim)
        box(leg+shift,38,leg+shift+6,39,INK)

    if role=="actor":
        shape([(9,17),(14,18),(14,27),(4,33),(6,25)],"#643d56")
        line([(8,20),(6,29)],"#a36979")
    shape([(10,17),(16,15),(21,17),(23,22),(22,28),(18,31),(8,29),(7,22)],INK)
    shape([(10,18),(15,17),(19,17),(21,20),(21,27),(17,29),(9,28)],jacket)
    box(10,20,11,26,trim)
    hand=21+phase/2
    box(18,19,hand,25,jacket)
    box(hand-1,23,hand+2,26,skin)
    box(14,14,18,17,skin)
    shape([(10,6),(15,3),(20,4),(22,7),(22,13),(19,16),(13,15),(9,12)],INK)
    box(12,7,21,13,skin);box(15,7,21,13,light)
    box(19,13,21,14,skin);box(21,11,23,12,light)
    shape([(9,7),(12,4),(16,3),(20,4),(22,6),(20,8),(14,7),(12,11),(9,11)],hair)
    if senior:
        shape([(8,7),(10,3),(15,1),(21,2),(24,4),(20,6),(14,5),(11,8)],hair)
        line([(12,3),(16,2),(20,3)],shine)
        box(9,8,11,13,hair)
        box(9,27,19,28,trim)
    else:
        oval(7,4,13,10,hair)
        line([(10,5),(13,4),(17,4)],shine)
        box(10,28,12,29,jacket)

    if role=="athlete":
        # Sleeveless jersey and a paneled ball under the leading arm.
        box(9,18,11,21,light);box(19,18,21,21,light)
        line([(12,17),(15,20),(18,17)],CREAM)
        box(14,22,17,23,CREAM);box(16,23,17,26,CREAM)
        if senior:
            box(9,24,11,25,"#e8b870");box(10,5,21,6,CREAM)
        else:
            oval(8,3,13,6,hair);oval(13,2,18,5,hair)
        oval(hand-1,19,hand+8,28,"#d28e4b",INK)
        line([(hand+1,20),(hand+6,27)],"#8e5e41")
        line([(hand,25),(hand+7,22)],"#8e5e41")
    elif role=="scientist":
        # Coats have broad lapels, a teal waistcoat, and age-specific hems.
        shape([(12,17),(15,18),(17,22),(15,26),(12,21)],"#f1ead7")
        line([(18,17),(16,22),(16,27)],"#739894")
        box(18,23,20,24,trim)
        box(9,28,20,30,jacket)
        if senior:
            box(9,30,13,32,jacket);box(16,30,20,32,jacket)
            oval(5,3,10,9,hair)
        box(10,8,21,10,INK)
        box(14,8,16,10,"#a3d8d1");box(19,8,21,10,"#c0e8d8")
        x=hand+4
        shape([(x-1,18),(x+1,18),(x+1,21),(x+4,26),(x+2,27),(x-3,27),(x-4,25),(x-1,21)],INK)
        shape([(x,20),(x+1,22),(x+3,25),(x+1,26),(x-2,26),(x-3,25)],"#9ac9bc")
        box(x-2,24,x+2,25,"#79bd83")
    elif role=="musician":
        line([(9,9),(9,5),(12,3),(18,3),(20,5)],"#d9b688",2)
        box(8,7,11,12,INK);box(8,8,10,10,"#c4a478")
        if senior:
            box(7,12,10,16,hair)
            line([(11,23),(17,25)],CREAM)
        line([(11,17),(21,27)],"#543f46",2)
        oval(14,23,21,30,"#a76f45",INK)
        oval(18,22,24,27,"#bc8b56",INK)
        line([(19,25),(28,18)],"#c8a373",2)
        line([(20,24),(27,19)],CREAM,.5)
        oval(17,25,19,27,"#644948")
        box(27,17,29,19,"#956641")
    else:
        # Stage cape, ruff, theater mask mounted on a little wooden handle.
        shape([(11,16),(14,17),(17,16),(20,16),(20,19),(17,20),(14,19),(12,20)],CREAM)
        box(14,22,16,23,"#d8b27f")
        if senior:
            shape([(9,5),(7,1),(5,0),(6,5),(11,8)],"#dfbc88")
            box(10,26,19,27,"#c69368")
        else:
            oval(6,7,11,13,hair)
        x=hand+4
        line([(x,22),(x-2,28)],"#bd996c",1)
        shape([(x-4,15),(x-1,16),(x+3,15),(x+3,20),(x,24),(x-3,22)],INK)
        shape([(x-3,16),(x-1,17),(x+2,16),(x+2,20),(x,22),(x-2,21)],CREAM)
        box(x-2,18,x-2,18,INK);box(x+1,18,x+1,18,INK)
        line([(x-1,20),(x,21),(x+1,20)],"#926e67",.5)
    box(20,10,21,10,INK)
    return image


def draw_pupils():
    width,height=(n*SPRITE_SCALE for n in SPRITE_SIZE)
    for role in ROLES:
        sheet=Image.new("RGBA",(width*3,height*2))
        for age in range(2):
            for frame in range(3):
                sheet.paste(pupil(role,age,frame),(width*frame,height*age))
        save_art(sheet,"pupil_"+role+".png")


if __name__=="__main__":
    draw_pupils()
