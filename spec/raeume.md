# Räume

## R-01 Schulflur

Der Flur ist ein festes isometrisches Bild mit sechs beschrifteten Türen (101 bis 106). Die Spielfigur beginnt bei `(200, 284)`. Die begehbare Fläche liegt zwischen `x = 130` und `x = 825`. Ihre hintere Kante ist `y = 225 + (x − 275) × 0,247`, die vordere liegt 135 px weiter unten.

- Bestätigen öffnet die nächstgelegene Tür, wenn sie weniger als 88 px entfernt ist.
- Klick oder Tipp auf die Tür startet einen automatischen Lauf. Die Trefferzone hat einen Radius von 53 px um einen Punkt 32 px oberhalb der Türkoordinate. Bei höchstens 15 px Abstand zur Tür wird der Raum betreten. Eine manuelle Richtungsbewegung bricht den automatischen Lauf ab.
- Nach der Rückkehr steht die Figur 36 px unterhalb der Türkoordinate. Ein verdienter Stempel wird als Häkchen an der passenden Tür gezeigt.

Die begehbare Fläche und Türwahl stehen in [hall.gd](../game/hall/hall.gd). [hall.png](../game/art/hall.png) enthält die sichtbaren Türen und Schilder.

## R-02 Raumkatalog

Die Liste entspricht der Reihenfolge in [main.tscn](../game/main.tscn). Die Türwerte sind Flurkoordinaten der 960 × 540 großen logischen Ansicht. `stamp_key` ist die gespeicherte Kennung, nicht der sichtbare Fachname.

| Nr. | Fach im Spiel | Lehrkraft | Tür (x, y) | stamp_key | Akzent | Raumdatei |
| --- | --- | --- | --- | --- | --- | --- |
| 101 | Math | Professor Delta | (200, 211) | `Math` | Mintgrün | [math.tres](../game/data/math.tres) |
| 102 | Music | Maestra Reed | (320, 241) | `Music` | Apricot | [music.tres](../game/data/music.tres) |
| 103 | Literature | Ms. Quill | (440, 271) | `Literature` | Flieder | [literature.tres](../game/data/literature.tres) |
| 104 | NaWi | Herr Fossil | (560, 300) | `Science` | Hellgrün | [science.tres](../game/data/science.tres) |
| 105 | Französisch | Madame Rose | (680, 330) | `French` | Rosa | [french.tres](../game/data/french.tres) |
| 106 | Deutsch | Herr Feder | (800, 360) | `German` | Korallenrot | [german.tres](../game/data/german.tres) |

## R-03 Plattformwege

Alle sechs Räume verwenden die aktuelle Standardbreite von 2060 px, den Spielerstart `(82, 413)` und die Lehrkraft-Fußposition `(1810, 416)`. Von links nach rechts führen fünf Plattformen über vier Lücken. Die dritte Plattform trägt den mittleren Checkpoint, die fünfte ist die Arena. In den Ressourcen sind das die Indizes 2 und 4. Die jeweilige Checkpoint-Position liegt relativ zur linken oberen Ecke der Plattform bei `(+35, −2)` bzw. in der Arena bei `(+42, −3)`.

Die Tupel geben `(x, y, Breite, Höhe)` in Weltpixeln an. Dieselben Rechtecke bestimmen sowohl die sichtbaren Plattformen als auch ihre Kollision.

| Raum | Start | Plattform 2 | Checkpoint | Plattform 4 | Arena |
| --- | --- | --- | --- | --- | --- |
| Math | (0, 416, 350, 140) | (425, 394, 215, 164) | (708, 359, 165, 200) | (945, 402, 245, 156) | (1260, 416, 800, 144) |
| Music | (0, 416, 315, 144) | (389, 385, 190, 175) | (642, 352, 182, 208) | (895, 390, 242, 170) | (1214, 416, 846, 144) |
| Literature | (0, 416, 330, 144) | (399, 397, 170, 163) | (640, 350, 192, 210) | (902, 382, 222, 178) | (1200, 416, 860, 144) |
| NaWi | (0, 416, 322, 144) | (396, 375, 194, 185) | (655, 395, 178, 165) | (905, 354, 224, 206) | (1206, 416, 854, 144) |
| Französisch | (0, 416, 340, 144) | (401, 405, 184, 155) | (659, 367, 205, 193) | (941, 386, 202, 174) | (1214, 416, 846, 144) |
| Deutsch | (0, 416, 325, 144) | (402, 393, 173, 167) | (649, 356, 216, 204) | (935, 402, 207, 158) | (1220, 416, 840, 144) |

## R-04 Prüfungen pro Fach

Die Reihenfolge der Angriffsankündigungen entspricht [M-04](mechanik.md#m-04-kampf). Das Fach bestimmt Aussehen, Namen und Flugwerte, aber nicht die drei grundlegenden Muster.

| Fach | Salve | Fallangriff | Bodenangriff | Intervall |
| --- | --- | --- | --- | --- |
| Math | Equation volley | Falling fractions | Sine wave | 2,55 s |
| Music | Staccato notes | Chord cascade | Bass wave | 2,30 s |
| Literature | Flying books | Falling footnotes | Rolling scroll | 2,55 s |
| NaWi | Knochenwurf | Knochenregen | Hüpfende Knochen | 2,45 s |
| Französisch | Eiffelturmwurf | Türmchenregen | Flitzende Türmchen | 2,35 s |
| Deutsch | Buchstabenwurf | Umlautregen | Rollende Buchstaben | 2,30 s |

In der Darstellung verwendet Math Rechenzeichen, Music Noten und Bassimpulse, Literature Bücher, Seiten und Rollen, NaWi Knochen und Französisch Eiffeltürmchen. In Deutsch erscheinen `A`, `Ö` und `Z` für die drei Muster. Die Flugwerte stehen in den Raumdateien und ihre Standardwerte in [classroom_data.gd](../game/data/classroom_data.gd).

## R-05 Raumgrafik und Musik

Jedes Fach hat einen eigenen Hintergrund, ein eigenes Lehrkraft-Spritesheet und eigene Musik. Der Basisname entspricht dem der Raumdatei. Beispielsweise verweist `science.tres` auf `game/art/science.png`, `game/art/science_teacher.png` und `game/audio/science.ogg`. Die Spielfigur verwendet in allen Räumen dasselbe Spritesheet. Der Flur hat einen eigenen Musiktitel.

Die Generatoren decken alle sechs Fächer ab. [draw_art.py](../tools/draw_art.py) erzeugt das Flurbild mit den sechs Türen und die Klassenzimmer-Hintergründe. [draw_people.py](../tools/draw_people.py) erzeugt die Figuren, [make_audio.py](../tools/make_audio.py) die Musik und Effekte. Die Projektildarstellung entsteht im Spielcode in [projectile_art.gd](../game/art/projectile_art.gd).
