"""K rules: RNG stream names and config knob names used in data.

K301 a Stream constant (`MON_Response`) must be in SIM_CONTRACT §4.3, and a dotted registry name
     (`biome.quirks`) must be a `data/config/schema.json → rng_streams[].stream`.
K302 a knob name must be a `schema.json → knobs[].key` (or `<key>.min/.max`, or a requested alias).
Text marked requested/proposed/pending in the same `;` segment downgrades a miss to a warning; a name that is
already registered but still marked requested is reported as info so the marker can be dropped.
"""
from __future__ import annotations

import re

from .base import Finding, is_requested
from .rules_refs import _scan

DOTTED = r"[a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+"
LEAD = re.compile(rf"^\s*({DOTTED})\b")
PAREN = re.compile(rf"\(\s*({DOTTED})\b")
PROPOSED = re.compile(rf"\b(?:proposed|requested)\s+({DOTTED})\b")
STREAM_KEY = re.compile(r"(^|_)(rng_)?streams?$|^rng_stream$")
KNOB_KEY = re.compile(r"(^|_)knobs?$|^knobs?_requested$|^knob_requested$|^requested_knobs$|^knob_multipliers$")
SKIP_STREAM_KEYS = {"requested_streams", "stream_rule"}


def _texts(v, dict_values=True, dict_keys=False, list_dict_key=None):
    if isinstance(v, str):
        yield v
    elif isinstance(v, list):
        for x in v:
            if isinstance(x, str):
                yield x
            elif isinstance(x, dict) and list_dict_key and isinstance(x.get(list_dict_key), str):
                yield x[list_dict_key]
    elif isinstance(v, dict):
        if dict_keys:
            yield from (k for k in v if isinstance(k, str))
        if dict_values:
            yield from (x for x in v.values() if isinstance(x, str))


def _segments(text):
    for seg in text.split(";"):
        if seg.strip():
            yield seg


def _dotted_names(seg):
    names = []
    m = LEAD.match(seg)
    if m:
        names.append(m.group(1))
    names += PAREN.findall(seg)
    names += PROPOSED.findall(seg)
    return list(dict.fromkeys(names))


def rule_streams(repo, reg):
    out = []
    if not reg.rng_registry and not reg.stream_constants:
        return out
    domains = "|".join(sorted(reg.stream_domains, key=len, reverse=True)) or "ZZZ"
    const_re = re.compile(rf"\b((?:{domains})_[A-Z][A-Za-z0-9]*)\b")
    schema_consts = set()
    for s in (repo.schema or {}).get("rng_streams") or []:
        schema_consts |= {e for e in s.get("enum") or [] if isinstance(e, str)}
    known_consts = reg.stream_constants
    for rel, path, key, val in _scan(repo):
        if key in SKIP_STREAM_KEYS or not STREAM_KEY.search(key):
            continue
        for text in _texts(val):
            for seg in _segments(text):
                if "withdrawn" in seg:
                    continue   # names a request that was dropped, not a stream in use
                req = is_requested(seg)
                for c in const_re.findall(seg):
                    if c not in known_consts:
                        sev = "warn" if req else "error"
                        out.append(Finding("K301", sev, rel, c,
                                           f"Stream constant '{c}' is not in SIM_CONTRACT §4.3"
                                           + (" (marked requested)" if req else ""), path))
                    elif req and re.search(r"\brequested\b", seg) \
                            and re.search(rf"{re.escape(c)}[^;]*\brequested\b|\brequested[^;]*{re.escape(c)}", seg):
                        out.append(Finding("K301", "info", rel, c,
                                           f"'{c}' is marked requested but the contract already has it", path))
                for name in _dotted_names(seg):
                    if name in reg.knobs:
                        continue   # a knob named next to the stream
                    if name not in reg.rng_registry:
                        sev = "warn" if req else "error"
                        out.append(Finding("K301", sev, rel, name,
                                           f"RNG registry name '{name}' is not a schema.json rng_streams entry"
                                           + (" (marked requested)" if req else ""), path))
                    elif re.search(rf"{re.escape(name)}\s*\(?[^;)]*\)?\s*\[requested\]|{re.escape(name)} \(requested",
                                   seg):
                        out.append(Finding("K301", "info", rel, name,
                                           f"'{name}' is marked requested but schema.json already registers it", path))
    return out


def rule_knobs(repo, reg):
    out = []
    if not reg.knobs:
        return out
    aliases = set(((repo.schema or {}).get("requested_aliases") or {}))
    for rel, path, key, val in _scan(repo):
        if not KNOB_KEY.search(key) or rel.startswith("config/"):
            continue
        whole_req = "request" in key
        texts = _texts(val, dict_values=(key != "knob_multipliers"), dict_keys=(key == "knob_multipliers"),
                       list_dict_key="key")
        for text in texts:
            for seg in _segments(text):
                req = whole_req or is_requested(seg)
                for name in _dotted_names(seg):
                    base = re.sub(r"\.(min|max)$", "", name)
                    if name in reg.knobs or base in reg.knobs or name in aliases:
                        if req and not whole_req and re.search(rf"{re.escape(name)}\s*\((requested|proposed)", seg):
                            out.append(Finding("K302", "info", rel, name,
                                               f"knob '{name}' is marked requested but schema.json already has it",
                                               path))
                        continue
                    if name in reg.rng_registry:
                        continue   # a stream named next to the knob
                    sev = "warn" if req else "error"
                    out.append(Finding("K302", sev, rel, name,
                                       f"knob '{name}' is not in data/config/schema.json knobs"
                                       + (" (marked requested)" if req else ""), path))
    return out
