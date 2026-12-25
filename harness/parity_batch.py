"""Pixel-parity batch: per view, 2 reference captures + 1 ours (fixed fps), scored against the ref floor.
Usage: python parity_batch.py [filter]   -> captures/parity/<scene>_<view>_{r1,r2,o1}.png + parity.tsv"""
import subprocess, sys, os, numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
R = os.path.expanduser(r'~\Documents\GitHub\RealmGDX')
REF = (os.path.join(R, r'reference\engine\godot.windows.editor.x86_64.console.exe'), os.path.join(R, r'reference\game'))
OURS = (os.path.expanduser(r'~\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe'), os.path.join(R, r'ours\game'))
OUT = os.path.join(R, r'captures\parity'); os.makedirs(OUT, exist_ok=True)
flt = sys.argv[1] if len(sys.argv) > 1 else ''
views = [l.split() for l in open(os.path.join(R, 'harness', 'views.txt')) if l.strip() and flt in l]

def cap(eng, scene, view, out):
    if os.path.exists(out): return
    exe, proj = eng
    args = [exe, '--fixed-fps', '30', '--path', proj, '--script', 'res://tools/capture.gd', '--',
            f'res://scenes/{scene}/{scene}.tscn', out.replace(os.sep, '/'), '6', view]
    if scene == 'slice': args += ['tod=12', 'clouds=0.45']
    subprocess.run(args, cwd=proj, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)

def L(p): return np.asarray(Image.open(p).convert('RGB')).astype(np.int16)
def d(a, b): return np.abs(a - b).max(axis=2)

tsv = open(os.path.join(OUT, 'parity.tsv'), 'a')
for scene, view in views:
    base = os.path.join(OUT, f'{scene}_{view}')
    jobs = [(REF, base + '_r1.png'), (REF, base + '_r2.png'), (OURS, base + '_o1.png')]
    with ThreadPoolExecutor(2) as ex:
        list(ex.map(lambda j: cap(j[0], scene, view, j[1]), jobs))
    try:
        r1, r2, o1 = (L(base + s) for s in ('_r1.png', '_r2.png', '_o1.png'))
    except Exception as e:
        line = f'{scene}\t{view}\tERROR {e}'
    else:
        f, o = d(r2, r1), d(o1, r1)
        line = f'{scene}\t{view}\tfloor_mean={f.mean():.4f}\tours_mean={o.mean():.4f}\tfloor_ident={np.mean(f==0)*100:.2f}\tours_ident={np.mean(o==0)*100:.2f}\tratio={o.mean()/max(f.mean(),1e-6):.2f}'
    print(line, flush=True); tsv.write(line + '\n'); tsv.flush()
