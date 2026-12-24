// M4 6 Quest-Kind Situations, Visible Clocks & Organic Moot Transitions (SIM_CONTRACT v0.4 §6.11).
// All random draws use QST_Detect (quests.density) and QST_Moot (quests.clock_speed) through ctx.rng().
#include "situations.h"
#include <algorithm>
#include <cstdio>
#include "animals.h"
#include "lairs.h"
#include "pipeline.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }

u8 ladder_for_kind(u8 kind) {
    if (kind == SK_THREAT || kind == SK_FEUD) return CL_RECURRING;
    if (kind == SK_PLOT || kind == SK_SUCCESSION || kind == SK_HERESY) return CL_SLOW_BURN;
    return CL_STANDARD;
}

void base_days_for_kind(u8 kind, i32& lo, i32& hi) {
    switch (kind) {
    case SK_SHORTAGE:        lo = 6;  hi = 10; break;
    case SK_FEUD:            lo = 4;  hi = 7;  break;
    case SK_THREAT:          lo = 3;  hi = 6;  break;
    case SK_DEBT:            lo = 8;  hi = 14; break;
    case SK_MISSING:         lo = 5;  hi = 9;  break;
    case SK_CARAVAN_MISSING: lo = 4;  hi = 7;  break;
    default:                 lo = 6;  hi = 10; break;
    }
}

Tick compute_clock_span(const World& w, EntityId sit_id, u8 kind, Tick anchor) {
    i32 lo = 6, hi = 10;
    base_days_for_kind(kind, lo, hi);
    RngCursor rm(w.R, sit_id, Stream::QST_Moot, (u64)anchor);
    i32 base_d = rm.range(lo, hi);
    // Clamped bell jitter (±35%) divided by quests.clock_speed (clocks.json line 10).
    fx jitter = fx_clamp(rm.bell(F(2, 10)), F(-35, 100), F(35, 100));
    fx days_fx = fx_div(fx_mul(fx_from_int(base_d), fx_add(FX_ONE, jitter)), w.P.quests_clock_speed);
    i32 days = std::clamp(fx_round(days_fx), 2, 45);
    return (Tick)days * TICKS_PER_DAY;
}

fx stage_mult_of(u8 stage, u8 strikes) {
    switch (stage) {
    case CS_HIDDEN: return F(15, 100);
    case CS_SIMMER: return fx_min(FX_ONE, fx_add(F(35, 100), fx_mul(F(15, 100), fx_from_int(strikes))));
    case CS_BOIL:   return F(60, 100);
    case CS_CRISIS: return F(85, 100);
    case CS_DUE:    return FX_ONE;
    case CS_STRIKE: return FX_ONE;
    default:        return F(35, 100);
    }
}

void seed_place_rumour(World& w, EntityId place, EventId ev, u8 salience) {
    if (!place || id_type(place) != T_SETTLEMENT || id_index(place) >= w.settlements.size()) return;
    if (!ev || id_index(ev) >= w.events.size()) return;
    const Event& e = w.event(ev);
    w.each_settlement_living(place, [&](Person& p) {
        if (!(p.flags & PF_ALIVE) || p.residence != place || p.role == ROLE_CHILD) return;
        w.learn(p, e, 0, salience);
    });
}

void clear_bond(Person& p, EntityId other, u16 bond_bit) {
    for (auto& r : p.rels) {
        if (r.to == other) { r.bonds &= (u16)~bond_bit; break; }
    }
}

void append_fx4(std::string& out, fx v) {
    i64 a = v < 0 ? -(i64)v : (i64)v;
    i64 q = (a * 10000 + 32768) >> 16;
    char b[48];
    std::snprintf(b, sizeof b, "%s%lld.%04lld", v < 0 ? "-" : "", (long long)(q / 10000), (long long)(q % 10000));
    out += b;
}

void append_escaped(std::string& out, const std::string& s) {
    out += '"';
    for (char c : s) {
        if (c == '"' || c == '\\') out += '\\';
        if ((unsigned char)c >= 0x20) out += c;
    }
    out += '"';
}

EntityId find_local_notable(const World& w, EntityId sid, TagId prefer_role, EntityId exclude = 0) {
    EntityId fallback = 0;
    if (!sid || id_type(sid) != T_SETTLEMENT || id_index(sid) >= w.settlement_living.size()) return 0;
    const auto& v = w.settlement_living[id_index(sid)];
    for (size_t i = 0; i < v.size(); ++i) {
        const Person& p = w.row(v[i]);
        if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.residence != sid || p.role == ROLE_CHILD || p.id == exclude) continue;
        if (p.role == prefer_role) return p.id;
        if (!fallback) fallback = p.id;
    }
    return fallback;
}

bool valid_settlement(const World& w, EntityId sid) {
    return sid && id_type(sid) == T_SETTLEMENT && id_serial(sid) > 0 && id_index(sid) < w.settlements.size();
}
} // namespace

bool is_m4_situation_kind(u8 kind) {
    return kind == SK_SHORTAGE || kind == SK_FEUD || kind == SK_THREAT ||
           kind == SK_DEBT || kind == SK_MISSING || kind == SK_CARAVAN_MISSING;
}

const char* situation_kind_token(u8 kind) {
    static const char* kKind[14] = {
        "shortage", "feud", "threat", "debt", "missing_person", "succession", "plot_forming",
        "caravan_missing", "ambition_blocked", "heresy", "siege", "lost_item", "fire", "opportunity"
    };
    return kind < 14 ? kKind[kind] : "unknown";
}
const char* situation_state_token(u8 state) {
    static const char* kState[5] = {"open", "closed", "resolved", "moot", "failed"};
    return state < 5 ? kState[state] : "unknown";
}
const char* clock_ladder_token(u8 ladder) {
    static const char* kLad[CL_COUNT] = {"standard", "hostage", "slow_burn", "recurring"};
    return ladder < CL_COUNT ? kLad[ladder] : "standard";
}
const char* clock_stage_token(u8 stage) {
    static const char* kStg[CS_COUNT] = {"hidden", "simmer", "boil", "crisis", "due", "strike"};
    return stage < CS_COUNT ? kStg[stage] : "simmer";
}
const char* situation_outcome_token(u8 outcome) {
    static const char* kOut[5] = {"none", "resolved", "moot", "failed", "abandoned"};
    return outcome < 5 ? kOut[outcome] : "none";
}

SituationClockInfo situation_clock(const World& w, const Situation& s, Tick t) {
    (void)w;
    SituationClockInfo ci;
    Tick start = s.clock_start > 0 ? s.clock_start : s.created;
    if (s.due < 0) {
        ci.stage = CS_SIMMER;
        ci.progress = 0;
        ci.ticks_remaining = 0;
        ci.days_remaining = 0;
        ci.urgency = s.urgency;
        return ci;
    }
    Tick span = s.due - start;
    if (span <= 0) span = TICKS_PER_DAY;
    Tick elapsed = t > start ? (t - start) : 0;
    ci.ticks_remaining = s.due > t ? (s.due - t) : 0;
    ci.days_remaining = ci.ticks_remaining > 0 ? (ci.ticks_remaining + TICKS_PER_DAY - 1) / TICKS_PER_DAY : 0;
    ci.progress = fx_clamp(fx_ratio(fxl_from_int(elapsed), fxl_from_int(span)), 0, FX_ONE);
    if (s.ladder == CL_RECURRING) {
        ci.stage = ci.progress >= FX_ONE ? CS_STRIKE : CS_SIMMER;
    } else if (s.ladder == CL_HOSTAGE) {
        ci.stage = ci.progress >= FX_ONE ? CS_DUE : (ci.progress >= F(60, 100) ? CS_CRISIS : CS_SIMMER);
    } else if (s.ladder == CL_SLOW_BURN) {
        ci.stage = ci.progress >= FX_ONE ? CS_DUE : (ci.progress >= F(85, 100) ? CS_CRISIS
                 : (ci.progress >= F(60, 100) ? CS_BOIL : (ci.progress >= F(30, 100) ? CS_SIMMER : CS_HIDDEN)));
    } else {
        ci.stage = ci.progress >= FX_ONE ? CS_DUE : (ci.progress >= F(75, 100) ? CS_CRISIS
                 : (ci.progress >= F(40, 100) ? CS_BOIL : CS_SIMMER));
    }
    i64 days_open = t > s.created ? (t - s.created) / TICKS_PER_DAY : 0;
    if (days_open > 60) days_open = 60;
    fx sm = stage_mult_of(ci.stage, s.strikes);
    ci.urgency = fx_clamp(fx_add(fx_mul(s.stakes, sm), fx_mul(F(15, 1000), fx_from_int(days_open))), 0, FX_ONE);
    return ci;
}

std::vector<EntityId> active_situations(const World& w, EntityId settlement_id, bool include_closed) {
    std::vector<EntityId> out;
    if (!include_closed) {
        for (EntityId sid : w.open_situations) {
            const Situation& s = w.situation(sid);
            if (s.state != SS_OPEN) continue;
            if (settlement_id && s.place != settlement_id) continue;
            out.push_back(sid);
        }
        return out;
    }
    for (const auto& s : w.situations) {
        if (!is_m4_situation_kind(s.kind)) continue;
        if (settlement_id && s.place != settlement_id) continue;
        out.push_back(s.id);
    }
    return out;
}

bool has_open_situation(const World& w, EntityId place, u8 kind) {
    return find_open_situation(w, place, kind) != 0;
}

EntityId find_open_situation(const World& w, EntityId place, u8 kind) {
    if (place && id_type(place) == T_SETTLEMENT && id_index(place) < w.settlement_open_sits.size()) {
        for (EntityId sid : w.settlement_open_sits[id_index(place)]) {
            const Situation& s = w.situation(sid);
            if (s.state == SS_OPEN && s.place == place && s.kind == kind) return sid;
        }
        return 0;
    }
    for (EntityId sid : w.open_situations) {
        const Situation& s = w.situation(sid);
        if (s.state == SS_OPEN && s.place == place && s.kind == kind) return sid;
    }
    return 0;
}

std::vector<EventId> event_why_ids(const World& w, EventId ev, int max_depth) {
    std::vector<EventId> out;
    EventId cur = ev;
    for (int d = 0; cur && d < max_depth; ++d) {
        if (id_type(cur) != T_EVENT || id_serial(cur) == 0 || id_index(cur) >= w.events.size()) break;
        const Event& e = w.event(cur);
        out.push_back(e.id);
        EventId next = e.causes[0] ? e.causes[0] : e.causes[1];
        if (next >= cur) break; // guard acyclicity (§9.2)
        cur = next;
    }
    return out;
}

bool event_worldline(const World& w, EventId ev, int max_depth) {
    if (!ev || id_type(ev) != T_EVENT || id_serial(ev) == 0 || id_index(ev) >= w.events.size()) return false;
    // Small deterministic BFS over the causal DAG (depth <= max_depth, <= 2 parents per node).
    std::vector<std::pair<EventId, int>> q;
    q.push_back({ev, 0});
    for (size_t i = 0; i < q.size() && q.size() < 256; ++i) {
        EventId cur = q[i].first;
        int depth = q[i].second;
        if (id_type(cur) != T_EVENT || id_serial(cur) == 0 || id_index(cur) >= w.events.size()) continue;
        const Event& e = w.event(cur);
        if (e.flags & EF_PLAYER) return true;
        if (depth >= max_depth) continue;
        for (int k = 0; k < 2; ++k) {
            EventId p = e.causes[k];
            if (p && p < cur) q.push_back({p, depth + 1});
        }
    }
    return false;
}

EntityId open_m4_situation(World& w, u8 kind, EntityId place,
                           EntityId w0, EntityId w1, EntityId w2,
                           EntityId s0, EntityId s1, EntityId s2,
                           EventId cause0, EventId cause1,
                           fx stakes, TagId subkind, const SituationPredicate& pred) {
    if (!is_m4_situation_kind(kind) || !valid_settlement(w, place)) return 0;
    if (has_open_situation(w, place, kind)) return 0;
    auto clean_id = [](EntityId id) -> EntityId { return (id && id_type(id) != T_NULL) ? id : (EntityId)0; };
    w0 = clean_id(w0); w1 = clean_id(w1); w2 = clean_id(w2);
    s0 = clean_id(s0); s1 = clean_id(s1); s2 = clean_id(s2);
    Situation s;
    s.id = make_id(T_SITUATION, w.situations.size() + 1);
    s.flags = 0;
    s.created = w.tick;
    s.clock_start = w.tick;
    s.kind = kind;
    s.wanting[0] = w0; s.wanting[1] = w1; s.wanting[2] = w2;
    s.subjects[0] = s0; s.subjects[1] = s1; s.subjects[2] = s2;
    s.place = place;
    s.stakes = fx_clamp(stakes, F(15, 100), FX_ONE);
    s.ladder = ladder_for_kind(kind);
    s.due = w.tick + compute_clock_span(w, s.id, kind, w.tick);
    s.causes[0] = cause0;
    s.causes[1] = cause1;
    s.state = SS_OPEN;
    s.predicate = pred;
    s.subkind = subkind;
    s.strikes = 0;
    s.urgency = situation_clock(w, s, w.tick).urgency;
    u16 ev_flags = 0;
    if (cause0 && event_worldline(w, cause0, 4)) ev_flags |= EF_PLAYER;
    s.event = w.emit(EK_SITUATION_OPENED, place,
                     {{place, AR_VICTIM}, {w0, AR_BENEFICIARY}, {s0, AR_TARGET}, {s1, AR_TARGET}},
                     cause0, cause1, s.stakes, F(25, 100), (i64)kind, (i64)s.id, ev_flags);
    w.situations.push_back(s);
    w.situation_opened(w.situations.back());
    seed_place_rumour(w, place, s.event, 150);
    return s.id;
}

EventId close_m4_situation(World& w, EntityId sit_id, u8 new_state, u8 outcome,
                           EntityId agent, EventId cause0, bool player_involved) {
    if (!sit_id || id_type(sit_id) != T_SITUATION || id_serial(sit_id) == 0 || id_index(sit_id) >= w.situations.size()) return 0;
    Situation& s = w.situation(sit_id);
    if (s.state != SS_OPEN || !is_m4_situation_kind(s.kind)) return 0;
    s.state = new_state;
    EntityId place = s.place;
    u8 kind = s.kind;
    EventId open_ev = s.event;
    fx stakes = s.stakes;
    w.situation_closed(s);
    // Clean up temporary flags/bonds on organic or player closure.
    if (kind == SK_MISSING && s.subjects[0] && w.person_exists(s.subjects[0])) {
        Person& mp = w.person(s.subjects[0]);
        mp.flags &= ~PF_CAPTIVE;
        if (mp.flags & PF_ALIVE) mp.location = mp.residence;
    } else if (kind == SK_FEUD && (outcome == SO_RESOLVED || outcome == SO_MOOT)) {
        if (w.person_exists(s.subjects[0]) && w.person_exists(s.subjects[1])) {
            clear_bond(w.person(s.subjects[0]), s.subjects[1], BOND_RIVAL);
            clear_bond(w.person(s.subjects[1]), s.subjects[0], BOND_RIVAL);
        }
    } else if (kind == SK_DEBT && (outcome == SO_RESOLVED || outcome == SO_MOOT)) {
        if (w.person_exists(s.subjects[1])) clear_bond(w.person(s.subjects[1]), s.subjects[0], BOND_DEBT);
        if (w.person_exists(s.subjects[0])) clear_bond(w.person(s.subjects[0]), s.subjects[1], BOND_DEBT);
    }
    u16 ev_flags = player_involved ? EF_PLAYER : 0;
    EventId c0 = cause0 ? cause0 : open_ev;
    EventId c1 = cause0 ? open_ev : 0;
    EventId ev = w.emit(EK_SITUATION_CLOSED, place,
                        {{agent ? agent : place, AR_AGENT}, {place, AR_BENEFICIARY}, {s.subjects[0], AR_TARGET}},
                        c0, c1, stakes, F(28, 100), (i64)outcome, (i64)kind, ev_flags);
    w.situation(sit_id).close_event = ev;
    // Moot always seeds a local rumour at confidence/salience 200, hops 0 (clocks.json line 82).
    seed_place_rumour(w, place, ev, outcome == SO_MOOT ? 200 : 170);
    return ev;
}

// ---------------------------------------------------------------- P5 daily (6-day sliced): detect 6 M4 Situation kinds
void intent_situation_detect(Ctx& c) {
    const World& w = c.w;
    if (w.P.quests_density <= 0) return;
    const Settlement& s = w.settlement(c.issuer);
    if (s.population < 40) return;
    // Soft cap: at most 2 open M4 situations per settlement via organic detector.
    u32 open_here = 0;
    u32 mask_here = 0;
    const size_t si = id_index(s.id);
    if (si < w.settlement_open_sits.size()) {
        for (EntityId sid : w.settlement_open_sits[si]) {
            const Situation& sit = w.situation(sid);
            if (sit.state == SS_OPEN && sit.place == s.id) {
                ++open_here;
                if (sit.kind < 16) mask_here |= (1u << sit.kind);
            }
        }
    }
    if (open_here >= 2) return;

    const Province& pv = w.province(s.province);
    const fx qst_scale = w.R.chance_scale[stream_slot(Stream::QST_Detect)];
    u64 pre_qd;
    if (si < w.sett_rng.size()) {
        c.issuer_h = w.sett_rng[si].eh;
        pre_qd = mix64(w.sett_rng[si].h_qst_det ^ (u64)c.tick);
    } else {
        pre_qd = mix64(rng_stream_h(w.R, s.id, Stream::QST_Detect) ^ (u64)c.tick);
    }
    u32 qd_n = 0;
    auto qchance = [&](fx p) -> bool {
        const fx q = fx_clamp(fx_mul(p, qst_scale), 0, FX_ONE);
        return (fx)(mix64(pre_qd ^ (u64)(qd_n++)) >> 48) < q;
    };

    // 1. shortage (0): low food security or low staple reserve.
    if (!(mask_here & (1u << SK_SHORTAGE))) {
        bool hungry = (s.flags & SF_FAMINE) != 0 || s.food_security < F(28, 100) ||
                      (s.demand[GOOD_STAPLE] > 0 && s.stock[GOOD_STAPLE] * 30 < s.demand[GOOD_STAPLE] * 4);
        if (hungry && qchance(F(35, 100))) {
            c.emit(OP_SITUATION_OPEN, s.id, SK_SHORTAGE, GOOD_STAPLE, 0, 0,
                   pv.drought_until > c.tick ? pv.drought_event : 0);
            return;
        }
    }

    // 2. threat (2): low safety, province danger, or wolf pack in province.
    if (!(mask_here & (1u << SK_THREAT))) {
        if ((s.safety < F(78, 100) || pv.danger >= F(10, 100)) && qchance(F(5, 1000))) {
            c.emit(OP_SITUATION_OPEN, s.id, SK_THREAT, 0, 0, 0);
            return;
        }
    }

    // 3. caravan_missing (7): an in-transit caravan bound for or from this settlement encounters trouble.
    if (!(mask_here & (1u << SK_CARAVAN_MISSING))) {
        EntityId cand = (si < w.transit_caravan_for_sett.size()) ? w.transit_caravan_for_sett[si] : 0;
        if (cand && qchance(F(6, 1000))) {
            c.emit(OP_SITUATION_OPEN, s.id, SK_CARAVAN_MISSING, (i64)cand, 0, 0);
            return;
        }
    }

    // 4. feud (1): two living adult notables in this settlement with poor mutual opinion / rival bond.
    if (!(mask_here & (1u << SK_FEUD))) {
        if (qchance(F(6, 1000))) {
            EntityId a = 0, b = 0;
            if (si < w.settlement_living.size()) {
                const auto& lv = w.settlement_living[si];
                for (size_t i = 0; i < lv.size() && !a; ++i) {
                    const Person& p = w.row(lv[i]);
                    if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.residence != s.id || p.role == ROLE_CHILD) continue;
                    for (const auto& r : p.rels) {
                        if (r.opinion > -35 && !(r.bonds & BOND_RIVAL)) continue;
                        const Person* q = w.find_person(r.to);
                        if (q && (q->flags & PF_ALIVE) && (q->flags & PF_NOTABLE) && q->residence == s.id && q->role != ROLE_CHILD) {
                            a = p.id; b = q->id; break;
                        }
                    }
                }
            }
            if (a && b) {
                c.emit(OP_SITUATION_OPEN, s.id, SK_FEUD, (i64)a, (i64)b, 0);
                return;
            }
        }
    }

    // 5. debt (3): financial pressure between two notables in a stressed or bustling town.
    if (!(mask_here & (1u << SK_DEBT))) {
        bool stress = s.prosperity < F(75, 100) || s.unrest > F(15, 100) || s.ruined > 0 || (s.flags & SF_FAMINE);
        if (stress && qchance(F(5, 1000))) {
            EntityId cred = 0, debt = 0;
            if (si < w.settlement_living.size()) {
                const auto& lv = w.settlement_living[si];
                for (size_t i = 0; i < lv.size(); ++i) {
                    const Person& p = w.row(lv[i]);
                    if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.residence != s.id || p.role == ROLE_CHILD) continue;
                    if (!cred) cred = p.id;
                    else if (!debt && p.id != cred) { debt = p.id; break; }
                }
            }
            if (cred && debt) {
                c.emit(OP_SITUATION_OPEN, s.id, SK_DEBT, (i64)debt, (i64)cred, 0);
                return;
            }
        }
    }

    // 6. missing_person (4): a local non-ruler notable goes missing under danger/unrest.
    if (!(mask_here & (1u << SK_MISSING))) {
        if ((s.safety < F(82, 100) || s.unrest > F(15, 100) || s.fire_active) && qchance(F(4, 1000))) {
            EntityId miss = 0, kin = 0;
            if (si < w.settlement_living.size()) {
                const auto& lv = w.settlement_living[si];
                for (size_t i = 0; i < lv.size(); ++i) {
                    const Person& p = w.row(lv[i]);
                    if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.residence != s.id) continue;
                    if (p.role == ROLE_CHILD || p.role == ROLE_RULER || p.role == ROLE_HEIR || (p.flags & (PF_PLAYER | PF_CAPTIVE))) continue;
                    if (!miss) miss = p.id;
                    else if (!kin && p.id != miss) { kin = p.id; break; }
                }
            }
            if (miss) {
                c.emit(OP_SITUATION_OPEN, s.id, SK_MISSING, (i64)miss, (i64)kin, 0);
                return;
            }
        }
    }
}

// ---------------------------------------------------------------- P5 daily: advance clocks, strikes, moot
void intent_situation_tick(Ctx& c) {
    const World& w = c.w;
    const Situation& s = w.situation(c.issuer);
    if (s.state != SS_OPEN || !is_m4_situation_kind(s.kind)) return;
    if (!valid_settlement(w, s.place)) {
        c.emit(OP_SITUATION_CLOSE, s.id, SS_CLOSED, SO_ABANDONED, 0, 0);
        return;
    }
    const Settlement& st = w.settlement(s.place);
    SituationClockInfo ci = situation_clock(w, s, c.tick);
    RngCursor rm = c.rng(Stream::QST_Moot);

    // 1. Check organic MOOT resolution (only when quests.moot_enabled is true).
    if (w.P.quests_moot_enabled) {
        switch (s.kind) {
        case SK_SHORTAGE: {
            u8 g = s.subkind < NUM_GOODS ? (u8)s.subkind : (u8)GOOD_STAPLE;
            bool plenty = st.demand[g] > 0
                              ? (st.stock[g] * 30 >= st.demand[g] * 8 && st.food_security >= F(35, 100))
                              : (st.food_security >= F(35, 100));
            if (plenty) {
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, 0, 0);
                return;
            }
            break;
        }
        case SK_CARAVAN_MISSING: {
            EntityId pid = s.subjects[0];
            bool arrived = false;
            if (pid && id_type(pid) == T_PARTY && id_index(pid) < w.parties.size()) {
                const Party& p = w.party(pid);
                if ((p.flags & PTF_ALIVE) && p.order == PO_IDLE && p.arrive <= c.tick + 2 * TICKS_PER_DAY) arrived = true;
            }
            // At crisis (or if caravan returned cleanly), a rival sellsword / patrol can recover it organically.
            if (arrived || (ci.stage >= CS_CRISIS && rm.chance(F(35, 100)))) {
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, 1, 0); // a2=1 => emit CaravanRecovered
                return;
            }
            break;
        }
        case SK_THREAT: {
            bool target_gone = (s.subjects[1] && id_type(s.subjects[1]) == T_SITE && !lair_alive(w, s.subjects[1])) ||
                               (s.subjects[1] && id_type(s.subjects[1]) == T_PERSON && !w.person_alive(s.subjects[1])) ||
                               (s.subjects[1] && id_type(s.subjects[1]) == T_ANIMAL && w.animal_exists(s.subjects[1]) &&
                                !(w.animal(s.subjects[1]).flags & AF_ALIVE));
            if (target_gone || (st.garrison >= 3 && rm.chance(F(10, 100)))) {
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, 2, 0); // a2=2 => emit SiteCleared
                return;
            }
            break;
        }
        case SK_FEUD: {
            EntityId a = s.subjects[0], b = s.subjects[1];
            bool ended = !w.person_alive(a) || !w.person_alive(b) ||
                         w.person(a).residence != s.place || w.person(b).residence != s.place ||
                         (w.opinion(w.person(a), b) >= 0 && w.opinion(w.person(b), a) >= 0);
            if (ended || rm.chance(F(10, 100))) {
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, 3, 0); // a2=3 => emit Reconciled
                return;
            }
            break;
        }
        case SK_DEBT: {
            EntityId debtor = s.subjects[0], cred = s.subjects[1];
            bool ended = !w.person_alive(debtor) || !w.person_alive(cred);
            if (!ended) {
                const Rel* r = w.rel(w.person(cred), debtor);
                if (r && !(r->bonds & BOND_DEBT)) ended = true;
            }
            if (ended || rm.chance(F(10, 100))) {
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, 4, 0); // a2=4 => emit DebtForgiven
                return;
            }
            break;
        }
        case SK_MISSING: {
            EntityId mp = s.subjects[0];
            bool returned = !w.person_alive(mp) ||
                            (!(w.person(mp).flags & PF_CAPTIVE) && w.person(mp).location == w.person(mp).residence);
            if (returned || rm.chance(F(12, 100))) {
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, 0, 0);
                return;
            }
            break;
        }
        default: break;
        }
    }

    // 2. Clock reached due / strike?
    if (s.due >= 0 && c.tick >= s.due) {
        c.emit(OP_SITUATION_TICK, s.id, ci.urgency, ci.stage, 1, 0); // a2=1 => due/strike reached
        return;
    }

    // 3. Otherwise advance urgency / stage threshold effects (boil / crisis).
    bool need_boil = (ci.stage >= CS_BOIL) && !(s.flags & SITF_BOIL_APPLIED);
    bool need_crisis = (ci.stage >= CS_CRISIS) && !(s.flags & SITF_CRISIS_APPLIED);
    if (need_boil || need_crisis || ci.urgency != s.urgency) {
        c.emit(OP_SITUATION_TICK, s.id, ci.urgency, ci.stage, 0, 0);
    }
}

void situation_tick_serial_pass(World& w, Tick tick, u32 pass, Sink& out, u64& inline_cmds) {
    // Fast serial path for open M4 situations: ~95% of ticks only update s.urgency in-place with zero
    // cross-situation interactions; moot/boil/crisis/due emit into `out` and apply in exact sorted order.
    const size_t n = w.open_situations.size();
    for (size_t i = 0; i < n; ++i) {
        const EntityId sid = w.open_situations[i];
        Situation& s = w.situation(sid);
        if (s.state != SS_OPEN || !is_m4_situation_kind(s.kind)) continue;
        if (!valid_settlement(w, s.place)) {
            Ctx c{w, tick, sid, out, 0};
            c.key_pass = pass; c.key_lazy = true;
            c.emit(OP_SITUATION_CLOSE, s.id, SS_CLOSED, SO_ABANDONED, 0, 0);
            continue;
        }
        const Settlement& st = w.settlement(s.place);
        const SituationClockInfo ci = situation_clock(w, s, tick);
        if (w.P.quests_moot_enabled) {
            bool moot = false;
            i64 effect = 0;
            auto moot_chance = [&](fx p) {
                RngCursor rm(w.R, sid, Stream::QST_Moot, (u64)tick);
                return rm.chance(p);
            };
            switch (s.kind) {
            case SK_SHORTAGE: {
                u8 g = s.subkind < NUM_GOODS ? (u8)s.subkind : (u8)GOOD_STAPLE;
                bool plenty = st.demand[g] > 0
                                  ? (st.stock[g] * 30 >= st.demand[g] * 8 && st.food_security >= F(35, 100))
                                  : (st.food_security >= F(35, 100));
                if (plenty) { moot = true; effect = 0; }
                break;
            }
            case SK_CARAVAN_MISSING: {
                EntityId pid = s.subjects[0];
                bool arrived = false;
                if (pid && id_type(pid) == T_PARTY && id_index(pid) < w.parties.size()) {
                    const Party& p = w.party(pid);
                    if ((p.flags & PTF_ALIVE) && p.order == PO_IDLE && p.arrive <= tick + 2 * TICKS_PER_DAY) arrived = true;
                }
                if (arrived || (ci.stage >= CS_CRISIS && moot_chance(F(35, 100)))) { moot = true; effect = 1; }
                break;
            }
            case SK_THREAT: {
                bool target_gone = (s.subjects[1] && id_type(s.subjects[1]) == T_SITE && !lair_alive(w, s.subjects[1])) ||
                               (s.subjects[1] && id_type(s.subjects[1]) == T_PERSON && !w.person_alive(s.subjects[1])) ||
                                   (s.subjects[1] && id_type(s.subjects[1]) == T_ANIMAL && w.animal_exists(s.subjects[1]) &&
                                    !(w.animal(s.subjects[1]).flags & AF_ALIVE));
                if (target_gone || (st.garrison >= 3 && moot_chance(F(10, 100)))) { moot = true; effect = 2; }
                break;
            }
            case SK_FEUD: {
                EntityId a = s.subjects[0], b = s.subjects[1];
                bool ended = !w.person_alive(a) || !w.person_alive(b) ||
                             w.person(a).residence != s.place || w.person(b).residence != s.place ||
                             (w.opinion(w.person(a), b) >= 0 && w.opinion(w.person(b), a) >= 0);
                if (ended || moot_chance(F(10, 100))) { moot = true; effect = 3; }
                break;
            }
            case SK_DEBT: {
                EntityId debtor = s.subjects[0], cred = s.subjects[1];
                bool ended = !w.person_alive(debtor) || !w.person_alive(cred);
                if (!ended) {
                    const Rel* r = w.rel(w.person(cred), debtor);
                    if (r && !(r->bonds & BOND_DEBT)) ended = true;
                }
                if (ended || moot_chance(F(10, 100))) { moot = true; effect = 4; }
                break;
            }
            case SK_MISSING: {
                EntityId mp = s.subjects[0];
                bool returned = !w.person_alive(mp) ||
                                (!(w.person(mp).flags & PF_CAPTIVE) && w.person(mp).location == w.person(mp).residence);
                if (returned || moot_chance(F(12, 100))) { moot = true; effect = 0; }
                break;
            }
            default: break;
            }
            if (moot) {
                Ctx c{w, tick, sid, out, 0};
                c.key_pass = pass; c.key_lazy = true;
                c.emit(OP_SITUATION_CLOSE, s.id, SS_MOOT, SO_MOOT, effect, 0);
                continue;
            }
        }
        if (s.due >= 0 && tick >= s.due) {
            Ctx c{w, tick, sid, out, 0};
            c.key_pass = pass; c.key_lazy = true;
            c.emit(OP_SITUATION_TICK, s.id, ci.urgency, ci.stage, 1, 0);
            continue;
        }
        const bool need_boil = (ci.stage >= CS_BOIL) && !(s.flags & SITF_BOIL_APPLIED);
        const bool need_crisis = (ci.stage >= CS_CRISIS) && !(s.flags & SITF_CRISIS_APPLIED);
        if (need_boil || need_crisis) {
            Ctx c{w, tick, sid, out, 0};
            c.key_pass = pass; c.key_lazy = true;
            c.emit(OP_SITUATION_TICK, s.id, ci.urgency, ci.stage, 0, 0);
        } else if (ci.urgency != s.urgency) {
            s.urgency = ci.urgency;
            ++inline_cmds;
        }
    }
}

// ---------------------------------------------------------------- APPLY phase (serial)
bool apply_m4(World& w, const Command& c, const i64* ext) {
    (void)ext;
    switch (c.op) {
    case OP_ANIMAL_SEASON:
        return apply_animal_season(w, c);

    case OP_SITUATION_OPEN: {
        EntityId sid = c.target;
        u8 kind = (u8)c.a[0];
        if (!valid_settlement(w, sid) || !is_m4_situation_kind(kind) || has_open_situation(w, sid, kind)) return true;
        const Settlement& s = w.settlement(sid);
        EntityId ruler = s.owner && (w.faction(s.owner).flags & FF_ALIVE) ? w.faction(s.owner).leader : 0;
        switch (kind) {
        case SK_SHORTAGE: {
            EntityId merch = find_local_notable(w, sid, ROLE_MERCHANT);
            fx stakes = fx_mul(fx_min(FX_ONE, FXR(s.population, 200)), fx_sub(FX_ONE, s.food_security));
            SituationPredicate pred{0, sid, PF_SETTLEMENT_STOCK, CMP_GE, F(35, 100)};
            open_m4_situation(w, SK_SHORTAGE, sid, ruler ? ruler : merch, merch, 0,
                              sid, 0, 0, c.cause, 0, stakes, (TagId)c.a[1], pred);
            return true;
        }
        case SK_THREAT: {
            EntityId guard = find_local_notable(w, sid, ROLE_GUARD);
            // Attach a local wolf pack or outlaw notable if present.
            EntityId threat_ent = 0;
            TagId sub = 0;
            const EntityId den = lair_of_town(w, sid);         // the den that hunts here comes first (lairs.cpp)
            if (den) {
                threat_ent = den;
                sub = 1;
            } else if (s.province && id_index(s.province) < w.province_wolves.size() && !w.province_wolves[id_index(s.province)].empty()) {
                threat_ent = w.province_wolves[id_index(s.province)][0];
                sub = 1;
            }
            fx stakes = fx_clamp(fx_add(F(4, 10), fx_sub(FX_ONE, s.safety)), F(3, 10), FX_ONE);
            SituationPredicate pred{0, sid, PF_SETTLEMENT_SAFETY, CMP_GE, F(80, 100)};
            open_m4_situation(w, SK_THREAT, sid, guard ? guard : ruler, 0, 0,
                              s.site ? s.site : sid, threat_ent, 0, c.cause, 0, stakes, sub, pred);
            return true;
        }
        case SK_CARAVAN_MISSING: {
            EntityId pid = (EntityId)c.a[1];
            if (!pid || id_type(pid) != T_PARTY || id_index(pid) >= w.parties.size()) return true;
            const Party& p = w.party(pid);
            if (!(p.flags & PTF_ALIVE)) return true;
            u8 main_good = GOOD_STAPLE;
            fxl best_amt = 0;
            for (int g = 0; g < NUM_GOODS; ++g) if (p.cargo[g] > best_amt) { best_amt = p.cargo[g]; main_good = (u8)g; }
            SituationPredicate pred{0, pid, PF_PARTY_ARRIVED, CMP_EQ, FX_ONE};
            open_m4_situation(w, SK_CARAVAN_MISSING, sid, p.leader ? p.leader : ruler, ruler, 0,
                              pid, 0, 0, c.cause, 0, F(55, 100), main_good, pred);
            return true;
        }
        case SK_FEUD: {
            EntityId a = (EntityId)c.a[1], b = (EntityId)c.a[2];
            if (!w.person_alive(a) || !w.person_alive(b) || a == b) return true;
            EntityId peace = find_local_notable(w, sid, ROLE_PRIEST, a);
            w.set_opinion(w.person(a), b, (i16)std::min<i32>(w.opinion(w.person(a), b), -50), BOND_RIVAL);
            w.set_opinion(w.person(b), a, (i16)std::min<i32>(w.opinion(w.person(b), a), -50), BOND_RIVAL);
            SituationPredicate pred{0, a, PF_OPINION_PAIR, CMP_GE, 0};
            open_m4_situation(w, SK_FEUD, sid, a, b, peace, a, b, 0, c.cause, 0, F(35, 100), 0, pred);
            return true;
        }
        case SK_DEBT: {
            EntityId debtor = (EntityId)c.a[1], cred = (EntityId)c.a[2];
            if (!w.person_alive(debtor) || !w.person_alive(cred) || debtor == cred) return true;
            w.set_opinion(w.person(cred), debtor, w.opinion(w.person(cred), debtor), BOND_DEBT);
            SituationPredicate pred{0, debtor, PF_BOND_CLEARED, CMP_EQ, 0};
            open_m4_situation(w, SK_DEBT, sid, cred, debtor, 0, debtor, cred, 0, c.cause, 0, F(45, 100), 0, pred);
            return true;
        }
        case SK_MISSING: {
            EntityId mp = (EntityId)c.a[1], kin = (EntityId)c.a[2];
            if (!w.person_alive(mp)) return true;
            Person& p = w.person(mp);
            if (p.flags & (PF_PLAYER | PF_CAPTIVE)) return true;
            p.flags |= PF_CAPTIVE;
            p.location = 0;
            SituationPredicate pred{0, mp, PF_PERSON_HOME, CMP_EQ, FX_ONE};
            open_m4_situation(w, SK_MISSING, sid, kin ? kin : ruler, 0, 0, mp, 0, 0, c.cause, 0, F(50, 100), 0, pred);
            return true;
        }
        default: return true;
        }
    }

    case OP_SITUATION_TICK: {
        EntityId sit_id = c.target;
        if (!sit_id || id_type(sit_id) != T_SITUATION || id_serial(sit_id) == 0 || id_index(sit_id) >= w.situations.size()) return true;
        Situation& s = w.situation(sit_id);
        if (s.state != SS_OPEN || !is_m4_situation_kind(s.kind) || !valid_settlement(w, s.place)) return true;
        s.urgency = (fx)c.a[0];
        u8 stage = (u8)c.a[1];
        bool due_hit = c.a[2] != 0;
        Settlement& st = w.settlement(s.place);

        // One-time boil/crisis world effects.
        if (stage >= CS_BOIL && !(s.flags & SITF_BOIL_APPLIED)) {
            s.flags |= SITF_BOIL_APPLIED;
            if (s.kind == SK_CARAVAN_MISSING) {
                u8 g = s.subkind < NUM_GOODS ? (u8)s.subkind : (u8)GOOD_STAPLE;
                fx maxp = fx_mul(kGoodBase[g], w.P.price_band);
                st.price[g] = fx_min(maxp, fx_mul(st.price[g], F(115, 100)));
                st.price_smoothed[g] = fx_smooth(st.price_smoothed[g], st.price[g], F(25, 100));
            }
        }
        if (stage >= CS_CRISIS && !(s.flags & SITF_CRISIS_APPLIED)) {
            s.flags |= SITF_CRISIS_APPLIED;
            if (s.kind == SK_SHORTAGE) st.unrest = fx_min(FX_ONE, fx_add(st.unrest, F(5, 100)));
        }
        if (!due_hit) return true;

        // Clock reached due or strike!
        if (s.ladder == CL_RECURRING) {
            ++s.strikes;
            s.stakes = fx_min(FX_ONE, fx_add(s.stakes, F(15, 100)));
            EventId sev = 0;
            if (s.kind == SK_THREAT) {
                st.safety = fx_max(F(15, 100), fx_sub(st.safety, F(8, 100)));
                sev = w.emit(EK_THREAT_ESCALATED, s.place, {{s.place, AR_VICTIM}, {s.subjects[1], AR_AGENT}},
                             s.event, 0, s.stakes, F(25, 100), (i64)s.strikes, 0);
                if (lair_alive(w, s.subjects[1])) lair_raid(w, s.subjects[1], sev);
                // First strike may raid an unpenned settlement herd by 1 head.
                if (s.strikes == 1 && id_index(s.place) < w.settlement_animals.size()) {
                    const auto& herds = w.settlement_animals[id_index(s.place)];
                    for (EntityId aid : herds) {
                        const Animal& a = w.animal(aid);
                        if ((a.flags & AF_HERD) && !(a.flags & AF_PENNED) && a.count > 1) {
                            animal_reduce_count(w, aid, 1);
                            break;
                        }
                    }
                }
            } else if (s.kind == SK_FEUD) {
                EntityId a = s.subjects[0], b = s.subjects[1];
                if (w.person_alive(a) && w.person_alive(b)) {
                    w.set_opinion(w.person(a), b, (i16)std::max<i32>(-1000, w.opinion(w.person(a), b) - 50), BOND_RIVAL);
                    w.set_opinion(w.person(b), a, (i16)std::max<i32>(-1000, w.opinion(w.person(b), a) - 50), BOND_RIVAL);
                }
                sev = w.emit(EK_FEUD_ESCALATED, s.place, {{a, AR_AGENT}, {b, AR_VICTIM}},
                             s.event, 0, s.stakes, F(25, 100), (i64)s.strikes, 0);
            }
            if (s.strikes >= 3) {
                if (s.kind == SK_THREAT) w.settlement(s.place).safety = fx_min(w.settlement(s.place).safety, F(2, 10));
                close_m4_situation(w, sit_id, SS_FAILED, SO_FAILED, 0, sev, false);
            } else {
                Situation& sr = w.situation(sit_id);
                sr.clock_start = w.tick;
                sr.due = w.tick + compute_clock_span(w, sit_id, sr.kind, w.tick);
                sr.urgency = situation_clock(w, sr, w.tick).urgency;
            }
            return true;
        }

        // Standard ladder due -> failure consequences & closure.
        EventId fev = 0;
        if (s.kind == SK_SHORTAGE) {
            st.unrest = fx_min(FX_ONE, fx_add(st.unrest, F(1, 10)));
        } else if (s.kind == SK_DEBT) {
            EntityId debtor = s.subjects[0], cred = s.subjects[1];
            bool kind_cred = w.P.quests_moot_enabled && w.person_alive(cred) && w.person(cred).traits[T_KIND] >= 20;
            fev = w.emit(kind_cred ? EK_DEBT_FORGIVEN : EK_DEBT_COLLECTED, s.place,
                         {{cred, AR_AGENT}, {debtor, AR_TARGET}}, s.event, 0, s.stakes, F(2, 10));
            if (kind_cred) {
                close_m4_situation(w, sit_id, SS_MOOT, SO_MOOT, cred, fev, false);
                return true;
            }
        } else if (s.kind == SK_MISSING) {
            EntityId mp = s.subjects[0];
            fev = w.emit(EK_MISSING_PRESUMED_DEAD, s.place, {{mp, AR_VICTIM}, {s.wanting[0], AR_WITNESS}},
                         s.event, 0, s.stakes, F(25, 100));
        }
        close_m4_situation(w, sit_id, SS_FAILED, SO_FAILED, 0, fev, false);
        return true;
    }

    case OP_SITUATION_CLOSE: {
        EntityId sit_id = c.target;
        if (!sit_id || id_type(sit_id) != T_SITUATION || id_serial(sit_id) == 0 || id_index(sit_id) >= w.situations.size()) return true;
        const Situation& s = w.situation(sit_id);
        if (s.state != SS_OPEN || !is_m4_situation_kind(s.kind)) return true;
        u8 new_state = (u8)c.a[0];
        u8 outcome = (u8)c.a[1];
        i64 effect = c.a[2];
        EventId ev = 0;
        EntityId place = s.place;
        EntityId sub0 = s.subjects[0], sub1 = s.subjects[1];
        EventId open_ev = s.event;
        if (effect == 1 && valid_settlement(w, place)) {
            // Caravan recovered organically (moot rival / patrol).
            u8 g = s.subkind < NUM_GOODS ? (u8)s.subkind : (u8)GOOD_STAPLE;
            w.settlement(place).stock[g] += fxl_from_int(30);
            ev = w.emit(EK_CARAVAN_RECOVERED, place, {{place, AR_BENEFICIARY}, {sub0, AR_TARGET}},
                        open_ev, 0, FX_ONE, F(25, 100), g, 30);
        } else if (effect == 2 && valid_settlement(w, place)) {
            const bool den = lair_alive(w, sub1);           // the watch thinned the den out; the last beasts may be left
            if (den) lair_cull(w, sub1, lair_hunt_bag(w.settlement(place).garrison));
            w.settlement(place).safety = fx_min(FX_ONE, fx_add(w.settlement(place).safety, F(12, 100)));
            ev = w.emit(EK_SITE_CLEARED, place, {{place, AR_AGENT}, {den ? sub1 : sub0, AR_TARGET}},
                        open_ev, 0, FX_ONE, F(25, 100));
        } else if (effect == 3) {
            if (w.person_alive(sub0) && w.person_alive(sub1)) {
                w.set_opinion(w.person(sub0), sub1, (i16)std::max<i32>(w.opinion(w.person(sub0), sub1), 20));
                w.set_opinion(w.person(sub1), sub0, (i16)std::max<i32>(w.opinion(w.person(sub1), sub0), 20));
            }
            ev = w.emit(EK_RECONCILED, place, {{sub0, AR_AGENT}, {sub1, AR_TARGET}}, open_ev, 0, FX_ONE, F(2, 10));
        } else if (effect == 4) {
            ev = w.emit(EK_DEBT_FORGIVEN, place, {{sub1, AR_AGENT}, {sub0, AR_BENEFICIARY}}, open_ev, 0, FX_ONE, F(2, 10));
        }
        close_m4_situation(w, sit_id, new_state, outcome, 0, ev, false);
        return true;
    }
    default: return false;
    }
}

// A den's raid puts the town's need on the board, when no threat stands there already (lairs.cpp).
void open_lair_threat(World& w, EntityId sid, EntityId lair, EventId cause) {
    if (!valid_settlement(w, sid) || has_open_situation(w, sid, SK_THREAT)) return;
    const Settlement& s = w.settlement(sid);
    const EntityId guard = find_local_notable(w, sid, ROLE_GUARD);
    const EntityId ruler = s.owner && (w.faction(s.owner).flags & FF_ALIVE) ? w.faction(s.owner).leader : 0;
    if (!guard && !ruler) return;
    const fx stakes = fx_clamp(fx_add(F(4, 10), fx_sub(FX_ONE, s.safety)), F(3, 10), FX_ONE);
    SituationPredicate pred{0, sid, PF_SETTLEMENT_SAFETY, CMP_GE, F(80, 100)};
    open_m4_situation(w, SK_THREAT, sid, guard ? guard : ruler, 0, 0, s.site ? s.site : sid, lair, 0, cause, 0, stakes, 1, pred);
}

std::string situation_json(const World& w, const Situation& s) {
    SituationClockInfo ci = situation_clock(w, s, w.tick);
    std::vector<EventId> why = event_why_ids(w, s.close_event ? s.close_event : s.event, 12);
    std::string out;
    char buf[160];
    out += '{';
    std::snprintf(buf, sizeof buf, "\"id\":%llu,\"kind\":%u,\"kind_token\":", (unsigned long long)s.id, (unsigned)s.kind);
    out += buf; append_escaped(out, situation_kind_token(s.kind));
    std::snprintf(buf, sizeof buf, ",\"state\":%u,\"state_token\":", (unsigned)s.state);
    out += buf; append_escaped(out, situation_state_token(s.state));
    std::snprintf(buf, sizeof buf, ",\"place\":%llu,\"created\":%lld,\"clock_start\":%lld,\"due\":%lld",
                  (unsigned long long)s.place, (long long)s.created, (long long)s.clock_start, (long long)s.due);
    out += buf;
    std::snprintf(buf, sizeof buf, ",\"ladder\":%u,\"ladder_token\":", (unsigned)s.ladder);
    out += buf; append_escaped(out, clock_ladder_token(s.ladder));
    std::snprintf(buf, sizeof buf, ",\"clock_stage\":%u,\"clock_stage_token\":", (unsigned)ci.stage);
    out += buf; append_escaped(out, clock_stage_token(ci.stage));
    std::snprintf(buf, sizeof buf, ",\"days_remaining\":%lld,\"strikes\":%u,\"stakes\":",
                  (long long)ci.days_remaining, (unsigned)s.strikes);
    out += buf; append_fx4(out, s.stakes);
    out += ",\"urgency\":"; append_fx4(out, ci.urgency);
    out += ",\"wanting\":[";
    bool first = true;
    for (int k = 0; k < 3; ++k) if (s.wanting[k]) {
        if (!first) out += ',';
        first = false;
        std::snprintf(buf, sizeof buf, "%llu", (unsigned long long)s.wanting[k]);
        out += buf;
    }
    out += "],\"subjects\":[";
    first = true;
    for (int k = 0; k < 3; ++k) if (s.subjects[k]) {
        if (!first) out += ',';
        first = false;
        std::snprintf(buf, sizeof buf, "%llu", (unsigned long long)s.subjects[k]);
        out += buf;
    }
    std::snprintf(buf, sizeof buf, "],\"event\":%llu,\"close_event\":%llu,\"causes\":[%llu,%llu],\"why_ids\":[",
                  (unsigned long long)s.event, (unsigned long long)s.close_event,
                  (unsigned long long)s.causes[0], (unsigned long long)s.causes[1]);
    out += buf;
    for (size_t i = 0; i < why.size(); ++i) {
        if (i) out += ',';
        std::snprintf(buf, sizeof buf, "%llu", (unsigned long long)why[i]);
        out += buf;
    }
    out += "],\"player_linked\":";
    out += (event_worldline(w, s.close_event ? s.close_event : s.event, 12) ? "true" : "false");
    out += '}';
    return out;
}

std::string situations_json(const World& w, const std::vector<EntityId>& ids) {
    std::string out = "[";
    for (size_t i = 0; i < ids.size(); ++i) {
        if (i) out += ',';
        if (id_type(ids[i]) == T_SITUATION && id_index(ids[i]) < w.situations.size())
            out += situation_json(w, w.situation(ids[i]));
    }
    out += ']';
    return out;
}

} // namespace chr
