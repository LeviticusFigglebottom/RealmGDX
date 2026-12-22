"""M1 Track V gate 1, pixel half, full coverage: every view in harness/views.txt (27 slice + 57 dungeon).
Per view: o1, o2 = VoxelVolume path, w1, w2 = VoxelWorld 64^3 section path (both in spikes/world, stock beta5);
dungeon views also f1, f2 = the fork (reference engine on a scratch COPY of reference/game, so reference/ is never
written). Slice views pin voxels with voxcache (the fern race, see M1_TRACK_V.md 4); the fork's slice was already
compared in captures/parity (M0).
Metric (parity_batch.py): whole-frame max-channel diff, mean over the 4 cross pairs, ratio to the mean of the two
paths' run-to-run floors; plus the maskdiff idea (w1 vs o1 on pixels both paths reproduce exactly).
PRE-DECLARED verdict per comparison: PASS if ratio <= 1.25 or (cross - floor) <= 0.10; else FLAG.
Usage: python -I capture_parity_all.py <fork_project_copy> [filter] -> captures/world_parity_v2/*.png + parity_all.tsv"""
import os, subprocess, sys
import numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor

R = os.path.expanduser(r'~\Documents\GitHub\RealmGDX')
EXE = os.path.expanduser(r'~\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe')
FORK = os.path.join(R, r'reference\engine\godot.windows.editor.x86_64.console.exe')
PROJ = os.path.join(R, r'spikes\world')
FPROJ = sys.argv[1]
OUT = os.path.join(R, r'captures\world_parity_v2')
os.makedirs(OUT, exist_ok=True)
flt = sys.argv[2] if len(sys.argv) > 2 else ''
VIEWS = [tuple(l.split()) for l in open(os.path.join(R, 'harness', 'views.txt')) if l.strip() and flt in l]


def cap(scene, view, tag):
    out = os.path.join(OUT, f'{scene}_{view}_{tag}.png')
    if os.path.exists(out):
        return
    fork = tag[0] == 'f'
    exe, proj = (FORK, FPROJ) if fork else (EXE, PROJ)
    args = [exe, '--fixed-fps', '30', '--path', proj, '--script', 'res://tools/capture.gd', '--',
            f'res://scenes/{scene}/{scene}.tscn', out.replace(os.sep, '/'), '6', view]
    if not fork:
        args.append('vw=%d' % (tag[0] == 'w'))
    if scene == 'slice':
        args += ['tod=12', 'clouds=0.45'] + ([] if fork else ['voxcache=res://cache/region_vox.bin'])
    subprocess.run(args, cwd=proj, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)


def L(p):
    return np.asarray(Image.open(p).convert('RGB')).astype(np.int16)


def d(a, b):
    return np.abs(a - b).max(axis=2)


def tags(scene):
    return ['o1', 'o2', 'w1', 'w2'] + (['f1', 'f2'] if scene == 'dungeon' else [])


# warm caches (user://) once per project so parallel runs don't race on writing them
if any(s == 'dungeon' for s, _ in VIEWS):
    cap('dungeon', VIEWS[[s for s, _ in VIEWS].index('dungeon')][1], 'o1')
    cap('dungeon', VIEWS[[s for s, _ in VIEWS].index('dungeon')][1], 'f1')
jobs = [(s, v, t) for s, v in VIEWS for t in tags(s)]
with ThreadPoolExecutor(3) as ex:
    list(ex.map(lambda j: cap(*j), jobs))


def verdict(cross, floor):
    return 'PASS' if cross / max(floor, 1e-6) <= 1.25 or cross - floor <= 0.10 else 'FLAG'


tsv = open(os.path.join(OUT, 'parity_all.tsv'), 'w')
tsv.write('scene\tview\tfloor_old\tfloor_vw\tcross_ow\tratio_ow\tverdict_ow\tstable_pct\tstable_ident_pct\tfloor_fork\tcross_fw\tratio_fw\tverdict_fw\tcross_fo\n')
for scene, view in VIEWS:
    base = os.path.join(OUT, f'{scene}_{view}_')
    try:
        I = {t: L(base + t + '.png') for t in tags(scene)}
    except Exception as e:
        line = f'{scene}\t{view}\tERROR {e}'
    else:
        fo, fw = d(I['o1'], I['o2']).mean(), d(I['w1'], I['w2']).mean()
        cow = float(np.mean([d(I[w], I[o]).mean() for w in ('w1', 'w2') for o in ('o1', 'o2')]))
        fl = (fo + fw) / 2
        stable = (d(I['o1'], I['o2']) == 0) & (d(I['w1'], I['w2']) == 0)
        ms = d(I['w1'], I['o1'])[stable]
        line = f'{scene}\t{view}\t{fo:.4f}\t{fw:.4f}\t{cow:.4f}\t{cow / max(fl, 1e-6):.2f}\t{verdict(cow, fl)}\t{stable.mean() * 100:.1f}\t{np.mean(ms == 0) * 100 if ms.size else 100:.3f}'
        if scene == 'dungeon':
            ff = d(I['f1'], I['f2']).mean()
            cfw = float(np.mean([d(I[w], I[f]).mean() for w in ('w1', 'w2') for f in ('f1', 'f2')]))
            cfo = float(np.mean([d(I[o], I[f]).mean() for o in ('o1', 'o2') for f in ('f1', 'f2')]))
            fl2 = (ff + fw) / 2
            line += f'\t{ff:.4f}\t{cfw:.4f}\t{cfw / max(fl2, 1e-6):.2f}\t{verdict(cfw, fl2)}\t{cfo:.4f}'
    print(line, flush=True)
    tsv.write(line + '\n')
    tsv.flush()
