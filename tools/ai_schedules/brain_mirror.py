"""Run NpcBrain.evaluate_base_routine from game/people/ai/npc_brain.gd in Python.

The function body is translated line by line from the GDScript source each
time it is loaded, so the mirror follows the game code instead of a copy of it.
The translator knows only the shapes the function uses today (a match on role,
if-chains that each return a dictionary); anything else raises MirrorError, so
a change to the function's shape is noticed rather than mis-read.
"""
from __future__ import annotations

import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
NPC_BRAIN = os.path.join(ROOT, "game", "people", "ai", "npc_brain.gd")


class MirrorError(Exception):
    pass


def _state_names(src: str) -> dict:
    return {m.group(1): m.group(1) for m in re.finditer(r"^const STATE_([A-Z_]+) := \d+", src, re.M)}


def _default_zone_table(src: str, func: str) -> dict:
    m = re.search(r"static func %s\(p_role: String\) -> String:\n(.*?)\n\n" % func, src, re.S)
    if not m:
        raise MirrorError("%s not found" % func)
    out, roles = {}, []
    for line in m.group(1).splitlines():
        s = line.strip()
        if s.endswith(":") and s not in ("match p_role:",):
            roles = ["_"] if s == "_:" else re.findall(r'"([a-z_]+)"', s)
        r = re.match(r'return "([a-z_]+)"', s)
        if r:
            for role in roles:
                out[role] = r.group(1)
    return out


def translate(src: str) -> str:
    """Python source of a function base_routine(role, minute, is_market_day, ...)."""
    m = re.search(r"func evaluate_base_routine\(sim_tick: int, is_market_day: bool\) -> Dictionary:\n(.*?)\n\n\n", src, re.S)
    if not m:
        raise MirrorError("evaluate_base_routine not found in npc_brain.gd")
    py = ["def base_routine(role, sim_tick, is_market_day, shift_min, shift_parity, pious_val, home_zone, work_zone):"]
    seen_match = False
    for raw in m.group(1).splitlines():
        if not raw.strip() or raw.strip().startswith("#"):
            continue
        tabs = len(raw) - len(raw.lstrip("\t"))
        s = raw.strip()
        if seen_match:
            tabs -= 1
        ind = "    " * tabs
        if s == "var local_min := posmod(sim_tick + shift_min, 1440)":
            py.append(ind + "local_min = (sim_tick + shift_min) % 1440")
        elif s == "var pious := trait_val(TRAIT_PIOUS)":
            py.append(ind + "pious = pious_val")
        elif s == "match role:":
            seen_match = True
        elif s == "_:":
            py.append(ind + "if True:")
        elif re.fullmatch(r'("[a-z_]+",\s*)*"[a-z_]+":', s):
            roles = re.findall(r'"([a-z_]+)"', s)
            py.append(ind + "if role in %r:" % (tuple(roles),))
        elif s.startswith("if ") and s.endswith(":"):
            cond = s[3:-1]
            if not re.fullmatch(r"[a-z_ 0-9<>=!]+", cond.replace(" and ", " ").replace(" or ", " ")):
                raise MirrorError("unexpected condition: %s" % s)
            py.append(ind + "if %s:" % cond)
        elif s.startswith("return {"):
            body = s[len("return "):]
            body = re.sub(r"\bSTATE_([A-Z_]+)\b", r'"\1"', body)
            body = body.replace("true", "True").replace("false", "False")
            py.append(ind + "return " + body)
        else:
            raise MirrorError("unexpected line in evaluate_base_routine: %s" % s)
    return "\n".join(py) + "\n"


class Brain:
    def __init__(self, path: str = NPC_BRAIN):
        with open(path, encoding="utf-8") as fh:
            self.src = fh.read()
        self.states = _state_names(self.src)
        self.default_home = _default_zone_table(self.src, "default_home_zone_for")
        self.default_work = _default_zone_table(self.src, "default_work_zone_for")
        ns: dict = {}
        exec(compile(translate(self.src), "npc_brain_mirror", "exec"), ns)  # noqa: S102 - generated from repo source
        self._fn = ns["base_routine"]
        m = re.search(r"shift_min = clampi\(int\(spec.get\(\"shift_min\", 0\)\), (-?\d+), (-?\d+)\)", self.src)
        self.shift_clamp = (int(m.group(1)), int(m.group(2))) if m else None

    def home_zone_for(self, role: str) -> str:
        return self.default_home.get(role, self.default_home.get("_", "homes_west"))

    def work_zone_for(self, role: str) -> str:
        return self.default_work.get(role, self.default_work.get("_", "market_square"))

    def routine(self, role: str, minute: int, market_day: bool = False, shift_min: int = 0,
                shift_parity: int = 0, pious: int = 0, home_zone: str | None = None,
                work_zone: str | None = None) -> dict:
        return self._fn(role, minute, market_day, shift_min, shift_parity & 1, pious,
                        home_zone or self.home_zone_for(role), work_zone or self.work_zone_for(role))
