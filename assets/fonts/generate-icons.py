# /// script
# dependencies = ["fonttools==4.60.1"]
# ///
"""Gera sonoteca-icons.ttf: só os ícones Lucide que o app usa, mais versões cheias de alguns.

Uso: uv run generate-icons.py lucide.ttf info.json (os dois vêm do pacote lucide-static)
"""
import json, re, sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.boundsPen import BoundsPen

LINE = "house disc-3 mic-vocal music heart search shuffle skip-back skip-forward repeat repeat-1 volume-2 volume-x list-music play pause plus ellipsis clock-3 sun moon chevron-down captions refresh-cw x check triangle-alert folder-open trash-2 pencil arrow-left sliders-vertical".split()
FULL = ["heart", "play", "pause", "skip-back", "skip-forward"]

font, info = TTFont(sys.argv[1]), json.load(open(sys.argv[2]))
if "GSUB" in font: del font["GSUB"]  # ligaduras quebradas no pacote, e o app não usa
code = {n: int(re.search(r"\d+", info[n]["unicode"]).group()) for n in LINE}
cmap, glyphs, order = font.getBestCmap(), font.getGlyphSet(), font.getGlyphOrder()
new = {}
for i, name in enumerate(FULL):
    src = cmap[code[name]]
    rec = DecomposingRecordingPen(glyphs); glyphs[src].draw(rec)
    contours, cur = [], []
    for op in rec.value:
        cur.append(op)
        if op[0] in ("closePath", "endPath"): contours.append(cur); cur = []
    def box(c):
        b = BoundsPen(None)
        for op, args in c: getattr(b, op)(*args)
        return b.bounds
    boxes = [box(c) for c in contours]
    inside = lambda a, b: a != b and a[0] >= b[0] and a[1] >= b[1] and a[2] <= b[2] and a[3] <= b[3]
    pen = TTGlyphPen(None)
    for c, b in zip(contours, boxes):
        if any(inside(b, o) for o in boxes): continue  # o miolo do traço
        for op, args in c: getattr(pen, op)(*args)
    new[name] = (0xF100 + i, name + "-cheio", pen.glyph(), font["hmtx"][src])
for name, (cp, g, glyph, metric) in new.items():
    font["glyf"][g] = glyph; font["hmtx"][g] = metric
    for t in font["cmap"].tables:
        if t.isUnicode(): t.cmap[cp] = g
opts = subset.Options(); opts.layout_features = []; opts.notdef_outline = True; opts.name_IDs = ["*"]
s = subset.Subsetter(opts); s.populate(unicodes=list(code.values()) + [v[0] for v in new.values()]); s.subset(font)
for r in font["name"].names:
    if r.nameID in (1, 4, 6, 16): r.string = "Sonoteca Icones" if r.nameID != 6 else "SonotecaIcones"
font.save("sonoteca-icons.ttf")
for n in LINE: print(f'pub const {n.upper().replace("-", "_")}: str = "\\u{{{code[n]:x}}}"')
for n in FULL: print(f'pub const {n.upper().replace("-", "_")}_FULL: str = "\\u{{{new[n][0]:x}}}"')
