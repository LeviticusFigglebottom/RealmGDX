"""Diagnostic for the dungeon views: VoxelWorld section meshes merged back into 64-column MeshInstances (vw=2),
so the instance partition equals the old path's. Adds _m1/_m2 captures next to capture_parity.py's."""
import os, sys
import numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(__file__))
import importlib.util
spec = importlib.util.spec_from_file_location('cp', os.path.join(os.path.dirname(__file__), 'capture_parity.py'))
OUT = os.path.expanduser(r'~\Documents\GitHub\RealmGDX\captures\world_parity')
views = sys.argv[1].split(',') if len(sys.argv) > 1 else ['room1', 'gallery', 'prison']
EXE = os.path.expanduser(r'~\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe')
PROJ = os.path.expanduser(r'~\Documents\GitHub\RealmGDX\spikes\world')
import subprocess
def cap(view, out):
    if os.path.exists(out): return
    subprocess.run([EXE, '--fixed-fps', '30', '--path', PROJ, '--script', 'res://tools/capture.gd', '--',
                    'res://scenes/dungeon/dungeon.tscn', out.replace(os.sep, '/'), '6', view, 'vw=2'],
                   cwd=PROJ, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
L = lambda p: np.asarray(Image.open(p).convert('RGB')).astype(np.int16)
d = lambda a, b: np.abs(a - b).max(axis=2).mean()
for v in views:
    b = os.path.join(OUT, f'dungeon_{v}')
    with ThreadPoolExecutor(2) as ex:
        list(ex.map(lambda o: cap(v, o), [b + '_m1.png', b + '_m2.png']))
    o1, o2, w1, w2, m1, m2 = (L(b + s) for s in ('_o1.png', '_o2.png', '_w1.png', '_w2.png', '_m1.png', '_m2.png'))
    print(v, f'o1o2={d(o1,o2):.3f} w1w2={d(w1,w2):.3f} m1m2={d(m1,m2):.3f} | o-w={np.mean([d(a,c) for a in (o1,o2) for c in (w1,w2)]):.3f}'
          f' o-m={np.mean([d(a,c) for a in (o1,o2) for c in (m1,m2)]):.3f} w-m={np.mean([d(a,c) for a in (w1,w2) for c in (m1,m2)]):.3f}', flush=True)
