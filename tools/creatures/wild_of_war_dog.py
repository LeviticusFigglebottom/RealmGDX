"""The war dog: a mastiff bred to go in under the horses, now half starved. A great deep keel of ribs and nothing behind it,
hip bones, cropped ears, a collar grown too wide for the neck with a bare ring on it (bone `ring`) and no plate. `trot` is how it
follows: at a distance, head low and turned to one side, stopping when you stop (`sit`). `graze` gnaws a bone (`catch`)."""
from make_wild import Beast, about, bring, osc, prop, topple


def war_dog():
    k = Beast("war_dog", "A war dog gone wild: a keel of ribs, cropped ears, a wide old collar with a bare ring.", .32)
    k.colors.update({"coat": "#5f574c", "deep": "#38322c", "light": "#7b7162", "pale": "#9a9080", "bone": "#a39a89", "scar": "#7d6257", "points": "#3a342e", "mask": "#26211e", "skin": "#1c1817", "inner": "#6a5049", "eye": "#a07a3c", "lid": "#8b776b", "eye_lit": "#0e0b09", "maw": "#5f2a29",
                     "tooth": "#cdc3a6", "claw": "#2a2521", "strap": "#33251c", "iron": "#5b5a58", "gnaw": "#bdb299"})
    k.mats.update({"paw": {"kind": "coat", "color": "points"}, "ear": {"kind": "coat", "color": "mask"}, "skin": {"kind": "matte", "color": "skin"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"},
                   "iris": {"kind": "eye", "color": "eye"}, "lid": {"kind": "matte", "color": "lid"}, "strap": {"kind": "leather", "color": "strap"}, "iron": {"kind": "metal", "color": "iron"}, "gnaw": {"kind": "matte", "color": "gnaw"}})
    k.finish["all"] = {"grain": .14, "streak": 3, "top": .08, "under": .2, "edge": .05}
    N1, N2, HD = (12.0, 7.4), (13.0, 9.0), (14.0, 10.6)
    T = [(10.9, -8.3), (9.2, -9.6), (7.2, -10.6), (5.3, -11.6)]
    k.frame4([(11.0, -5.8), (11.4, -2.9), (11.3, 0), (11.1, 2.8), (11.2, 5.3)], [N1, N2], HD, (-1.0, .7), (1.35, 1.6, -.5), T)
    k.bone("ring", [0, 10.5, 9.7], "neck1")
    k.bone("catch", [0, 10.0, 3.0], "rib")
    k.path("torso", "coat", [(10.9, -8.5, .8, 1.0, "hind"), (11.1, -7.3, 1.45, 1.6, "hind", {"top": .6}), (11.2, -5.4, 1.65, 1.95, "hind", {"top": .55}), (11.5, -2.6, 1.35, 1.55, "loin", {"top": .55}), (10.9, .0, 1.75, 2.3, "body", {"top": .6}), (10.2, 2.7, 2.1, 3.1, "rib", {"top": .6}), (10.1, 5.0, 2.1, 3.3, "chest", {"top": .62}), (10.6, 6.9, 1.6, 2.5, "chest", {"top": .7})], c=.7)
    k.path("neck", "coat", [(11.0, 5.4, 1.55, 2.35, "chest", {"top": .7}), (12.0, 7.5, 1.35, 1.85, "neck1", {"top": .75}), (13.0, 9.1, 1.25, 1.6, "neck2", {"top": .8}), (13.8, 10.4, 1.25, 1.4, "head")], c=.5, caps=[False, False])
    k.on("head", "coat", "head", None, [(-1.5, .2, 1.05, 1.0), (-.7, .35, 1.65, 1.5), (.6, .35, 1.75, 1.5), (1.6, .1, 1.4, 1.2), (2.05, -.25, 1.08, .92), (3.8, -.42, .98, .82), (4.4, -.4, .72, .6)], at=[0, *HD], c=.5, dir=-14)
    k.on("chin", "coat", "jaw", "head", [(.4, -1.35, .95, .42), (2.4, -1.45, .80, .36), (3.9, -1.36, .55, .26)])
    k.on("mouth", "maw", "head", "head", [(1.0, -1.05, .75, .12), (3.8, -1.18, .55, .1)])
    k.on("flew_l", "coat", "head", "head", [(1.9, -.9, .22, .55), (3.2, -1.15, .26, .62), (4.0, -1.0, .2, .42)], at=[.82, 0, 0])
    for b, q in (("fangs", "head"), ("lfangs", "jaw")):
        k.bone(b, [0, HD[0], HD[1] + 3.6], q)
    k.tube("fang_l", "tooth", "fangs", [[.48, -.55, 3.75, .13, .14], [.47, -1.15, 3.8, .03, .03]], on="head")
    k.tube("lfang_l", "tooth", "lfangs", [[.34, -1.62, 3.55, .11, .12], [.34, -1.22, 3.6, .03, .03]], on="head")
    k.on("nose", "skin", "head", "head", [(4.1, .05, .42, .3), (4.62, -.05, .32, .24)])
    k.on("ear_l", "ear", "ear_l", "head", [(-.3, 0, .5, .24), (.45, 0, .44, .2), (1.05, 0, .16, .1)], at=[1.2, 1.55, -.5], dir=100, rot=[0, 0, -24], c=.14)
    eye = dict(at=[1.12, .46, 1.72], rot=[0, 32, 0])
    k.bones.append({"name": "eye_l", "parent": "head", "on": "head", "at": eye["at"], "mirror": True})
    k.shut = {"eye_l": [0, 0, 0, -.2, 0, -.42], "eye_r": [0, 0, 0, .2, 0, -.42]}          # drawn in behind the dark rim: it sleeps
    k.on("rim_l", "skin", "head", "head", [(-.4, 0, .36, .30), (.22, 0, .34, .27)], **eye)
    k.on("eye_l", "iris", "eye_l", "head", [(0, -.02, .24, .19), (.30, -.02, .22, .17)], **eye)
    k.on("pupil_l", "skin", "eye_l", "head", [(.1, -.02, .10, .11), (.35, -.02, .09, .10)], **eye)
    k.on("lid_l", "lid", "head", "head", [(-.3, .28, .36, .07), (.32, .21, .33, .055)], **eye)
    k.tube("scar_a", "lid", "head", [[.10, .50, 2.45, .05, .05], [.60, .47, 2.8, .06, .05], [.99, .10, 3.1, .05, .06], [1.03, -.42, 3.4, .04, .05]], on="head", lopsided=True)
    # the collar: as wide as the neck was
    k.path("collar", "strap", [(11.95, 7.75, 1.46, 1.94, "neck1", {"top": .76}), (12.0, 7.85, 1.54, 2.02, "neck1", {"top": .76}), (12.4, 8.5, 1.52, 1.98, "neck1", {"top": .78}), (12.45, 8.6, 1.44, 1.90, "neck1", {"top": .78})], c=.62)
    for i, (y, x) in enumerate(((11.35, 1.50), (12.05, 1.50), (12.75, 1.40))):
        k.on("stud%d_l" % i, "iron", "neck1", None, [(-.13, 0, .12, .13), (.13, 0, .12, .13)], at=[x, y, 8.2 + (y - 12.05) * -.6])
    k.tube("ring_l", "iron", "ring", [[0, 10.55, 9.75, .13, .13], [.45, 10.15, 9.85, .13, .13], [.42, 9.65, 9.95, .13, .13], [0, 9.35, 10.0, .13, .13]])
    k.tube("ring_r", "iron", "ring", [[0, 10.55, 9.75, .13, .13], [-.45, 10.15, 9.85, .13, .13], [-.42, 9.65, 9.95, .13, .13], [0, 9.35, 10.0, .13, .13]])
    F = [(1.35, 11.0, 4.9), (1.65, 6.9, 3.7), (1.55, 2.5, 4.4), (1.55, .75, 4.7), (1.55, 0, 5.2)]
    k.limb("fore_l", "chest", F, [22, -62, 62], [(0, -.35, .7, 1.4), (0, .3, .95, 1.6), (0, 1.0, .75, .95), (1, .4, .68, .82), (1, 1.0, .62, .70), (2, .6, .60, .62), (3, .2, .62, .6)], c=.28, glide=.4)
    H = [(1.35, 11.0, -5.8), (1.75, 6.9, -3.9), (1.6, 3.6, -7.4), (1.6, .75, -6.3), (1.6, 0, -5.8)]
    k.limb("hind_l", "hind", H, [-36, 68, -52], [(0, -.2, .75, 1.6), (0, .3, 1.0, 1.85, -.2), (0, .95, .75, 1.1, -.1), (1, .5, .58, .8), (1, .97, .5, .7), (2, .5, .52, .58), (3, .2, .56, .56)], c=.28, glide=.3)
    k.paw("fore_l", 1.0, .65, 2.4, 4, spread=.24, heel=.42, claw=.32, claw_mat="skin")
    k.paw("hind_l", .92, .62, 2.3, 4, spread=.24, heel=.42, claw=.32, claw_mat="skin")
    for i, (y, z) in enumerate(((12.75, -5.3), (12.0, -7.2))):       # the hip bones stand up through the hide
        k.tube("hipbone%d_l" % i, "coat", "hind", [[1.05, y - .5, z + .7, .3, .35], [1.12, y, z, .42, .36], [1.0, y - .5, z - .8, .25, .3]])
    k.path("tail", "coat", [(11.2, -7.7, .55, .55, "tail0"), (10.7, -8.7, .48, .48, "tail0"), (9.2, -9.8, .38, .38, "tail1"), (7.2, -10.8, .32, .32, "tail2"), (5.3, -11.8, .26, .26, "tail3"), (4.2, -12.3, .12, .12, "tail3")], c=.14)
    k.part({"name": "catch", "mat": "gnaw", "bone": "catch", "at": [0, 10.0, 3.0], "c": .12, "rings": [{"s": -1.7, "w": .3, "h": .3}, {"s": -1.4, "w": .48, "h": .34}, {"s": -.9, "w": .22, "h": .22}, {"s": .9, "w": .22, "h": .22}, {"s": 1.4, "w": .48, "h": .34}, {"s": 1.7, "w": .3, "h": .3}]})
    all_ = ["torso", "neck", "head", "fore_*", "hind_*", "tail", "hipbone*"]
    k.tint("light", .5, all_, spots={"scale": 1.2, "min": .58, "seed": 4, "stretch": [1, 1.7, .6]})
    k.tint("deep", .7, all_, spots={"scale": 1.3, "min": .56, "seed": 22, "stretch": [1, 2.4, .5]})       # brindle, up and down
    k.tint("deep", .5, ["torso", "neck"], n=[0, 1, 0], nmin=.5, soft=.6)
    k.tint("pale", .6, ["torso", "neck"], n=[0, -1, 0], nmin=.35, soft=.5)
    for z in (-.4, .7, 1.8, 2.9, 4.0):                                     # the ribs, light over dark
        k.tint("bone", .36, ["torso"], y=[8.6, 11.6], z=[z, z + .45], soft=.15)
        k.tint("deep", .75, ["torso"], y=[8.4, 11.7], z=[z + .5, z + .95], soft=.12)
    k.tint("bone", .32, ["hipbone*"])
    k.tint("scar", .85, ["neck", "torso"], ball={"at": [2.0, 11.6, 5.6], "r": [1.6, .35, 1.7]}, soft=.15)
    k.tint("scar", .8, ["neck"], space="part", y=[11.0, 13.4], z=[6.6, 7.4], soft=.3)                      # worn bare by the strap
    k.tint("points", .8, ["fore_*", "hind_*"], y=[-1, 4.0], soft=2.6)
    k.tint("mask", .9, ["head", "chin", "flew_*"], space="part", z=[1.9, 9], soft=.7)
    k.tint("pale", .22, ["head", "chin", "flew_*"], space="part", z=[3.2, 9], soft=.9)
    k.tint("inner", .8, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .25])
    k.coats = {"wild": {}, "ash": {"colors": {"coat": "#77736c", "deep": "#4b4844", "light": "#918c83", "pale": "#aba59a", "points": "#57534e", "mask": "#35312e"}},
               "tan": {"colors": {"coat": "#74583c", "deep": "#443224", "light": "#8f7150", "pale": "#a8937a", "points": "#4c392a"}}}
    k.life["ears_flat"] = [-46, 0, -20]
    k.look = {"rim": .3, "eye_shine": .7}
    motion(k, F, H)
    return k


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    muzzle = (0, k.at["head"][1] - 2.4, k.at["head"][2] + 4.0)
    ears = [osc("ear_l", "ry", 16, 0, 3), osc("ear_r", "ry", 16, .35, 2)]
    ring = lambda a, n=2, at=.6: [osc("ring", "rx", a, at, n), osc("ring", "rz", a * .5, at, 1)]          # noqa: E731
    slung = {"tail0": [-24, 0, 0], "tail1": [-12, 0, 0], "tail2": [6, 0, 0], "tail3": [14, 0, 0]}
    k.loop("stand", {**slung, "body": [2, 0, 0, 0, -.35, 0], "neck1": [22, 0, 0], "neck2": [6, 0, 0], "head": [-10, 0, 0], "fore_l0": [0, 0, 0]}, [osc("rib", "rx", .8, 0, 2), osc("chest", "rx", .8, .02, 2), osc("neck1", "ry", 8, .1), osc("head", "ry", 10, .15), osc("tail2", "ry", 5)] + ring(5) + ears, 4.0, feet={"hind_l": [0, 0, -.7], "hind_r": [0, 0, .7]})
    low = {**slung, "body": [2, 0, 0, 0, -.5, 0], "neck1": [30, 0, 0], "neck2": [8, 0, 0], "head": [-18, 0, 0]}
    lat = {"hind_l": 0.0, "fore_l": .22, "hind_r": .5, "fore_r": .72}
    # it saves the right hind leg: the rump drops a little deeper on the left
    k.gait("walk", 1.0, 1.05, .64, 1.2, lat, low, [osc("body", "y", .22, .3, 2), osc("body", "rz", 1.8, .8), osc("hind", "rz", 5, .8), osc("hind", "ry", 5, .04), osc("chest", "ry", -4, .05), osc("fore_l0", "y", .7, .97), osc("fore_r0", "y", .7, .47), osc("neck1", "rx", 4, .5, 2), osc("neck1", "ry", 4, .2), osc("tail1", "ry", 7, .1), osc("tail3", "ry", 9, .3)] + ring(12), tuck=30)
    follow = {**low, "body": [1, -5, 0, 0, -.5, 0], "neck1": [30, 7, 0], "neck2": [8, 6, 0], "head": [-20, 7, 0], "ear_l": [-24, 0, -10], "ear_r": [-24, 0, 10]}
    k.gait("trot", 1.5, .62, .46, 1.7, {"hind_l": 0.0, "fore_r": .03, "hind_r": .5, "fore_l": .53}, follow, [osc("body", "y", .45, .30, 2), osc("hind", "rz", 4, .8), osc("chest", "rz", -3, .8), osc("fore_l0", "y", .4, .9), osc("fore_r0", "y", .4, .4), osc("neck1", "rx", 3, .5, 2), osc("tail1", "rx", 5, .5, 2), osc("tail3", "ry", 9, .2)] + ring(20), tuck=44)
    k.gait("run", 3.4, .46, .20, 2.3, {"hind_l": 0.0, "hind_r": .10, "fore_l": .46, "fore_r": .57}, {"body": [0, 0, 0, 0, -1.0, 0], "neck1": [28, 0, 0], "neck2": [8, 0, 0], "head": [-24, 0, 0], "ear_l": [-46, 0, -20], "ear_r": [-46, 0, 20], "tail0": [20, 0, 0], "tail1": [16, 0, 0], "tail2": [12, 0, 0], "tail3": [8, 0, 0]},
           [osc("body", "y", .9, .82), osc("body", "rx", 7, .48), osc("loin", "rx", -15, .88), osc("hind", "rx", -17, .88), osc("rib", "rx", 9, .84), osc("chest", "rx", 9, .82), osc("neck1", "rx", -12, .8), osc("head", "rx", -4, .7), osc("tail0", "rx", 12, .1), osc("tail2", "rx", 12, .3), osc("jaw", "rx", 5, .2)] + ring(30, 1), tuck=58)
    # flat on its breast, the bone between its paws, cracking it with the side of its jaw
    lie = {"body": [-9, 0, 0, 0, -7.3, 0], "hind": [-5, 0, 0], "neck1": [34, 0, 0], "neck2": [12, 0, 0], "head": [0, 0, 12], "tail0": [30, 14, 0], "tail1": [18, 18, 0], "tail2": [10, 18, 0], "ear_l": [-30, 0, -10], "ear_r": [-30, 0, 10], "ring": [-30, 0, 0]}
    lf = {"fore_l": [-.7, 0, 4.0], "fore_r": [.7, 0, 4.0], "hind_l": [1.3, 0, 5.0], "hind_r": [-1.3, 0, 4.8]}
    k.loop("graze", lie, [osc("head", "rz", 9, 0), osc("neck1", "rx", 2.4, .1, 4), osc("jaw", "rx", 7, 0, 4), osc("chest", "rx", .7, .1, 2)], 2.8, feet=lf)
    bring(k, "graze", "head", muzzle, 1.5, {"neck1": 12, "neck2": 6}, least=-3)
    k.clips["graze"]["pose"]["jaw"] = [9, 0, 0]
    k.clips["graze"]["pose"]["catch"] = prop(k, k.clips["graze"]["pose"], "catch", (0, .85, F[-1][2] + 5.6), (0, 114, 0))
    k.loop("drink", {**slung, "body": [12, 0, 0, 0, -3.4, 0], "chest": [9, 0, 0], "neck1": [40, 0, 0], "neck2": [14, 0, 0], "head": [-8, 0, 0], "jaw": [6, 0, 0]}, [osc("jaw", "rx", 6, 0, 7), osc("head", "rx", 2, 0, 7), osc("tail3", "ry", 5)] + ears, 2.4, feet={"fore_l": [.5, 0, 1.6], "fore_r": [-.5, 0, .9], "hind_l": [.3, 0, .2], "hind_r": [-.3, 0, .8]})
    bring(k, "drink", "head", muzzle, .2, {"neck1": 12, "neck2": 6, "chest": 3}, least=-4, most=4)
    # one fore paw off the ground, ready to be gone
    k.loop("alert", {**slung, "body": [-2, 0, 0, 0, 0, -.7], "neck1": [2, 0, 0], "neck2": [-4, 0, 0], "head": [2, 0, 0], "ear_l": [10, 12, 0], "ear_r": [10, -12, 0]}, [osc("head", "ry", 5), osc("head", "rz", 6, .2), osc("chest", "rx", .7, 0, 3), osc("tail1", "rx", 3, .2)] + ring(3), 3.0, feet={"fore_l": [0, 2.1, .4], "fore_r": [.2, 0, -.2], "hind_l": [0, 0, -.8], "hind_r": [0, 0, .4]})
    seat = {"body": about(k, hip, -34, -8.0, -.6), "hind": [-14, 0, 0], "loin": [-4, 0, 0], "rib": [4, 0, 0], "chest": [10, 0, 0], "neck1": [26, 0, 0], "neck2": [8, 0, 0], "head": [2, 0, 0], "tail0": [58, 16, 0], "tail1": [40, 18, 0], "tail2": [22, 18, 0], "tail3": [6, 16, 0]}
    k.loop("sit", seat, [osc("rib", "rx", .8, 0, 2), osc("neck1", "ry", 10, .1), osc("head", "ry", 14, .15), osc("head", "rx", 4, .4)] + ears + ring(3), 5.0, feet={"fore_l": [0, 0, -2.2], "fore_r": [0, 0, -1.8], "hind_l": [.7, 0, 3.4], "hind_r": [-.7, 0, 3.4]})
    # curled nose to tail; the ribs go up and down too fast for sleep
    k.loop("sleep", {"body": [-13, 0, 8, 0, -7, 0], "rib": [0, 16, 0], "chest": [4, 20, 0], "neck1": [34, 24, 0], "neck2": [14, 26, 0], "head": [2, 26, 0], "loin": [0, -16, 0], "hind": [0, -22, 0], "tail0": [30, -30, 0], "tail1": [16, -36, 0], "tail2": [10, -34, 0], "tail3": [4, -24, 0], "ear_l": [-20, 0, 0], "ear_r": [-20, 0, 0], "ring": [-40, 0, 0], "fore_l0": [0, 0, 0, 0, 1.4, -.6], "fore_r0": [0, 0, 0, 0, 1.4, -.6]},
           [osc("rib", "rz", 1.6, 0, 2), osc("rib", "rx", 1.4, 0, 2), osc("ear_l", "ry", 14, .2, 2)], 4.0, feet={"fore_l": [-.2, 6.2, 2.6], "fore_r": [.2, 6.2, 3.2], "hind_l": [.3, 6.2, 3.8], "hind_r": [-.3, 6.2, 3.6]}, attach=1)
    k.lies.append("sleep")
    # it does not bark: legs wide, head under its shoulders, the lip up
    k.loop("threat", {"body": [6, 0, 0, 0, -1.8, -.6], "chest": [6, 0, 0], "neck1": [34, 0, 0], "neck2": [4, 0, 0], "head": [-26, 0, 5], "jaw": [17, 0, 0], "fangs": [0, 0, 0, 0, -.55, 0], "lfangs": [0, 0, 0, 0, .42, 0], "ear_l": [-46, 0, -20], "ear_r": [-46, 0, 20], "tail0": [6, 0, 0], "tail1": [10, 0, 0], "tail2": [8, 0, 0]},
           [osc("rib", "rx", 1.0, 0, 2), osc("body", "z", .3), osc("neck1", "ry", 6, .1), osc("head", "rz", 4, .2), osc("jaw", "rx", 5, 0, 5), osc("tail2", "ry", 5, .1, 3)] + ring(4, 5), 2.0, feet={"fore_l": [.6, 0, 1.5], "fore_r": [-.6, 0, .2], "hind_l": [.5, 0, .1], "hind_r": [-.5, 0, 1.0]})
    topple(k, {"body": [0, 0, 84, 0, -6, 0], "rib": [3, -3, 0], "chest": [4, -4, 0], "neck1": [14, -3, 0], "neck2": [4, -5, 0], "head": [-4, -5, 4], "jaw": [9, 0, 0], "loin": [-3, 0, 0], "tail0": [-14, 0, 0], "tail2": [10, 0, 0], "ring": [-20, 0, -60]},
           {"fore_l": [.3, 2.6, 1.4, 34], "fore_r": [.1, 4.0, -.6, 20], "hind_l": [.3, 1.5, 1.0, 26], "hind_r": [.3, 2.8, -1.0, 26]}, 1.0, sink=-2.4)
    k.track = {"prints": {"fore": ["...#.#...", "..##.##..", "#.##.##.#", "##.....##", "##.###.##", "..#####..", ".#######.", ".#######.", "..##.##.."], "hind": ["...#.#...", "..##.##..", "#.##.##.#", "##.....##", "...###...", "..#####..", "..#####.."]}, "cell_m": .011, "stride_m": 1.5, "gauge_m": .16,
               "order": "a straight trotting line, hind over fore, the claws always showing", "doc": "Bigger than a wolf's and splayed at the toes; it lies on top of your own track, never beside it, and a stone's throw back there is a place where something sat down."}


SPECIES = {"war_dog": war_dog}
