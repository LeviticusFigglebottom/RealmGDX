"""M1 Track V gate 1 (pixel half): VoxelWorld render path vs the VoxelVolume path, same project, same frozen voxels.
Per view: two captures of the old path (o1, o2: the run-to-run noise floor) and one of the VoxelWorld path (w1).
Method as harness/parity_batch.py (whole-frame max-channel diff, mean and % identical, ratio to the floor) plus
harness/maskdiff.py (w1 vs o1 only on pixels where o1 == o2).
Usage: python -I capture_parity.py [filter]  -> captures/world_parity/<scene>_<view>_{o1,o2,w1}.png + world_parity.tsv"""
import os, subprocess, sys
import numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor

R = os.path.expanduser(r'~\Documents\GitHub\RealmGDX')
EXE = os.path.expanduser(r'~\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe')
PROJ = os.path.join(R, r'spikes\world')
OUT = os.path.join(R, r'captures\world_parity')
os.makedirs(OUT, exist_ok=True)
VIEWS = [('slice', v) for v in ('overview', 'village', 'close', 'region', 'forest', 'lake', 'farm', 'falls', 'gable', 'deepwood')] + \
        [('dungeon', v) for v in ('hall', 'entrance', 'gallery', 'room1', 'prison')]
flt = sys.argv[1] if len(sys.argv) > 1 else ''
VIEWS = [v for v in VIEWS if flt in f'{v[0]} {v[1]}']


def cap(scene, view, out, vw):
    if os.path.exists(out):
        return
    args = [EXE, '--fixed-fps', '30', '--path', PROJ, '--script', 'res://tools/capture.gd', '--',
            f'res://scenes/{scene}/{scene}.tscn', out.replace(os.sep, '/'), '6', view, f'vw={vw}']
    if scene == 'slice':
        args += ['tod=12', 'clouds=0.45', 'voxcache=res://cache/region_vox.bin']
    subprocess.run(args, cwd=PROJ, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)


def L(p):
    return np.asarray(Image.open(p).convert('RGB')).astype(np.int16)


def d(a, b):
    return np.abs(a - b).max(axis=2)


# warm the dungeon cache (user://) once so parallel runs don't race on writing it
if any(s == 'dungeon' for s, _ in VIEWS):
    cap('dungeon', 'hall', os.path.join(OUT, 'dungeon_hall_o1.png'), 0)

tsv = open(os.path.join(OUT, 'world_parity.tsv'), 'a')
for scene, view in VIEWS:
    base = os.path.join(OUT, f'{scene}_{view}')
    jobs = [(base + '_o1.png', 0), (base + '_w1.png', 1), (base + '_o2.png', 0), (base + '_w2.png', 1)]
    with ThreadPoolExecutor(2) as ex:
        list(ex.map(lambda j: cap(scene, view, j[0], j[1]), jobs))
    try:
        o1, o2, w1, w2 = (L(base + s) for s in ('_o1.png', '_o2.png', '_w1.png', '_w2.png'))
    except Exception as e:
        line = f'{scene}	{view}	ERROR {e}'
    else:
        fo, fw = d(o2, o1), d(w2, w1)                  # run-to-run noise of each path
        cross = [d(w, o) for w in (w1, w2) for o in (o1, o2)]
        floor = (fo.mean() + fw.mean()) / 2
        cm = float(np.mean([c.mean() for c in cross]))
        ci = float(np.mean([np.mean(c == 0) for c in cross])) * 100
        fi = (np.mean(fo == 0) + np.mean(fw == 0)) * 50
        stable = (fo == 0) & (fw == 0)                 # maskdiff idea: pixels both paths reproduce exactly
        ms = d(w1, o1)[stable]
        line = (f'{scene}	{view}	floor_old={fo.mean():.4f}	floor_vw={fw.mean():.4f}	cross={cm:.4f}	ratio={cm / max(floor, 1e-6):.2f}'
                f'	floor_ident={fi:.2f}	cross_ident={ci:.2f}	stable={stable.mean() * 100:.1f}	cross_on_stable_ident={np.mean(ms == 0) * 100:.3f}'
                f'	cross_on_stable_max={int(ms.max()) if ms.size else 0}')
    print(line, flush=True)
    tsv.write(line + '\n')
    tsv.flush()
