"""Reads the machine-readable parts of docs/SIM_CONTRACT.md.

- RNG stream constants from the §4.3 code block (`0x09 MON 01 LairGrowth ...`) -> {"MON_LairGrowth", ...}.
- Every `<!-- enum Name -->` marker followed by a fenced block of `<number> <Name>` pairs.
- Event-kind aliases from the paragraph that starts with `**Aliases**` (names that are not separate kinds).
"""
from __future__ import annotations

import re
from dataclasses import dataclass, field

DOMAIN_LINE = re.compile(r"^0x([0-9A-Fa-f]{2})\s+([A-Z]{2,5})\s+(.*)$")
PAIR = re.compile(r"\b([0-9A-Fa-f]{2})\s+([A-Za-z][A-Za-z0-9]*)")
ENUM_MARK = re.compile(r"<!--\s*enum\s+(\w+)\s*-->")
ENUM_PAIR = re.compile(r"\b(\d+)\s+([A-Za-z_][A-Za-z0-9_]*)")
APPENDED_CONST = re.compile(r"\b([A-Z]{2,5})_([A-Za-z][A-Za-z0-9]*)\s+0x([0-9A-Fa-f]{4})")


@dataclass
class Contract:
    path: str
    streams: dict = field(default_factory=dict)   # "MON_Hunt" -> 0x0906
    domains: set = field(default_factory=set)     # {"MON", "QST", ...}
    enums: dict = field(default_factory=dict)     # "DeedKind" -> {"Kill": 1, ...}
    event_aliases: set = field(default_factory=set)
    text: str = ""

    def enum(self, name):
        return self.enums.get(name, {})


def parse_contract(path: str) -> Contract:
    with open(path, encoding="utf-8") as f:
        text = f.read()
    c = Contract(path=path, text=text)
    lines = text.splitlines()

    # --- §4.3 stream block: the first fenced block whose lines start with 0x00 SYS ...
    in_block = False
    domain = None
    dom_hi = None
    for line in lines:
        s = line.rstrip()
        if s.startswith("```"):
            if in_block:
                if c.streams:
                    break
                in_block = False
            else:
                in_block = True
            domain = None
            continue
        if not in_block:
            continue
        m = DOMAIN_LINE.match(s.strip())
        if m:
            dom_hi, domain, rest = int(m.group(1), 16), m.group(2), m.group(3)
            c.domains.add(domain)
        elif domain and s.startswith((" ", "\t")):
            rest = s
        else:
            continue
        for lo, name in PAIR.findall(rest):
            c.streams[f"{domain}_{name}"] = (dom_hi << 8) | int(lo, 16)
    # constants that are only written as `XXX_Name 0x0906` in prose tables
    for dom, name, val in APPENDED_CONST.findall(text):
        if dom in c.domains:
            c.streams.setdefault(f"{dom}_{name}", int(val, 16))

    # --- enums
    for i, line in enumerate(lines):
        m = ENUM_MARK.search(line)
        if not m:
            continue
        name = m.group(1)
        vals = {}
        j = i + 1
        while j < len(lines) and not lines[j].strip().startswith("```"):
            j += 1
        j += 1
        while j < len(lines) and not lines[j].strip().startswith("```"):
            body = lines[j]
            if "(" in body and not ENUM_PAIR.match(body.strip()):
                j += 1   # header line such as "DeedKind (u16, append-only)"
                continue
            for num, ident in ENUM_PAIR.findall(body):
                vals[ident] = int(num)
            j += 1
        c.enums[name] = vals

    # --- aliases paragraph (§6.12)
    for para in re.split(r"\n\s*\n", text):
        if para.lstrip().startswith("**Aliases**"):
            c.event_aliases.update(re.findall(r"`([A-Z][A-Za-z]+)`", para))
    return c
