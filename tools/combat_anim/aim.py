# Draw a two-handed (or one-handed) hold AT a target, in the hips frame, and write it back as a torso-frame key.
# Round thirteen (combat-anim): the spear and halberd point converges on the foe (2 m ahead on the centre line at chest
# height), so the keys are drawn from where the fists and the point should stand in the world, not as a direction in the
# turned trunk's frame. Offline (kit.py's solver); Godot's probe_aim.gd says what the real body makes of it.
#   python aim.py key hy ty hox hoy hoz  fx fy fz  tx ty tz  [lgrip=8] [roll=deg]
#     hy ty: hips and torso yaw (degrees, - = the chest to his right); ho*: hips_offset (the key's, unscaled)
#     f*: the rear (right) fist in the hips frame (voxels; x + = his left, y from the torso joint, z forward)
#     t*: the aim point (the default foe: 0 4.2 32)
# Prints the key's r = {...} and the arms' numbers (wrist fold/side, depth in the torso, face).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *


def ry(p, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return V(p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)


def inv_to_body(p):
    yb = p[1]
    if yb <= SH[1]:
        d = (-TO_BODY[1] + math.sqrt(TO_BODY[1] ** 2 + 4 * FALL * (SH[1] - yb))) / (2 * FALL)
    else:
        d = -(yb - SH[1]) / TO_BODY[1]
    return V(p[0] / TO_BODY[0], BOARD_SH[1] - d, p[2] / TO_BODY[2])


def to_torso(P, hy, ty, ho):
    return ry(ry(P - ho, -hy), -ty)


def design(hy, ty, ho, F, T, lgrip=8.0, roll=0.0, up_hint=None, iters=6, thrust=False):
    """F, T in the hips frame (voxels). Returns the key's r spec (torso/board frame) and the solved numbers."""
    hoV = ho * 2.0
    fb = to_torso(F, hy, ty, hoV)            # fist, body frame
    tb = to_torso(T, hy, ty, hoV)
    z = n(tb - fb)
    fist = inv_to_body(fb)
    up = n(up_hint) if up_hint is not None else n(V(0, 1, 0) - z * z[1])
    spec = None
    for _ in range(iters):
        up = n(up - z * np.dot(up, z))
        spec = dict(fist=fist, fwd=z, up=up, pole=V(-1.0, -0.5, 0.0))
        i = arm(-1, spec)
        f = n(i['elbow'] - i['wrist'])
        # the forearm's ideal leave (kit: hand[1] = y*0.966 - z*0.257): solve up so that hand[1] runs along the forearm
        fy = n(f - z * np.dot(f, z))
        target_up = n(fy * 0.96638998 + z * 0.25708055 * 0 )
        up = n(up * 0.5 + target_up * 0.5)
    if roll:
        # turned about the haft after the wrist's best (round fourteen: the halberd's blade along the line to the foe)
        spec = dict(spec, up=n(rot(spec['up'], z, math.radians(roll))))
    i = arm(-1, spec)
    g = fb + z * lgrip                         # the lead hand on the haft, body frame
    sh = V(SH[0], SH[1], SH[2]); to = g - sh; dl = np.linalg.norm(to)
    d = min(dl, UPPER + LOWER - 0.01)
    a = math.acos(max(-1, min(1, (UPPER ** 2 + d * d - LOWER ** 2) / (2 * UPPER * d))))
    sa = n(np.cross(n(to), V(0.35, -0.3, 0.35))); e = sh + rot(n(to), sa, a) * UPPER
    ldepth = arm_depth(sh, sh + n(to) * d, e)
    w = lambda p: ry(ry(p, ty), hy) + hoV
    tip = fb + z * 22.0
    return dict(spec=spec, info=i, lead=w(g), lead_reach=dl - (UPPER + LOWER), ldepth=ldepth, lface=before_face(e, sh + n(to) * d),
                tipw=w(tip), fistw=w(fb), elbow=w(i['elbow']))


def fmt(v):
    return 'Vector3(%.2f, %.2f, %.2f)' % tuple(v)


def report(name, r):
    s = r['spec']; i = r['info']
    print('%s: r = {fist = %s, fwd = %s, up = %s, pole = %s}' % (name, fmt(s['fist']), fmt(s['fwd']), fmt(s['up']), fmt(s['pole'])))
    print('   R wrist fold %.0f side %.0f (wex %+.2f) depth %.2f face %.2f elbow %.0f miss %.1f | lead %s reach %+.1f depth %.2f face %.2f | tip %s fist %s elbow %s' % (
        i['fold'], i['side'], i['wex'], i['depth'], i['face'], i['elbow_deg'], i['miss'],
        '(%.1f,%.1f,%.1f)' % tuple(r['lead']), r['lead_reach'], r['ldepth'], r['lface'], '(%.1f,%.1f,%.1f)' % tuple(r['tipw']),
        '(%.1f,%.1f,%.1f)' % tuple(r['fistw']), '(%.1f,%.1f,%.1f)' % tuple(r['elbow'])))


if __name__ == '__main__':
    a = sys.argv[1:]
    name = a[0]; hy, ty = float(a[1]), float(a[2]); ho = V(*map(float, a[3:6])); F = V(*map(float, a[6:9])); T = V(*map(float, a[9:12]))
    kw = {}
    for x in a[12:]:
        k, v = x.split('=')
        kw[k] = float(v)
    report(name, design(hy, ty, ho, F, T, **kw))
