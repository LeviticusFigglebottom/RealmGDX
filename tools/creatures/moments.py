"""What each family does with nobody about (`idle`), and the one thing a player tells a friend about (`signature`): shown
once, when it first sees him. Written as turns added to the way that creature stands, so each begins and ends there."""
import fnmatch


def _arms(rx, ry=0, rz=0):
    return {"upper_arm_l": [rx, ry, rz], "upper_arm_r": [rx, -ry, -rz]}


def _fore(rx):
    return {"lower_arm_l": [rx, 0, 0], "lower_arm_r": [rx, 0, 0]}


def _wings(rz, fold=0):
    return {"wing0_l": [0, 0, rz], "wing0_r": [0, 0, -rz], "wing1_l": [0, 0, fold], "wing1_r": [0, 0, -fold]}


def _run(stem, n, ch, amp, first=0):
    """One curve down a chain: `amp` at its root, easing to a third at the tip."""
    out = {}
    for i in range(n):
        v = [0.0, 0.0, 0.0]
        v[ch] = amp * (1 - .66 * i / max(1, n - 1))
        out["%s%d" % (stem, first + i)] = v
    return out


def _m(*ds):
    out = {}
    for d in ds:
        for b, v in d.items():
            a = out.setdefault(b, [0.0] * 6)
            for i, x in enumerate(v):
                a[i] += x
    return out


SNIFF = (4.5, [(.2, {"neck1": [14, 0, 0], "neck2": [16, 8, 0], "head": [10, 10, 0]}), (.32, {"neck1": [16, 0, 0], "neck2": [12, 12, 0], "head": [2, 14, 0]}), (.42, {"neck1": [16, 0, 0], "neck2": [17, -4, 0], "head": [11, -6, 0]}),
               (.54, {"neck1": [15, 0, 0], "neck2": [12, -12, 0], "head": [2, -12, 0]}), (.74, {"neck1": [-6, 0, 0], "neck2": [-8, 0, 0], "head": [-12, 0, 0]})])
MUTTER = (5.0, [(.15, {"head": [8, 14, 0], "jaw": [6, 0, 0]}), (.25, {"head": [9, 16, 4], "jaw": [0, 0, 0]}), (.35, {"head": [6, -10, -4], "jaw": [9, 0, 0], "lower_arm_l": [-34, 0, 0]}), (.45, {"head": [8, -14, 0], "jaw": [1, 0, 0], "lower_arm_l": [-46, 0, 0]}),
                (.55, {"head": [4, -12, 0], "jaw": [8, 0, 0], "lower_arm_l": [-30, 0, 0]}), (.75, {"chest": [4, 0, 0], "head": [14, 0, 0]})])
SCRATCH = (4.0, [(.25, {"=upper_arm_l": [-92, 0, -6], "=lower_arm_l": [-128, 0, 0], "head": [6, -14, 10]}), (.35, {"=upper_arm_l": [-98, 0, -10], "=lower_arm_l": [-138, 0, 0], "head": [6, -14, 12]}), (.45, {"=upper_arm_l": [-90, 0, -6], "=lower_arm_l": [-126, 0, 0], "head": [6, -14, 9]}),
                 (.55, {"=upper_arm_l": [-98, 0, -10], "=lower_arm_l": [-138, 0, 0], "head": [6, -14, 12]}), (.72, {"upper_arm_l": [-10, 0, 4], "head": [-6, 0, 0], "jaw": [14, 0, 0]})])
PREEN = (5.0, [(.2, {"neck1": [0, 40, 0], "neck2": [10, 48, 0], "head": [22, 36, 0], "wing0_l": [0, 0, 8]}), (.3, {"neck1": [0, 42, 0], "neck2": [16, 50, 0], "head": [30, 38, 0], "wing0_l": [0, 0, 10]}), (.4, {"neck1": [0, 40, 0], "neck2": [10, 48, 0], "head": [20, 36, 0], "wing0_l": [0, 0, 8]}),
               (.5, {"neck1": [0, 42, 0], "neck2": [16, 50, 0], "head": [30, 38, 0], "wing0_l": [0, 0, 10]}), (.75, _m(_wings(12), {"head": [-8, 0, 0]}))])
CREAK = (6.0, [(.35, {"spine": [-3, 0, 6], "chest": [-4, 8, 4], "head": [-8, 14, 0]}), (.5, {"spine": [-3, 0, 6], "chest": [-4, 9, 4], "head": [-8, 22, 6]}), (.8, {"chest": [2, -4, -2], "head": [4, -8, 0]})])

# id (glob, | between) -> idle (seconds, [(t, turns)]), signature (seconds, [(t, turns)])
FAMILY = [
    # it looks away and weeps into its hands; then the head comes round first, further than a neck goes, and the rest follows
    ("restless_ghost|echo_spirit|shard_wraith", (6.0, [(.3, _m(_arms(-62, 0, -8), _fore(-78), {"head": [24, 0, 0], "chest": [12, 0, 0]})), (.45, _m(_arms(-62, 0, -8), _fore(-82), {"head": [28, 0, 4], "chest": [16, 0, 0]})), (.6, _m(_arms(-62, 0, -8), _fore(-78), {"head": [24, 0, -4], "chest": [12, 0, 0]}))]),
        (1.7, [(.22, {"head": [6, 96, 0], "chest": [0, 10, 0]}), (.42, {"head": [0, 150, 0], "chest": [0, 30, 0]}), (.62, _m(_arms(-80, 0, 24), {"head": [-14, 40, 0], "jaw": [38, 0, 0], "chest": [-8, 10, 0]})), (.8, _m(_arms(-84, 0, 30), {"head": [-18, 0, 0], "jaw": [44, 0, 0], "chest": [-10, 0, 0], "body": [0, 0, 0, 0, 2, 0]}))])),
    # it goes round itself, then draws all its light in small and lets it go
    ("will_o_wisp|arcane_wisp", (4.0, [(.3, {"body": [0, 120, 0, 2, 2, 0], "orbit0": [0, 90, 0]}), (.6, {"body": [0, 240, 0, -2, -1, 0], "orbit0": [0, 200, 0]}), (.96, {"body": [0, 358, 0], "orbit0": [0, 358, 0]})]),
        (1.4, [(.3, {"body": [0, 0, 0, 0, -4, 0], "tip": [40, 0, 0]}), (.5, {"body": [0, 180, 0, 0, 6, 0], "tip": [-20, 0, 0], "orbit0": [0, 220, 0], "orbit1": [0, -220, 0]}), (.96, {"body": [0, 358, 0], "orbit0": [0, 358, 0], "orbit1": [0, -358, 0]})])),
    # it feels about with one lobe; it stands up like a wave, so that one sees who is in it
    ("ooze", (5.0, [(.3, {"lobe0": [0, 0, 0, 0, 0, 3]}), (.5, {"lobe0": [0, 0, 0, 0, 0, 1], "lobe2": [0, 0, 0, 2.5, 0, 0]}), (.75, {"head": [0, 40, 0]})]),
        (1.8, [(.3, {"head": [0, 0, 0, 0, -1.5, 0]}), (.6, {"head": [-16, 0, 0, 0, 5, -1]}), (.75, {"head": [14, 0, 0, 0, 4, 3]})])),
    # fire: it leans to smell what would burn; it goes down to a glow, and up
    ("fire_elemental", (4.0, [(.35, {"chest": [16, 14, 0], "head": [10, 10, 0]}), (.6, {"chest": [14, -12, 0], "head": [8, -10, 0]})]),
        (1.6, [(.38, _m(_arms(-30, 0, -14), _fore(-80), {"spine": [24, 0, 0], "chest": [26, 0, 0], "head": [22, 0, 0]})), (.58, _m(_arms(-40, 0, 95), {"spine": [-10, 0, 0], "chest": [-16, 0, 0], "head": [-26, 0, 0], "jaw": [34, 0, 0]})), (.8, _m(_arms(-36, 0, 100), {"spine": [-8, 0, 0], "chest": [-14, 0, 0], "head": [-24, 0, 0], "jaw": [30, 0, 0]}))])),
    # water and wind: they let the arms fall and pour; they turn on themselves once, all of them
    ("flood_spirit|wind_elemental|djinn", (6.0, [(.3, _m(_arms(-34, 0, 20), _fore(-40), {"head": [16, 0, 0]})), (.6, _m(_arms(-20, 0, 50), {"head": [-10, 0, 0]}))]),
        (1.7, [(.3, _m(_arms(0, 0, 40), {"body": [0, 100, 0]})), (.6, _m(_arms(-20, 0, 84), {"body": [0, 250, 0], "chest": [-8, 0, 0]})), (.96, {"body": [0, 359, 0]})])),
    # stone wakes a piece at a time: the head, a fist, then the grit falls and it is standing straight
    ("*_golem|kurgan_guardian", CREAK, (1.8, [(.2, {"head": [16, 0, 0]}), (.4, {"head": [16, 24, 0], "lower_arm_r": [-50, 0, 0]}), (.6, {"head": [0, 0, 0], "lower_arm_r": [-70, 0, 0], "lower_arm_l": [-70, 0, 0], "chest": [8, 0, 0]}), (.8, _m(_arms(-14, 0, 36), _fore(-60), {"chest": [-12, 0, 0], "head": [-10, 0, 0]}))])),
    # serpents taste the air; the head goes up and sways, and what looks at it sways too
    ("giant_serpent|sea_serpent|frost_wyrm|magma_wyrm|sand_wyrm", (5.0, [(.25, {"neck3": [0, 14, 0], "head": [8, 16, 0], "jaw": [5, 0, 0]}), (.5, {"neck3": [0, -4, 0], "head": [2, 0, 0]}), (.75, {"neck3": [0, -14, 0], "head": [8, -16, 0], "jaw": [5, 0, 0]})]),
        (1.8, [(.25, {"neck2": [-8, 0, 0], "neck2": [-10, 20, 0], "neck3": [-8, 24, 0], "head": [10, 10, 0]}), (.45, {"neck2": [-10, 0, 0], "neck2": [-10, -22, 0], "neck3": [-10, -26, 0], "head": [12, -10, 0]}), (.65, {"neck2": [-10, 0, 0], "neck2": [-10, 22, 0], "neck3": [-10, 26, 0], "head": [12, 10, 0]}), (.84, {"neck2": [-6, 0, 0], "neck3": [-6, 0, 0], "head": [-10, 0, 0], "jaw": [40, 0, 0]})])),
    ("naga", (5.0, [(.3, {"head": [0, 22, 0], "chest": [0, 8, 0]}), (.6, {"head": [6, -18, 0], "lower_arm_r": [-24, 0, 0]})]),
        (1.8, [(.25, _m(_arms(-10, 0, 30), {"chest": [0, 0, 12], "head": [0, 0, -14]})), (.5, _m(_arms(-10, 0, 50), {"chest": [0, 0, -12], "head": [0, 0, 14]})), (.75, _m(_arms(-20, 0, 60), {"chest": [-6, 0, 0], "head": [-6, 0, 0], "jaw": [24, 0, 0]}))])),
    # drakes: they preen a wing. Then both open, all the way, and the throat lights
    ("*_drake|canyon_wyvern|bone_dragon", PREEN, (1.8, [(.25, {"neck1": [10, 0, 0], "neck2": [8, 0, 0], "head": [-6, 0, 0]}), (.55, _m({"open": [1]}, {"neck1": [-14, 0, 0], "neck2": [-10, 0, 0], "head": [6, 0, 0], "jaw": [26, 0, 0]})), (.8, _m({"open": [1]}, {"neck1": [-16, 0, 0], "neck2": [-10, 0, 0], "head": [2, 0, 0], "jaw": [34, 0, 0]}))])),
    ("harpy|siren", (4.0, [(.3, {"head": [16, 60, 0]}), (.4, {"head": [24, 64, 0]}), (.5, {"head": [14, 60, 0]}), (.6, {"head": [24, 64, 0]})]), (1.5, [(.4, _m({"open": [1]}, {"head": [0, 0, 32]})), (.75, _m({"open": [1]}, {"head": [-14, 0, -8], "jaw": [36, 0, 0]}))])),
    ("griffin|roc|thunderbird", PREEN, (1.6, [(.35, {"neck1": [8, 0, 0], "head": [0, 0, 26]}), (.65, _m({"open": [1]}, {"neck1": [-12, 0, 0], "head": [-10, 0, 0], "jaw": [30, 0, 0]})), (.82, _m({"open": [1]}, {"neck1": [-14, 0, 0], "head": [-12, 0, 0], "jaw": [36, 0, 0]}))])),
    # insects do nothing smoothly: a twitch, a stop, a twitch
    ("giant_termite|wasp_queen|gloom_moth", (3.0, [(.1, {"head": [0, 20, 0]}), (.3, {"head": [0, 20, 0]}), (.34, {"head": [10, -16, 0], "mand_l": [0, 12, 0], "mand_r": [0, -12, 0]}), (.6, {"head": [10, -16, 0]}), (.64, {"head": [0, 0, 14], "abdomen": [8, 0, 0]}), (.9, {"head": [0, 0, 14]})]),
        (1.3, [(.12, {"head": [-12, 0, 0]}), (.3, {"head": [-12, 0, 0]}), (.34, {"head": [-14, 0, 24], "mand_l": [0, 22, 0], "mand_r": [0, -22, 0]}), (.55, {"head": [-14, 0, 24]}), (.6, {"head": [-14, 0, -24], "abdomen": [-14, 0, 0], "mand_l": [0, -6, 0], "mand_r": [0, 6, 0]}), (.86, {"head": [-10, 0, -20], "mand_l": [0, 22, 0], "mand_r": [0, -22, 0]})])),
    ("ettercap", (3.4, [(.08, {"head": [0, 24, 0]}), (.3, {"head": [0, 24, 0]}), (.34, {"head": [0, -20, 12], "lower_arm_l": [-30, 0, 0]}), (.6, {"head": [0, -20, 12]}), (.64, {"lower_arm_r": [-30, 0, 0], "head": [12, 0, 0]})]),
        (1.4, [(.2, {"limb0a_l": [0, 0, 26], "limb0a_r": [0, 0, -26]}), (.4, {"limb0a_l": [0, 0, 26], "limb0a_r": [0, 0, -26], "limb1a_l": [0, 0, 26], "limb1a_r": [0, 0, -26], "head": [0, 0, 70]}), (.8, _m(_arms(-40, 0, 40), {"limb0a_l": [0, 0, 30], "limb0a_r": [0, 0, -30], "limb1a_l": [0, 0, 30], "limb1a_r": [0, 0, -30], "head": [-8, 0, 60], "jaw": [20, 0, 0]}))])),
    # the woods: it stands like a tree till it is looked at, then shakes, and the leaves come down
    ("leshy|green_man|rot_hulk|woodwose|scarecrow_thing", CREAK, (1.8, [(.3, {"chest": [10, 0, 0], "head": [12, 0, 0]}), (.42, {"chest": [4, 16, 0], "head": [0, 14, 0]}), (.5, {"chest": [4, -16, 0], "head": [0, -14, 0]}), (.58, {"chest": [2, 14, 0], "head": [0, 12, 0]}), (.66, {"chest": [0, -12, 0], "head": [0, -10, 0]}), (.84, _m(_arms(-20, 0, 60), {"chest": [-10, 0, 0], "head": [-14, 0, 0], "jaw": [22, 0, 0]}))])),
    ("myconid", (5.0, [(.35, {"head": [10, 0, 10]}), (.65, {"head": [10, 0, -10]})]), (1.5, [(.3, {"chest": [14, 0, 0], "head": [16, 0, 0]}), (.6, {"chest": [-8, 0, 0], "head": [-24, 0, 0]}), (.8, {"chest": [-6, 0, 0], "head": [-20, 0, 12]})])),
    # hounds put a nose down; then the mouth opens and there is no sound yet
    ("black_dog|hyena_spirit|moor_hound|blight_hound|carrion_hound", SNIFF, (1.6, [(.25, {"neck1": [16, 0, 0], "neck2": [8, 0, 0], "head": [-10, 0, 0], "hackle0": [-16, 0, 0], "hackle1": [-16, 0, 0]}), (.55, {"neck1": [-16, 0, 0], "neck2": [-18, 0, 0], "head": [-20, 0, 0], "jaw": [24, 0, 0]}), (.82, {"neck1": [-18, 0, 0], "neck2": [-20, 0, 0], "head": [-22, 0, 0], "jaw": [30, 0, 0]})])),
    ("cave_bear|dire_boar|lion|were_jaguar|giant_rat|kelpie|marsh_kelpie", SNIFF, (1.5, [(.3, {"neck1": [12, 0, 0], "head": [6, 16, 0]}), (.42, {"neck1": [10, 0, 0], "head": [4, -16, 0]}), (.54, {"neck1": [6, 0, 0], "head": [0, 14, 0]}), (.8, {"neck1": [-10, 0, 0], "neck2": [-8, 0, 0], "head": [-10, 0, 0], "jaw": [34, 0, 0]})])),
    ("mammoth_revenant", (6.0, [(.3, {"head": [5, 10, 0], "trunk1": [-22, 0, 0], "trunk2": [-26, 0, 0]}), (.6, {"head": [5, -10, 0], "trunk1": [-10, 0, 0]})]), (1.8, [(.5, _m(_run("trunk", 5, 0, -34), {"head": [-14, 0, 0], "jaw": [16, 0, 0]})), (.82, _m(_run("trunk", 5, 0, -40), {"head": [-18, 0, 0], "jaw": [20, 0, 0]}))])),
    ("crocodile|swamp_croc|basilisk", (7.0, [(.3, {"jaw": [22, 0, 0], "head": [-8, 0, 0]}), (.7, {"jaw": [24, 0, 0], "head": [-8, 0, 0]}), (.74, {})]), (1.5, [(.3, {"neck1": [0, 14, 0], "tail0": [0, 18, 0], "tail1": [0, 20, 0]}), (.7, {"jaw": [24, 0, 0], "head": [-16, 0, 0], "tail0": [0, -18, 0], "tail1": [0, -20, 0]}), (.76, {"head": [2, 0, 0], "tail0": [0, -14, 0]})])),
    ("werewolf", SCRATCH, (1.8, [(.3, {"chest": [18, 0, 0], "head": [10, 0, 0]}), (.6, _m(_arms(14, 0, 34), {"chest": [-16, 0, 0], "neck": [-18, 0, 0], "head": [-40, 0, 0], "jaw": [26, 0, 0]})), (.84, _m(_arms(16, 0, 40), {"chest": [-18, 0, 0], "neck": [-20, 0, 0], "head": [-44, 0, 0], "jaw": [30, 0, 0]}))])),
    # giants: one fist into the other palm; the ground answers (the scene shakes it)
    ("*_giant", SCRATCH, (1.8, [(.35, _m(_arms(-120, 0, 10), _fore(-50), {"chest": [-12, 0, 0], "head": [-10, 0, 0]})), (.5, _m(_arms(-126, 0, 8), _fore(-56), {"chest": [-14, 0, 0], "head": [-12, 0, 0], "jaw": [20, 0, 0]})), (.62, _m(_arms(-34, 0, 6), _fore(-16), {"chest": [24, 0, 0], "head": [-16, 0, 0], "jaw": [30, 0, 0]})), (.82, _m(_arms(-30, 0, 8), _fore(-16), {"chest": [20, 0, 0], "head": [-14, 0, 0], "jaw": [24, 0, 0]}))])),
    ("*_troll|yeti|wendigo", SCRATCH, (1.7, [(.3, _m(_arms(-30, 0, 60), _fore(-90), {"chest": [-10, 0, 0], "jaw": [16, 0, 0]})), (.42, {"upper_arm_l": [-44, 0, 4], "lower_arm_l": [-96, 0, 0], "upper_arm_r": [-30, 0, -60], "lower_arm_r": [-90, 0, 0], "chest": [-10, 0, 0], "head": [-12, 0, 0], "jaw": [34, 0, 0]}),
        (.54, {"upper_arm_r": [-44, 0, -4], "lower_arm_r": [-96, 0, 0], "upper_arm_l": [-30, 0, 60], "lower_arm_l": [-90, 0, 0], "chest": [-10, 0, 0], "head": [-14, 0, 0], "jaw": [36, 0, 0]}), (.8, _m(_arms(-10, 0, 50), {"chest": [6, 0, 0], "head": [-16, 0, 0], "jaw": [40, 0, 0]}))])),
    # the dead with a will: a hand comes up slowly and points at him
    ("lich|plague_lord|barrow_wight|mummy|draugr|ice_wight|revenant_soldier|shard_wraith", CREAK, (1.8, [(.3, {"head": [18, 0, 0]}), (.55, {"=upper_arm_l": [-84, 0, 6], "=lower_arm_l": [-5, 0, 0], "head": [-2, 0, 0]}), (.84, {"=upper_arm_l": [-88, 0, 6], "=lower_arm_l": [-2, 0, 0], "head": [-6, 0, 0], "jaw": [18, 0, 0]})])),
    ("ash_ghoul|ghoul|bog_body|drowned_dead", (4.0, [(.12, {"head": [10, 0, 24]}), (.3, {"head": [10, 0, 24]}), (.36, {"head": [4, 20, -20]}), (.7, {"head": [4, 20, -20]})]), (1.5, [(.3, {"head": [0, 0, 60], "chest": [0, 0, 10]}), (.5, {"head": [0, 0, 64], "chest": [0, 0, 10], "jaw": [40, 0, 0]}), (.8, _m(_arms(-70, 0, 16), {"head": [-10, 0, 10], "jaw": [46, 0, 0], "chest": [14, 0, 0]}))])),
    ("goblin_tribe|hedge_goblin|redcap|hag|bog_hag|nixie|huldra|pixie_swarm|centaur_band", MUTTER, (1.5, [(.3, {"head": [6, 0, 24], "chest": [10, 0, 0]}), (.5, _m(_arms(-10, 0, 40), {"head": [-20, 0, 0], "jaw": [30, 0, 0], "chest": [-8, 0, 0]})), (.62, {"head": [-12, 0, 0], "jaw": [8, 0, 0], "chest": [2, 0, 0]}), (.8, _m(_arms(-10, 0, 40), {"head": [-22, 0, 0], "jaw": [32, 0, 0], "chest": [-8, 0, 0]}))])),
]


def _spread(clips):
    """The wings as this creature opens them for a blow."""
    for c in ("rear", "rear2"):
        for k in clips.get(c, {}).get("keys", []):
            w = {b: v for b, v in k.get("pose", {}).items() if b.startswith("wing")}
            if w and abs(w.get("wing0_l", [0, 0, 0])[2] - 58) < 1:
                return w
    return {}


def _over(stand, turns, spread=None):
    out = {b: list(v) for b, v in stand.items()}
    if "open" in turns:
        out.update({b: list(v) for b, v in (spread or {}).items()})
    for b, v in turns.items():
        if b == "open":
            continue
        if b[0] == "=":                                   # as it is, whatever the stance was doing with it
            out[b[1:]] = list(v)
            continue
        a = out.setdefault(b, [0.0] * max(3, len(v)))
        a += [0.0] * (max(len(a), len(v)) - len(a))
        for i, x in enumerate(v):
            a[i] += x
        out[b] = a
    return out


def give(spec, bones):
    """Adds `idle` and `signature` where the family has them and there is room; a turn of a bone it has not is dropped."""
    fam = [f for f in FAMILY if any(fnmatch.fnmatchcase(spec["id"], p) for p in f[0].split("|"))]
    if not fam or len(spec["clips"]) > 14:
        return False
    stand = spec["clips"]["stand"]
    pose, feet = stand.get("pose", {}), stand.get("feet", {})
    spread = _spread(spec["clips"])
    for name, (secs, keys) in (("idle", fam[0][1]), ("signature", fam[0][2])):
        ks = [{"t": 0, "pose": _over(pose, {})}]
        for t, turns in keys:
            ks.append({"t": t, "pose": _over(pose, {b: v for b, v in turns.items() if b == "open" or b.lstrip("=") in bones}, spread)})
        spun = [b for b, v in keys[-1][1].items() if abs(v[1]) > 350]      # gone round once: it ends there, and does not unwind
        ks.append({"t": 1, "pose": _over(pose, {b: [0, 360 if keys[-1][1][b][1] > 0 else -360, 0] for b in spun if b in bones})})
        for k in ks:
            if feet:
                k["feet"] = {l: list(v) for l, v in feet.items()}
        spec["clips"][name] = {"once": True, "cycle_s": secs, "keys": ks}
    return True
