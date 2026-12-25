"""No script may change the mixer's bus list without the audio lock.

Why: the engine mixes on its own thread. In Godot a661dfdbc (servers/audio/audio_server.cpp) these write what that thread
reads and take no lock: set_bus_send, add_bus, move_bus, set_bus_effect_enabled. The game died of the first of them
(null read in AudioServer::_mix_step), because the buses' sends were written again with every sound played.
These do take the lock: set_bus_count (bus_count =), remove_bus, set_bus_name, set_bus_layout, add_bus_effect,
remove_bus_effect, swap_bus_effects. The first four of them change the list itself, so they stand in ONE file, game/audio/audio_buses.gd.

  python tools/audio_bus_lint/audio_bus_lint.py [--root DIR]      exit 1 and a line for each call that may not be there
"""
import argparse, pathlib, re, sys

UNLOCKED = ("set_bus_send", "add_bus", "move_bus", "set_bus_effect_enabled")
ONE_PLACE = ("set_bus_count", "remove_bus", "set_bus_name", "set_bus_layout")
HOME = "game/audio/audio_buses.gd"
PLANTED = ("game/audio/tests/test_audio_buses.gd", "AudioServer.set_bus_send(i, &\"Master\")")   # the test that shows the crash on request (plant=1): this one line of it
CALL = re.compile(r"\b(%s)\b" % "|".join(UNLOCKED + ONE_PLACE))
COUNT = re.compile(r"\bAudioServer\s*\.\s*bus_count\s*(?:[-+*/%]?=)(?!=)|[\"']bus_count[\"']")


def code_of(line):
    """The line without its comment; strings stay, since call("add_bus") is a call too."""
    quote, i = "", 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                i += 1
            elif c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
        elif c == "#":
            return line[:i]
        i += 1
    return line


def findings(root):
    root = pathlib.Path(root)
    out = []
    for path in sorted((root / "game").rglob("*")):
        if path.suffix not in (".gd", ".tscn", ".tres", ".cs") or ".godot" in path.parts:
            continue
        rel = path.relative_to(root).as_posix()
        for n, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            code = code_of(line)
            if (rel, code.strip()) == PLANTED:
                continue
            names = [m.group(1) for m in CALL.finditer(code)] + (["bus_count ="] if COUNT.search(code) else [])
            for name in names:
                if name in UNLOCKED:
                    out.append("%s:%d  %s takes no audio lock: the mixer thread can die of it. AudioBuses.need() makes buses" % (rel, n, name))
                elif rel != HOME:
                    out.append("%s:%d  %s belongs in %s only" % (rel, n, name, HOME))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=pathlib.Path(__file__).resolve().parents[2])
    bad = findings(ap.parse_args(argv).root)
    print("\n".join(bad + ["audio_bus_lint: %s" % ("FAIL, %d" % len(bad) if bad else "ok, buses are made in one place, under the lock")]))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
