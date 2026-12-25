"""Tests for the reference save-envelope reader/writer (tools/save_audit/envelope.py)."""
import dataclasses
import json
import os
import re
import struct
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
import envelope as E  # noqa: E402


def _crc32_save_cpp(data: bytes) -> int:
    """Bit-for-bit port of chronicle/src/save.cpp crc32()."""
    c = 0xFFFFFFFF
    for b in data:
        c ^= b
        for _ in range(8):
            c = (c >> 1) ^ (0xEDB88320 & (-(c & 1) & 0xFFFFFFFF))
    return ~c & 0xFFFFFFFF


def sample_bytes(slots=2, chunks=None, **kw):
    return E.build_envelope(E.sample_header(slots), chunks if chunks is not None else E.sample_chunks(slots), **kw)


def chunk_offset(data: bytes, tag: str) -> int:
    env = E.read_envelope(data)
    return env.chunk(tag).offset


# ------------------------------------------------------------------------------------------ basics
def test_crc32_matches_chronicle_implementation():
    for blob in (b"", b"RLMSAVE\x00", bytes(range(256)) * 3, b"The quick brown fox"):
        assert E.crc32(blob) == _crc32_save_cpp(blob)


def test_fourcc_byte_order_matches_save_cpp():
    assert E.fourcc("KNOB") == ord("K") | ord("N") << 8 | ord("O") << 16 | ord("B") << 24
    assert E.tag_of(E.fourcc("END_")) == "END_"


def test_round_trip_sample_envelope():
    data = sample_bytes()
    assert data[:8] == b"RLMSAVE\x00"
    env = E.read_envelope(data)
    assert env.format_version == E.FORMAT_VERSION and not env.legacy
    assert (env.contract_major, env.contract_minor) == (E.CONTRACT_MAJOR, E.CONTRACT_MINOR)
    hdr = E.sample_header(2)
    for k, v in hdr.items():
        assert env.header[k] == v, k
    assert env.tags == ["KNOB", "PSLT", "SCHD", "JRNL", "BUBL", "LDGR", "PLYR", "QDIR", "WARB"]
    assert env.migrations == [] and env.skipped == []
    for written, read in zip(E.sample_chunks(2), env.chunks):
        assert (written.tag, written.version, written.flags, written.payload) == \
               (read.tag, read.version, read.flags, read.payload)
    # 64-bit values survive the JSON payloads exactly (hex64 tag above 2^53)
    assert env.chunk("WARB").json()["seed"] == (1 << 63) - 25
    qdir = env.chunk("QDIR")
    assert [s.key for s in qdir.sections] == [0, 1, E.SHARED_SECTION]
    assert E.decode_json_payload(qdir.sections[0].payload)["subscribed"] == [(1 << 63) - 25]
    # sections are sorted by their u32 key; a FourCC key is little-endian, so "BLAM" < "ACTR"
    assert [E.tag_of(s.key) for s in env.chunk("BUBL").sections] == ["BLAM", "ACTR"]
    # re-encoding the parsed envelope is byte-identical
    assert E.build_envelope(env.header, env.chunks) == data


def test_negative_and_unsigned_64_bit_json():
    for v in (-(1 << 63), -(1 << 53), 1 << 53, (1 << 63) - 1):
        enc = E.encode_json_payload({"v": v})
        assert b"$i64" in enc
        assert E.decode_json_payload(enc)["v"] == v
    top = (1 << 64) - 1
    assert E.decode_json_payload(E.encode_json_payload({"v": top}), signed=False)["v"] == top
    assert E.decode_json_payload(E.encode_json_payload({"v": top}))["v"] == -1
    assert E.encode_json_payload({"v": (1 << 53) - 1}) == b'{"v":9007199254740991}'


# ------------------------------------------------------------------------------------------ corruption
def test_corrupt_chunk_is_detected():
    data = bytearray(sample_bytes())
    off = chunk_offset(bytes(data), "LDGR")
    data[off + 20 + 7] ^= 0x40                             # a byte inside LDGR's payload
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(bytes(data))
    assert ei.value.code == "chunk_crc" and "LDGR" in ei.value.message


def test_corrupt_header_is_detected():
    data = bytearray(sample_bytes())
    data[16 + 4 + 10] ^= 0x01                              # inside the TLV block
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(bytes(data))
    assert ei.value.code == "header_crc"


def test_truncation_mid_chunk_and_at_chunk_boundary():
    data = sample_bytes()
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(data[:-30])
    assert ei.value.code == "truncated"
    end_off = chunk_offset(data, "WARB") + 20 + len(E.sample_chunks(2)[-1].payload)
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(data[:end_off])                     # cut exactly before END_
    assert ei.value.code == "missing_end"


def test_trailing_bytes_and_end_mismatch():
    data = sample_bytes()
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(data + b"\x00" * 4)
    assert ei.value.code in ("trailing", "truncated")
    # splice: drop the WARB chunk but keep the old END_ (count and offset no longer match)
    env = E.read_envelope(data)
    warb = env.chunk("WARB")
    spliced = data[:warb.offset] + data[warb.offset + 20 + len(warb.payload):]
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(spliced)
    assert ei.value.code == "end_mismatch"


def test_bad_magic():
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(b"NOTASAVE" + sample_bytes()[8:])
    assert ei.value.code == "magic"


# ------------------------------------------------------------------------------------------ versions
def test_reject_unknown_future_major_version():
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(contract_major=E.CONTRACT_MAJOR + 1))
    assert ei.value.code == "contract_major"
    assert "1.4" in ei.value.message and "0.4" in ei.value.message   # 15.5: the message names the versions


def test_reject_newer_minor_and_newer_format():
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(contract_minor=E.CONTRACT_MINOR + 1))
    assert ei.value.code == "contract_minor_newer"
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(format_version=E.FORMAT_VERSION + 1))
    assert ei.value.code == "format_newer"
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(format_version=1))
    assert ei.value.code == "format_unknown"


def test_accept_migratable_older_minor_version():
    chunks = E.sample_chunks(2)
    chunks.insert(1, E.make_chunk("PRTY", b"\x00\x00\x00\x00", version=1))   # pre-M4 PRTY v1
    env = E.read_envelope(sample_bytes(chunks=chunks, contract_minor=3))
    assert env.contract_minor == 3
    assert "contract_0.3_to_0.4" in env.migrations
    assert "migrate_PRTY_v1_to_v2" in env.migrations
    assert env.chunk("PRTY").version == 2 and env.chunk("PRTY").migrated == ["migrate_PRTY_v1_to_v2"]


def test_older_chunk_without_registered_migration_is_refused():
    chunks = E.sample_chunks(2)
    chunks.insert(1, E.make_chunk("PERS", b"\x00\x00\x00\x00", version=1))   # Chronicle has no PERS v1 path
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=chunks))
    assert ei.value.code == "no_migration" and "migrate_PERS_v1_to_v2" in ei.value.message


def test_newer_chunk_version_is_refused():
    chunks = E.sample_chunks(2)
    chunks[2] = E.make_chunk("SCHD", chunks[2].payload, version=2)
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=chunks))
    assert ei.value.code == "chunk_version_newer"


def test_python_migration_runs_on_json_chunk(monkeypatch):
    data = sample_bytes()                                  # WARB written as v1
    monkeypatch.setitem(E.REGISTRY, "WARB", dataclasses.replace(E.REGISTRY["WARB"], version=2))

    def migrate(payload):
        obj = E.decode_json_payload(payload)
        obj["orders"] = ["hold"]
        return E.encode_json_payload(obj)

    env = E.read_envelope(data, migrations={"migrate_WARB_v1_to_v2": migrate})
    assert env.chunk("WARB").version == 2
    assert env.chunk("WARB").json()["orders"] == ["hold"]


# ------------------------------------------------------------------------------------------ structure
def test_unknown_optional_chunk_skipped_unknown_contract_refused():
    chunks = E.sample_chunks(2) + [E.Chunk("ZZZZ", 1, E.F_OPTIONAL, b"future")]
    env = E.read_envelope(sample_bytes(chunks=chunks))
    assert env.skipped == ["ZZZZ"]
    chunks[-1] = E.Chunk("ZZZZ", 1, E.F_CONTRACT, b"future")
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=chunks))
    assert ei.value.code == "chunk_unknown_contract"


def test_order_duplicate_and_required_chunks():
    ch = E.sample_chunks(2)
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=[ch[1], ch[0]] + ch[2:]))
    assert ei.value.code == "chunk_order"
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=ch[:2] + [ch[1]] + ch[2:]))
    assert ei.value.code in ("duplicate_chunk", "chunk_order")
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=[c for c in ch if c.tag != "PSLT"]))
    assert ei.value.code == "required_missing"


def test_flag_rules():
    ch = E.sample_chunks(2)
    bad = [dataclasses.replace(ch[0], flags=E.F_CONTRACT | E.F_JSON)] + ch[1:]
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=bad))
    assert ei.value.code == "flags"                         # contract chunks are binary canonical
    bad = [dataclasses.replace(ch[0], flags=E.F_OPTIONAL)] + ch[1:]
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=bad))
    assert ei.value.code == "flags"                         # KNOB is a contract chunk (15.2)
    bad = ch[:5] + [dataclasses.replace(ch[5], flags=E.F_OPTIONAL | E.F_JSON,
                                        payload=E.encode_json_payload({"a": 1}))] + ch[6:]
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=bad))
    assert ei.value.code == "flags"                         # LDGR is per-slot: must be SECTIONED


def test_json_payload_rules():
    for bad in (b'{"v": 9007199254740993}', b'{"v": NaN}', b'{"v": {"$i64": "12"}}', b"[1,2]", b"\xff\xfe"):
        with pytest.raises(E.SaveError):
            E.decode_json_payload(bad)
    with pytest.raises(E.SaveError):
        E.encode_json_payload({"v": float("inf")})
    ch = E.sample_chunks(2)
    ch[-1] = dataclasses.replace(ch[-1], payload=b'{"seed": 18446744073709551000}')
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=ch))
    assert ei.value.code == "json"


def test_slot_rules():
    ch = E.sample_chunks(2)
    ch[1] = E.make_chunk("PSLT", E.pslt_payload([0, 1, 2]))       # 3 PSLT rows, header says 2 slots
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=ch))
    assert ei.value.code == "slot_range"
    ch = E.sample_chunks(2)
    ch[6] = E.make_chunk("PLYR", sections=[E.slot_section(0, {}), E.slot_section(5, {})])
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=ch))
    assert ei.value.code == "slot_range"
    ch = E.sample_chunks(2)
    ch[6] = E.make_chunk("PLYR", sections=[E.slot_section(0, {}), E.slot_section(E.SHARED_SECTION, {})])
    with pytest.raises(E.SaveError) as ei:
        E.read_envelope(sample_bytes(chunks=ch))
    assert ei.value.code == "slot_range"                   # PLYR is per-slot only; 255 belongs to mixed chunks


def test_unknown_bubble_section_is_skipped_with_warning():
    ch = E.sample_chunks(2)
    ch[4] = E.make_chunk("BUBL", sections=[E.tag_section("ACTR", {}), E.tag_section("ZZZZ", {})])
    env = E.read_envelope(sample_bytes(chunks=ch))
    assert any("ZZZZ" in w for w in env.warnings)


def test_header_requires_15_1_fields():
    h = E.sample_header(2)
    del h["registry_hash"]
    with pytest.raises(E.SaveError) as ei:
        E.build_envelope(h, E.sample_chunks(2))
    assert ei.value.code == "header_tlv"


# ------------------------------------------------------------------------------------------ legacy format 2
def test_legacy_chronicle_format_2_reads_and_upgrades():
    chunks = [E.make_chunk("KNOB", b"knob"), E.make_chunk("PSLT", E.pslt_payload([0, 1])),
              E.make_chunk("SCHD", b"\x00" * 20), E.make_chunk("JRNL", b"\x00" * 4)]
    hdr = {"world_seed": 7, "tick": 1036800, "knob_table": "a=1\n", "state_hash": 0xABC, "journal_cursor": 3}
    v2 = E.build_legacy_v2(hdr, chunks)
    env = E.read_envelope(v2)
    assert env.legacy and env.format_version == 2
    assert env.migrations == ["format_v2_to_v3"]
    assert env.header["player_slot_count"] == 2              # derived from PSLT
    assert env.header["state_hash"] == 0xABC and env.header["tick"] == 1036800
    v3 = E.upgrade_legacy(env, {"save_serial": 9})
    env3 = E.read_envelope(v3)
    assert not env3.legacy and env3.header["save_serial"] == 9
    assert [c.payload for c in env3.chunks] == [c.payload for c in chunks]


def test_bridge_legacy_file_with_game_chunks_after_jrnl():
    """docs/SAVES.md section 4 bridge: Chronicle format 2 plus game-layer chunks appended after JRNL."""
    chunks = [E.make_chunk("KNOB", b"knob"), E.make_chunk("PSLT", E.pslt_payload([0, 1])),
              E.make_chunk("JRNL", b"\x00" * 4),
              E.make_chunk("PLYR", sections=[E.slot_section(0, {"notes": []}), E.slot_section(1, {"notes": []})]),
              E.make_chunk("TRVL", sections=[E.slot_section(E.SHARED_SECTION, {"ferries": {}})])]
    env = E.read_envelope(E.build_legacy_v2({"world_seed": 1, "tick": 2, "knob_table": ""}, chunks))
    assert env.legacy and env.tags == ["KNOB", "PSLT", "JRNL", "PLYR", "TRVL"]
    assert E.read_envelope(E.upgrade_legacy(env)).tags == env.tags


@pytest.mark.skipif(not os.environ.get("RLMSAVE_FIXTURE"), reason="set RLMSAVE_FIXTURE=<a real Chronicle .rlmsav>")
def test_real_chronicle_save_validates():
    rep = E.validate_file(os.environ["RLMSAVE_FIXTURE"])
    assert rep.ok, rep.error


# ------------------------------------------------------------------------------------------ slots, keep-last-good
def write_named(d, name, serial, mtime, corrupt=False):
    data = bytearray(E.build_envelope(E.sample_header(2, save_serial=serial), E.sample_chunks(2)))
    if corrupt:
        data[-37] ^= 0xFF                                   # inside the last payload, just before END_
    p = os.path.join(d, name)
    with open(p, "wb") as f:
        f.write(bytes(data))
    os.utime(p, ns=(mtime, mtime))
    return p


def test_keep_last_good_returns_newest_valid_save(tmp_path):
    d = str(tmp_path)
    write_named(d, "auto.0.rlmsav", 1, 1_000)
    good = write_named(d, "auto.1.rlmsav", 2, 2_000)
    bad = write_named(d, "quick.rlmsav", 3, 3_000, corrupt=True)
    (tmp_path / "auto.2.rlmsav.tmp").write_bytes(b"half a save")        # unfinished write: ignored
    res = E.pick_last_good(d)
    assert res.path == good
    assert [r.path for r in res.newer_rejected] == [bad]
    assert res.newer_rejected[0].code == "chunk_crc"


def test_keep_last_good_with_nothing_good(tmp_path):
    d = str(tmp_path)
    write_named(d, "auto.0.rlmsav", 1, 1_000, corrupt=True)
    res = E.pick_last_good(d)
    assert res.chosen is None and len(res.rejected) == 1
    assert E.pick_last_good(str(tmp_path / "missing")).chosen is None


def test_rotating_autosaves_never_overwrite_newest_good(tmp_path):
    d = str(tmp_path / "world")
    paths = [E.write_autosave(d, E.sample_header(2), E.sample_chunks(2)) for _ in range(5)]
    files = sorted(os.listdir(d))
    assert files == ["auto.0.rlmsav", "auto.1.rlmsav", "auto.2.rlmsav"]
    serials = sorted(E.validate_file(os.path.join(d, f)).serial for f in files)
    assert serials == [3, 4, 5]
    assert E.pick_last_good(d).chosen.serial == 5
    assert E.validate_file(paths[-1]).envelope.header["save_kind"] == 1
    # damage the newest autosave: the next autosave replaces the damaged file, not a good one
    newest = E.pick_last_good(d).path
    with open(newest, "r+b") as f:
        f.seek(-37, os.SEEK_END)
        f.write(b"\x00\x00")
    assert E.pick_last_good(d).chosen.serial == 4
    assert E.autosave_target(d) == newest
    E.write_autosave(d, E.sample_header(2), E.sample_chunks(2))
    assert E.pick_last_good(d).chosen.serial == 5            # next_serial skips the damaged one


def test_cli_validate_pick_sample_upgrade(tmp_path, capsys):
    out = str(tmp_path / "s.rlmsav")
    assert E.main(["sample", out, "--slots", "3"]) == 0
    assert E.main(["validate", out]) == 0
    assert "slots 3" in capsys.readouterr().out
    assert E.main(["pick", str(tmp_path)]) == 0
    legacy = tmp_path / "old.rlmsav"
    legacy.write_bytes(E.build_legacy_v2({"world_seed": 1, "tick": 2, "knob_table": ""},
                                         [E.make_chunk("KNOB", b""), E.make_chunk("PSLT", E.pslt_payload([0]))]))
    assert E.main(["upgrade", str(legacy), str(tmp_path / "new.rlmsav")]) == 0
    assert E.validate_file(str(tmp_path / "new.rlmsav")).ok
    (tmp_path / "bad.rlmsav").write_bytes(b"RLMSAVE\x00junk")
    assert E.main(["validate", str(tmp_path / "bad.rlmsav")]) == 1


# ------------------------------------------------------------------------------ one list, three places
def _repo_text(*parts):
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir, os.pardir, os.pardir)
    with open(os.path.join(root, *parts), encoding="utf-8") as f:
        return f.read()


def _cpp_chunks(text):
    body = text.split("kChunks[] = {", 1)[1].split("\n};", 1)[0]
    return [(t, int(v), c == "true") for t, v, c in re.findall(r'^\s*\{"(\w{4})", (\d+),[^}]*?>, (true|false)', body, re.M)]


def _gd_chunks(text):
    body = text.split("const REGISTRY_LIST := [", 1)[1].split("\n]", 1)[0]
    return [(t, int(v), c == "true") for t, c, v in
            re.findall(r'\{"tag": "(\w{4})", "contract": (true|false),.*?"version": (\d+)', body)]


def _refused(cpp, reader):
    """Chronicle records the reader would refuse: unknown, another version or flag, or out of order."""
    known = {t: (v, c) for t, v, c in reader}
    bad = [t for t, v, c in cpp if known.get(t) != (v, c)]
    order = [t for t, _, _ in reader]
    at = [order.index(t) for t, _, _ in cpp if t in known]
    return bad + (["order"] if at != sorted(at) else [])


def test_every_record_chronicle_writes_is_known_to_both_readers():
    cpp = _cpp_chunks(_repo_text("chronicle", "src", "save.cpp"))
    gd = _gd_chunks(_repo_text("game", "core", "save_game.gd"))
    py = [(s.tag, s.version, s.contract) for s in E.REGISTRY_LIST]
    assert len(cpp) >= 18 and ("DIRV", 1, True) in cpp
    assert _refused(cpp, gd) == [] and _refused(cpp, py) == []
    assert gd == py
    # planted faults: a record nobody listed (DIRV, 2026-12-22: no ruler could save), an old version, a wrong order
    assert _refused(cpp, [r for r in gd if r[0] != "DIRV"]) == ["DIRV"]
    assert _refused(cpp, [(t, v - (t == "SITU"), c) for t, v, c in gd]) == ["SITU"]
    assert _refused(cpp, list(reversed(gd))) == ["order"]
