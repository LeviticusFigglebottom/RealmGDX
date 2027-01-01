"""The fourth three of the lords: the den mother, the bog hag and the naga oracle."""
from lord_kit import *                                              # noqa: F401,F403
from beast_kit import beast, beast_clips, claws, fangs          # noqa: F401
from monster_kit import skirt, staff
from monsters_beasts import SPECIES as BEASTS
from monsters_lords import end_of, leaves, lord_clips, own_shape
import copy

SPECIES = {}


def lord(f):
    SPECIES[f.__name__] = f
    return f


# ------------------------------------------------------------------ the den mother

@lord
def boss_den_mother():
    k = BEASTS["cave_bear"]()                                        # the cave bear's own bones and coat; what the years did to it is hers
    k.id, k.size = "boss_den_mother", 1.36
    k.doc = "The den mother: the oldest bear of the hill. One ear is gone, the hide on her brow and shoulder is all seams, and the shafts of three hunts stand broken off in her hump. She does not hunt you. She stands between you and what lies behind her, and she will not step aside."
    k.coats = {"mother": {}}
    k.colors.update({"coat": "#5b4636", "deep": "#33251c", "light": "#9c8468", "fur": "#6e5844", "points": "#2f221a", "muzzle": "#a48a6c", "scar": "#c09484", "scar_deep": "#6b3a34", "wood": "#7a6242", "wood_deep": "#4a3a28", "iron": "#5c5f62", "rust": "#7d4a2c", "rag": "#8c3b30", "eye": "#e0b468", "eye_lit": "#1a0f08", "maw": "#5a1f1e"})
    k.mat("wood", "matte", grain=.2)
    k.mat("iron", "metal", grain=.12)
    k.mat("rag", "cloth", grain=.1)
    ear = [q for q in k.parts if q["name"] == "ear_l"][0]             # the left one is whole, of the right there is a rim
    k.parts.remove(ear)
    x, y, z = ear["at"]
    k.parts += [dict(copy.deepcopy(ear), name="ear_whole", mirror=False, lopsided=True), dict(copy.deepcopy(ear), name="ear_stump", mirror=False, lopsided=True, bone="head", mat="skin", at=[-x, y, z], rot=[0, 0, 30], rings=[dict(q, s=v) for q, v in zip(ear["rings"][:2], (-.4, .45))])]
    # an old one's back: the hump stands higher, the shag hangs to the wrist
    k.along("hump2", "fur", "chest", [(-1.0, 0, 20.6, 2.4, 1.2), (4.0, 0, 22.9, 3.6, 2.2), (8.6, 0, 23.0, 3.4, 2.2), (12.2, 0, 20.8, 2.2, 1.2)], c=1.0)
    k.bone("mantle", [0, 18.6, 5.5], "chest")
    skirt(k, "mantle", "fur", "mantle", 18.6, 7.0, 4.9, 5.4, 5.5, 6.0, 5.6, 5.4, hem=.55)
    # what stands in it. The longest came last, and has a rag of its colours still
    for i, (x, y, z, dx, dz, n, w) in enumerate(((1.6, 22.2, 6.4, 3.6, -5.2, 9.5, .34), (-1.2, 23.4, 3.0, .6, -3.6, 5.0, .36), (-.6, 22.6, 8.2, -1.0, -5.6, 4.2, .32))):
        l = math.sqrt(dx * dx + dz * dz + n * n)
        q = lambda t: [x + dx * t, y + n * t, z + dz * t]            # noqa: E731
        k.tube("shaft%d" % i, "wood", "chest", [q(-.35) + [w, w], q(.5) + [w * .92, w * .92], q(1.0) + [w * .8, w * .8]], lopsided=True)
        k.tube("splinter%d" % i, "wood", "chest", [q(1.0) + [w * .7, w * .3], q(1.0 + 1.1 / l) + [.05, .05]], lopsided=True)
        k.block("wound%d" % i, "scar", "chest", q(-.02), (.9, .4, .9), c=.4, lopsided=True)
    k.tube("spearhead", "iron", "chest", [[.2, 20.6, 8.1, .5, .16], [-.9, 19.0, 9.2, .95, .18], [-1.6, 17.8, 10.0, .05, .05]], lopsided=True)
    k.block("binding", "rag", "chest", [1.6 + 3.6 * .62, 22.2 + 9.5 * .62, 6.4 - 5.2 * .62], (.52, .8, .52), rot=[-28, 0, -20], lopsided=True)
    k.tube("rag", "rag", "chest", [[3.9, 27.9, 3.0, .7, .08], [4.6, 26.2, 2.0, .9, .08], [4.7, 24.2, 1.6, .7, .06], [5.2, 22.6, .8, .25, .04]], lopsided=True, two_sided=True, loose=[0, .8])
    # seams: a claw across the face, one down the shoulder, a burn on the flank
    for x0 in (-2.3, -1.3, -.3):
        k.tint("scar", 1, ["head"], space="part", x=[x0, x0 + .5], z=[-.2 - x0 * .4, 6.6], y=[-.6, 9])
    for z0 in (3.4, 5.0, 6.6):
        k.tint("scar", .95, ["torso"], x=[3.0, 9], z=[z0, z0 + .6], y=[11, 19.5])
    k.tint("scar_deep", .6, ["torso"], x=[-9, -2], z=[-8, -3.5], y=[12, 18], spots={"scale": 1.3, "min": .48, "seed": 6})
    k.tint("light", .55, mats=["fur"], spots={"scale": 1.0, "min": .55, "seed": 4, "stretch": [1, .35, 1]})
    k.tint("light", .6, ["head", "neck"], n=[0, 1, 0], nmin=.2, spots={"scale": .9, "min": .5, "seed": 14})
    k.look = {"rim": .35, "eye_shine": 1.3}
    k.extra.update(grand=True, rolls=True)
    leaves(k, ["spearhead"], "chest", [-.9, 19.0, 9.2])
    k.clips = {}
    _den_clips(k)
    return k


def _den_clips(k):
    beast_clips(k, ("slam", "bite"), rest_curl=1.4)
    u, C = k.u, k.clips
    ears_up, ears_back = {"ear_l": [0, 0, 0]}, {"ear_l": [-62, 0, -26]}
    # she stands broad, the head below the hump: a wall with eyes in it
    carry = {"body": [0, 0, 0, 0, -.5 * u, 0], "neck1": [16, 0, 0], "neck2": [8, 0, 0], "head": [-20, 0, 0], "jaw": [6, 0, 0]}
    for n in ("stand", "walk", "run"):
        C[n]["pose"] = mix(C[n]["pose"], {b: v for b, v in carry.items() if b != "body"})
    guard = {"fore_l": [.9 * u, 0, .8 * u], "fore_r": [-.9 * u, 0, .2 * u], "hind_l": [.7 * u, 0, 0], "hind_r": [-.7 * u, 0, 0]}
    C["stand"]["pose"] = mix(C["stand"]["pose"], {"body": carry["body"]})
    C["stand"]["feet"] = dict(guard)
    s0 = dict(carry)

    def once(name, rows, cycle):
        k.once(name, rows, cycle)
    # PARRY: up on her hind legs, both arms high over him, the mouth open
    high = {"body": [-62, 0, 0, 0, 5.4 * u, -5.0 * u], "chest": [-6, 0, 0], "neck1": [26, 0, 0], "neck2": [20, 0, 0], "head": [22, 0, 0], "jaw": [36, 0, 0], "ear_l": [0, 0, 0]}
    hf = {"fore_l": [4.6 * u, 27.0 * u, -1.5 * u, 50], "fore_r": [-4.6 * u, 26.0 * u, -.5 * u, 50], "hind_l": [1.1 * u, 0, -.8 * u], "hind_r": [-1.1 * u, 0, -1.8 * u]}
    high1 = mix(high, {"body": [-3, 0, 0], "head": [-4, 0, 0]})
    low = {"body": [10, 0, 0, 0, -2.6 * u, 3.4 * u], "chest": [8, 0, 0], "neck1": [18, 0, 0], "neck2": [4, 0, 0], "head": [-24, 0, 0], "jaw": [32, 0, 0]}
    lf = {"fore_l": [1.2 * u, 0, 6.6 * u], "fore_r": [-1.2 * u, 0, 6.0 * u], "hind_l": [1.0 * u, 0, 1.6 * u], "hind_r": [-1.0 * u, 0, .8 * u]}
    once("rear", [(0, s0, guard), (.58, high, hf), (.82, high, hf), (1, high1, hf)], 1.2)
    once("strike", [(0, high1, hf), (LAND, low, lf), (.78, mix(low, {"head": [5, 0, 0]}), lf), (1, s0, guard)], .56)
    # NO PARRY: down on her chest, the forelegs spread as wide as they go and the claws up as high as her shoulder, so that they are seen past him who stands before her, her head low between them
    wide = {"body": [15, 0, 0, 0, -6.4 * u, .6 * u], "chest": [6, 0, 0], "neck1": [16, 0, 0], "neck2": [4, 0, 0], "head": [-20, 0, 0], "jaw": [26, 0, 0], "tail0": [0, 0, 0], **ears_back}
    wf = {"fore_l": [10.0 * u, 11.0 * u, 3.0 * u, 10], "fore_r": [-10.0 * u, 11.0 * u, 3.0 * u, 10], "hind_l": [5.4 * u, 0, 1.0 * u], "hind_r": [-5.4 * u, 0, 1.0 * u]}
    wide1 = mix(wide, {"body": [1, 0, 0, 0, -.4 * u, -1.0 * u]})
    rush = {"body": [6, 14, 0, 0, -4.0 * u, 7.0 * u], "chest": [6, 10, 0], "neck1": [18, -10, 0], "neck2": [4, -8, 0], "head": [-22, -8, 0], "jaw": [38, 0, 0], **ears_back}
    rf = {"fore_l": [4.0 * u, 3.0 * u, 10.0 * u, 20], "fore_r": [2.6 * u, 3.6 * u, 14.0 * u, 20], "hind_l": [1.6 * u, 0, 3.0 * u], "hind_r": [-1.6 * u, 0, 1.0 * u]}
    past = mix(rush, {"body": [0, 30, 0, 0, -.4 * u, 1.4 * u], "chest": [0, 10, 0], "head": [0, -20, 0]})
    pf = {"fore_l": [4.4 * u, 0, 8.0 * u], "fore_r": [6.4 * u, 0, 10.0 * u], "hind_l": [2.4 * u, 0, 3.0 * u], "hind_r": [-2.2 * u, 0, 1.0 * u]}
    once("rear2", [(0, s0, guard), (.58, wide, wf), (.82, wide, wf), (1, wide1, wf)], 1.1)
    once("strike2", [(0, wide1, wf), (LAND, rush, rf), (.72, past, pf), (1, s0, guard)], .62)
    # the false one: up she goes, and her ear lies back: then she drops flat
    lie = mix(high, {"body": [8, 0, 0, 0, 0, 0], "jaw": [-24, 0, 0]}, ears_back, {"body": [0, 14, -7], "chest": [0, 8, -8], "neck1": [8, 10, 0], "neck2": [8, 6, 6], "head": [-10, 0, 0]})
    lf1 = dict(hf, fore_l=[7.6 * u, 23.0 * u, -1.0 * u, 50], fore_r=[-1.6 * u, 12.0 * u, 3.5 * u, 40])      # one paw only is up; the other she keeps under her, to land on
    drop = {"body": [-20, -24, 0, 0, -1.0 * u, -2.0 * u], "chest": [0, 4, 0], "neck1": [22, 14, 0], "neck2": [10, 14, 0], "head": [-8, 8, 0], "jaw": [20, 0, 0], **ears_back}
    df = {"fore_l": [5.0 * u, 9.0 * u, 4.0 * u, 30], "fore_r": [-5.6 * u, 8.0 * u, 1.5 * u, 30], "hind_l": [2.4 * u, 0, -.8 * u], "hind_r": [-2.2 * u, 0, 0]}
    once("feint", [(0, s0, guard), (.37, lie, lf1), (.46, lie, lf1), (.60, drop, df), (.74, wide, wf), (.88, wide, wf), (1, wide1, wf)], 1.7)
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike2"}
    # the plain blow: a cuff with the right paw
    cock = {"body": [-4, 16, 4, 0, -.6 * u, -1.6 * u], "chest": [-4, 10, 0], "neck1": [10, -10, 0], "head": [-10, -14, 0], "jaw": [16, 0, 0]}
    cf = dict(guard, fore_r=[-3.4 * u, 7.0 * u, 1.0 * u, 40])
    cuff = {"body": [4, -16, -3, 0, -1.4 * u, 2.4 * u], "chest": [5, -14, 0], "neck1": [16, 14, 0], "head": [-16, 14, 0], "jaw": [28, 0, 0]}
    uf = {"fore_l": [1.2 * u, 0, 3.0 * u], "fore_r": [2.2 * u, 3.4 * u, 9.0 * u, 20], "hind_l": [.8 * u, 0, .8 * u], "hind_r": [-.8 * u, 0, -.6 * u]}
    once("blow", [(0, s0, guard), (.32, cock, cf), (.5, cock, cf), (.5 + LAND / 2, cuff, uf), (.86, cuff, dict(uf, fore_r=[1.4 * u, 0, 7.0 * u])), (1, s0, guard)], 1.2)
    once("hurt", [(0, s0, guard), (.35, {"body": [0, 0, 7, 0, -1.4 * u, -1.8 * u], "chest": [6, 0, 0], "neck1": [18, 22, 0], "neck2": [0, 10, 0], "head": [-4, 16, 14], "jaw": [32, 0, 0], **ears_back}, guard), (1, s0, guard)], .4)
    # staggered: she sits down, sways, looks behind her before she looks at you
    sit = {"body": [-28, 0, 6, 0, -5.4 * u, -2.6 * u], "chest": [10, 0, 0], "neck1": [30, 10, 0], "neck2": [14, 6, 0], "head": [10, 0, 12], "jaw": [26, 0, 0]}
    sf = {"fore_l": [1.8 * u, 0, 1.0 * u], "fore_r": [-1.8 * u, 0, 0], "hind_l": [3.0 * u, 0, 6.0 * u], "hind_r": [-3.0 * u, 0, 6.0 * u]}
    look = mix(sit, {"neck1": [-16, 46, 0], "neck2": [-10, 44, 0], "head": [-8, 34, -10], "jaw": [-14, 0, 0]})
    once("reel", [(0, s0, guard), (.14, {"body": [-12, 0, -8, 0, -1.0 * u, -2.6 * u], "neck1": [-14, -18, 0], "head": [-10, -10, -16], "jaw": [38, 0, 0]}, guard), (.34, sit, sf), (.52, look, sf), (.70, look, sf), (.80, sit, sf), (1, s0, guard)], 2.2)
    # seen: she steps before what is hers, lifts her head, and roars down at the floor
    roar0 = {"body": [-6, 0, 0, 0, .3 * u, -1.0 * u], "neck1": [-14, 0, 0], "neck2": [-8, 0, 0], "head": [14, 0, 0], "jaw": [6, 0, 0]}
    roar = {"body": [5, 0, 0, 0, -1.6 * u, 1.4 * u], "chest": [6, 0, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [-26, 0, 0], "jaw": [46, 0, 0], **ears_back}
    behind = mix(s0, {"body": [0, 14, 0], "neck1": [-14, 48, 0], "neck2": [-8, 46, 0], "head": [10, 34, 0]})
    rfeet = dict(guard, fore_l=[2.4 * u, 0, 2.0 * u], fore_r=[-2.4 * u, 0, 1.6 * u])
    once("signature", [(0, behind, guard), (.18, behind, guard), (.36, roar0, guard), (.50, roar, rfeet), (.64, mix(roar, {"neck1": [0, 12, 0], "head": [0, 10, 0]}), rfeet), (.78, mix(roar, {"neck1": [0, -12, 0], "head": [0, -10, 0]}), rfeet), (1, s0, guard)], 3.4)
    for n in ("feed", "idle", "fly"):
        C.pop(n, None)


@end_of("boss_den_mother")
def _before_the_nest(spec, clip, A):
    """She has come down across the way to her nest. The last thing she does is to lift her head and look for it."""
    A.drape(["neck1", "neck2", "head"], .52, .84, aside=80)                    # the head goes all the way down
    A.scene(2.4)
    n1, n2, hd = [A.last["pose"].get(b, [0, 0, 0])[:3] for b in ("neck1", "neck2", "head")]
    A.turn(.08, .40, {"neck1": [n1[0] - 10, n1[1] + 16, n1[2]], "neck2": [n2[0] - 8, n2[1] + 16, n2[2]], "head": [hd[0] - 6, hd[1] + 14, hd[2]]})
    A.turn_on(.60, .92, {"neck1": n1, "neck2": n2, "head": hd})


# ------------------------------------------------------------------ the bog hag

ROOTS = ((38, 1.0), (78, 1.12), (118, 1.05), (158, .9))                # headings of the roots on her left; the right ones are their images


@lord
def boss_bog_hag():
    from monsters_wild import hag_body
    from odd_kit import lift_arm, tentacle

    def extra(k, g):
        hy, hz, hw, hh, hd, hip = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"], g["hip"]
        for m, kd in (("weed", "hair"), ("reed", "matte"), ("root", "matte"), ("bronze", "metal"), ("drowned", "skin"), ("bog", "glow"), ("iron", "metal")):
            k.mat(m, kd)
        k.mat("bog", "glow", grain=.1, top=0, under=0, edge=0)
        # no feet: she stands on what grew out of her while she stood there
        k.parts = [q for q in k.parts if not q["name"].startswith(("leg_", "foot_", "toe", "nail", "shawl"))]
        hx, kn, ank = g["hx"], g["knee"], g["ank"]
        for i, (dx, dz) in enumerate(((0, 0), (.75, -.55), (-.5, -.7))):
            k.tube("leg_root%d_l" % i, "root", None, [[hx + dx * .4, hip, dz, .95 - .2 * i, .95 - .2 * i], [hx * 1.15 + dx, kn + 1.0, .6 + dz, .85 - .2 * i, .85 - .2 * i], [hx * 1.2 + dx * .8, ank + 1.6, -.2 + dz, .72 - .15 * i, .72 - .15 * i], [hx * 1.2 + dx * 1.6, .55, .5 + dz * 2.2, .75 - .15 * i, .5], [hx * 1.25 + dx * 2.4, .28, 3.0 + dz * 4.0, .22, .2]], bones=["leg_l0", "leg_l1", "leg_l1", "leg_l2", "leg_l2"])
        for h, s in ROOTS:
            for sd, sg in (("l", 1), ("r", -1)):
                a = math.radians(h * sg)
                tentacle(k, "root%d_%s" % (h, sd), (math.sin(a) * 1.5, hip - .5, math.cos(a) * 1.3), h * sg, 5, 3.7 * s, 1.0 * s, .22, "root", rise=0.0)
        # her cape of weed, and a crown of reeds that grew there
        skirt(k, "weedcape", "weed", "chest", g["sy"] + 1.8, hip - 1.5, 2.8, 2.2, 4.4, 3.4, g["fs"], .2, hem=.75, bone2="spine")
        for i in range(9):
            a = math.radians(-100 + 200 * i / 8)
            n = 1.9 + .8 * (i % 2) + .5 * math.cos(a)
            k.tube("reedcrown%d" % i, "reed", "head", [[math.sin(a) * hw * .95, hy + hh * .5, hz + math.cos(a) * hd * .8, .17, .17], [math.sin(a) * hw * 1.5, hy + hh * (.6 + n * .55), hz + math.cos(a) * hd * .6 - .3, .14, .14], [math.sin(a) * hw * 1.8, hy + hh * (.6 + n), hz + math.cos(a) * hd * .3 - .8, .04, .04]])
        # the bell, on a yoke of drift wood
        by, bz, R = g["sy"] + 1.4, g["fs"] - 6.6, 3.5
        for sg, sd in ((1, "l"), (-1, "r")):
            k.tube("yoke_%s" % sd, "wood", "chest", [[sg * 1.9, g["sy"] - 3.0, g["fs"] - 1.0, .4, .4], [sg * 2.2, by + 1.6, g["fs"] - 3.0, .42, .42], [sg * .3, by + 3.7, bz + .2, .36, .36]], lopsided=True)
        k.tube("yokebar", "wood", "chest", [[-1.9, by + 3.5, bz, .34, .34], [0, by + 3.8, bz, .42, .42], [2.1, by + 3.3, bz, .3, .3]], lopsided=True)
        k.bone("bell", [0, by + 3.4, bz], "chest")
        k.slices("bell", "bronze", "bell", [(by + 2.7, 0, bz, R * .36, R * .36), (by + 1.9, 0, bz, R * .62, R * .62), (by - .6, 0, bz, R * .72, R * .72), (by - 2.6, 0, bz, R * .86, R * .86), (by - 3.6, 0, bz, R * 1.08, R * 1.08), (by - 4.0, 0, bz, R * 1.1, R * 1.1)], c=R * .3, two_sided=True, caps=[True, False])
        for i, yy in enumerate((by + 1.5, by - 2.9)):
            k.slices("bellband%d" % i, "bronze", "bell", [(yy, 0, bz, R * (.70 if i == 0 else .94), R * (.70 if i == 0 else .94)), (yy - .45, 0, bz, R * (.72 if i == 0 else .98), R * (.72 if i == 0 else .98))], c=R * .3)
        k.block("bellring", "iron", "bell", [0, by + 3.2, bz], (.28, .6, .6), c=.12)
        # who sings in it
        k.bone("choir", [0, by - 1.0, bz], "bell")
        k.slices("choirlight", "bog", "choir", [(by - .8, 0, bz, .5, .5), (by - 1.8, 0, bz, 1.0, 1.0), (by - 2.9, 0, bz, .7, .7)], c=.3)
        for i, (a, n) in enumerate(((25, 2.7), (100, 2.0), (165, 3.0), (235, 2.3), (310, 1.8))):
            t = math.radians(a)
            x0, z0 = math.sin(t) * R * .55, bz + math.cos(t) * R * .55
            k.tube("choirarm%d" % i, "drowned", "choir", [[x0, by - 1.6, z0, .34, .34], [x0 * 1.1, by - 3.6, bz + (z0 - bz) * 1.1, .28, .28], [x0 * 1.35, by - 3.8 - n * .6, bz + (z0 - bz) * 1.35, .24, .24]], lopsided=True)
            for q in (-1, 0, 1):
                k.tube("choirfinger%d%d" % (i, q + 1), "drowned", "choir", [[x0 * 1.35 + q * .16, by - 3.7 - n * .6, bz + (z0 - bz) * 1.35, .11, .11], [x0 * 1.5 + q * .34, by - 4.5 - n * .6, bz + (z0 - bz) * 1.5, .05, .05]], lopsided=True)
        # the pole, and the light she stole to hang on it
        x, y, z = staff(k, "pole", length=28, back=.36, mat="root")
        k.slices("pole_lamp", "bog", "hand_r", [(y - 1.0, x, z - .8, .3, .3), (y - 1.8, x, z - .8, .8, .8), (y - 3.1, x, z - .8, .6, .6)], c=.2)
        for i in range(4):
            a = math.tau * i / 4 + .4
            k.tube("pole_cage%d" % i, "root", "hand_r", [[x + math.sin(a) * .2, y - .5, z - .8 + math.cos(a) * .2, .09, .09], [x + math.sin(a) * 1.0, y - 1.9, z - .8 + math.cos(a) * 1.0, .1, .1], [x + math.sin(a) * .4, y - 3.5, z - .8 + math.cos(a) * .4, .06, .06]], lopsided=True)
        k.tint("weed_deep", .7, ["weedcape"], spots={"scale": .8, "min": .5, "seed": 4, "stretch": [1, .25, 1]})
        k.tint("root_deep", .7, ["root*", "leg_root*", "pole_haft"], spots={"scale": .9, "min": .52, "seed": 8, "stretch": [.4, 1, 1]})
        k.tint("mud", .75, ["gown", "leg_*", "root*"], y=[0, 6], soft=5)
        k.tint("weed", .75, ["skull", "arm_*", "gown", "root*"], spots={"scale": .7, "min": .72, "seed": 14})
        k.tint("verdigris", .85, ["bell", "bellband*"], spots={"scale": 1.0, "min": .46, "seed": 21, "stretch": [1, .35, 1]})
        k.tint("bronze_deep", .7, ["bell"], spots={"scale": .8, "min": .62, "seed": 3})
    k = hag_body("boss_bog_hag", "The bog hag: she has stood in the one place so long that it grew into her, and now it walks for her. On her back hangs the bell of a drowned church, and the drowned are in it still. They sing when she moves. When they do not sing, look to your feet.",
                 {"skin": "#66754a", "deep": "#36422a", "light": "#93a06c", "hair": "#3f4a2c", "hair_deep": "#222a17", "cloth": "#36372a", "cloth_deep": "#1b1d14", "shawl": "#46492f", "shawl_deep": "#272a19", "weed": "#4f6230", "weed_deep": "#2b381a", "reed": "#9a8c52", "mud": "#2c2419",
                  "root": "#5a4a35", "root_deep": "#33291d", "bronze": "#6b5634", "bronze_deep": "#4f3b20", "verdigris": "#54786a", "drowned": "#a9b8a4", "bog": "#c6f07a", "iron": "#4c4b48", "eye": "#dff07a"}, extra, {"hag": {}}, fore=(2.9, 6.0), hip=.46, arm=.47)
    k.size = 1.72
    k.look = {"rim": .4, "eye_shine": 1.2, "glow_energy": 1.8}
    g = k.geo
    k.extra.update(grand=True)
    leaves(k, ["pole_lamp", "pole_cage*"], "hand_r", [-g["grip"][0], g["grip"][1] - 2, g["grip"][2] + 17.1])
    k.life["points"].setdefault("weapon_l", {"bone": "hand_l", "at": [r(g["grip"][0]), r(g["grip"][1]), r(g["grip"][2])]})
    k.parts = [q for q in k.parts if q["name"] != "gown_hem"]
    k.clips = {}
    _hag_clips(k, lift_arm)
    return k


def _hag_clips(k, lift_arm):
    u, P, H = k.u, Poser(k), 27.0
    names = list(k.arms_)

    def roots(l, r_=None, **one):
        """How the roots are held: one list of angles for the left four, one for the right; or a single one by its heading."""
        out = {}
        for n in names:
            v = one.get(n) or (l if n.endswith("_l") or r_ is None else r_)
            out.update(lift_arm(k, n, v))
        return out
    def plant(m, *which):
        """The roots' tips set on the ground, whatever she does over them: each gives at its second and third joint until it stands."""
        pose = m["pose"]
        for n in names:
            if which and not n.startswith(which):
                continue
            a = math.radians(k.arms_[n][0])
            ids = [P.names.index("%s_%d" % (n, j)) for j in range(5)]
            js = [np.array(P.mo.bones[i][2]) for i in ids]
            tip = js[4] + (js[4] - js[3]) * .9
            was = {j: list(pose["%s_%d" % (n, j)]) for j in (1, 2)}

            def low(d):
                for j, w in ((1, d), (2, d * .4)):
                    pose["%s_%d" % (n, j)] = [r(was[j][0] - w * math.cos(a), 2), was[j][1], r(was[j][2] + w * math.sin(a), 2)]
                M = P.M(pose, m.get("feet"))
                return float((M[ids[4]][:, :3] @ (tip - js[4]) / 16 + M[ids[4]][:, 3])[1]) * 16
            lo, hi = -80.0, 70.0
            for _ in range(12):
                mid = (lo + hi) / 2
                if low(mid) > .35:
                    hi = mid
                else:
                    lo = mid
            low((lo + hi) / 2)
        return m
    walk_ = roots((24, -46, -34, 16, 26))                              # knees above, tips on the ground
    ring = {"bell": [0, 0, 0], "choir": [0, 0, 0]}
    shut = {"choir": [0, 0, 0, 0, 3.4, 0]}
    gf = {"leg_l": [1.0, 0, 1.2], "leg_r": [-1.0, 0, -.8]}
    stand = {"pose": mix({"body": [4, 0, 0, 0, .4 * u, 0], "chest": [4, 0, 0], "head": [-8, 0, 0]}, walk_, ring), "feet": gf, "R": (-7.5, 10.4, 7.5), "L": (6.0, 12.5, 8.5), "blade": ((.04, .98, .12), (0, -.12, .98))}
    plant(stand)
    walk_ = {b: v for b, v in stand["pose"].items() if b.startswith("root")}
    crawl = []
    for i, n in enumerate(names):                                      # they walk by turns, each lifting as its neighbour sets down
        h, c = k.arms_[n]
        a = math.radians(h)
        at_ = r(i * .375 % 1.0, 3)
        crawl += [{"bone": n + "_0", "ch": "rx", "amp": r(-11 * math.cos(a), 1), "at": at_}, {"bone": n + "_0", "ch": "rz", "amp": r(11 * math.sin(a), 1), "at": at_}, {"bone": n + "_0", "ch": "ry", "amp": 9, "at": r((at_ + .25) % 1, 3)}]
    slow = [dict(o, amp=r(o["amp"] * .18, 2)) for o in crawl]
    toll = [{"bone": "bell", "ch": "rx", "amp": 5, "at": .1}, {"bone": "bell", "ch": "rz", "amp": 4, "at": .35}, {"bone": "choir", "ch": "ry", "amp": 14, "at": .2}]
    osc = [{"bone": "chest", "ch": "rx", "amp": 1.4, "at": .1}, {"bone": "head", "ch": "ry", "amp": 6, "at": .3}, {"bone": "head", "ch": "rz", "amp": 5, "at": .55}, {"bone": "jaw", "ch": "rx", "amp": 3, "k": 2}, {"bone": "sway", "ch": "rx", "amp": 1.5}] + toll
    lord_clips(k, P, stand, {q: v for q, v in stand.items() if q != "feet"}, osc + slow, 5.0, stride=1.1, run=2.0)
    for n, a in (("walk", 1.0), ("run", 1.5)):
        k.clips[n]["osc"] = [o for o in k.clips[n]["osc"] if not o["bone"].startswith("root")] + [dict(o, amp=r(o["amp"] * a, 1)) for o in crawl] + [dict(o, amp=o["amp"] * 2.2) for o in toll]
    s0 = dict(stand, t=0)
    end = dict(stand, t=1)
    # PARRY: the roots push her up to twice her height, pole and light above it all, and the bell swings out behind
    tall = roots((-16, -30, -26, -4, 12))
    high = {"pose": mix({"body": [-6, 0, 0, 0, 3.8 * u, -1.0 * u], "spine": [-10, 0, 0], "chest": [-18, 0, 0], "head": [22, 0, 0], "jaw": [24, 0, 0], "bell": [34, 0, 0]}, tall), "feet": {"leg_l": [1.0, 2.4 * u, .4], "leg_r": [-1.0, 2.4 * u, -.6]}, "R": (-5.0, 31.0, 4.0), "L": (8.5, 26.0, 5.0), "blade": ((.10, .42, .90), (0, -.90, .42))}
    plant(high)
    high1 = dict(high, pose=mix(high["pose"], {"body": [-2, 0, 0, 0, .3 * u, -.4 * u], "chest": [-3, 0, 0], "bell": [6, 0, 0]}))
    down = {"pose": mix({"body": [18, 0, 0, 0, -2.4 * u, 2.4 * u], "spine": [8, 0, 0], "chest": [10, 0, 0], "head": [-34, 0, 0], "jaw": [30, 0, 0], "bell": [-48, 0, 0]}, walk_), "feet": {"leg_l": [1.0, 0, 2.4], "leg_r": [-1.0, 0, 1.0]}, "R": (-3.0, 9.5, 14.0), "L": (8.5, 12.0, 8.0), "blade": ((.02, -.22, .97), (0, -.97, -.22))}
    plant(down)
    P.once("rear", [s0, dict(high, t=.58), dict(high, t=.82), dict(high1, t=1)], 1.15)
    P.once("strike", [dict(high1, t=0), dict(down, t=.30, R=(-4.0, 27.0, 13.0), blade=((.05, .45, .89), (0, -.89, .45))), dict(down, t=LAND + .03), dict(down, t=.76, pose=mix(down["pose"], {"bell": [70, 0, 0]})), end], .52)
    # NO PARRY: she lets herself down till her chin is at your belt, and four great roots stand off the ground on either side
    out_ = roots((40, -20, -8, 2, 8), (40, -20, -8, 2, 8), root38_l=(20, -30, -30, 10, 10), root38_r=(20, -30, -30, 10, 10), root158_l=(16, -40, -20, 10, 10), root158_r=(16, -40, -20, 10, 10))
    wide = {"pose": mix({"body": [16, 0, 0, 0, -5.4 * u, -.4 * u], "spine": [10, 0, 0], "chest": [10, 0, 0], "head": [-38, 0, 0], "jaw": [30, 0, 0], "bell": [-40, 0, 0]}, out_), "feet": {"leg_l": [2.4, 0, 1.0], "leg_r": [-2.4, 0, -1.0]}, "R": (-9.0, 10.0, 7.0), "L": (8.5, 8.0, 9.5), "blade": ((-.72, .36, .60), (.2, -.8, .5))}
    plant(wide, "root38", "root158")
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [1, 0, 0, 0, -.4 * u, 0], "bell": [6, 0, 0]}))
    whip = roots((14, -10, -8, 0, 4))
    lash = dict(wide, pose=mix({q: v for q, v in wide["pose"].items() if not q.startswith("root")}, {"body": [0, 88, 0], "head": [0, -50, 0], "bell": [0, 0, 40]}, whip), R=None, L=None, blade=None)
    lash2 = dict(lash, pose=mix({q: v for q, v in lash["pose"].items()}, {"body": [0, 74, 0], "head": [0, -18, 0]}))
    arms = lambda q: {b: v for b, v in q.items() if b.startswith(("upper_arm", "lower_arm", "hand"))}      # noqa: E731
    P.once("rear2", [s0, dict(wide, t=.58), dict(wide, t=.82), dict(wide1, t=1)], 1.1)
    held = arms(k.clips["rear2"]["keys"][-1]["pose"])
    turned = lambda m, a: {n: [r(v[0] * math.cos(math.radians(a)) + v[2] * math.sin(math.radians(a)), 2), v[1], r(-v[0] * math.sin(math.radians(a)) + v[2] * math.cos(math.radians(a)), 2)] for n, v in m.items()}      # noqa: E731
    P.once("strike2", [dict(wide1, t=0), dict(t=LAND, pose=mix(lash["pose"], held), feet=turned(wide["feet"], 88)), dict(t=.74, pose=mix(lash2["pose"], held), feet=turned(wide["feet"], 162)), dict(t=.80, pose=mix(lash2["pose"], held), feet=turned(wide["feet"], 162)), dict(stand, t=1, pose=mix(stand["pose"], {"body": [0, 360, 0]}))], .8)
    # the false one: down she goes and out go the roots, and nobody sings: the bell hangs dead, the hands have gone in.
    # Then the roots clap to the ground and throw her up, and it is the pole that comes
    mute = lambda m, *more: dict(m, pose=mix(m["pose"], {"jaw": [-24, 0, 0]}, shut, *more))      # noqa: E731
    P.once("feint", [s0, dict(mute(wide, {"bell": [30, 0, 0]}), t=.32), dict(mute(wide, {"bell": [30, 0, 0]}), t=.46), dict(mute(high, {"bell": [-20, 0, 0]}), t=.74), dict(high, t=.88), dict(high1, t=1)], 1.7)
    # ... and one sees it in her outline: the pole is not laid aside, but drawn back over her shoulder
    back_ = dict(mute(wide, {"bell": [30, 0, 0], "body": [-4, -8, 0], "chest": [-4, -10, 0], "head": [6, 16, 0]}), R=(-6.5, 13.0, 4.5), L=(3.0, 16.5, 3.0), blade=((.36, .84, -.40), (0, .43, .90)))
    own_shape(P, k, [dict(back_, t=.37), dict(back_, t=.46)], .74, dict(mute(high, {"bell": [-20, 0, 0]}), t=.74))
    k.extra["feint"] = {"turn": .46, "end": 1.0, "hit": "strike"}
    # LOOK AWAY: everything of her is drawn in and still. Only the light comes, at the end of the pole, slowly, to your face
    tight = {"pose": mix({"body": [2, 0, 0, 0, 1.0 * u, -.6 * u], "chest": [2, 0, 0], "head": [-2, 0, 0], "jaw": [-6, 0, 0]}, roots((26, -52, -30, 10, 16)), shut), "feet": gf, "R": (-3.5, 20.0, 8.0), "L": (4.0, 20.5, 8.5), "blade": ((.05, .97, .24), (0, -.24, .97))}
    plant(tight)
    shine = dict(tight, pose=mix(tight["pose"], {"body": [4, 0, 0, 0, 0, 1.0 * u], "jaw": [30, 0, 0], "bell": [20, 0, 0], "choir": [0, 0, 0, 0, -3.4, 0]}), R=(-3.0, 19.0, 12.5), L=(9.5, 21.0, 9.0), blade=((.10, .16, .98), (0, -.98, .16)))
    P.once("gaze", [s0, dict(tight, t=.26), dict(tight, t=.52), dict(shine, t=.72), dict(shine, t=.88), end], 2.1)
    # the plain blow: her nails
    cock = dict(stand, pose=mix(stand["pose"], {"body": [-2, 22, 0, 0, 0, -.8 * u], "chest": [-4, 16, 0], "head": [0, -32, 0], "jaw": [10, 0, 0], "bell": [0, 0, 16]}), L=(12.5, 19.0, 0.5))
    claw = dict(stand, pose=mix(stand["pose"], {"body": [8, -20, 0, 0, -1.2 * u, 1.8 * u], "chest": [6, -20, 0], "head": [-8, 34, 0], "jaw": [22, 0, 0], "bell": [0, 0, -30]}), L=(0.0, 12.0, 16.5))
    P.once("blow", [s0, dict(cock, t=.32), dict(cock, t=.5), dict(claw, t=.5 + LAND / 2), dict(claw, t=.86), end], 1.2)
    P.once("hurt", [s0, dict(stand, t=.35, pose=mix(stand["pose"], {"body": [-8, 12, 6, 0, -.6 * u, -1.2 * u], "chest": [-12, 10, 6], "head": [-12, -18, 14], "jaw": [30, 0, 0], "bell": [44, 0, 18]})), end], .4)
    # staggered: the roots let go, she sits down among them, the bell has her by the shoulders
    slack = roots((26, -16, -10, -4, 4))
    sunk = {"pose": mix({"body": [-14, 0, 4, 0, -7.0 * u, -1.2 * u], "spine": [-6, 0, 0], "chest": [-10, 0, 6], "head": [26, 0, 12], "jaw": [26, 0, 0], "bell": [26, 0, -10]}, slack), "feet": {"leg_l": [2.0, 0, 5.0], "leg_r": [-2.0, 0, 4.0]}, "R": (-10.0, 9.0, 4.5), "L": (9.0, 5.5, 2.5), "blade": ((-.35, .80, .48), (0, -.5, .8))}
    plant(sunk)
    P.once("reel", [s0, dict(stand, t=.14, pose=mix(stand["pose"], {"body": [-14, 0, -6, 0, 1.0 * u, -2.0 * u], "chest": [-12, 0, 0], "head": [-16, 0, -12], "jaw": [34, 0, 0], "bell": [50, 0, 0]})), dict(sunk, t=.36), dict(sunk, t=.55, pose=mix(sunk["pose"], {"head": [-16, 8, -18], "bell": [-20, 0, 24]})), dict(sunk, t=.74), end], 2.1)
    # at rest: one would take her for a stump with a bell on it
    stump = {"pose": mix({"body": [10, 0, 0, 0, -5.2 * u, 0], "spine": [12, 0, 0], "chest": [14, 0, 0], "head": [22, 0, 8], "bell": [-30, 0, 0]}, roots((30, -22, -14, -2, 6)), shut), "feet": {"leg_l": [1.4, 0, 2.0], "leg_r": [-1.4, 0, 1.0]}, "R": (-6.0, 9.5, 8.0), "L": (3.0, 7.5, 9.0), "blade": ((.10, .97, .22), (0, -.22, .97))}
    plant(stump)
    p, f = P.held(stump)
    k.loop("rest", p, [{"bone": "chest", "ch": "rx", "amp": .7}, {"bone": "reedcrown", "ch": "rx", "amp": 0}][:1], 7.0, feet=f)
    # seen: the hands come out of the bell first; then it rings, and she stands up under it
    wakes = dict(stump, pose=mix(stump["pose"], {"choir": [0, 40, 0, 0, -3.4, 0]}))
    P.once("signature", [dict(stump, t=0), dict(wakes, t=.20), dict(wakes, t=.32, pose=mix(wakes["pose"], {"bell": [28, 0, 0], "head": [-20, 0, 0]})), dict(high, t=.55), dict(high, t=.64, pose=mix(high["pose"], {"bell": [-60, 0, 0]})), dict(high, t=.74), end], 3.8)
    P.once("notice", [s0, dict(stand, t=.4, pose=mix(stand["pose"], {"head": [-10, 0, 14], "jaw": [24, 0, 0], "bell": [30, 0, 0]})), dict(stand, t=.7, pose=mix(stand["pose"], {"head": [-10, 0, -10], "jaw": [20, 0, 0], "bell": [-34, 0, 0]})), end], 1.4)
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


@end_of("boss_bog_hag")
def _the_bell_rings_once(spec, clip, A):
    """She goes down among her roots, and the bell is off its yoke at last. It rolls a little way, and rings once."""
    for n in [b for b in A.names if b.startswith("root") and b.endswith("_0")]:
        A.drape([n[:-1] + str(j) for j in range(5)], .35, .85, aside=80)
    A.drape(["sway"], .45, .85)
    A.scene(2.6)
    at_ = A.at("bell")
    f = A.flat(A.axis("chest", (-1, 0, 0)))
    s = np.array([f[2], 0, -f[0]])
    R = 3.6 * A.size / 16
    p, h0 = at_ * [1, 0, 1], math.atan2(f[0], f[2])
    path, n, turned, e0 = [(.06, None, None)], 16, math.radians(250), 0
    for i in range(n + 1):
        q = i / n
        e = 1 - (1 - q) ** 1.8
        a = h0 + 1.1 * e                                               # a bell is narrow at the one end: it goes round it
        if i:
            p = p + np.array([math.sin(a), 0, math.cos(a)]) * R * turned * (e - e0)
        e0 = e
        back = 9 * math.sin(max(0.0, q - .7) * 6.7 * math.pi) * (1 - q) * 3
        path.append((.20 + .72 * q, p + [0, R + .01, 0], dict(roll=-90 + math.degrees(turned) * e - back, lean=0, yaw=math.degrees(a), lying=1)))
    path.insert(1, (.13, lambda c, b=path[1]: (c + b[1]) / 2 + [0, R * .5, 0], dict(path[1][2])))
    A.roll("bell", path)


# ------------------------------------------------------------------ the naga oracle

EYES = ((2.9, 4.0, .62), (3.7, .6, .72), (2.7, -2.7, .56))             # the pairs on her hood: aside, over the eyes, how large


@lord
def boss_naga_oracle():
    from monsters_wild import SPECIES as WILD
    k = WILD["naga"]()
    k.id, k.size = "boss_naga_oracle", 1.3
    k.doc = "The naga oracle: she bound her own eyes the day they had shown her enough. Her hood kept its own. Three pairs of them stand open on it, they do not blink, and they look at what is about to happen. Where they look is where to be careful."
    k.coats = {"oracle": {}}
    k.colors.update({"skin": "#8d7757", "deep": "#574630", "light": "#b09a74", "scale": "#2a4046", "scale_deep": "#142228", "scale_light": "#4b6460", "worn": "#6f6a55", "belly": "#9c9276", "band": "#75613a", "band_deep": "#4a3d25", "silk": "#d8cfb8", "silk_deep": "#9a8f78", "hair": "#d9d2c0", "hair_deep": "#a39c88", "gem": "#8ff0dc", "eye": "#eafff2", "seer": "#9ff5de", "pupil": "#0a1c20", "lid": "#2a464e", "bind": "#efe6cf", "bind_deep": "#8f3a2f", "gold": "#94783f"})
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.parts = [q for q in k.parts if not q["name"].startswith(("hood", "diadem"))]
    k.paint = [q for q in k.paint if not any(str(p).startswith("hood") for p in q.get("parts", []))]
    k.mat("lid", "scale", "lid")
    k.mat("seer", "glow", "seer", grain=0, top=0, under=0, edge=0)
    k.mat("pupil", "matte", "pupil", grain=0)
    k.mat("bind", "cloth", "bind", grain=.08)
    # the hood stands on its own bones, one half to each side, and folds
    k.bone("hood_l", [.6, hy + .4, hz - 1.7], "head")
    k.bone("hood_r", [-.6, hy + .4, hz - 1.7], "head")
    for sd, sg in (("l", 1), ("r", -1)):
        for i, (dy, w, h) in enumerate(((7.0, 2.0, .9), (5.4, 3.9, 1.2), (3.2, 5.0, 1.25), (.9, 5.4, 1.25), (-1.5, 4.9, 1.25), (-3.8, 3.6, 1.2), (-5.9, 2.1, 1.0))):
            k.tube("hood%d_%s" % (i, sd), "scale", "hood_" + sd, [[sg * .1, hy + dy, hz - 1.7, h, .34], [sg * w * .55, hy + dy, hz - 1.55, h * 1.08, .24], [sg * w, hy + dy - .2, hz - .7, h * .9, .12]], up=[0, 0, 1], two_sided=True, lopsided=True)
        for i, (dy, w) in enumerate(((5.4, 3.9), (3.2, 5.0), (.9, 5.4), (-1.5, 4.9), (-3.8, 3.6))):         # ribs, and a gold edge to them
            k.tube("hoodrib%d_%s" % (i, sd), "belly", "hood_" + sd, [[sg * .5, hy + dy + .2, hz - 1.35, .18, .16], [sg * w * .6, hy + dy + .1, hz - 1.2, .14, .12], [sg * w * 1.02, hy + dy - .2, hz - .55, .05, .05]], lopsided=True)
            k.block("hoodstud%d_%s" % (i, sd), "gold", "hood_" + sd, [sg * w * 1.02, hy + dy - .2, hz - .6], (.24, .34, .24), c=.1, lopsided=True)
        for i, (x, dy, s) in enumerate(EYES):
            zz = hz - 1.15 + .35 * (x > 3)
            nm = "%d_%s" % (i, sd)
            k.block("seer" + nm, "seer", "hood_" + sd, [sg * x, hy + dy, zz], (s * 1.15, s * .72, .16), c=s * .42, lopsided=True)
            k.bone("look" + nm, [sg * x, hy + dy, zz], "hood_" + sd)
            k.block("pupil" + nm, "pupil", "look" + nm, [sg * x, hy + dy, zz + .16], (s * .30, s * .66, .08), c=s * .14, lopsided=True)
            k.bone("lid" + nm, [sg * x, hy + dy + s * .9, zz + .1], "hood_" + sd)
            k.block("lid" + nm, "lid", "lid" + nm, [sg * x, hy + dy, zz + .28], (s * 1.3, s * .86, .14), c=s * .45, lopsided=True)
            k.tube("brow" + nm, "gold", "hood_" + sd, [[sg * (x - s * 1.3), hy + dy + s * .35, zz + .2, .09, .1], [sg * x, hy + dy + s * 1.05, zz + .3, .13, .12], [sg * (x + s * 1.4), hy + dy + s * .2, zz + .3, .06, .06]], lopsided=True)
    k.tint("scale_deep", .6, ["hood0*", "hood1*", "hood2*", "hood3*", "hood4*", "hood5*", "hood6*"], spots={"scale": .8, "max": .28, "min": -1, "kind": "cells", "seed": 4})
    # scales, not stripes: the bands are broken by the dark edges of the scales and by pale ones, and worn where she lies on them
    k.tint("scale_light", .75, ["coil*"], spots={"scale": .7, "min": .66, "kind": "cells", "seed": 21})
    k.tint("band_deep", .8, ["coil*"], spots={"scale": .55, "max": .30, "min": -1, "kind": "cells", "seed": 33})
    k.tint("scale_deep", .75, ["coil*"], spots={"scale": 1.1, "min": .60, "seed": 27})
    k.tint("worn", .7, ["coil*"], y=[0, 2.4], soft=1.4, spots={"scale": .8, "min": .42, "seed": 35})
    k.tint("scale_light", .55, ["hood1*", "hood2*", "hood3*", "hood4*"], spots={"scale": .6, "min": .70, "kind": "cells", "seed": 9})
    # what she bound them with
    k.bone("blindfold", [0, hy + .1, hz], "head")
    k.slices("blindfold", "bind", "blindfold", [(hy + hh * .34, 0, hz - .05, hw * 1.13, hd * 1.10), (hy - hh * .16, 0, hz, hw * 1.15, hd * 1.13)], c=.5, two_sided=True, caps=[False, False])
    k.block("blindknot", "bind", "blindfold", [hw * 1.1, hy + .1, hz - .5], (.34, .4, .34), c=.12, lopsided=True)
    for i, (dx, n) in enumerate(((.25, 5.2), (.75, 3.8))):
        k.tube("blindtail%d" % i, "bind", "blindfold", [[hw * 1.15 + dx * .4, hy, hz - .5, .32, .07], [hw * 1.25 + dx, hy - n * .5, hz - .2 + dx * .3, .36, .06], [hw * 1.2 + dx * 1.2, hy - n, hz + .2, .22, .05]], lopsided=True, two_sided=True, loose=[0, .7])
    k.tint("bind_deep", .85, ["blindfold", "blindtail*"], spots={"scale": .7, "min": .66, "seed": 17})
    k.tint("bind_deep", .7, ["blindtail*"], y=[-99, r(hy - 3.0)], soft=1)
    # an old one: a crown of small bones, and an eye painted in the palm
    for i in range(7):
        a = (i - 3) * .42
        k.tube("crown%d" % i, "gold", "head", [[math.sin(a) * hw * 1.05, hy + hh * .55, hz - .2 + math.cos(a) * hd * 1.05, .22, .12], [math.sin(a) * hw * 1.25, hy + hh * (1.2 + .16 * (3 - abs(i - 3))), hz - .4 + math.cos(a) * hd * 1.1, .05, .05]])
    k.block("crowngem", "gem", "head", [0, hy + hh * .72, hz + hd * 1.1], (.22, .3, .1), rot=[0, 0, 45])
    # her coils have grown
    k.life["points"].setdefault("weapon_l", {"bone": "hand_l", "at": [r(g["grip"][0]), r(g["grip"][1]), r(g["grip"][2])]})
    k.look = {"rim": .4, "eye_shine": .9, "glow_energy": 1.7}
    k.extra.update(grand=True)
    leaves(k, ["crowngem"], "head", [0, hy + hh * .72, hz + hd * 1.1])
    k.clips = {}
    _oracle_clips(k)
    return k


def seers(open_=(1, 1, 1), look=((0, 0),) * 3):
    """The eyes of the hood: how far each pair is open, and where each looks (to its left, up)."""
    p = {}
    for i, (x, dy, s) in enumerate(EYES):
        for sd in "lr":
            p["lid%d_%s" % (i, sd)] = [r(-82 * open_[i], 1), 0, 0, 0, r(s * .35 * open_[i], 2), 0]
            p["look%d_%s" % (i, sd)] = [0, 0, 0, r(look[i][0] * s * .7, 2), r(look[i][1] * s * .3, 2), 0]
    return p


def _oracle_clips(k):
    u, P = k.u, Poser(k)
    T = ["tail%d" % i for i in range(8)]
    rest_y = {n: P.mo.bones[P.names.index(n)][2][1] for n in T}

    def down(m):
        """However high or low she holds herself, the coils lie on the ground."""
        pose = m["pose"]
        ends = [np.array([0, rest_y[b], P.mo.bones[P.names.index(b)][2][2]]) for b in T[1:]] + [np.array([0, .6, -57.0])]
        for i, n in enumerate(T):                                      # joint after joint, the next one is laid where the floor is
            v = (list(pose.get(n, [0, 0, 0])) + [0, 0, 0])[:3]
            b = P.names.index(n)
            arm = (ends[i] - np.array(P.mo.bones[b][2])) / 16

            def h(a):
                pose[n] = [r(a, 2), v[1], v[2]]
                M = P.M(pose)[b]
                return float((M[:, :3] @ arm + M[:, 3])[1]) * 16 - ends[i][1]
            best, step = 0.0, 16.0                                     # the nearest angle at which it lies; or as low as it will go
            for _ in range(6):
                best = min((best + step * q for q in range(-4, 5)), key=lambda a: (round(abs(h(a)), 2) + abs(a - v[0]) * .002, a))
                step /= 3.2
            h(best)
        return m
    hood = lambda v: {"hood_l": [0, r(v, 1), 0], "hood_r": [0, r(-v, 1), 0]}      # noqa: E731
    coil = {"tail2": [0, 34, 0], "tail3": [0, 40, 0], "tail4": [0, 44, 0], "tail5": [0, 46, 0], "tail6": [0, 44, 0], "tail7": [0, 40, 0]}
    stand = down({"pose": mix({"body": [0, 0, 0], "chest": [2, 0, 0], "head": [4, 0, 0]}, coil, hood(34), seers()), "R": (-7.0, 17.5, 6.0), "L": (5.5, 22.0, 6.0), "blade": ((-.10, -.45, .89), (0, -.89, -.45)), "palm": ((0, .95, .30), (1, 0, 0))})
    osc = [{"bone": "chest", "ch": "ry", "amp": 5, "at": .1}, {"bone": "spine", "ch": "rz", "amp": 4, "at": .35}, {"bone": "head", "ch": "ry", "amp": 6, "at": .5}, {"bone": "head", "ch": "rz", "amp": 5, "at": .2}, {"bone": "hood_l", "ch": "ry", "amp": 6, "at": .4}, {"bone": "hood_r", "ch": "ry", "amp": -6, "at": .4}]
    for i in range(3):                                                 # each pair looks about by itself
        for sd in "lr":
            osc.append({"bone": "look%d_%s" % (i, sd), "ch": "x", "amp": r(EYES[i][2] * .5, 2), "k": 1 + i % 2, "at": r(.33 * i, 2)})
    def between(a, b, q):
        """A pose on the way from the one to the other, its coils on the floor."""
        A_, B_ = a["pose"], b["pose"]
        six = lambda v: (list(v) + [0] * 6)[:6]                        # noqa: E731
        m = {"pose": {n: [r(x + (y - x) * q, 3) for x, y in zip(six(A_.get(n, [0])), six(B_.get(n, [0])))] for n in sorted(set(A_) | set(B_))}}
        return down({"pose": {n: v if any(v[3:]) else v[:3] for n, v in m["pose"].items()}})
    pose, _ = P.held(stand)
    k.loop("stand", pose, osc + [{"bones": T[3:], "ch": "ry", "amp": 4, "at": .2}], 5.6)
    S = {"tail1": [0, 14, 0], "tail2": [0, 26, 0], "tail3": [0, 14, 0], "tail4": [0, -24, 0], "tail5": [0, -34, 0], "tail6": [0, 10, 0], "tail7": [0, 26, 0]}
    for n, lean, st, a in (("walk", 8, 1.7, 13), ("run", 20, 3.0, 18)):
        q, _ = P.held(down({"pose": mix({"body": [lean * .5, 0, 0, 0, -.8 * u, 0], "chest": [lean * .5, 0, 0], "head": [-lean, 0, 0]}, S, hood(56), seers()), "R": (-8.0, 18.0, 5.0), "L": (7.0, 20.0, 5.5), "blade": stand["blade"]}))
        k.loop(n, q, [{"bone": b, "ch": "ry", "amp": a, "at": r(.14 * i, 2)} for i, b in enumerate(T[1:])] + [{"bone": "chest", "ch": "ry", "amp": -8}, {"bone": "head", "ch": "ry", "amp": 6}, {"bone": "body", "ch": "x", "amp": .8, "at": .2}], 1.3 if n == "walk" else .9, stride=st)
    s0, end = dict(stand, t=0), dict(stand, t=1)
    # PARRY: she draws herself up out of her coils, the hood wide open behind her, the blade over it
    up_ = ((0, -1),) * 3
    high = down({"pose": mix({"body": [-6, 0, 0, 0, 4.2 * u, -1.0 * u], "spine": [-4, 0, 0], "chest": [-10, -8, 0], "head": [18, 6, 0], "jaw": [16, 0, 0]}, coil, hood(0), seers(look=up_)), "R": (-4.5, 40.0, 0.5), "L": (8.5, 27.0, 5.0), "blade": ((.30, .62, -.72), (0, .75, .65)), "palm": ((.3, .3, .9), (0, 1, 0))})
    high1 = dict(high, pose=mix(high["pose"], {"chest": [-4, -4, 0], "spine": [-2, 0, 0]}))
    cut = down({"pose": mix({"body": [22, 6, 0, 0, -2.6 * u, 3.4 * u], "spine": [12, 0, 0], "chest": [14, 14, 0], "head": [-34, -14, 0], "jaw": [24, 0, 0]}, coil, hood(14), seers(look=up_)), "R": (-1.0, 11.0, 19.0), "L": (9.0, 20.0, -2.0), "blade": ((.06, -.40, .91), (0, -.91, -.40))})
    P.once("rear", [s0, dict(high, t=.58), dict(high, t=.82), dict(high1, t=1)], 1.0)
    P.once("strike", [dict(high1, t=0), dict(cut, t=.30, R=(-3.0, 34.0, 15.0), blade=((.08, .55, .83), (0, -.83, .55))), dict(cut, t=LAND + .02), dict(cut, t=.76), end], .46)
    # NO PARRY: the hood shuts, she sinks to the ground, her arms go out one way and the tail runs out long on the other
    aside = ((1.4, -.4),) * 3
    line = {"tail0": [0, -26, 0], "tail1": [0, -34, 0], "tail2": [0, -26, 0], "tail3": [0, -4, 0], "tail4": [0, 4, 0], "tail5": [0, 6, 0], "tail6": [0, 8, 0], "tail7": [0, 8, 0]}
    rise = {"tail4": [-7, 4, 0], "tail5": [-7, 6, 0], "tail6": [-6, 8, 0], "tail7": [-5, 8, 0]}
    wide = down({"pose": mix({"body": [18, 0, 0, 0, -6.6 * u, -.6 * u], "spine": [12, 0, 6], "chest": [12, 0, 10], "head": [-38, 0, -10], "jaw": [18, 0, 0]}, line, hood(76), seers(look=aside)), "R": (-15.5, 13.5, 3.5), "L": (13.0, 15.0, 4.0), "blade": ((-.97, .20, .10), (.1, 0, 1)), "palm": ((.9, 0, .4), (0, 1, 0))})
    wide["pose"] = mix(wide["pose"], {n: [-v[0], 0, 0] for n, v in rise.items()})
    wide1 = dict(wide, pose=mix(wide["pose"], {"body": [0, 5, 0, 0, -.3 * u, 0]}))
    P.once("rear2", [s0, dict(wide, t=.58), dict(wide, t=.82), dict(wide1, t=1)], 1.05)
    held = {b: v for b, v in k.clips["rear2"]["keys"][-1]["pose"].items() if b.startswith(("upper_arm", "lower_arm", "hand"))}
    round_ = lambda yaw, b=0: mix({n: v for n, v in wide["pose"].items() if n != "body"}, held, {"body": [18, yaw, 0, 0, r(-6.0 * u, 2), 0], "tail1": [0, b, 0], "tail2": [0, b, 0]})      # noqa: E731
    P.once("strike2", [dict(wide1, t=0), dict(t=.24, pose=round_(-24, 8)), dict(t=LAND, pose=round_(-150, 22)), dict(t=.76, pose=round_(-262, 12)), dict(stand, t=1, pose=mix(stand["pose"], {"body": [0, -360, 0]}))], .8)
    # the false one: up she goes, the hood flies open, and one pair of eyes, the middle one, looks where the tail will be
    tell = ((0, -1), (1.05, -.3), (0, -1))
    lie = dict(high, pose=mix({q: v for q, v in high["pose"].items() if not q.startswith("look")}, {b: v for b, v in seers(look=tell).items() if b.startswith("look")}, {"jaw": [-12, 0, 0]}))
    fall = down({"pose": mix({"body": [4, 0, 0, 0, 0, -.6 * u], "chest": [0, 0, 6], "head": [-8, 0, -6]}, line, hood(34), seers(look=tell)), "R": (-13.0, 28.0, 2.0), "L": (11.0, 22.0, 4.0), "blade": ((-.70, .60, -.30), (0, .4, .9))})
    P.once("feint", [s0, dict(lie, t=.30), dict(lie, t=.45), dict(fall, t=.58), dict(wide, t=.74), dict(wide, t=.88), dict(wide1, t=1)], 1.6)
    # ... and one sees it in her outline: she hangs over to the one side, for the weight of the tail that comes on the other
    lie = down(dict(lie, pose=mix(lie["pose"], {"spine": [4, 0, -21], "chest": [4, 6, -4], "head": [-4, 0, 18]}), R=(-10.4, 32.0, 2.6), L=(11.0, 22.6, 6.0), blade=((-.60, .75, -.26), (0, .3, .95))))
    own_shape(P, k, [dict(lie, t=.36), dict(lie, t=.45)], .58, dict(fall, t=.58))
    k.extra["feint"] = {"turn": .45, "end": 1.0, "hit": "strike2"}
    # LOOK AWAY: arms down and open, the hood spread to its last rib, all six eyes shut; and then they open on you, all at once
    calm = down({"pose": mix({"body": [-2, 0, 0, 0, 2.4 * u, 0], "chest": [-6, 0, 0], "head": [10, 0, 0]}, coil, hood(6), seers((0, 0, 0))), "R": (-9.0, 15.0, 4.0), "L": (9.0, 15.0, 4.0), "blade": ((-.35, -.90, .25), (0, -.27, -.96)), "palm": ((.2, -.9, .3), (0, .3, .95))})
    here_ = ((0, 0),) * 3
    see = dict(calm, pose=mix({q: v for q, v in calm["pose"].items() if not q.startswith(("lid", "hood"))}, seers((1.12, 1.12, 1.12), here_), hood(-6), {"head": [8, 0, 0], "chest": [4, 0, 0], "body": [2, 0, 0, 0, .8 * u, 1.0 * u]}))
    P.once("gaze", [s0, dict(calm, t=.24), dict(calm, t=.62), dict(see, t=.68), dict(see, t=.86), end], 2.2)
    # the plain blow: the flat of the blade, from her left
    cock = down({"pose": mix({"body": [0, 20, 0, 0, 0, -.8 * u], "chest": [0, 26, 0], "head": [2, -40, 0]}, coil, hood(50), seers()), "R": (5.0, 24.0, 8.0), "L": (8.0, 22.0, 3.0), "blade": ((.86, .20, -.46), (.4, 0, .9))})
    slash = down({"pose": mix({"body": [20, -16, 0, 0, -4.0 * u, 3.4 * u], "spine": [8, 0, 0], "chest": [10, -20, 0], "head": [-26, 34, 0], "jaw": [10, 0, 0]}, coil, hood(36), seers()), "R": (-6.5, 13.0, 15.5), "L": (7.5, 20.0, 1.0), "blade": ((-.34, -.16, .93), (-.93, 0, -.34))})
    P.once("blow", [s0, dict(cock, t=.32), dict(cock, t=.5), dict(slash, t=.5 + LAND / 2), dict(slash, t=.86), end], 1.1)
    winced = dict(stand, pose=mix({q: v for q, v in stand["pose"].items() if not q.startswith("lid")}, {b: v for b, v in seers((.3, .1, .3)).items() if b.startswith("lid")}, {"body": [-8, 10, 6, 0, 0, -1.0 * u], "chest": [-12, 12, 8], "head": [-10, -20, 14], "jaw": [26, 0, 0], "hood_l": [0, 40, 0], "hood_r": [0, -40, 0]}))
    P.once("hurt", [s0, dict(winced, t=.35), end], .38)
    # staggered: she folds over her own coils, a hand to the bandage, and the eyes cannot agree where to look
    lost = seers((1, .5, 1), ((-1.4, 1), (1.2, -1), (.2, 1.2)))
    fold_ = down({"pose": mix({"body": [30, 0, 8, 0, -7.0 * u, 0], "spine": [16, 0, 0], "chest": [16, 0, 6], "head": [6, 0, 12], "jaw": [22, 0, 0]}, coil, hood(64), lost), "R": (-8.5, 7.0, 13.5), "L": (2.0, 20.5, 14.5), "blade": ((-.60, -.10, .79), (0, -1, 0))})
    lost2 = {b: v for b, v in seers((.6, 1, .6), ((1.4, -1), (-1.4, 1), (-1, -.5))).items()}
    P.once("reel", [s0, dict(winced, t=.13), dict(fold_, t=.34), dict(fold_, t=.52, pose=mix({q: v for q, v in fold_["pose"].items() if not q.startswith(("lid", "look"))}, lost2, {"head": [-6, 0, -16]})), dict(fold_, t=.74), end], 2.0)
    # at rest she sits among her coils with her hands in her lap; the eyes sleep by turns
    sit = down({"pose": mix({"body": [0, 0, 0, 0, -5.0 * u, 0], "head": [14, 0, 0]}, coil, hood(72), seers((0, 1, 0))), "R": (-4.5, 13.0, 7.5), "L": (4.5, 13.0, 7.5), "blade": ((-.80, -.10, .59), (0, -1, 0)), "palm": ((0, .3, .95), (0, .95, -.3))})
    q, _ = P.held(sit)
    k.loop("rest", q, [{"bone": "chest", "ch": "rx", "amp": 1.4}, {"bone": "head", "ch": "ry", "amp": 3}], 6.0)
    # seen: she does not turn her head. The eyes do, pair by pair; then the hood opens
    a1 = dict(sit, pose=mix({q: v for q, v in sit["pose"].items() if not q.startswith("lid")}, {b: v for b, v in seers((1, 1, 0)).items() if b.startswith("lid")}))
    a2 = dict(sit, pose=mix({q: v for q, v in sit["pose"].items() if not q.startswith("lid")}, {b: v for b, v in seers((1, 1, 1)).items() if b.startswith("lid")}))
    P.once("signature", [dict(sit, t=0), dict(a1, t=.14), dict(a2, t=.26), dict(a2, t=.36), dict(high, t=.60, R=(-9.0, 26.0, 6.0), blade=stand["blade"]), dict(high, t=.78, R=(-9.0, 26.0, 6.0), blade=stand["blade"]), end], 3.6)
    P.once("notice", [s0, dict(calm, t=.4, pose=mix({q: v for q, v in calm["pose"].items() if not q.startswith("lid")}, {b: v for b, v in seers().items() if b.startswith("lid")})), end], 1.2)
    # she looks into the water: folded down over her own coils, both hands at its edge, the blade laid flat beside her, the hood let down over
    # it like a tent, and all six eyes on what is under there. And up out of it, and the eyes on him
    bent = down({"pose": mix({"body": [38, 0, 0, 0, -9.0 * u, 3.0 * u], "spine": [24, 0, 0], "chest": [24, 0, 0], "head": [16, 0, 0]}, coil, hood(20), seers((.7, 1, .7), ((0, -1.2), (0, -1.2), (0, -1.2)))), "R": (-9.0, 3.2, 20.0), "L": (8.0, 3.0, 21.0), "blade": ((-.55, .02, .83), (0, -1, 0)), "palm": ((-.3, 0, .95), (0, -1, 0))})
    q, _ = P.held(bent)
    k.loop("bends", q, [{"bone": "chest", "ch": "rx", "amp": 1.2}, {"bone": "head", "ch": "ry", "amp": 9, "at": .1}, {"bone": "head", "ch": "rz", "amp": 4, "at": .35}, {"bone": "hood_l", "ch": "ry", "amp": 4, "at": .4}, {"bone": "hood_r", "ch": "ry", "amp": -4, "at": .4}, {"bone": "tail7", "ch": "ry", "amp": 8, "at": .2}], 6.0)
    b0 = dict(bent, pose=dict(bent["pose"]))
    lifts = dict(bent, pose=mix({q: v for q, v in bent["pose"].items() if not q.startswith(("lid", "look", "hood"))}, seers((1.12, 1.12, 1.12), here_), hood(30), {"head": [-44, 0, 0]}))
    stares = dict(see, R=(-9.5, 20.0, 5.0), L=(9.0, 15.0, 7.0), blade=stand["blade"])
    P.once("rises", [dict(b0, t=0), dict(lifts, t=.20), dict(lifts, t=.34), dict(stares, t=.60), dict(stares, t=.84), end], 1.9)
    for n in ("rear", "strike", "rear2", "feint", "gaze", "reel", "signature", "notice", "rises"):
        rows = k.clips[n]["keys"]
        out = [rows[0]]
        for a, b in zip(rows, rows[1:]):
            far = sum(abs(p1 - p0) for t in T for p0, p1 in zip(a["pose"].get(t, [0] * 3), b["pose"].get(t, [0] * 3)))
            for q in ((.25, .5, .75) if far > 70 else (.5,) if far > 12 else ()):
                e = q * q * (3 - 2 * q)
                out.append(dict(between(a, b, e), t=r(a["t"] + (b["t"] - a["t"]) * q, 4)))
            out.append(b)
        k.clips[n]["keys"] = out
    k.once("dead", [(0, k.clips["stand"]["pose"]), (1, {"body": [84, 0, 0, 0, -12, 0]})], 1.0)
    k.reach_bad = P.bad


@end_of("boss_naga_oracle")
def _the_eyes_close(spec, clip, A):
    """The eyes on the hood close, two and two, the middle ones last. Then the bandage slips, and her own were shut all the time."""
    n = len(clip["keys"]) - 1
    for i, q in enumerate(clip["keys"]):
        for b, v in seers().items():
            q["pose"][b] = list(v)
    A.last = clip["keys"][-1]
    A.scene(3.0)
    when = (.10, .52, .30)
    for u, q in A.keys:
        o = [1 - max(0.0, min(1.0, (u - t) / .13)) for t in when]
        for b, v in seers(o, ((0, 0), (0, 0), (0, 0))).items():
            q["pose"][b] = v
        w = max(0.0, min(1.0, (u - .72) / .16))
        w = w * w * (3 - 2 * w)
        q["pose"]["blindfold"] = [r(-9 * w, 1), 0, r(13 * w, 1), 0, r(-1.7 * w, 2), r(.25 * w, 2)]
