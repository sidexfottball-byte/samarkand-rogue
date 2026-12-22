#!/usr/bin/env python3
"""Build the original Cyrillic lettering for the Samarkand title (needs fontTools).

Paths are drawn on a hundred-unit tile grid. Body and glazed inlays share metrics.
Only the fixed inscriptions use this font; user-entered text uses the regular UI font.
"""
from math import hypot
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

# width; outline (first ring, then counters); strokes for the turquoise inlays.
LETTERS = {
    "А": (72, "0,100 26,11 36,0 46,11 72,100 54,100 48,79 24,79 18,100 | 29,64 43,64 36,36",
          [(10,94,26,41), (35,13,41,24), (50,69,25,69), (58,82,63,96)]),
    "В": (67, "0,100 0,10 10,0 50,0 65,15 65,36 55,46 67,58 67,82 50,100 | 17,17 17,40 43,40 49,34 49,23 42,17 | 17,55 17,83 42,83 50,75 50,63 42,55",
          [(8,10,8,92), (17,8,46,8), (19,48,44,48), (19,92,45,92)]),
    "Г": (61, "0,100 0,12 12,0 61,0 61,17 19,17 19,96 15,100",
          [(9,91,9,23), (16,8,53,8)]),
    "Д": (79, "0,83 8,83 15,67 20,12 34,0 60,0 70,10 70,83 79,83 79,110 64,110 64,100 15,100 15,110 0,110 | 26,83 53,83 53,17 40,17 36,23 31,69",
          [(27,16,23,61), (35,9,56,9), (61,19,61,74), (9,91,69,91)]),
    "Е": (61, "0,90 0,10 10,0 61,0 61,17 18,17 18,40 50,40 50,56 18,56 18,83 61,83 61,100 10,100",
          [(8,19,8,79), (16,8,53,8), (17,48,43,48), (16,92,53,92)]),
    "И": (71, "0,100 0,6 6,0 18,0 18,66 55,0 71,0 71,94 65,100 53,100 53,33 16,100",
          [(9,14,9,58), (21,75,52,22), (62,31,62,90)]),
    "Й": (71, "0,100 0,6 6,0 18,0 18,66 55,0 71,0 71,94 65,100 53,100 53,33 16,100 | 18,-19 28,-19 31,-14 40,-14 44,-19 54,-19 54,-13 45,-6 27,-6 18,-13",
          [(9,14,9,58), (21,75,52,22), (62,31,62,90)]),
    "К": (71, "0,100 0,6 6,0 18,0 18,41 27,41 52,0 71,0 40,48 71,100 50,100 26,58 18,58 18,94 12,100",
          [(9,10,9,92), (33,44,57,9), (36,55,61,95)]),
    "М": (86, "0,100 0,9 9,0 16,0 43,48 70,0 77,0 86,9 86,100 68,100 68,34 43,76 18,34 18,100",
          [(9,20,9,92), (17,16,42,60), (46,56,69,15), (77,18,77,91)]),
    "Н": (70, "0,100 0,6 6,0 18,0 18,40 52,40 52,6 58,0 70,0 70,94 64,100 52,100 52,57 18,57 18,94 12,100",
          [(9,11,9,90), (19,48,51,48), (61,11,61,90)]),
    "О": (71, "0,80 0,20 20,0 51,0 71,20 71,80 51,100 20,100 | 18,72 29,83 42,83 53,72 53,28 42,17 29,17 18,28",
          [(9,30,9,70), (22,9,49,9), (62,29,62,70), (22,92,49,92)]),
    "Р": (66, "0,100 0,10 10,0 49,0 66,17 66,43 49,60 18,60 18,94 12,100 | 18,17 18,43 42,43 48,37 48,24 41,17",
          [(9,17,9,89), (17,8,45,8), (57,20,57,37), (18,51,44,51)]),
    "С": (65, "0,80 0,20 20,0 51,0 65,14 53,27 42,17 28,17 18,28 18,72 29,83 43,83 53,73 65,86 51,100 20,100",
          [(9,29,9,71), (22,9,46,9), (22,92,46,92)]),
    "Т": (72, "0,0 72,0 72,17 45,17 45,93 38,100 27,100 27,17 0,17",
          [(7,8,65,8), (36,22,36,92)]),
    "Х": (67, "0,0 20,0 34,33 48,0 67,0 44,48 67,100 47,100 34,66 19,100 0,100 24,49",
          [(10,7,30,41), (39,57,57,93), (56,7,39,38), (29,60,10,94)]),
    "Ь": (65, "0,90 0,6 6,0 18,0 18,39 46,39 65,58 65,81 46,100 10,100 | 18,56 18,83 40,83 47,76 47,63 40,56",
          [(9,11,9,90), (18,47,42,47), (56,63,56,76), (18,92,42,92)]),
    "Ы": (91, "0,90 0,6 6,0 18,0 18,39 43,39 62,58 62,81 43,100 10,100 | 18,56 18,83 37,83 44,76 44,63 37,56 | 73,100 73,6 79,0 91,0 91,94 85,100",
          [(9,11,9,90), (18,47,39,47), (83,11,83,90)]),
    "Ж": (98, "0,0 20,0 40,39 42,39 42,0 56,0 56,39 58,39 78,0 98,0 70,48 98,100 78,100 58,58 56,58 56,100 42,100 42,58 40,58 20,100 0,100 28,48",
          [(10,7,32,43), (32,54,10,94), (49,12,49,90), (88,7,67,42), (67,54,88,94)]),
    "З": (63, "0,14 15,0 47,0 61,14 61,34 50,46 63,59 63,83 46,100 14,100 0,86 12,74 22,83 39,83 46,76 46,65 38,56 24,56 24,40 39,40 44,33 44,22 38,17 22,17 12,26",
          [(18,8,44,8), (52,17,52,34), (28,48,40,48), (55,62,55,78), (21,92,44,92)]),
    "Л": (71, "0,100 0,83 10,83 16,69 22,13 35,0 59,0 71,12 71,100 53,100 53,17 42,17 38,21 32,76 23,93 15,100",
          [(30,17,24,66), (40,8,55,8), (62,22,62,92)]),
    "П": (71, "0,100 0,12 12,0 59,0 71,12 71,100 53,100 53,18 18,18 18,100",
          [(9,92,9,22), (18,9,52,9), (62,22,62,92)]),
    "У": (76, "0,0 20,0 40,44 57,0 76,0 43,83 29,100 12,100 12,83 21,83 27,77 31,67",
          [(10,8,34,60), (64,9,36,78), (29,87,19,92)]),
    "Ф": (87, "35,0 52,0 52,11 68,11 87,30 87,66 68,85 52,85 52,100 35,100 35,85 19,85 0,66 0,30 19,11 35,11 | 35,27 26,27 17,36 17,60 26,69 35,69 | 52,27 52,69 61,69 70,60 70,36 61,27",
          [(43,9,43,91), (8,34,8,62), (79,34,79,62), (22,19,31,19), (56,19,65,19), (22,76,31,76), (56,76,65,76)]),
    "Ч": (69, "0,0 18,0 18,35 25,42 51,42 51,6 57,0 69,0 69,94 63,100 51,100 51,59 17,59 0,42",
          [(9,8,9,36), (23,50,49,50), (60,9,60,91)]),
    "Ю": (99, "0,100 0,6 6,0 18,0 18,41 32,41 32,19 51,0 80,0 99,19 99,81 80,100 51,100 32,81 32,58 18,58 18,94 12,100 | 50,72 61,83 70,83 81,72 81,28 70,17 61,17 50,28",
          [(9,9,9,91), (20,49,42,49), (41,29,41,70), (54,9,77,9), (90,29,90,70), (54,92,77,92)]),
}

# Except for these counters, the extra rings are parts of the letter itself.
COUNTERS = {"А": {1}, "В": {1, 2}, "Д": {1}, "О": {1}, "Р": {1}, "Ф": {1, 2}, "Ь": {1}, "Ы": {1}, "Ю": {1}}

def clockwise(points):
    return sum(x0*y1-x1*y0 for (x0,y0),(x1,y1) in zip(points,points[1:]+points[:1]))<0

def draw_ring(pen, points, *, hole=False):
    # TrueType: clockwise outer contours and counter-clockwise counters.
    coords=[(round(8*(x+3)),round(8*(100-y))) for x,y in points]
    if clockwise(coords)==hole:
        coords.reverse()
    pen.moveTo(coords[0])
    for point in coords[1:]:
        pen.lineTo(point)
    pen.closePath()

def draw_tile(pen, x0,y0,x1,y1):
    """Narrow beveled tile segments, with visible grout joints."""
    length=hypot(x1-x0,y1-y0)
    dx,dy=(x1-x0)/length,(y1-y0)/length
    n=max(1,round(length/23))
    for k in range(n):
        start=k*length/n+0.8
        end=(k+1)*length/n-0.8
        w=2.05 if k%3!=1 else 1.6
        bevel=1.7
        ring=[(x0+a*dx-b*dy,y0+a*dy+b*dx) for a,b in
              [(start,0),(start+bevel,-w),(end-bevel,-w),(end,0),(end-bevel,w),(start+bevel,w)]]
        draw_ring(pen,ring)

def build(path, *, inlay=False):
    names={c:f"uni{ord(c):04X}" for c in LETTERS}
    names[" "]="space"
    f=FontBuilder(1000,isTTF=True)
    f.setupGlyphOrder([".notdef",*names.values()])
    f.setupCharacterMap({ord(c):name for c,name in names.items()})
    glyphs={k:TTGlyphPen(None).glyph() for k in [".notdef","space"]}
    metrics={".notdef":(500,0),"space":(290,0)}
    for c,(width,outlines,insets) in LETTERS.items():
        name=names[c]
        pen=TTGlyphPen(None)
        if inlay:
            for trace in insets:
                draw_tile(pen,*trace)
        else:
            for i,ring in enumerate(outlines.split(" | ")):
                points=[tuple(map(float,p.split(","))) for p in ring.split()]
                draw_ring(pen,points,hole=i in COUNTERS.get(c,()))
        glyphs[name]=pen.glyph()
    for c,(width,_,_) in LETTERS.items():
        glyph=glyphs[names[c]]
        glyph.recalcBounds(None)
        metrics[names[c]]=(8*(width+12),glyph.xMin)
    f.setupGlyf(glyphs)
    f.setupHorizontalMetrics(metrics)
    f.setupHorizontalHeader(ascent=970,descent=-125)
    family="Registan Inlay" if inlay else "Registan Mosaic"
    f.setupNameTable({"familyName":family,"styleName":"Regular","uniqueFontIdentifier":"SamarkandRogue-"+family.replace(" ",""),"fullName":family,"psName":family.replace(" ","")+"-Regular","version":"Version 1.0"})
    f.setupOS2(sTypoAscender=970,sTypoDescender=-125,usWinAscent=980,usWinDescent=125,sxHeight=800,sCapHeight=800)
    f.setupPost()
    f.font.recalcTimestamp=False
    f.font["head"].created=3786912000
    f.font["head"].modified=3786912000
    f.save(path)

if __name__=="__main__":
    out=Path(__file__).resolve().parents[1]/"assets"
    build(out/"registan-mosaic.ttf")
    build(out/"registan-inlay.ttf",inlay=True)
