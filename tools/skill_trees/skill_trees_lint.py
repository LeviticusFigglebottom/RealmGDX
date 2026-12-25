#!/usr/bin/env python3
"""Cloud SK: skill trees lint (data/progression/skill_trees/, docs/cloud/sk/DESIGN.md).

Checks, each a finding code:
  ST01 shape: six attributes, three or four skills each, every skill file present, about twenty skills
  ST02 tiers: every skill has tiers 1..N, each with exactly one perk on side a and one on side b
  ST03 wired: every perk has a `legacy` perk that exists (data/combat/perks.json) or at least one effect
  ST04 key: every effect key is registered (rules.json or a skill file `effect_keys`), with op, min, max, consumer
  ST05 scope: an effect's scope is one of its key's scopes
  ST06 bounds: an effect's value lies within its key's [min, max]
  ST07 worth it: |value - identity| >= the key's min_step (default 0.10 for a multiplier, 10% of the range for an add)
  ST08 a real choice: the two perks of a tier do not carry the same set of keys (not the same thing, bigger/smaller)
  ST09 consumer: a key a perk uses names a consumer file that exists and contains the key's token (default the key)
  ST10 sources: every skill has a source; every source's skill exists and its hook file contains the source id
  ST11 words: the default theme names and describes every attribute, skill and perk; the second theme names every
       attribute and skill
  ST12 ids: perk ids are unique over all skills
  ST13 acts (docs/cloud/sk/ACTS.md): every perk is marked `kind` act or number, and the mark is true (an act carries a key
       whose registry entry has `act`); `act` names an input action that exists or a card ("card:<where>"); every skill has
       an act by level 50 (tier 2); an act by tier 2 is described in the second theme's own words
Usage: skill_trees_lint.py [--root DIR] [--json OUT]. Exit 1 on any finding.
"""
from __future__ import annotations

import argparse
import json
import os
import sys

DEFAULT_THEME = "fantasy"
SECOND_THEMES = ["prehistoric"]
SCOPES = {"self", "party", "band", "town"}


def _load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def _perk(files: dict, pid: str) -> dict:
    return next((p for f in files.values() for p in f.get("perks", []) if p.get("id") == pid), {})


def lint(root: str, only: set[str] | None = None) -> list[dict]:
    out: list[dict] = []

    def add(code, where, msg):
        out.append({"code": code, "where": where, "msg": msg})

    base = os.path.join(root, "data", "progression", "skill_trees")
    rules_path = os.path.join(base, "rules.json")
    if not os.path.exists(rules_path):
        add("ST01", rules_path, "rules.json missing")
        return out
    rules = _load(rules_path)
    tiers = int(rules.get("rules", {}).get("tiers", 10))
    keys = dict(rules.get("effect_keys", {}))
    attrs = rules.get("attributes", [])
    if len(attrs) != 6:
        add("ST01", "rules.json", f"{len(attrs)} attributes, want 6")
    skill_ids: list[str] = []
    files: dict[str, dict] = {}
    for a in attrs:
        sk = a.get("skills", [])
        if not 3 <= len(sk) <= 4:
            add("ST01", f"attribute {a.get('id')}", f"{len(sk)} skills, want 3 or 4")
        for s in sk:
            skill_ids.append(s)
            p = os.path.join(base, f"{s}.json")
            if only and s not in only:
                continue
            if not os.path.exists(p):
                add("ST01", f"{s}.json", "skill file missing")
                continue
            files[s] = _load(p)
            keys.update(files[s].get("effect_keys", {}))
    if only:
        skill_ids = [s for s in skill_ids if s in only]
    elif not 18 <= len(skill_ids) <= 22:
        add("ST01", "rules.json", f"{len(skill_ids)} skills, want about 20")
    legacy_ids = set()
    lp = os.path.join(root, "data", "combat", "perks.json")
    if os.path.exists(lp):
        legacy_ids = {p["id"] for p in _load(lp).get("perks", [])}

    actions = set()
    ap = os.path.join(root, "data", "input", "actions.json")
    if os.path.exists(ap):
        actions = {x["id"] for x in _load(ap).get("actions", [])}
    for k, reg in sorted(keys.items()):
        how = reg.get("act")
        if how is not None and not (str(how).startswith("card:") and len(str(how)) > 5) and how not in actions:
            add("ST13", k, f"act by {how!r}: neither an input action nor a card")
    early_acts: list[str] = []

    used_keys: set[str] = set()
    seen_ids: dict[str, str] = {}
    all_perk_ids: list[str] = []
    for s, f in files.items():
        by_tier: dict[int, dict[str, dict]] = {}
        for p in f.get("perks", []):
            pid = p.get("id", "")
            all_perk_ids.append(pid)
            if pid in seen_ids:
                add("ST12", pid, f"perk id also in {seen_ids[pid]}")
            seen_ids[pid] = s
            t = int(p.get("tier", 0))
            side = p.get("side", "")
            if side not in ("a", "b"):
                add("ST02", pid, f"side {side!r}")
                continue
            if side in by_tier.setdefault(t, {}):
                add("ST02", pid, f"tier {t} side {side} twice")
            by_tier[t][side] = p
            effs = p.get("effects", [])
            is_act = any("act" in keys.get(e.get("key", ""), {}) for e in effs)
            if p.get("kind") != ("act" if is_act else "number"):
                add("ST13", pid, f"marked {p.get('kind')!r} but it is {'an act' if is_act else 'a number'}")
            if is_act and t <= 2:
                early_acts.append(pid)
            leg = p.get("legacy", "")
            if leg and leg not in legacy_ids:
                add("ST03", pid, f"legacy perk {leg!r} unknown")
            if not effs and not leg:
                add("ST03", pid, "no effect and no legacy perk")
            for e in effs:
                k = e.get("key", "")
                reg = keys.get(k)
                if reg is None:
                    add("ST04", pid, f"key {k!r} not registered")
                    continue
                for need in ("op", "min", "max", "consumer"):
                    if need not in reg:
                        add("ST04", k, f"registry entry lacks {need}")
                used_keys.add(k)
                sc = e.get("scope", "self")
                scopes = reg.get("scopes", ["self"])
                if sc not in SCOPES or sc not in scopes:
                    add("ST05", pid, f"{k}: scope {sc!r} not in {scopes}")
                v = float(e.get("value", 0))
                lo, hi = float(reg.get("min", -1e18)), float(reg.get("max", 1e18))
                if not lo <= v <= hi:
                    add("ST06", pid, f"{k}: {v} outside [{lo}, {hi}]")
                mul = reg.get("op") == "mul"
                ident = 1.0 if mul else 0.0
                step = reg.get("min_step")
                if step is None:
                    step = 0.10 if mul else 0.10 * (hi - lo) if hi - lo < 1e17 else 0.0
                if abs(v - ident) + 1e-9 < float(step):
                    add("ST07", pid, f"{k}: {v} is a token change (min step {step})")
        for t in range(1, tiers + 1):
            pair = by_tier.get(t, {})
            if set(pair) != {"a", "b"}:
                add("ST02", f"{s} tier {t}", f"sides {sorted(pair)}, want a and b")
                continue
            ka = {e.get("key") + "@" + e.get("scope", "self") for e in pair["a"].get("effects", [])}
            kb = {e.get("key") + "@" + e.get("scope", "self") for e in pair["b"].get("effects", [])}
            if pair["a"].get("legacy"):
                ka.add("legacy:" + pair["a"]["legacy"])
            if pair["b"].get("legacy"):
                kb.add("legacy:" + pair["b"]["legacy"])
            if ka == kb:
                add("ST08", f"{s} tier {t}", f"both perks carry {sorted(ka)}")
        extra = set(by_tier) - set(range(1, tiers + 1))
        if extra:
            add("ST02", s, f"tiers {sorted(extra)} beyond 1..{tiers}")
        if not any(seen_ids.get(p) == s for p in early_acts):
            add("ST13", s, "no act by level 50 (tiers 1 and 2)")
        srcs = f.get("sources", {})
        if not srcs:
            add("ST10", s, "no source: the skill cannot be learned by doing")
        for sid, src in srcs.items():
            if src.get("skill") != s:
                add("ST10", sid, f"source skill {src.get('skill')!r} is not {s!r}")
            hook = src.get("hook", "")
            hp = os.path.join(root, hook) if hook else ""
            if not hook or not os.path.exists(hp):
                add("ST10", sid, f"hook file {hook!r} missing")
            else:
                with open(hp, encoding="utf-8") as hf:
                    if f'"{src.get("token", sid)}"' not in hf.read():
                        add("ST10", sid, f"hook {hook} never names {src.get('token', sid)!r}")

    for k in sorted(used_keys):
        reg = keys[k]
        c = reg.get("consumer", "")
        cp = os.path.join(root, c) if c else ""
        if not c or not os.path.exists(cp):
            add("ST09", k, f"consumer {c!r} missing")
            continue
        token = reg.get("token", k)
        with open(cp, encoding="utf-8") as cf:
            if token not in cf.read():
                add("ST09", k, f"consumer {c} never reads {token!r}")

    def words(theme):
        tb = os.path.join(root, "data", "themes", theme, "progression", "skill_trees")
        w = {"attributes": {}, "skills": {}, "perks": {}}
        rp = os.path.join(tb, "rules.json")
        if os.path.exists(rp):
            w["attributes"] = _load(rp).get("attributes", {})
        for s in skill_ids:
            p = os.path.join(tb, f"{s}.json")
            if os.path.exists(p):
                d = _load(p)
                w["skills"][s] = d.get("skill", {})
                w["perks"].update(d.get("perks", {}))
        return w

    dw = words(DEFAULT_THEME)
    for a in attrs:
        e = dw["attributes"].get(a["id"], {})
        if not e.get("name") or not e.get("doc"):
            add("ST11", f"{DEFAULT_THEME} attribute {a['id']}", "name or doc missing")
    for s in skill_ids:
        e = dw["skills"].get(s, {})
        if not e.get("name") or not e.get("doc"):
            add("ST11", f"{DEFAULT_THEME} skill {s}", "name or doc missing")
    for pid in all_perk_ids:
        e = dw["perks"].get(pid, {})
        if not e.get("name") or not e.get("doc"):
            add("ST11", f"{DEFAULT_THEME} perk {pid}", "name or doc missing")
    for th in SECOND_THEMES:
        tw = words(th)
        for a in attrs:
            if not tw["attributes"].get(a["id"], {}).get("name"):
                add("ST11", f"{th} attribute {a['id']}", "name missing")
        for s in skill_ids:
            if not tw["skills"].get(s, {}).get("name"):
                add("ST11", f"{th} skill {s}", "name missing")
        for pid in early_acts:
            if any(".act_" in e.get("key", "") for e in _perk(files, pid).get("effects", [])) and not tw["perks"].get(pid, {}).get("doc"):
                add("ST13", f"{th} perk {pid}", "an act without this theme's words")
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=os.path.join(os.path.dirname(__file__), "..", ".."))
    ap.add_argument("--json", default="")
    ap.add_argument("--only", default="", help="comma-separated skill ids: check only these skills (a part in progress)")
    a = ap.parse_args(argv)
    findings = lint(os.path.abspath(a.root), set(x for x in a.only.split(",") if x) or None)
    for f in findings:
        print(f"{f['code']} {f['where']}: {f['msg']}")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(findings, f, indent=1)
    print(f"skill_trees_lint: {len(findings)} finding(s)")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
