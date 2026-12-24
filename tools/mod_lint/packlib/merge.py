"""Merge one overlay document onto a base document: add, override and remove rows by id.

The rules are the ones in docs/prod/packs/DESIGN.md "Merge semantics" and are mirrored line for line by
game/core/packs/data_pack_merge.gd. Nothing here touches the file system.
"""
from __future__ import annotations

import copy

from .spec import Spec, dig, row_ids

_MISSING = object()

SEVERITY = {"reject": "error", "noop": "warn", "warn": "warn"}
APPEND_ONLY_REASON = ("rows of this registry cannot be removed or reordered: saves, built-in tables or the "
                      "game's own code refer to them")
ADD_ONLY_REASON = "this file is the game's own and stays as it is; give yours a name and an id of its own"
CORE_FILE_REASON = "a file the game ships cannot be removed; change or remove rows inside it instead"
STRUCTURE_REASON = "only rows can be removed; this key is part of the file's structure (set it to a new value instead)"
MAX_REPORT_FIELD = 300
# Characters that would let pack text forge or reorder report lines: controls, line and paragraph separators,
# and the direction marks and overrides.
_UNSAFE_CODES = frozenset(list(range(0, 32)) + [0x7F, 0x85, 0x2028, 0x2029, 0x200E, 0x200F, 0x061C, 0xFEFF]
                          + list(range(0x202A, 0x202F)) + list(range(0x2066, 0x206A)))


def plain(text: str) -> str:
    """Pack text as it may appear in a report: one line, bounded, nothing that hides or reorders characters."""
    out = []
    for ch in text[:MAX_REPORT_FIELD]:
        code = ord(ch)
        out.append("\\u%04x" % code if code in _UNSAFE_CODES else ch)
    if len(text) > MAX_REPORT_FIELD:
        out.append("...")
    return "".join(out)


class Report:
    """Every decision the resolver made, in the order it made it."""

    def __init__(self, limit: int = 5000):
        self.events: list[dict] = []
        self.limit = limit
        self.dropped = 0

    def add(self, action, layer, rel="", where="", row_id="", prev="", reason=""):
        if len(self.events) >= self.limit:
            self.dropped += 1
            return
        self.events.append({"action": action, "severity": SEVERITY.get(action, "info"), "layer": plain(layer),
                            "file": plain(rel), "where": plain(where), "id": plain(row_id), "previous": prev,
                            "reason": plain(reason)})

    def mark(self) -> int:
        return len(self.events)

    def rollback(self, mark: int) -> None:
        del self.events[mark:]

    def count(self, severity: str) -> int:
        return sum(1 for e in self.events if e["severity"] == severity)


class Ctx:
    def __init__(self, spec: Spec, rel: str, layer: str, report: Report, owners: dict, base_owner: str):
        self.spec = spec
        self.rel = rel
        self.layer = layer
        self.report = report
        self.owners = owners          # (collection path, row id) -> layer that last wrote the row
        self.base_owner = base_owner  # layer that supplied the base document
        self.took_file = False        # set when this layer added or replaced the whole file
        self.reference = None         # shape_of the core files of the same registry, to hold a new file to
        self.shapes: dict = {}        # collection place -> shape_of its rows as this layer found them
        self.folded: dict = {}        # collection place -> {lower-case row id: row id}
        self.gone_owner = ""          # the layer that removed this file, when a lower layer had it and it is gone

    def event(self, action, where="", row_id="", prev="", reason=""):
        self.report.add(action, self.layer, self.rel, where, row_id, prev, reason)


# ---------------------------------------------------------------------------------------------- content
def check_content(doc, spec: Spec) -> str:
    """'' when a parsed pack document is inside every limit, else the first reason it is not."""
    lim = spec.limits
    dkey = spec.directive_key
    nodes = 0
    stack = [(doc, 1)]
    while stack:
        node, depth = stack.pop()
        nodes += 1
        if nodes > lim["max_nodes_per_file"]:
            return "more than %d values" % lim["max_nodes_per_file"]
        if isinstance(node, dict):
            if depth > lim["max_depth"]:
                return "nested deeper than %d levels" % lim["max_depth"]
            for k, v in node.items():
                if len(k) > lim["max_key_chars"]:
                    return "a key is longer than %d characters" % lim["max_key_chars"]
                if k == dkey:
                    if not isinstance(v, str) or v not in spec.directives:
                        return "'%s' must be one of %s" % (dkey, ", ".join(sorted(spec.directives)))
                    continue
                reason = _check_string(k, spec)
                if reason:
                    return reason
                stack.append((v, depth + 1))
        elif isinstance(node, list):
            if depth > lim["max_depth"]:
                return "nested deeper than %d levels" % lim["max_depth"]
            for v in node:
                stack.append((v, depth + 1))
        elif isinstance(node, str):
            if len(node) > lim["max_string_chars"]:
                return "a string is longer than %d characters" % lim["max_string_chars"]
            reason = _check_string(node, spec)
            if reason:
                return reason
        elif isinstance(node, float) and (node != node or node in (float("inf"), float("-inf"))):
            return "a number is not finite"
    return ""


def _check_string(s: str, spec: Spec) -> str:
    if "\x00" in s:
        return "a string holds a NUL character"
    if any(rx.fullmatch(s) for rx in spec.allowed_resource_res):
        return ""
    # Anywhere in the text, not only at its start: a loader may join strings, and rich text can name a resource.
    low = s.lower()
    for part in spec.forbidden_parts:
        if part in low:
            return "resource path '%s' is not allowed in a pack" % s[:80]
    if _looks_absolute(s):
        return "absolute file path '%s' is not allowed in a pack" % s[:80]
    if _names_a_resource_file(s, spec):
        return "file name '%s' is not allowed in a pack" % s[:80]
    if ".." in low:
        for seg in s.replace("\\", "/").split("/"):
            if _strip_edges(seg) == "..":
                return "path with '..' is not allowed in a pack: '%s'" % s[:80]
    return ""


def _names_a_resource_file(s: str, spec: Spec) -> bool:
    """One word that ends in a script, scene, resource, library or font extension: a loader that takes a file
    name from data would open it."""
    dot = s.rfind(".")
    if dot < 0 or s[dot + 1:].lower() not in spec.resource_extensions:
        return False
    return not any(ord(ch) <= 32 for ch in s)


def _strip_edges(s: str) -> str:
    """Godot's String.strip_edges: drops leading and trailing characters at or below U+0020."""
    a, b = 0, len(s)
    while a < b and ord(s[a]) <= 32:
        a += 1
    while b > a and ord(s[b - 1]) <= 32:
        b -= 1
    return s[a:b]


def _looks_absolute(s: str) -> bool:
    """'/x', '\\x' or 'C:/x': a string that an OS would read as a path from the root of a drive."""
    t = _strip_edges(s)
    if len(t) < 2:
        return False
    if t[0] in "/\\" and ord(t[1]) > 32:
        return True
    return (("A" <= t[0] <= "Z") or ("a" <= t[0] <= "z")) and t[1] == ":" and len(t) >= 3 and t[2] in "/\\"


def _directive(v, spec: Spec):
    if isinstance(v, dict):
        return v.get(spec.directive_key)
    return None


def _strip(v, spec: Spec):
    if isinstance(v, dict) and spec.directive_key in v:
        return {k: x for k, x in v.items() if k != spec.directive_key}
    return v


def _has_directive(v, spec: Spec) -> bool:
    stack = [v]
    while stack:
        node = stack.pop()
        if isinstance(node, dict):
            if spec.directive_key in node:
                return True
            stack.extend(node.values())
        elif isinstance(node, list):
            stack.extend(node)
    return False


def _kind(v) -> str:
    if isinstance(v, dict):
        return "object"
    if isinstance(v, list):
        return "list"
    if isinstance(v, str):
        return "text"
    if isinstance(v, bool):
        return "true/false"
    if isinstance(v, (int, float)):
        return "number"
    return "null"


def _same_kind(base, over) -> bool:
    """A value keeps the kind the loader was written for. Only a null in the lower layer accepts any plain value."""
    kb, ko = _kind(base), _kind(over)
    return kb == ko or (kb == "null" and ko not in ("object", "list"))


# ---------------------------------------------------------------------------------------------- siblings alike
# What a loader was written against is the data the game ships. A value a pack adds or changes is therefore held
# to the shape of its siblings (the other rows of its collection, the other files of its registry, or the value
# it replaces), at every depth: the same kind of value under the same key, the same kind of item in the same
# list. Nothing here knows what a key means, so no model kind (voxel grid, mesh, rig) is assumed; a key the
# siblings do not have is free, unless every entry beside it is a container (a map of rows), which it then must
# be too.
ROWS_TAIL = "the rows already there have"
FILES_TAIL = "the game's own files of this kind have"
VALUE_TAIL = "the value it replaces has"


def _new_shape() -> dict:
    return {"kinds": set(), "keys": {}, "items": None}


def _shape_add(shape: dict, v) -> None:
    shape["kinds"].add(_kind(v))
    if isinstance(v, dict):
        for k, x in v.items():
            _shape_add(shape["keys"].setdefault(k, _new_shape()), x)
    elif isinstance(v, list):
        if shape["items"] is None:
            shape["items"] = _new_shape()
        for x in v:
            _shape_add(shape["items"], x)


def _shape_merge(into: dict, other: dict) -> None:
    into["kinds"] |= other["kinds"]
    for k, sub in other["keys"].items():
        _shape_merge(into["keys"].setdefault(k, _new_shape()), sub)
    if other["items"] is not None:
        if into["items"] is None:
            into["items"] = _new_shape()
        _shape_merge(into["items"], other["items"])


def shape_of(values) -> dict:
    """The shape a set of sibling values has between them: {kinds, keys: {key: shape}, items: shape or None}."""
    shape = _new_shape()
    for v in values:
        _shape_add(shape, v)
    return shape


def _shape_each(shape: dict) -> dict:
    """The shape of "any entry" of an object: every key's shape merged. Worked out on first need."""
    if "each" not in shape:
        each = _new_shape()
        for sub in shape["keys"].values():
            _shape_merge(each, sub)
        shape["each"] = each
    return shape["each"]


def siblings_alike(cand, shape, tail: str, path: str = "") -> str:
    """'' when `cand` has, wherever it and its siblings both have a value, a kind of value the siblings use
    there. `tail` ends the reason; `path` is the dotted place inside the entry."""
    if shape is None:
        return ""
    kinds = shape["kinds"]
    kind = _kind(cand)
    if kinds and kind not in kinds:
        # Siblings that only ever hold null say nothing about a plain value; they do rule out a container.
        if kinds != {"null"} or kind in ("object", "list"):
            return "'%s' is %s; %s %s" % (path or "(the entry)", kind, tail, " or ".join(sorted(kinds)))
    if isinstance(cand, dict):
        keys = shape["keys"]
        for k, v in cand.items():
            child = k if path == "" else path + "." + k
            reason = ""
            if k in keys:
                reason = siblings_alike(v, keys[k], tail, child)
            elif keys:
                each = _shape_each(shape)
                if each["kinds"] in ({"object"}, {"list"}):
                    reason = siblings_alike(v, each, tail, child)
            if reason:
                return reason
    elif isinstance(cand, list) and shape["items"] is not None:
        for x in cand:
            reason = siblings_alike(x, shape["items"], tail, path + "[]")
            if reason:
                return reason
    return ""


def _list_kinds_reason(base: list, over: list) -> str:
    """'' when a list replaced whole holds only the kinds of value it held before."""
    have = {_kind(v) for v in base}
    if not have:
        return ""
    for v in over:
        if _kind(v) not in have:
            return "the list held %s, the pack puts %s in it" % (" or ".join(sorted(have)), _kind(v))
    return ""


def _shape_reason(base, doc) -> str:
    """'' when `doc` has every top-level key of `base` with the same kind (a file replaced whole)."""
    if not isinstance(base, dict) or not isinstance(doc, dict):
        return ""
    for k, bv in base.items():
        if k not in doc:
            return "the replacement drops the key '%s'" % k
        if not _same_kind(bv, doc[k]):
            return "'%s' is %s, it was %s" % (k, _kind(doc[k]), _kind(bv))
    return ""


# ---------------------------------------------------------------------------------------------- rows
def validate_row(row, col, row_id: str, spec: Spec) -> str:
    """'' when a merged row satisfies its collection's rules."""
    if col is None:
        return ""
    if not isinstance(row, dict):
        return "row is not an object"
    if col["kind"] == "list" and row.get(col["key"]) != row_id:
        return "row changes its own '%s'" % col["key"]
    for req in col.get("required") or []:
        if dig(row, req, _MISSING) is _MISSING:
            return "missing required key '%s'" % req
    return ""


def _auto_key(rows: list):
    if not rows:
        return None
    seen = set()
    for r in rows:
        if not isinstance(r, dict) or not isinstance(r.get("id"), str) or r["id"] in seen:
            return None
        seen.add(r["id"])
    return "id"


def _join(dotted, key):
    if dotted is None:
        return None
    return key if dotted == "" else dotted + "." + key


def _where(where: str, key: str) -> str:
    return key if where == "" else where + "." + key


def _apply_row(ctx: Ctx, col, col_path, where, row_id, base_row, over_row, rows):
    """Decides one row. Returns (verdict, row): verdict is 'keep', 'set' or 'drop'."""
    spec = ctx.spec
    okey = (col_path, row_id)
    prev = ctx.owners[okey] if okey in ctx.owners else _owner_at(ctx, where)
    directive = _directive(over_row, spec)
    exists = base_row is not _MISSING
    # The rows as this layer found them: a pack is held to what was there, not to what it has just written.
    if where not in ctx.shapes:
        ctx.shapes[where] = shape_of(rows)
    shape = ctx.shapes[where]
    if directive == "remove":
        if not exists:
            by = ctx.owners.get(okey, "")
            ctx.event("noop", where, row_id, reason="nothing to remove: no such row"
                      + ((" (%s already removed it)" % by) if by else ""))
            return "keep", None
        if col is not None and col.get("append_only"):
            ctx.event("reject", where, row_id, reason=APPEND_ONLY_REASON)
            return "keep", None
        ctx.owners[okey] = ctx.layer
        ctx.event("remove", where, row_id, prev)
        return "drop", None
    if not exists:
        if not spec.row_id_re.fullmatch(row_id):
            ctx.event("reject", where, row_id, reason="id is not allowed (letters, digits, '_', '.', ':', '-')")
            return "keep", None
        cand = _strip(over_row, spec)
        if _has_directive(cand, spec):
            ctx.event("reject", where, row_id, reason="a new row cannot hold '%s' directives" % spec.directive_key)
            return "keep", None
        # A row a lower layer removed is gone: what arrives now is a new row, held to the rules of one, and the
        # report names the layer whose removal it undoes (a conflict when that is another pack).
        gone = ctx.owners.get(okey, "")
        reason = validate_row(cand, col, row_id, spec) or siblings_alike(cand, shape, ROWS_TAIL)
        if reason:
            if gone and gone != ctx.layer:
                reason += " (%s removed this row, so it is a new row here and must be whole)" % gone
            ctx.event("reject", where, row_id, reason=reason)
            return "keep", None
        # An id that differs from a row's only by letter case is legal and almost always a mistake: say so.
        fold = ctx.folded.get(where, {})
        twin = fold.get(_lower(row_id), row_id)
        if twin != row_id:
            ctx.event("warn", where, row_id, reason="id differs only by letter case from the row '%s' already there; "
                      "it is added as a separate row" % twin)
        elif where in ctx.folded:
            fold[_lower(row_id)] = row_id
        # An override written for a row that another layer has since removed arrives as a part of a row.
        if gone and gone != ctx.layer:
            lacks = _missing_common_keys(cand, rows)
            if lacks:
                ctx.event("warn", where, row_id, reason="%s removed this row; it is put back without %s, "
                          "which every other row has" % (gone, lacks))
        ctx.owners[okey] = ctx.layer
        ctx.event("add", where, row_id, gone)
        return "set", copy.deepcopy(cand)
    if directive == "replace" or not (isinstance(base_row, dict) and isinstance(over_row, dict)):
        if _kind(base_row) != _kind(over_row):
            ctx.event("reject", where, row_id,
                      reason="type mismatch: %s over %s" % (_kind(over_row), _kind(base_row)))
            return "keep", None
        cand = copy.deepcopy(_strip(over_row, spec))
        if _has_directive(cand, spec):
            ctx.event("reject", where, row_id, reason="a replaced row cannot hold '%s' directives" % spec.directive_key)
            return "keep", None
    else:
        cand = copy.deepcopy(base_row)
        if not _merge_dict(cand, over_row, None, where + "[" + row_id + "]", ctx, quiet=True):
            ctx.event("reject", where, row_id, reason="a value inside the row was rejected, so the row is unchanged")
            return "keep", None
    reason = validate_row(cand, col, row_id, spec) or siblings_alike(cand, shape, ROWS_TAIL)
    if reason:
        ctx.event("reject", where, row_id, reason=reason)
        return "keep", None
    ctx.owners[okey] = ctx.layer
    ctx.event("override", where, row_id, prev)
    return "set", cand


def _lower(text: str) -> str:
    """Lower case as the game's String.to_lower does it for the ids a pack may use (ASCII letters only)."""
    return "".join(chr(ord(c) + 32) if "A" <= c <= "Z" else c for c in text)


def _missing_common_keys(cand, rows) -> str:
    """The keys (at most three, quoted, in the first row's order) that every object in `rows` has and `cand` lacks."""
    if not isinstance(cand, dict):
        return ""
    dicts = [r for r in rows if isinstance(r, dict)]
    if not dicts:
        return ""
    out = []
    for k in dicts[0]:
        if k not in cand and all(k in r for r in dicts):
            out.append("'%s'" % k)
            if len(out) == 3:
                break
    return ", ".join(out)


def _fold_ids(ids) -> dict:
    """{lower-case id: id} for the rows of a collection as the layer found them."""
    out: dict = {}
    for rid in ids:
        if isinstance(rid, str):
            out.setdefault(_lower(rid), rid)
    return out


def _merge_map_rows(bmap: dict, omap: dict, col, col_path, where, ctx: Ctx) -> None:
    if where not in ctx.folded:
        ctx.folded[where] = _fold_ids(bmap.keys())
    for rid, orow in omap.items():
        if rid == ctx.spec.directive_key:
            continue
        verdict, row = _apply_row(ctx, col, col_path, where, rid, bmap.get(rid, _MISSING), orow, bmap.values())
        if verdict == "set":
            bmap[rid] = row
        elif verdict == "drop":
            del bmap[rid]


def _merge_list_rows(blist: list, olist: list, key: str, col, col_path, where, ctx: Ctx) -> None:
    if where not in ctx.folded:
        ctx.folded[where] = _fold_ids(r.get(key) for r in blist if isinstance(r, dict))
    for orow in olist:
        if not isinstance(orow, dict) or not isinstance(orow.get(key), str) or orow[key] == "":
            ctx.event("reject", where, reason="row has no string '%s'" % key)
            continue
        rid = orow[key]
        idx = -1
        for i, brow in enumerate(blist):
            if isinstance(brow, dict) and brow.get(key) == rid:
                idx = i
                break
        verdict, row = _apply_row(ctx, col, col_path, where, rid, blist[idx] if idx >= 0 else _MISSING, orow, blist)
        if verdict == "set":
            if idx >= 0:
                blist[idx] = row
            else:
                blist.append(row)
        elif verdict == "drop":
            del blist[idx]


def _owner_at(ctx: Ctx, where: str) -> str:
    """The layer that last wrote the value at `where`: its own claim, else the claim on the nearest value around
    it that a layer set or replaced whole, else the layer that supplied the file."""
    at = where
    while True:
        if ("", at) in ctx.owners:
            return ctx.owners[("", at)]
        dot = at.rfind(".")
        if dot < 0:
            return ctx.base_owner
        at = at[:dot]


def _claim(ctx: Ctx, where: str) -> str:
    """Records that this layer now owns the value at `where`; returns the layer that owned it before."""
    prev = _owner_at(ctx, where)
    ctx.owners[("", where)] = ctx.layer
    return prev


def _merge_dict(base: dict, over: dict, dotted, where: str, ctx: Ctx, quiet: bool) -> bool:
    """Merges `over` into `base` in place. `dotted` is the path from the document root while it is still
    made of object keys only (None inside a row). Returns False when a quiet merge hit a reject."""
    spec = ctx.spec
    ok = True
    for k, ov in over.items():
        if k == spec.directive_key:
            continue
        child = _join(dotted, k)
        cwhere = _where(where, k)
        directive = _directive(ov, spec)
        if directive == "remove":
            if not quiet:
                # Outside a row every key is something a loader reads by name: it can change, never vanish.
                ctx.event("reject" if k in base else "noop", cwhere,
                          reason=STRUCTURE_REASON if k in base else "nothing to remove: no such key")
                ok = ok and k not in base
            elif k in base:
                del base[k]
            continue
        if k not in base or directive == "replace":
            existed = k in base
            cand = _strip(ov, spec)
            if _has_directive(cand, spec):
                ctx.event("reject", cwhere, reason="a new value cannot hold '%s' directives" % spec.directive_key)
                ok = False
                continue
            if existed and not _same_kind(base[k], cand):
                ctx.event("reject", cwhere, reason="type mismatch: %s over %s" % (_kind(cand), _kind(base[k])))
                ok = False
                continue
            was_reason = ""
            if existed:
                was_reason = _shape_reason(base[k], cand) or siblings_alike(cand, shape_of([base[k]]), VALUE_TAIL, k)
            if was_reason:
                ctx.event("reject", cwhere, reason=was_reason)
                ok = False
                continue
            base[k] = copy.deepcopy(cand)
            if not quiet:
                prev = _claim(ctx, cwhere)
                ctx.event("set", cwhere, prev=prev if existed else "")
            continue
        bv = base[k]
        if isinstance(bv, dict) and isinstance(ov, dict):
            col = spec.collection(ctx.rel, child) if child is not None else None
            if col is not None and col["kind"] == "map" and not quiet:
                _merge_map_rows(bv, ov, col, child, cwhere, ctx)
            elif not _merge_dict(bv, ov, child, cwhere, ctx, quiet):
                ok = False
        elif isinstance(bv, list) and isinstance(ov, list):
            col = spec.collection(ctx.rel, child) if child is not None else None
            key = col["key"] if col is not None and col["kind"] == "list" else _auto_key(bv)
            if key is None:
                if _has_directive(ov, spec):
                    ctx.event("reject", cwhere,
                              reason="list has no id key, so it is replaced whole and cannot hold directives")
                    ok = False
                    continue
                list_reason = _list_kinds_reason(bv, ov) or siblings_alike(ov, shape_of([bv]), VALUE_TAIL, k)
                if list_reason:
                    ctx.event("reject", cwhere, reason=list_reason)
                    ok = False
                    continue
                base[k] = copy.deepcopy(ov)
                if not quiet:
                    ctx.event("replace_list", cwhere, prev=_claim(ctx, cwhere))
            elif quiet:
                sub = Ctx(spec, ctx.rel, ctx.layer, Report(ctx.report.limit), {}, ctx.base_owner)
                _merge_list_rows(bv, ov, key, None, None, cwhere, sub)
                for e in sub.report.events:
                    if e["severity"] == "error":
                        ctx.report.events.append(e)
                        ok = False
            else:
                _merge_list_rows(bv, ov, key, col, child if col is not None else cwhere, cwhere, ctx)
        elif not _same_kind(bv, ov):
            ctx.event("reject", cwhere, reason="type mismatch: %s over %s" % (_kind(ov), _kind(bv)))
            ok = False
        else:
            base[k] = ov
            if not quiet:
                ctx.event("set", cwhere, prev=_claim(ctx, cwhere))
    return ok


# ---------------------------------------------------------------------------------------------- documents
def validate_document(doc, rel: str, spec: Spec) -> str:
    """'' when a whole (new or merged) file satisfies its registry's document rules."""
    if not isinstance(doc, dict):
        return "the file's root is not an object"
    reg = spec.registry_for(rel)
    block = (reg or {}).get("document")
    if not block:
        return ""
    for req in block.get("required") or []:
        if dig(doc, req, _MISSING) is _MISSING:
            return "missing required key '%s'" % req
    field = block.get("id_field")
    if field:
        stem = rel.rsplit("/", 1)[-1][:-len(".json")]
        if doc.get(field) != stem:
            return "'%s' must equal the file name '%s'" % (field, stem)
    return ""


def prune_new_document(doc: dict, ctx: Ctx) -> None:
    """A file no lower layer has: drop the rows of its declared collections that break the rules."""
    spec = ctx.spec
    reg = spec.registry_for(ctx.rel)
    for col in (reg or {}).get("collections") or []:
        rows = dig(doc, col["path"], _MISSING)
        if col["kind"] == "map" and isinstance(rows, dict):
            for rid in list(rows):
                reason = "" if spec.row_id_re.fullmatch(rid) else "id is not allowed"
                reason = reason or validate_row(rows[rid], col, rid, spec)
                if reason:
                    del rows[rid]
                    ctx.event("reject", col["path"], rid, reason=reason)
        elif col["kind"] == "list" and isinstance(rows, list):
            kept, seen = [], set()
            for row in rows:
                rid = row.get(col["key"]) if isinstance(row, dict) else None
                if not isinstance(rid, str) or rid == "":
                    ctx.event("reject", col["path"], reason="row has no string '%s'" % col["key"])
                    continue
                reason = "" if spec.row_id_re.fullmatch(rid) else "id is not allowed"
                reason = reason or ("id appears twice" if rid in seen else "")
                reason = reason or validate_row(row, col, rid, spec)
                if reason:
                    ctx.event("reject", col["path"], rid, reason=reason)
                    continue
                seen.add(rid)
                kept.append(row)
            rows[:] = kept


def _append_only_ids(doc, rel: str, spec: Spec) -> dict:
    """{collection path: [row ids in order]} for the append-only collections of the file at `rel`."""
    if doc is None:
        return {}
    return {col["path"]: row_ids(doc, col) for col in spec.append_only_collections(rel)}


def _append_only_broken(before: dict, doc, rel: str, spec: Spec) -> str:
    """'' when every append-only collection still starts with the rows it had, else the first that does not."""
    if not before:
        return ""
    for col in spec.append_only_collections(rel):
        was = before.get(col["path"], [])
        if row_ids(doc, col)[:len(was)] != was:
            return col["path"]
    return ""


def merge_document(base, overlay, ctx: Ctx):
    """Returns the document after `overlay` (already content-checked) is applied to `base` (None = the file
    does not exist yet). `base` is consumed. A rejected overlay returns `base` unchanged."""
    spec = ctx.spec
    if not isinstance(overlay, dict):
        ctx.event("reject", reason="the file's root is not an object")
        return base
    whole = base is None or _directive(overlay, spec) == "replace"
    if _directive(overlay, spec) == "remove":
        ctx.event("reject", reason="a file is removed with the manifest's remove_files, not with a directive")
        return base
    mark = ctx.report.mark()
    owners_before = dict(ctx.owners)
    fixed = _append_only_ids(base, ctx.rel, spec)
    if whole:
        doc = copy.deepcopy(_strip(overlay, spec))
        if _has_directive(doc, spec):
            ctx.event("reject", reason="a new or replaced file cannot hold '%s' directives" % spec.directive_key)
            return base
        reason = validate_document(doc, ctx.rel, spec)
        if not reason and base is None:
            reason = siblings_alike(doc, ctx.reference, FILES_TAIL)
        elif not reason:
            reason = _shape_reason(base, doc) or siblings_alike(doc, shape_of([base]), VALUE_TAIL)
        if reason:
            ctx.event("reject", reason=reason)
            return base
        ctx.event("add_file" if base is None else "replace_file",
                  prev=ctx.gone_owner if base is None else ctx.base_owner)
        prune_new_document(doc, ctx)
        lost = _append_only_broken(fixed, doc, ctx.rel, spec)
        if lost:
            ctx.report.rollback(mark)
            ctx.event("reject", lost, reason=APPEND_ONLY_REASON)
            return base
        ctx.owners.clear()
        ctx.took_file = True
        return doc
    if not isinstance(base, dict):
        ctx.event("reject", reason="the core file's root is not an object; replace the file whole instead")
        return base
    backup = copy.deepcopy(base)
    _merge_dict(base, overlay, "", "", ctx, quiet=False)
    reason = validate_document(base, ctx.rel, spec)
    if not reason and _append_only_broken(fixed, base, ctx.rel, spec):
        reason = "'%s': %s" % (_append_only_broken(fixed, base, ctx.rel, spec), APPEND_ONLY_REASON)
    if reason:
        ctx.report.rollback(mark)
        ctx.owners.clear()
        ctx.owners.update(owners_before)
        ctx.event("reject", reason="after merging, " + reason)
        return backup
    return base
