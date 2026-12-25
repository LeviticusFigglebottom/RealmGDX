"""Findings, the loaded repository model and small JSON helpers shared by every rule."""
from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass, field

SEVERITIES = ("error", "warn", "info")
SEV_RANK = {s: i for i, s in enumerate(SEVERITIES)}


@dataclass(frozen=True)
class Finding:
    rule: str          # e.g. "R104"
    severity: str      # error | warn | info
    file: str          # path relative to the data root ("" for repo-level findings)
    subject: str       # the offending token or id; part of the stable baseline key
    message: str
    where: str = ""    # JSON path inside the file, for humans

    @property
    def key(self) -> str:
        """Stable identity used by the baseline: no line numbers, no message wording."""
        return f"{self.rule}|{self.file}|{self.subject}"


class DuplicateKeyError(ValueError):
    pass


def _pairs_hook(pairs):
    seen = {}
    dups = []
    for k, v in pairs:
        if k in seen:
            dups.append(k)
        seen[k] = v
    if dups:
        obj = _DupDict(seen)
        obj.duplicate_keys = dups
        return obj
    return seen


class _DupDict(dict):
    duplicate_keys: list


@dataclass
class Repo:
    """Everything a rule may read. Paths in findings are relative to `data_root`."""
    data_root: str
    files: dict = field(default_factory=dict)        # rel path -> parsed JSON
    parse_errors: dict = field(default_factory=dict)  # rel path -> message
    dup_keys: list = field(default_factory=list)      # (rel path, json path, key)
    contract: "Contract | None" = None
    schema: dict | None = None
    schema_path: str = ""

    # ---------------------------------------------------------------- access
    def get(self, rel, default=None):
        return self.files.get(rel, default)

    def area(self, area: str, shared: bool | None = None):
        """(rel, obj) for files directly under data/<area>/ (sorted). shared: True = only `_*.json`,
        False = only non-underscore files, None = both."""
        prefix = area.rstrip("/") + "/"
        out = []
        for rel in sorted(self.files):
            if not rel.startswith(prefix) or "/" in rel[len(prefix):]:
                continue
            base = os.path.basename(rel)
            is_shared = base.startswith("_")
            if shared is None or shared == is_shared:
                out.append((rel, self.files[rel]))
        return out

    def under(self, prefix: str):
        prefix = prefix.rstrip("/") + "/"
        return [(r, o) for r, o in sorted(self.files.items()) if r.startswith(prefix)]


def load_repo(data_root: str) -> Repo:
    repo = Repo(data_root=os.path.abspath(data_root))
    for dirpath, dirnames, filenames in os.walk(repo.data_root):
        dirnames.sort()
        for fn in sorted(filenames):
            if not fn.endswith(".json"):
                continue
            full = os.path.join(dirpath, fn)
            rel = os.path.relpath(full, repo.data_root).replace(os.sep, "/")
            try:
                with open(full, "rb") as f:
                    raw = f.read()
                if raw.startswith(b"\xef\xbb\xbf"):
                    repo.parse_errors[rel] = "UTF-8 byte-order mark (BOM) at start of file"
                    raw = raw[3:]
                text = raw.decode("utf-8")
                obj = json.loads(text, object_pairs_hook=_pairs_hook)
            except UnicodeDecodeError as e:
                repo.parse_errors[rel] = f"not valid UTF-8: {e}"
                continue
            except json.JSONDecodeError as e:
                repo.parse_errors[rel] = f"JSON parse error at line {e.lineno} col {e.colno}: {e.msg}"
                continue
            for path, key in _collect_dups(obj, "$"):
                repo.dup_keys.append((rel, path, key))
            repo.files[rel] = obj
    return repo


def _collect_dups(o, path):
    if isinstance(o, _DupDict):
        for k in o.duplicate_keys:
            yield path, k
    if isinstance(o, dict):
        for k, v in o.items():
            yield from _collect_dups(v, f"{path}.{k}")
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from _collect_dups(v, f"{path}[{i}]")


# ---------------------------------------------------------------- helpers
def walk(o, path="$"):
    """Yield (json_path, key, value) for every dict entry, depth first. key is None for list items."""
    if isinstance(o, dict):
        for k, v in o.items():
            p = f"{path}.{k}"
            yield p, k, v
            yield from walk(v, p)
    elif isinstance(o, list):
        for i, v in enumerate(o):
            p = f"{path}[{i}]"
            yield p, None, v
            yield from walk(v, p)


def dig(o, dotted: str, default=None):
    cur = o
    for part in dotted.split("."):
        if isinstance(cur, dict) and part in cur:
            cur = cur[part]
        else:
            return default
    return cur


def strings(v):
    """Strings directly held by v: a string, a list of strings, or a dict's string values."""
    if isinstance(v, str):
        return [v]
    if isinstance(v, list):
        return [x for x in v if isinstance(x, str)]
    if isinstance(v, dict):
        return [x for x in v.values() if isinstance(x, str)]
    return []


REQUESTED_RE = re.compile(r"\b(requested|proposed|pending)\b", re.I)


def is_requested(text: str) -> bool:
    return bool(REQUESTED_RE.search(text))
