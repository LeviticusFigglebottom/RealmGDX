"""R112: every field that names a SituationKind holds a bare SituationKind id.

PR #10 put a sentence into a machine-read field (`requires.situation` in structures/types/dark.json became
"threat (plague: …)"), and nothing caught it: R106 only looks at identifier-shaped strings, and R109 only at POIs.
This rule looks at every key named `situation` or `situations`, in every file under data/ (so `requires.situation`,
`sim_responses[].situation`, POI `situations` lists and the rest), and checks the value:

- a string must be a SituationKind id, bare: no words, no parentheses, no `kind: note` (error);
- a list must hold only such strings (one finding per bad item);
- a dict is a table keyed by kind (e.g. the theme lexicon's `situations`), so each key must be a kind id;
- any other value (number, bool, null) is an error.

The ids are SIM_CONTRACT §6.11's SituationKind enum (the same ids as quests/situation_kinds.json, whose core_index R106
keeps in step). Without a contract the rule falls back to the ids in quests/situation_kinds.json.

Free text goes in a sibling `*_doc` key (`situation_doc`), which this rule never reads, because only the exact keys
`situation` and `situations` are checked.

Deliberate exceptions are listed in SKIP and LEAD below, each with its reason, and in docs/DATALINT.md.
"""
from __future__ import annotations

import difflib
import re
from fnmatch import fnmatch

from .base import Finding
from .rules_refs import IDENT, _scan

KEYS = {"situation", "situations"}
SK_REL = "quests/situation_kinds.json"

# (file glob, JSON path regex, reason): not a SituationKind field at all, so not checked.
SKIP = [
    ("dialogue/topics.json", r"^\$\.topics\[\d+\]\.symbols\.situation$",
     "a dialogue symbol name (`rumour.situation`), not a kind: `symbols` maps a beat to its text symbol"),
    ("dialogue/context.json", r"^\$\.variables\.situation$",
     "the declaration of the dialogue variable `situation` (its fields and their types), not a value"),
]

# (file glob, JSON path regex, reason): design prose that a person reads, kept as prose on purpose. The value may
# go on in words, but it must *start* with a SituationKind id (or `none`), so a misspelt kind is still caught.
LEAD = [
    ("combat/defeat.json", r"^\$\.outcomes\[\d+\]\.situation$",
     "a human summary of the outcome; the machine-read field is the sibling `situation_kind` (checked by R106)"),
    ("quests/*_templates.json", r"^\$\.templates\[\d+\]\.preconditions\b.*\.situation$",
     "quest preconditions are written as readable predicates (\"siege active at $place\"), like their "
     "`filter` and `exists` siblings"),
]
LEAD_WORDS = {"none"}
LEAD_RE = re.compile(r"^([a-z][a-z0-9_]*)(?![a-z0-9_])")


def _match(table, rel, path):
    for glob, rx, _why in table:
        if fnmatch(rel, glob) and re.search(rx, path):
            return True
    return False


def _kind_ids(repo, reg):
    if reg.situation_kinds:
        return set(reg.situation_kinds)
    kinds = (repo.get(SK_REL) or {}).get("kinds") if isinstance(repo.get(SK_REL), dict) else None
    if isinstance(kinds, list):
        return {k.get("id") for k in kinds if isinstance(k, dict) and isinstance(k.get("id"), str)}
    if isinstance(kinds, dict):
        return {k for k in kinds if isinstance(k, str)}
    return set()


def _short(v, n=60):
    s = v if isinstance(v, str) else repr(v)
    return s if len(s) <= n else s[: n - 1] + "…"


def _hint(token, kinds):
    close = difflib.get_close_matches(token, sorted(kinds), n=1, cutoff=0.75) if isinstance(token, str) else []
    return f" (did you mean '{close[0]}'?)" if close else ""


def _check_id(rel, path, key, v, kinds, out):
    """One value that must be a bare kind id."""
    if isinstance(v, str) and v in kinds:
        return
    if not isinstance(v, str):
        msg = f"'{key}' holds {type(v).__name__} {_short(v)}; it must be a SituationKind id"
    elif not IDENT.match(v):
        lead = LEAD_RE.match(v)
        named = f" It reads as '{lead.group(1)}' plus prose." if lead and lead.group(1) in kinds else ""
        msg = (f"'{key}' holds prose '{_short(v)}', not a bare SituationKind id.{named} Put the id alone in "
               f"'{key}' and the words in a sibling '{key}_doc'")
    else:
        msg = f"'{key}': '{v}' is not a SituationKind in SIM_CONTRACT §6.11{_hint(v, kinds)}"
    out.append(Finding("R112", "error", rel, f"{key}:{_short(v, 40)}", msg, path))


def rule_situation_ids(repo, reg):
    out = []
    kinds = _kind_ids(repo, reg)
    if not kinds:
        return out
    for rel, path, key, val in _scan(repo):
        if key not in KEYS or _match(SKIP, rel, path):
            continue
        if _match(LEAD, rel, path):
            m = LEAD_RE.match(val) if isinstance(val, str) else None
            if not m or (m.group(1) not in kinds and m.group(1) not in LEAD_WORDS):
                first = m.group(1) if m else _short(val, 20)
                out.append(Finding("R112", "error", rel, f"{key}:{_short(val, 40)}",
                                   f"'{key}' prose '{_short(val)}' must start with a SituationKind id or 'none'; "
                                   f"it starts with '{first}'{_hint(first, kinds)}", path))
            continue
        if isinstance(val, list):
            for i, item in enumerate(val):
                _check_id(rel, f"{path}[{i}]", key, item, kinds, out)
        elif isinstance(val, dict):
            for k in val:
                if k not in kinds:
                    out.append(Finding("R112", "error", rel, f"{key}:{_short(k, 40)}",
                                       f"'{key}' is keyed by SituationKind, but '{_short(k)}' is not one"
                                       f"{_hint(k, kinds)}", f"{path}.{k}"))
        else:
            _check_id(rel, path, key, val, kinds, out)
    return out
