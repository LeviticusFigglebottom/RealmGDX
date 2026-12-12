"""Load the design data, run the previews and build the summary dict."""

from __future__ import annotations

import fnmatch
import json
import os
from collections import Counter

from . import variety
from .grammar import Domains, Expander, Profile, Theme, Voice, core_symbol_ids, learn_domains
from .names import NameGrammar
from .rng import SplitMix64

DEFAULT_TOPICS = ["greeting", "haggle", "rumour", "request", "refusal", "threat", "barks"]
ROOT_EXCLUDE = ("menu.", "address.")  # menu labels and forms of address are not lines
EXTRA_ROOTS = {"greeting": ("greet.open",)}  # dispatcher called by conversation_flow.open ("greet"), not named in topics.json symbols
# docs/DIALOGUE.md reconciliation notes + voice.json selection.fragment_floor
FLOOR_PATTERNS = ["bark.idle.*", "rumour.situation", "request.kind.*", "request.offer",
                  "request.deadline_named", "request.giver_pleads"]
FLOOR_OVERRIDES = {"bark.guard.patrol": 16, "bark.hawker": 12}

# Context variables the sim fills into name formats (data/cultures/_shared.json `name_placeholders`,
# docs/CULTURES.md 5.2) that have no grammar rule. The preview fills them with plausible stub values
# so full-name variety is measured on realistic names instead of `{key}` gaps. Each entry is a list
# of [value, weight]. Override or extend with `--context file.json` (same shape); `--no-context` turns
# the stubs off.
CONTEXT_STUBS = {
    # birth order among sisters; most women have one or two sisters, few have five
    "ordinal_f": [["Maior", 3], ["Minor", 3], ["Tertia", 2], ["Quarta", 1], ["Quinta", 1]],
}

DEFAULT_PROFILES = [
    Profile("neutral", [0, 0, 0, 0, 0, 0, 0, 0], 0, 0, "every axis 0, mood 0, opinion 0"),
    Profile("timid_kind_baker", [-65, 70, 60, 0, 30, -30, 30, -20], 10, 20, "Timid, Kind, Honest, a little Pious"),
    Profile("cruel_hot_smith", [60, -70, 0, 20, -40, 30, 0, 75], -20, -40, "Bold, Cruel, Hot, wary of you"),
    Profile("greedy_liar_fence", [10, -10, -70, 75, -30, 50, -50, -10], 0, 0, "Greedy, Deceitful, Ambitious, Fickle"),
    Profile("pious_calm_priest", [0, 50, 50, -60, 80, -40, 60, -70], 30, 30, "Pious, Calm, Generous, Loyal, friendly"),
    Profile("bold_profane_sellsword", [80, -20, -20, 40, -70, 75, -40, 50], 0, -10, "Bold, Profane, Ambitious, Hot"),
]


def load_json(path: str):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def list_json(folder: str) -> list[str]:
    if not os.path.isdir(folder):
        return []
    return sorted(os.path.join(folder, f) for f in os.listdir(folder) if f.endswith(".json"))


def theme_name_of(data_root: str) -> str:
    themes = os.path.join(data_root, "themes")
    if os.path.isdir(os.path.join(themes, "fantasy")):
        return "fantasy"
    subs = sorted(d for d in os.listdir(themes)) if os.path.isdir(themes) else []
    return subs[0] if subs else "fantasy"


def load_profiles(path: str | None) -> list[Profile]:
    if not path:
        return list(DEFAULT_PROFILES)
    raw = load_json(path)
    return [Profile(p["id"], list(p["traits"]), int(p.get("mood", 0)), int(p.get("opinion", 0)), p.get("doc", ""),
                    str(p.get("role", "") or "")) for p in raw]


# =========================================================================== names


def _resolve_theme_path(data_root: str, culture_doc: dict, cid: str, theme: str) -> str:
    rel = culture_doc.get("theme_text")
    if rel:
        # theme_text is repo-relative ("data/themes/..."); data_root is the data folder
        cand = [os.path.join(os.path.dirname(os.path.abspath(data_root)), rel), os.path.join(data_root, rel)]
        if rel.startswith("data/"):
            cand.append(os.path.join(data_root, rel[len("data/"):]))
        for c in cand:
            if os.path.isfile(c):
                return c
    return os.path.join(data_root, "themes", theme, "cultures", cid + ".json")


def _format_for(formats: dict, sex: str) -> str | None:
    return formats.get("full_" + sex) or formats.get("full")


PLACEHOLDER_RULES = {
    "parent": ["given_m"],
    "nisba": ["nisba"],
    "cognomen": ["cognomen_random"],
    "hold": ["hold"],
}


def load_context(path: str | None, use_stubs: bool = True) -> dict:
    """The stub table for sim-supplied context variables: CONTEXT_STUBS, then `path` on top."""
    table = {k: [list(v) for v in vals] for k, vals in CONTEXT_STUBS.items()} if use_stubs else {}
    if path:
        doc = load_json(path)
        if not isinstance(doc, dict):
            raise ValueError(f"{path}: expected an object {{key: [[value, weight], ...]}}")
        for key, vals in doc.items():
            if not isinstance(vals, list) or not vals:
                raise ValueError(f"{path}: `{key}` needs a non-empty list of values")
            table[key] = [list(v) if isinstance(v, list) else [v, 1] for v in vals]
    return table


def stub_value(context: dict, key: str, rng: SplitMix64) -> str | None:
    vals = context.get(key) if context else None
    if not vals:
        return None
    i = rng.pick_weighted([float(v[1]) if len(v) > 1 else 1.0 for v in vals])
    return str(vals[max(i, 0)][0])


def realise_full(gram: NameGrammar, fmt: str, sex: str, rng: SplitMix64, epithets: dict, unfilled: Counter,
                 context: dict | None = None, stubbed: Counter | None = None) -> str:
    import re

    def fill(m):
        key = m.group(1)
        if key == "given":
            rules = ["given_" + sex]
        elif key == "child":
            rules = ["given_m" if rng.chance(0.5) else "given_f"]
        elif key == "family":
            rules = (["family_f"] if sex == "f" else []) + ["family"]
        elif key == "epithet":
            pool = [e for v in epithets.values() for e in (v if isinstance(v, list) else [v])]
            if pool:
                return rng.pick(sorted(pool))
            rules = []
        elif key.endswith("_f") or key.endswith("_m"):
            rules = [key]
        else:
            rules = PLACEHOLDER_RULES.get(key, [key])
        for r in rules:
            if r in gram.rules:
                return gram.realise(r, rng).raw  # finish once, on the whole name
        stub = stub_value(context, key, rng)
        if stub is not None:  # a sim-supplied context variable (CONTEXT_STUBS / --context)
            if stubbed is not None:
                stubbed[key] += 1
            return stub
        unfilled[key] += 1
        return "{" + key + "}"

    raw = re.sub(r"\{(\w+)\}", fill, fmt)
    from .names import finish

    return finish(raw, gram.capitalize)


def run_names(data_root: str, seed: int, n: int, theme: str, context: dict | None = None) -> dict:
    cult_dir = os.path.join(data_root, "cultures")
    results = {"cultures": {}, "issues": [], "overlap": []}
    given_sets = {}
    families = {}
    for path in list_json(cult_dir):
        cid = os.path.basename(path)[:-5]
        if cid.startswith("_"):
            continue
        doc = load_json(path)
        if "names" not in doc:
            continue
        tpath = _resolve_theme_path(data_root, doc, cid, theme)
        entry = {"language_family": doc.get("language_family"), "scheme": doc["names"].get("scheme"),
                 "theme_text": os.path.relpath(tpath, os.path.dirname(os.path.abspath(data_root))), "rules": {}}
        results["cultures"][cid] = entry
        families[cid] = doc.get("language_family")
        if not os.path.isfile(tpath):
            results["issues"].append({"severity": "error", "area": "names", "culture": cid,
                                      "msg": f"theme text file missing: {entry['theme_text']}"})
            continue
        tdoc = load_json(tpath)
        if "names" not in tdoc:
            results["issues"].append({"severity": "error", "area": "names", "culture": cid, "msg": "theme file has no `names` grammar"})
            continue
        gram = NameGrammar(tdoc["names"], cid)
        for pat, err in gram.bad_forbid:
            results["issues"].append({"severity": "error", "area": "names", "culture": cid, "msg": f"forbid regex does not compile: {pat!r} ({err})"})
        for rule, ref in gram.unknown_refs():
            results["issues"].append({"severity": "error", "area": "names", "culture": cid,
                                      "msg": f"rule `{rule}` references `<{ref}>`, which is not defined"})

        for rule, term, pat in gram.dead_terminals():
            results["issues"].append({"severity": "warning", "area": "names", "culture": cid,
                                      "msg": f"rule `{rule}` terminal `{term}` always matches forbid `{pat}`, so every name using it is redrawn"})
        found_vals = gram.context_values("found") or ["default"]
        biome_vals = gram.context_values("biome_family") or ["default"]
        contexts = [{"found": f, "biome_family": b} for f in found_vals for b in biome_vals]

        all_given = set()
        for rule in ("given_m", "given_f", "family", "settlement"):
            if rule not in gram.rules:
                if rule != "family" or doc["names"].get("scheme") not in ("single_with_boast",):
                    results["issues"].append({"severity": "warning", "area": "names", "culture": cid, "msg": f"no `{rule}` rule"})
                continue
            rng = SplitMix64.stream(seed, "names", cid, rule)
            texts, terms, forced, failures = [], [], [], Counter()
            attempts = 0
            for i in range(n):
                ctx = contexts[i % len(contexts)] if rule == "settlement" else {}
                d = gram.realise(rule, rng, ctx)
                texts.append(d.text)
                terms.extend(d.terminals)
                attempts += d.attempts
                if not d.accepted:
                    forced.append(d.text)
                for kind, det in d.failures:
                    failures[(kind, det)] += 1
            stats = variety.collision_stats(texts)
            space = max(gram.form_space(rule, c) for c in (contexts if rule == "settlement" else [{}]))
            stats.update({
                "form_space": space,
                "redraw_rate": round((attempts - n) / n, 3) if n else 0.0,
                "forced_keeps": len(forced),
                "forced_examples": sorted(set(forced))[:5],
                "top_fragments": variety.top_terminals(terms, n),
                "top_syllables": variety.top_syllables(texts),
                **variety.extremes(texts),
            })
            entry["rules"][rule] = stats
            for (kind, det), c in failures.items():
                results["issues"].append({"severity": "error", "area": "names", "culture": cid,
                                          "msg": f"`{rule}`: {kind} `{det}` in {c} draws"})
            if rule.startswith("given"):
                all_given.update(texts)
            if forced:
                results["issues"].append({"severity": "warning", "area": "names", "culture": cid,
                                          "msg": f"`{rule}`: {len(forced)}/{n} draws failed forbid/length 8 times and shipped anyway, e.g. {', '.join(sorted(set(forced))[:3])}"})
        given_sets[cid] = all_given

        # full names through the culture's own format
        formats = doc["names"].get("formats", {})
        rng = SplitMix64.stream(seed, "names", cid, "full")
        unfilled, stubbed = Counter(), Counter()
        fulls = []
        for i in range(n):
            sex = "m" if i % 2 == 0 else "f"
            fmt = _format_for(formats, sex)
            if not fmt:
                continue
            fulls.append(realise_full(gram, fmt, sex, rng, tdoc.get("epithets", {}), unfilled, context, stubbed))
        if fulls:
            st = variety.collision_stats(fulls)
            st.update(variety.extremes(fulls))
            entry["rules"]["full_name"] = st
        if unfilled:
            entry["format_placeholders_without_rule"] = dict(unfilled)
        if stubbed:
            entry["format_placeholders_stubbed"] = dict(stubbed)

        # golden samples: can the current grammar still produce them?
        samples = tdoc.get("samples", {}) if isinstance(tdoc.get("samples"), dict) else {}
        for rule in ("given_m", "given_f"):
            if rule not in gram.rules or not isinstance(samples.get(rule), list):
                continue
            forms = gram.enumerate_forms(rule)
            if forms is None:
                continue
            missing = sorted({s for s in samples[rule] if isinstance(s, str) and s not in forms})
            if missing:
                entry.setdefault("samples_not_producible", {})[rule] = missing
                results["issues"].append({"severity": "warning", "area": "names", "culture": cid,
                                          "msg": f"golden `samples.{rule}` the current grammar cannot produce: {', '.join(missing)}"})

    ids = sorted(given_sets)
    for i, a in enumerate(ids):
        for b in ids[i + 1:]:
            inter = given_sets[a] & given_sets[b]
            if inter:
                results["overlap"].append({"a": a, "b": b, "shared": len(inter), "examples": sorted(inter)[:5],
                                           "same_language_family": families.get(a) == families.get(b)})
    return results


# =========================================================================== dialogue


def load_theme(data_root: str, theme: str) -> tuple[Theme, dict]:
    t = Theme()
    folder = os.path.join(data_root, "themes", theme, "dialogue")
    extras = {}
    for path in list_json(folder):
        area = os.path.basename(path)[:-5]
        doc = load_json(path)
        if "symbols" in doc:
            t.add_file(area, doc)
        else:
            extras[area] = doc
    t.lexicon = extras.get("lexicon", {})
    return t, extras


def floor_targets(theme: Theme, core: dict, min_forms: int) -> dict[str, int]:
    targets = {}
    for name in theme.symbols:
        if any(fnmatch.fnmatchcase(name, p) for p in FLOOR_PATTERNS):
            targets[name] = min_forms
    for trig in core.get("barks.json", {}).get("triggers", []):
        if trig.get("repeat_s") and isinstance(trig.get("symbol"), str):
            targets[trig["symbol"]] = min_forms
    for name, floor in FLOOR_OVERRIDES.items():
        targets[name] = max(floor, targets.get(name, 0))
    return targets


def run_dialogue(data_root: str, seed: int, lines: int, theme_name: str, profiles: list[Profile],
                 topics: list[str], transforms: bool = True, state_transforms: bool = False) -> dict:
    core = {os.path.basename(p): load_json(p) for p in list_json(os.path.join(data_root, "dialogue"))}
    theme, _ = load_theme(data_root, theme_name)
    voice = Voice(core.get("voice.json", {}))
    core_ids = core_symbol_ids({k: v for k, v in core.items()})
    exprs = []
    for t in voice.voice.get("transforms", {}).get("list", []):
        exprs += [t[k] for k in ("when", "unless") if t.get(k)]
    # role and place multipliers read speaker.role and place/settlement paths: let the sampler draw those too
    exprs += [f"speaker.role == {r}" for r in sorted(voice.role_multipliers)]
    exprs += [str(pm.get("when", "")) for pm in voice.place_multipliers if pm.get("when")]
    domains: Domains = learn_domains(theme, exprs)
    exp = Expander(theme, voice, domains, transforms=transforms, state_transforms=state_transforms)

    out = {"symbols": len(theme.symbols), "fragments": sum(len(v) for v in theme.symbols.values()),
           "profiles": [{"id": p.id, "traits": p.traits, "mood": p.mood, "opinion": p.opinion, "doc": p.doc,
                         **({"role": p.role} if p.role else {})} for p in profiles],
           "topics": {}, "issues": [], "floor": {}}

    # ---- static checks
    for name, a, b in theme.duplicates:
        out["issues"].append({"severity": "error", "area": "dialogue", "msg": f"symbol `{name}` defined in both {a}.json and {b}.json"})
    for sym, ref in theme.unknown_refs():
        out["issues"].append({"severity": "error", "area": "dialogue", "symbol": sym,
                              "msg": f"`{sym}` ({theme.source[sym]}.json) references unknown symbol `#{ref}#`"})
    for sym, files in sorted(core_ids.items()):
        if sym not in theme.symbols and not sym.startswith("menu."):
            out["issues"].append({"severity": "error", "area": "dialogue", "symbol": sym,
                                  "msg": f"core {', '.join(files)} names `{sym}`, which the {theme_name} theme does not define"})
    for sym in theme.empty_symbols():
        out["issues"].append({"severity": "error", "area": "dialogue", "symbol": sym, "msg": f"`{sym}` has no fragments"})
    for sym in theme.no_unconditioned():
        out["issues"].append({"severity": "warning", "area": "dialogue", "symbol": sym,
                              "msg": f"`{sym}` has no fragment without `when` (a filter combination can leave it empty)"})

    # ---- fragment floor
    min_forms = int(voice.voice.get("selection", {}).get("fragment_floor", {}).get("min_forms", 8))
    targets = floor_targets(theme, core, min_forms)
    cap = max(64, max(targets.values(), default=8) * 4)
    floor_rows = []
    for name, floor in sorted(targets.items()):
        if name not in theme.symbols:
            floor_rows.append({"symbol": name, "floor": floor, "forms": 0, "capped": False, "ok": False, "missing": True})
            continue
        n_forms, capped = theme.forms(name, cap=cap)
        floor_rows.append({"symbol": name, "floor": floor, "forms": n_forms, "capped": capped, "ok": n_forms >= floor,
                           "own_fragments": len(theme.symbols[name])})
    reach = theme.reachable([r["symbol"] for r in floor_rows]) - set(targets)
    weak_helpers = []
    for name in sorted(reach):
        n_forms, capped = theme.forms(name, cap=min_forms)
        if n_forms < min_forms:
            weak_helpers.append({"symbol": name, "forms": n_forms})
    fails = [r for r in floor_rows if not r["ok"]]
    out["floor"] = {"min_forms": min_forms, "checked": len(floor_rows), "failing": fails,
                    "passing": len(floor_rows) - len(fails), "rows": floor_rows,
                    "weak_helpers_reachable": weak_helpers}
    if fails:
        groups: dict[str, list] = {}
        for r in fails:
            fam = r["symbol"].rsplit(".", 1)[0] + ".*" if r["symbol"].count(".") >= 2 else r["symbol"]
            groups.setdefault(fam, []).append(r)
        parts = []
        for fam, rows in sorted(groups.items(), key=lambda kv: -len(kv[1])):
            if len(rows) == 1:
                r = rows[0]
                parts.append(f"`{r['symbol']}` {'missing' if r.get('missing') else r['forms']}/{r['floor']}")
            else:
                lo, hi = min(r["forms"] for r in rows), max(r["forms"] for r in rows)
                parts.append(f"{len(rows)} × `{fam}` at {lo}-{hi} forms" if lo != hi else f"{len(rows)} × `{fam}` at {lo} forms")
        out["issues"].append({"severity": "warning", "area": "dialogue",
                              "msg": f"fragment floor: {len(fails)} of {len(floor_rows)} frequently heard symbols have fewer than "
                                     f"{min_forms} forms: " + "; ".join(parts)})

    # ---- sampling per topic x profile
    for topic in topics:
        names = theme.by_file.get(topic)
        if not names:
            out["issues"].append({"severity": "warning", "area": "dialogue", "msg": f"topic `{topic}`: no grammar file {topic}.json"})
            continue
        extra = set(EXTRA_ROOTS.get(topic, ()))
        roots = [s for s in names if (s in core_ids or s in extra) and not s.startswith(ROOT_EXCLUDE)]
        if not roots:
            referenced = set()
            for s in theme.symbols:
                referenced |= theme.children(s)
            roots = [s for s in names if s not in referenced and not s.startswith(ROOT_EXCLUDE)]
        tentry = {"roots": roots, "profiles": {}}
        for prof in profiles:
            rng = SplitMix64.stream(seed, "dialogue", topic, prof.id)
            lines_out, failures, transforms_used = [], Counter(), Counter()
            fail_examples = {}
            for i in range(lines):
                root = roots[i % len(roots)]
                ln = exp.expand_line(root, prof, rng)
                lines_out.append(ln.text)
                transforms_used.update(ln.transforms)
                for kind, sym, via in ln.failures:
                    failures[(kind, sym)] += 1
                    fail_examples.setdefault((kind, sym), {"root": root, "via": via, "line": ln.text})
            st = variety.collision_stats(lines_out)
            st.update(variety.extremes(lines_out, k=2))
            st["top_ngrams"] = variety.top_ngrams(lines_out)
            st["failed_lines"] = sum(1 for _ in failures.elements())
            st["failures"] = [{"kind": k, "symbol": s, "count": c, **fail_examples[(k, s)]} for (k, s), c in sorted(failures.items(), key=lambda kv: (-kv[1], kv[0]))]
            st["transforms"] = dict(transforms_used)
            tentry["profiles"][prof.id] = st
        # per-topic roll-up across profiles
        allp = tentry["profiles"].values()
        tentry["unique_ratio_mean"] = round(sum(p["unique_ratio"] for p in allp) / max(1, len(tentry["profiles"])), 4)
        tentry["failures_total"] = sum(p["failed_lines"] for p in allp)
        out["topics"][topic] = tentry
        seen = set()
        for p in tentry["profiles"].values():
            for f in p["failures"]:
                key = (f["kind"], f["symbol"])
                if key in seen:
                    continue
                seen.add(key)
                out["issues"].append({"severity": "error" if f["kind"] == "unknown_symbol" else "warning", "area": "dialogue",
                                      "symbol": f["symbol"],
                                      "msg": f"topic `{topic}`: {f['kind']} `{f['symbol']}` while expanding `{f['root']}` (via {f['via'] or f['root']})"})
    return out
