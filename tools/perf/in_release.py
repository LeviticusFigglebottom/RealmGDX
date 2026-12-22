#!/usr/bin/env python3
"""Runs one of our `extends SceneTree` scripts inside a RELEASE engine. A release engine takes neither --path nor --script, so the
whole project (tests and tools included) goes into one pack in which that script is the main loop, and engine and pack lie side by side.

  python tools/perf/in_release.py --godot <editor engine> --engine <release engine .exe> --dist <a packed game: its DLLs and data>
         --script res://tests/grand_audit/test_grand_full_game_e2e.gd --out <new folder> [--headless] [--user <folder>] [--timeout 900] [-- args...]

Prints the run's exit code; its output is <out>/log.txt. The script is checked for parse errors first: one that does not parse
leaves a release engine standing for ever. --user is where the game keeps user:// (a new folder: a cold start). To compare two
engines give both the SAME --out path in turn (use --keep): the theme's hash holds the path its pack was loaded from.
"""
import argparse
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main():
    own = sys.argv[1:]
    rest = own[own.index("--") + 1:] if "--" in own else []
    own = own[:own.index("--")] if "--" in own else own
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for x in ("godot", "engine", "dist", "script", "out"):
        ap.add_argument("--" + x, required=True)
    ap.add_argument("--user")
    ap.add_argument("--timeout", type=int, default=900)
    ap.add_argument("--headless", action="store_true")
    ap.add_argument("--keep", action="store_true", help="the folder may exist: its pack is used again, only the engine is exchanged")
    a = ap.parse_args(own)
    game = os.path.join(ROOT, "game")
    out = os.path.abspath(a.out)
    if os.path.exists(out) and not a.keep:
        sys.exit("%s is there already: a new folder, or --keep" % out)
    os.makedirs(os.path.join(out, "swap"), exist_ok=True)
    pack = os.path.join(out, "run.pck")
    if not os.path.exists(pack):
        p = subprocess.run([a.godot, "--headless", "--path", game, "--check-only", "--script", a.script], capture_output=True, text=True, errors="replace")
        if "ERROR" in p.stdout + p.stderr:
            sys.exit("does not parse:\n" + (p.stdout + p.stderr)[-2000:])

        def read(rel):
            with open(os.path.join(game, rel), encoding="utf-8") as fh:
                return fh.read()

        def swap(name, text):
            with open(os.path.join(out, "swap", name), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
            return os.path.join(out, "swap", name).replace("\\", "/")

        src = read(a.script[len("res://"):])
        if not src.startswith("extends "):
            sys.exit("the script must begin with `extends`: it is given a class name here")
        classes = read(".godot/global_script_class_cache.cfg")
        project = read("project.godot")
        assert classes.startswith("list=[") and project.count("run/main_scene=") == 1
        entry = ('{\n"base": &"SceneTree",\n"class": &"ReleaseLoop",\n"icon": "",\n"is_abstract": false,\n"is_tool": false,\n'
                 '"language": &"GDScript",\n"path": "%s"\n}, ' % a.script)
        swaps = {a.script: swap("loop.gd", "class_name ReleaseLoop\n" + src),
                 "res://.godot/global_script_class_cache.cfg": swap("classes.cfg", "list=[" + entry + classes[6:]),
                 "res://project.godot": swap("project.godot", project.replace("run/main_scene=", 'run/main_loop_type="ReleaseLoop"\nrun/main_scene='))}
        p = subprocess.run([a.godot, "--headless", "--path", game, "--script", "res://tools/perf/pack_project.gd", "--", "out=" + pack.replace("\\", "/")]
                           + ["swap=%s=%s" % kv for kv in swaps.items()], capture_output=True, text=True, errors="replace")
        if "error 0" not in p.stdout:
            sys.exit("no pack:\n" + (p.stdout + p.stderr)[-2000:])
        for f in os.listdir(a.dist):
            if f.endswith((".dll", ".so")):
                shutil.copy2(os.path.join(a.dist, f), out)
        shutil.copytree(os.path.join(a.dist, "data"), os.path.join(out, "data"), dirs_exist_ok=True)
    exe = os.path.join(out, "run.exe")
    shutil.copy2(a.engine, exe)
    env = dict(os.environ)
    user = os.path.abspath(a.user or os.path.join(out, "user"))
    os.makedirs(user, exist_ok=True)
    env["APPDATA"] = env["XDG_DATA_HOME"] = user
    with open(os.path.join(out, "log.txt"), "w", encoding="utf-8", errors="replace") as log:
        try:
            rc = subprocess.run([exe] + (["--headless"] if a.headless else []) + ["--"] + rest, cwd=out, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=a.timeout).returncode
        except subprocess.TimeoutExpired:
            rc = "none: stopped after %d s" % a.timeout
    print("in_release: exit code %s, %s" % (rc, os.path.join(out, "log.txt")))
    return 0 if rc == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
