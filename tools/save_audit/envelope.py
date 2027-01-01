#!/usr/bin/env python3
"""Reference reader, writer and validator for the RealmGDX save envelope (docs/SAVES.md).

This is the test oracle for the PC implementation of ONE save container for every system.
It follows docs/SIM_CONTRACT.md section 15 wherever section 15 decided something, and it
follows chronicle/src/save.cpp where the contract leaves a byte-level detail open but the
shipped code already fixed it. Everything else is marked PROPOSED here and in docs/SAVES.md.

    Preamble   "RLMSAVE\\0"  u32 format_version  u16 contract_major  u16 contract_minor   (15.1, decided)
    Header     u32 header_len, TLV records {u16 tag; u32 len; bytes}, u32 header_crc32    (15.1 field list;
               TLV byte layout and header CRC PROPOSED)
    Chunks     repeated {u32 FourCC; u16 chunk_version; u16 flags; u64 length; u32 crc32; payload}  (15.1, decided)
    Terminator chunk END_ {u32 chunk_count; u64 end_offset}                                 (PROPOSED)

Little-endian throughout (15.1). CRC-32 is IEEE 802.3 (reflected 0xEDB88320, init and xorout
0xFFFFFFFF), byte-identical to chronicle/src/save.cpp crc32() and to zlib.crc32.

format_version 3 is the envelope. format_version 2 is what Chronicle writes today (fixed-order
header, no TLV, no END_); it is read as a legacy format and upgraded (migration "format_v2_to_v3").

Python 3.11+ standard library only.

CLI:
  python3 envelope.py validate FILE...          validate files, print a summary, exit 1 on any bad file
  python3 envelope.py pick DIR                  keep-last-good: print the save a load should use
  python3 envelope.py sample OUT [--slots N]    write a small sample envelope (for the PC's fixture tests)
  python3 envelope.py upgrade IN OUT            rewrite a legacy format-2 Chronicle save as format 3
"""
from __future__ import annotations

import argparse
import dataclasses
import json
import math
import os
import re
import struct
import sys
import zlib
from typing import Any, Callable, Iterable

# --------------------------------------------------------------------------------------------- constants
MAGIC = b"RLMSAVE\x00"                        # 15.1 (decided)
FORMAT_VERSION = 3                            # PROPOSED (15.1 says 1; Chronicle writes 2: docs/SAVES.md Q1)
LEGACY_FORMATS = (2,)                         # chronicle/src/save.cpp SAVE_FORMAT = 2
CONTRACT_MAJOR = 0                            # chronicle/src/contract.h, SIM_CONTRACT v0.4
CONTRACT_MINOR = 4

# Chunk flags. CONTRACT and OPTIONAL are named by 15.1; their bit values are the ones save.cpp writes.
F_CONTRACT = 1                                # hashed, refuse the load when unknown (15.1)
F_OPTIONAL = 2                                # skip when unknown (15.1)
F_LZ4 = 4                                     # 15.1 PROVISIONAL "LZ4 per chunk, flag bit": bit value PROPOSED
F_JSON = 8                                    # PROPOSED: payload is envelope JSON (non-contract chunks only)
F_SECTIONED = 16                              # PROPOSED: payload is a section table (per-slot or per-subsystem)
KNOWN_FLAGS = F_CONTRACT | F_OPTIONAL | F_LZ4 | F_JSON | F_SECTIONED

SHARED_SECTION = 255                          # PROPOSED: the world/shared section of a "mixed" chunk
                                              # (same value as journal slot 255 = host/system, 15.3)
MAX_JSON_SAFE_INT = (1 << 53) - 1             # larger JSON ints must be {"$i64": "<16 hex>"}
I64_TAG = "$i64"                              # the tag spikes/m6_notables_v2 and spikes/m8_scale_travel use
SAVE_EXT = ".rlmsav"
TMP_SUFFIX = ".tmp"

_PREAMBLE = struct.Struct("<8sIHH")
_CHUNK_HDR = struct.Struct("<IHHQI")          # FourCC, version, flags, length, crc32 (15.1)
_SECTION_HDR = struct.Struct("<IHHI")         # key, version, flags, length (PROPOSED)
_TLV_HDR = struct.Struct("<HI")


def crc32(data: bytes) -> int:
    """IEEE CRC-32; equals chronicle/src/save.cpp crc32() (tests check the bitwise version)."""
    return zlib.crc32(data) & 0xFFFFFFFF


def fourcc(tag: str) -> int:
    b = tag.encode("ascii")
    if len(b) != 4:
        raise ValueError(f"FourCC must be 4 ASCII bytes: {tag!r}")
    return int.from_bytes(b, "little")        # save.cpp fourcc(): t[0] is the low byte


def tag_of(code: int) -> str:
    return code.to_bytes(4, "little").decode("latin-1")


# --------------------------------------------------------------------------------------------- registry
@dataclasses.dataclass(frozen=True)
class ChunkSpec:
    tag: str
    contract: bool           # hashed contract chunk (15.2 column "Contract (hashed)?")
    scope: str               # "world" | "slot" (sections keyed by player slot) | "mixed" (slots + section 255)
    owner: str               # owning subsystem
    version: int             # current chunk_version
    status: str              # "decided" (15.2 + save.cpp), "staged" (15.2, not written yet), "proposed"
    source: str              # where it is defined
    sections: tuple = ()     # FourCC section keys for tag-sectioned chunks (BUBL)
    required: bool = False

    @property
    def json_ok(self) -> bool:
        return not self.contract and self.tag not in ("JRNL", "END_")

    @property
    def sectioned(self) -> bool:
        return self.scope in ("slot", "mixed") or bool(self.sections)


def _c(tag, contract, scope, owner, version, status, source, sections=(), required=False):
    return ChunkSpec(tag, contract, scope, owner, version, status, source, tuple(sections), required)


# Order is the chunk order (15.2: "Chunk order is the table order above"); proposed chunks follow PLYR.
REGISTRY_LIST = [
    _c("KNOB", True, "world", "Chronicle: resolved world knob table", 2, "decided", "15.2; save.cpp KNOB v2", required=True),
    _c("MAP_", True, "world", "Chronicle: mutable Map fields", 1, "staged", "15.2 (staged)"),
    _c("PERS", True, "world", "Chronicle: Person", 2, "decided", "6.2; save.cpp PERS v2"),
    _c("HOUS", True, "world", "Chronicle: Household", 1, "decided", "6.3"),
    _c("SETL", True, "world", "Chronicle: Settlement", 1, "decided", "6.4"),
    _c("BLDG", True, "world", "Chronicle: Building", 1, "decided", "6.5"),
    _c("PROV", True, "world", "Chronicle: Province", 1, "decided", "6.6"),
    _c("FCTN", True, "world", "Chronicle: Faction", 2, "decided", "6.7; save.cpp FCTN v2"),
    _c("PRTY", True, "world", "Chronicle: Party", 2, "decided", "6.8; save.cpp PRTY v2"),
    _c("SITE", True, "world", "Chronicle: Site", 1, "decided", "6.9"),
    _c("ITEM", True, "world", "Chronicle: promoted Items", 1, "staged", "6.10 (M5)"),
    _c("EVNT", True, "world", "Chronicle: Event log", 2, "decided", "6.12; save.cpp EVNT v2"),
    _c("INFO", True, "world", "Chronicle: Info side table", 1, "decided", "6.11"),
    _c("RELN", True, "world", "Chronicle: Relationship side table", 1, "decided", "6.11"),
    _c("SKIL", True, "world", "Chronicle: Skills side table", 1, "staged", "6.11"),
    _c("SITU", True, "world", "Chronicle: Situation", 3, "decided", "6.11; save.cpp SITU v3"),
    _c("QUST", True, "world", "Chronicle: Quest", 1, "staged", "6.11 (M4)"),
    _c("POLI", True, "world", "Chronicle: policies", 1, "staged", "15.2"),
    _c("ROUT", True, "world", "Chronicle: routes", 1, "staged", "15.2"),
    _c("ANML", True, "world", "Chronicle: Animal herds", 1, "decided", "6.13"),
    _c("PSLT", True, "world", "Chronicle: PlayerSlot", 1, "decided", "6.11, 20.1", required=True),
    _c("DIRV", True, "world", "Chronicle: player directives (absent while empty)", 1, "decided", "20.8; save.cpp DIRV v1"),
    _c("NEWS", True, "world", "Chronicle: a player's deeds whose news is on the road (absent while empty)", 1, "decided", "cloud U; save.cpp NEWS v1"),
    _c("TDAY", True, "world", "Chronicle: a player's town, its year day by day (absent while empty)", 1, "decided", "20.23; save.cpp TDAY v1"),
    _c("HEIR", True, "world", "Chronicle: players whose heir plays on (absent while empty)", 1, "decided", "20.17; save.cpp HEIR v1"),
    _c("RWTH", True, "world", "Chronicle: the players' own sky on the roads (absent until told)", 1, "decided", "20.18; save.cpp RWTH v1"),
    _c("PLCE", True, "world", "Chronicle: places founded by players (absent while empty)", 1, "decided", "20.19; save.cpp PLCE v1"),
    _c("STND", True, "world", "Chronicle: Standing", 1, "staged", "6.11 (M7)"),
    _c("SCHD", True, "world", "Chronicle: scheduler state", 1, "decided", "15.2"),
    _c("JRNL", False, "world", "Chronicle: journal since last keyframe", 2, "decided", "15.3; save.cpp JRNL v2"),
    _c("KEYF", False, "world", "Chronicle: decadal keyframes", 1, "staged", "15.2"),
    _c("VOXD", False, "world", "VoxelWorld: voxel deltas per 64^3 section", 1, "staged", "15.3"),
    _c("BUBL", False, "world", "Bubble: actors, MatterSim, blame, AI", 1, "staged", "15.2",
       sections=("ACTR", "BLAM", "MATR", "MNST", "STLH", "PSTR")),
    _c("LDGR", False, "slot", "Crafting: per-player item ledgers", 1, "staged", "15.2; 6.10"),
    _c("PLYR", False, "slot", "UI: per-player journal, map, recipes, dialogue memory", 1, "staged", "15.2"),
    _c("QDIR", False, "mixed", "Quests: director bindings, beat engine, density director", 1, "proposed", "SAVES.md"),
    _c("DUNG", False, "mixed", "Dungeons: gates, keys, puzzles, traps, ladders", 1, "proposed", "SAVES.md"),
    _c("GATH", False, "mixed", "Gathering: forage nodes, regrow, tracks, mine hits", 1, "proposed", "SAVES.md"),
    _c("LAIR", False, "mixed", "Bestiary: lair growth and raiding parties", 1, "proposed", "SAVES.md"),
    _c("NOTB", False, "mixed", "Notables v2 and player political ledgers", 1, "proposed", "SAVES.md"),
    _c("CRIM", False, "mixed", "Crime: syndicates, fence, trials, disguise", 1, "proposed", "SAVES.md"),
    _c("PROG", False, "mixed", "Progression: skills, companions, deeds, reputation, council", 1, "proposed", "SAVES.md"),
    _c("TRVL", False, "mixed", "Travel: mounts, saddlebags, ferries, news inbox", 1, "proposed", "SAVES.md"),
    _c("ECON", False, "mixed", "Civic: banking, siege, market days", 1, "proposed", "SAVES.md"),
    _c("WARB", False, "world", "Battle: instanced war band battle", 1, "proposed", "SAVES.md"),
    _c("RSCH", False, "world", "Region tier: schedule overrides", 1, "proposed", "SAVES.md"),
    _c("END_", False, "world", "Envelope: terminator", 1, "proposed", "SAVES.md", required=True),
]
REGISTRY = {s.tag: s for s in REGISTRY_LIST}
ORDER = {s.tag: i for i, s in enumerate(REGISTRY_LIST)}
SCOPES = ("world", "slot", "mixed")


# Header TLVs. 1..9 are the 15.1 field list; 0x100+ are PROPOSED additions.
@dataclasses.dataclass(frozen=True)
class HeaderField:
    tag: int
    name: str
    kind: str                # u8 u32 u64 i64 str
    required: bool
    source: str


HEADER_FIELDS = [
    HeaderField(0x0001, "world_seed", "u64", True, "15.1"),
    HeaderField(0x0002, "tick", "i64", True, "15.1 (Tick = i64, chronicle/src/types.h)"),
    HeaderField(0x0003, "theme_id", "str", True, "15.1"),
    HeaderField(0x0004, "registry_hash", "u64", True, "15.1"),
    HeaderField(0x0005, "game_build", "str", True, "15.1"),
    HeaderField(0x0006, "schema_version", "u32", True, "15.1"),
    HeaderField(0x0007, "knob_table", "str", True, "15.1 (sorted key=value text, world scope)"),
    HeaderField(0x0008, "journal_cursor", "u64", True, "15.1"),
    HeaderField(0x0009, "player_slot_count", "u8", True, "15.1"),
    HeaderField(0x0100, "state_hash", "u64", False, "PROPOSED (Chronicle format 2 already writes it)"),
    HeaderField(0x0101, "save_serial", "u64", False, "PROPOSED (keep-last-good ordering)"),
    HeaderField(0x0102, "save_kind", "u8", False, "PROPOSED (0 manual, 1 auto, 2 quick, 3 ironman, 4 exit)"),
    HeaderField(0x0103, "ironman", "u8", False, "PROPOSED"),
    HeaderField(0x0104, "wallclock_unix", "u64", False, "PROPOSED (display only, never hashed)"),
    HeaderField(0x0105, "label", "str", False, "PROPOSED (save list UI)"),
    HeaderField(0x0106, "world_id", "str", False, "PROPOSED (campaign id; one slot directory per world)"),
]
HEADER_BY_TAG = {f.tag: f for f in HEADER_FIELDS}
HEADER_BY_NAME = {f.name: f for f in HEADER_FIELDS}
SAVE_KINDS = {0: "manual", 1: "auto", 2: "quick", 3: "ironman", 4: "exit"}
_INT_KINDS = {"u8": ("<B", 0, 0xFF), "u32": ("<I", 0, 0xFFFFFFFF), "u64": ("<Q", 0, (1 << 64) - 1),
              "i64": ("<q", -(1 << 63), (1 << 63) - 1)}

PSLT_ROW_BYTES = 32   # save.cpp io_slot: u8 slot, u64 person, i64 joined, u64 focus, u32 seq, u8 flags, u16 compression


# --------------------------------------------------------------------------------------------- migrations
NATIVE = "native"     # migration implemented in Chronicle C++ (save.cpp); the oracle checks the chain only

# Registered chunk migrations (15.5: migrate_<TAG>_v<N>_to_v<N+1>). Values are NATIVE or a pure function
# bytes -> bytes on the chunk payload (JSON chunks may migrate here). The two NATIVE entries are the
# migrations save.cpp load_bytes() implements today.
MIGRATIONS: dict[str, Any] = {
    "migrate_PRTY_v1_to_v2": NATIVE,
    "migrate_SITU_v2_to_v3": NATIVE,
}


# --------------------------------------------------------------------------------------------- errors / model
class SaveError(Exception):
    def __init__(self, code: str, message: str):
        super().__init__(f"{code}: {message}")
        self.code = code
        self.message = message


@dataclasses.dataclass
class Section:
    key: int
    version: int
    flags: int
    payload: bytes

    @property
    def label(self) -> str:
        return tag_of(self.key) if self.key > 0xFFFF else str(self.key)


@dataclasses.dataclass
class Chunk:
    tag: str
    version: int
    flags: int
    payload: bytes
    crc: int | None = None
    offset: int = 0
    sections: list[Section] | None = None
    migrated: list[str] = dataclasses.field(default_factory=list)

    def json(self) -> Any:
        return decode_json_payload(self.payload)


@dataclasses.dataclass
class Envelope:
    format_version: int
    contract_major: int
    contract_minor: int
    header: dict[str, Any]
    chunks: list[Chunk]
    legacy: bool = False
    migrations: list[str] = dataclasses.field(default_factory=list)
    skipped: list[str] = dataclasses.field(default_factory=list)
    warnings: list[str] = dataclasses.field(default_factory=list)
    unknown_header_tags: list[int] = dataclasses.field(default_factory=list)

    def chunk(self, tag: str) -> Chunk | None:
        for c in self.chunks:
            if c.tag == tag:
                return c
        return None

    @property
    def tags(self) -> list[str]:
        return [c.tag for c in self.chunks]


# --------------------------------------------------------------------------------------------- JSON payloads
def _encode_json_value(v: Any) -> Any:
    if isinstance(v, bool) or v is None or isinstance(v, str):
        return v
    if isinstance(v, int):
        if -MAX_JSON_SAFE_INT <= v <= MAX_JSON_SAFE_INT:
            return v
        if not -(1 << 63) <= v <= (1 << 64) - 1:
            raise SaveError("json", f"integer out of 64-bit range: {v}")
        return {I64_TAG: format(v & ((1 << 64) - 1), "016x")}
    if isinstance(v, float):
        if not math.isfinite(v):
            raise SaveError("json", "NaN/Inf is not allowed in a save payload")
        return v
    if isinstance(v, dict):
        out = {}
        for k, val in v.items():
            if not isinstance(k, str):
                raise SaveError("json", f"object keys must be strings (got {type(k).__name__})")
            out[k] = _encode_json_value(val)
        return out
    if isinstance(v, (list, tuple)):
        return [_encode_json_value(x) for x in v]
    raise SaveError("json", f"unsupported value type {type(v).__name__}")


def encode_json_payload(obj: Any) -> bytes:
    """Envelope JSON (PROPOSED): UTF-8, sorted keys, compact, ints beyond +-(2^53-1) as {"$i64": hex16}."""
    enc = _encode_json_value(obj)
    return json.dumps(enc, sort_keys=True, separators=(",", ":"), ensure_ascii=False,
                      allow_nan=False).encode("utf-8")


_HEX16 = re.compile(r"[0-9a-f]{16}")


def _decode_json_value(v: Any, signed: bool) -> Any:
    if isinstance(v, dict):
        if I64_TAG in v:
            if len(v) != 1 or not isinstance(v[I64_TAG], str) or not _HEX16.fullmatch(v[I64_TAG]):
                raise SaveError("json", f"malformed {I64_TAG} value: {v!r}")
            u = int(v[I64_TAG], 16)
            if signed and u >= 1 << 63:
                u -= 1 << 64
            return u
        return {k: _decode_json_value(x, signed) for k, x in v.items()}
    if isinstance(v, list):
        return [_decode_json_value(x, signed) for x in v]
    if isinstance(v, bool) or v is None:
        return v
    if isinstance(v, int) and not -MAX_JSON_SAFE_INT <= v <= MAX_JSON_SAFE_INT:
        raise SaveError("json", f"bare JSON integer {v} exceeds 2^53-1 (must be {I64_TAG})")
    return v


def _reject_constant(name: str):
    raise SaveError("json", f"non-finite number {name} in payload")


def decode_json_payload(data: bytes, signed: bool = True) -> Any:
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError as e:
        raise SaveError("json", f"payload is not UTF-8: {e}") from None
    try:
        obj = json.loads(text, parse_constant=_reject_constant)
    except SaveError:
        raise
    except ValueError as e:
        raise SaveError("json", f"payload is not JSON: {e}") from None
    if not isinstance(obj, dict):
        raise SaveError("json", "payload root must be a JSON object")
    return _decode_json_value(obj, signed)


# --------------------------------------------------------------------------------------------- sections
def pack_sections(sections: Iterable[Section]) -> bytes:
    secs = sorted(sections, key=lambda s: s.key)
    out = bytearray(struct.pack("<I", len(secs)))
    for s in secs:
        out += _SECTION_HDR.pack(s.key, s.version, s.flags, len(s.payload))
        out += s.payload
    return bytes(out)


def unpack_sections(data: bytes) -> list[Section]:
    if len(data) < 4:
        raise SaveError("sections", "section table shorter than its count")
    (n,) = struct.unpack_from("<I", data, 0)
    pos, out, last = 4, [], -1
    for i in range(n):
        if pos + _SECTION_HDR.size > len(data):
            raise SaveError("sections", f"section {i} header truncated")
        key, ver, flags, ln = _SECTION_HDR.unpack_from(data, pos)
        pos += _SECTION_HDR.size
        if pos + ln > len(data):
            raise SaveError("sections", f"section {i} body truncated")
        if key <= last:
            raise SaveError("sections", f"section keys must be strictly ascending (key {key} after {last})")
        last = key
        out.append(Section(key, ver, flags, bytes(data[pos:pos + ln])))
        pos += ln
    if pos != len(data):
        raise SaveError("sections", f"{len(data) - pos} trailing byte(s) after the section table")
    return out


def slot_section(slot: int, obj: Any, version: int = 1) -> Section:
    return Section(slot, version, F_JSON, encode_json_payload(obj))


def tag_section(tag: str, obj: Any, version: int = 1) -> Section:
    return Section(fourcc(tag), version, F_JSON, encode_json_payload(obj))


# --------------------------------------------------------------------------------------------- writing
def _tlv(field: HeaderField, value: Any) -> bytes:
    if field.kind == "str":
        if not isinstance(value, str):
            raise SaveError("header_tlv", f"{field.name} must be a string")
        body = value.encode("utf-8")
    else:
        fmt, lo, hi = _INT_KINDS[field.kind]
        if not isinstance(value, int) or isinstance(value, bool) or not lo <= value <= hi:
            raise SaveError("header_tlv", f"{field.name} must be an int in [{lo}, {hi}]")
        body = struct.pack(fmt, value)
    return _TLV_HDR.pack(field.tag, len(body)) + body


def build_header(header: dict[str, Any]) -> bytes:
    missing = [f.name for f in HEADER_FIELDS if f.required and f.name not in header]
    if missing:
        raise SaveError("header_tlv", f"missing required header field(s): {', '.join(missing)}")
    unknown = [k for k in header if k not in HEADER_BY_NAME]
    if unknown:
        raise SaveError("header_tlv", f"unknown header field(s): {', '.join(unknown)}")
    tlvs = b"".join(_tlv(f, header[f.name]) for f in HEADER_FIELDS if f.name in header)
    return struct.pack("<I", len(tlvs)) + tlvs + struct.pack("<I", crc32(tlvs))


def default_flags(tag: str) -> int:
    spec = REGISTRY.get(tag)
    if spec is None:
        return F_OPTIONAL
    f = F_CONTRACT if spec.contract else F_OPTIONAL
    if spec.sectioned:
        f |= F_SECTIONED
    return f


def make_chunk(tag: str, payload: bytes | None = None, *, obj: Any = None, sections: Iterable[Section] | None = None,
               version: int | None = None, flags: int | None = None) -> Chunk:
    """Convenience constructor: raw bytes, a JSON object (obj) or a list of sections."""
    spec = REGISTRY.get(tag)
    ver = version if version is not None else (spec.version if spec else 1)
    fl = flags if flags is not None else default_flags(tag)
    if sections is not None:
        payload = pack_sections(sections)
        fl |= F_SECTIONED
    elif obj is not None:
        payload = encode_json_payload(obj)
        fl |= F_JSON
    if payload is None:
        payload = b""
    return Chunk(tag, ver, fl, bytes(payload))


def build_envelope(header: dict[str, Any], chunks: Iterable[Chunk], *, format_version: int = FORMAT_VERSION,
                   contract_major: int = CONTRACT_MAJOR, contract_minor: int = CONTRACT_MINOR,
                   terminate: bool = True) -> bytes:
    """Serialise an envelope. Chunks are written in the order given (callers keep 15.2 order); END_ is appended."""
    out = bytearray(_PREAMBLE.pack(MAGIC, format_version, contract_major, contract_minor))
    out += build_header(header)
    n = 0
    for c in chunks:
        if c.tag == "END_":
            continue
        out += _CHUNK_HDR.pack(fourcc(c.tag), c.version, c.flags, len(c.payload), crc32(c.payload))
        out += c.payload
        n += 1
    if terminate:
        end_off = len(out)
        body = struct.pack("<IQ", n, end_off)
        out += _CHUNK_HDR.pack(fourcc("END_"), 1, F_OPTIONAL, len(body), crc32(body)) + body
    return bytes(out)


def build_legacy_v2(header: dict[str, Any], chunks: Iterable[Chunk], contract_minor: int = CONTRACT_MINOR) -> bytes:
    """Write Chronicle's current format 2 (save.cpp save_bytes), for fixtures and migration tests."""
    def s(x: str) -> bytes:
        b = x.encode("utf-8")
        return struct.pack("<I", len(b)) + b
    out = bytearray(_PREAMBLE.pack(MAGIC, 2, CONTRACT_MAJOR, contract_minor))
    out += struct.pack("<Qq", header["world_seed"], header["tick"])
    out += s(header.get("theme_id", "fantasy")) + s(header.get("game_build", "chronicle")) + s(header["knob_table"])
    out += struct.pack("<QQ", header.get("journal_cursor", 0), header.get("state_hash", 0))
    for c in chunks:
        out += _CHUNK_HDR.pack(fourcc(c.tag), c.version, c.flags, len(c.payload), crc32(c.payload)) + c.payload
    return bytes(out)


# --------------------------------------------------------------------------------------------- reading
class _Reader:
    def __init__(self, data: bytes, pos: int = 0):
        self.d, self.pos = data, pos

    def take(self, n: int, what: str) -> bytes:
        if n < 0 or self.pos + n > len(self.d):
            raise SaveError("truncated", f"{what}: need {n} byte(s) at offset {self.pos}, file has {len(self.d)}")
        b = self.d[self.pos:self.pos + n]
        self.pos += n
        return b

    def unpack(self, st: struct.Struct | str, what: str):
        st = struct.Struct(st) if isinstance(st, str) else st
        return st.unpack(self.take(st.size, what))

    def string(self, what: str) -> str:
        (n,) = self.unpack("<I", what)
        return self.take(n, what).decode("utf-8", "replace")


def _parse_header_v3(r: _Reader, env: Envelope) -> None:
    (hlen,) = r.unpack("<I", "header length")
    tlvs = r.take(hlen, "header TLVs")
    (hcrc,) = r.unpack("<I", "header crc")
    if crc32(tlvs) != hcrc:
        raise SaveError("header_crc", "header CRC mismatch")
    t = _Reader(tlvs)
    seen = set()
    while t.pos < len(tlvs):
        tag, ln = t.unpack(_TLV_HDR, "header TLV")
        body = t.take(ln, f"header TLV 0x{tag:04x}")
        if tag in seen:
            raise SaveError("header_tlv", f"duplicate header TLV 0x{tag:04x}")
        seen.add(tag)
        f = HEADER_BY_TAG.get(tag)
        if f is None:
            env.unknown_header_tags.append(tag)           # TLV: unknown fields are skipped
            continue
        if f.kind == "str":
            try:
                env.header[f.name] = body.decode("utf-8")
            except UnicodeDecodeError:
                raise SaveError("header_tlv", f"{f.name} is not UTF-8") from None
        else:
            fmt = _INT_KINDS[f.kind][0]
            if ln != struct.calcsize(fmt):
                raise SaveError("header_tlv", f"{f.name}: {ln} byte(s), expected {struct.calcsize(fmt)}")
            env.header[f.name] = struct.unpack(fmt, body)[0]
    missing = [f.name for f in HEADER_FIELDS if f.required and f.name not in env.header]
    if missing:
        raise SaveError("header_tlv", f"missing required header field(s): {', '.join(missing)}")


def _parse_header_v2(r: _Reader, env: Envelope) -> None:
    seed, tick = r.unpack("<Qq", "legacy header")
    env.header.update(world_seed=seed, tick=tick)
    env.header["theme_id"] = r.string("legacy theme")
    env.header["game_build"] = r.string("legacy build")
    env.header["knob_table"] = r.string("legacy knob table")
    jc, sh = r.unpack("<QQ", "legacy header")
    env.header.update(journal_cursor=jc, state_hash=sh)


def _check_sections(c: Chunk, spec: ChunkSpec, env: Envelope) -> None:
    c.sections = unpack_sections(c.payload)
    slots = env.header.get("player_slot_count")
    for s in c.sections:
        if s.flags & ~F_JSON:
            raise SaveError("sections", f"{c.tag} section {s.label}: unknown section flags 0x{s.flags:x}")
        if spec.sections:
            if tag_of(s.key) not in spec.sections:
                env.warnings.append(f"{c.tag}: unknown section {tag_of(s.key)!r} skipped")
                continue
        elif s.key == SHARED_SECTION:
            if spec.scope != "mixed":
                raise SaveError("slot_range", f"{c.tag}: shared section 255 only exists in mixed chunks")
        elif slots is not None and s.key >= slots:
            raise SaveError("slot_range", f"{c.tag}: section for slot {s.key} but player_slot_count = {slots}")
        elif s.key >= SHARED_SECTION:
            raise SaveError("slot_range", f"{c.tag}: section key {s.key} is not a player slot")
        if s.flags & F_JSON:
            try:
                decode_json_payload(s.payload)
            except SaveError as e:
                raise SaveError("json", f"{c.tag} section {s.label}: {e.message}") from None


def _check_pslt(c: Chunk, env: Envelope) -> None:
    if c.version != 1 or len(c.payload) < 4:
        return
    (n,) = struct.unpack_from("<I", c.payload, 0)
    if len(c.payload) != 4 + n * PSLT_ROW_BYTES:
        raise SaveError("pslt", f"PSLT: {n} row(s) need {4 + n * PSLT_ROW_BYTES} bytes, chunk has {len(c.payload)}")
    slots = [c.payload[4 + i * PSLT_ROW_BYTES] for i in range(n)]
    if slots != sorted(set(slots)):
        raise SaveError("pslt", f"PSLT rows must be sorted by unique slot (6.11): {slots}")
    psc = env.header.get("player_slot_count")
    if psc is None:                                        # legacy: derive the slot count from PSLT
        env.header["player_slot_count"] = (max(slots) + 1) if slots else 1
    elif slots and max(slots) >= psc:
        raise SaveError("slot_range", f"PSLT has slot {max(slots)} but player_slot_count = {psc}")


def read_envelope(data: bytes, *, migrations: dict[str, Any] | None = None) -> Envelope:
    """Parse and validate an envelope (format 3) or a legacy Chronicle save (format 2). Raises SaveError."""
    migrations = MIGRATIONS if migrations is None else migrations
    r = _Reader(data)
    magic, fmt, cmaj, cmin = r.unpack(_PREAMBLE, "preamble")
    if magic != MAGIC:
        raise SaveError("magic", "not an RLMSAVE file")
    if fmt > FORMAT_VERSION:
        raise SaveError("format_newer", f"format_version {fmt} is newer than this reader ({FORMAT_VERSION})")
    if fmt != FORMAT_VERSION and fmt not in LEGACY_FORMATS:
        raise SaveError("format_unknown", f"format_version {fmt} is not readable (reader knows {FORMAT_VERSION} "
                                          f"and legacy {list(LEGACY_FORMATS)})")
    if cmaj != CONTRACT_MAJOR:                             # 15.5: major mismatch refuses, naming the versions
        raise SaveError("contract_major", f"save contract {cmaj}.{cmin}, reader contract "
                                          f"{CONTRACT_MAJOR}.{CONTRACT_MINOR}: major version mismatch")
    if cmin > CONTRACT_MINOR:                              # 15.5: newer refuses
        raise SaveError("contract_minor_newer", f"save contract {cmaj}.{cmin} is newer than reader "
                                                f"{CONTRACT_MAJOR}.{CONTRACT_MINOR}")
    env = Envelope(fmt, cmaj, cmin, {}, [], legacy=fmt != FORMAT_VERSION)
    if env.legacy:
        _parse_header_v2(r, env)
        env.migrations.append(f"format_v{fmt}_to_v{FORMAT_VERSION}")
    else:
        _parse_header_v3(r, env)
    if cmin < CONTRACT_MINOR:
        env.migrations.append(f"contract_{cmaj}.{cmin}_to_{CONTRACT_MAJOR}.{CONTRACT_MINOR}")

    last_order, seen, end_seen = -1, set(), None
    while r.pos < len(data):
        if end_seen is not None:
            raise SaveError("trailing", f"{len(data) - r.pos} byte(s) after END_")
        off = r.pos
        code, ver, flags, ln, crc = r.unpack(_CHUNK_HDR, "chunk header")
        tag = tag_of(code)
        payload = r.take(ln, f"chunk {tag!r} payload")
        if crc32(payload) != crc:
            raise SaveError("chunk_crc", f"CRC mismatch in chunk {tag!r} at offset {off}")
        spec = REGISTRY.get(tag)
        if spec is None:
            if flags & F_OPTIONAL and not flags & F_CONTRACT:
                env.skipped.append(tag)                    # 15.1: unknown OPTIONAL chunks are skipped
                continue
            raise SaveError("chunk_unknown_contract", f"unknown chunk {tag!r} is not OPTIONAL; refusing (15.1)")
        if tag in seen:
            raise SaveError("duplicate_chunk", f"chunk {tag!r} appears twice")
        seen.add(tag)
        if ORDER[tag] <= last_order:
            raise SaveError("chunk_order", f"chunk {tag!r} is out of 15.2 order")
        last_order = ORDER[tag]
        if flags & ~KNOWN_FLAGS:
            raise SaveError("flags", f"chunk {tag!r} has unknown flag bits 0x{flags & ~KNOWN_FLAGS:x}")
        if bool(flags & F_CONTRACT) == bool(flags & F_OPTIONAL):
            raise SaveError("flags", f"chunk {tag!r} must set exactly one of CONTRACT/OPTIONAL")
        if bool(flags & F_CONTRACT) != spec.contract:
            raise SaveError("flags", f"chunk {tag!r}: CONTRACT flag disagrees with 15.2")
        if flags & F_JSON and not spec.json_ok:
            raise SaveError("flags", f"chunk {tag!r}: contract and journal chunks are binary canonical (15.1)")
        if spec.sectioned != bool(flags & F_SECTIONED):
            raise SaveError("flags", f"chunk {tag!r}: SECTIONED flag must be "
                                     f"{'set' if spec.sectioned else 'clear'} (scope {spec.scope})")
        if flags & F_JSON and flags & F_SECTIONED:
            raise SaveError("flags", f"chunk {tag!r}: JSON is a per-section flag in a SECTIONED chunk")
        c = Chunk(tag, ver, flags, payload, crc, off)

        if tag == "END_":
            if len(payload) != 12:
                raise SaveError("end_mismatch", "END_ payload must be 12 bytes")
            n, end_off = struct.unpack("<IQ", payload)
            if n != len(env.chunks) + len(env.skipped) or end_off != off:
                raise SaveError("end_mismatch", f"END_ says {n} chunk(s) before offset {end_off}; "
                                                f"found {len(env.chunks) + len(env.skipped)} before {off}")
            end_seen = off
            continue

        if ver == 0:
            raise SaveError("chunk_version", f"chunk {tag!r} has version 0")
        if ver > spec.version:
            raise SaveError("chunk_version_newer", f"chunk {tag!r} v{ver} is newer than reader v{spec.version}")
        if ver < spec.version:                             # 15.5: run the registered migration chain
            for n in range(ver, spec.version):
                name = f"migrate_{tag}_v{n}_to_v{n + 1}"
                fn = migrations.get(name)
                if fn is None:
                    raise SaveError("no_migration", f"chunk {tag!r} v{ver} needs {name}, which is not registered")
                if fn is not NATIVE:
                    c.payload = fn(c.payload)
                c.migrated.append(name)
                env.migrations.append(name)
            c.version = spec.version
        if flags & F_LZ4:
            env.warnings.append(f"{tag}: LZ4-compressed payload not decoded by the oracle (CRC checked)")
        elif flags & F_SECTIONED:
            _check_sections(c, spec, env)
        elif flags & F_JSON:
            decode_json_payload(c.payload)
        if tag == "PSLT":
            _check_pslt(c, env)
        env.chunks.append(c)

    if not env.legacy and end_seen is None:
        raise SaveError("missing_end", "no END_ chunk: the file is truncated or was not finished")
    need = [s.tag for s in REGISTRY_LIST if s.required and s.tag != "END_"]
    absent = [t for t in need if t not in seen]
    if absent:
        raise SaveError("required_missing", f"required chunk(s) missing: {', '.join(absent)}")
    if env.legacy:
        env.header.setdefault("player_slot_count", 1)
    return env


def upgrade_legacy(env: Envelope, extra_header: dict[str, Any] | None = None) -> bytes:
    """Rewrite a parsed legacy envelope as format 3 (fields format 2 lacks default to 0 / '')."""
    h = {"registry_hash": 0, "schema_version": 0}
    h.update({k: v for k, v in env.header.items() if k in HEADER_BY_NAME})
    h.update(extra_header or {})
    return build_envelope(h, env.chunks, contract_minor=CONTRACT_MINOR)


# --------------------------------------------------------------------------------------------- files, slots
@dataclasses.dataclass
class FileReport:
    path: str
    ok: bool
    error: str = ""
    code: str = ""
    envelope: Envelope | None = None
    mtime_ns: int = 0

    @property
    def serial(self) -> int:
        if self.envelope is None:
            return -1
        return int(self.envelope.header.get("save_serial", -1))


def validate_file(path: str, *, migrations: dict[str, Any] | None = None) -> FileReport:
    try:
        st = os.stat(path)
        with open(path, "rb") as f:
            data = f.read()
    except OSError as e:
        return FileReport(path, False, str(e), "io")
    try:
        env = read_envelope(data, migrations=migrations)
    except SaveError as e:
        return FileReport(path, False, e.message, e.code, None, st.st_mtime_ns)
    return FileReport(path, True, "", "", env, st.st_mtime_ns)


def list_saves(slot_dir: str) -> list[str]:
    if not os.path.isdir(slot_dir):
        return []
    return sorted(os.path.join(slot_dir, n) for n in os.listdir(slot_dir)
                  if n.endswith(SAVE_EXT) and os.path.isfile(os.path.join(slot_dir, n)))


@dataclasses.dataclass
class PickResult:
    chosen: FileReport | None
    rejected: list[FileReport]                # bad files, newest first
    newer_rejected: list[FileReport]          # bad files newer than the chosen one (warn the player)

    @property
    def path(self) -> str | None:
        return self.chosen.path if self.chosen else None


def pick_last_good(slot_dir: str, *, migrations: dict[str, Any] | None = None) -> PickResult:
    """Keep-last-good (PROPOSED policy, G-36): the newest save in a slot directory that validates.

    Newest = highest header save_serial, then newest mtime, then name. Files that fail validation are never
    chosen; the ones newer (by mtime) than the chosen save are reported so the UI can say "your latest save was
    damaged, loaded <label> instead". *.tmp files are unfinished writes and are ignored.
    """
    reports = [validate_file(p, migrations=migrations) for p in list_saves(slot_dir)]
    good = sorted((r for r in reports if r.ok), key=lambda r: (r.serial, r.mtime_ns, r.path), reverse=True)
    bad = sorted((r for r in reports if not r.ok), key=lambda r: (r.mtime_ns, r.path), reverse=True)
    chosen = good[0] if good else None
    newer = [r for r in bad if chosen is None or r.mtime_ns >= chosen.mtime_ns]
    return PickResult(chosen, bad, newer)


def next_serial(slot_dir: str) -> int:
    best = 0
    for p in list_saves(slot_dir):
        r = validate_file(p)
        best = max(best, r.serial)
    return best + 1


def atomic_write(path: str, data: bytes) -> None:
    """Write to <path>.tmp, fsync, then rename over <path> (a crash leaves the old file or a .tmp)."""
    tmp = path + TMP_SUFFIX
    with open(tmp, "wb") as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp, path)


def write_save(slot_dir: str, name: str, header: dict[str, Any], chunks: Iterable[Chunk]) -> str:
    os.makedirs(slot_dir, exist_ok=True)
    h = dict(header)
    h.setdefault("save_serial", next_serial(slot_dir))
    path = os.path.join(slot_dir, name if name.endswith(SAVE_EXT) else name + SAVE_EXT)
    atomic_write(path, build_envelope(h, chunks))
    return path


def autosave_target(slot_dir: str, rotate: int = 3) -> str:
    """The rotating autosave file to overwrite: a missing slot first, then a damaged one, then the oldest serial.
    This never overwrites the newest good autosave while rotate >= 2."""
    cands = []
    for i in range(rotate):
        p = os.path.join(slot_dir, f"auto.{i}{SAVE_EXT}")
        if not os.path.exists(p):
            return p
        r = validate_file(p)
        cands.append((0 if not r.ok else 1, r.serial, i, p))
    return min(cands)[3]


def write_autosave(slot_dir: str, header: dict[str, Any], chunks: Iterable[Chunk], rotate: int = 3) -> str:
    os.makedirs(slot_dir, exist_ok=True)
    target = autosave_target(slot_dir, rotate)
    h = dict(header)
    h["save_kind"] = 1
    return write_save(slot_dir, os.path.basename(target), h, chunks)


# --------------------------------------------------------------------------------------------- samples
def sample_header(slots: int = 2, **over: Any) -> dict[str, Any]:
    h = {
        "world_seed": 0xC0FFEE1234567890, "tick": 9_007_199_254_741_007, "theme_id": "fantasy",
        "registry_hash": 0x1234ABCD5678EF00, "game_build": "realmgdx sample", "schema_version": 2,
        "knob_table": "economy.price_band=0.25\nworld.size=medium\n", "journal_cursor": 0,
        "player_slot_count": slots, "state_hash": 0x23AB2AADA9FA6CD0, "save_kind": 0, "ironman": 0,
        "label": "sample", "world_id": "sample-world",
    }
    h.update(over)
    return h


def pslt_payload(slots: Iterable[int]) -> bytes:
    rows = [struct.pack("<BQqQIBH", s, (1 << 56) | (s + 1), 0, 0, 0, 2 | (1 if s == 0 else 0), 0) for s in slots]
    return struct.pack("<I", len(rows)) + b"".join(rows)


def sample_chunks(slots: int = 2) -> list[Chunk]:
    """A small envelope touching every payload kind: binary contract chunks, a JSON world chunk,
    slot-sectioned and mixed chunks, and a tag-sectioned BUBL."""
    big = (1 << 63) - 25
    return [
        make_chunk("KNOB", b"\x02\x00\x00\x00knob"),
        make_chunk("PSLT", pslt_payload(range(slots))),
        make_chunk("SCHD", struct.pack("<qq", 600, 610) + b"\x00\x00\x00\x00"),
        make_chunk("JRNL", b"\x00\x00\x00\x00"),
        make_chunk("BUBL", sections=[tag_section("ACTR", {"actors": [{"id": big, "hp": 41}]}),
                                     tag_section("BLAM", {"slots": {}, "gen": 3})]),
        make_chunk("LDGR", sections=[slot_section(s, {"next_item_seq": 3 + s, "items": []}) for s in range(slots)]),
        make_chunk("PLYR", sections=[slot_section(s, {"pinned_quest": 0, "notes": [f"slot {s}"]})
                                     for s in range(slots)]),
        make_chunk("QDIR", sections=[slot_section(SHARED_SECTION, {"bindings": {"0x10": "clear_threat"}})]
                   + [slot_section(s, {"subscribed": [big]}) for s in range(slots)]),
        make_chunk("WARB", obj={"active": False, "seed": big}),
    ]


def write_sample(path: str, slots: int = 2, **header: Any) -> str:
    atomic_write(path, build_envelope(sample_header(slots, **header), sample_chunks(slots)))
    return path


# --------------------------------------------------------------------------------------------- CLI
def describe(env: Envelope) -> str:
    h = env.header
    lines = [f"format {env.format_version}{' (legacy)' if env.legacy else ''}, contract "
             f"{env.contract_major}.{env.contract_minor}, tick {h.get('tick')}, seed 0x{h.get('world_seed', 0):016x}, "
             f"slots {h.get('player_slot_count')}, serial {h.get('save_serial', '-')}, "
             f"kind {SAVE_KINDS.get(h.get('save_kind', -1), '-')}"]
    lines.append("chunks: " + " ".join(f"{c.tag}v{c.version}" for c in env.chunks))
    if env.migrations:
        lines.append("migrations: " + ", ".join(env.migrations))
    if env.skipped:
        lines.append("skipped unknown OPTIONAL: " + ", ".join(env.skipped))
    for w in env.warnings:
        lines.append("warning: " + w)
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    v = sub.add_parser("validate")
    v.add_argument("files", nargs="+")
    p = sub.add_parser("pick")
    p.add_argument("dir")
    s = sub.add_parser("sample")
    s.add_argument("out")
    s.add_argument("--slots", type=int, default=2)
    u = sub.add_parser("upgrade")
    u.add_argument("src")
    u.add_argument("dst")
    a = ap.parse_args(argv)

    if a.cmd == "validate":
        bad = 0
        for f in a.files:
            r = validate_file(f)
            if r.ok:
                print(f"OK   {f}\n" + "\n".join("     " + x for x in describe(r.envelope).splitlines()))
            else:
                bad += 1
                print(f"BAD  {f}: [{r.code}] {r.error}")
        return 1 if bad else 0
    if a.cmd == "pick":
        res = pick_last_good(a.dir)
        for r in res.newer_rejected:
            print(f"damaged (newer than the chosen save): {r.path}: [{r.code}] {r.error}")
        if res.chosen is None:
            print("no good save in " + a.dir)
            return 1
        print(res.chosen.path)
        return 0
    if a.cmd == "sample":
        write_sample(a.out, a.slots)
        print(f"wrote {a.out}")
        return 0
    if a.cmd == "upgrade":
        r = validate_file(a.src)
        if not r.ok:
            print(f"BAD  {a.src}: [{r.code}] {r.error}")
            return 1
        atomic_write(a.dst, upgrade_legacy(r.envelope))
        print(f"wrote {a.dst}")
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
