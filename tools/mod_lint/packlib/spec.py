"""The shared rule source, data/packs/registries.json, as the resolver and the linter read it."""
from __future__ import annotations

import json
import os
import re

DEFAULT_SPEC_REL = os.path.join("packs", "registries.json")


class Spec:
    def __init__(self, raw: dict):
        self.raw = raw
        self.limits = dict(raw["limits"])
        self.pack = dict(raw["pack"])
        self.theme = dict(raw["theme"])
        self.closed = list(raw["closed"])
        self.add_only = list(raw.get("add_only", []))
        self.registries = list(raw["registries"])
        self.directive_key = self.pack["directive_key"]
        self.directives = set(self.pack["directives"])
        self.pack_id_re = re.compile(self.pack["id_pattern"])
        self.theme_id_re = re.compile(self.theme["id_pattern"])
        self.file_name_re = re.compile(self.pack["file_name_pattern"])
        self.row_id_re = re.compile(self.pack["row_id_pattern"])
        self.version_re = re.compile(self.pack["version_pattern"])
        self.allowed_resource_res = [re.compile(p) for p in self.pack["allowed_resource_patterns"]]
        self.forbidden_parts = [p.lower() for p in self.pack["forbidden_string_parts"]]
        self.reserved_names = set(self.pack["reserved_names"])
        self.resource_extensions = set(self.pack["resource_string_extensions"])
        self.data_path_re = re.compile(self.pack["data_path_pattern"])
        self._registry_cache: dict = {}

    @classmethod
    def load(cls, data_root: str) -> "Spec":
        with open(os.path.join(data_root, DEFAULT_SPEC_REL), encoding="utf-8") as f:
            return cls(json.load(f))

    # ------------------------------------------------------------------ paths
    def is_closed(self, rel: str) -> bool:
        if any(rel.startswith(p) for p in self.closed):
            return not self.is_add_only(rel)
        # a theme's overrides/ tree is a layer, never an address
        parts = rel.split("/")
        return len(parts) >= 3 and parts[0] == self.theme["dir"] and parts[2] == self.theme["overrides_dir"]

    def is_add_only(self, rel: str) -> bool:
        """Under a closed folder, but a pack may add files of its own here (never change the game's)."""
        return any(rel.startswith(p) for p in self.add_only)

    def safe_rel(self, rel) -> str:
        """'' when `rel` is a usable path under data/ ('area/file.json'), else the reason it is not."""
        if not isinstance(rel, str) or rel == "":
            return "not a path"
        if "\\" in rel or rel.startswith("/") or ":" in rel:
            return "absolute or non-portable path"
        parts = rel.split("/")
        if len(parts) > 8:
            return "path is nested too deep"
        for seg in parts:
            if seg in ("", ".", "..") or not self.file_name_re.fullmatch(seg) or seg.startswith("."):
                return "path segment '%s' is not allowed" % seg
            # One spelling per path on every OS: lower case only, and no name Windows treats as a device.
            if not self.data_path_re.fullmatch(seg):
                return "path segment '%s' must be lower-case letters, digits, '_', '-' and '.'" % seg
            if seg.split(".")[0] in self.reserved_names:
                return "path segment '%s' is a reserved device name" % seg
        if not rel.endswith(".json"):
            return "not a .json file"
        return ""

    def append_only_collections(self, rel: str) -> list:
        """The registry's collections that keep every existing row in its existing order."""
        reg = self.registry_for(rel)
        return [c for c in (reg.get("collections") or []) if c.get("append_only")] if reg else []

    def is_one_file_per_id(self, rel: str) -> bool:
        """True for registries made of many files (biomes/<id>.json): a brand-new file there has core siblings."""
        reg = self.registry_for(rel)
        return reg is not None and "*" in reg["match"]

    def registry_for(self, rel: str):
        if rel not in self._registry_cache:
            found = None
            for reg in self.registries:
                if match_path(reg["match"], rel, reg.get("underscore", "any")):
                    found = reg
                    break
            self._registry_cache[rel] = found
        return self._registry_cache[rel]

    def collection(self, rel: str, dotted: str):
        reg = self.registry_for(rel)
        if reg is None:
            return None
        for col in reg.get("collections") or []:
            if col["path"] == dotted:
                return col
        return None


def match_path(pattern: str, rel: str, underscore: str = "any") -> bool:
    """'*' is exactly one path segment, '*.json' any JSON file name; everything else is literal."""
    pp, rp = pattern.split("/"), rel.split("/")
    if len(pp) != len(rp):
        return False
    for p, r in zip(pp, rp):
        if p == "*":
            continue
        if p == "*.json":
            if not r.endswith(".json"):
                return False
            continue
        if p != r:
            return False
    is_shared = rp[-1].startswith("_")
    if underscore == "exclude" and is_shared:
        return False
    if underscore == "only" and not is_shared:
        return False
    return True


def row_ids(doc, col: dict) -> list:
    """Ids of a collection's rows in order ([] when the container is missing or malformed)."""
    rows = dig(doc, col["path"])
    if col["kind"] == "map" and isinstance(rows, dict):
        return list(rows)
    if col["kind"] == "list" and isinstance(rows, list):
        out = []
        for row in rows:
            rid = row.get(col["key"]) if isinstance(row, dict) else None
            out.append(rid if isinstance(rid, str) else "")
        return out
    return []


def dig(obj, dotted: str, default=None):
    cur = obj
    for part in dotted.split("."):
        if isinstance(cur, dict) and part in cur:
            cur = cur[part]
        else:
            return default
    return cur
