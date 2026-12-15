"""The four-legged animal builder for tools/ai_props: a swept torso, a neck and head on their own axes, legs posed
from where the feet stand, ears, antlers, tusks and tail. A species is a table of measurements in voxels with the
animal standing square; a pose says only what differs from standing."""
import math

from aip_sculpt import Sculpt, lerp, rot2


def _chain_len(pts):
    return sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))


def pose_leg(hip, chain, bend, foot):
    """Joint positions for a leg whose rest shape is `chain` ([(dz, dy)] from the hip, the first is (0, 0)) when
    its foot stands at `foot` = (z, y): the rest shape is turned onto the hip-to-foot line and its joints are
    pushed out along `bend` (one weight per joint) until the leg keeps its length. A foot out of reach is pulled in."""
    rest = _chain_len(chain)
    e = chain[-1]
    el = math.hypot(e[0], e[1])
    a = (e[0] / el, e[1] / el)
    n = (-a[1], a[0])
    ts = [(c[0] * a[0] + c[1] * a[1]) / el for c in chain]
    ps = [c[0] * n[0] + c[1] * n[1] for c in chain]
    f = (foot[0] - hip[0], foot[1] - hip[1])
    dist = math.hypot(f[0], f[1])
    reach = rest * 1.03
    if dist > reach:
        f = (f[0] * reach / dist, f[1] * reach / dist)
        dist = reach
    a2 = (f[0] / dist, f[1] / dist)
    n2 = (-a2[1], a2[0])

    def build(b):
        return [(hip[0] + a2[0] * ts[i] * dist + n2[0] * (ps[i] + bend[i] * b),
                 hip[1] + a2[1] * ts[i] * dist + n2[1] * (ps[i] + bend[i] * b)) for i in range(len(chain))]
    if _chain_len(build(0.0)) >= rest:
        return build(0.0)
    lo, hi = 0.0, 14.0
    for _ in range(30):
        mid = (lo + hi) * 0.5
        if _chain_len(build(mid)) < rest:
            lo = mid
        else:
            hi = mid
    return build(hi)


def quadruped(pal, sp, pose):
    """One animal in one pose. Returns a Sculpt standing on y = 0 (or held clear of it when the pose is 'air')."""
    s = Sculpt(pal, cx=0.5)
    pitch = pose.get("pitch", 0.0)
    drop = pose.get("crouch", 0.0)
    pivot = sp.get("pivot", sp["hind"]["hip"])

    def xf(p):
        q = rot2(p, pivot, pitch)
        return (q[0], q[1] - drop)

    def coat(nx, ny, nz):
        if ny > sp.get("back_at", 0.5) and abs(nx) < 0.75:
            return "back"
        if ny < sp.get("belly_at", -0.55):
            return "belly"
        return "coat"

    # Torso: rump to chest.
    stations = []
    for (z, y, rx, r) in sp["torso"]:
        q = xf((z, y))
        stations.append((q[0], q[1], rx, r))
    s.sweep(stations, coat, power=sp.get("power", 2.2), rz=sp.get("torso_rz", 2.2))
    for (z, y, lx, rx, ry, rz, mat) in sp.get("muscles", []):
        q = xf((z, y))
        for side in (1, -1):
            s.blob((0.5 + side * lx, q[1], q[0]), (rx, ry, rz), mat)

    # Tail.
    tb = xf(sp["tail_from"])
    ta = math.radians(pose.get("tail", sp.get("tail", -75)))
    tl = sp.get("tail_len", 3)
    tr = sp.get("tail_r", (0.6, 0.6))
    tip = (tb[0] - math.cos(ta) * tl, tb[1] + math.sin(ta) * tl)
    tail_mat = sp.get("tail_mat", "coat")
    tail = Sculpt(pal, cx=0.5)
    if sp.get("tail_thin"):
        tail.line((0.5, tb[1], tb[0] + 1.0), (0.5, tb[1], tb[0]), tail_mat)
        tail.line((0.5, tb[1], tb[0]), (0.5, tip[1], tip[0]), tail_mat)
        if sp.get("tail_tuft"):
            tail.blob((0.5, tip[1], tip[0]), (0.6, 1.3, 0.9), sp["tail_tuft"])
            tail.put(0, math.floor(tip[1]), math.floor(tip[0]), sp["tail_tuft"])
    else:
        mid = (lerp(tb[0], tip[0], 0.55), lerp(tb[1], tip[1], 0.55))
        tail.sweep([(tb[0], tb[1], tr[0] * 0.7, tr[1] * 0.7), (mid[0], mid[1], tr[0], tr[1]), (tip[0], tip[1], tr[0] * 0.6, tr[1] * 0.6)], tail_mat)
        if sp.get("tail_tip"):
            frac = sp.get("tail_tip_frac", 0.72)
            cut = (lerp(tb[0], tip[0], frac), lerp(tb[1], tip[1], frac))
            ax = (tip[0] - tb[0], tip[1] - tb[1])
            tail.recolor(sp["tail_tip"], lambda x, y, z, m: (z + 0.5 - cut[0]) * ax[0] + (y + 0.5 - cut[1]) * ax[1] > 0)
    if pose.get("flag") and sp.get("tail_flag"):
        tail.recolor(sp["tail_flag"], lambda x, y, z, m: True)
    for k, m in tail.cells.items():
        if k not in s.cells:
            s.cells[k] = m

    # Legs: front right, front left, hind right, hind left. Feet offsets (dz, dy) from where they stand at rest.
    feet = pose.get("feet", [(0, 0)] * 4)
    for i, (which, side) in enumerate((("front", 1), ("front", -1), ("hind", 1), ("hind", -1))):
        L = sp[which]
        hip0 = L["hip"]
        hip = xf(hip0)
        # A sitting animal props itself on straight forelegs from a raised shoulder: the pose may ask for more leg
        # (the upper arm, which the standing sculpt hides inside the chest).
        k_len = pose.get("front_len", 1.0) if which == "front" else 1.0
        chain = [(c[0] * k_len, c[1] * k_len) for c in L["chain"]]
        foot = (hip0[0] + chain[-1][0] + feet[i][0], hip0[1] + chain[-1][1] + feet[i][1])
        pts = pose_leg(hip, chain, L["bend"], foot)
        joints = [(pts[k][0], pts[k][1], L["chain"][k][2]) for k in range(len(pts))]
        xs = [[side * (L["x"] - w) for w in range(c[3])] for c in L["chain"]]
        seg_mats = L["mats"]
        leg = Sculpt(pal, cx=0.5)
        leg.limb(xs, joints, lambda seg, t: seg_mats[seg])
        rows = L.get("hoof_rows", 1)
        if "hoof" in pal and rows:
            low = min(k[1] for k in leg.cells)
            zc = pts[-1][0]
            leg.recolor("hoof", lambda x, y, z, m: y < low + rows and abs(z + 0.5 - zc) < 2.6)
        s.merge(leg)

    # Neck.
    n0 = xf(sp["neck_from"])
    na = math.radians(pose.get("neck", sp["neck"]))
    nl = sp["neck_len"] * pose.get("neck_stretch", 1.0)
    n1 = (n0[0] + math.cos(na) * nl, n0[1] + math.sin(na) * nl)
    nr0 = sp["neck_r0"]
    nr1 = sp["neck_r1"]

    def neck_fn(nx, ny, nz):
        if sp.get("neck_mane") and (ny < -0.1 or nz > 0.5):
            return "mane"
        if "ruff" in pal and ny < 0.1:
            return "ruff"
        return "back" if ny > 0.6 and abs(nx) < 0.7 else "coat"
    s.sweep([(n0[0], n0[1], nr0[0], nr0[1]), (n1[0], n1[1], nr1[0], nr1[1])], neck_fn)
    if sp.get("crest"):                                               # an upright mane along the top of the neck
        up = (-math.sin(na), math.cos(na))
        steps = int(nl * 4)
        for k in range(steps + 1):
            t = k / float(steps)
            if t < 0.15 or t > 0.92:
                continue
            c = (lerp(n0[0], n1[0], t), lerp(n0[1], n1[1], t))
            r = lerp(nr0[1], nr1[1], t)
            d = 0.0
            while d <= r + sp["crest"]:
                s_c = (0, int(math.floor(c[1] + up[1] * d)), int(math.floor(c[0] + up[0] * d)))
                if d > r - 1.2:
                    s.cells[s_c] = "mane"
                d += 0.25

    # Head: skull and muzzle along the head's own axis.
    ha = math.radians(pose.get("head", sp["head"]))
    hd = (math.cos(ha), math.sin(ha))
    hu = (-math.sin(ha), math.cos(ha))
    fwd = sp.get("head_fwd", 0.6)
    hc = (n1[0] + hd[0] * fwd, n1[1] + hd[1] * fwd)

    def hp(u, v):
        return (hc[0] + hd[0] * u + hu[0] * v, hc[1] + hd[1] * u + hu[1] * v)

    def along(z, y):
        return (z + 0.5 - hc[0]) * hd[0] + (y + 0.5 - hc[1]) * hd[1]

    def above(z, y):
        return (z + 0.5 - hc[0]) * hu[0] + (y + 0.5 - hc[1]) * hu[1]
    head = Sculpt(pal, cx=0.5)
    sk = sp["skull"]                                                  # (half width, radius)
    mz = sp["muzzle"]                                                 # (length, half width, radius) at the nose
    low = -sk[1] * sp.get("muzzle_low", 0.2)
    m0 = hp(sk[1] * 0.3, low)
    m1 = hp(mz[0], low - sp.get("muzzle_drop", 0.0))

    def head_fn(nx, ny, nz):
        return "back" if (ny > 0.45 and abs(nx) < 0.7) else "coat"
    head.sweep([(m0[0], m0[1], sk[0] * 0.85, sk[1] * 0.8), (m1[0], m1[1], mz[1], mz[2])], sp.get("muzzle_mat", "coat"))
    head.blob((0.5, hc[1], hc[0]), (sk[0], sk[1], sk[1] * sp.get("skull_long", 1.0)), head_fn)
    far = max(along(k[2], k[1]) for k in head.cells)
    if sp.get("chin"):
        lowv = low - sp.get("chin_at", 0.3)
        head.recolor(sp["chin"], lambda x, y, z, m: above(z, y) < lowv and along(z, y) > sp.get("chin_from", 0.0))
    if sp.get("cheek"):
        head.recolor(sp["cheek"], lambda x, y, z, m: abs(x) >= 1 and above(z, y) < 0.2 and -0.5 < along(z, y) < sp.get("cheek_to", 2.5))
    if sp.get("muzzle_tip"):
        head.recolor(sp["muzzle_tip"], lambda x, y, z, m: along(z, y) > far - sp.get("muzzle_tip_len", 2.0))
    if sp.get("disc"):                                                # a boar's flat snout disc
        head.recolor("nose", lambda x, y, z, m: along(z, y) > far - 1.0)
    else:                                                             # the top of the frontmost layer
        tipc = [k for k in head.cells if along(k[2], k[1]) > far - sp.get("nose_len", 1.0)]
        top = max(above(k[2], k[1]) for k in tipc)
        for k in tipc:
            if above(k[2], k[1]) > top - sp.get("nose_rows", 1.0) and abs(k[0]) <= sp.get("nose_w", 0):
                head.cells[k] = "nose"
    if pose.get("jaw"):
        # An open mouth: the lower jaw dropped under the muzzle, a dark gape between, teeth at the front.
        # The jaw hinges at the back of the skull and drops well clear at the front, so the gape is a wedge two
        # voxels tall at the teeth, not a notch; fangs hang from the upper jaw and stand on the lower.
        j0 = hp(sk[1] * 0.4, low - mz[2] - 0.9)
        j1 = hp(mz[0] - 0.6, low - mz[2] - 3.1)
        head.sweep([(j0[0], j0[1], mz[1], 0.8), (j1[0], j1[1], mz[1] * 0.9, 0.6)], sp.get("chin") or "coat")
        g0 = hp(sk[1] * 0.9, low - mz[2] - 0.1)
        g1 = hp(mz[0] - 1.0, low - mz[2] - 1.5)
        head.sweep([(g0[0], g0[1], max(0.6, mz[1]), 0.55), (g1[0], g1[1], max(0.6, mz[1]), 1.1)], "mouth")
        if "tooth" in pal:
            for (du, dv) in ((mz[0] - 0.9, low - mz[2] - 0.45), (mz[0] - 1.2, low - mz[2] - 2.2)):
                q = hp(du, dv)
                for x in (-1, 0, 1):
                    k = (x, int(math.floor(q[1])), int(math.floor(q[0])))
                    if k in head.cells and head.cells[k] == "mouth":
                        head.cells[k] = "tooth"
    for (a0, a1) in sp.get("halter", []):                             # leather bands round the head
        head.recolor("leather", lambda x, y, z, m: a0 <= along(z, y) < a1, only=("coat", "back", "belly", "muzzle"))
    # Eyes: on the skin of the skull.
    ex = sp.get("eye", (0.9, 0.5))
    q = hp(ex[0], ex[1])
    hit = head.skin(0, int(math.floor(q[1])), int(math.floor(q[0])), (1, 0, 0))
    if hit and hit[0] >= 1:
        head.put(hit[0], hit[1], hit[2], "eye")
        head.put(-hit[0], hit[1], hit[2], "eye")
    for (u, v) in sp.get("tusks", []):
        q = hp(u, v)
        hit = head.skin(0, int(math.floor(q[1])), int(math.floor(q[0])), (1, 0, 0))
        if hit:
            for side in (1, -1):
                head.put(side * (hit[0] + 1), hit[1], hit[2], "tusk")
                head.put(side * (hit[0] + 1), hit[1] + 1, hit[2], "tusk")
    # Ears and antlers: polylines in head space (u along the head, v above it, lateral x), drawn face-connected.
    ears = sp["ears_back"] if (pose.get("ears") == "back" and "ears_back" in sp) else sp.get("ears", [])
    for mat, lines in [("ear", ears)] + [(m, [pl]) for (m, pl) in sp.get("antlers", [])]:
        for line_pts in lines:                                        # drawn on one side, then mirrored
            half = Sculpt(pal, cx=0.5)
            half.polyline([(0.5 + lat, hp(u, v)[1], hp(u, v)[0]) for (u, v, lat) in line_pts], mat)
            for (x, y, z) in half.cells:
                head.put(x, y, z, mat)
                head.put(-x, y, z, mat)
    s.merge(head)

    if sp.get("ridge"):                                               # a crest of bristles along the spine
        z0, z1, tall = sp["ridge"]
        a0 = xf((z0, 0))[0]
        a1 = xf((z1, 0))[0]
        for z in range(int(math.floor(a0)), int(math.floor(a1)) + 1):
            ys = [k[1] for k in s.cells if k[0] == 0 and k[2] == z]
            if not ys:
                continue
            t = (z - a0) / max(1.0, a1 - a0)
            for d in range(1, 1 + (tall if 0.5 < t < 0.92 else 1)):
                s.put(0, max(ys) + d, z, sp.get("ridge_mat", "back"))
    if sp.get("rump"):
        q = xf(sp["rump"])
        s.recolor("rump", lambda x, y, z, m: z + 0.5 < q[0] and q[1] - 2.6 < y + 0.5 < q[1] + 2.2, only=("coat", "belly"))
    if sp.get("dapple"):
        s.patches("coat", "back", sp["dapple"], 3, 7)
    s.ground()
    if pose.get("air"):
        s.cells = {(x, y + int(pose["air"]), z): m for (x, y, z), m in s.cells.items()}
    s.meta["kind"] = "animal"
    s.meta["stance"] = "air" if pose.get("air") else ("stride" if pose.get("stride") else "feet")
    return s


# Feet offsets: front right, front left, hind right, hind left; (forward, up) in voxels.
def gait(stride, lift=1):
    """Diagonal pairs: in walk_a the front right and hind left feet are planted ahead, the other two lift."""
    walk_a = {"feet": [(stride, 0), (-stride, lift), (-stride, lift), (stride, 0)], "stride": True}
    walk_b = {"feet": [(-stride, lift), (stride, 0), (stride, 0), (-stride, lift)], "stride": True}
    return walk_a, walk_b


def gallop(reach, rise=2):
    """run_a: stretched out, pushing off the hind feet; run_b: gathered, landing on the front feet."""
    run_a = {"feet": [(reach * 1.1, rise + 1), (reach * 0.8, rise), (-reach, 0), (-reach * 0.75, 1)], "pitch": 3, "stride": True}
    run_b = {"feet": [(-reach * 0.55, 0), (-reach * 0.3, 1), (reach * 0.8, rise), (reach * 0.55, rise - 1)], "pitch": -3, "crouch": 1, "stride": True}
    return run_a, run_b
