"""The layer chain: core data -> the active theme's overrides -> enabled packs, in one fixed order.

Mirrored by game/core/data_packs.gd. `Resolver.load(rel)` answers what the game's `DataPacks.load_json(rel)`
answers for the same data root, theme and packs.
"""
from __future__ import annotations

import hashlib
import json
import os
import shutil

from . import merge, refs, scan
from .spec import Spec, match_path

CORE = "core"


class Layer:
    def __init__(self, kind: str, lid: str, priority: int = 0, version: str = ""):
        self.kind = kind            # 'theme' or 'pack'
        self.id = lid               # 'theme:<id>' or 'pack:<id>'
        self.priority = priority
        self.version = version
        self.files: dict = {}       # rel -> absolute path
        self.remove_files: list = []


class Resolver:
    def __init__(self, data_root: str, spec: Spec | None = None, theme: str | None = None, packs=()):
        self.data_root = os.path.abspath(data_root)
        self.spec = spec or Spec.load(self.data_root)
        self.theme = theme or self.spec.theme["default"]
        self.setup = merge.Report(self.spec.limits["max_report_events"])   # pack-level decisions
        self.layers: list[Layer] = []
        self.packs: list[scan.PackInfo] = []
        self.owners: dict = {}      # rel -> (row owners, file owner) as `load` last found them
        self._add_theme_layer()
        self._add_packs(list(packs))

    # ------------------------------------------------------------------ layers
    def _add_theme_layer(self) -> None:
        th = self.spec.theme
        if not self.spec.theme_id_re.fullmatch(self.theme):
            self.setup.add("reject", "theme:" + self.theme[:40], reason="theme id is not allowed")
            self.theme = th["default"]
        root = os.path.join(self.data_root, th["dir"], self.theme, th["overrides_dir"])
        if not os.path.isdir(root):
            return
        layer = Layer("theme", "theme:" + self.theme)
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames.sort()
            for fn in sorted(filenames):
                if not fn.endswith(".json"):
                    continue
                rel = os.path.relpath(os.path.join(dirpath, fn), root).replace(os.sep, "/")
                if self.spec.safe_rel(rel) or self.spec.is_closed(rel) or rel.startswith(th["dir"] + "/"):
                    self.setup.add("reject", layer.id, rel, reason="a theme cannot override this path")
                    continue
                layer.files[rel] = os.path.join(dirpath, fn)
        if layer.files:
            self.layers.append(layer)

    def _add_packs(self, packs: list) -> None:
        infos = [p if isinstance(p, scan.PackInfo) else scan.scan_pack(p, self.spec) for p in packs]
        # Two folders that claim one id: neither loads. Which one "came first" would depend on the caller's order.
        times: dict = {}
        for info in infos:
            times[info.id] = times.get(info.id, 0) + 1
        usable = []
        for info in infos:
            lid = "pack:" + info.id
            for inner, why in info.ignored:
                self.setup.add("ignore", lid, inner, reason=why)
            for w in info.warnings:
                self.setup.add("warn", lid, reason=w)
            if not info.ok:
                for e in info.errors:
                    self.setup.add("reject", lid, reason="pack refused: " + e)
                continue
            if times[info.id] > 1:
                self.setup.add("reject", lid, reason="pack refused: %d folders use this id; ids must be unique"
                               % times[info.id])
                continue
            if info.themes and self.theme not in info.themes:
                self.setup.add("warn", lid, reason="pack skipped: it is for theme %s, the active theme is %s"
                               % (", ".join(info.themes), self.theme))
                continue
            for inner, why in info.rejected:
                self.setup.add("reject", lid, inner, reason=why)
            usable.append(info)
        usable.sort(key=lambda i: (i.priority, i.id))
        if len(usable) > self.spec.limits["max_packs"]:
            for info in usable[self.spec.limits["max_packs"]:]:
                self.setup.add("reject", "pack:" + info.id, reason="pack refused: more than %d packs"
                               % self.spec.limits["max_packs"])
            usable = usable[:self.spec.limits["max_packs"]]
        for info in usable:
            layer = Layer("pack", "pack:" + info.id, info.priority, info.version)
            layer.files = dict(info.files)
            for rel in list(layer.files):
                if self.spec.is_add_only(rel) and os.path.isfile(self._core_path(rel)):
                    del layer.files[rel]
                    self.setup.add("reject", layer.id, rel, reason=merge.ADD_ONLY_REASON)
            # A file the game ships is never removed. Decided here, once, so that folder lists, `has_overlay`
            # and the fingerprint all agree with what `load` answers.
            for rel in info.remove_files:
                if os.path.isfile(self._core_path(rel)):
                    self.setup.add("reject", layer.id, rel, reason=merge.CORE_FILE_REASON)
                else:
                    layer.remove_files.append(rel)
            self.layers.append(layer)
            self.packs.append(info)

    # ------------------------------------------------------------------ queries
    def touched(self) -> list:
        """Every path under data/ that some layer above core changes, sorted."""
        out = set()
        for layer in self.layers:
            out.update(layer.files)
            out.update(layer.remove_files)
        return sorted(out)

    def has_overlay(self, rel: str) -> bool:
        return any(rel in layer.files or rel in layer.remove_files for layer in self.layers)

    def _core_path(self, rel: str) -> str:
        return os.path.join(self.data_root, *rel.split("/"))

    def load(self, rel: str, report: merge.Report | None = None):
        """The merged document at `rel`, or None when no layer has it."""
        rep = report if report is not None else merge.Report(self.spec.limits["max_report_events"])
        lim = self.spec.limits
        doc = None
        owner = ""
        core = self._core_path(rel)
        if os.path.isfile(core):
            with open(core, encoding="utf-8") as f:
                doc = json.load(f)
            owner = CORE
        if self.spec.safe_rel(rel) or self.spec.is_closed(rel):
            return doc
        owners: dict = {}
        gone = ""                      # the layer whose remove_files took the file away, while it stays away
        for layer in self.layers:
            if rel in layer.remove_files:
                if doc is None:
                    rep.add("noop", layer.id, rel, reason="nothing to remove: no such file")
                elif owner == CORE:
                    rep.add("reject", layer.id, rel, reason=merge.CORE_FILE_REASON)
                elif self.spec.append_only_collections(rel):
                    rep.add("reject", layer.id, rel, reason=merge.APPEND_ONLY_REASON)
                else:
                    rep.add("remove_file", layer.id, rel, prev=owner)
                    doc, owner = None, ""
                    gone = layer.id
                    owners.clear()
            path = layer.files.get(rel)
            if path is None:
                continue
            overlay, reason = scan.read_json_file(path, lim["max_file_bytes"], lim["max_depth"])
            if not reason:
                reason = merge.check_content(overlay, self.spec)
            if reason:
                rep.add("reject", layer.id, rel, reason=reason)
                continue
            ctx = merge.Ctx(self.spec, rel, layer.id, rep, owners, owner)
            if doc is None:
                ctx.reference = self._reference_shape(rel)
                ctx.gone_owner = gone if gone != layer.id else ""
            doc = merge.merge_document(doc, overlay, ctx)
            if ctx.took_file:
                owner = layer.id
                gone = ""
        if owners or owner.startswith("pack:"):
            doc = refs.refuse_unknown(doc, self._core_doc(rel), rel, owners, owner, self.spec, self._quiet, rep)
            self.owners[rel] = (dict(owners), owner)
        return doc

    def _core_doc(self, rel: str):
        path = self._core_path(rel)
        if not os.path.isfile(path):
            return None
        with open(path, encoding="utf-8") as f:
            return json.load(f)

    def _quiet(self, rel: str):
        """The merged document at `rel` for a rule that only asks what it holds."""
        return self.load(rel) if self.has_overlay(rel) else self._core_doc(rel)

    def pack_rows(self, rel: str, collection: str) -> list:
        """[(layer, row)] of the rows of a list collection that a pack wrote, in the merged document."""
        doc = self.load(rel) if self.has_overlay(rel) else None
        col = self.spec.collection(rel, collection)
        owners, owner = self.owners.get(rel, ({}, ""))
        out = []
        for r in (doc or {}).get(collection, []) if isinstance(doc, dict) else []:
            by = owners.get((collection, r.get(col["key"])), owner) if isinstance(r, dict) and col else ""
            if by.startswith("pack:"):
                out.append((by, r))
        return out

    def _reference_shape(self, rel: str):
        """For a file no lower layer has, in a registry of many files (biomes/<id>.json): the shape of the core
        files of that registry between them, so the new file is held to its siblings. Else None."""
        if not self.spec.is_one_file_per_id(rel):
            return None
        reg = self.spec.registry_for(rel)
        folder = rel.rsplit("/", 1)[0]
        core = os.path.join(self.data_root, *folder.split("/"))
        docs = []
        for fn in sorted(os.listdir(core)) if os.path.isdir(core) else []:
            other = folder + "/" + fn
            if fn.endswith(".json") and self.spec.registry_for(other) is reg and os.path.isfile(self._core_path(other)):
                with open(self._core_path(other), encoding="utf-8") as f:
                    docs.append(json.load(f))
        # A theme's own document is also held to the default theme's copy of it: the callers were written
        # against that.
        parts = rel.split("/")
        th = self.spec.theme
        if len(parts) > 2 and parts[0] == th["dir"] and parts[1] != th["default"]:
            twin = self._core_path("/".join([parts[0], th["default"]] + parts[2:]))
            if os.path.isfile(twin):
                with open(twin, encoding="utf-8") as f:
                    docs.append(json.load(f))
        return merge.shape_of(docs) if docs else None

    def list_json(self, dir_rel: str) -> list:
        """Sorted names of the JSON files directly in data/<dir_rel>/ after every layer."""
        dir_rel = dir_rel.strip("/")
        names = set()
        core = os.path.join(self.data_root, *dir_rel.split("/"))
        if os.path.isdir(core):
            names.update(fn for fn in os.listdir(core)
                         if fn.endswith(".json") and os.path.isfile(os.path.join(core, fn)))
        prefix = dir_rel + "/"
        for layer in self.layers:
            for rel in layer.remove_files:
                if rel.startswith(prefix) and "/" not in rel[len(prefix):]:
                    names.discard(rel[len(prefix):])
            for rel in layer.files:
                if rel.startswith(prefix) and "/" not in rel[len(prefix):]:
                    names.add(rel[len(prefix):])
        return sorted(names)

    def report(self) -> merge.Report:
        """Resolves every touched file and returns all decisions: pack level first, then file by file."""
        rep = merge.Report(self.spec.limits["max_report_events"])
        rep.events.extend(self.setup.events)
        for rel in self.touched():
            self.load(rel, rep)
        return rep

    def advise(self, rep: merge.Report) -> None:
        """What a maker should know that is no fault of the data: an errand that costs whoever does it more than it
        pays (a warning), and what of a pack is met only in the wide country (a note). mod_lint's alone."""
        for by, row in self.pack_rows("quests/errands.json", "errands"):
            for rid, words in refs.losing_errands([row], self.spec):
                rep.add("warn", by, "quests/errands.json", "errands", rid, reason=words)
        for layer in self.layers:
            for sid, words in self.unmet_beasts(layer):
                rep.add("warn", layer.id, "monsters/species.json", "species", sid, reason=words)
            wide = self.wide_country(layer)
            if wide:
                rep.add("note", layer.id, reason=wide)

    def unmet_beasts(self, layer: Layer) -> list:
        """[(species id, reason)] of the beasts a pack brings that nobody would meet: without a body the game passes over
        them in silence, and one that no other row of the pack places lives nowhere."""
        rel = "monsters/species.json"
        rows = (self.load(rel) or {}).get("species", {}) if rel in layer.files else {}
        core = (self._core_doc(rel) or {}).get("species", {})
        owners, owner = self.owners.get(rel, ({}, ""))
        out = []
        for sid in [s for s in rows if s not in core and owners.get(("species", s), owner) == layer.id]:
            if self.load("creatures/%s.json" % sid) is None:
                out.append((sid, "has no body (data/creatures/%s.json): nobody will ever meet it" % sid))
            elif not any(self._places(path, sid) for f, path in layer.files.items() if f != rel):
                out.append((sid, "no row of the pack places it (monsters[] of a biomes/<id>.json): it lives nowhere"))
        return out

    def _places(self, path: str, sid: str) -> bool:
        """Whether the file at `path` has a row with "species": sid."""
        def seen(v) -> bool:
            if isinstance(v, dict):
                return v.get("species") == sid or any(seen(x) for x in v.values())
            return isinstance(v, list) and any(seen(x) for x in v)
        return seen(scan.read_json_file(path, self.spec.limits["max_file_bytes"], self.spec.limits["max_depth"])[0])

    def wide_country(self, layer: Layer) -> str:
        """What of a pack is met only in the wide country, in words ('' when nothing is)."""
        rule = self.spec.raw.get("wide_country", {})
        kinds = [row["what"] for row in rule.get("kinds", [])
                 if any(match_path(row["match"], rel) for rel in layer.files)]
        return rule.get("words", "").replace("{kinds}", ", ".join(kinds)) if kinds else ""

    def fingerprint(self) -> str:
        """'' with no layer above core; else a SHA-256 over the ordered layers and the bytes they add."""
        if not self.layers:
            return ""
        h = hashlib.sha256()
        for layer in self.layers:
            h.update(("%s|%d|%s\n" % (layer.id, layer.priority, layer.version)).encode())
            for rel in sorted(layer.remove_files):
                h.update(("-%s\n" % rel).encode())
            for rel in sorted(layer.files):
                with open(layer.files[rel], "rb") as f:
                    h.update(("+%s|%s\n" % (rel, hashlib.sha256(f.read()).hexdigest())).encode())
        return h.hexdigest()

    def describe_layers(self) -> list:
        out = [{"order": 0, "kind": "core", "id": CORE, "priority": 0, "version": "", "files": 0}]
        for i, layer in enumerate(self.layers):
            out.append({"order": i + 1, "kind": layer.kind, "id": layer.id, "priority": layer.priority,
                        "version": layer.version, "files": len(layer.files) + len(layer.remove_files)})
        return out

    # ------------------------------------------------------------------ materialise
    def materialize(self, out_dir: str) -> None:
        """Writes the merged data tree to `out_dir` (core files copied, touched files re-written), so the
        existing linters can run over exactly what the game would load."""
        skip = os.path.join(self.data_root, self.spec.theme["dir"], self.theme, self.spec.theme["overrides_dir"])
        shutil.copytree(self.data_root, out_dir, dirs_exist_ok=True,
                        ignore=lambda d, names: [n for n in names if os.path.join(d, n) == skip])
        for rel in self.touched():
            doc = self.load(rel)
            target = os.path.join(out_dir, *rel.split("/"))
            if doc is None:
                if os.path.exists(target):
                    os.remove(target)
                continue
            os.makedirs(os.path.dirname(target), exist_ok=True)
            with open(target, "w", encoding="utf-8", newline="\n") as f:
                json.dump(doc, f, indent=1, ensure_ascii=False)
                f.write("\n")


def discover(mods_dir: str, spec: Spec):
    """(pack folders to load, reasons). Packs are opt-in: only the ids listed in <mods>/enabled.json are
    returned, and the order of that list does not matter (the resolver sorts by priority, then id)."""
    enabled, reason = scan.read_enabled(mods_dir, spec)
    notes = [reason] if reason else []
    out = []
    # The folder must be spelled exactly like the id: a file system that ignores case must not load what a
    # case-sensitive one would not find.
    try:
        present = set(os.listdir(mods_dir))
    except OSError:
        present = set()
    for pid in sorted(enabled):
        root = os.path.join(mods_dir, pid)
        if pid not in present or not os.path.isdir(root) or os.path.islink(root):
            notes.append("enabled pack '%s' has no folder" % pid)
            continue
        out.append(root)
    return out, notes
