"""Shared by the authoring scripts: a prop placement names its prop with "prop" (not "id": data packs merge list
rows by "id", and one room places the same prop many times)."""


def _fix(lst):
    for p in lst or []:
        if isinstance(p, dict) and "id" in p and "prop" not in p:
            p["prop"] = p.pop("id")


def placements(doc):
    for bp in doc.get("blueprints", []):
        _fix(bp.get("props"))
        for v in bp.get("variants", []):
            _fix(v.get("add"))
        for k, c in (bp.get("change") or {}).items():
            if not isinstance(c, dict):
                continue
            if k == "occupant":
                for blk in c.values():
                    if isinstance(blk, dict):
                        _fix(blk.get("add"))
            else:
                _fix(c.get("add"))
    return doc
