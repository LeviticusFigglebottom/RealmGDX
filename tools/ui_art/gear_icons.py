#!/usr/bin/env python3
"""Item icons (items lane): fine line pictures in the kit's light ink on nothing (docs/UI_STYLE.md section 7), 96 px.

  python3 tools/ui_art/gear_icons.py            writes game/ui/textures/items/<key>.png
  python3 tools/ui_art/gear_icons.py sheet OUT  one contact sheet on the iron recess colour

Clothes, food, tools and spells are drawn here as strokes on a 48-unit grid. Weapons and shields are engraved from their own
models (data/combat/voxel_gear_volumes.json): the model seen from its flat side, its outline cut bright, its faces hatched
by how they catch the light, so the picture is the thing the player holds.
"""
from __future__ import annotations

import base64
import json
import math
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "game", "ui", "textures", "items")
VOLUMES = os.path.join(ROOT, "data", "combat", "voxel_gear_volumes.json")
INK = (242, 232, 210)
PX = 96
SS = 8                       # supersampling
U = PX * SS / 48.0           # one grid unit


def arc(cx, cy, rx, ry, a0, a1, n=28):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def bez(p0, p1, p2, p3, n=20):
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c, d = (1 - t) ** 3, 3 * (1 - t) ** 2 * t, 3 * (1 - t) * t * t, t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return out


# Each icon: a list of (kind, points, weight). kind "o" closed outline with a faint wash inside, "l" open line, "f" filled.
def drawn():
    I = {}
    I["tunic"] = [("o", [(18, 5), (12, 8), (4, 27), (9.5, 30), (15, 19), (15, 27), (11, 43)] + bez((11, 43), (19, 45), (29, 45), (37, 43)) + [(33, 27), (33, 19), (38.5, 30), (44, 27), (36, 8), (30, 5)] + bez((30, 5), (27, 8), (21, 8), (18, 5)), 1.4),
                  ("l", [(24, 7.4), (24, 17)], 0.9), ("l", [(21.8, 10), (26.2, 12)], 0.7), ("l", [(26.2, 10), (21.8, 12)], 0.7), ("l", [(21.8, 13.4), (26.2, 15.4)], 0.7), ("l", [(26.2, 13.4), (21.8, 15.4)], 0.7),
                  ("l", [(15, 26), (33, 26)], 1.2), ("l", [(14.6, 28.6), (33.4, 28.6)], 1.2), ("l", bez((25, 28.6), (27, 33), (25.5, 36), (26.5, 39)), 1.0), ("l", [(18, 32), (16, 42)], 0.7), ("l", [(30, 32), (32, 42)], 0.7), ("l", [(5.4, 24.4), (10.6, 27.4)], 0.8), ("l", [(42.6, 24.4), (37.4, 27.4)], 0.8)]
    I["mail"] = [("o", [(17, 7), (8, 12), (6, 22), (12, 24), (12, 41), (18, 39), (24, 42), (30, 39), (36, 41), (36, 24), (42, 22), (40, 12), (31, 7)] + arc(24, 7, 7, 4, 0, 180), 1.7)]
    for r in range(6):
        for c in range(6 if r % 2 else 5):
            x = 15.0 + c * 3.8 - (1.9 if r % 2 else 0) + 0.6
            I["mail"].append(("l", arc(x, 15 + r * 4, 1.9, 1.9, 10, 170, 8), 0.8))
    I["hose"] = [("o", [(16, 4), (32, 4)] + bez((32, 4), (35, 14), (33, 22), (31, 30)) + [(31, 37)] + bez((31, 37), (34, 39), (38, 41), (38, 44)) + [(26.5, 44), (25.5, 30), (24, 17), (22.5, 30), (21.5, 44), (10, 44)] + bez((10, 44), (10, 41), (14, 39), (17, 37)) + [(17, 30)] + bez((17, 30), (15, 22), (13, 14), (16, 4)), 1.4), ("l", [(15.4, 8), (32.6, 8)], 1.0), ("l", [(24, 4), (24, 17)], 0.7), ("l", [(17, 24), (22.8, 25.5)], 0.9), ("l", [(31, 24), (25.2, 25.5)], 0.9), ("l", [(17.6, 26.4), (16, 29.5)], 0.8), ("l", [(30.4, 26.4), (32, 29.5)], 0.8)]
    I["boot"] = [("o", bez((14, 5), (19, 7), (25, 7), (30, 5)) + bez((30, 5), (28, 14), (28, 20), (29, 26)) + bez((29, 26), (34, 30), (42, 31), (43, 38)) + [(42, 41), (15, 41)] + bez((15, 41), (13, 32), (17, 18), (14, 5)), 1.4), ("l", bez((14.8, 10), (19, 12), (25, 12), (29.2, 10)), 1.0), ("l", bez((15, 37.4), (24, 38.6), (34, 36.6), (43, 37.6)), 1.0), ("l", [(16, 21), (28, 19)], 1.2), ("l", [(15.8, 24), (28.4, 22)], 1.2), ("o", [(22, 18.6), (25, 18.2), (25.4, 24), (22.4, 24.4)], 0.9)]
    I["glove"] = [("o", [(16, 26), (9.5, 19.5), (12, 16.5), (17, 20), (17.4, 7.5), (20.6, 6.8), (21.8, 18), (22.8, 4.4), (26.2, 4.4), (27, 18), (29.4, 6.6), (32.4, 7.4), (32, 20)] + bez((32, 20), (33, 24), (32, 27), (31, 29)) + [(36.5, 43)] + bez((36.5, 43), (29, 46), (19, 46), (11.5, 43)) + [(17, 29)], 1.4), ("l", bez((17, 29), (21, 31), (27, 31), (31, 29)), 1.1), ("l", bez((13.4, 38), (20, 40.6), (28, 40.6), (34.6, 38)), 0.9), ("l", [(19, 33), (17.6, 38)], 0.7), ("l", [(24, 33.4), (24, 39)], 0.7), ("l", [(29, 33), (30.4, 38)], 0.7), ("l", [(20, 22), (30, 22)], 0.7)]
    I["helm"] = [("o", [(10, 31)] + bez((10, 31), (9, 12), (18, 6), (24, 5)) + bez((24, 5), (30, 6), (39, 12), (38, 31)) + [(34, 33), (27, 31), (26, 40), (22, 40), (21, 31), (14, 33)], 1.7), ("l", [(24, 5), (24, 31)], 1.1), ("l", [(10.4, 25), (37.6, 25)], 1.2), ("f", arc(15, 28, 0.9, 0.9, 0, 360, 10), 0), ("f", arc(33, 28, 0.9, 0.9, 0, 360, 10), 0)]
    I["hood"] = [("o", bez((24, 4), (12, 5), (9, 17), (12, 29)) + bez((12, 29), (11, 35), (7, 38), (4, 41)) + bez((4, 41), (16, 46), (32, 46), (44, 41)) + bez((44, 41), (41, 38), (37, 35), (36, 29)) + bez((36, 29), (39, 17), (36, 5), (24, 4)), 1.5), ("o", bez((24, 12), (16, 12), (15, 21), (17, 28)) + bez((17, 28), (20, 34), (28, 34), (31, 28)) + bez((31, 28), (33, 21), (32, 12), (24, 12)), 1.2), ("l", bez((24, 4), (22, 7), (25, 9), (24, 12)), 0.7), ("l", bez((13, 32), (18, 38), (30, 38), (35, 32)), 0.9), ("l", bez((22, 37), (20, 40), (20, 42), (19, 44)), 0.7), ("l", bez((27, 37), (28, 40), (30, 41), (31, 43.6)), 0.7)]
    I["cap"] = [("o", bez((8, 29), (8, 13), (16, 8), (24, 8)) + bez((24, 8), (32, 8), (40, 13), (40, 29)) + bez((40, 29), (33, 33), (15, 33), (8, 29)), 1.6), ("l", bez((8.6, 25), (15, 29), (33, 29), (39.4, 25)), 1.0), ("l", bez((24, 8), (18, 13), (17, 22), (17.6, 27.6)), 0.8), ("l", bez((24, 8), (30, 13), (31, 22), (30.4, 27.6)), 0.8), ("l", bez((10.5, 30.4), (13, 36), (18, 41), (23, 43)), 1.3), ("l", bez((37.5, 30.4), (35, 36), (30, 41), (25, 43)), 1.3), ("f", arc(24, 8, 1.6, 1.6, 0, 360, 12), 0)]
    I["hat"] = [("o", bez((4, 32), (10, 26), (13, 28), (15, 27)) + bez((15, 27), (15, 14), (18, 9), (24, 11)) + bez((24, 11), (30, 9), (33, 14), (33, 27)) + bez((33, 27), (35, 28), (38, 26), (44, 32)) + bez((44, 32), (36, 40), (12, 40), (4, 32)), 1.6), ("l", bez((15, 27), (19, 30.5), (29, 30.5), (33, 27)), 1.1), ("l", bez((15, 23.5), (19, 27), (29, 27), (33, 23.5)), 1.1), ("l", bez((24, 11), (23, 15), (25, 18), (24, 21)), 0.7)]
    I["cloak"] = [("o", [(18, 7)] + bez((18, 7), (12, 12), (8, 30), (7, 42)) + bez((7, 42), (18, 38), (30, 45), (41, 41)) + bez((41, 41), (40, 28), (36, 12), (30, 7)) + bez((30, 7), (27, 11), (21, 11), (18, 7)), 1.7), ("l", bez((19, 13), (17, 22), (16, 32), (15, 39)), 0.9), ("l", bez((25, 13), (25, 22), (25, 32), (26, 40)), 0.9), ("l", bez((30, 12), (33, 22), (34, 32), (35, 41)), 0.9), ("f", arc(24, 11, 2.0, 2.0, 0, 360, 14), 0)]
    I["ring"] = [("l", arc(24, 29, 12, 12, 0, 360, 48), 2.6), ("o", [(19, 15), (21, 9), (27, 9), (29, 15), (24, 19)], 1.5), ("l", [(21, 9), (24, 15), (27, 9)], 0.8)]
    I["bread"] = [("o", bez((5, 30), (5, 14), (43, 12), (43, 29)) + bez((43, 29), (43, 38), (5, 39), (5, 30)), 1.7), ("l", bez((14, 18), (17, 21), (17, 25), (15, 29)), 1.2), ("l", bez((22, 16), (25, 20), (25, 25), (23, 29)), 1.2), ("l", bez((30, 16), (33, 20), (33, 25), (31, 29)), 1.2)]
    I["cheese"] = [("o", [(5, 28), (35, 12), (43, 22), (43, 37), (5, 37)], 1.7), ("l", [(5, 28), (43, 26)], 1.3), ("l", arc(16, 32.5, 2.2, 1.8, 0, 360, 16), 1.0), ("l", arc(29, 31.5, 2.8, 2.2, 0, 360, 16), 1.0), ("l", arc(32, 20.5, 2, 1.4, 0, 360, 16), 1.0)]
    I["apple"] = [("o", bez((24, 14), (16, 8), (6, 15), (9, 28)) + bez((9, 28), (12, 40), (20, 43), (24, 40)) + bez((24, 40), (28, 43), (36, 40), (39, 28)) + bez((39, 28), (42, 15), (32, 8), (24, 14)), 1.7), ("l", bez((24, 14), (24, 10), (26, 7), (28, 5)), 1.5), ("o", bez((27, 9), (31, 4), (37, 4), (39, 6)) + bez((39, 6), (36, 11), (31, 12), (27, 9)), 1.0), ("l", bez((14, 20), (13, 25), (14, 30), (16, 33)), 0.9)]
    I["meat"] = [("o", bez((20, 10), (32, 4), (44, 14), (38, 27)) + bez((38, 27), (33, 37), (20, 38), (16, 31)) + bez((16, 31), (13, 24), (13, 14), (20, 10)), 1.7), ("l", arc(30, 18, 4, 3.4, 0, 360, 20), 1.2), ("l", [(17, 31), (9, 38)], 2.6), ("l", arc(7.5, 40.5, 2.4, 2.4, 0, 360, 14), 1.4), ("l", bez((21, 15), (19, 20), (19, 26), (22, 30)), 0.9)]
    I["flask"] = [("o", [(20, 6), (28, 6), (28, 13)] + bez((28, 13), (40, 18), (40, 40), (24, 42)) + bez((24, 42), (8, 40), (8, 18), (20, 13)), 1.7), ("l", [(18, 6), (30, 6)], 2.2), ("l", bez((12, 26), (18, 29), (30, 29), (36, 26)), 1.1), ("l", bez((30, 8), (38, 8), (42, 16), (38, 22)), 1.1), ("l", bez((15, 32), (17, 36), (20, 38), (22, 38)), 0.8)]
    I["draught"] = [("o", [(20.5, 13), (27.5, 13), (27.5, 19)] + bez((27.5, 19), (40, 22), (41, 40), (29, 43)) + [(19, 43)] + bez((19, 43), (7, 40), (8, 22), (20.5, 19)), 1.4), ("o", [(21, 6), (27, 6), (26.6, 13), (21.4, 13)], 1.2), ("l", [(19.4, 13), (28.6, 13)], 1.8), ("l", bez((11.6, 29), (17, 32), (22, 26.5), (36.6, 29)), 1.1), ("l", bez((14, 33), (15, 37), (18, 39.4), (21, 40)), 0.9), ("f", arc(27, 34, 1.4, 1.4, 0, 360, 12), 0), ("f", arc(31, 37, 0.9, 0.9, 0, 360, 12), 0), ("l", [(22, 17), (15, 21)], 0.7), ("o", [(12, 20), (16, 19), (17.4, 24), (13.4, 25)], 0.8)]
    I["bandage"] = [("l", arc(19, 25, 13, 13, 0, 360, 40), 1.7), ("l", arc(19, 25, 8.4, 8.4, 0, 360, 34), 1.0), ("l", arc(19, 25, 4, 4, 0, 360, 24), 1.4), ("o", [(19, 38), (43, 38), (41, 34), (43, 31), (30.5, 31)], 1.5), ("l", [(35, 31.5), (35, 37.5)], 0.7)]
    I["quiver"] = [("o", [(13, 17), (27, 11), (37, 38), (23, 44)], 1.7), ("l", [(14.6, 21), (28.6, 15)], 1.2), ("l", [(21, 39.5), (35, 33.5)], 1.2)]
    for i, (x, y) in enumerate([(14.5, 15.5), (19, 13.8), (23.5, 12)]):
        dx, dy = -3.2, -9.0
        I["quiver"] += [("l", [(x, y), (x + dx, y + dy)], 1.0), ("l", [(x + dx * 0.55 - 2, y + dy * 0.5), (x + dx - 1.6, y + dy + 0.2), (x + dx + 1.8, y + dy - 0.6), (x + dx * 0.55 + 2.0, y + dy * 0.5 - 0.8)], 0.9)]
    I["torch"] = [("o", [(20, 24), (28, 24), (26, 44), (22, 44)], 1.6), ("o", bez((24, 3), (33, 11), (35, 17), (30, 24)) + [(18, 24)] + bez((18, 24), (12, 18), (17, 13), (20, 9)) + bez((20, 9), (21, 12), (23, 11), (24, 3)), 1.6), ("l", bez((24, 12), (28, 17), (27, 20), (24, 23)), 1.0), ("l", [(20.4, 29), (27.6, 29)], 1.0)]
    I["lantern"] = [("o", [(14, 17), (34, 17), (32, 39), (16, 39)], 1.6), ("o", [(18, 11), (30, 11), (34, 17), (14, 17)], 1.4), ("l", arc(24, 9, 5, 5, 180, 360, 18), 1.3), ("l", [(13, 42), (35, 42)], 2.0), ("o", bez((24, 22), (29, 28), (28, 33), (24, 34)) + bez((24, 34), (20, 33), (19, 28), (24, 22)), 1.1), ("l", [(24, 17), (24, 20)], 0.8)]
    I["rope"] = [("l", arc(24, 24, 17, 12, 0, 360, 48), 1.5), ("l", arc(24, 24, 13, 8.4, 0, 360, 44), 1.2), ("l", arc(24, 24, 9, 5, 0, 360, 40), 1.4), ("l", bez((38, 31), (44, 35), (40, 42), (33, 42)), 2.0)] + [("l", [(24 + 17 * math.cos(a), 24 + 12 * math.sin(a)), (24 + 13 * math.cos(a + 0.22), 24 + 8.4 * math.sin(a + 0.22))], 0.8) for a in [i * math.tau / 18 for i in range(18)]]
    I["book"] = [("o", [(9, 8), (36, 6), (40, 9), (40, 40), (12, 43), (9, 39)], 1.7), ("l", [(9, 39), (36, 36.5), (36, 6)], 1.2), ("l", [(12, 40.6), (39, 38)], 0.8), ("l", [(15, 14), (30, 13)], 1.1), ("l", [(17, 18), (28, 17.2)], 0.9), ("o", [(20, 24), (25, 23.6), (25, 30), (20, 30.4)], 1.0)]
    I["quill"] = [("o", bez((41, 4), (26, 6), (16, 17), (15, 30)) + bez((15, 30), (26, 30), (39, 20), (41, 4)), 1.6), ("l", bez((41, 4), (28, 16), (18, 28), (10, 42)), 1.3), ("l", [(20, 21), (24, 21.5)], 0.8), ("l", [(25, 15), (30, 15.6)], 0.8), ("l", bez((6, 43), (14, 40), (22, 45), (32, 42)), 1.1)]
    I["herb"] = [("l", bez((24, 44), (23, 30), (24, 18), (25, 6)), 1.4)] + [("o", bez((24, y), (24 + s * 5, y - 9), (24 + s * 13, y - 9), (24 + s * 15, y - 5)) + bez((24 + s * 15, y - 5), (24 + s * 11, y + 1), (24 + s * 5, y + 2), (24, y)), 1.2) for y, s in [(34, 1), (30, -1), (22, 1), (18, -1)]] + [("l", [(18, 40), (30, 40)], 1.6)]
    I["letter"] = [("o", bez((8, 11), (16, 8), (31, 13), (41, 9)) + bez((41, 9), (39, 19), (42, 30), (40, 38)) + bez((40, 38), (30, 41), (17, 36), (7, 40)) + bez((7, 40), (9, 30), (6, 20), (8, 11)), 1.4), ("l", bez((13, 17), (20, 15), (28, 18), (35, 16)), 0.9), ("l", bez((13, 22), (20, 20), (28, 23), (35, 21)), 0.9), ("l", bez((13, 27), (17, 26), (20, 26.4), (23, 27)), 0.9), ("o", arc(31, 31.5, 4.6, 4.6, 0, 360, 24), 1.2), ("l", arc(31, 31.5, 2, 2, 0, 360, 14), 0.8), ("l", [(28.6, 35.6), (27, 41.5), (30, 39.6), (32, 42), (33, 36)], 1.0)]
    I["tools"] = [("l", [(11, 41), (31, 15)], 2.8), ("o", [(23, 11), (29, 5), (40, 13), (37, 18), (34, 16), (30, 20)], 1.6), ("l", [(38, 41), (23, 24)], 2.2), ("l", bez((23, 24), (14, 20), (9, 14), (11, 7)), 1.5), ("l", bez((23, 24), (20, 15), (16, 10), (11, 7)), 1.0)]
    I["coins"] = [("l", arc(17, 34, 11, 5, 0, 360, 36), 1.6), ("l", [(6, 34), (6, 38)] + arc(17, 38, 11, 5, 180, 0, 24) + [(28, 34)], 1.5), ("l", arc(32, 18, 10, 10, 0, 360, 36), 1.7), ("l", arc(32, 18, 6.6, 6.6, 0, 360, 30), 0.9), ("l", [(32, 14), (32, 22)], 1.3), ("l", [(28.6, 18), (35.4, 18)], 1.3)]
    I["spell_flame"] = [("o", bez((25, 3), (41, 17), (42, 34), (24, 44)) + bez((24, 44), (6, 36), (8, 22), (17, 14)) + bez((17, 14), (18, 20), (24, 17), (25, 3)), 1.8), ("l", bez((25, 21), (33, 28), (31, 36), (24, 39)), 1.2), ("l", bez((24, 39), (16, 36), (17, 30), (20, 27)), 1.2)]
    I["spell_tide"] = [("l", bez((4, 32), (14, 32), (15, 8), (30, 10)) + bez((30, 10), (40, 12), (39, 24), (30, 23)) + bez((30, 23), (25, 22), (27, 17), (31, 18)), 1.9), ("l", bez((4, 39), (14, 34), (22, 44), (32, 38)) + bez((32, 38), (36, 36), (40, 37), (44, 39)), 1.6), ("l", bez((17, 30), (23, 34), (32, 34), (42, 30)), 1.1)]
    I["spell_storm"] = [("o", [(28, 3), (11, 26), (21, 26), (16, 45), (37, 19), (26, 19), (33, 3)], 1.8), ("l", [(38, 33), (43, 38)], 1.2), ("l", [(7, 12), (12, 16)], 1.2)]
    I["sword"] = [("o", [(40, 4), (43, 5), (42, 10), (19, 33), (15, 29)], 1.6), ("l", [(38, 9), (18, 29.5)], 0.8), ("l", [(11, 25), (23, 37)], 2.2), ("l", [(16, 32), (8, 40)], 2.4), ("f", arc(6.6, 41.4, 2.4, 2.4, 0, 360, 14), 0)]
    I["shield"] = [("o", [(8, 8)] + bez((8, 8), (18, 10), (22, 7), (24, 5)) + bez((24, 5), (26, 7), (30, 10), (40, 8)) + bez((40, 8), (42, 28), (34, 38), (24, 44)) + bez((24, 44), (14, 38), (6, 28), (8, 8)), 1.8), ("l", [(24, 6), (24, 43)], 1.1), ("l", [(9, 21), (39, 21)], 1.1)]
    return I


def paint(shapes):
    n = PX * SS
    acc = np.zeros((n, n), np.float32)
    for kind, pts, w in shapes:
        im = Image.new("L", (n, n), 0)
        d = ImageDraw.Draw(im)
        q = [(x * U, y * U) for x, y in pts]
        if kind == "f":
            d.polygon(q, fill=255)
        else:
            if kind == "o":
                wash = Image.new("L", (n, n), 0)
                ImageDraw.Draw(wash).polygon(q, fill=36)
                acc = np.maximum(acc, np.asarray(wash, np.float32))
                q = q + [q[0], q[1]]
            lw = max(1, int(round(w * 0.88 * U)))
            d.line(q, fill=255, width=lw, joint="curve")
            for x, y in (q[0], q[-1]):
                d.ellipse([x - lw / 2, y - lw / 2, x + lw / 2, y + lw / 2], fill=255)
        acc = np.maximum(acc, np.asarray(im, np.float32))
    return _finish(Image.fromarray(acc.astype(np.uint8)))


def _finish(mask):
    a = mask.resize((PX, PX), Image.LANCZOS)
    out = Image.new("RGBA", (PX, PX), INK + (0,))
    out.putalpha(a)
    return out


# ---------------------------------------------------------------------------------------------- engraved from the model

FACE_N = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]


def triangles(it, key):
    """[(3x3 points, normal)] of one mesh in form metres."""
    m = it["meshes"][key]
    out = []
    o = np.array(m["origin"], float)
    c = it["cell_m"]
    q = base64.b64decode(m.get("quads", ""))
    for i in range(len(q) // 8):
        x, y, z, w, h, face, _mat, _ao = struct.unpack_from("8B", q, i * 8)
        ax = face // 2
        a, b = [k for k in range(3) if k != ax]
        p = np.array([x, y, z], float)
        if face % 2 == 0:
            p[ax] += 1
        du, dv = np.zeros(3), np.zeros(3)
        du[a], dv[b] = w, h
        P = [o + c * v for v in (p, p + du, p + du + dv, p + dv)]
        out += [(np.array([P[0], P[1], P[2]]), np.array(FACE_N[face], float)), (np.array([P[0], P[2], P[3]]), np.array(FACE_N[face], float))]
    f = base64.b64decode(m.get("facets", ""))
    for i in range(len(f) // 26):
        v = struct.unpack_from("<12hH", f, i * 26)
        P = np.array(v[:12], float).reshape(4, 3) / 10000.0
        n = np.cross(P[1] - P[0], P[2] - P[0])
        if np.linalg.norm(n) < 1e-12:
            n = np.cross(P[2] - P[0], P[3] - P[0])
        n = n / (np.linalg.norm(n) or 1.0)
        out.append((P[[0, 1, 2]], n))
        if np.abs(P[3] - P[2]).max() > 1e-9:
            out.append((P[[0, 2, 3]], n))
    return out


TOP_VIEW = ("crossbow",)         # its bow lies across the thickness: seen from above


def engrave(it, top=False):
    shield = it.get("kind") == "shield"
    key = it["tiers"]["steel"][0]
    tris = triangles(it, key)
    if top:
        tris = [(t[:, [1, 0, 2]], n[[1, 0, 2]]) for t, n in tris]
    if not tris:
        return None
    ang = math.radians(0 if shield else 45)

    def proj(p):
        if shield:
            x, y, d = p[:, 0], -p[:, 1], p[:, 2]
        else:                       # form: z up the weapon, -y the edge: lie it corner to corner, tip up right, edge down right
            x0, y0, d = -p[:, 1], -p[:, 2], p[:, 0]
            x, y = x0 * math.cos(ang) - y0 * math.sin(ang), x0 * math.sin(ang) + y0 * math.cos(ang)
        return np.stack([x, y, d], 1)

    T = [(proj(t), n) for t, n in tris]
    allp = np.concatenate([t for t, _ in T])
    for r in (it.get("strings") or [[]])[0]:
        allp = np.concatenate([allp, proj(np.array([r[0], r[1]], float))])
    lo, hi = allp[:, :2].min(0), allp[:, :2].max(0)
    size = (hi - lo).max()
    n = PX * 6
    s = n * 0.90 / size
    off = (n - (hi - lo) * s) / 2 - lo * s
    depth = np.full((n, n), -1e9)
    shade = np.zeros((n, n), np.float32)
    lig = np.array([0.45, -0.5, 0.75]) / np.linalg.norm([0.45, -0.5, 0.75])
    for t, nrm in T:
        q = t[:, :2] * s + off
        x0, y0 = np.floor(q.min(0)).astype(int).clip(0, n - 1)
        x1, y1 = np.ceil(q.max(0)).astype(int).clip(0, n - 1)
        a, b, c = q
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / den
        v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / den
        w = 1 - u - v
        ins = (u >= -0.01) & (v >= -0.01) & (w >= -0.01)
        d = u * t[0, 2] + v * t[1, 2] + w * t[2, 2]
        sub = depth[y0:y1 + 1, x0:x1 + 1]
        hit = ins & (d > sub)
        nn = nrm if shield else np.array([-nrm[1] * math.cos(ang) + nrm[2] * math.sin(ang), -nrm[1] * math.sin(ang) - nrm[2] * math.cos(ang), nrm[0]])
        if shield:
            nn = np.array([nrm[0], -nrm[1], nrm[2]])
        val = 0.22 + 0.55 * max(0.0, float(np.dot(nn, lig)))
        sub[hit] = d[hit]
        shade[y0:y1 + 1, x0:x1 + 1][hit] = val
    solid = depth > -1e8
    img = np.where(solid, shade, 0.0)
    # cut lines: the outline, and every step in depth or face
    sil = Image.fromarray((solid * 255).astype(np.uint8))
    k = 9
    edge = (np.asarray(sil.filter(ImageFilter.MaxFilter(k)), int) - np.asarray(sil.filter(ImageFilter.MinFilter(5)), int)) > 0
    gx = np.abs(np.diff(shade, axis=1, prepend=0)) + np.abs(np.diff(shade, axis=0, prepend=0))
    crease = Image.fromarray(((gx > 0.07) & solid).astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))
    img = np.maximum(img, np.asarray(crease, float) / 255 * 0.72)
    img = np.where(edge, 1.0, img)
    if it.get("strings"):
        im = Image.fromarray((img * 255).astype(np.uint8))
        d = ImageDraw.Draw(im)
        for r in it["strings"][0]:
            q = proj(np.array([r[0], r[1]], float))[:, :2] * s + off
            d.line([tuple(q[0]), tuple(q[1])], fill=235, width=7)
        img = np.asarray(im, float) / 255
    return _finish(Image.fromarray((img * 255).clip(0, 255).astype(np.uint8)))


def build():
    out = {k: paint(v) for k, v in drawn().items()}
    vol = json.load(open(VOLUMES, encoding="utf-8"))
    for name, it in vol["items"].items():
        if it.get("kind") in ("weapon", "bow", "shield", "thrown", "ammo") and name != "quiver":
            im = engrave(it, name in TOP_VIEW)
            if im is not None:
                out[name] = im
    return out


def main(argv):
    icons = build()
    if argv[1:2] == ["sheet"]:
        cols = 12
        rows = (len(icons) + cols - 1) // cols
        sh = Image.new("RGB", (cols * 116, rows * 132), (30, 33, 36))
        d = ImageDraw.Draw(sh)
        for i, (k, im) in enumerate(sorted(icons.items())):
            x, y = (i % cols) * 116 + 10, (i // cols) * 132 + 6
            sh.paste(im, (x, y), im)
            d.text((x, y + 102), k[:17], fill=(200, 190, 170))
        sh.save(argv[2])
        return
    os.makedirs(OUT, exist_ok=True)
    for k, im in icons.items():
        im.save(os.path.join(OUT, k + ".png"), optimize=True)
    print("%d icons" % len(icons))


if __name__ == "__main__":
    main(sys.argv)
