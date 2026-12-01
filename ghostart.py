# Generates Ghost's drawables (Android vector XML) and an SVG preview. Usage: ghostart.py RES_DIR [PREVIEW_SVG]
import sys, os
res = sys.argv[1]; prev = sys.argv[2] if len(sys.argv) > 2 else None
# element = dict(d=path, fill=color|grad, stroke=color, w=width, cap=bool)
def rad(cx, cy, r, stops): return ("rad", cx, cy, r, stops)
def lin(x1, y1, x2, y2, stops): return ("lin", x1, y1, x2, y2, stops)
def E(d, fill=None, stroke=None, w=1.0): return dict(d=d, fill=fill, stroke=stroke, w=w)
def ell(cx, cy, rx, ry): return f"M{cx-rx},{cy}a{rx},{ry} 0,1 0,{2*rx} 0a{rx},{ry} 0,1 0,{-2*rx} 0z"
BODY = "M54,22C41,22 32,32 32,45L32,70Q37,81 42,73Q48,81 54,73Q60,81 66,73Q71,81 76,70L76,45C76,32 67,22 54,22z"
TAIL = "M75,46C82,38 90,42 88,50C86,47 81,47 76,53z"
BODY_FILL = rad(46, 36, 44, [(0, "#FFFFFFFF"), (0.55, "#FFF4EEFF"), (1, "#FFD9CCFF")])
SHADE = lin(54, 52, 54, 80, [(0, "#00A78BFA"), (1, "#66A78BFA")])
GLOSS = "M40,34C42,27 48,24 54,24C49,26 45,30 44,38C43,40 39,38 40,34z"
DARK = "#FF2A1A55"; WHITE = "#FFFFFFFF"; PINK = "#66FF8FC8"
EYES = [E(ell(46, 46, 4.4, 5.9), DARK), E(ell(62, 46, 4.4, 5.9), DARK),
        E(ell(47.6, 43.6, 1.7, 1.7), WHITE), E(ell(63.6, 43.6, 1.7, 1.7), WHITE),
        E(ell(44.9, 49, 0.9, 0.9), "#CCFFFFFF"), E(ell(60.9, 49, 0.9, 0.9), "#CCFFFFFF")]
CHEEKS = [E(ell(39.5, 55, 3.6, 2.2), PINK), E(ell(68.5, 55, 3.6, 2.2), PINK)]
MOUTH_OPEN = [E("M48.5,54.5Q54,67 59.5,54.5Q54,56.5 48.5,54.5z", "#FF3A1E78"), E(ell(54, 60.6, 2.9, 1.9), "#FFB58CFF")]
HANDS = [E(ell(35.5, 66, 3.6, 3), "#FFFFFFFF", "#FFC9B8FF", 0.6), E(ell(72.5, 66, 3.6, 3), "#FFFFFFFF", "#FFC9B8FF", 0.6)]
def star(cx, cy, r): return f"M{cx},{cy-r}Q{cx},{cy} {cx+r},{cy}Q{cx},{cy} {cx},{cy+r}Q{cx},{cy} {cx-r},{cy}Q{cx},{cy} {cx},{cy-r}z"
def ghost(face, tail=True):
    els = [E(BODY, BODY_FILL, "#FFB9A2F5", 0.9)]
    if tail: els.insert(0, E(TAIL, "#FFF1EAFF", "#FFB9A2F5", 0.9))
    els += [E(BODY, SHADE), E(GLOSS, "#99FFFFFF")] + face + HANDS
    return els
F_IDLE = EYES + CHEEKS + MOUTH_OPEN
F_THINK = EYES + CHEEKS + [E(ell(48.5, 59, 1.5, 1.5), DARK), E(ell(54, 59, 1.5, 1.5), DARK), E(ell(59.5, 59, 1.5, 1.5), DARK)]
F_PAUSE = EYES + CHEEKS + [E("M51,55h2.6v7h-2.6zM55.4,55h2.6v7h-2.6z", DARK)]
F_BRACE = [E("M40,43l8,4l-8,4M68,43l-8,4l8,4", None, DARK, 2.4), E("M47,59Q49,56.5 51,59T55,59T59,59", None, DARK, 1.8)] + CHEEKS
F_FIRED = [E("M41,48Q46,41 51,48M57,48Q62,41 67,48", None, DARK, 2.4)] + CHEEKS + MOUTH_OPEN
FACES = {"bubble_face": F_IDLE, "bubble_face_thinking": F_THINK, "bubble_face_paused": F_PAUSE, "bubble_face_brace": F_BRACE, "bubble_face_fired": F_FIRED}
def hx(c): return c[3:9] if len(c) == 9 else c  # not used for android
def a_color(c): return c
def xml_el(e, ind="    "):
    s = ind + "<path android:pathData=\"%s\"" % e["d"]
    if e["stroke"]:
        s += f' android:strokeColor="{e["stroke"]}" android:strokeWidth="{e["w"]}" android:strokeLineCap="round" android:strokeLineJoin="round"'
    f = e["fill"]
    if f is None or isinstance(f, str):
        if f: s += f' android:fillColor="{f}"'
        return s + " />"
    s += ">\n" + ind + "    <aapt:attr name=\"android:fillColor\">\n"
    if f[0] == "rad":
        s += ind + f'        <gradient android:type="radial" android:centerX="{f[1]}" android:centerY="{f[2]}" android:gradientRadius="{f[3]}">\n'
    else:
        s += ind + f'        <gradient android:type="linear" android:startX="{f[1]}" android:startY="{f[2]}" android:endX="{f[3]}" android:endY="{f[4]}">\n'
    for off, col in f[-1]:
        s += ind + f'            <item android:color="{col}" android:offset="{off}" />\n'
    return s + ind + "        </gradient>\n" + ind + "    </aapt:attr>\n" + ind + "</path>"
def vec(w, h, vw, vh, els, tx=0, ty=0, sc=1):
    head = ('<?xml version="1.0" encoding="utf-8"?>\n<vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt"\n'
            f'    android:width="{w}dp" android:height="{h}dp" android:viewportWidth="{vw}" android:viewportHeight="{vh}">\n')
    g = f'    <group android:translateX="{tx}" android:translateY="{ty}" android:scaleX="{sc}" android:scaleY="{sc}">\n'
    return head + g + "\n".join(xml_el(e, "        ") for e in els) + "\n    </group>\n</vector>\n"
D = os.path.join(res, "drawable"); os.makedirs(D, exist_ok=True)
for name, face in FACES.items():
    open(os.path.join(D, name + ".xml"), "w").write(vec(60, 60, 64, 64, ghost(face), -26, -16))
SPARK = [E(star(84, 27, 5), "#FFFFFFFF"), E(star(27, 36, 3), "#CCFFFFFF"), E(star(80, 88, 2.4), "#99FFFFFF")]
open(os.path.join(D, "ic_launcher_foreground.xml"), "w").write(vec(108, 108, 108, 108, ghost(F_IDLE) + SPARK, 0, 0, 1))
open(os.path.join(D, "ic_launcher_monochrome.xml"), "w").write(vec(108, 108, 108, 108, [E(BODY, "#FF000000"), E(TAIL, "#FF000000")]))
BG = [E("M0,0h108v108h-108z", lin(10, 0, 98, 108, [(0, "#FFCDBBFF"), (0.55, "#FFA78BFA"), (1, "#FF8B6CF0")])),
      E(ell(54, 52, 46, 46), rad(54, 52, 46, [(0, "#66FFFFFF"), (1, "#00FFFFFF")]))]
open(os.path.join(D, "ic_launcher_background.xml"), "w").write(vec(108, 108, 108, 108, BG))
if prev:
    def svg_el(e, defs):
        f = e["fill"]; fa = "none"
        if isinstance(f, str):
            fa = "#" + f[3:9]; op = int(f[1:3], 16) / 255
            extra = f' fill-opacity="{op:.2f}"'
        elif f:
            gid = f"g{len(defs)}"
            if f[0] == "rad":
                defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{f[1]}" cy="{f[2]}" r="{f[3]}">')
            else:
                defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{f[1]}" y1="{f[2]}" x2="{f[3]}" y2="{f[4]}">')
            for off, col in f[-1]:
                defs.append(f'<stop offset="{off}" stop-color="#{col[3:9]}" stop-opacity="{int(col[1:3],16)/255:.2f}"/>')
            defs.append("</radialGradient>" if f[0] == "rad" else "</linearGradient>")
            fa = f"url(#{gid})"; extra = ""
        else: extra = ""
        s = f'<path d="{e["d"]}" fill="{fa}"{extra}'
        if e["stroke"]: s += f' stroke="#{e["stroke"][3:9]}" stroke-width="{e["w"]}" stroke-linecap="round" stroke-linejoin="round"'
        return s + "/>"
    defs = []; body = []
    def place(els, x, y, sc, clip=None):
        body.append(f'<g transform="translate({x},{y}) scale({sc})">' + "".join(svg_el(e, defs) for e in els) + "</g>")
    # icon
    body.append('<clipPath id="cp"><rect x="0" y="0" width="108" height="108" rx="30"/></clipPath>')
    body.append('<g transform="translate(40,40) scale(2.6)"><g clip-path="url(#cp)">' + "".join(svg_el(e, defs) for e in BG + ghost(F_IDLE) + SPARK) + "</g></g>")
    for i, (n, face) in enumerate(FACES.items()):
        place(ghost(face), 390 + i * 150 - 26 * 1.5, 80 - 16 * 1.5, 1.5)
    body.append('<rect x="40" y="370" width="150" height="46" rx="23" fill="#A78BFA"/><text x="115" y="399" font-size="20" text-anchor="middle" fill="#1E1236" font-family="DejaVu Sans">Button</text>')
    svg = '<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="460" viewBox="0 0 1200 460"><rect width="1200" height="460" fill="#F4EFFF"/><defs>' + "".join(defs) + "</defs>" + "".join(body) + "</svg>"
    open(prev, "w").write(svg)
