// M4 verifier fix-pass regression gate (failing-before / passing-after negative controls):
//   [1] OP_DEED & close_m4_situation reject SK_PLOT, wrong-kind, and cross-place T_SITUATION IDs.
//   [2] DLT2 apply_delta is atomic (no silent partial apply on late chunk_version, mid-body, or target-hash refusal).
//   [3] No T_NULL raw Good indices leak into Situation.subjects[] or EK_SITUATION_OPENED.actors[].
//   [4] DEED_ESCORT_CARAVAN & DEED_RAID_CARAVAN enforce SIM_CONTRACT §6.8 idle/return invariants,
//       reject PO_IDLE caravans (no infinite wealth/fame/raid exploit), and escort raises settlement safety.
//   [5] Every event the simulation emits has a sentence in theme::describe (why() never shows "kind 24").
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
#include "animals.h"
#include "chronicle.h"
#include "knobs.h"
#include "m4_views.h"
#include "situations.h"
#include "theme.h"

using namespace chr;

namespace {
const std::string kPreset = "../data/config/presets/old_empire.json";
const std::string kSchema = "../data/config/schema.json";

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    if (!cond) {
        std::printf("FAIL [%s]%s%s\n", tag, detail.empty() ? "" : ": ", detail.c_str());
        ++g_fails;
    } else {
        std::printf("PASS [%s]%s%s\n", tag, detail.empty() ? "" : ": ", detail.c_str());
    }
}

bool make_world(Chronicle& ch, u64 seed, const std::vector<std::pair<std::string, std::string>>& sets = {}) {
    Knobs k;
    std::string err;
    if (!k.load(kSchema, kPreset, sets, err)) {
        std::fprintf(stderr, "knobs load failed: %s\n", err.c_str());
        return false;
    }
    return ch.create(k, seed);
}

// Check SIM_CONTRACT §6.8 invariants on every live caravan.
bool check_caravan_invariants(const World& w, std::string& why) {
    for (EntityId pid : w.live_caravans) {
        const Party& p = w.party(pid);
        if (!(p.flags & PTF_ALIVE) || p.kind != PK_CARAVAN) continue;
        const Settlement& home = w.settlement(p.home);
        if (p.order == PO_IDLE) {
            if (p.x != home.x || p.z != home.z) {
                why = "idle caravan #" + std::to_string(id_serial(p.id)) + " pos=(" + std::to_string(p.x) + "," +
                      std::to_string(p.z) + ") != home.pos=(" + std::to_string(home.x) + "," + std::to_string(home.z) + ")";
                return false;
            }
            if (p.goal != 0) {
                why = "idle caravan #" + std::to_string(id_serial(p.id)) + " has non-zero goal";
                return false;
            }
            for (int g = 0; g < NUM_GOODS; ++g) {
                if (p.cargo[g] != 0) {
                    why = "idle caravan #" + std::to_string(id_serial(p.id)) + " has non-zero cargo";
                    return false;
                }
            }
        } else if (p.order == PO_TRADE || p.order == PO_RETURN) {
            if (!p.goal || id_type(p.goal) != T_SETTLEMENT || id_index(p.goal) >= w.settlements.size()) {
                why = "in-transit caravan #" + std::to_string(id_serial(p.id)) + " has invalid goal";
                return false;
            }
            if (p.order == PO_RETURN && p.goal != p.home) {
                why = "PO_RETURN caravan #" + std::to_string(id_serial(p.id)) + " goal != home";
                return false;
            }
        }
    }
    return true;
}

// ---- [1] OP_DEED & close_m4_situation: SK_PLOT + cross-kind + cross-place guards ----
void test_bug1_situation_guards() {
    // 1a: SK_PLOT protection (old_empire seed 3 with politics.plot_rate=rampant)
    Chronicle ch(nullptr, 64);
    if (!make_world(ch, 3, {{"politics.plot_rate", "rampant"}})) { check(false, "bug1_plot_setup"); return; }
    EntityId plot_id = 0, plot_faction = 0, plot_lead = 0;
    for (i64 day = 1; day <= 100 * 360 && !plot_id; ++day) {
        ch.run_until(day * TICKS_PER_DAY, nullptr);
        const World& w = ch.world();
        for (const auto& s : w.situations) {
            if (s.kind == SK_PLOT && s.state == SS_OPEN && s.subjects[0] && s.wanting[0]) {
                if (w.faction(s.subjects[0]).plot == s.id && w.person(s.wanting[0]).plot == s.id) {
                    plot_id = s.id;
                    plot_faction = s.subjects[0];
                    plot_lead = s.wanting[0];
                    break;
                }
            }
        }
    }
    if (!plot_id) { check(false, "bug1_plot_found", "no open SK_PLOT found"); return; }

    // Find a threat-free settlement to submit deeds at.
    EntityId safe_s = ch.world().settlements[0].id;
    for (const auto& s : ch.world().settlements) {
        if (!has_open_situation(ch.world(), s.id, SK_THREAT) &&
            !has_open_situation(ch.world(), s.id, SK_FEUD) &&
            !has_open_situation(ch.world(), s.id, SK_DEBT) &&
            !has_open_situation(ch.world(), s.id, SK_MISSING)) {
            safe_s = s.id;
            break;
        }
    }
    Tick t0 = ch.world().tick;
    ch.player_join(0, safe_s, 0, t0 + 1);
    ch.run_until(t0 + 2, nullptr);
    EntityId plr = ch.world().slot_row(0)->person;
    const std::pair<u16, TagId> deeds[4] = {
        {DK_KILL, DS_KILL_BANDIT_CAPTAIN},
        {DK_MEDIATE, DS_MEDIATE_FEUD},
        {DK_GIFT, DS_SETTLE_DEBT},
        {DK_RESCUE, DS_RESCUE_MISSING},
    };
    u32 seq = 1;
    for (const auto& kd : deeds) {
        Deed d;
        d.slot = 0; d.bubble_seq = seq++; d.agent = plr; d.place = safe_s;
        d.kind = kd.first; d.subkind = kd.second; d.magnitude = FX_ONE;
        d.targets[0] = plot_id; d.witness_count = 1; d.witnesses[0] = plr;
        ch.submit_deed(d, t0 + 10);
    }
    ch.run_until(t0 + 20, nullptr);
    const World& w = ch.world();
    bool plot_intact = w.situation(plot_id).state == SS_OPEN &&
                       w.faction(plot_faction).plot == plot_id &&
                       w.person(plot_lead).plot == plot_id;
    check(plot_intact, "bug1_plot_deed_guard",
          "plot state=" + std::string(situation_state_token(w.situation(plot_id).state)) +
          " f.plot=" + std::to_string(id_serial(w.faction(plot_faction).plot)) +
          " lead.plot=" + std::to_string(id_serial(w.person(plot_lead).plot)));

    // Direct close_m4_situation() guard on SK_PLOT
    EventId direct_ev = close_m4_situation(ch.world_mut(), plot_id, SS_RESOLVED, SO_RESOLVED, plr, 0, true);
    bool direct_refused = (direct_ev == 0) && (ch.world().situation(plot_id).state == SS_OPEN);
    check(direct_refused, "bug1_close_m4_rejects_plot");

    // 1b: Cross-kind & cross-place closure guard (SK_SHORTAGE at s1 targeted from s2 & s1)
    Chronicle c2(nullptr, 64);
    if (!make_world(c2, 1)) { check(false, "bug1_cross_setup"); return; }
    Tick y2 = 2 * TICKS_PER_YEAR;
    c2.run_until(y2, nullptr);
    EntityId s1 = make_id(T_SETTLEMENT, 1);
    EntityId s2 = make_id(T_SETTLEMENT, 2);
    c2.player_join(0, s1, 0, y2 + 1);
    c2.run_until(y2 + 2, nullptr);
    EntityId p2 = c2.world().slot_row(0)->person;
    {
        Deed burn;
        burn.slot = 0; burn.bubble_seq = 1; burn.agent = p2; burn.place = s1;
        burn.kind = DK_ARSON; burn.subkind = DS_BURN_BUILDING; burn.magnitude = FX_ONE;
        burn.targets[0] = s1; burn.payload[0] = GOOD_FARE; burn.payload[1] = 90;
        burn.witness_count = 1; burn.witnesses[0] = p2;
        c2.submit_deed(burn, y2 + 10);
    }
    c2.run_until(y2 + 20, nullptr);
    EntityId sh_id = find_open_situation(c2.world(), s1, SK_SHORTAGE);
    if (!sh_id) { check(false, "bug1_shortage_opened"); return; }

    u32 seq2 = 2;
    for (EntityId tgt_place : {s2, s1}) {
        for (const auto& kd : deeds) {
            Deed d;
            d.slot = 0; d.bubble_seq = seq2++; d.agent = p2; d.place = tgt_place;
            d.kind = kd.first; d.subkind = kd.second; d.magnitude = FX_ONE;
            d.targets[0] = sh_id; d.witness_count = 1; d.witnesses[0] = p2;
            c2.submit_deed(d, y2 + 30);
        }
    }
    c2.run_until(y2 + 40, nullptr);
    check(c2.world().situation(sh_id).state == SS_OPEN, "bug1_cross_kind_place_guard",
          "shortage state=" + std::string(situation_state_token(c2.world().situation(sh_id).state)));

    // 1c: Same-kind cross-place closure guard (open SK_THREAT at sA targeted by DEED_KILL_BANDIT_CAPTAIN at sB)
    Chronicle c3(nullptr, 64);
    if (!make_world(c3, 1)) { check(false, "bug1_threat_setup"); return; }
    EntityId th_id = 0, th_place = 0;
    for (i64 yr = 1; yr <= 10 && !th_id; ++yr) {
        c3.run_until(yr * TICKS_PER_YEAR, nullptr);
        for (EntityId osid : c3.world().open_situations) {
            const Situation& s = c3.world().situation(osid);
            if (s.kind == SK_THREAT && s.state == SS_OPEN) { th_id = s.id; th_place = s.place; break; }
        }
    }
    if (!th_id) { check(false, "bug1_threat_found"); return; }
    EntityId other_s = 0;
    for (const auto& s : c3.world().settlements) {
        if (s.id != th_place && !has_open_situation(c3.world(), s.id, SK_THREAT)) { other_s = s.id; break; }
    }
    Tick t3 = c3.world().tick;
    c3.player_join(0, other_s, 0, t3 + 1);
    c3.run_until(t3 + 2, nullptr);
    EntityId p3 = c3.world().slot_row(0)->person;
    {
        Deed d;
        d.slot = 0; d.bubble_seq = 1; d.agent = p3; d.place = other_s;
        d.kind = DK_KILL; d.subkind = DS_KILL_BANDIT_CAPTAIN; d.magnitude = FX_ONE;
        d.targets[0] = th_id; d.witness_count = 1; d.witnesses[0] = p3;
        c3.submit_deed(d, t3 + 10);
    }
    c3.run_until(t3 + 20, nullptr);
    check(c3.world().situation(th_id).state == SS_OPEN, "bug1_same_kind_cross_place_guard",
          "threat at #" + std::to_string(id_serial(th_place)) + " state=" +
          std::string(situation_state_token(c3.world().situation(th_id).state)));
}

// ---- [2] DLT2 apply_delta atomicity (no partial apply on late error) ----
void test_bug2_delta_atomicity() {
    Chronicle y2(nullptr, 64), y5(nullptr, 64);
    if (!make_world(y2, 1) || !make_world(y5, 1)) { check(false, "bug2_setup"); return; }
    y2.run_until(2 * TICKS_PER_YEAR, nullptr);
    y5.run_until(5 * TICKS_PER_YEAR, nullptr);
    std::vector<u8> d = y5.encode_delta(y2);
    const u64 h_before = y2.state_hash(nullptr);
    const size_t ev_before = y2.world().events.size();
    const std::vector<u8> snap_before = y2.save_bytes();

    // 2a: Bump ANML (table #14/17) chunk_version 1 -> 2 in the non-empty delta.
    std::vector<u8> dv = d;
    size_t pos = 4 + 8 + 8 + 8 + 8;
    bool found_anml = false;
    while (pos + 14 <= dv.size()) {
        u32 blen = (u32)dv[pos + 10] | ((u32)dv[pos + 11] << 8) | ((u32)dv[pos + 12] << 16) | ((u32)dv[pos + 13] << 24);
        if (std::memcmp(dv.data() + pos, "ANML", 4) == 0) {
            ++dv[pos + 4];
            found_anml = true;
            break;
        }
        pos += 14 + (size_t)blen;
    }
    check(found_anml, "bug2_found_anml_table");
    std::string err;
    bool applied_bad_ver = y2.apply_delta(dv, err);
    bool intact_ver = !applied_bad_ver && err.find("ANML") != std::string::npos &&
                      err.find("chunk version") != std::string::npos &&
                      y2.state_hash(nullptr) == h_before &&
                      y2.world().events.size() == ev_before &&
                      y2.save_bytes() == snap_before;
    check(intact_ver, "bug2_anml_version_no_partial_apply",
          "applied=" + std::to_string((int)applied_bad_ver) + " err=" + err +
          " ev=" + std::to_string(ev_before) + "->" + std::to_string(y2.world().events.size()));

    // 2b: Corrupt target hash in non-empty delta (post-apply hash mismatch must also leave World untouched).
    Chronicle y2b(nullptr, 64);
    std::string lerr;
    if (!y2b.load_bytes(snap_before, kSchema, lerr)) { check(false, "bug2_reload_b", lerr); return; }
    std::vector<u8> dh = d;
    dh[4 + 8 + 8 + 8] ^= 0xFF; // flip byte in target_hash
    err.clear();
    bool applied_bad_hash = y2b.apply_delta(dh, err);
    bool intact_hash = !applied_bad_hash && y2b.state_hash(nullptr) == h_before &&
                       y2b.world().events.size() == ev_before &&
                       y2b.save_bytes() == snap_before;
    check(intact_hash, "bug2_target_hash_no_partial_apply", "err=" + err);

    // 2c: Corrupt a row inside a late table (ANML) body -> mid-apply error must leave World untouched.
    Chronicle y2c(nullptr, 64);
    if (!y2c.load_bytes(snap_before, kSchema, lerr)) { check(false, "bug2_reload_c", lerr); return; }
    std::vector<u8> db = d;
    pos = 4 + 8 + 8 + 8 + 8;
    while (pos + 14 <= db.size()) {
        u32 blen = (u32)db[pos + 10] | ((u32)db[pos + 11] << 8) | ((u32)db[pos + 12] << 16) | ((u32)db[pos + 13] << 24);
        if (std::memcmp(db.data() + pos, "ANML", 4) == 0 && blen > 10) {
            db[pos + 14 + 8] = 99; // invalid row mode byte
            break;
        }
        pos += 14 + (size_t)blen;
    }
    err.clear();
    bool applied_bad_row = y2c.apply_delta(db, err);
    bool intact_row = !applied_bad_row && y2c.state_hash(nullptr) == h_before &&
                      y2c.world().events.size() == ev_before &&
                      y2c.save_bytes() == snap_before;
    check(intact_row, "bug2_mid_apply_row_error_no_partial_apply", "err=" + err);

    // Positive control: uncorrupted delta still applies and matches y5 byte-for-byte.
    Chronicle y2ok(nullptr, 64);
    if (!y2ok.load_bytes(snap_before, kSchema, lerr)) { check(false, "bug2_reload_ok", lerr); return; }
    err.clear();
    bool applied_ok = y2ok.apply_delta(d, err);
    check(applied_ok && y2ok.save_bytes() == y5.save_bytes(), "bug2_valid_delta_matches_target");
}

// ---- [3] No T_NULL raw Good indices in Situation.subjects[] or EK_SITUATION_OPENED.actors[] ----
void test_bug3_no_tnull_subjects() {
    // 3a: 20y organic old_empire seed 1
    Chronicle ch(nullptr, 64);
    if (!make_world(ch, 1)) { check(false, "bug3_setup"); return; }
    ch.run_until(20 * TICKS_PER_YEAR, nullptr);
    const World& w = ch.world();
    size_t bad_sit = 0, bad_ev = 0;
    for (const auto& s : w.situations) {
        for (int k = 0; k < 3; ++k) {
            if (s.wanting[k] && id_type(s.wanting[k]) == T_NULL) ++bad_sit;
            if (s.subjects[k] && id_type(s.subjects[k]) == T_NULL) ++bad_sit;
        }
    }
    for (const auto& e : w.events) {
        if (e.kind != EK_SITUATION_OPENED) continue;
        for (int k = 0; k < 4; ++k) {
            if (e.actors[k].id && id_type(e.actors[k].id) == T_NULL) ++bad_ev;
        }
    }
    check(bad_sit == 0 && bad_ev == 0, "bug3_organic_20y_no_tnull",
          "bad_sit=" + std::to_string(bad_sit) + " bad_ev=" + std::to_string(bad_ev) +
          " total_sits=" + std::to_string(w.situations.size()));

    // 3b: DEED_BURN_BUILDING (good=GOOD_FARE=1) & DEED_RAID_CARAVAN (good=GOOD_FUEL=2)
    Chronicle cd(nullptr, 64);
    if (!make_world(cd, 1)) { check(false, "bug3_deed_setup"); return; }
    Tick y2 = 2 * TICKS_PER_YEAR;
    cd.run_until(y2, nullptr);
    EntityId s1 = make_id(T_SETTLEMENT, 1);
    EntityId transit_c = 0;
    for (EntityId pid : cd.world().live_caravans) {
        const Party& p = cd.world().party(pid);
        if (p.order == PO_TRADE || p.order == PO_RETURN) { transit_c = pid; break; }
    }
    cd.player_join(0, s1, 0, y2 + 1);
    cd.run_until(y2 + 2, nullptr);
    EntityId plr = cd.world().slot_row(0)->person;
    {
        Deed burn;
        burn.slot = 0; burn.bubble_seq = 1; burn.agent = plr; burn.place = s1;
        burn.kind = DK_ARSON; burn.subkind = DS_BURN_BUILDING; burn.magnitude = FX_ONE;
        burn.targets[0] = s1; burn.payload[0] = GOOD_FARE; burn.payload[1] = 90;
        burn.witness_count = 1; burn.witnesses[0] = plr;
        cd.submit_deed(burn, y2 + 10);
    }
    if (transit_c) {
        Deed raid;
        raid.slot = 0; raid.bubble_seq = 2; raid.agent = plr; raid.place = s1;
        raid.kind = DK_THEFT; raid.subkind = DS_RAID_CARAVAN; raid.magnitude = FX_ONE;
        raid.targets[0] = transit_c; raid.payload[0] = GOOD_FUEL;
        raid.witness_count = 1; raid.witnesses[0] = plr;
        cd.submit_deed(raid, y2 + 12);
    }
    cd.run_until(y2 + 20, nullptr);
    size_t bad_deed_sit = 0, bad_deed_ev = 0;
    for (const auto& s : cd.world().situations) {
        for (int k = 0; k < 3; ++k) {
            if (s.wanting[k] && id_type(s.wanting[k]) == T_NULL) ++bad_deed_sit;
            if (s.subjects[k] && id_type(s.subjects[k]) == T_NULL) ++bad_deed_sit;
        }
    }
    for (const auto& e : cd.world().events) {
        if (e.kind != EK_SITUATION_OPENED) continue;
        for (int k = 0; k < 4; ++k) {
            if (e.actors[k].id && id_type(e.actors[k].id) == T_NULL) ++bad_deed_ev;
        }
    }
    check(bad_deed_sit == 0 && bad_deed_ev == 0, "bug3_deeds_no_tnull",
          "bad_sit=" + std::to_string(bad_deed_sit) + " bad_ev=" + std::to_string(bad_deed_ev));
}

// ---- [4] DEED_ESCORT_CARAVAN & DEED_RAID_CARAVAN contract/logic checks ----
void test_bug4_caravan_deeds() {
    Tick y2 = 2 * TICKS_PER_YEAR;

    // 4a: Escort outbound PO_TRADE caravan -> §6.8 invariant holds AND destination safety increases.
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, 1)) { check(false, "bug4a_setup"); return; }
        ch.run_until(y2, nullptr);
        EntityId c_out = 0, dest = 0;
        for (EntityId pid : ch.world().live_caravans) {
            const Party& p = ch.world().party(pid);
            if (p.order == PO_TRADE && p.goal && p.goal != p.home && ch.world().settlement(p.goal).safety < FX_ONE) {
                c_out = pid; dest = p.goal; break;
            }
        }
        if (!c_out) { check(false, "bug4a_find_outbound"); return; }
        ch.player_join(0, dest, 0, y2 + 1);
        ch.run_until(y2 + 2, nullptr);
        EntityId plr = ch.world().slot_row(0)->person;
        fx safety_before = ch.world().settlement(dest).safety;
        Deed esc;
        esc.slot = 0; esc.bubble_seq = 1; esc.agent = plr; esc.place = dest;
        esc.kind = DK_ESCORT; esc.subkind = DS_ESCORT_CARAVAN; esc.magnitude = FX_ONE;
        esc.targets[0] = c_out; esc.witness_count = 1; esc.witnesses[0] = plr;
        ch.submit_deed(esc, y2 + 10);
        ch.run_until(y2 + 15, nullptr);

        std::string inv_err;
        bool inv_ok = check_caravan_invariants(ch.world(), inv_err);
        check(inv_ok, "bug4a_escort_outbound_section_6_8_invariant", inv_err);

        fx safety_after = ch.world().settlement(dest).safety;
        check(safety_after > safety_before, "bug4a_escort_raises_safety",
              "safety " + std::to_string(safety_before) + " -> " + std::to_string(safety_after));

        // Escorting the same caravan on its PO_RETURN leg parks it PO_IDLE at home.pos, and a 3rd escort is rejected.
        check(ch.world().party(c_out).order == PO_RETURN && ch.world().party(c_out).goal == ch.world().party(c_out).home,
              "bug4a_escort_outbound_transitions_to_return");
        Deed esc2;
        esc2.slot = 0; esc2.bubble_seq = 2; esc2.agent = plr; esc2.place = ch.world().party(c_out).home;
        esc2.kind = DK_ESCORT; esc2.subkind = DS_ESCORT_CARAVAN; esc2.magnitude = FX_ONE;
        esc2.targets[0] = c_out; esc2.witness_count = 1; esc2.witnesses[0] = plr;
        ch.submit_deed(esc2, y2 + 20);
        ch.run_until(y2 + 25, nullptr);
        std::string inv_err2;
        bool ret_ok = ch.world().party(c_out).order == PO_IDLE && check_caravan_invariants(ch.world(), inv_err2);
        check(ret_ok, "bug4a_escort_return_parks_idle_at_home", inv_err2);
        fxl w_after_ret = ch.world().person(plr).wealth;
        size_t ev_after_ret = ch.world().events.size();
        Deed esc3 = esc2; esc3.bubble_seq = 3;
        ch.submit_deed(esc3, y2 + 30);
        ch.run_until(y2 + 35, nullptr);
        int extra_rec = 0;
        for (size_t i = ev_after_ret; i < ch.world().events.size(); ++i)
            if (ch.world().events[i].kind == EK_CARAVAN_RECOVERED) ++extra_rec;
        check(extra_rec == 0 && ch.world().person(plr).wealth == w_after_ret, "bug4a_third_escort_after_idle_rejected");
    }

    // 4b: Escort already-PO_IDLE caravan twice -> rejected (0 EK_CARAVAN_RECOVERED, no wealth/fame/strength exploit).
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, 1)) { check(false, "bug4b_setup"); return; }
        ch.run_until(y2, nullptr);
        EntityId c_idle = 0;
        for (EntityId pid : ch.world().live_caravans) {
            const Party& p = ch.world().party(pid);
            if (p.order == PO_IDLE) { c_idle = pid; break; }
        }
        if (!c_idle) { check(false, "bug4b_find_idle"); return; }
        EntityId home = ch.world().party(c_idle).home;
        ch.player_join(0, home, 0, y2 + 1);
        ch.run_until(y2 + 2, nullptr);
        EntityId plr = ch.world().slot_row(0)->person;
        fxl wealth_before = ch.world().person(plr).wealth;
        fx fame_before = ch.world().person(plr).fame;
        fx str_before = ch.world().party(c_idle).strength;
        size_t ev_before = ch.world().events.size();
        for (u32 seq = 1; seq <= 2; ++seq) {
            Deed esc;
            esc.slot = 0; esc.bubble_seq = seq; esc.agent = plr; esc.place = home;
            esc.kind = DK_ESCORT; esc.subkind = DS_ESCORT_CARAVAN; esc.magnitude = FX_ONE;
            esc.targets[0] = c_idle; esc.witness_count = 1; esc.witnesses[0] = plr;
            ch.submit_deed(esc, y2 + 5 + seq);
        }
        ch.run_until(y2 + 12, nullptr);
        int rec_events = 0;
        for (size_t i = ev_before; i < ch.world().events.size(); ++i)
            if (ch.world().events[i].kind == EK_CARAVAN_RECOVERED) ++rec_events;
        bool no_exploit = rec_events == 0 &&
                          ch.world().person(plr).wealth == wealth_before &&
                          ch.world().person(plr).fame == fame_before &&
                          ch.world().party(c_idle).strength == str_before;
        check(no_exploit, "bug4b_escort_idle_rejected",
              "rec_ev=" + std::to_string(rec_events) +
              " wealth=" + std::to_string((long long)(wealth_before >> 16)) + "->" +
              std::to_string((long long)(ch.world().person(plr).wealth >> 16)));
    }

    // 4c: Raid already-PO_IDLE caravan -> rejected (0 EK_CARAVAN_LOST, no wealth/stock/safety/situation mutation).
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, 1)) { check(false, "bug4c_setup"); return; }
        ch.run_until(y2, nullptr);
        EntityId c_idle = 0;
        for (EntityId pid : ch.world().live_caravans) {
            const Party& p = ch.world().party(pid);
            if (p.order == PO_IDLE) { c_idle = pid; break; }
        }
        if (!c_idle) { check(false, "bug4c_find_idle"); return; }
        EntityId home = ch.world().party(c_idle).home;
        ch.player_join(0, home, 0, y2 + 1);
        ch.run_until(y2 + 2, nullptr);
        EntityId plr = ch.world().slot_row(0)->person;
        fxl wealth_before = ch.world().person(plr).wealth;
        fxl stock_before = ch.world().settlement(home).stock[GOOD_STAPLE];
        fx safety_before = ch.world().settlement(home).safety;
        size_t ev_before = ch.world().events.size();
        bool had_cm_before = has_open_situation(ch.world(), home, SK_CARAVAN_MISSING);

        Deed raid;
        raid.slot = 0; raid.bubble_seq = 1; raid.agent = plr; raid.place = home;
        raid.kind = DK_THEFT; raid.subkind = DS_RAID_CARAVAN; raid.magnitude = FX_ONE;
        raid.targets[0] = c_idle; raid.witness_count = 1; raid.witnesses[0] = plr;
        ch.submit_deed(raid, y2 + 6);
        ch.run_until(y2 + 12, nullptr);

        int lost_events = 0;
        for (size_t i = ev_before; i < ch.world().events.size(); ++i)
            if (ch.world().events[i].kind == EK_CARAVAN_LOST) ++lost_events;
        bool has_cm_after = has_open_situation(ch.world(), home, SK_CARAVAN_MISSING);
        bool no_exploit = lost_events == 0 &&
                          ch.world().person(plr).wealth == wealth_before &&
                          ch.world().settlement(home).stock[GOOD_STAPLE] == stock_before &&
                          ch.world().settlement(home).safety == safety_before &&
                          has_cm_after == had_cm_before;
        check(no_exploit, "bug4c_raid_idle_rejected",
              "lost_ev=" + std::to_string(lost_events) +
              " wealth=" + std::to_string((long long)(wealth_before >> 16)) + "->" +
              std::to_string((long long)(ch.world().person(plr).wealth >> 16)));
    }
}

// ---- [5] theme::describe words every emitted event: why() chains (Chronicle.why) quote it, and an event with no
// sentence read "EVENT     kind 24" (EK_ARMY_RAISED) in the player's Chronicle. Presentation only: no digest reads it.
void test_bug5_every_event_has_a_sentence() {
    const char* presets[] = {"old_empire", "shattered_provinces", "dark_age"};
    int unworded = 0;
    size_t events = 0;
    std::string first;
    std::vector<int> kinds_unworded;
    bool saw_army = false;
    for (const char* name : presets) {
        Knobs k;
        std::string err;
        if (!k.load(kSchema, std::string("../data/config/presets/") + name + ".json", {}, err)) {
            check(false, "B5 knobs", err);
            return;
        }
        Chronicle ch(nullptr, 64);
        if (!ch.create(k, 1)) { check(false, "B5 create", name); return; }
        ch.run_until(40 * TICKS_PER_YEAR, nullptr);
        const World& w = ch.world();
        for (const Event& e : w.events) {
            ++events;
            if (e.kind == EK_ARMY_RAISED) saw_army = true;
            const std::string d = theme::describe(w, e);
            if (d.rfind("EVENT     kind ", 0) == 0) {
                bool seen = false;
                for (int x : kinds_unworded) seen = seen || x == (int)e.kind;
                if (!seen) kinds_unworded.push_back((int)e.kind);
                if (!unworded++) first = std::string(name) + " event #" + std::to_string(id_serial(e.id)) + " kind " + std::to_string(e.kind);
            }
        }
    }
    check(saw_army, "B5 an army is raised in 40 years of the three presets (the case that read \"kind 24\")");
    check(unworded == 0, "B5 every emitted event has a sentence",
          "events=" + std::to_string(events) + " unworded=" + std::to_string(unworded) + (first.empty() ? "" : " first=" + first) + [&] {
              std::string ks;
              for (int x : kinds_unworded) ks += (ks.empty() ? " kinds=" : ",") + std::to_string(x);
              return ks;
          }());
}
} // namespace

int main() {
    test_bug1_situation_guards();
    test_bug2_delta_atomicity();
    test_bug3_no_tnull_subjects();
    test_bug4_caravan_deeds();
    test_bug5_every_event_has_a_sentence();
    std::printf("M4_REGRESSIONS: %s (%d failure(s))\n", g_fails == 0 ? "ALL PASS" : "FAIL", g_fails);
    return g_fails == 0 ? 0 : 1;
}
