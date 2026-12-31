"""STATE: unfinished, stopped by order 12-23. Nearly done; still wrong: feet 45 mm in the ground mid-`dead`, 17 mm in `sleep` (reach 23 mm), black quill under the tail in `glide`, bits of hidden wing at the breast.

The gull: white, grey-mantled, clean as a bone; narrow wings bent at the wrist, with black ends. It runs in small quick steps,
stares with one pale eye, and throws its neck up to scream (`call`). `float`: y = 0 is the water line."""
from make_wild import Beast, bring, mix, osc
from wild_of_vulture import beat, flat_dead, fold, wide

AWAY = {"shell_l": [0, 0, 0, -1.25, -.5, 0], "shell_r": [0, 0, 0, 1.25, -.5, 0]}


def gull():
    k = Beast("gull", "A gull: white under a grey mantle, black-ended wings bent at the wrist, a pale eye that has seen what you hold.", .32, .6)
    k.colors.update({"coat": "#d2d1ca", "deep": "#aeb0ae", "light": "#e6e5df", "mantle": "#7f878c", "slate": "#676f75", "tip": "#1f1f22", "bill": "#b8963f", "spot": "#8f3527", "leg": "#a98479", "maw": "#8a3a30", "eye": "#15120e", "iris": "#c9bd8a", "soil": "#a59f8f"})
    k.mats.update({"mantle": {"kind": "coat", "color": "mantle"}, "bill": {"kind": "matte", "color": "bill"}, "leg": {"kind": "matte", "color": "leg"}, "maw": {"kind": "matte", "color": "maw"}, "tip": {"kind": "coat", "color": "tip"}})
    k.finish["all"] = {"grain": .08, "streak": 3, "top": .05, "under": .20, "edge": .03}
    k.bone("body", [0, 6.0, -.4])
    k.bone("tail0", [0, 6.1, -5.0], "body")
    k.bone("neck1", [0, 6.6, 3.2], "body")
    k.bone("neck2", [0, 7.6, 4.5], "neck1")
    k.bone("head", [0, 8.8, 5.4], "neck2")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, -.3, .6]})
    k.path("torso", "coat", [(6.1, -5.8, .8, .5, "body"), (6.0, -4.2, 1.5, 1.25, "body"), (5.8, -1.6, 2.1, 2.0, "body"), (5.8, 1.0, 2.15, 2.1, "body"), (6.2, 3.0, 1.6, 1.75, "body"), (6.7, 4.1, .9, 1.0, "body")], c=.85)
    k.path("tail", "coat", [(6.1, -4.8, 1.0, .3, "tail0"), (6.05, -7.4, 1.5, .14, "tail0"), (6.0, -9.0, 1.45, .08, "tail0")])
    k.path("neck", "coat", [(6.2, 2.5, 1.45, 1.6, "body"), (6.9, 3.7, 1.15, 1.2, "neck1"), (7.8, 4.6, .92, .95, "neck2"), (8.7, 5.2, .88, .9, "head")], c=.45, caps=[False, False])
    k.on("head", "coat", "head", None, [(-.9, .0, .55, .6), (-.2, .15, .95, .98), (.8, .12, .84, .82), (1.5, -.05, .5, .5)], at=[0, 8.95, 5.6], c=.36, dir=-6)
    k.on("bill", "bill", "head", "head", [(1.2, -.04, .32, .30), (2.35, -.08, .20, .22), (2.85, -.20, .13, .20), (3.0, -.42, .04, .06)])
    k.on("mandible", "bill", "jaw", "head", [(1.0, -.40, .28, .12), (2.2, -.38, .17, .14), (2.65, -.32, .07, .06)])
    k.on("gape", "maw", "jaw", "head", [(.9, -.26, .25, .05), (2.1, -.26, .12, .04)])
    k.eye([.84, .30, .62], .15, .15, .07, glint=9)
    k.paint.pop()
    k.bone("shell_l", [1.5, 6.8, 2.4], "body", True)
    k.path("shell_l", "mantle", [(6.5, 3.0, .2, .6, "shell_l"), (6.4, 1.8, .6, 1.4, "shell_l", {"top": .6}), (6.45, -1.2, .72, 1.6, "shell_l", {"top": .55}), (6.55, -4.2, .5, 1.0, "shell_l", {"top": .5}), (6.6, -6.4, .2, .35, "shell_l")], c=.0, x=1.55)
    k.path("primary_l", "tip", [(6.2, -3.4, .28, .5, "shell_l"), (6.5, -6.6, .22, .4, "shell_l"), (6.75, -10.2, .05, .08, "shell_l")], x=1.1)
    # the open wing: forward to the wrist, then long and narrow back
    k.bone("wing0_l", [1.4, 7.0, 1.7], "body", True)
    k.bone("wing1_l", [8.6, 7.1, 3.0], "wing0_l", True)
    k.tube("wing_l", "mantle", "wing0_l", [[.7, 6.8, .1, 2.2, .38], [4.8, 7.15, .9, 2.05, .28], [8.6, 7.1, 1.4, 1.85, .20], [12.6, 7.05, .1, 1.35, .13], [16.2, 6.95, -2.0, .8, .08], [19.0, 6.85, -4.0, .16, .05]], bones=["wing0_l", "wing0_l"] + ["wing1_l"] * 4, up=[0, 1, 0])
    L = [(1.0, 5.0, -.5), (1.1, 3.7, .7), (1.05, 2.3, -.5), (1.05, .22, .0), (1.05, 0, .25)]
    k.limb("leg_l", "body", L, [-34, 66, -52], [(0, 0, .5, .8), (0, .95, .6, .65), (1, .75, .28, .32), (2, .15, .20, .24), (2, .97, .20, .22)], c=.1, glide=.1)
    k.paint.append({"color": "leg", "a": 1, "parts": ["leg_*"], "y": [-1, 3.1]})
    k.along("web_l", "leg", "leg_l3", [(-.3, 1.05, .16, .2, .15), (.5, 1.05, .10, .5, .09), (1.7, 1.05, .05, 1.0, .04)])
    for i, a in enumerate((-.9, 0, .9)):
        k.tube("toe%d_l" % i, "leg", "leg_l3", [[1.05, .2, .0, .13, .14], [1.05 + a, .07, 1.95, .07, .07]])
    k.tint("deep", .45, ["torso", "neck", "head"], spots={"scale": 1.0, "min": .60, "seed": 9, "stretch": [1, 1, .5]})
    k.tint("light", .6, ["torso", "neck", "head", "tail"], spots={"scale": 1.2, "min": .58, "seed": 3})
    k.tint("soil", .4, ["torso"], y=[0, 4.8], soft=1.2)
    k.tint("slate", .5, ["shell_*", "wing_*"], spots={"scale": 1.0, "min": .56, "seed": 14, "stretch": [1, 1, .5]})
    k.tint("coat", 1, ["wing_*"], n=[0, -1, 0], nmin=.2)
    k.tint("light", .9, ["wing_*"], z=[-9, -1.25], ax=[0, 9.5], soft=.5)
    k.tint("light", .8, ["shell_*"], y=[0, 5.3], soft=.4)
    k.tint("tip", 1, ["wing_*"], ax=[14.8, 99], soft=.8)
    k.tint("light", 1, ["wing_*"], ax=[17.4, 18.1])
    k.tint("light", .9, ["primary_*"], z=[-8.6, -8.0])
    k.tint("spot", .9, ["mandible"], space="part", z=[1.95, 2.45])
    k.tint("iris", 1, mats=["eye"], space="part", ax=[-9, 9], y=[.05, 9])
    k.coats = {"wild": {}, "dark_back": {"colors": {"mantle": "#45494f", "slate": "#34373d"}}, "brown": {"colors": {"coat": "#a79a86", "deep": "#75695a", "light": "#bcb09c", "mantle": "#75695a", "slate": "#574c41", "tip": "#2b2523", "bill": "#4c443d", "iris": "#4a3b28"}}}
    k.life = {"body": "body", "head": "head", "look": [["neck1", .2, .2, 0], ["neck2", .3, .3, 0], ["head", .5, .5, 0]], "tail": ["tail0"], "tail_stream": 0}
    k.look = {"rim": .25}
    motion(k)
    return k


def motion(k):
    IN = fold(.4, .2, .2, 7.0, 25)
    st = mix(IN, {"body": [-7, 0, 0], "neck1": [2, 0, 0], "neck2": [4, 0, 0], "head": [2, 0, 0]})
    out = lambda b, *a, **t: mix(AWAY, wide(*a, **t), b)              # noqa: E731
    # it looks, and looks again, in jerks: with one eye, then with the other
    s = lambda t, ry, rz=0, rx=0: {"t": t, "pose": mix(st, {"neck2": [0, ry * .3, 0], "head": [rx, ry * .7, rz]})}      # noqa: E731
    k.clips["stand"] = {"cycle_s": 5.0, "keys": [s(0, 0), s(.10, 0), s(.13, 42, 6), s(.34, 42, 6), s(.37, 26, 10, 8), s(.50, 26, 10, 8), s(.53, -38, -6), s(.76, -38, -6), s(.80, -10), s(1, 0)], "osc": [osc("body", "rx", .7), osc("tail0", "ry", 5, 0, 5)]}
    foot = {"leg_l": 0, "leg_r": .5}
    k.gait("walk", .30, .34, .56, 1.1, foot, mix(st, {"body": [3, 0, 0, 0, -.25, 0]}), [osc("body", "rz", -3.5, .3), osc("body", "ry", 4, .05), osc("body", "y", .12, .05, 2), osc("neck1", "rx", 6, .05, 2), osc("neck2", "rx", -5, .05, 2), osc("tail0", "ry", 6, .1)], tuck=40)
    k.gait("run", .52, .30, .44, 1.4, foot, mix(st, {"body": [9, 0, 0, 0, -.35, 0], "neck1": [18, 0, 0], "neck2": [16, 0, 0], "head": [-30, 0, 0]}), [osc("body", "rz", -4, .3), osc("body", "y", .2, .05, 2), osc("neck1", "rx", 3, .05, 2)], tuck=46)
    dn = mix(IN, {"body": [22, 0, 0, 0, -.6, 0], "neck1": [44, 0, 0], "neck2": [30, 0, 0], "head": [-12, 0, 0], "tail0": [-6, 0, 0]})
    ft = {"leg_l": [0, 0, .7], "leg_r": [0, 0, -.4]}
    k.clips["feed"] = {"cycle_s": 2.6, "keys": [{"t": 0, "pose": dn, "feet": ft}]}
    bring(k, "feed", "head", (0, 8.1, 8.6), .15, {"neck1": 8, "neck2": 5, "body": 2}, key=0, least=-3, most=4)
    low = {b: list(v) for b, v in k.clips["feed"]["keys"][0]["pose"].items()}
    up = mix(st, {"neck1": [-4, 0, 0], "neck2": [-6, 0, 0], "head": [-34, 0, 0], "jaw": [16, 0, 0]})
    hov = mix(low, {"body": [-6, 0, 0], "neck1": [-18, 0, 0]})
    g = lambda t, p, **o: {"t": t, "pose": mix(p, o), "feet": ft}     # noqa: E731
    k.clips["feed"]["keys"] = [g(0, hov), g(.08, low, jaw=[8, 0, 0]), g(.14, hov, neck1=[0, 8, 0]), g(.22, low, neck1=[0, 10, 0], jaw=[10, 0, 0]), g(.28, low, neck1=[-4, 10, 0], head=[0, 0, 22]), g(.33, low, neck1=[-5, 10, 0], head=[0, 0, -20]), g(.38, low, neck1=[-3, 10, 0], head=[0, 0, 14]), g(.52, up), g(.58, up, head=[-8, 0, 0], jaw=[-12, 0, 0]), g(.64, up, jaw=[2, 0, 0]), g(.72, st), g(.84, st, head=[4, 30, 0]), g(1, hov)]
    k.loop("alert", mix(st, {"body": [-5, 0, 0, 0, .3, 0], "neck1": [-20, 0, 0], "neck2": [-10, 0, 0, 0, .4, 0], "head": [32, 0, 0]}), [osc("head", "ry", 26), osc("neck2", "ry", 6, .04), osc("neck1", "rx", 1.5, 0, 3)], 2.4)
    p = lambda t, a, jaw=0, lift=7: {"t": t, "pose": mix(st, {"neck1": [-14, 36, 0], "neck2": [-4 + a, 66, 0], "head": [30 + a, 50, 12], "jaw": [jaw, 0, 0], "shell_l": [0, 0, lift], "body": [2, 0, -4]})}      # noqa: E731
    k.clips["preen"] = {"cycle_s": 4.6, "keys": [{"t": 0, "pose": st}, p(.14, 0), p(.20, 9, 12), p(.26, 0, 2), p(.32, 9, 12), p(.38, 0, 2), p(.45, 10, 12), p(.52, 2, 2), {"t": .66, "pose": st}, {"t": .72, "pose": mix(st, {"tail0": [0, 18, 0], "head": [0, 0, 16]})}, {"t": .77, "pose": mix(st, {"tail0": [0, -18, 0], "head": [0, 0, -16]})}, {"t": .82, "pose": mix(st, {"tail0": [0, 14, 0], "head": [0, 0, 10]})}, {"t": .88, "pose": st}, {"t": 1, "pose": st}]}
    # the long call: bowed to its feet, then thrown up open-mouthed to the sky, again and again and shorter each time
    bow = mix(st, {"body": [16, 0, 0, 0, -.3, 0], "neck1": [48, 0, 0], "neck2": [40, 0, 0], "head": [6, 0, 0], "jaw": [10, 0, 0]})
    cry = mix(st, {"body": [-12, 0, 0, 0, .2, 0], "neck1": [-8, 0, 0], "neck2": [-10, 0, 0, 0, .3, 0], "head": [-42, 0, 0], "jaw": [30, 0, 0], "shell_l": [0, 0, 5], "shell_r": [0, 0, -5]})
    dip = mix(cry, {"neck1": [16, 0, 0], "head": [14, 0, 0], "jaw": [-18, 0, 0]})
    k.clips["call"] = {"cycle_s": 3.6, "keys": [{"t": 0, "pose": st}, {"t": .12, "pose": bow}, {"t": .20, "pose": bow}, {"t": .30, "pose": cry}, {"t": .42, "pose": cry}, {"t": .47, "pose": dip}, {"t": .53, "pose": cry}, {"t": .58, "pose": dip}, {"t": .64, "pose": cry}, {"t": .69, "pose": dip}, {"t": .75, "pose": cry}, {"t": .82, "pose": dip}, {"t": 1, "pose": st}]}
    tuck = {"leg_l": [-.1, 3.4, -4.6, 74], "leg_r": [.1, 3.4, -4.6, 74]}
    air = {"body": [0, 0, 0, 0, 0, 0], "neck1": [26, 0, 0, 0, 0, -.5], "neck2": [22, 0, 0, 0, -.3, -.4], "head": [-38, 0, 0]}
    k.loop("glide", out(air, 9, -2, 4, -13), [osc("body", "rz", 5, .1), osc("body", "y", .3, .3), osc("tail0", "ry", 5, .3), osc("head", "ry", 12, .4), osc("head", "rx", 5, .2), osc("wing1_l", "ry", 3, .1), osc("wing1_r", "ry", -3, .1), osc("wing1_l", "rz", 2, .1, 2), osc("wing1_r", "rz", -2, .35, 2)], 3.6, feet=tuck, attach=1)
    k.loop("flap", out(air, 9, 0, 6, -8), beat(31, 20, tw=9, reach=12) + [osc("body", "y", -.6, .02), osc("body", "rx", 2, .2), osc("neck1", "rx", -2, .2)], .42, feet=tuck, attach=1)
    top = lambda b: out(b, 52, 4, 14, 10, -8)                         # noqa: E731
    btm = lambda b: out(b, -22, -8, 2, -10, 10)                       # noqa: E731
    B = lambda rx, y, z=0: {"body": [rx, 0, 0, 0, y, z], "neck1": [12, 0, 0], "neck2": [10, 0, 0], "head": [-6, 0, 0], "tail0": [-8, 0, 0]}      # noqa: E731
    beg = out(mix(air, {"body": [.6, 0, 0, 0, -.6, 0]}), 40, 0, 6, 3)
    k.once("takeoff", [(0, st, {}, 0), (.16, mix(IN, B(4, -1.5)), {}, 0), (.30, top(B(-24, .4)), {}, 0), (.46, btm(B(-20, 1.0)), {"leg_l": [0, 1.2, -.8, 30], "leg_r": [0, 1.2, -.8, 30]}, .8), (.62, top(B(-14, .1)), {"leg_l": [0, 2.0, -2.0, 50], "leg_r": [0, 2.0, -2.0, 50]}, 1), (.80, btm(B(-6, .7)), {"leg_l": [0, 2.8, -3.6, 64], "leg_r": [0, 2.8, -3.6, 64]}, 1), (1, beg, tuck, 1)], 1.05)
    fwd = {"leg_l": [0, 1.0, 1.4, -20], "leg_r": [0, 1.0, 1.2, -20]}
    k.once("land", [(0, out(air, 9, -2, 4, -13), tuck, 1), (.22, out(B(-28, .4), 34, -4, 10, 6, -14), {"leg_l": [0, 1.4, -.6, 10], "leg_r": [0, 1.4, -.6, 10]}, 1), (.38, out(B(-36, .4), -8, -8, 4, -8, -12), fwd, .8), (.52, out(B(-26, .2), 44, 0, 14, 8, -10), {}, 0), (.66, out(B(2, -1.2, .2), 52, 10, 40, 0), {}, 0), (.80, mix(IN, B(-4, -.3)), {}, 0), (.90, mix(st, {"tail0": [0, 14, 0]}), {}, 0), (1, st, {}, 0)], 1.3)
    k.loop("sleep", mix(IN, {"body": [-2, 0, 0, 0, -3.4, 0], "neck1": [-34, 26, 0, 0, 0, -.5], "neck2": [-8, 60, 0], "head": [30, 72, 0]}), [osc("body", "rx", 1.0), osc("neck1", "rx", -1.0), osc("shell_l", "rz", 1, .05), osc("shell_r", "rz", -1, .05)], 4.6, feet={"leg_l": [0, 0, .2], "leg_r": [0, 0, .2]})
    k.lies.append("sleep")
    k.loop("float", mix(st, {"body": [3, 0, 0, 0, -5.0, 0], "neck1": [-2, 0, 0], "tail0": [8, 0, 0]}), [osc("body", "y", .28), osc("body", "rx", 2.4, .25), osc("body", "rz", 3, .1), osc("body", "ry", 7, .3), osc("neck1", "rx", -2, .25), osc("head", "ry", 22, .1), osc("tail0", "ry", 5, 0, 3)], 3.4, feet={"leg_l": [0, 1.6, -1.2, 30], "leg_r": [0, 1.6, -1.2, 30]}, attach=1)
    lie = out({"body": [2, 0, 5, 0, -3.9, .3], "neck1": [44, 12, 0], "neck2": [26, 26, 0], "head": [-34, 20, 44], "jaw": [12, 0, 0]}, -16, 8, 26, 13)
    flat_dead(k, st, [(.14, mix(IN, B(-16, -.4))), (.28, out(B(-6, -1.0), 30, 6, 44, -14)), (.46, out(B(8, -2.4, .3), 24, 10, 34, 4), {"leg_l": [.2, 0, .2], "leg_r": [-.2, 0, -.2]})], lie, {"leg_l": [.4, 1.0, -3.0, 158], "leg_r": [-.4, 1.0, -2.4, 158]}, 1.0)
    for n in ("glide", "flap", "takeoff", "land", "float"):
        k.under[n] = True
    k.track = {"prints": {"hind": ["#...#...#", "#...#...#", "##..#..##", ".#######.", "..#####..", "...###...", "....#...."]}, "cell_m": .008, "stride_m": .30, "gauge_m": .08, "order": "left and right in turn, toes a little inward, in lines along the wet sand", "doc": "Small webs, straight along the edge of the water, and a scrape where something was turned over."}


SPECIES = {}                                                          # when finished: {"gull": gull}; empty, so that make_wild.py neither writes nor checks it
