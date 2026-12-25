#!/usr/bin/env python3
"""Fork drift report: find GDScript files copied into several Godot projects and drifted apart.

Scans every Godot project in the repo (game/ and each spikes/*/ folder that has a
project.godot), groups the *.gd files by file name, and for every name that exists
in more than one project reports:

  * each copy, its newest git commit date, and its version labels
    (N1, N2 ... = distinct contents after normalizing; N1a, N1b ... = distinct exact bytes)
  * how many distinct versions there are (exact bytes, and after normalizing:
    comments outside strings, trailing whitespace, blank lines and CRLF removed)
  * the normalized-diff size of each copy (changed lines vs the most common version)
  * which copies differ only in whitespace or comments
  * a proposed canonical copy and the rule that picked it
  * class_name collisions (different file names declaring the same class_name)

Read-only: nothing is written except the --out / --json / --write-doc paths.
Python 3.11+ standard library only. docs/FORK_DRIFT.md explains each rule.

Exit codes: 0 = done (and --check found the doc fresh); 1 = --check found the doc's
summary block stale or missing; 2 = the inputs could not be loaded.
"""
from __future__ import annotations

import argparse
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys
import time
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from datetime import datetime

TOOL_VERSION = "1.0"
# Path components that are never scanned (anywhere under a project root).
EXCLUDED_DIRS = frozenset({"tests", ".godot", "bin", "results", "reference", "analysis"})
SUMMARY_START = "<!-- fork_drift:summary:start -->"
SUMMARY_END = "<!-- fork_drift:summary:end -->"
TOP_START = "<!-- fork_drift:top:start -->"
TOP_END = "<!-- fork_drift:top:end -->"
TOP_N = 15
UNKNOWN = "unknown"
CLASS_NAME_RE = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*class_name\s+([A-Za-z_]\w*)")


# ---------------------------------------------------------------------------- normalizing
def strip_comments(text: str) -> str:
    """Remove GDScript comments (# and ## to end of line) that are outside string literals.

    Knows "..." and '...' (end at the quote or the line end), triple-quoted strings
    (may span lines), and backslash escapes. Prefixes such as r, &, ^ and $ need no
    special case: they sit before the quote. Raw strings still honour \\" for
    tokenizing, so the same escape rule works for them.
    """
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == "#":
            j = text.find("\n", i)
            if j == -1:
                break
            i = j
            continue
        if c == '"' or c == "'":
            if text.startswith(c * 3, i):
                q, j = c * 3, i + 3
                while j < n:
                    if text[j] == "\\":
                        j += 2
                    elif text.startswith(q, j):
                        j += 3
                        break
                    else:
                        j += 1
            else:
                j = i + 1
                while j < n and text[j] != "\n":
                    if text[j] == "\\":
                        j += 2
                    elif text[j] == c:
                        j += 1
                        break
                    else:
                        j += 1
            j = min(j, n)
            out.append(text[i:j])
            i = j
            continue
        out.append(c)
        i += 1
    return "".join(out)


def normalize(raw: bytes) -> list[str]:
    """Lines of the script with CRLF, comments, trailing whitespace and blank lines removed."""
    text = raw.decode("utf-8", errors="replace")
    if text.startswith("﻿"):
        text = text[1:]
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    lines = (ln.rstrip() for ln in strip_comments(text).split("\n"))
    return [ln for ln in lines if ln]


def changed_lines(a: list[str], b: list[str]) -> int:
    """Added + removed lines between two normalized versions (difflib opcodes)."""
    if a == b:
        return 0
    n = 0
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if tag != "equal":
            n += (i2 - i1) + (j2 - j1)
    return n


def class_names(lines: list[str]) -> list[str]:
    return [m.group(1) for ln in lines if (m := CLASS_NAME_RE.match(ln))]


# ---------------------------------------------------------------------------- scanning
def find_projects(root: str) -> list[str]:
    """Project roots relative to root, POSIX style: game, then spikes/* in name order."""
    found = []
    if os.path.isfile(os.path.join(root, "game", "project.godot")):
        found.append("game")
    spikes = os.path.join(root, "spikes")
    if os.path.isdir(spikes):
        for d in sorted(os.listdir(spikes)):
            if os.path.isfile(os.path.join(spikes, d, "project.godot")):
                found.append(f"spikes/{d}")
    return found


def scan_project(root: str, project: str) -> list[str]:
    """Repo-relative POSIX paths of the *.gd files in one project, excluded dirs skipped."""
    paths = []
    base = os.path.join(root, *project.split("/"))
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = sorted(d for d in dirnames if d not in EXCLUDED_DIRS)
        for fn in sorted(filenames):
            if fn.endswith(".gd"):
                rel = os.path.relpath(os.path.join(dirpath, fn), root).replace(os.sep, "/")
                paths.append(rel)
    return paths


# ---------------------------------------------------------------------------- git dates
class GitDates:
    """Newest commit date per path (`git log -1 --format=%cI -- path`); "unknown" on any failure."""

    def __init__(self, root: str, enabled: bool = True):
        self.root = root
        self.ok = False
        self.shallow = False
        self.boundary: set[str] = set()
        self.head = UNKNOWN
        if not enabled:
            return
        out = self._git("rev-parse", "--is-inside-work-tree")
        if out != "true":
            return
        self.ok = True
        self.head = self._git("rev-parse", "--short", "HEAD") or UNKNOWN
        self.shallow = self._git("rev-parse", "--is-shallow-repository") == "true"
        if self.shallow:
            shallow_file = self._git("rev-parse", "--git-path", "shallow")
            if shallow_file:
                p = shallow_file if os.path.isabs(shallow_file) else os.path.join(root, shallow_file)
                try:
                    with open(p, encoding="utf-8") as f:
                        self.boundary = {ln.strip() for ln in f if ln.strip()}
                except OSError:
                    pass

    def _git(self, *args: str) -> str | None:
        env = dict(os.environ, GIT_OPTIONAL_LOCKS="0", LC_ALL="C")
        try:
            r = subprocess.run(["git", "-C", self.root, *args], capture_output=True, text=True,
                               timeout=60, env=env, stdin=subprocess.DEVNULL)
        except (OSError, subprocess.SubprocessError):
            return None
        if r.returncode != 0:
            return None
        return r.stdout.strip()

    def date(self, rel: str) -> tuple[str, bool]:
        """(ISO date or "unknown", True when the commit is a shallow-clone boundary)."""
        if not self.ok:
            return UNKNOWN, False
        out = self._git("log", "-1", "--format=%H %cI", "--", rel)
        if not out:
            return UNKNOWN, False
        sha, _, iso = out.partition(" ")
        try:
            datetime.fromisoformat(iso)
        except ValueError:
            return UNKNOWN, False
        return iso, sha in self.boundary


def parse_date(iso: str) -> datetime | None:
    if not iso or iso == UNKNOWN:
        return None
    try:
        return datetime.fromisoformat(iso)
    except ValueError:
        return None


# ---------------------------------------------------------------------------- model
@dataclass
class Copy:
    path: str
    project: str
    sha: str
    norm_sha: str
    lines: list[str]
    date: str = UNKNOWN
    shallow_floor: bool = False
    norm_version: str = ""
    exact_version: str = ""
    diff_vs_mode: int = 0
    vs_canonical: str = ""

    @property
    def dt(self) -> datetime | None:
        return parse_date(self.date)


@dataclass
class Group:
    name: str
    copies: list[Copy]
    exact_versions: int = 0
    norm_versions: int = 0
    status: str = ""
    max_diff: int = 0
    total_diff: int = 0
    mode_version: str = ""
    canonical: str = ""
    rule: str = ""
    rule_text: str = ""
    confidence: str = ""
    ws_only_paths: list[str] = field(default_factory=list)


@dataclass
class Report:
    root: str
    projects: list[str]
    scripts: int
    groups: list[Group]
    collisions: list[dict]
    git_ok: bool
    shallow: bool
    head: str
    elapsed: float = 0.0


def _label_versions(g: Group) -> tuple[str, dict[str, list[Copy]]]:
    """Label normalized groups N1.. (most copies first, game first, then path) and exact
    variants a, b.. inside each; return the mode normalized hash and the groups."""
    by_norm: dict[str, list[Copy]] = defaultdict(list)
    for c in g.copies:
        by_norm[c.norm_sha].append(c)

    def key(item):
        cs = item[1]
        return (-len(cs), 0 if any(c.project == "game" for c in cs) else 1, min(c.path for c in cs))

    ordered = sorted(by_norm.items(), key=key)
    for idx, (_, cs) in enumerate(ordered, 1):
        by_exact: dict[str, list[Copy]] = defaultdict(list)
        for c in cs:
            by_exact[c.sha].append(c)
        exact_ordered = sorted(by_exact.values(), key=lambda xs: (-len(xs), min(c.path for c in xs)))
        for j, xs in enumerate(exact_ordered):
            for c in xs:
                c.norm_version = f"N{idx}"
                c.exact_version = f"N{idx}{_letters(j)}"
    return ordered[0][0], by_norm


def _letters(j: int) -> str:
    s = ""
    j += 1
    while j:
        j, r = divmod(j - 1, 26)
        s = chr(ord("a") + r) + s
    return s


def _content_rank(c: Copy, by_norm: dict[str, list[Copy]], exact_count: Counter) -> tuple:
    """Most common content first: normalized group size, exact group size, then path."""
    return (-len(by_norm[c.norm_sha]), -exact_count[c.sha], c.path)


def pick_canonical(g: Group, by_norm: dict[str, list[Copy]]) -> tuple[Copy, str, str]:
    """Pick by the rules below; if the pick is not under game/ but a game/ copy has the very
    same bytes, name the game/ copy instead (same content, and game/ is where it should live)."""
    pick, rule, why = _pick_by_rule(g, by_norm)
    if pick.project != "game":
        twins = sorted((c for c in g.copies if c.project == "game" and c.sha == pick.sha), key=lambda c: c.path)
        if twins:
            return twins[0], rule + "+game-twin", why + "; game/ holds the same bytes, so the game/ copy is named"
    return pick, rule, why


def _pick_by_rule(g: Group, by_norm: dict[str, list[Copy]]) -> tuple[Copy, str, str]:
    exact_count = Counter(c.sha for c in g.copies)
    rank = lambda c: _content_rank(c, by_norm, exact_count)  # noqa: E731
    known = [c for c in g.copies if c.dt is not None]
    game = [c for c in g.copies if c.project == "game"]
    if game:
        game_known = [c for c in game if c.dt is not None]
        if game_known:
            best = max(c.dt for c in game_known)
            g_pick = sorted((c for c in game_known if c.dt == best), key=rank)[0]
            others = [c.dt for c in g.copies if c.project != "game" and c.dt is not None]
            if not others or g_pick.dt >= max(others):
                return g_pick, "game", "game/ copy exists and is equal to or newer than every other copy"
        elif not known:
            g_pick = sorted(game, key=rank)[0]
            return g_pick, "game-nodates", "game/ copy exists and no copy has a git date"
    if known:
        newest = max(c.dt for c in known)
        cands = sorted((c for c in known if c.dt == newest), key=rank)
        if len(cands) == 1:
            return cands[0], "newest", "newest copy by git commit date"
        if len({c.sha for c in cands}) == 1:
            return cands[0], "newest", "newest copy by git commit date (the copies tied on date have the same bytes)"
        if rank(cands[0])[:2] != rank(cands[-1])[:2]:
            return cands[0], "newest-common", "newest by git date; tie broken by most common content"
        return cands[0], "newest-path", "newest by git date; tie on date and content count, first path"
    pick = sorted(g.copies, key=rank)[0]
    return pick, "common-nodates", "no git dates; most common content"


def analyse(root: str, use_git: bool = True) -> Report:
    t0 = time.perf_counter()
    root = os.path.abspath(root)
    projects = find_projects(root)
    if not projects:
        raise ValueError(f"no Godot projects (game/project.godot or spikes/*/project.godot) under {root}")
    by_name: dict[str, list[tuple[str, str]]] = defaultdict(list)
    all_paths: list[tuple[str, str]] = []
    for p in projects:
        for rel in scan_project(root, p):
            by_name[rel.rsplit("/", 1)[-1]].append((p, rel))
            all_paths.append((p, rel))

    cache: dict[str, tuple[bytes, list[str]]] = {}

    def load(rel: str) -> tuple[bytes, list[str]]:
        if rel not in cache:
            with open(os.path.join(root, *rel.split("/")), "rb") as f:
                raw = f.read()
            cache[rel] = (raw, normalize(raw))
        return cache[rel]

    git = GitDates(root, enabled=use_git)
    groups: list[Group] = []
    diff_cache: dict[tuple[str, str], int] = {}
    for name in sorted(by_name):
        entries = by_name[name]
        if len({p for p, _ in entries}) < 2:
            continue
        copies = []
        for proj, rel in sorted(entries, key=lambda e: (e[0] != "game", e[1])):
            raw, lines = load(rel)
            c = Copy(path=rel, project=proj, sha=hashlib.sha256(raw).hexdigest(),
                     norm_sha=hashlib.sha256("\n".join(lines).encode("utf-8")).hexdigest(), lines=lines)
            c.date, c.shallow_floor = git.date(rel)
            copies.append(c)
        g = Group(name=name, copies=copies)
        g.exact_versions = len({c.sha for c in copies})
        g.norm_versions = len({c.norm_sha for c in copies})
        g.status = ("identical" if g.exact_versions == 1
                    else "whitespace/comments only" if g.norm_versions == 1 else "diverged")
        mode_sha, by_norm = _label_versions(g)
        mode_lines = by_norm[mode_sha][0].lines
        g.mode_version = by_norm[mode_sha][0].norm_version
        mode_exact = Counter(c.sha for c in by_norm[mode_sha]).most_common(1)[0][0]
        for c in copies:
            k = (mode_sha, c.norm_sha)
            if k not in diff_cache:
                diff_cache[k] = changed_lines(mode_lines, c.lines)
            c.diff_vs_mode = diff_cache[k]
            if c.norm_sha == mode_sha and c.sha != mode_exact:
                g.ws_only_paths.append(c.path)
        g.max_diff = max(c.diff_vs_mode for c in copies)
        g.total_diff = sum(c.diff_vs_mode for c in copies)
        can, g.rule, g.rule_text = pick_canonical(g, by_norm)
        g.canonical = can.path
        g.confidence = ("low" if g.rule.startswith(("newest-path", "game-nodates", "common-nodates"))
                        or can.shallow_floor or can.date == UNKNOWN else "normal")
        for c in copies:
            if c is can:
                c.vs_canonical = "canonical"
            elif c.sha == can.sha:
                c.vs_canonical = "same bytes"
            elif c.norm_sha == can.norm_sha:
                c.vs_canonical = "whitespace/comments only"
            else:
                k = (can.norm_sha, c.norm_sha)
                if k not in diff_cache:
                    diff_cache[k] = changed_lines(can.lines, c.lines)
                c.vs_canonical = f"{diff_cache[k]} changed lines"
        groups.append(g)

    # class_name collisions: one class_name declared by more than one distinct file name.
    decl: dict[str, list[tuple[str, str]]] = defaultdict(list)
    for proj, rel in all_paths:
        for cn in class_names(load(rel)[1]):
            decl[cn].append((proj, rel))
    collisions = []
    for cn in sorted(decl):
        files = sorted(decl[cn])
        names = sorted({rel.rsplit("/", 1)[-1] for _, rel in files})
        if len(names) < 2:
            continue
        per_proj = Counter(p for p, _ in files)
        collisions.append({
            "class_name": cn,
            "file_names": names,
            "files": [{"path": rel, "project": p} for p, rel in files],
            "same_project": sorted(p for p, n in per_proj.items() if n > 1),
        })
    return Report(root=root, projects=projects, scripts=len(all_paths), groups=groups,
                  collisions=collisions, git_ok=git.ok, shallow=git.shallow, head=git.head,
                  elapsed=time.perf_counter() - t0)


# ---------------------------------------------------------------------------- output
def summary_counts(rep: Report) -> dict[str, int]:
    """Counts that do not depend on git, so --check works the same on any clone."""
    gs = rep.groups
    return {
        "projects": len(rep.projects),
        "scripts": rep.scripts,
        "shared_names": len(gs),
        "shared_copies": sum(len(g.copies) for g in gs),
        "identical": sum(1 for g in gs if g.exact_versions == 1),
        "diverged_bytes": sum(1 for g in gs if g.exact_versions > 1),
        "whitespace_comment_only": sum(1 for g in gs if g.exact_versions > 1 and g.norm_versions == 1),
        "diverged_normalized": sum(1 for g in gs if g.norm_versions > 1),
        "class_name_collisions": len(rep.collisions),
    }


SUMMARY_LABELS = [
    ("projects", "Godot projects scanned (game/ + spikes/* with project.godot)"),
    ("scripts", "GDScript files scanned (tests/, .godot/, bin/, results/, reference/, analysis/ skipped)"),
    ("shared_names", "Script names copied into more than one project"),
    ("shared_copies", "Copies of those names"),
    ("identical", "Names whose copies are all byte-identical"),
    ("diverged_bytes", "Names with more than one exact-bytes version"),
    ("whitespace_comment_only", "... of which differ only in whitespace / comments"),
    ("diverged_normalized", "Names with more than one version after normalizing (real drift)"),
    ("class_name_collisions", "class_name collisions (one class_name, different file names)"),
]


def summary_block(rep: Report) -> str:
    counts = summary_counts(rep)
    rows = ["| Count | What |", "|---:|---|"]
    rows += [f"| {counts[k]} | {label} |" for k, label in SUMMARY_LABELS]
    return "\n".join(rows)


def ranked(rep: Report) -> list[Group]:
    return sorted(rep.groups, key=lambda g: (-g.max_diff, -g.norm_versions, -g.exact_versions, g.name))


def top_block(rep: Report, n: int = TOP_N) -> str:
    """Most-drifted names; git-free columns only so the table is stable across clones."""
    rows = ["| # | Script | Copies | Exact versions | Normalized versions | Max changed lines vs most common |",
            "|---:|---|---:|---:|---:|---:|"]
    for i, g in enumerate([g for g in ranked(rep) if g.norm_versions > 1][:n], 1):
        rows.append(f"| {i} | `{g.name}` | {len(g.copies)} | {g.exact_versions} | {g.norm_versions} | {g.max_diff} |")
    return "\n".join(rows)


def _date_cell(c: Copy) -> str:
    if c.date == UNKNOWN:
        return UNKNOWN
    return c.date + (" (shallow floor)" if c.shallow_floor else "")


def to_json(rep: Report) -> dict:
    return {
        "tool": "fork_drift",
        "version": TOOL_VERSION,
        "head": rep.head,
        "git": {"available": rep.git_ok, "shallow": rep.shallow},
        "projects": rep.projects,
        "summary": summary_counts(rep),
        "names": [{
            "name": g.name,
            "status": g.status,
            "copies": len(g.copies),
            "exact_versions": g.exact_versions,
            "normalized_versions": g.norm_versions,
            "max_changed_lines_vs_mode": g.max_diff,
            "total_changed_lines_vs_mode": g.total_diff,
            "mode_version": g.mode_version,
            "whitespace_comment_only_copies": g.ws_only_paths,
            "canonical": {"path": g.canonical, "rule": g.rule, "why": g.rule_text, "confidence": g.confidence},
            "copy_list": [{
                "path": c.path,
                "project": c.project,
                "sha256": c.sha,
                "normalized_sha256": c.norm_sha,
                "exact_version": c.exact_version,
                "normalized_version": c.norm_version,
                "date": c.date,
                "shallow_floor": c.shallow_floor,
                "changed_lines_vs_mode": c.diff_vs_mode,
                "vs_canonical": c.vs_canonical,
            } for c in g.copies],
        } for g in ranked(rep)],
        "canonical_map": {g.name: g.canonical for g in sorted(rep.groups, key=lambda g: g.name)},
        "class_name_collisions": rep.collisions,
    }


def to_markdown(rep: Report) -> str:
    L = ["# Fork drift report", ""]
    L.append(f"Commit `{rep.head}`. Tool version {TOOL_VERSION}. "
             f"Git dates: {'available' if rep.git_ok else 'unavailable (every date is unknown)'}"
             f"{'; shallow clone, so a date marked (shallow floor) is the clone boundary and the real last change may be older' if rep.shallow else ''}.")
    L.append("")
    L.append("Version labels: `N1`, `N2` ... are distinct contents after normalizing (comments outside strings, "
             "trailing whitespace, blank lines and CRLF removed), most copies first; `N1a`, `N1b` ... are the "
             "distinct exact-bytes variants inside one normalized version. Changed lines are added + removed "
             "normalized lines (difflib) against the most common version.")
    L += ["", "## Summary", "", summary_block(rep), ""]
    L += ["## Most drifted names", "", top_block(rep), ""]

    L += ["## class_name collisions", ""]
    if not rep.collisions:
        L += ["None.", ""]
    else:
        L += ["Different file names declaring the same `class_name`. Godot needs one script per class_name "
              "inside a project, and the game will need one owner when the spikes merge.", "",
              "| class_name | File names | Files | Same project? |", "|---|---|---|---|"]
        for col in rep.collisions:
            files = "<br>".join(f"`{f['path']}`" for f in col["files"])
            same = ", ".join(col["same_project"]) if col["same_project"] else "no"
            L.append(f"| `{col['class_name']}` | {', '.join(col['file_names'])} | {files} | {same} |")
        L.append("")

    L += ["## Canonical-owner map (proposal)", "",
          "Rule: prefer the game/ copy when it is equal to or newer than every other copy; otherwise the "
          "newest copy by git date; ties broken by most common content. Confidence is low when the pick "
          "came down to path order, had no git date, or its date is a shallow-clone floor: check those by hand.", "",
          "| Script | Status | Proposed canonical | Rule | Confidence | Copies to fold in |", "|---|---|---|---|---|---:|"]
    for g in sorted(rep.groups, key=lambda g: g.name):
        fold = sum(1 for c in g.copies if c.vs_canonical not in ("canonical", "same bytes"))
        L.append(f"| `{g.name}` | {g.status} | `{g.canonical}` | {g.rule} | {g.confidence} | {fold} |")
    L.append("")

    L += ["## Per-name detail", "",
          "Diverged and whitespace/comment-only names, most drifted first. Byte-identical names are listed at the end.", ""]
    identical = []
    for g in ranked(rep):
        if g.status == "identical":
            identical.append(g)
            continue
        L.append(f"### `{g.name}` ({g.status})")
        L.append("")
        L.append(f"{len(g.copies)} copies, {g.exact_versions} exact versions, {g.norm_versions} normalized versions, "
                 f"max {g.max_diff} changed lines vs {g.mode_version}. Canonical: `{g.canonical}` ({g.rule_text}; "
                 f"confidence {g.confidence}).")
        if g.ws_only_paths:
            L.append("Whitespace/comment-only vs the most common bytes: " +
                     ", ".join(f"`{p}`" for p in g.ws_only_paths) + ".")
        L += ["", "| Copy | Version | Last commit | Changed vs most common | vs canonical |", "|---|---|---|---:|---|"]
        for c in g.copies:
            L.append(f"| `{c.path}` | {c.exact_version} | {_date_cell(c)} | {c.diff_vs_mode} | {c.vs_canonical} |")
        L.append("")
    if identical:
        L += ["### Byte-identical names", ""]
        for g in sorted(identical, key=lambda g: g.name):
            L.append(f"- `{g.name}`: " + ", ".join(c.project for c in g.copies))
        L.append("")
    return "\n".join(L)


# ---------------------------------------------------------------------------- doc block
def _block_re(start: str, end: str) -> re.Pattern:
    return re.compile(re.escape(start) + r"(.*?)" + re.escape(end), re.S)


def read_block(text: str, start: str, end: str) -> str | None:
    m = _block_re(start, end).search(text)
    return None if m is None else m.group(1).replace("\r\n", "\n").strip()


def replace_block(text: str, start: str, end: str, body: str, nl: str) -> tuple[str, bool]:
    m = _block_re(start, end).search(text)
    if m is None:
        return text, False
    new = start + nl + body.replace("\n", nl) + nl + end
    return text[:m.start()] + new + text[m.end():], True


# Rows --check leaves out: the plain file total moves with every new script in any project (one per lane push),
# not with drift. --write-doc still writes it; the shared-name and drift counts below it are still checked.
UNCHECKED_ROWS = frozenset({"scripts"})


def _checked_rows(block: str) -> list[str]:
    skip = {f"| {label} |" for k, label in SUMMARY_LABELS if k in UNCHECKED_ROWS}
    return [ln for ln in block.split("\n") if not any(ln.rstrip().endswith(t) for t in skip)]


def check_doc(path: str, rep: Report) -> tuple[int, str]:
    try:
        with open(path, encoding="utf-8", newline="") as f:
            text = f.read()
    except OSError as e:
        return 2, f"cannot read {path}: {e}"
    have = read_block(text, SUMMARY_START, SUMMARY_END)
    if have is None:
        return 1, f"{path}: no {SUMMARY_START} ... {SUMMARY_END} block; run --write-doc {path}"
    want = summary_block(rep)
    if _checked_rows(have) == _checked_rows(want):
        return 0, f"{path}: summary block is fresh"
    diff = "\n".join(difflib.unified_diff(have.split("\n"), want.split("\n"), "doc", "now", lineterm="", n=0))
    return 1, f"{path}: summary block is STALE; run --write-doc {path}\n{diff}"


def write_doc(path: str, rep: Report) -> tuple[int, str]:
    try:
        with open(path, encoding="utf-8", newline="") as f:
            text = f.read()
    except OSError as e:
        return 2, f"cannot read {path}: {e}"
    nl = "\r\n" if "\r\n" in text else "\n"
    text, ok = replace_block(text, SUMMARY_START, SUMMARY_END, summary_block(rep), nl)
    if not ok:
        return 2, f"{path}: no {SUMMARY_START} ... {SUMMARY_END} block to replace"
    text, _ = replace_block(text, TOP_START, TOP_END, top_block(rep), nl)
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    return 0, f"{path}: summary and top-drift blocks written"


# ---------------------------------------------------------------------------- CLI
def _write(path: str, text: str) -> None:
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--root", default=".", help="repo root holding game/ and spikes/ (default: .)")
    ap.add_argument("--out", help="write the Markdown report here (default: not written)")
    ap.add_argument("--json", help="write the JSON report here")
    ap.add_argument("--check", metavar="DOC", help="exit 1 if DOC's fork_drift summary block is stale")
    ap.add_argument("--write-doc", metavar="DOC", help="regenerate DOC's summary and top-drift blocks in place")
    ap.add_argument("--no-git", action="store_true", help="skip git dates (every date is unknown)")
    ap.add_argument("--quiet", action="store_true", help="print nothing but errors and --check results")
    a = ap.parse_args(argv)
    try:
        rep = analyse(a.root, use_git=not a.no_git)
    except (OSError, ValueError) as e:
        print(f"fork_drift: cannot load inputs: {type(e).__name__}: {e}", file=sys.stderr)
        return 2
    if a.out:
        _write(a.out, to_markdown(rep) + "\n")
    if a.json:
        _write(a.json, json.dumps(to_json(rep), indent=2, sort_keys=True) + "\n")
    rc = 0
    if a.write_doc:
        code, msg = write_doc(a.write_doc, rep)
        print(f"fork_drift: {msg}", file=sys.stderr)
        rc = max(rc, code)
    if a.check:
        code, msg = check_doc(a.check, rep)
        print(f"fork_drift: {msg}", file=sys.stderr if code else sys.stdout)
        rc = max(rc, code)
    if not a.quiet:
        s = summary_counts(rep)
        print(f"fork_drift: {s['shared_names']} shared names ({s['shared_copies']} copies in {s['projects']} projects), "
              f"{s['diverged_bytes']} diverged bytes, {s['whitespace_comment_only']} whitespace/comment-only, "
              f"{s['diverged_normalized']} diverged after normalizing, {s['class_name_collisions']} class_name "
              f"collisions; git dates {'on' if rep.git_ok else 'off'} ({rep.elapsed:.2f} s)", file=sys.stderr)
    return rc


if __name__ == "__main__":
    sys.exit(main())
