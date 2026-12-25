"""Shared helpers for the overhaul quality checks (tools/overhaul_checks).

Every check returns a CheckResult: a status (PASS, FAIL or NEEDS_PC), the numbers it measured, the limits
it compared them with and a short list of findings (file:line or object names) a person can act on.

Python 3.11+ standard library only (ground_confetti.py also uses numpy).
"""
from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass, field
from typing import Any

PASS = "PASS"
FAIL = "FAIL"
NEEDS_PC = "NEEDS_PC"   # the check needs a Godot probe run on the Windows PC and none was supplied

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_CONFIG = os.path.join(HERE, "config.json")


@dataclass
class CheckResult:
    check: str
    status: str
    summary: str
    metrics: dict[str, Any] = field(default_factory=dict)
    limits: dict[str, Any] = field(default_factory=dict)
    findings: list[str] = field(default_factory=list)
    source: str = ""          # where the numbers came from: "static:<files>" or "probe:<file>"
    notes: list[str] = field(default_factory=list)

    def to_dict(self) -> dict[str, Any]:
        return {
            "check": self.check,
            "status": self.status,
            "summary": self.summary,
            "metrics": self.metrics,
            "limits": self.limits,
            "findings": self.findings,
            "source": self.source,
            "notes": self.notes,
        }


def load_config(path: str | None = None) -> dict[str, Any]:
    with open(path or DEFAULT_CONFIG, encoding="utf-8") as f:
        return json.load(f)


def needs_pc(check: str, what: str, how: str) -> CheckResult:
    return CheckResult(
        check=check,
        status=NEEDS_PC,
        summary=f"no probe data: {what}",
        notes=[how],
    )


def rel(root: str, path: str) -> str:
    return os.path.relpath(path, root).replace(os.sep, "/")


def iter_files(root: str, subdirs: list[str], exts: tuple[str, ...]) -> list[str]:
    out: list[str] = []
    for sub in subdirs:
        base = os.path.join(root, sub)
        if os.path.isfile(base):
            if base.endswith(exts):
                out.append(base)
            continue
        for dirpath, dirnames, filenames in os.walk(base):
            dirnames[:] = sorted(d for d in dirnames if not d.startswith("."))
            for fn in sorted(filenames):
                if fn.endswith(exts):
                    out.append(os.path.join(dirpath, fn))
    return out


# ------------------------------------------------------------------------------------------- GDScript literals
_NUM = r"[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?"
VEC2_RE = re.compile(rf"Vector2\(\s*({_NUM})\s*,\s*({_NUM})\s*\)")
VEC3_RE = re.compile(rf"Vector3\(\s*({_NUM})\s*,\s*({_NUM})\s*,\s*({_NUM})\s*\)")


def strip_comment(line: str) -> str:
    """Drops a trailing GDScript '#' comment, ignoring '#' inside string literals."""
    out = []
    quote = ""
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                out.append(line[i:i + 2])
                i += 2
                continue
            if c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
        elif c == "#":
            break
        out.append(c)
        i += 1
    return "".join(out)


def find_block(text: str, start_pattern: str, open_ch: str, close_ch: str) -> tuple[str, int] | None:
    """Returns (block text including the brackets, 1-based start line) for the first bracket block opened
    after `start_pattern` (a regex), matching nested brackets. None if not found."""
    m = re.search(start_pattern, text)
    if not m:
        return None
    i = text.find(open_ch, m.end())
    if i < 0:
        return None
    depth = 0
    for j in range(i, len(text)):
        if text[j] == open_ch:
            depth += 1
        elif text[j] == close_ch:
            depth -= 1
            if depth == 0:
                return text[i:j + 1], text.count("\n", 0, i) + 1
    return None


def percentile(values: list[float], q: float) -> float:
    """Linear-interpolated percentile, q in 0..100 (same as numpy's default)."""
    if not values:
        return float("nan")
    s = sorted(values)
    if len(s) == 1:
        return float(s[0])
    pos = (len(s) - 1) * q / 100.0
    lo = int(pos)
    hi = min(lo + 1, len(s) - 1)
    return float(s[lo] + (s[hi] - s[lo]) * (pos - lo))
