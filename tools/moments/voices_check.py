#!/usr/bin/env python3
"""The voices of the places (data/surfacing/place_voices.json, docs/cloud/y/VOICES.md): is every row whole?
V1 shape and required words; V2 lengths (a greeting 120, any other line 240); V3 only {name} {place} {town}; V4 `done` names real ends of the
kind's moment, and every titled end is answered; V5 two ways, a step, a consequence, something that stays; V6 `at` is self, town, slot: or spot:;
V7 no line stands twice; V8 no key named, no number of a system; V9 what is to be done is said in the step's or the ways' labels (a verb first).
--self-test plants a fault for each. Usage: voices_check.py [--self-test] [kind/slot ...]"""
import copy, json, os, re, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FILE = os.path.join(ROOT, "data/surfacing/place_voices.json")
BAD = re.compile(r"\b(quest|journal|inventory|click on|button to|press|NPC|HP|XP|level \d)\b", re.I)


def ends(kind):
    p = os.path.join(ROOT, "data/surfacing/moments", kind + ".json")
    if not os.path.exists(p):
        return []
    return [e["id"] for e in json.load(open(p, encoding="utf-8"))["ends"] if e.get("title")]


def maybe(kind):
    """Ends that have a title in one of the tales only: they may be answered."""
    p = os.path.join(ROOT, "data/surfacing/moments", kind + ".json")
    if not os.path.exists(p):
        return []
    return [k for t in json.load(open(p, encoding="utf-8"))["tales"] for k, e in t.get("ends", {}).items() if e.get("title")]


def lines(row):
    """(where, text, most letters)"""
    for k, ls in row.get("greet", {}).items():
        for s in ls:
            yield "greet." + k, s, 120
    for a in row.get("asks", []):
        says = a.get("says")
        yield "ask." + a["id"] + ".label", a.get("label", ""), 120
        if isinstance(says, dict):
            for k, v in says.items():
                for kk, ls in (v.items() if isinstance(v, dict) else [(k, v)]):
                    for s in ls:
                        yield "ask.%s.%s" % (a["id"], kk), s, 240
        else:
            for s in says or []:
                yield "ask." + a["id"], s, 240
    for n, t in enumerate(row.get("things") or [row.get("thing", {})]):
        for k in ("hook", "ask", "objective"):
            yield "thing%d.%s" % (n, k), t.get(k, ""), 240
        st = t.get("step", {})
        for k in ("label", "says", "objective"):
            yield "thing%d.step.%s" % (n, k), st.get(k, ""), 360
        for w in t.get("ways", []):
            for k in ("label", "says", "did"):
                yield "thing%d.%s.%s" % (n, w.get("id"), k), w.get(k, ""), 360
            yield "thing%d.%s.after" % (n, w.get("id")), w.get("after", {}).get("text", ""), 240
    yield "gone", row.get("gone", ""), 300


def check(key, row, seen):
    out = []
    kind = key.split("/")[0]
    for k in ("names", "manner", "greet", "want", "asks", "gone"):
        if not row.get(k):
            out.append("V1 no " + k)
    for sex, ns in row.get("names", {}).items():
        if len(set(ns)) < 4:
            out.append("V1 fewer than four names for " + sex)
    for k in ("first", "again", "after"):
        if not row.get("greet", {}).get(k):
            out.append("V1 no greeting " + k)
    for where, s, most in lines(row):
        if not s.strip():
            out.append("V1 empty: " + where)
        if len(s) > most:
            out.append("V2 %s has %d letters of %d" % (where, len(s), most))
        for p in re.findall(r"\{([^}]*)\}", s):
            if p not in ("name", "place", "town"):
                out.append("V3 {%s} in %s" % (p, where))
        if BAD.search(s):
            out.append("V8 %s: %s" % (where, BAD.search(s).group(0)))
        if len(s) > 30:
            if s in seen:
                out.append("V7 %s stands also at %s" % (where, seen[s]))
            seen[s] = key + " " + where
    mom = [a for a in row.get("asks", []) if a["id"] == "moment"]
    want = ends(kind)
    if want:
        done = mom[0].get("says", {}).get("done", {}) if mom and isinstance(mom[0].get("says"), dict) else {}
        for e in want:
            if e not in done:
                out.append("V4 says nothing of the end " + e)
        for e in done:
            if e not in want and e not in maybe(kind):
                out.append("V4 the moment has no end " + e)
    for t in row.get("things") or [row.get("thing", {})]:
        ws = t.get("ways", [])
        if len(ws) != 2 or len({w.get("id") for w in ws}) != 2:
            out.append("V5 not two ways")
        if not t.get("title") or not t.get("step"):
            out.append("V5 no title or step")
        for w in ws:
            if not w.get("stays") or not w.get("after", {}).get("days"):
                out.append("V5 %s: nothing stays, or no days" % w.get("id"))
        for a in [t.get("step", {}).get("at", "")] + [w.get("at", "") for w in ws]:
            if not re.match(r"^(self|town|slot:[a-z_]+|spot:[a-z_:0-9]+)$", a):
                out.append("V6 at '%s'" % a)
        for lab in [t.get("step", {}).get("label", "")] + [w.get("label", "") for w in ws]:
            if lab[:1] in "\"'" and len(lab) < 12 or len(lab.split()) < 2:
                out.append("V9 a label that tells nothing: " + lab)
    return out


def run(d, only=()):
    seen, n, bad = {}, 0, 0
    for key, row in d["voices"].items():
        if only and key not in only:
            continue
        n += 1
        for f in check(key, row, seen):
            bad += 1
            print("%s: %s" % (key, f))
    return n, bad


def self_test(d):
    key = "lighthouse/lightkeeper"
    def planted(f):
        e = {"voices": {key: copy.deepcopy(d["voices"][key])}}
        f(e["voices"][key])
        return check(key, e["voices"][key], {})
    faults = {
        "V1": lambda r: r.pop("gone"), "V2": lambda r: r["greet"]["first"].append("x" * 121), "V3": lambda r: r["greet"]["first"].append("Well, {hero}."),
        "V4": lambda r: r["asks"][-1]["says"]["done"].pop("lost"), "V5": lambda r: r["thing"]["ways"].pop(), "V6": lambda r: r["thing"]["step"].update(at="bell"),
        "V7": lambda r: r["greet"]["again"].append(r["greet"]["first"][0]), "V8": lambda r: r["greet"]["first"].append("Press it."), "V9": lambda r: r["thing"]["step"].update(label="Bell"),
    }
    miss = [k for k, f in faults.items() if not any(x.startswith(k) for x in planted(f))]
    clean = check(key, d["voices"][key], {})
    print("voices_check: %d of %d planted faults caught; the model row: %s" % (len(faults) - len(miss), len(faults), clean or "whole"))
    return 1 if miss or clean else 0


if __name__ == "__main__":
    data = json.load(open(FILE, encoding="utf-8"))
    args = sys.argv[1:]
    if "--self-test" in args:
        sys.exit(self_test(data))
    n, bad = run(data, [a for a in args if "/" in a])
    print("voices_check: %d rows, %d wrong" % (n, bad))
    sys.exit(1 if bad else 0)
