"""R109: the POI <-> Situation link, checked both ways.

QUESTS.md §3: each Situation kind's `pois` list (quests/situation_kinds.json) names the biome POIs that seed it, and
"they match the POI catalogue's `situations` field" (biomes/_pois.json). This rule keeps the two sides in step:

- a POI that lists situation `s` must be in `s`'s `pois` list (finding filed on situation_kinds.json, which lacks it);
- a situation that lists POI `p` must be in `p`'s `situations` (finding filed on _pois.json, which lacks it);
- an unknown situation id in a POI's `situations`, or an unknown POI id in a kind's `pois`, is an error too.

A kind with no `pois` key (e.g. the contract-owned `fire`) counts as an empty list.
"""
from __future__ import annotations

from .base import Finding

PREL = "biomes/_pois.json"
SREL = "quests/situation_kinds.json"


def _kinds(sk):
    """{kind id: (pois list, json path)}. situation_kinds.json holds `kinds` as a list of {id, ...} rows; a dict of
    id -> row is accepted too."""
    kinds = sk.get("kinds") if isinstance(sk, dict) else None
    rows = []
    if isinstance(kinds, list):
        rows = [(k.get("id"), k, f"$.kinds[{i}]") for i, k in enumerate(kinds) if isinstance(k, dict)]
    elif isinstance(kinds, dict):
        rows = [(kid, k, f"$.kinds.{kid}") for kid, k in kinds.items() if isinstance(k, dict)]
    out = {}
    for kid, k, path in rows:
        if isinstance(kid, str):
            pois = k.get("pois")
            out[kid] = ([p for p in pois if isinstance(p, str)] if isinstance(pois, list) else [], path)
    return out


def _pois(cat):
    """{poi id: (situations list, json path)}."""
    out = {}
    for i, p in enumerate((cat or {}).get("pois") or []):
        if isinstance(p, dict) and isinstance(p.get("id"), str):
            sits = p.get("situations")
            out[p["id"]] = ([s for s in sits if isinstance(s, str)] if isinstance(sits, list) else [],
                            f"$.pois[{i}]")
    return out


def rule_poi_situation_link(repo, reg):
    out = []
    cat, sk = repo.get(PREL), repo.get(SREL)
    if not isinstance(cat, dict) or not isinstance(sk, dict):
        return out
    pois, kinds = _pois(cat), _kinds(sk)
    for pid, (sits, ppath) in pois.items():
        for s in sits:
            if s not in kinds:
                out.append(Finding("R109", "error", PREL, f"{pid}->{s}",
                                   f"POI '{pid}' lists situation '{s}', which is not a kind in {SREL}",
                                   f"{ppath}.situations"))
            elif pid not in kinds[s][0]:
                out.append(Finding("R109", "error", SREL, f"{s}<-{pid}",
                                   f"POI '{pid}' lists situation '{s}', but '{s}'.pois does not list '{pid}'",
                                   f"{kinds[s][1]}.pois"))
    for s, (plist, kpath) in kinds.items():
        for pid in plist:
            if pid not in pois:
                out.append(Finding("R109", "error", SREL, f"{s}->{pid}",
                                   f"situation '{s}' lists POI '{pid}', which is not in {PREL}", f"{kpath}.pois"))
            elif s not in pois[pid][0]:
                out.append(Finding("R109", "error", PREL, f"{pid}<-{s}",
                                   f"situation '{s}' lists POI '{pid}', but '{pid}'.situations does not list '{s}'",
                                   f"{pois[pid][1]}.situations"))
    return out
