#!/usr/bin/env python3
"""Contact sheets of the RealmGDX UI art: every generated texture and nine-slice, assembled as panels at several
sizes with sample text in the game's fonts, over a mid-tone stand-in for the world. No Godot needed.

    python -I -B tools/ui_art/contact_sheets.py --out docs/visual-audit/ui/art/after
    python -I -B tools/ui_art/contact_sheets.py --out <dir> --tex <other texture dir> --full   # full colour

Sheets: menu_gilt, forge_iron, manuscript, hud_iron, culture_skins (the 13 skins), culture_parts, scaling (each
frame at 720p, 1080p and 2160p, and at sizes smaller than its corners), grounds (every tile repeated, so a seam
or a repeat would show) and pieces (every texture on its own, light and dark behind, so nothing is missed).
Deterministic: the same textures give the same sheets. Needs Pillow and numpy.
"""
from __future__ import annotations

import argparse
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui_compose as uc  # noqa: E402
from ui_compose import Sheet, hex_rgb  # noqa: E402

LOREM = ("The road from Hollowmere runs east along the river, past the old toll stone, and climbs to the pass "
         "before dusk. Carry a lantern; the ferryman does not wait.")
SHORT = "Fine goods, fair weight."
DARK_INK = hex_rgb("#2a1c10")
TAB_INK = hex_rgb("#f6ecd2")
CREAM = hex_rgb("#f2e6c8")


def note(sh: Sheet, x, y, s_, size=12):
    sh.text(x, y, s_, "label", size, (0.96, 0.94, 0.88), outline=2.2)


def button_row(sh: Sheet, pal: dict, x, y, prefix, w=148, h=40, gap=10, btn_ink=None, labels=True):
    states = [("", "Begin"), ("_hover", "Hover"), ("_pressed", "Pressed"), ("_disabled", "Disabled"),
              ("_primary", "Primary"), ("_primary_hover", "Primary lit")]
    for i, (suf, word) in enumerate(states):
        name = prefix + suf
        if not sh.art.has(name):
            continue
        bx = x + i * (w + gap)
        sh.panel(name, bx, y, w, h)
        ink = pal["primary_ink"] if "primary" in suf else (btn_ink or pal["ink"])
        a = 0.7 if suf == "_disabled" else 1.0
        if suf == "_disabled":
            ink = pal["muted"]
        if suf == "_pressed" and "primary" not in suf:
            ink = btn_ink or pal["ink"]
        sh.text(bx + w / 2, y + h / 2 - 0.5, word, "label", 16, ink, anchor="mm", alpha=a)


def card_and_link(sh: Sheet, mat: str, pal: dict, x, y, ink, muted, accent, lit):
    """The two kit pieces every material carries: the chosen card beside a plain one, and the text link."""
    for i, (nm, title) in enumerate(((mat + "/card", "Hollowmere"), (mat + "/card_selected", "Saltmere (chosen)"))):
        cx = x + i * 236
        if not sh.art.has(nm):
            note(sh, cx, y + 40, "missing: " + nm)
            continue
        x0, y0, x1, y1 = sh.panel(nm, cx, y, 220, 118)
        sh.text(x0 + 2, y0 + 2, title, "title", 20, accent if "selected" in nm else ink)
        sh.text(x0 + 2, y0 + 30, "A river town of ferrymen and smoke-houses.", "body", 16, ink, max_w=x1 - x0 - 4, line_h=20)
        sh.text(x0 + 2, y1 - 20, "Day 14, early spring", "italic", 16, muted)
    lx = x + 2 * 236 + 8
    for i, (nm, word, col) in enumerate(((mat + "/link", "Credits", ink), (mat + "/link_hover", "Play together", lit))):
        if not sh.art.has(nm):
            note(sh, lx, y + 14 + i * 44, "missing: " + nm)
            continue
        tw = sh.text_w(word, "title", 18) + 12
        sh.panel(nm, lx, y + 8 + i * 46, tw, 32)
        sh.text(lx + 6, y + 8 + i * 46 + 4, word, "title", 18, col)
    note(sh, x, y + 124, "card / card_selected / link / link_hover")


# ------------------------------------------------------------------------------------- sheets
def sheet_menu_gilt(art, s) -> Sheet:
    pal = uc.kit_palettes()["menu_gilt"]
    ink, muted, accent = pal["ink"], pal["muted"], pal["accent"]
    sh = Sheet(art, 1600, 900, s)
    # the settings window, as built: pennant tabs on a rod, label rows, slider, switch, plaques
    x0, y0, x1, y1 = sh.panel("menu_gilt/frame", 28, 24, 700, 470)
    sh.text(x0 + 4, y0 - 2, "Settings", "title", 30, accent)
    sh.panel("menu_gilt/rod", x0, y0 + 40, x1 - x0, 14)
    tabs = [("Display", "_active"), ("Audio", ""), ("Controls", "_hover"), ("Gameplay", ""), ("Access", "")]
    for i, (word, suf) in enumerate(tabs):
        tx = x0 + 14 + i * 118
        sh.panel("menu_gilt/pennant" + suf, tx, y0 + 48, 110, 46)
        sh.text(tx + 55, y0 + 48 + 16, word, "label", 14, TAB_INK, anchor="mm")
    ry = y0 + 112
    sh.text(x0 + 4, ry, "Window", "label", 13, accent)
    sh.text(x0 + 4, ry + 24, "Field of view", "body", 19, ink)
    sh.panel("menu_gilt/slider_groove", x0 + 300, ry + 30, 250, 12)
    sh.panel("menu_gilt/slider_fill", x0 + 300, ry + 30, 150, 12)
    sh.piece("menu_gilt/gem_ruby", x0 + 300 + 150 - 12, ry + 24)
    sh.text(x1 - 4, ry + 24, "85", "body", 19, muted, anchor="ra")
    sh.text(x0 + 4, ry + 62, "Vertical sync", "body", 19, ink)
    sh.piece("menu_gilt/switch_on", x0 + 300, ry + 60)
    sh.text(x0 + 366, ry + 62, "On", "body", 19, ink)
    sh.piece("menu_gilt/switch_off", x0 + 440, ry + 60)
    sh.text(x0 + 506, ry + 62, "Off", "body", 19, muted)
    rx0, ry0, rx1, ry1 = sh.panel("menu_gilt/recess", x0, ry + 104, x1 - x0, 92)
    sh.text(rx0, ry0, "Text size", "label", 13, accent)
    sh.text(rx0, ry0 + 20, LOREM, "body", 17, ink, max_w=rx1 - rx0, line_h=21)
    sh.text(x0 + 4, ry + 206, "Shadows soften at distance; the valley keeps sixty frames.", "italic", 17, muted)
    sh.panel("menu_gilt/plaque", x1 - 330, y1 - 44, 150, 42)
    sh.text(x1 - 255, y1 - 23.5, "Back", "label", 16, ink, anchor="mm")
    sh.panel("menu_gilt/plaque_primary", x1 - 164, y1 - 44, 160, 42)
    sh.text(x1 - 84, y1 - 23.5, "Apply", "label", 16, pal["primary_ink"], anchor="mm")
    note(sh, 30, 498, "menu_gilt/frame 700x470 + rod, pennants, slider, switches, recess, plaques")

    # small and tiny frames
    a0, b0, a1, b1 = sh.panel("menu_gilt/frame", 28, 524, 330, 190)
    sh.text(a0, b0 - 4, "Leave the valley?", "title", 24, accent)
    sh.text(a0, b0 + 30, "Your journey is saved at the last waystone.", "body", 17, ink, max_w=a1 - a0, line_h=21)
    sh.panel("menu_gilt/frame", 372, 524, 190, 120)
    sh.panel("menu_gilt/frame", 372, 654, 120, 60)
    note(sh, 30, 718, "frame 330x190, 190x120, 120x60 (under the corner size)")
    # leaf (page inside a gilt window)
    l0, m0, l1, m1 = sh.panel("menu_gilt/leaf", 574, 524, 300, 190)
    sh.text(l0, m0, "Letter of passage", "title", 20, DARK_INK)
    sh.text(l0, m0 + 28, LOREM, "body", 16, DARK_INK, max_w=l1 - l0, line_h=20)
    sh.piece("menu_gilt/wax_seal", l1 - 40, m1 - 42)
    note(sh, 576, 718, "menu_gilt/leaf + wax_seal")

    button_row(sh, pal, 28, 744, "menu_gilt/plaque")
    note(sh, 30, 790, "plaque: normal, hover, pressed, disabled, primary, primary_hover")

    # pause arch, lit and dark, with medallion, ribbon, chosen line
    for i, nm in enumerate(("menu_gilt/arch", "menu_gilt/arch_dark")):
        ax = 906 + i * 344
        sc = 0.82
        h = 836
        sh.put(uc.nine_slice(art, nm, 400 * sc, h * sc / sc * sc, s, scale=sc), ax, 28)
        cx = ax + 200 * sc
        sh.piece("menu_gilt/medallion", cx - 52 * 0.8, 28 + 78, 0.8)
        sh.panel("menu_gilt/ribbon", cx - 120, 28 + 168, 240, 38)
        sh.text(cx, 28 + 168 + 16, "The Living Valley", "title", 18, TAB_INK, anchor="mm")
        sh.text(cx, 28 + 222, "Day 14, early spring, dusk", "italic", 16, muted, anchor="mm")
        lines = ["Resume", "Journal", "Map", "Settings", "Save", "Load", "Quit to Title"]
        for j, word in enumerate(lines):
            ly = 28 + 262 + j * 44
            if j == 0:
                sh.panel("menu_gilt/line_glow", cx - 130, ly - 6, 260, 40)
                sh.piece("menu_gilt/laurel", cx - 130 - 4, ly + 3, 0.9, flip=True)
                sh.piece("menu_gilt/laurel", cx + 130 - 28, ly + 3, 0.9)
            sh.text(cx, ly + 14, word, "title", 22, pal["primary_ink"] if j == 0 else ink, anchor="mm")
    note(sh, 908, 872, "arch and arch_dark at 0.82 scale, 836 du column: medallion, ribbon, laurel, line_glow")

    return sh


def sheet_menu_gilt_parts(art, s) -> Sheet:
    pal = uc.kit_palettes()["menu_gilt"]
    ink, muted, accent = pal["ink"], pal["muted"], pal["accent"]
    sh = Sheet(art, 1600, 520, s)
    x0, y0, x1, y1 = sh.panel("menu_gilt/frame", 24, 20, 800, 470)
    sh.text(x0 + 4, y0 - 2, "Load Journey", "title", 30, accent)
    card_and_link(sh, "menu_gilt", pal, x0, y0 + 50, ink, muted, accent, pal["primary_ink"])
    px_ = x0
    for nm in ("gem_ruby", "gem_emerald", "gem_sapphire", "switch_on", "switch_off", "laurel", "wax_seal", "scroll_grabber"):
        sh.piece("menu_gilt/" + nm, px_, y0 + 212)
        px_ += art.size_du("menu_gilt/" + nm)[0] + 12
    sh.panel("menu_gilt/ribbon", x0, y0 + 270, 280, 38)
    sh.text(x0 + 140, y0 + 286, "Hollowmere", "title", 18, TAB_INK, anchor="mm")
    sh.panel("menu_gilt/rod", x0 + 300, y0 + 282, 300, 14)
    sh.panel("menu_gilt/line_glow", x0, y0 + 320, 300, 40)
    sh.text(x0 + 150, y0 + 340, "New Journey", "title", 22, pal["primary_ink"], anchor="mm")
    sh.panel("menu_gilt/slider_groove", x0 + 330, y0 + 334, 260, 12)
    sh.panel("menu_gilt/slider_fill", x0 + 330, y0 + 334, 120, 12)
    sh.piece("menu_gilt/medallion", x1 - 110, y0 + 190)
    note(sh, 26, 494, "menu_gilt kit pieces inside a frame")
    # the same pieces straight on the world (title screen plaques sit on the backdrop)
    for i, word in enumerate(("Continue", "New Journey", "Load Journey", "Settings", "Quit")):
        nm = "menu_gilt/plaque_primary" if i == 0 else "menu_gilt/plaque"
        sh.panel(nm, 880, 30 + i * 54, 300, 46)
        sh.text(880 + 150, 30 + i * 54 + 22.5, word, "label", 16, pal["primary_ink"] if i == 0 else ink, anchor="mm")
    card_and_link(sh, "menu_gilt", pal, 880, 330, ink, muted, accent, pal["primary_ink"])
    note(sh, 882, 302, "five title plaques on the world")
    for i, (w, h) in enumerate(((300, 46), (150, 40), (96, 34), (72, 28))):
        sh.panel("menu_gilt/plaque", 1210, 30 + i * 56, w, h)
    for i, (w, h) in enumerate(((260, 46), (150, 46), (96, 46), (64, 38))):
        sh.panel("menu_gilt/pennant_active" if i == 0 else "menu_gilt/pennant", 1210 + (0 if i < 2 else 170), 262 + (i % 2) * 54, w, h)
    return sh


def sheet_forge_iron(art, s) -> Sheet:
    pal = uc.kit_palettes()["forge_iron"]
    ink, muted, accent = pal["ink"], pal["muted"], pal["accent"]
    sh = Sheet(art, 1600, 900, s)
    # interaction card as built: 520 wide on the right; here at the left for the sheet
    x0, y0, x1, y1 = sh.panel("forge_iron/plate", 28, 24, 520, 620)
    sh.put(uc._resize(art.img("forge_iron/hearth_glow"), int(480 * s), int(240 * s)), 48, 24 + 620 - 252)
    sh.text(x0 + 2, y0 - 2, "The Smithy at Hollowmere", "title", 28, accent)
    sh.text(x0 + 2, y0 + 36, "Iron remembers the hand that worked it.", "italic", 17, muted)
    sh.text(x0 + 2, y0 + 70, LOREM, "body", 19, ink, max_w=x1 - x0 - 4, line_h=24)
    r0, s0, r1, s1 = sh.panel("forge_iron/recess", x0, y0 + 180, x1 - x0, 84)
    sh.text(r0, s0, "Forge heat", "label", 13, accent)
    sh.text(r0, s0 + 22, "Bright cherry; ready for the hammer.", "body", 17, ink)
    for i, (word, nm) in enumerate((("Work the bellows", "button_primary"), ("Temper a blade", "button"), ("Leave", "button"))):
        by = y0 + 284 + i * 52
        sh.panel("forge_iron/" + nm, x0, by, x1 - x0, 44)
        sh.text((x0 + x1) / 2, by + 21.5, word, "label", 16, pal["primary_ink"] if i == 0 else ink, anchor="mm")
    sh.text(x0 + 2, y1 - 22, "E to choose, Esc to step away", "italic", 16, muted)
    note(sh, 30, 650, "forge_iron/plate 520x620 + hearth_glow, recess, buttons")

    # crafting window fragment with tabs
    a0, b0, a1, b1 = sh.panel("forge_iron/plate", 574, 60, 640, 330)
    for i, (word, act) in enumerate((("Forge", True), ("Anvil", False), ("Whetstone", False))):
        tx = 600 + i * 136
        sh.panel("forge_iron/tab_active" if act else "forge_iron/tab", tx, 28, 128, 36)
        sh.text(tx + 64, 28 + 19, word, "label", 14, TAB_INK, anchor="mm")
    sh.text(a0 + 2, b0, "Forge and Anvil", "title", 28, accent)
    sh.text(a0 + 2, b0 + 40, LOREM, "body", 19, ink, max_w=a1 - a0 - 4, line_h=24)
    card_and_link(sh, "forge_iron", pal, a0, b0 + 122, ink, muted, accent, pal["primary_ink"])
    note(sh, 576, 394, "plate 640x330 + tabs, card, card_selected, link")

    sh.panel("forge_iron/plate", 1240, 60, 330, 190)
    sh.panel("forge_iron/plate", 1240, 262, 190, 120)
    sh.panel("forge_iron/plate", 1444, 262, 120, 60)
    note(sh, 1242, 394, "plate 330x190, 190x120, 120x60")

    button_row(sh, pal, 574, 430, "forge_iron/button")
    note(sh, 576, 476, "button: normal, hover, pressed, disabled, primary, primary_hover")
    for i, (w, h) in enumerate(((300, 46), (150, 40), (96, 34), (72, 28))):
        sh.panel("forge_iron/button", 574 + (0 if i == 0 else 320 + (i - 1) * 170), 506, w, h)
    card_and_link(sh, "forge_iron", pal, 574, 580, ink, muted, accent, pal["primary_ink"])
    note(sh, 576, 716, "the same pieces straight on the world")
    r0, s0, r1, s1 = sh.panel("forge_iron/recess", 574, 750, 420, 110)
    sh.text(r0, s0, "Recipe", "label", 13, accent)
    sh.text(r0, s0 + 22, "Two bars of bog iron, one of charcoal, an hour at the anvil.", "body", 17, ink, max_w=r1 - r0, line_h=21)
    sh.panel("forge_iron/recess", 1010, 750, 120, 60)
    sh.panel("forge_iron/recess", 1144, 750, 60, 60)
    return sh


def sheet_manuscript(art, s) -> Sheet:
    pal = uc.kit_palettes()["manuscript"]
    ink, muted, accent = pal["ink"], pal["muted"], pal["accent"]
    sh = Sheet(art, 1600, 900, s)
    c0, d0, c1, d1 = sh.panel("manuscript/cover", 24, 20, 1010, 640)
    x0, y0, x1, y1 = sh.panel("manuscript/page", c0 + 4, d0 + 34, 486, 566)
    for i, (word, act) in enumerate((("Journal", True), ("Chronicle", False), ("Map", False))):
        tx = c0 + 30 + i * 128
        sh.panel("manuscript/tab_active" if act else "manuscript/tab", tx, d0 + 2, 120, 36)
        sh.text(tx + 60, d0 + 2 + 19, word, "label", 14, DARK_INK, anchor="mm")
    sh.piece("manuscript/initial", x0, y0)
    sh.text(x0 + 30, y0 + 30, "T", "title", 44, hex_rgb("#f6e7b0"), anchor="mm")
    sh.text(x0 + 70, y0 + 2, "he Ferryman's Debt", "title", 26, ink)
    sh.text(x0 + 70, y0 + 36, "Hollowmere, day 14", "italic", 17, muted)
    used = sh.text(x0, y0 + 74, LOREM + " " + LOREM, "body", 19, ink, max_w=x1 - x0, line_h=24)
    sh.text(x0, y0 + 84 + used, "Tasks", "label", 13, accent)
    r0, s0, r1, s1 = sh.panel("manuscript/recess", x0, y0 + 106 + used, x1 - x0, 84)
    sh.text(r0, s0, "Find the toll stone east of the river.", "body", 17, ink)
    sh.text(r0, s0 + 24, "Speak with the ferryman before dusk.", "body", 17, muted)
    sh.panel("manuscript/button", x0, y1 - 44, 150, 42)
    sh.text(x0 + 75, y1 - 23.5, "Track", "label", 16, DARK_INK, anchor="mm")
    sh.panel("manuscript/button_primary", x0 + 162, y1 - 44, 170, 42)
    sh.text(x0 + 247, y1 - 23.5, "Set course", "label", 16, pal["primary_ink"], anchor="mm")
    l0, m0, l1, m1 = sh.panel("manuscript/leaf", c0 + 498, d0 + 34, c1 - c0 - 502, 566)
    sh.text(l0, m0, "Writs and rumours", "title", 24, ink)
    card_and_link(sh, "manuscript", pal, l0, m0 + 44, ink, muted, accent, accent)
    sh.text(l0, m0 + 200, LOREM, "body", 19, ink, max_w=l1 - l0, line_h=24)
    note(sh, 26, 664, "manuscript/cover 1010x640 holding page 486x566 (vine side) and leaf; tabs, initial, recess, buttons")

    sh.panel("manuscript/page", 1060, 20, 330, 190)
    sh.panel("manuscript/page", 1404, 20, 170, 120)
    sh.panel("manuscript/page", 1404, 150, 120, 60)
    sh.panel("manuscript/leaf", 1060, 224, 330, 150)
    sh.panel("manuscript/leaf", 1404, 224, 120, 60)
    sh.panel("manuscript/cover", 1060, 388, 330, 190)
    sh.panel("manuscript/cover", 1404, 388, 170, 120)
    sh.panel("manuscript/cover", 1404, 518, 100, 60)
    note(sh, 1062, 584, "page, leaf, cover at small sizes")

    button_row(sh, pal, 24, 700, "manuscript/button", btn_ink=DARK_INK)
    note(sh, 26, 746, "button: normal, hover, pressed, disabled, primary, primary_hover")
    card_and_link(sh, "manuscript", pal, 24, 770, ink, muted, accent, accent)
    r0, s0, r1, s1 = sh.panel("manuscript/recess", 1060, 620, 360, 100)
    sh.text(r0, s0, "Legend", "label", 13, accent)
    sh.text(r0, s0 + 22, "Roads in sepia, rivers in lapis, wards in red.", "body", 17, ink, max_w=r1 - r0, line_h=21)
    for i, (w, h) in enumerate(((300, 46), (150, 40), (96, 34))):
        sh.panel("manuscript/button", 1060 + (0 if i == 0 else 316 + (i - 1) * 164), 740, w, h)
    sh.piece("manuscript/initial", 1060, 800)
    sh.piece("manuscript/initial", 1130, 800, 0.6)
    return sh


def sheet_hud_iron(art, s) -> Sheet:
    pal = uc.kit_palettes()["hud_iron"]
    ink, muted, accent = pal["ink"], pal["muted"], pal["accent"]
    gilt = hex_rgb("#f0d48c")
    sh = Sheet(art, 1600, 900, s)
    # compass, place name with gilt flourishes
    sh.panel("hud_iron/compass_blade", 600, 32, 400, 28)
    for i, word in enumerate(("W", "NW", "N", "NE", "E")):
        sh.text(640 + i * 80, 40, word, "label", 13, gilt if word == "N" else ink, anchor="mt", outline=2.5)
    sh.piece("hud_iron/compass_notch", 792, 28)
    sh.panel("hud_iron/wash", 560, 70, 480, 74)
    sh.piece("hud_iron/flourish_gilt", 600, 96)
    sh.piece("hud_iron/flourish_gilt", 928, 96, flip=True)
    sh.text(800, 94, "Hollowmere", "title", 30, gilt, anchor="mt", outline=3.3)
    sh.text(800, 124, "river town, dusk", "italic", 16, ink, anchor="mt", outline=2.5)
    # target bar with horns and flourishes
    sh.panel("hud_iron/wash", 600, 160, 400, 66)
    sh.piece("hud_iron/flourish", 640, 168, 0.8)
    sh.piece("hud_iron/flourish", 902, 168, 0.8, flip=True)
    sh.text(800, 168, "Barrow Wight", "title", 18, ink, anchor="mt", outline=2.5)
    sh.piece("hud_iron/horn", 614, 190)
    sh.piece("hud_iron/horn", 946, 190, flip=True)
    sh.panel("hud_iron/bar_track", 650, 194, 300, 16)
    sh.put(uc.tint(uc._resize(art.img("hud_iron/bar_fill"), int(190 * s), int(6 * s)), hex_rgb("#c23a30")), 653.2, 199)
    # vitals: crest, three enamel bars with studs
    sh.piece("hud_iron/crest", 34, 780, 0.9)
    for i, (col, stud, w, fill) in enumerate((("#c23a30", "stud_heart", 250, 0.72), ("#6aa84a", "stud_chevron", 214, 0.5), ("#4f82c4", "stud_star", 214, 0.9))):
        by = 792 + i * 22
        sh.panel("hud_iron/bar_track", 112, by, w, 16)
        fw = (w - 3.2 - 17) * fill
        sh.put(uc.tint(uc._resize(art.img("hud_iron/bar_fill"), int(fw * s), int(6 * s)), hex_rgb(col)), 115.2, by + 5)
        sh.piece("hud_iron/" + stud, 96, by - 1)
    # weapon strip: sockets on a rail with icons and key caps
    sh.panel("hud_iron/rail", 1270, 842, 300, 8)
    icons = ["sword", "shield", "bow", "draught"]
    for i, ic in enumerate(icons):
        if i == 0:
            sh.piece("hud_iron/socket_active", 1268, 776)
            sh.piece("hud_iron/icon_" + ic, 1280, 788)
            kx, ky = 1292, 846
        else:
            sx = 1344 + (i - 1) * 60
            sh.piece("hud_iron/socket", sx, 796)
            sh.piece("hud_iron/icon_" + ic, sx + 7, 803, 0.8)
            kx, ky = sx + 14, 846
        sh.panel("hud_iron/keycap", kx, ky, 23, 21.3, scale=0.82)
        sh.text(kx + 11.5, ky + 10, str(i + 1), "label", 13, ink, anchor="mm")
    sh.text(1420, 770, "Hearth-forged sword", "label", 13, ink, anchor="mt", outline=2.5)
    # the other icons, studs, markers
    for i, ic in enumerate(("sword", "axe", "bow", "staff", "shield", "draught", "fist")):
        sh.piece("hud_iron/socket", 40 + i * 62, 40)
        sh.piece("hud_iron/icon_" + ic, 47 + i * 62, 47, 0.8)
    note(sh, 42, 96, "socket + the seven icons")
    for i, ic in enumerate(("sword", "axe", "bow", "staff", "shield", "draught", "fist")):
        sh.piece("hud_iron/icon_" + ic, 40 + i * 62, 120, 1.0)
    sh.piece("hud_iron/crosshair", 786, 430)
    sh.piece("hud_iron/lock_on", 900, 380)
    sh.piece("hud_iron/ring", 1180, 44)
    sh.piece("hud_iron/crest", 40, 190)
    sh.piece("hud_iron/socket_active", 120, 190)
    for i, st in enumerate(("stud_heart", "stud_chevron", "stud_star")):
        sh.piece("hud_iron/" + st, 210 + i * 30, 200, 1.0)
        sh.piece("hud_iron/" + st, 210 + i * 44, 230, 2.0)
    sh.piece("hud_iron/horn", 360, 196, 1.6)
    sh.piece("hud_iron/flourish", 40, 286, 1.4)
    sh.piece("hud_iron/flourish_gilt", 160, 286, 1.4)
    sh.piece("hud_iron/compass_notch", 290, 290, 1.6)
    sh.piece("hud_iron/ring", 340, 282, 1.6)
    sh.piece("hud_iron/lock_on", 400, 270, 1.6)
    sh.piece("hud_iron/crosshair", 486, 280, 1.6)
    sh.panel("hud_iron/keycap", 40, 340, 28, 26)
    sh.text(54, 352.5, "E", "label", 14, ink, anchor="mm")
    sh.panel("hud_iron/keycap", 78, 340, 64, 26)
    sh.text(110, 352.5, "Shift", "label", 14, ink, anchor="mm")
    sh.panel("hud_iron/keycap", 152, 334, 56, 52, scale=2.0)
    sh.panel("hud_iron/bar_track", 230, 344, 300, 16)
    hx = uc.nine_slice(art, "hud_iron/bar_fill", 180, 6, s, modulate=hex_rgb("#6aa84a"))
    sh.put(hx, 233.2, 349)
    note(sh, 42, 392, "pieces at 1x and larger")
    # toasts with ring sigil
    for i, (t, b) in enumerate((("Road to the pass", "The toll stone lies east of the river."), ("Journey saved", "Hollowmere waystone, dusk."))):
        ty = 40 + i * 92
        sh.panel("hud_iron/wash", 1168, ty, 400, 84)
        sh.piece("hud_iron/ring", 1190, ty + 28, 0.85)
        sh.text(1226, ty + 20, t, "label", 13, accent, outline=2.5)
        sh.text(1226, ty + 40, b, "body", 17, ink, outline=2.5)
    # arrival digest slate
    x0, y0, x1, y1 = sh.panel("hud_iron/slate", 1128, 250, 440, 230)
    sh.text(x0, y0, "Hollowmere", "title", 22, hex_rgb("#f1ecdc"))
    sh.text(x0, y0 + 32, "Market day. Smoked eel is cheap; lamp oil is dear. The ferry runs until dusk.", "body", 17, hex_rgb("#e4dfcf"), max_w=x1 - x0, line_h=22)
    sh.panel("hud_iron/slate", 1128, 492, 200, 110)
    sh.panel("hud_iron/slate", 1340, 492, 100, 60)
    note(sh, 1130, 610, "hud_iron/slate (arrival digest) 440x230, 200x110, 100x60")
    # bottom-centre stack: feedback line, caption pill, prompt
    sh.panel("hud_iron/wash", 660, 706, 280, 44)
    sh.text(800, 728, "Journey saved", "body", 17, ink, anchor="mm", outline=2.5)
    cw = sh.text_w("Merchant", "label", 12) + 10 + sh.text_w(SHORT, "body", 18) + 32 + 56
    cx = 800 - cw / 2
    sh.panel("hud_iron/caption_pill", cx, 767, cw, 37)
    sh.text(cx + 44, 786, "Merchant", "label", 12, accent, anchor="lm", outline=2.5)
    sh.text(cx + 44 + sh.text_w("Merchant", "label", 12) + 10, 785, SHORT, "body", 18, ink, anchor="lm", outline=2.5)
    sh.panel("hud_iron/wash", 690, 816, 220, 44)
    sh.panel("hud_iron/keycap", 716, 825, 28, 26)
    sh.text(730, 837.5, "E", "label", 14, ink, anchor="mm")
    sh.text(752, 838, "Read the waystone", "body", 17, ink, anchor="lm", outline=2.5)
    # hint card on a wash, with card/link pieces
    sh.panel("hud_iron/wash", 28, 560, 420, 150)
    sh.text(62, 584, "A lit lantern", "label", 13, accent, outline=2.5)
    sh.text(62, 606, "Hold the lantern high to read carved stones after dark.", "body", 17, ink, max_w=350, line_h=22, outline=2.5)
    card_and_link(sh, "hud_iron", pal, 470, 540, ink, muted, accent, pal["primary_ink"])
    return sh


def sheet_culture_skins(art, s) -> Sheet:
    ids = uc.skin_ids()
    cols, pw, ph = 4, 384, 286
    rows = (len(ids) + cols - 1) // cols
    sh = Sheet(art, cols * (pw + 12) + 20, rows * (ph + 14) + 16, s)
    for i, sid in enumerate(ids):
        sk = uc.load_skin(sid)
        x, y = 14 + (i % cols) * (pw + 12), 12 + (i // cols) * (ph + 14)
        sh.put(uc.culture_panel(art, sk, pw, ph, s, scav_seed=1), x, y)
        cx0, cy0, cx1 = x + 30, y + 30, x + pw - 30
        sh.text(cx0, cy0 - 4, sk["name"], sk["title_font"], 26, sk["ink"])
        sh.text(cx0, cy0 + 30, "%s, %s, %s" % (sk["group"], sk["material"], sk["frame"]), "label", 12, sk["label"])
        sh.text(cx0, cy0 + 50, "The road runs east along the river and climbs to the pass before dusk.", "body", 17, sk["ink"], max_w=cx1 - cx0, line_h=21)
        sh.text(cx0, cy0 + 96, "Carry a lantern; the ferryman does not wait.", "italic", 16, sk["muted"], max_w=cx1 - cx0, line_h=20)
        # recess with a bar, tabs, buttons
        rim = uc.relief_tint(sk["metal"], 0.8)
        sh.put(uc.nine_slice(art, "culture/recess", cx1 - cx0, 34, s, modulate=rim), cx0, cy0 + 122)
        sh.put(uc.nine_slice(art, "culture/bar_track", 150, 12, s, modulate=uc.relief_tint(sk["metal"])), cx0 + 10, cy0 + 133)
        sh.put(uc.nine_slice(art, "culture/bar_fill", 96, 12, s, modulate=uc.relief_tint(uc.lightened(sk["metal"], 0.15))), cx0 + 10, cy0 + 133)
        sh.text(cx0 + 172, cy0 + 139, "Standing", "body", 16, sk["ink"], anchor="lm")
        sh.put(uc.nine_slice(art, "culture/rule", cx1 - cx0, 6, s, modulate=uc.relief_tint(sk["metal"])), cx0, cy0 + 162)
        btn_ink, prim_ink = uc.culture_button_inks(sk)
        by = y + ph - 30 - 30
        sh.put(uc.culture_button(art, sk, 104, 30, s), cx0, by)
        sh.text(cx0 + 52, by + 14.5, "Barter", "label", 14, btn_ink, anchor="mm")
        sh.put(uc.culture_button(art, sk, 104, 30, s, primary=True), cx0 + 112, by)
        sh.text(cx0 + 164, by + 14.5, "Accept", "label", 14, prim_ink, anchor="mm")
        sh.put(uc.culture_tab(art, sk, 50, 26, s, active=True), cx1 - 104, by + 4)
        sh.text(cx1 - 79, by + 17, "I", "label", 13, sk["ink"], anchor="mm")
        sh.put(uc.culture_tab(art, sk, 50, 26, s), cx1 - 50, by + 4)
        sh.text(cx1 - 25, by + 17, "II", "label", 13, sk["muted"], anchor="mm")
    return sh


def sheet_scaling(art, s_unused) -> Sheet:
    """Each frame at 0.8, 1.2 and 2.4 px per du, then at sizes under its corner size."""
    frames = ["menu_gilt/frame", "forge_iron/plate", "manuscript/page", "manuscript/cover", "culture/frame_double_rule",
              "culture/frame_knotwork", "culture/frame_meander", "culture/frame_stitched", "culture/frame_iron"]
    w_du, h_du = 232, 150
    scales = (0.8, 1.2, 2.4)
    row_h = int(h_du * 2.4) + 26
    W = int(sum(w_du * k for k in scales)) + 16 * 4 + 520
    sh = Sheet(art, W, row_h * len(frames) + 16, 1.0)
    dark = uc.load_skin("neutral")
    for r, nm in enumerate(frames):
        y = 10 + r * row_h
        x = 12
        kw = {}
        if nm.startswith("culture/"):
            sk = uc.load_skin({"double_rule": "hearthfolk", "knotwork": "fjordfolk", "meander": "imperial",
                               "stitched": "hedgefolk", "iron": "dark"}[nm.split("frame_")[1]])
        for k in scales:
            if nm.startswith("culture/"):
                im = uc.culture_panel(art, sk, w_du, h_du, k)
            else:
                im = uc.nine_slice(art, nm, w_du, h_du, k)
            sh.put(im, x, y)
            x += int(w_du * k) + 16
        # under-corner sizes at 1080p
        for (w, h) in ((150, 96), (110, 70), (84, 48), (56, 34)):
            if nm.startswith("culture/"):
                im = uc.culture_panel(art, sk, w, h, 1.2)
            else:
                im = uc.nine_slice(art, nm, w, h, 1.2)
            sh.put(im, x, y)
            x += int(w * 1.2) + 12
        note(sh, 14, y + int(h_du * 2.4) + 4, nm + "  at 720p, 1080p, 2160p; then 150x96, 110x70, 84x48, 56x34 du at 1080p", 13)
    return sh


def sheet_grounds(art, s) -> Sheet:
    """Every tile repeated over 400 x 300 du (the tile is 256 du), so a seam or a repeat would show."""
    items = [("grounds/" + g, None) for g in ("velvet", "iron", "vellum", "plum_leather", "slate")]
    skin_for = {"vellum": "hearthfolk", "leather": "neutral", "plank": "fjordfolk", "slate": "dark", "plaster": "imperial",
                "weave": "clanfolk", "stone": "forgefolk", "ledger": "fenfolk"}
    items += [("detail/" + d, skin_for[d]) for d in uc.DETAIL_MATERIALS]
    cols, tw, th = 4, 400, 300
    rows = (len(items) + cols - 1) // cols
    sh = Sheet(art, cols * (tw + 10) + 10, rows * (th + 26) + 10, s)
    for i, (nm, sid) in enumerate(items):
        x, y = 10 + (i % cols) * (tw + 10), 8 + (i // cols) * (th + 26)
        if sid is None:
            tile = uc._resize(art.img(nm), int(round(256 * s)), int(round(256 * s)))
            im = Image.new("RGBA", (int(tw * s), int(th * s)))
            for ty in range(0, im.height, tile.height):
                for tx in range(0, im.width, tile.width):
                    im.paste(tile, (tx, ty))
            sh.put(im, x, y)
            note(sh, x + 2, y + th + 4, nm)
        else:
            sk = uc.load_skin(sid)
            is_dark = uc.godot_luminance(sk["ground"]) < 0.3
            sh.rect(x, y, tw, th, sk["ground"])
            tile = uc.tint(uc._resize(art.img(nm), int(round(256 * s)), int(round(256 * s))), (1, 1, 1, 0.5 if is_dark else 0.55))
            im = Image.new("RGBA", (int(tw * s), int(th * s)))
            for ty in range(0, im.height, tile.height):
                for tx in range(0, im.width, tile.width):
                    im.paste(tile, (tx, ty))
            sh.put(im, x, y)
            note(sh, x + 2, y + th + 4, "%s over %s ground" % (nm, sid))
    return sh


def sheet_pieces(art, s) -> Sheet:
    """Every texture on its own at 1080p, on a light and a dark strip, so none is missed."""
    names = [n for n in art.names() if not n.startswith(("grounds/", "detail/")) and n != "forge_iron/hearth_glow"]
    W = 1600
    x, y, row_h = 10, 10, 0
    places = []
    for n in names:
        w, h = art.size_du(n)
        if x + w + 10 > W:
            x, y, row_h = 10, y + row_h + 22, 0
        places.append((n, x, y))
        x += max(w, 40) + 12
        row_h = max(row_h, h)
    H = y + row_h + 30
    sh = Sheet(art, W, H, s)
    for n, px_, py_ in places:
        w, h = art.size_du(n)
        sh.rect(px_, py_, w, h / 2, (0.80, 0.78, 0.72), 0.55)
        sh.rect(px_, py_ + h / 2, w, h / 2, (0.06, 0.06, 0.07), 0.55)
        mod = uc.relief_tint(hex_rgb("#9a7632")) if n.startswith("culture/") else None
        sh.piece(n, px_, py_, modulate=mod)
    return sh


SHEETS = {
    "menu_gilt": sheet_menu_gilt, "menu_gilt_parts": sheet_menu_gilt_parts, "forge_iron": sheet_forge_iron,
    "manuscript": sheet_manuscript, "hud_iron": sheet_hud_iron, "culture_skins": sheet_culture_skins,
    "scaling": sheet_scaling, "grounds": sheet_grounds, "pieces": sheet_pieces,
}


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True, help="folder for the sheet PNGs")
    ap.add_argument("--tex", default=uc.TEX_DIR, help="texture folder holding ui_art.json")
    ap.add_argument("--only", default="", help="comma-separated sheet names")
    ap.add_argument("--scale", type=float, default=1.2, help="px per du (1.2 = 1080p)")
    ap.add_argument("--full", action="store_true", help="write full-colour PNGs instead of 256-colour ones")
    a = ap.parse_args(argv)
    art = uc.Art(a.tex)
    only = [s_ for s_ in a.only.split(",") if s_]
    for name, fn in SHEETS.items():
        if only and name not in only:
            continue
        sh = fn(art, a.scale)
        path = os.path.join(a.out, name + ".png")
        sh.save(path, quantize=not a.full)
        print("contact_sheets: %s %dx%d %d KB" % (path, sh.img.width, sh.img.height, os.path.getsize(path) // 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
