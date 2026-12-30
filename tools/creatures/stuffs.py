"""What each family is made of, and how much of it moves of itself (round two, 2026-12-22): no two families alike.

After its maker has cut a monster, dress() gives its mats a kind the shader knows (creature_body.gdshaderinc), rounds the
parts that should be flesh and not carpentry (`smooth`), and frees the ends of what hangs (`loose`: [root, tip] in the
order of the part's rings; the end further from the joint it hangs from is the free one)."""
import fnmatch

import moments
import pymodel as pm

np = pm.np
CLOTHS = ("rag", "robe", "cloth", "shawl", "cloak", "tunic", "coat", "livery", "kirtle", "shift", "gown", "shirt", "cape", "net", "sash", "hide")

# any monster: what hangs, hangs loose. (part globs, how free its tip is)
HANGS = [
    (("cloak", "*cloak", "cape", "shawl", "shroud", "weedcape", "wolfskin", "burnous*", "mantle"), .75), (("gown", "robe", "kirtle", "shift", "shirt", "coatbody", "longcoat", "tabard", "netting"), .4),
    (("loin", "kilt", "loinfur", "skirt*"), .6), (("*_sleeve_*", "noose_end", "sash*", "cord", "chain*", "censer_link*", "cuff_link*", "staff_cord*", "staff_charm*", "belt_pouch"), .55),
    (("banner_flag",), .95), (("hair", "lock*", "tress_l", "beard*", "mane*", "ivy", "weed", "weed*", "sedge", "trail*", "braid_l", "plait"), .55), (("tail_lock*", "forelock", "tailtuft", "tuft*", "hat_plume", "*_plume", "cap_tail"), .6),
    (("shag*", "belly_shag", "ruff", "scruff", "hackles", "crest", "moss*", "mosship", "turf*", "haunch_l", "cuff_l", "gaiter_l", "flank", "rump"), .4),
]

# id (glob, | between) -> mats: {mat: kind}; smooth: [(globs, n)]; loose: [(globs, tip)] or (globs, [root, tip]); look
FAMILY = [
    # the dead that are not all here: long cloth under water, no legs to it, light where it is seen edge on
    ("restless_ghost|echo_spirit|shard_wraith", dict(mats={"rag": "veil", "skin": "veil", "hair": "veil", "crystal": "crystal", "glass": "crystal"},
        smooth=[(("gown", "gown_sleeve_*", "torso", "arm_*", "skull", "hood", "neck", "cheek_*"), 2)], loose=[(("gown", "gown_sleeve_*"), .97), (("hood", "hair"), .6), (("torso",), .3), (("sliver*", "shard*"), .5)], look={"stirring": 1.35})),
    # little lights: all flicker
    ("will_o_wisp|arcane_wisp", dict(mats={"flame": "flame", "mote": "flame"}, smooth=[(("core",), 3), (("tongue*", "ray*"), 2)], loose=[(("tongue*", "ray*"), .8), (("mote*",), [.5, .5]), (("trail*",), [.7, .95])], look={"stirring": 1.4, "glow_energy": 1.9})),
    ("arcane_wisp", dict(look={"glow_energy": 1.0})),
    # slime: one skin over whatever it ate
    ("ooze", dict(mats={"skin": "slime"}, smooth=[(("dome", "lobe*", "skirtslime"), 4), (("eatenskull",), 2)], loose=[(("dome",), [.55, .95]), (("lobe*",), [.8, .8]), (("skirtslime",), [.2, .5])], look={"stirring": 1.7})),
    ("giant_leech", dict(mats={"skin": "chitin", "belly": "chitin"}, smooth=[(("trunk", "snout", "lip", "petal*", "sucker"), 3)])),
    ("kraken_spawn", dict(mats={"skin": "chitin"}, smooth=[(("headmass", "mantle"), 3), (("arm*", "sidefin_*"), 2)], loose=[(("sidefin_*",), .6)])),
    # elements: made of the thing itself
    ("fire_elemental", dict(mats={"flame": "flame", "claw": "flame"}, smooth=[(("lick*", "funnel*", "skirtfire*", "throat"), 2)], loose=[(("lick*", "skirtfire*"), .95), (("funnel*",), .5)], look={"stirring": 1.3, "glow_energy": 2.0})),
    ("flood_spirit", dict(mats={"skin": "water", "foam": "water", "weed": "hair", "hair": "hair"}, smooth=[(("torso", "arm_*", "neck", "skull", "column", "veil", "pour_*"), 3)], loose=[(("column", "veil", "pour_*"), .7), (("torso", "arm_*"), [.2, .3]), (("reed*",), .5)])),
    ("wind_elemental", dict(mats={"air": "air", "skin": "air"}, smooth=[(("whirl*_r*", "torso", "arm_*", "skull", "neck"), 2)], loose=[(("whirl*_r*",), [.4, .7]), (("hair*",), .9), (("whirl*_leaf*",), [.9, .9])], look={"stirring": 1.8})),
    ("djinn", dict(mats={"smoke": "veil", "sash": "cloth", "gem": "ember"}, smooth=[(("torso", "arm_*", "neck", "skull", "smoke*", "ramhorn_*"), 2)], loose=[(("smoke*",), .8), (("plume*", "beard*"), .6)])),
    # stone and glass: nothing in them bends
    ("crystal_golem", dict(mats={"crystal": "crystal", "core": "ember"})),
    ("obsidian_golem", dict(mats={"glass": "crystal", "fire": "ember"})),
    # serpents and wyrms: one curve from lip to tail
    ("giant_serpent|sea_serpent|frost_wyrm|naga", dict(mats={"skin": "scale", "belly": "scale", "scale": "scale", "ice": "crystal", "fin": "membrane", "silk": "cloth"}, smooth=[(("trunk", "coil", "coil*", "hood*"), 3), (("skull", "jaw"), 2)], loose=[(("crest*", "frill*", "hood*"), .4)])),
    ("sand_wyrm", dict(mats={"skin": "leather", "horn": "chitin"}, smooth=[(("trunk", "snout", "lip", "petal*"), 2)])),
    ("magma_wyrm", dict(mats={"skin": "leather", "plate": "crystal", "glowin": "ember", "belly": "ember", "maw": "ember"}, smooth=[(("trunk",), 2)])),
    ("pike_monster", dict(mats={"skin": "scale", "belly": "scale", "fin": "membrane"}, smooth=[(("trunk", "skull"), 3)], loose=[(("dorsal", "anal", "pect_*", "pelv_*", "caud*"), .6)])),
    # drakes: scale that light runs over, wings that light comes through, a fire that is blown on
    ("*_drake|canyon_wyvern", dict(mats={"coat": "scale", "ear": "scale", "paw": "scale", "membrane": "membrane", "glowin": "ember", "crystal": "crystal", "scute": "chitin"}, smooth=[(("torso", "neck", "tail"), 3), (("head", "chin", "fore_*", "hind_*", "wingarm_*", "wingfore_*"), 2)], loose=[(("web_*",), [.35, .8]), (("fin*", "tailfin", "whisker_*"), .6)])),
    ("bone_dragon", dict(mats={"membrane": "membrane", "ghost": "ember"}, smooth=[(("head",), 2)], loose=[(("web_*",), [.4, .95])])),
    ("crocodile|swamp_croc|basilisk", dict(mats={"coat": "scale", "ear": "scale", "paw": "scale", "scute": "chitin", "comb": "membrane"}, smooth=[(("torso", "neck", "tail"), 2)])),
    # insects: lacquer and glass
    ("charcoal_outlaws", dict(mats={"leaf": "leaf", "leaf_old": "leaf"}, loose=[(("cape_leaf*", "shoulder_leaf*", "straw_leaf*"), .35), (("barkhat_beard*",), .7)])),
    ("giant_scorpion", dict(mats={"shell": "chitin", "leg": "chitin", "claw": "chitin", "young": "chitin"}, smooth=[(("palm_*", "fing_*", "nip_*", "ring*", "bulb", "sting", "shield", "l?a_*", "l?b_*", "l?c_*", "arma_*", "armb_*", "chel_*", "tub?", "kid*"), 3), (("plate*", "bed"), 2)], loose=[(("grass*",), .5)])),
    ("giant_termite|wasp_queen", dict(mats={"shell": "chitin", "helm": "chitin", "leg": "chitin", "sting": "chitin", "jaw": "chitin", "wing": "membrane"}, smooth=[(("thorax", "abdomen*", "skull"), 3)], loose=[(("wing*",), .7)], look={"stirring": 1.5})),
    ("gloom_moth", dict(mats={"wing": "membrane", "lampspot": "ember"}, smooth=[(("trunkb", "skull"), 2)], loose=[(("wing*_l", "wing*_r"), .5), (("comb*", "feeler*"), .6), (("collar",), .6)])),
    ("ettercap", dict(mats={"skin": "chitin", "claw": "chitin", "fang": "chitin"}, smooth=[(("sac", "torso"), 3), (("limb*", "skull"), 2)], loose=[(("bristle*",), .5)])),
    # green things: leaves that shake and shed, bark, moss that hangs
    ("leshy|green_man|rot_hulk|woodwose", dict(mats={"leaf": "leaf", "leafb": "leaf", "bloom": "leaf", "moss": "hair", "fungus": "leaf"}, loose=[(("leaf*", "antleaf*", "spray*", "blossom*", "wreath*"), [.55, .95]), (("beard", "ivy", "mossback", "mosship"), .8)])),
    ("vine_horror", dict(mats={"skin": "coat", "petal": "leaf", "leaf": "leaf"}, smooth=[(("run*", "coil*"), 2), (("lobe*",), 2)], loose=[(("lf*",), [.6, .95]), (("lobe*",), .4)])),
    ("myconid|shrieker", dict(mats={"cap": "coat", "gill": "leaf"}, smooth=[(("cap", "upper", "lower", "stalk", "torso", "bud*", "pup*", "face"), 3)], loose=[(("capgill", "ring"), .4)])),
    ("scarecrow_thing", dict(mats={"coat": "cloth", "lamp": "ember"}, loose=[(("ruff", "straw*"), .7), (("coatbody", "coat_sleeve_*", "breeches_*"), .8)], look={"stirring": 1.3})),
    # feather
    ("harpy|siren|griffin|roc|thunderbird", dict(mats={"feather": "leaf", "spark": "ember"}, smooth=[(("torso", "neck", "head"), 2)], loose=[(("prim*", "sec*", "tert*", "tailf*"), .3), (("collar", "breast", "crest*", "tuft"), .4)])),
    ("bat_swarm", dict(mats={"skin": "membrane"}, loose=[(("f*w*",), .4)])),
    # dogs that are smoke at the edges
    ("black_dog", dict(mats={"fur": "veil", "lamp": "ember"}, smooth=[(("torso", "neck"), 2)], loose=[(("tail", "hackles", "smoke*"), .7)], look={"stirring": 1.9})),
    ("hyena_spirit|moor_hound", dict(mats={"lamp": "ember"}, smooth=[(("torso", "neck"), 2)], loose=[(("tail", "hackles", "shag"), .8)])),
    ("cave_bear|lion|were_jaguar|dire_boar|werewolf|mammoth_revenant|carrion_hound|blight_hound|giant_rat|kelpie|marsh_kelpie", dict(smooth=[(("torso", "neck", "breast", "hump"), 2)], loose=[(("mane*", "shag*", "ruff", "crest", "bristle*", "lock*", "weed*"), .6)], mats={"glowin": "ember"})),
    # trolls and giants: their hides hang on them
    ("*_troll|*_giant|yeti|wendigo", dict(smooth=[(("skull", "nose", "cheek_*"), 2)], loose=[(("beard", "hair", "mantle", "mane"), .6)])),
    ("lich|plague_lord|barrow_wight|draugr|mummy|drowned_dead|ice_wight", dict(mats={"soul": "ember", "sore": "ember", "ice": "crystal", "robe": "cloth"}, loose=[(("robe", "cloak", "trail*", "kilt", "shirt", "coatbody"), .85), (("spike*",), 0)])),
    ("ash_ghoul", dict(mats={"ember": "ember"}, loose=[(("crack*",), [.3, .7])])),
    ("huldra|nixie|hag|bog_hag|pixie_swarm|centaur_band", dict(mats={"wing": "membrane", "leaf": "leaf", "petal": "leaf", "bloom": "leaf", "bog": "ember"}, smooth=[(("skull", "neck", "torso", "tail"), 2)], loose=[(("wing*",), .7), (("petal*", "leaf*", "sprig*"), .7), (("tress_*",), .5)])),
]


SHEDS = {"leshy": "#7d9a35", "green_man": "#5f8f34", "rot_hulk": "#6f6a2e", "vine_horror": "#4f7f36", "woodwose": "#7c8a44"}      # leaves, and their colour as they fall


def _hits(name, globs):
    return any(fnmatch.fnmatchcase(name, g) for g in globs)


def _free_end(mesh, name, bone_at):
    """+1 when the last ring is the free end, -1 when the first is."""
    st = [s for s in mesh.strips if s["part"] == name]
    if not st:
        return 1
    st = max(st, key=lambda s: s["along"][-1])
    a, b = (st["a"][0] + st["b"][0]) * .5, (st["a"][-1] + st["b"][-1]) * .5
    j = bone_at[st["bone"][0]] if np.linalg.norm(a - bone_at[st["bone"][0]]) < np.linalg.norm(b - bone_at[st["bone"][-1]]) else bone_at[st["bone"][-1]]
    return 1 if np.linalg.norm(b - j) >= np.linalg.norm(a - j) else -1


def ease(spec):
    """What it does once begins and ends in the way it stands: a wind-up from a blank pose snapped a serpent straight."""
    clips = spec["clips"]
    stand = clips.get("stand", {})
    pose, feet = stand.get("pose", {}), stand.get("feet", {})
    if "hot" in spec:                                     # the Warden's are written whole
        return
    for n, ends in (("rear", (0,)), ("rear2", (0,)), ("strike", (-1,)), ("strike2", (-1,)), ("hurt", (0, -1)), ("notice", (0, -1)), ("dead", (0,))):
        ks = clips.get(n, {}).get("keys")
        for i in ends if ks else ():
            own = ks[i].get("pose", {})
            ks[i]["pose"] = dict({b: list(v) for b, v in pose.items()}, **{b: v for b, v in own.items() if b not in pose or any(abs(x) > .01 for x in v[:3]) and n == "dead"})
            if feet:
                ks[i]["feet"] = {l: list(v) for l, v in feet.items()}


def dress(spec):
    sid = spec["id"]
    mats, parts = spec["mats"], spec["parts"]
    fam = [f for pat, f in FAMILY if any(fnmatch.fnmatchcase(sid, p) for p in pat.split("|"))]
    for m, d in mats.items():                             # clothes are clothes on everybody
        if m in CLOTHS and d.get("kind", "matte") == "matte" and m != "hide":
            d["kind"] = "cloth"
    rules = [(g, t) for g, t in HANGS]
    for f in fam:
        for m, k in f.get("mats", {}).items():
            if m in mats:
                mats[m]["kind"] = k
        for globs, n in f.get("smooth", []):
            for p in parts:
                if _hits(p["name"], globs):
                    p["smooth"] = n
        rules += f.get("loose", [])
        if f.get("look"):
            spec["look"] = dict(spec.get("look", {}), **f["look"])
    if sid == "ooze":                                     # rounded, its underside hangs lower where it has spread
        spec["sinks"] = True                              # and when it dies it lets go of its shape and soaks away
        ks = spec["clips"]["dead"]["keys"]
        for key, dy in zip(ks[-3:], (-1.5, -7.0, -19.0)):
            b = list(key.setdefault("pose", {}).get("body", [0, 0, 0]))
            key["pose"]["body"] = b[:3] + [0, dy, 0]
        for c in ("rest",):
            q = spec["clips"][c]
            for key in q.get("keys", [q])[-2:]:
                b = list(key.setdefault("pose", {}).get("body", [0, 0, 0]))
                b += [0] * (6 - len(b))
                b[4] += 1.2
                key["pose"]["body"] = b
    if sid in SHEDS:
        spec["sheds"] = SHEDS[sid]
    ease(spec)
    mesh = pm.Mesh(spec)
    if "hot" not in spec:
        moments.give(spec, {b[0] for b in mesh.bones})
    at = [b[2] for b in mesh.bones]
    for p in parts:
        if "hot" in spec and p["name"] == "crest":         # a crest of gilt, not of hair
            p.pop("loose", None)
            continue
        for globs, tip in rules:                          # the last rule that names it wins
            if not _hits(p["name"], globs):
                continue
            if isinstance(tip, list):
                p["loose"] = list(tip)
            elif tip == 0:
                p.pop("loose", None)
            else:
                p["loose"] = [0.0, tip] if "tube" in p or _free_end(mesh, p["name"], at) > 0 else [tip, 0.0]
    return spec
