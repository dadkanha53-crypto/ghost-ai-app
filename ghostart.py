# Generates Ghost's drawables (Android vector XML) and optional SVG previews. Usage: ghostart.py RES_DIR [PREVIEW_DIR]
import sys, os
res = sys.argv[1]; prev = sys.argv[2] if len(sys.argv) > 2 else None
BODY = "M28,6c-10,0 -17,7.5 -17,17v22c0,1.3 1.5,2 2.5,1.1l3.5,-3.2l4,3.6c0.8,0.7 2,0.7 2.8,0l3.7,-3.3l3.7,3.3c0.8,0.7 2,0.7 2.8,0l4,-3.6l3.5,3.2c1,0.9 2.5,0.2 2.5,-1.1V23C45,13.5 38,6 28,6z"
EYES = "M22,24m-2.7,0a2.7,3.7 0,1 1,5.4 0a2.7,3.7 0,1 1,-5.4 0M34,24m-2.7,0a2.7,3.7 0,1 1,5.4 0a2.7,3.7 0,1 1,-5.4 0"
EYEGLINT = "M22.9,22.4m-0.9,0a0.9,0.9 0,1 1,1.8 0a0.9,0.9 0,1 1,-1.8 0M34.9,22.4m-0.9,0a0.9,0.9 0,1 1,1.8 0a0.9,0.9 0,1 1,-1.8 0"
CHEEKS = "M17.5,29.5m-3,0a3,1.9 0,1 1,6 0a3,1.9 0,1 1,-6 0M38.5,29.5m-3,0a3,1.9 0,1 1,6 0a3,1.9 0,1 1,-6 0"
DARK = "#FF2E2060"; LINE = "#FF8B6CF0"; FILL = "#FFF1EBFF"; PINK = "#80FF9DC4"; SHADE = "#26A78BFA"
BELLY = "M13,36c4,3 9,4 15,4s11,-1 15,-4v9c0,1.3 -1.5,2 -2.5,1.1l-3.5,-3.2l-4,3.6c-0.8,0.7 -2,0.7 -2.8,0l-3.7,-3.3l-3.7,3.3c-0.8,0.7 -2,0.7 -2.8,0l-4,-3.6l-3.5,3.2c-1,0.9 -2.5,0.2 -2.5,-1.1z"
def p(fill=None, d="", stroke=None, w=None, cap=False):
    s = "<path "
    if fill: s += f'android:fillColor="{fill}" '
    if stroke: s += f'android:strokeColor="{stroke}" android:strokeWidth="{w}" android:strokeLineCap="round" android:strokeLineJoin="round" '
    return s + f'android:pathData="{d}" />'
FACES = {
 "bubble_face": [p(DARK, EYES), p("#FFFFFFFF", EYEGLINT), p(PINK, CHEEKS), p(None, "M24.5,31q3.5,3.8 7,0", DARK, 1.8)],
 "bubble_face_thinking": [p(DARK, EYES), p("#FFFFFFFF", EYEGLINT), p(PINK, CHEEKS),
     p(DARK, "M23.5,33m-1.3,0a1.3,1.3 0,1 1,2.6 0a1.3,1.3 0,1 1,-2.6 0M28,33m-1.3,0a1.3,1.3 0,1 1,2.6 0a1.3,1.3 0,1 1,-2.6 0M32.5,33m-1.3,0a1.3,1.3 0,1 1,2.6 0a1.3,1.3 0,1 1,-2.6 0")],
 "bubble_face_paused": [p(DARK, EYES), p("#FFFFFFFF", EYEGLINT), p(PINK, CHEEKS), p(DARK, "M25,30.5h2.2v5.5h-2.2zM28.8,30.5h2.2v5.5h-2.2z")],
 "bubble_face_brace": [p(None, "M19,21l5,3l-5,3M37,21l-5,3l5,3", DARK, 2), p(None, "M23.5,34q1.1,-1.8 2.2,0t2.2,0t2.2,0t2.2,0", DARK, 1.6)],
 "bubble_face_fired": [p(None, "M19.5,25q2.5,-4.2 5,0M31.5,25q2.5,-4.2 5,0", DARK, 2), p(PINK, CHEEKS), p(DARK, "M23,30h10c0,4.2 -2.2,6.8 -5,6.8s-5,-2.6 -5,-6.8z"), p("#FFFF8FB4", "M25.6,35.2c1,0.9 1.9,1.3 2.4,1.3s1.4,-0.4 2.4,-1.3c-0.8,-0.7 -1.5,-1 -2.4,-1s-1.6,0.3 -2.4,1z")],
}
def vec(w, h, vw, vh, paths, extra=""):
    return ('<?xml version="1.0" encoding="utf-8"?>\n<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            f'    android:width="{w}dp" android:height="{h}dp" android:viewportWidth="{vw}" android:viewportHeight="{vh}">\n' + extra +
            "\n".join("    " + x for x in paths) + "\n</vector>\n")
D = os.path.join(res, "drawable"); os.makedirs(D, exist_ok=True)
for name, feats in FACES.items():
    paths = [p(FILL, BODY, LINE, 1.6), p(SHADE, BELLY)] + feats
    open(os.path.join(D, name + ".xml"), "w").write(vec(60, 60, 56, 56, paths))
# launcher: white ghost, purple face, on a soft purple gradient
G = '<group android:scaleX="1.18" android:scaleY="1.18" android:translateX="20.9" android:translateY="23.3">\n'
lf = [p("#FFFFFFFF", BODY), p("#33A78BFA", BELLY)] + FACES["bubble_face"]
open(os.path.join(D, "ic_launcher_foreground.xml"), "w").write(vec(108, 108, 108, 108, ["    " + x for x in lf]).replace("    <path", "        <path").replace('viewportHeight="108">\n', 'viewportHeight="108">\n    ' + G, 1).replace("</vector>", "    </group>\n</vector>"))
mono = [p("#FF000000", BODY)]
open(os.path.join(D, "ic_launcher_monochrome.xml"), "w").write(vec(108, 108, 108, 108, ["    " + x for x in mono]).replace('viewportHeight="108">\n', 'viewportHeight="108">\n    ' + G, 1).replace("</vector>", "    </group>\n</vector>"))
open(os.path.join(D, "ic_launcher_background.xml"), "w").write('''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:pathData="M0,0h108v108h-108z">
        <aapt:attr name="android:fillColor">
            <gradient android:startX="20" android:startY="0" android:endX="88" android:endY="108" android:type="linear">
                <item android:color="#FFCDBBFF" android:offset="0" />
                <item android:color="#FFA78BFA" android:offset="1" />
            </gradient>
        </aapt:attr>
    </path>
</vector>
''')
if prev:
    os.makedirs(prev, exist_ok=True)
    def svgp(fill, d, stroke=None, w=None):
        f = lambda c: None if c is None else ("#" + c[3:9] if len(c) == 9 else c)
        op = ""
        if fill and len(fill) == 9: op = f' fill-opacity="{int(fill[1:3],16)/255:.2f}"'
        return f'<path d="{d}" fill="{f(fill) or "none"}"{op}' + (f' stroke="{f(stroke)}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"' if stroke else "") + "/>"
    import re
    for name, feats in list(FACES.items()):
        pass
