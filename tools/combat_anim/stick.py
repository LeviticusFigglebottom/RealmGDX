# Stick figures of stances and swing keys, from behind (the game camera's place) and from the right side, drawn from
# rig_stances.gd with the offline arm solver (kit.py). No Godot needed: a second, not a queue wait.
#   python stick.py <out.png> <name>[,<name>...] [weapon=sword|long|spear|axe|dagger|staff|bow] [stance=<stance>]
# A name is a stance layer ("shield_guard/ready") or a swing key ("shield_right_mid"). A swing key with no left arm takes
# the left arm of stance=<stance>/ready. Also prints where the left wrist and the weapon's tip stand in the hips' frame
# (voxels), and how far the left wrist is from its place in the stance (cm).
import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
STANCES = os.path.join(HERE, '..', '..', 'game', 'rig', 'rig_stances.gd')
WEAPONS = {'sword': (13.0, 2.5, 0), 'long': (17.0, 4.5, 5.0), 'spear': (22.0, 10.0, 8.0), 'axe': (17.0, 7.0, 8.0),
           'dagger': (5.5, 1.5, 0), 'staff': (16.0, 12.0, 0), 'bow': (0.0, 0.0, 0)}   # ahead of the fist, behind it, left hand


def ry(p, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return V(p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)


def solve(spec, stance_ready, weapon):
    """World-ish points (hips frame, voxels, y from the torso joint) of one pose."""
    hy = spec.get('hips', V(0, 0, 0))[1]; ty = spec.get('torso', V(0, 0, 0))[1]; hd = spec.get('head', V(0, 0, 0))[1]
    ho = spec.get('hips_offset', V(0, 0, 0)) * 2.0            # the soldier's legs are about twice the board's
    w = lambda p: ry(ry(p, ty), hy) + ho
    out = {'yaw': hy + ty, 'head': hy + ty + hd, 'w': w, 'ho': ho, 'hy': hy}
    ahead, behind, lgrip = WEAPONS[weapon]
    r = spec.get('r')
    if isinstance(r, dict):
        i = arm(-1, r)
        out['r'] = [w(i['sh']), w(i['elbow']), w(i['wrist'])]
        if 'fist' in r:
            f = to_body(r['fist']); z = n(r['fwd'])
            out['weapon'] = [w(f - z * behind), w(f + z * ahead)]
            out['fist_r'] = w(f)
            if lgrip and spec.get('gear_ik', V(1, 0, 0))[0] > 0.5 and not spec.get('free_l'):
                g = f + z * lgrip; sh = V(SH[0], SH[1], SH[2]); to = g - sh; d = min(np.linalg.norm(to), UPPER + LOWER - 0.01)
                a = math.acos(max(-1, min(1, (UPPER ** 2 + d * d - LOWER ** 2) / (2 * UPPER * d))))
                sa = n(np.cross(n(to), V(0.35, -0.3, 0.35))); e = sh + rot(n(to), sa, a) * UPPER
                out['l'] = [w(sh), w(e), w(sh + n(to) * d)]
    l = spec.get('l') if isinstance(spec.get('l'), dict) else (stance_ready or {}).get('l')
    if 'l' not in out and isinstance(l, dict):
        i = arm(1, l)
        out['l'] = [w(i['sh']), w(i['elbow']), w(i['wrist'])]
        o = l.get('out')
        if o is not None:
            out['shield'] = (w((i['elbow'] + i['wrist']) / 2 + n(o) * 0.8), ry(ry(n(o), ty), hy), w(i['wrist']) - w(i['elbow']))
    return out


def cam(view):
    # hips frame: x + = the figure's left, z forward; the ground is 15.5 voxels under the torso joint
    if view == 'behind':
        eye = V(0, 22.4 - 15.5 + 64 * math.sin(0.12), -64 * math.cos(0.12)); at = V(0, 22.4 - 15.5 + 1.6, 0)
    else:
        eye = V(-70, 4, 3); at = V(0, 4, 3)
    f = n(at - eye); rgt = n(np.cross(f, V(0, 1, 0))); up = np.cross(rgt, f)
    def proj(p):
        d = p - eye; z = np.dot(d, f)
        return (np.dot(d, rgt) / z, np.dot(d, up) / z, z)
    return proj


def draw(dr, ox, oy, size, pose, view):
    proj = cam(view); k = size * 1.9
    def P(p):
        x, y, z = proj(p); return (ox + size / 2 + x * k, oy + size * 0.52 - y * k, z)
    items = []
    def line(a, b, col, wd):
        A, B = P(a), P(b); items.append(((A[2] + B[2]) / 2, 'l', (A[:2], B[:2]), col, wd))
    def poly(pts, col):
        Q = [P(p) for p in pts]; items.append((sum(q[2] for q in Q) / len(Q), 'p', [q[:2] for q in Q], col, 0))
    w = pose['w']; ho = pose['ho']
    # torso box, head, legs
    for z0, col in ((-2.0, (150, 40, 30)), (2.8, (190, 60, 45))):
        poly([w(V(-4.1, 0, z0)), w(V(4.1, 0, z0)), w(V(4.1, 5.7, z0)), w(V(-4.1, 5.7, z0))], col)
    for x0 in (-4.1, 4.1):
        poly([w(V(x0, 0, -2.0)), w(V(x0, 0, 2.8)), w(V(x0, 5.7, 2.8)), w(V(x0, 5.7, -2.0))], (170, 50, 38))
    hc = w(V(0, 9.0, 0.4)); hf = ry(V(0, 0, 1), pose['head'])
    poly([hc + V(-2.6, -2.6, 0), hc + V(2.6, -2.6, 0), hc + V(2.6, 2.8, 0), hc + V(-2.6, 2.8, 0)], (150, 150, 160))
    line(hc, hc + hf * 4.0, (255, 220, 0), 2)
    for sx in (-1, 1):
        hip = ry(V(sx * 2.0, -1.0, 0), pose['hy']) + ho
        foot = V(sx * 2.6, -15.5, 0)
        line(hip, foot, (110, 90, 70), 7)
    for key, col in (('r', (210, 210, 215)), ('l', (160, 180, 215))):
        if key in pose:
            a, b, c = pose[key]; line(a, b, col, 6); line(b, c, col, 6)
    if 'weapon' in pose:
        line(pose['weapon'][0], pose['weapon'][1], (90, 200, 255), 3)
    if 'shield' in pose:
        c, o, fa = pose['shield']; fa = n(fa); v = n(np.cross(o, fa))
        poly([c + fa * 5 + v * 6, c - fa * 5 + v * 6, c - fa * 5 - v * 6, c + fa * 5 - v * 6], (200, 170, 110))
    gy = -15.5
    for gx in range(-24, 25, 8):
        line(V(gx, gy, -8), V(gx, gy, 40), (70, 80, 70), 1)
    line(V(-3, gy, 32), V(3, gy, 32), (255, 80, 80), 3)                 # the foe's place, 2 m ahead
    for it in sorted(items, key=lambda t: -t[0]):
        if it[1] == 'l': dr.line(it[2], fill=it[3], width=it[4])
        else: dr.polygon(it[2], fill=it[3], outline=(40, 20, 20))


if __name__ == '__main__':
    out = sys.argv[1]; names = sys.argv[2].split(','); weapon = 'sword'; stance = None
    for a in sys.argv[3:]:
        if a.startswith('weapon='): weapon = a[7:]
        if a.startswith('stance='): stance = a[7:]
    keys, st, consts = load(STANCES)
    sready = st.get(stance, {}).get('ready') if stance else None
    size = 300
    img = Image.new('RGB', (size * len(names), size * 2 + 20), (40, 46, 52)); dr = ImageDraw.Draw(img)
    base = solve(sready, None, weapon) if sready else None
    for c, nm in enumerate(names):
        spec = st[nm.split('/')[0]][nm.split('/')[1]] if '/' in nm else keys[nm]
        body = dict(spec)
        if sready and '/' not in nm:
            for k in ('gear_ik',):
                if k in sready and k not in body: body[k] = sready[k]
        p = solve(body, sready, weapon)
        draw(dr, c * size, 0, size, p, 'behind'); draw(dr, c * size, size, size, p, 'side')
        dr.text((c * size + 4, size * 2 + 4), nm, fill=(230, 230, 230))
        s = '%-24s yaw %+4.0f' % (nm, p['yaw'])
        if 'l' in p:
            s += '  L wrist (%.1f,%.1f,%.1f)' % tuple(p['l'][2])
            if base and 'l' in base: s += ' %.0f cm from guard' % (np.linalg.norm(p['l'][2] - base['l'][2]) * 6.25)
        if 'weapon' in p: s += '  fist (%.1f,%.1f,%.1f) tip (%.1f,%.1f,%.1f)' % (tuple(p['fist_r']) + tuple(p['weapon'][1]))
        print(s)
    img.save(out)
