# Re-expresses a stance's arms when its trunk is turned further, so that fists and weapon stay where they were in the world.
#   python turn_key.py <old hips yaw> <old torso yaw> <new hips yaw> <new torso yaw>  r|l fist|wrist x y z  [fwd x y z] [up x y z] [pole x y z] [out x y z]
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aim import *
a = sys.argv[1:]
oh, ot, nh, nt = map(float, a[:4]); rest = a[5:]
turn = (oh + ot) - (nh + nt)
i = 0; out = []
while i < len(rest):
    k = rest[i]; v = V(*map(float, rest[i + 1:i + 4])); i += 4
    if k in ('fist', 'wrist'):
        w = inv_to_body(ry(to_body(v), turn))
    else:
        w = ry(v, turn)
    out.append('%s = %s' % (k, fmt(w)))
print('%s = {%s}' % (a[4], ', '.join(out)))
