// Somebody is tried for having spoken for a hungry town (SIM_CONTRACT §20.30; cloud PR, 2026-12-31, by the lead's word). economy.model=living.
// A town rose for bread (§20.27) and went home unheard, or broke its granary open, or was driven off by the watch. A ruler with a hard heart then
// wants whoever spoke for it: the day after it is cried that he stands before the bench in five days. Until then he may be spoken for or against.
// Left alone the ruler's own judge has the last word: by what was done and what kind of man the ruler is, no draw. He is let go, or fined, or sent
// away to another town, where he lives on and thinks what he thinks. Nobody hangs for bread.
#include "pipeline.h"
#include "sim_time.h"
#include "world.h"
#include <algorithm>

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
constexpr i64 kTrialAfter = 5;            // days from the call to the bench
constexpr i32 kHardHeart = 10;            // a ruler no kinder than this has him brought
constexpr i32 kFined = 53, kSentAway = 70;   // what it weighs against him, of a hundred
constexpr i32 kGrudge = 150, kSaved = 200, kTownMinds = 40, kCrownMinds = 40;

const Event* last_trial(const World& w, EntityId town, Tick from) {
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick >= from; --i) if (w.events[i - 1].kind == EK_TRIAL && w.events[i - 1].place == town) return &w.events[i - 1];
    return nullptr;
}
// The nearest other town with people and no host before it: outside the realm if there is one within twice as far as the nearest inside.
EntityId where_to(const World& w, const Settlement& s) {
    EntityId in = 0, out = 0; i64 di = 0, dout = 0;
    for (const Settlement& o : w.settlements) {
        if (o.id == s.id || o.population < 150 || o.besieger) continue;
        const i64 d = ((i64)o.x - s.x) * ((i64)o.x - s.x) + ((i64)o.z - s.z) * ((i64)o.z - s.z);
        EntityId& best = o.owner == s.owner ? in : out; i64& at = o.owner == s.owner ? di : dout;
        if (!best || d < at) { best = o.id; at = d; }
    }
    return out && (!in || dout <= di * 4) ? out : in;
}
void judge(World& w, const Event& called, u16 step, EntityId helper, i64 paid, u8 side) {
    const EntityId town = called.place, who = called.actors[0].id, ruler = called.actors[1].id, fid = called.actors[2].id;
    const EventId cause = called.id;
    Settlement& s = w.settlement(town);
    Person& p = w.person(who);
    const bool crown = fid && (w.faction(fid).flags & FF_ALIVE);
    i64 to = 0;
    if (step == TRIAL_SENT_AWAY) {
        to = (i64)where_to(w, s);
        if (!to) step = TRIAL_FINED;
        else {
            const EntityId liege = w.settlement((EntityId)to).owner;
            w.set_person_residence(p, (EntityId)to); p.location = (EntityId)to;
            w.set_person_liege(p, liege);
        }
    }
    if (ruler && w.person_exists(ruler)) w.set_opinion(p, ruler, (i16)std::max<i32>(-1000, w.opinion(p, ruler) - (step == TRIAL_LET_GO ? kGrudge / 3 : kGrudge)));
    s.unrest = fx_clamp(fx_add(s.unrest, step == TRIAL_SENT_AWAY ? F(6, 100) : step == TRIAL_FINED ? F(2, 100) : -F(4, 100)), 0, FX_ONE);
    if (helper) {
        const i32 by = side == TSIDE_AGAINST ? -1 : 1;
        w.set_opinion(p, helper, (i16)std::clamp<i32>(w.opinion(p, helper) + by * kSaved, -1000, 1000));
        if (crown) {
            if (paid > 0) w.faction(fid).treasury += fxl_from_int(paid) / w.P.tax_cp_per_coin;
            w.each_faction_living(fid, [&](Person& q) {
                if (q.id == helper || q.id == who) return;
                const bool officer = q.id == ruler || q.office || q.role == ROLE_RULER || q.role == ROLE_HEIR;
                const i32 m = officer ? (side == TSIDE_PAID ? 0 : -by * kCrownMinds) : q.residence == town ? by * kTownMinds : 0;
                if (m) w.set_opinion(q, helper, (i16)std::clamp<i32>(w.opinion(q, helper) + m, -1000, 1000));
            });
            ++w.faction_gen;
        }
    }
    const EventId ev = w.emit(EK_TRIAL, town, {{who, AR_VICTIM}, {ruler, AR_AGENT}, {fid, AR_TARGET}, {helper, AR_WITNESS}}, cause, 0, FX_ONE, F(30, 100), to, side,
                              helper ? EF_PLAYER : 0, helper ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = step;
    w.witness(ev);
}
} // namespace

const char* trial_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_town", "bad_verdict", "bad_side", "bad_amount", "no_trial", "not_today"};
    return r < TX_COUNT ? n[r] : "unknown";
}

// Who speaks for the town that rose with `rose`: one of its grown people, by the rising's own number. {household, member}, {0, 0} when there is nobody.
std::pair<EntityId, u32> riot_voice(const World& w, EntityId town, EventId rose, Tick at) {
    std::pair<EntityId, u32> best{0, 0}; u64 least = ~0ull;
    for (EntityId hid : w.settlement(town).households) {
        const Household& h = w.household(hid);
        if (!(h.flags & HF_ALIVE)) continue;
        for (u32 i = 0; i < h.members.size(); ++i) {
            const Tick age = at - h.members[i].birth_tick;
            if (h.members[i].promoted_id || age < 25 * TICKS_PER_YEAR || age >= 60 * TICKS_PER_YEAR) continue;
            const u64 k = mix64(mix64(hid ^ (u64)h.members[i].birth_tick) ^ (rose + h.members[i].twin_index));
            if (k < least) { least = k; best = {hid, i}; }
        }
    }
    return best;
}

i32 trial_weight(const World& w, const Event& called) {
    const EntityId ruler = called.actors[1].id;
    const i8 none[NUM_TRAITS] = {};
    const i8* t = ruler && w.person_exists(ruler) ? w.person(ruler).traits : none;      // a cruel man and a hot one weigh it heavier, an honest one asks what he did
    const u16 how = (u16)called.payload[1];
    return std::clamp<i32>(50 + (how == RIOT_OPENED ? 25 : how == RIOT_CLEARED ? 10 : 0) - t[T_KIND] / 2 - t[T_HONEST] / 4 + t[T_HOT] / 4, 0, 100);
}

TrialState trial_state(const World& w, EntityId town) {
    TrialState st;
    if (id_type(town) != T_SETTLEMENT || id_serial(town) == 0 || id_index(town) >= w.settlements.size()) return st;
    const Event* e = last_trial(w, town, w.tick - (kTrialAfter + 2) * TICKS_PER_DAY);
    if (!e || e->subkind != TRIAL_CALLED) return st;
    st.called = e->id; st.who = e->actors[0].id; st.ruler = e->actors[1].id; st.day = e->payload[0]; st.how = (u16)e->payload[1]; st.weight = trial_weight(w, *e);
    return st;
}

void trial_day(World& w, Tick t) {
    const i64 today = t / TICKS_PER_DAY;
    std::vector<EventId> due, wanted;
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick > t - (kTrialAfter + 3) * TICKS_PER_DAY; --i) {
        const Event& e = w.events[i - 1];
        if (e.kind == EK_TRIAL && e.subkind == TRIAL_CALLED && today > e.payload[0]) due.push_back(e.id);               // the day after: nobody else has ended it
        if (e.kind == EK_RIOT && (e.subkind == RIOT_UNHEARD || e.subkind == RIOT_OPENED || e.subkind == RIOT_CLEARED) && today - e.tick / TICKS_PER_DAY == 1) wanted.push_back(e.id);
    }
    for (EventId id : due) {
        const Event c = w.event(id);
        const Event* last = last_trial(w, c.place, c.tick);
        if (!last || last->id != id) continue;                          // judged already
        if (!w.person_exists(c.actors[0].id) || !(w.person(c.actors[0].id).flags & PF_ALIVE)) continue;                // he died before it
        const i32 g = trial_weight(w, c);
        judge(w, c, g >= kSentAway ? TRIAL_SENT_AWAY : g >= kFined ? TRIAL_FINED : TRIAL_LET_GO, 0, 0, TSIDE_NONE);
    }
    for (EventId id : wanted) {
        const Event e = w.event(id);
        const Settlement& s = w.settlement(e.place);
        const EntityId fid = s.owner;
        if (!fid || !(w.faction(fid).flags & FF_ALIVE) || !w.faction(fid).leader || s.besieger || !s.population) continue;
        const EntityId ruler = w.faction(fid).leader;
        if (w.is_player(ruler) || w.person(ruler).traits[T_KIND] > kHardHeart || last_trial(w, e.place, e.tick)) continue;
        const EventId rose = e.causes[0];
        const auto [hid, mi] = riot_voice(w, e.place, rose, w.event(rose).tick);
        const EntityId who = hid ? w.promote_member(hid, mi, w.household(hid).role, fid, id) : 0;
        if (!who) continue;
        w.person(who).flags &= ~(u32)PF_NOTABLE; w.remove_notable_slot(who);        // a name and a face, no hand in the realm's affairs: he neither plots nor is given an office
        const EventId ev = w.emit(EK_TRIAL, e.place, {{who, AR_VICTIM}, {ruler, AR_AGENT}, {fid, AR_TARGET}}, id, 0, FX_ONE, F(35, 100), today + kTrialAfter, e.subkind);
        w.events.back().subkind = TRIAL_CALLED;
        w.witness(ev);
    }
}

TrialReject trial_check(const World& w, EntityId actor, EntityId town, i64 verdict, i64 side, i64 amount) {
    if (!w.is_player(actor) || !(w.person(actor).flags & PF_ALIVE)) return TX_NO_ACTOR;
    if (id_type(town) != T_SETTLEMENT || id_serial(town) == 0 || id_index(town) >= w.settlements.size()) return TX_BAD_TOWN;
    if (verdict < TRIAL_LET_GO || verdict > TRIAL_SENT_AWAY) return TX_BAD_VERDICT;
    if (side < TSIDE_FOR || side > TSIDE_PAID || (side == TSIDE_PAID && verdict != TRIAL_FINED)) return TX_BAD_SIDE;
    if (amount < 0 || amount > 100000000 || (amount && side != TSIDE_PAID) || (!amount && side == TSIDE_PAID)) return TX_BAD_AMOUNT;
    const TrialState st = trial_state(w, town);
    if (!st.called || !w.person_exists(st.who) || !(w.person(st.who).flags & PF_ALIVE)) return TX_NO_TRIAL;
    return side == TSIDE_PAID || w.tick / TICKS_PER_DAY == st.day ? TX_OK : TX_NOT_TODAY;       // a fine is taken on any day before
}
void apply_player_trial(World& w, const Command& c) {
    const i64 verdict = c.a[0], side = c.a[1], amount = c.a[2];
    const TrialReject no = trial_check(w, c.issuer, c.target, verdict, side, amount);
    if (no != TX_OK) {
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
        w.diagnostics.push_back(c.seq); w.diagnostics.push_back(800 + (i64)no);
        return;
    }
    const Event called = w.event(trial_state(w, c.target).called);
    judge(w, called, (u16)verdict, c.issuer, amount, (u8)side);
}
} // namespace chr
