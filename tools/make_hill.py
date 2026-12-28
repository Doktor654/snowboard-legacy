"""The Hill -> data/course.json. s = meter nedför, x = meter från banans mitt (minus = vänster)."""
import json, os
LIP1, LIP2 = 728, 1042 # läpparna på Morfar och Gammelmorfar
slope = [[-60, 5], [0, 8], [30, 15], [180, 16], [210, 15], [380, 17], [480, 17], [560, 15], [616, 15],
         [638, 30], [682, 30], [704, 10.5], [LIP1 + 2, 10.5], [LIP1 + 30, 32], [840, 32], [884, 7], [922, 7], # ansats, hylla, stup, uppsamling
         [945, 32], [995, 32], [1014, 10.5], [LIP2 + 2, 10.5], [LIP2 + 31, 34], [1147, 34], [1197, 8], [1225, 2], [1261, -4], [1380, -14]]
widths = [[-60, 21], [650, 21], [700, 25], [848, 25], [890, 21], [958, 21], [1002, 26], [1169, 26], [1214, 22]]
path = [[0, 0], [42, 0], [88, 13], [142, -10], [186, 0], [360, 0], [1300, 0]]
K = lambda id, s, x, ramp, h, deck, land, w, **o: dict(id=id, s=s, x=x, ramp=ramp, h=h, deck=deck, land=land, w=w, **o)
kickers = [
    K("warm", 150, 9, 6, 0.9, 3, 9, 4), # orörd
    K("small", 204, -8, 9.5, 1.9, 7, 18, 5.5),
    K("mini1", 256, -10, 6, 1.1, 4, 10, 4), # orörd
    K("mini2", 352, -9, 8.5, 1.7, 7, 15, 4.5),
    K("big", 404, -9, 17, 4.5, 19, 42, 8),
    K("medium", 408, 10, 12.5, 2.9, 12, 27, 6),
    K("gubben", 604, -12, 10, 2.1, 9, 20, 5.5), # samma mått som gamla medium
    K("lillen", 612, 11, 8, 1.4, 5, 13, 4.5), # samma mått som gamla last2
    K("morfar", LIP1 - 34, 0, 34, 6.8, 13, 80, 10, ratio=0.65, side=3.5, name="MORFAR"),
    K("last", 900, -9.6, 10.5, 2.3, 9, 21, 4.8),
    K("last2", 904, 11, 8, 1.4, 5, 13, 4.5), # orörd
    K("gammelmorfar", LIP2 - 42, 0, 42, 8.8, 15, 96, 12, ratio=0.65, side=3.5, name="GAMMELMORFAR"),
]
R = lambda id, kind, s, x, len, h, **o: dict(id=id, kind=kind, s=s, x=x, len=len, h=h, **o)
# curve = [meter längs räcket, meter i sidled]. follow = räcket följer backen i stället för att gå rakt
rails = [
    R("starter_box", "box", 214, 8, 8, 0.42),
    R("rust", "rail", 258, 7, 12, 0.55), # orörd, Rusty
    R("mitten", "rail", 284, -1, 38, 0.6),
    R("side_box", "box", 311, -9.5, 10, 0.5),
    R("kink", "rail", 298, 8.5, 21, 0.6, kink=0.55),
    R("rust2", "rail", 344, 6, 15, 0.55),
    R("plaza_box", "box", 500, -7, 12, 0.45),
    R("plaza_rail", "rail", 504, 8, 20, 0.6),
    R("wide_box", "box", 536, -4, 12, 0.5),
    R("plaza_box2", "box", 548, 9, 10, 0.55),
    R("long", "rail", 596, 0, 56, 0.6, follow=True, curve=[[0, 0], [16, 0], [40, 1.6], [56, 1.6]]),
    R("fatoljen", "box", 698, -16.5, 14, 0.5),
    R("trossen", "rail", 712, 16, 84, 0.7, follow=True, curve=[[0, 0], [84, 0]]),
    R("korven", "rail", 846, 13, 26, 0.6, follow=True, curve=[[0, 0], [26, 0]]),
    R("ormen", "rail", 902, 0, 58, 0.6, follow=True, curve=[[0, 0], [14, -2.0], [29, 0], [44, 2.0], [58, 0]]),
    R("planket", "box", 966, -17.5, 14, 0.5),
    R("rust3", "rail", 964, 11, 18, 0.6),
    R("mormor", "rail", 1028, -17.5, 66, 0.7, follow=True, curve=[[0, 0], [66, 0]]),
    R("soffan", "box", 1014, 17.5, 14, 0.5),
]
d = {"length": 1311, "start": 6, "finish": 1225, "half_width": 21, "slope": slope, "widths": widths, "path": path, "kickers": kickers, "rails": rails}
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
row = lambda l: "[\n" + ",\n".join("    " + json.dumps(q, ensure_ascii=False) for q in l) + "\n  ]"
body = ",\n".join('  "%s": %s' % (k, row(v) if k in ("kickers", "rails") else json.dumps(v, ensure_ascii=False)) for k, v in d.items())
open("data/course.json", "w", encoding="utf-8", newline="\n").write("{\n" + body + "\n}\n")
print("data/course.json: %d hopp, %d räcken" % (len(kickers), len(rails)))
