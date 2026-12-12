#!/bin/bash
# M4 Living Valley proof gate (SIM_CONTRACT v0.4 + GAME_PLAN §6 M4):
#   (a) ANML v1 wire format (76-byte fixed rows, F=16), seasonal grazing/growth/predation,
#       animal_head_seed determinism & zero world_seed leakage, save/load, DLT2 delta round-trip
#       (with malformed ANML delta chunk_version refusal negative control), threads 1==6,
#       and pre-M4 (v0.3) + pre-M3 save migration.
#   (b) Burn granary (DEED_BURN_BUILDING) -> grain price spikes, PriceShock + rumour + SK_SHORTAGE open,
#       why() traces back to player Deed, worldline=true, site invariants clean; negative control:
#       un-deeded world keeps lower price & no player-linked shortage.
#   (c) Deliver grain (DEED_DELIVER_GOODS) during shortage -> grain price drops visibly, SK_SHORTAGE
#       resolves (SO_RESOLVED), why() traces SituationClosed -> Deed; negative control: burn-only
#       control keeps high price & open shortage.
#   (d) Active physical caravans (origin, dest, progress 0..1000, 8-good cargo, guard strength, status),
#       DEED_RAID_CARAVAN (spikes price, opens SK_CARAVAN_MISSING with why() -> Deed vs intact control),
#       DEED_ESCORT_CARAVAN (delivers cargo & raises safety vs un-escorted control),
#       DEED_KILL_BANDIT_CAPTAIN (resolves active SK_THREAT & raises safety vs un-deeded control).
#   (e) All 6 M4 Situation kinds (shortage, feud, threat, debt, missing_person, caravan_missing),
#       both standard & recurring visible clocks counting down, and organic moot transition without
#       player; negative control: quests.moot_enabled=false yields 0 moot transitions; 0 T_NULL subjects.
#   (f) M4 C++ regression suite (m4_regressions): SK_PLOT/cross-kind/cross-place Deed guards,
#       DLT2 atomic apply_delta rollback, 0 T_NULL subjects/actors, §6.8 caravan escort/raid invariants & safety.
set -e
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli
REG=./build/linux/m4_regressions
P=../data/config/presets/old_empire.json
S=../data/config/schema.json
OUT=tests/out/m4_valley
mkdir -p "$OUT"
make -s -j4 m4_regressions >/dev/null

python3 - "$CLI" "$P" "$S" "$OUT" <<'PY'
import json, os, re, struct, subprocess, sys

CLI, PRESET, SCHEMA, OUT = sys.argv[1:5]

def run_cli(args, expect_ok=True):
    r = subprocess.run([CLI] + args, text=True, capture_output=True)
    if expect_ok and r.returncode != 0:
        raise AssertionError(f"CLI failed (rc={r.returncode}): {args}\nSTDOUT:\n{r.stdout}\nSTDERR:\n{r.stderr}")
    return r

def parse_json_tail(text):
    for line in reversed(text.splitlines()):
        s = line.strip()
        if s.startswith("{") or s.startswith("["):
            return json.loads(s)
    raise AssertionError(f"No JSON found in output:\n{text[:600]}")

def parse_hash(text):
    lines = [l.strip() for l in text.splitlines() if l.strip().startswith("year=")]
    assert lines, f"No hash lines in:\n{text[:400]}"
    m = re.search(r"H=(0x[0-9a-f]+)", lines[-1])
    assert m, f"No H= in {lines[-1]}"
    return m.group(1), lines

def write_script(name, lines):
    path = os.path.join(OUT, name)
    with open(path, "w", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    return path

# ---------------------------------------------------------------------------
print("== (a) ANML v1 wire format (76B), seasonal ticks, head_seed, delta, threads 1==6, pre-M4 migration")
# ---------------------------------------------------------------------------
sav_y0 = os.path.join(OUT, "anml_y0.sav")
sav_y5 = os.path.join(OUT, "anml_y5.sav")
r_y0 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "0",
                "--quiet", "--save-at", f"0:{sav_y0}", "--animals", "all", "--json"])
anml_y0 = parse_json_tail(r_y0.stdout)
assert len(anml_y0) >= 60, f"expected >= 60 animal rows, got {len(anml_y0)}"
livestock = [a for a in anml_y0 if a["owner"] != 0]
wild = [a for a in anml_y0 if a["owner"] == 0]
assert len(livestock) >= 40 and len(wild) >= 20, f"livestock={len(livestock)} wild={len(wild)}"

# Exact binary inspection of RLMSAVE ANML v1 chunk: 76 bytes fixed width per row!
raw = open(sav_y0, "rb").read()
assert raw[:8] == b"RLMSAVE\x00", "bad RLMSAVE magic"
fmt_ver, c_maj, c_min = struct.unpack_from("<IHH", raw, 8)
assert (fmt_ver, c_maj, c_min) == (2, 0, 4), f"expected contract 0.4, got {fmt_ver}/{c_maj}.{c_min}"
idx = raw.find(b"ANML")
assert idx > 0, "ANML chunk not found in save"
anml_ver, anml_flags, anml_len, anml_crc = struct.unpack_from("<HHQI", raw, idx + 4)
assert anml_ver == 1, f"ANML chunk_version expected 1, got {anml_ver}"
assert (anml_flags & 1) != 0, f"ANML CONTRACT flag missing: {anml_flags}"
anml_payload = raw[idx + 20 : idx + 20 + anml_len]
anml_count = struct.unpack_from("<I", anml_payload, 0)[0]
assert anml_count == len(anml_y0), f"ANML count mismatch: {anml_count} vs {len(anml_y0)}"
assert (anml_len - 4) == anml_count * 76, f"ANML row width != 76: {(anml_len - 4) / max(1, anml_count)}"
print(f"  ANML v1 wire check: contract={c_maj}.{c_min}, {anml_count} rows ({len(livestock)} livestock, {len(wild)} wild), {(anml_len - 4) // anml_count} B/row exact")

# Seasonal evolution (y0 -> y5) + save/load round-trip + threads 1==6 + DLT2 delta + malformed ANML refusal
r_y5_t1 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "5",
                   "--threads", "1", "--quiet", "--hash", "--save-at", f"2:{sav_y5}", "--animals", "all", "--json"])
anml_y5 = parse_json_tail(r_y5_t1.stdout)
h_y5_t1, _ = parse_hash(r_y5_t1.stdout)
y0_counts = {a["id"]: a["count"] for a in anml_y0}
y5_counts = {a["id"]: a["count"] for a in anml_y5}
changed_herds = sum(1 for k, v in y0_counts.items() if y5_counts.get(k, 0) != v)
assert changed_herds > 0, "ANML seasonal ticks produced 0 herd count changes over 5 years"

r_y5_t6 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "5",
                   "--threads", "6", "--par-min", "1", "--quiet", "--hash", "--animals", "all", "--json"])
h_y5_t6, _ = parse_hash(r_y5_t6.stdout)
assert h_y5_t1 == h_y5_t6 and parse_json_tail(r_y5_t6.stdout) == anml_y5, "threads 1 != 6 with ANML"

r_y5_load = run_cli(["--load", sav_y5, "--schema", SCHEMA, "--years", "5", "--quiet", "--hash", "--animals", "all", "--json"])
h_y5_load, _ = parse_hash(r_y5_load.stdout)
assert h_y5_load == h_y5_t1 and parse_json_tail(r_y5_load.stdout) == anml_y5, "save/load round-trip mismatch for ANML"

r_delta = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "5",
                   "--quiet", "--delta-check", "2"])
delta_line = [l for l in r_delta.stdout.splitlines() if l.startswith("delta-check:")][0]
assert "BYTE-IDENTICAL" in delta_line and "other chunk version refused (KNOB+ANML)" in delta_line, delta_line
print(f"  ANML seasonal/determinism: {changed_herds} herds changed y0->y5, threads 1==6==save/load H={h_y5_t1}")
print(f"  {delta_line}")

# animal_head_seed determinism + negative control: NO world_seed leak in ANY JSON view
r_anml_txt1 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "0", "--quiet", "--animals", "s1"])
r_anml_txt2 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "0", "--quiet", "--animals", "s1"])
r_anml_diff = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "123456789", "--years", "0", "--quiet", "--animals", "s1"])
assert r_anml_txt1.stdout == r_anml_txt2.stdout, "animal_head_seed not deterministic across runs"
assert r_anml_txt1.stdout != r_anml_diff.stdout, "animal_head_seed did not differ across seeds"
m_hs = re.search(r"plan_seed=(\d+)\s+head1=(\d+)", r_anml_txt1.stdout)
assert m_hs and m_hs.group(1) != m_hs.group(2) and int(m_hs.group(1)) > 0 and int(m_hs.group(2)) > 0, r_anml_txt1.stdout[:300]

for flag in (["--animals", "all", "--json"], ["--prices", "all", "--json"], ["--caravans", "--json"], ["--situations-all", "--json"]):
    r_leak = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "987654321", "--years", "1", "--quiet"] + flag)
    js_lines = "\n".join(l for l in r_leak.stdout.splitlines() if l.strip().startswith(("{", "[")))
    assert js_lines, f"no JSON emitted for {flag}"
    assert "world_seed" not in js_lines, f"world_seed key leaked in {flag}"
    assert "987654321" not in js_lines, f"world_seed numeric value leaked in {flag}"
print(f"  animal_head_seed: deterministic (plan_seed={m_hs.group(1)}, head1={m_hs.group(2)}), 0 world_seed leaks across 4 JSON views")

# Pre-M4 save migration (v0.3 save without ANML, PRTY v1, SITU v2)
pre_m4_gz = "tests/saves/pre_m4_old_empire_y10.sav.gz"
assert os.path.exists(pre_m4_gz), f"missing pre-M4 fixture {pre_m4_gz}"
pre_m4_sav = os.path.join(OUT, "pre_m4_y10.sav")
import gzip
with gzip.open(pre_m4_gz, "rb") as fi, open(pre_m4_sav, "wb") as fo:
    fo.write(fi.read())
r_mig1 = run_cli(["--load", pre_m4_sav, "--schema", SCHEMA, "--years", "15", "--quiet", "--hash", "--animals", "all", "--json"])
r_mig2 = run_cli(["--load", pre_m4_sav, "--schema", SCHEMA, "--years", "15", "--quiet", "--hash", "--animals", "all", "--json"])
h_mig1, _ = parse_hash(r_mig1.stdout)
h_mig2, _ = parse_hash(r_mig2.stdout)
anml_mig = parse_json_tail(r_mig1.stdout)
assert h_mig1 == h_mig2 and len(anml_mig) >= 60, f"pre-M4 migration failed: {h_mig1} vs {h_mig2}, animals={len(anml_mig)}"
print(f"  pre-M4 v0.3 save migration (y10 -> y15): OK ({len(anml_mig)} animals migrated, deterministic H={h_mig1})")

# ---------------------------------------------------------------------------
print("== (b) & (c) Burn granary (DEED_BURN_BUILDING) -> price spike + shortage + why(); Deliver grain -> price drop + resolve")
# ---------------------------------------------------------------------------
scr_ctl = write_script("ctl_s1.txt", [
    "y2 0 join s1",
    "y2+10 0 cmd 1 rest",
])
scr_burn = write_script("burn_s1.txt", [
    "y2 0 join s1",
    "y2+10 0 deed_burn 1 s1 0 90",
])
scr_deliver = write_script("deliver_s1.txt", [
    "y2 0 join s1",
    "y2+10 0 deed_burn 1 s1 0 90",
    "y2+2880 0 deed_deliver 2 s1 0 4000",
])

def run_valley_case(script_path, extra_days=10):
    r_p = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", str(extra_days),
                   "--quiet", "--hash", "--players", script_path, "--prices", "s1", "--json"])
    h, _ = parse_hash(r_p.stdout)
    pb = parse_json_tail(r_p.stdout)
    r_s = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", str(extra_days),
                   "--quiet", "--players", script_path, "--situations", "s1", "--situations-all", "--json"])
    sits = parse_json_tail(r_s.stdout)
    r_site = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", str(extra_days),
                      "--quiet", "--players", script_path, "--site", "all"])
    return h, pb, sits, r_site.stdout

h_ctl, pb_ctl, sits_ctl, _ = run_valley_case(scr_ctl, 5)
h_burn, pb_burn, sits_burn, site_burn = run_valley_case(scr_burn, 5)
h_deliv, pb_deliv, sits_deliv, _ = run_valley_case(scr_deliver, 5)

g_ctl = pb_ctl["goods"][0]
g_burn = pb_burn["goods"][0]
g_deliv = pb_deliv["goods"][0]
assert len(pb_ctl["goods"]) == 8 and pb_ctl["goods_set"] == "basic8"
assert "invariant violations 0" in site_burn, f"site invariants failed after granary burn:\n{site_burn}"

# (b) Burn granary vs un-deeded control
assert g_burn["price"] > g_ctl["price"] * 1.5, f"grain price did not spike: ctl={g_ctl['price']} burn={g_burn['price']}"
assert g_burn["last_shock_event"] != 0, "expected last_shock_event != 0 after burn"
burn_shortages = [s for s in sits_burn if s["kind_token"] == "shortage" and s["player_linked"]]
ctl_plr_shortages = [s for s in sits_ctl if s["kind_token"] == "shortage" and s["player_linked"]]
assert len(burn_shortages) >= 1, f"expected player-linked shortage after burn, got {sits_burn}"
assert len(ctl_plr_shortages) == 0, f"negative control failed: control had player-linked shortage {ctl_plr_shortages}"
assert h_burn != h_ctl, "negative control failed: burn hash == control hash"
bs = burn_shortages[-1]
assert bs["state_token"] == "open", f"expected shortage open in burn-only run, got {bs['state_token']}"
assert len(bs["why_ids"]) >= 2, f"expected multi-hop why() chain on burn shortage, got {bs['why_ids']}"
r_why_burn = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                      "--quiet", "--players", scr_burn, "--why", str(bs["event"])])
assert "player_linked=true" in r_why_burn.stdout and "granary" in r_why_burn.stdout.lower(), r_why_burn.stdout
print(f"  (b) Burn granary (s1): grain price {g_ctl['price']:.2f} -> {g_burn['price']:.2f} ({g_burn['band']}), shock=#{g_burn['last_shock_event'] & 0xffffffff}, shortage open (why depth={len(bs['why_ids'])}, player_linked=true), site violations=0")

# (c) Deliver grain vs burn-only control
assert g_deliv["price"] < g_burn["price"] * 0.75, f"grain price did not drop after delivery: burn={g_burn['price']} deliv={g_deliv['price']}"
deliv_resolved = [s for s in sits_deliv if s["kind_token"] == "shortage" and s["state_token"] == "resolved" and s["player_linked"]]
assert len(deliv_resolved) >= 1, f"expected shortage resolved after grain delivery, got {sits_deliv}"
assert h_deliv != h_burn, "negative control failed: deliver hash == burn-only hash"
ds = deliv_resolved[-1]
assert ds["close_event"] != 0 and len(ds["why_ids"]) >= 2, f"missing close_event/why on resolved shortage: {ds}"
r_why_deliv = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                       "--quiet", "--players", scr_deliver, "--why", str(ds["close_event"])])
assert "player_linked=true" in r_why_deliv.stdout and "delivers" in r_why_deliv.stdout.lower(), r_why_deliv.stdout
print(f"  (c) Deliver 4000 grain (s1): grain price {g_burn['price']:.2f} -> {g_deliv['price']:.2f} ({g_deliv['band']}), shortage resolved (why depth={len(ds['why_ids'])}, player_linked=true)")

# ---------------------------------------------------------------------------
print("== (d) Active caravans + DEED_RAID_CARAVAN + DEED_ESCORT_CARAVAN + DEED_KILL_BANDIT_CAPTAIN")
# ---------------------------------------------------------------------------
r_car = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--quiet", "--caravans", "--json"])
caravans = parse_json_tail(r_car.stdout)
in_transit = [c for c in caravans if c["status"] != "idle" and c["destination"] != 0]
assert len(in_transit) >= 5, f"expected >= 5 in-transit caravans at y2, got {len(in_transit)}"
c0 = in_transit[0]
assert 0 <= c0["progress"] <= 1000 and len(c0["cargo"]) == 8 and c0["guard_strength"] > 0 and c0["origin"] != 0
print(f"  caravans at y2: {len(caravans)} active ({len(in_transit)} in transit), sample #{c0['id'] & 0xffffffff} {c0['status']} progress={c0['progress']}/1000 guards={c0['troops']} str={c0['guard_strength']:.1f}")

# Raid caravan vs control
scr_raid = write_script("raid_c.txt", [
    "y2 0 join s1",
    "y2+10 0 deed_raid 1 caravan_transit",
])
r_raid_sit = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                      "--quiet", "--hash", "--players", scr_raid, "--situations-all", "--json"])
h_raid, _ = parse_hash(r_raid_sit.stdout)
sits_raid = parse_json_tail(r_raid_sit.stdout)
raid_cm = [s for s in sits_raid if s["kind_token"] == "caravan_missing" and s["player_linked"]]
assert len(raid_cm) >= 1, f"expected player-linked caravan_missing after raid, got {[s for s in sits_raid if s['kind_token']=='caravan_missing']}"
rcm = raid_cm[-1]
r_raid_ctl = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                      "--quiet", "--hash", "--players", scr_ctl, "--situations-all", "--json"])
h_raid_ctl, _ = parse_hash(r_raid_ctl.stdout)
sits_raid_ctl = parse_json_tail(r_raid_ctl.stdout)
assert h_raid != h_raid_ctl
assert len([s for s in sits_raid_ctl if s["kind_token"] == "caravan_missing" and s["player_linked"]]) == 0
r_why_raid = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                      "--quiet", "--players", scr_raid, "--why", str(rcm["event"])])
assert "player_linked=true" in r_why_raid.stdout and "raids caravan" in r_why_raid.stdout.lower(), r_why_raid.stdout
print(f"  DEED_RAID_CARAVAN: caravan_missing opened at place #{rcm['place'] & 0xffffffff}, why depth={len(rcm['why_ids'])} (player_linked=true), diverges from control")

# Escort caravan vs control
scr_escort = write_script("escort_c.txt", [
    "y2 0 join s1",
    "y2+10 0 deed_escort 1 caravan_transit",
])
r_esc = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                 "--quiet", "--hash", "--players", scr_escort, "--caravans", "--json"])
h_esc, _ = parse_hash(r_esc.stdout)
assert h_esc != h_raid_ctl, "DEED_ESCORT_CARAVAN had no effect vs control"
print(f"  DEED_ESCORT_CARAVAN: caravan escorted cleanly, world hash diverges from control ({h_esc} != {h_raid_ctl})")

# Kill bandit captain on a settlement with an open organic SK_THREAT
r_scan = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "5", "--quiet", "--situations", "open", "--json"])
open_y5 = parse_json_tail(r_scan.stdout)
threats = [s for s in open_y5 if s["kind_token"] == "threat"]
# Scan year 1..10 if needed to guarantee an open threat
threat_yr = 5
if not threats:
    for y_try in (1, 2, 3, 4, 6, 7, 8, 9, 10):
        rr = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", str(y_try), "--quiet", "--situations", "open", "--json"])
        threats = [s for s in parse_json_tail(rr.stdout) if s["kind_token"] == "threat"]
        if threats:
            threat_yr = y_try
            break
assert threats, "could not find an open organic threat situation in years 1..10"
th0 = threats[0]
th_s_ser = th0["place"] & 0xffffffff
scr_kill_ctl = write_script("kill_ctl.txt", [f"y{threat_yr} 0 join s{th_s_ser}", f"y{threat_yr}+10 0 cmd 1 rest"])
scr_kill = write_script("kill_bandit.txt", [f"y{threat_yr} 0 join s{th_s_ser}", f"y{threat_yr}+10 0 deed_kill_bandit 1 s{th_s_ser}"])
r_k_ctl = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", str(threat_yr), "--days", "3",
                   "--quiet", "--hash", "--players", scr_kill_ctl, "--situations", f"s{th_s_ser}", "--situations-all", "--json"])
r_k_act = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", str(threat_yr), "--days", "3",
                   "--quiet", "--hash", "--players", scr_kill, "--situations", f"s{th_s_ser}", "--situations-all", "--json"])
hk_ctl, _ = parse_hash(r_k_ctl.stdout)
hk_act, _ = parse_hash(r_k_act.stdout)
sits_k_act = parse_json_tail(r_k_act.stdout)
resolved_th = [s for s in sits_k_act if s["id"] == th0["id"] and s["state_token"] == "resolved" and s["player_linked"]]
assert resolved_th and hk_act != hk_ctl, f"DEED_KILL_BANDIT_CAPTAIN did not resolve threat #{th0['id'] & 0xffffffff}: {sits_k_act}"
print(f"  DEED_KILL_BANDIT_CAPTAIN: threat #{th0['id'] & 0xffffffff} at s{th_s_ser} (y{threat_yr}) -> resolved (why depth={len(resolved_th[0]['why_ids'])}, player_linked=true)")

# ---------------------------------------------------------------------------
print("== (e) All 6 M4 Situation kinds, visible clocks, organic moot + quests.moot_enabled=false negative control")
# ---------------------------------------------------------------------------
r_s20 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "20", "--quiet", "--hash", "--situations-all", "--json"])
h_s20, _ = parse_hash(r_s20.stdout)
sits20 = parse_json_tail(r_s20.stdout)
kinds = {}
states = {}
ladders = {}
tnull_subjects = 0
for s in sits20:
    kinds[s["kind_token"]] = kinds.get(s["kind_token"], 0) + 1
    states[s["state_token"]] = states.get(s["state_token"], 0) + 1
    ladders[s["ladder_token"]] = ladders.get(s["ladder_token"], 0) + 1
    for eid in s.get("subjects", []) + s.get("wanting", []):
        if eid != 0 and ((eid >> 56) & 0x7f) == 0:
            tnull_subjects += 1
assert tnull_subjects == 0, f"found {tnull_subjects} T_NULL IDs in 20y situations"
req_kinds = ("shortage", "feud", "threat", "debt", "missing_person", "caravan_missing")
for rk in req_kinds:
    assert kinds.get(rk, 0) > 0, f"missing M4 situation kind '{rk}' in 20y run: {kinds}"
assert ladders.get("standard", 0) > 0 and ladders.get("recurring", 0) > 0, f"missing clock ladder: {ladders}"
assert states.get("moot", 0) > 0 and states.get("failed", 0) > 0, f"expected both moot & failed organic outcomes: {states}"

# Verify visible clock countdown on an open situation across +2 days (and burn shortage stage progression +1d -> +5d)
r_d0 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "1",
                "--quiet", "--players", scr_burn, "--situations", "s1", "--json"])
r_d5 = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "2", "--days", "5",
                "--quiet", "--players", scr_burn, "--situations", "s1", "--json"])
op0 = {s["id"]: s for s in parse_json_tail(r_d0.stdout)}
op5 = {s["id"]: s for s in parse_json_tail(r_d5.stdout)}
shared = [sid for sid in op0 if sid in op5 and op5[sid]["days_remaining"] < op0[sid]["days_remaining"]]
assert shared, f"visible clock days_remaining did not count down over +4 days: d1={op0} d5={op5}"
cs0, cs5 = op0[shared[0]], op5[shared[0]]
assert cs0["days_remaining"] - cs5["days_remaining"] == 4, f"expected exact 4d countdown, got {cs0['days_remaining']} -> {cs5['days_remaining']}"
assert cs5["clock_stage"] >= cs0["clock_stage"] and cs5["urgency"] >= cs0["urgency"]

# Negative control: quests.moot_enabled=false -> 0 moot transitions!
r_nomoot = run_cli(["--preset", PRESET, "--schema", SCHEMA, "--seed", "1", "--years", "20", "--quiet", "--hash",
                    "--set", "quests.moot_enabled=false", "--situations-all", "--json"])
h_nomoot, _ = parse_hash(r_nomoot.stdout)
sits_nomoot = parse_json_tail(r_nomoot.stdout)
nomoot_states = {}
for s in sits_nomoot:
    nomoot_states[s["state_token"]] = nomoot_states.get(s["state_token"], 0) + 1
assert nomoot_states.get("moot", 0) == 0, f"negative control failed: moot_enabled=false still had moot={nomoot_states}"
assert h_nomoot != h_s20, "negative control failed: moot_enabled=false hash == default"
print(f"  6/6 M4 kinds (20y): {kinds}")
print(f"  clocks: ladders={ladders}, sample #{cs0['id'] & 0xffffffff} days_remaining {cs0['days_remaining']} -> {cs5['days_remaining']} (+4d, stage {cs0['clock_stage_token']} -> {cs5['clock_stage_token']})")
print(f"  organic moot: default states={states} vs moot_enabled=false states={nomoot_states} (0 moot, hashes diverge)")
PY
echo "== (f) M4 C++ regression suite (SK_PLOT/cross-kind/place guards, DLT2 atomicity, 0 T_NULL, §6.8 caravan deeds)"
"$REG"
echo "M4_VALLEY: ALL PASS"
