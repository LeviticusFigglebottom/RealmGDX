"""Read a pack folder as untrusted input: manifest, file walk and JSON parsing, all behind hard limits.

Nothing in a pack is ever executed or imported. Only `pack.json` and `data/**/*.json` are opened, each
through `read_json_file`. Mirrored by game/core/packs/data_pack_scan.gd.
"""
from __future__ import annotations

import json
import os
import stat

from .spec import Spec

MANIFEST_MAX_BYTES = 65536
MAX_DIR_DEPTH = 8
MANIFEST_TEXT_MAX = 2000


class PackInfo:
    def __init__(self, root: str):
        self.root = root
        self.dir_name = os.path.basename(os.path.normpath(root))
        self.id = self.dir_name
        self.ok = False
        self.manifest: dict = {}
        self.priority = 0
        self.version = ""
        self.themes: list = []
        self.remove_files: list = []
        self.files: dict = {}        # rel under data/ -> absolute path (accepted JSON files only)
        self.sizes: dict = {}
        self.errors: list = []       # reasons the whole pack is refused
        self.rejected: list = []     # (path inside the pack, reason): single files refused
        self.ignored: list = []      # (path inside the pack, reason): files that are not data
        self.warnings: list = []


def _reject_constant(name):
    raise ValueError("%s is not JSON" % name)


def _pairs(pairs):
    out = {}
    for k, v in pairs:
        if k in out:
            raise ValueError("key '%s' appears twice in one object" % k)
        out[k] = v
    return out


def _bracket_depth(text: str, limit: int) -> bool:
    """True when the text nests brackets deeper than `limit` (strings skipped). Stops a deep bomb before
    the parser recurses into it."""
    depth = 0
    in_str = False
    esc = False
    for ch in text:
        if in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                in_str = False
        elif ch == '"':
            in_str = True
        elif ch in "[{":
            depth += 1
            if depth > limit:
                return True
        elif ch in "]}":
            depth -= 1
    return False


def read_json_file(path: str, max_bytes: int, max_depth: int):
    """(value, '') or (None, reason). Never raises on bad input."""
    try:
        st = os.lstat(path)
    except OSError as e:
        return None, "cannot read: %s" % e.strerror
    if stat.S_ISLNK(st.st_mode):
        return None, "is a symbolic link"
    if not stat.S_ISREG(st.st_mode):
        return None, "is not a regular file"
    if st.st_size > max_bytes:
        return None, "is %d bytes, over the %d byte limit" % (st.st_size, max_bytes)
    try:
        with open(path, "rb") as f:
            raw = f.read(max_bytes + 1)
    except OSError as e:
        return None, "cannot read: %s" % e.strerror
    if len(raw) > max_bytes:
        return None, "is over the %d byte limit" % max_bytes
    if raw.startswith(b"\xef\xbb\xbf"):
        return None, "starts with a byte-order mark; save it as plain UTF-8"
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError:
        return None, "is not valid UTF-8"
    if _bracket_depth(text, max_depth):
        return None, "nested deeper than %d levels" % max_depth
    try:
        return json.loads(text, object_pairs_hook=_pairs, parse_constant=_reject_constant), ""
    except RecursionError:
        return None, "nested too deep to parse"
    except ValueError as e:
        return None, "is not valid JSON: %s" % str(e)[:160]


def _q(v) -> str:
    return "'%s'" % v if isinstance(v, str) else "(not text)"


def _ext(name: str) -> str:
    return name.rsplit(".", 1)[-1].lower() if "." in name else ""


def scan_pack(root: str, spec: Spec) -> PackInfo:
    """Inspects one pack folder. `info.ok` is False when the pack must not be used at all."""
    info = PackInfo(root)
    lim, pk = spec.limits, spec.pack
    if os.path.islink(root):
        info.errors.append("the pack folder is a symbolic link")
        return info
    if not os.path.isdir(root):
        info.errors.append("not a folder")
        return info
    if not spec.pack_id_re.fullmatch(info.dir_name):
        info.errors.append("folder name '%s' is not a valid pack id (lower-case letters, digits and '_', "
                           "3 to 32 characters, starting with a letter)" % info.dir_name)
        return info

    # The manifest must be spelled exactly: a disk that ignores case would otherwise open 'Pack.json' here and
    # a case-sensitive one would not.
    try:
        listed = pk["manifest"] in os.listdir(root)
    except OSError:
        listed = False
    manifest, reason = (None, "cannot read: No such file or directory") if not listed else \
        read_json_file(os.path.join(root, pk["manifest"]), MANIFEST_MAX_BYTES, 4)
    if reason:
        info.errors.append("%s %s" % (pk["manifest"], reason))
    else:
        _read_manifest(info, manifest, spec)

    state = {"total": 0, "count": 0, "entries": 0, "stop": False, "real_root": os.path.realpath(root)}
    _walk(info, spec, "", 0, state)
    info.errors.sort()
    info.warnings.sort()
    info.rejected.sort()
    info.ignored.sort()
    info.ok = not info.errors
    return info


def _walk(info: PackInfo, spec: Spec, sub: str, depth: int, state: dict) -> None:
    """One folder of the pack: names in sorted order, folders entered as they are met."""
    lim, pk = spec.limits, spec.pack
    here = os.path.join(info.root, sub) if sub else info.root
    try:
        names = sorted(os.listdir(here))
    except OSError:
        info.errors.append("cannot list %s" % (sub or "."))
        return
    # Every entry counts, read or not: a folder of a million stray files must not cost a million report lines.
    state["entries"] += len(names)
    if state["entries"] > lim["max_entries_per_pack"]:
        info.errors.append("more than %d files and folders" % lim["max_entries_per_pack"])
        state["stop"] = True
        return
    # Two names that differ only by letter case are one file on Windows and two here: refuse, do not guess.
    folded: dict = {}
    for name in names:
        low = name.lower()
        if low in folded:
            info.errors.append("%s and %s differ only by letter case" % (
                folded[low] if sub == "" else sub + "/" + folded[low], name if sub == "" else sub + "/" + name))
        else:
            folded[low] = name
    for name in names:
        if state["stop"]:
            return
        inner = name if sub == "" else sub + "/" + name
        full = os.path.join(here, name)
        if os.path.islink(full):
            info.errors.append("%s is a symbolic link; packs may not contain links" % inner)
            continue
        if not os.path.realpath(full).startswith(state["real_root"] + os.sep):
            info.errors.append("%s resolves outside the pack folder" % inner)
            continue
        if name.startswith("."):
            info.ignored.append((inner, "hidden file or folder"))
            continue
        if not spec.file_name_re.fullmatch(name):
            info.errors.append("%s: the name holds characters that are not allowed" % inner)
            continue
        if os.path.isdir(full):
            if depth + 1 > MAX_DIR_DEPTH:
                info.errors.append("%s: folders nested deeper than %d" % (inner, MAX_DIR_DEPTH))
                continue
            _walk(info, spec, inner, depth + 1, state)
            continue
        if not os.path.isfile(full):
            info.errors.append("%s is not a regular file" % inner)
            continue
        ext = _ext(name)
        if ext in pk["forbidden_extensions"]:
            info.errors.append("%s: packs are data only; .%s files are not allowed" % (inner, ext))
            continue
        if inner == pk["manifest"]:
            continue
        prefix = pk["data_dir"] + "/"
        if ext != "json" or not inner.startswith(prefix):
            why = "not under %s" % prefix if ext == "json" else "not a .json data file"
            info.ignored.append((inner, why))
            continue
        rel = inner[len(prefix):]
        state["count"] += 1
        if state["count"] > lim["max_files_per_pack"]:
            info.errors.append("more than %d data files" % lim["max_files_per_pack"])
            state["stop"] = True
            return
        size = os.path.getsize(full)
        if size > lim["max_file_bytes"]:
            info.rejected.append((inner, "is %d bytes, over the %d byte limit" % (size, lim["max_file_bytes"])))
            continue
        state["total"] += size
        if state["total"] > lim["max_pack_bytes"]:
            info.errors.append("data files total more than %d bytes" % lim["max_pack_bytes"])
            state["stop"] = True
            return
        bad = spec.safe_rel(rel)
        if bad:
            info.rejected.append((inner, bad))
            continue
        if spec.is_closed(rel):
            info.rejected.append((inner, "%s is closed to packs" % rel.split("/")[0]))
            continue
        info.files[rel] = full
        info.sizes[rel] = size


def _read_manifest(info: PackInfo, m, spec: Spec) -> None:
    pk = spec.pack
    if not isinstance(m, dict):
        info.errors.append("%s is not a JSON object" % pk["manifest"])
        return
    info.manifest = m
    # Manifest text is shown to the player by the mod list: it obeys the same string rules as data.
    from . import merge
    content = merge.check_content(m, spec)
    if content:
        info.errors.append("%s: %s" % (pk["manifest"], content))
    for key in pk["manifest_text"]:
        v = m.get(key, "")
        texts = v if key == "authors" and isinstance(v, list) else [v]
        if any(not isinstance(t, str) or len(t) > MANIFEST_TEXT_MAX or any(ord(ch) < 32 or ord(ch) == 127 for ch in t)
               for t in texts):
            info.errors.append("%s must be plain text of at most %d characters" % (key, MANIFEST_TEXT_MAX))
    for key in pk["manifest_required"]:
        if key not in m:
            info.errors.append("%s is missing '%s'" % (pk["manifest"], key))
    known = set(pk["manifest_required"]) | set(pk["manifest_optional"])
    for key in m:
        if key not in known:
            info.warnings.append("%s: unknown key '%s' is ignored" % (pk["manifest"], key))
    if "format" in m and m["format"] != pk["format"]:
        info.errors.append("format is %s, this build reads '%s'" % (_q(m["format"]), pk["format"]))
    if "id" in m and m["id"] != info.dir_name:
        info.errors.append("id %s does not match the folder name '%s'" % (_q(m["id"]), info.dir_name))
    if "name" in m and (not isinstance(m["name"], str) or not merge._strip_edges(m["name"]) or len(m["name"]) > 80):
        info.errors.append("name must be 1 to 80 characters of text")
    version = m.get("version", "")
    if "version" in m and (not isinstance(version, str) or not spec.version_re.fullmatch(version)):
        info.errors.append("version must look like 1.0.0")
    else:
        info.version = version if isinstance(version, str) else ""
    pr = m.get("priority", pk["priority_default"])
    if isinstance(pr, bool) or not isinstance(pr, (int, float)) or pr != int(pr) \
            or not pk["priority_min"] <= pr <= pk["priority_max"]:
        info.errors.append("priority must be a whole number from %d to %d" % (pk["priority_min"], pk["priority_max"]))
    else:
        info.priority = int(pr)
    themes = m.get("themes", [])
    if not isinstance(themes, list) or any(not isinstance(t, str) or not spec.theme_id_re.fullmatch(t) for t in themes):
        info.errors.append("themes must be a list of theme ids")
    else:
        info.themes = list(themes)
    removes = m.get("remove_files", [])
    if not isinstance(removes, list) or len(removes) > spec.limits["max_files_per_pack"]:
        info.errors.append("remove_files must be a list of paths under data/")
        return
    for rel in removes:
        bad = spec.safe_rel(rel)
        if not bad and spec.is_closed(rel):
            bad = "closed to packs"
        if bad:
            info.errors.append("remove_files entry %s: %s" % (_q(rel), bad))
        else:
            info.remove_files.append(rel)


def read_enabled(mods_dir: str, spec: Spec):
    """(list of enabled pack ids in file order, reason). A missing file means no pack is enabled."""
    path = os.path.join(mods_dir, spec.pack["enabled_file"])
    if not os.path.lexists(path):
        return [], ""
    doc, reason = read_json_file(path, MANIFEST_MAX_BYTES, 4)
    if reason:
        return [], "%s %s" % (spec.pack["enabled_file"], reason)
    if not isinstance(doc, dict) or doc.get("format") != spec.pack["enabled_format"] \
            or not isinstance(doc.get("enabled"), list):
        return [], "%s must be {\"format\": \"%s\", \"enabled\": [...]}" % (
            spec.pack["enabled_file"], spec.pack["enabled_format"])
    out = []
    if len(doc["enabled"]) > spec.limits["max_enabled_ids"]:
        return [], "%s lists more than %d packs" % (spec.pack["enabled_file"], spec.limits["max_enabled_ids"])
    for pid in doc["enabled"]:
        if isinstance(pid, str) and spec.pack_id_re.fullmatch(pid) and pid not in out:
            out.append(pid)
    return out, ""
