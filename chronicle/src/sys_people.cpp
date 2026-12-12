// People: notables (opinions, rumours, plots, marriages, births, upbringing) and household
// demography. M1 causal coupling (docs/M1_TRACK_S.md §4): a ruler's traits reach the world through
// opinion (continuous trait compatibility, Facts about the ruler's deeds), marriage choice,
// children's inheritance and upbringing; there is no injected randomness.
#include <algorithm>
#include "pipeline.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
constexpr fx tr(const Person& p, int t) { return FXR(p.traits[t], 100); }
bool faction_alive(const World& w, EntityId id) { return id && (w.faction(id).flags & FF_ALIVE); }
bool alive(const World& w, EntityId id) { return w.person_alive(id); }
// The row of a living person, or null (one id lookup instead of alive() + person()).
const Person* living_row(const World& w, EntityId id) {
    const Person* p = w.find_person(id);
    return p && (p->flags & PF_ALIVE) ? p : nullptr;
}

i32 compat(const Person& a, const Person& b) {                                  // §7.1, continuous (M1)
    static const i32 wt[NUM_TRAITS] = {1, 3, 3, 1, 1, 1, 1, 1};
    i32 c = 0;
    for (int t = 0; t < NUM_TRAITS; ++t) c += wt[t] * a.traits[t] * b.traits[t];
    return c / 400;
}
fx death_p(i64 age) {
    return age < 5 ? F(45, 1000) : age < 15 ? F(6, 1000) : age < 40 ? F(9, 1000) : age < 55 ? F(18, 1000)
         : age < 65 ? F(40, 1000) : age < 75 ? F(90, 1000) : age < 85 ? F(200, 1000) : F(400, 1000);
}
// Effective salience of a fact now: fades to nothing over 20 years.
i32 eff_salience(const World& w, const Fact& f) {
    i64 yrs = (w.tick - f.learned) / TICKS_PER_YEAR;
    if (yrs >= 20) return 0;
    return (i32)(f.salience * (20 - yrs) / 20);
}
// What a person's Facts say about `subject` (permille opinion contribution).
i32 facts_about(const World& w, const Person& p, EntityId subject) {
    i64 sum = 0;
    for (auto& f : p.facts) {
        if (f.subject != subject) continue;
        i64 v = (i64)f.valence * eff_salience(w, f) / 255;
        if (f.hops) v = v * 3 / 4;
        sum += v;
    }
    sum *= 3;
    return (i32)(sum < -450 ? -450 : (sum > 450 ? 450 : sum));
}
bool kin(const World& w, const Person& a, const Person& b) {
    if (a.parent == b.id || b.parent == a.id || (a.parent && a.parent == b.parent)) return true;
    const Rel* r = w.rel(a, b.id);
    return r && (r->bonds & BOND_KIN);
}
// Dynastic rank: ruler 3, heir 2, office 1, else 0.
i32 rank(const World& w, const Person& p) {
    if (p.liege && faction_alive(w, p.liege)) {
        const Faction& f = w.faction(p.liege);
        if (f.leader == p.id) return 3;
        if (f.heir == p.id) return 2;
    }
    return p.office ? 1 : 0;
}
fx plot_share(const World& w, const Situation& s) {
    EntityId f = s.subjects[0];
    u32 total = w.realm_population(f), held = 0;
    if (!total) return 0;
    std::vector<EntityId> provs, setts;
    w.each_living([&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.plot != s.id) return;
        if (p.office) provs.push_back(p.office); else setts.push_back(p.residence);
    });
    std::sort(provs.begin(), provs.end()); provs.erase(std::unique(provs.begin(), provs.end()), provs.end());
    std::sort(setts.begin(), setts.end()); setts.erase(std::unique(setts.begin(), setts.end()), setts.end());
    for (EntityId pv : provs) held += w.province_population(pv, f);
    for (EntityId st : setts) {
        const Settlement& x = w.settlement(st);
        if (x.owner == f && !std::binary_search(provs.begin(), provs.end(), x.province)) held += x.population;
    }
    return FXR(held, total);
}

// Yearly slot of a notable: marriage, births, upbringing, coming of age.
void yearly_life(Ctx& c, const Person& p) {
    const World& w = c.w;
    i64 age = w.age_years(p.birth_tick);
    if (p.role == ROLE_CHILD && age >= 16) c.emit(OP_UPBRING, p.id, 1);
    if (age < 18 && alive(w, p.parent)) c.emit(OP_UPBRING, p.id, 0);             // raised at the parent's side
    if (p.role == ROLE_CHILD || age < 18) return;
    // Marriage (DEM_Marriage): candidates are acquaintances, and for rulers and heirs the ruling
    // houses of other realms (marriage pacts). Choice weighs opinion, temperament and rank.
    if (!p.spouse && age <= 50) {
        RngCursor rm = c.rng(Stream::DEM_Marriage);
        std::vector<EntityId> cand;
        for (auto& r : p.rels) cand.push_back(r.to);
        i32 my_rank = rank(w, p);
        if (my_rank >= 2)
            for (auto& f : w.factions)
                if ((f.flags & FF_ALIVE) && f.id != p.liege) { if (f.heir) cand.push_back(f.heir); if (f.leader) cand.push_back(f.leader); }
        std::sort(cand.begin(), cand.end()); cand.erase(std::unique(cand.begin(), cand.end()), cand.end());
        EntityId best = 0; i32 bs = 150;
        for (EntityId q : cand) {
            if (!alive(w, q)) continue;
            const Person& o = w.person(q);
            if (o.spouse || o.sex == p.sex || o.role == ROLE_CHILD || !(o.flags & PF_NOTABLE)) continue;
            i64 oa = w.age_years(o.birth_tick);
            if (oa < 18 || oa > 50 || (oa > age ? oa - age : age - oa) > 15 || kin(w, p, o)) continue;
            i32 s = w.opinion(p, q) + compat(p, o) + rank(w, o) * 120;
            if (o.liege != p.liege && my_rank >= 2 && rank(w, o) >= 2) s += 150 + p.traits[T_AMBITIOUS];   // alliance
            s += fx_round(rm.bell(fx_from_int(60)));
            if (s > bs) { bs = s; best = q; }
        }
        if (best && rm.chance(F(6, 10))) c.emit(OP_MARRY, best);
    }
    // Births: dynastic couples only (ruler, heir or office holder), mother 16-42 (DEM_Birth).
    if (p.spouse && p.sex == 1 && age <= 42 && alive(w, p.spouse)) {
        const Person& sp = w.person(p.spouse);
        if (rank(w, p) + rank(w, sp) > 0) {
            RngCursor rb = c.rng(Stream::DEM_Birth);
            if (rb.chance(F(22, 100))) c.emit(OP_BIRTH, p.spouse);
        }
    }
}
} // namespace

// ---------------------------------------------------------------- P6 weekly: notables
// Perf only (S11 round 2). A notable's data was last touched a week ago, so one intent waits on a chain
// of cache misses: its row, its relation and fact arrays, the rumour partner's row and facts, the ruler's
// row. The intents of a run are independent, so the scheduler calls this first: it walks the run in
// stages and starts every notable's fetch of the same stage at once, so the misses overlap. It only
// reads, and the rumour partner comes from the same counter-based draw the intent makes (computing a
// draw consumes nothing), so results cannot change.
void warm_notable(const World& w, const EntityId* ids, size_t n, Tick tick) {
    constexpr size_t B = 48;
    const Person* row[B]; const Person* other[B]; EntityId to[B], lead[B];
    for (size_t base = 0; base < n; base += B) {
        const size_t m = n - base < B ? n - base : B;
        const EntityId* id = ids + base;
        for (size_t i = 0; i < m; ++i) w.prefetch_id(id[i]);
        for (size_t i = 0; i < m; ++i) {
            row[i] = w.find_person(id[i]);
            if (row[i]) World::prefetch_person(row[i]);
        }
        for (size_t i = 0; i < m; ++i) {
            const Person* p = row[i];
            if (!p) continue;
            World::prefetch_range(p->rels.data(), p->rels.size() * sizeof(Rel));
            World::prefetch_range(p->facts.data(), p->facts.size() * sizeof(Fact));
            if (p->liege && id_index(p->liege) < w.factions.size()) World::prefetch_range(&w.faction(p->liege), 128);
        }
        for (size_t i = 0; i < m; ++i) {
            const Person* p = row[i];
            to[i] = 0; lead[i] = 0;
            if (!p || !(p->flags & PF_ALIVE)) continue;
            if (p->role != ROLE_CHILD && !p->rels.empty()) {
                RngCursor rr(w.R, id[i], Stream::PPL_Rumour, (u64)tick);
                to[i] = p->rels[rr.below((u32)p->rels.size())].to;
                w.prefetch_id(to[i]);
            }
            if (p->liege && id_index(p->liege) < w.factions.size()) { lead[i] = w.faction(p->liege).leader; w.prefetch_id(lead[i]); }
        }
        for (size_t i = 0; i < m; ++i) {
            other[i] = to[i] ? w.find_person(to[i]) : nullptr;
            if (other[i]) World::prefetch_person(other[i]);
            if (const Person* l = lead[i] ? w.find_person(lead[i]) : nullptr) World::prefetch_person(l);
        }
        for (size_t i = 0; i < m; ++i)
            if (other[i]) World::prefetch_range(other[i]->facts.data(), other[i]->facts.size() * sizeof(Fact));
    }
}

void intent_notable(Ctx& c) {
    const World& w = c.w;
    const Person& p = w.person(c.issuer);
    if (!(p.flags & PF_ALIVE)) return;
    if ((c.tick % TICKS_PER_YEAR) / TICKS_PER_WEEK == (i64)((mix64(p.id) >> 8) % 60)) {
        const Province& pv = w.province(w.settlement(p.residence).province);
        bool plague = pv.plague_until > c.tick;
        RngCursor d = c.rng(Stream::DEM_NotableDeath);
        fx pd = fx_mul(death_p(w.age_years(p.birth_tick)), F(8, 10));
        if (plague) pd = fx_mul(pd, fx_from_int(3));
        if (d.chance(pd)) { c.emit(OP_PERSON_DIES, p.id, 0, 0, 0, 0, plague ? pv.plague_event : 0); return; }
        yearly_life(c, p);
    }
    if (p.role == ROLE_CHILD) return;
    // Rumours (PPL_Rumour): tell one acquaintance the most salient thing they have not heard.
    RngCursor rr = c.rng(Stream::PPL_Rumour), ro = c.rng(Stream::PPL_Opinion);
    if (!p.rels.empty()) {
        const Rel& r = p.rels[rr.below((u32)p.rels.size())];
        if (const Person* op = living_row(w, r.to)) {
            const Person& o = *op;
            const Fact* best = nullptr; i32 bs = 0;
            // "Has o heard it?" is asked only of a fact that would beat the best so far (perf, S11 round 2;
            // it was a merge walk over both lists for every fact). Event ids are unique in a list, so the
            // membership test is the one the merge made.
            for (auto& f : p.facts) {
                const i32 s = eff_salience(w, f);
                if (s <= bs) continue;
                bool heard = false;
                for (auto& g : o.facts) if (g.event == f.event) { heard = true; break; }
                if (!heard) { bs = s; best = &f; }
            }
            if (best && rr.chance(F(6, 10))) {
                // The applier reads the event row (learn: valence and subject); events are old and cold, so
                // start that fetch now (perf only, S11 round 2).
                if (id_index(best->event) < w.events.size()) World::prefetch_range(&w.events[id_index(best->event)], sizeof(Event));
                c.emit(OP_SHARE_FACT, o.id, (i64)best->event, bs * 3 / 4);
            }
            if (!(r.bonds & BOND_LIEGE)) {                       // acquaintances drift by temperament
                i32 tgt = compat(p, o) + ((p.plot && p.plot == o.plot) ? 200 : 0) + ((r.bonds & (BOND_KIN | BOND_SPOUSE)) ? 300 : 0);
                i32 nop = r.opinion + (tgt - r.opinion) / 25 + fx_round(ro.bell(fx_from_int(10)));
                c.emit(OP_SET_OPINION, o.id, std::clamp(nop, -1000, 1000));
            }
        }
    }
    if (!p.liege || !faction_alive(w, p.liege)) return;
    const Faction& f = w.faction(p.liege);
    if (!f.leader || f.leader == p.id) return;
    const Person& r = w.person(f.leader);
    RngCursor rd = c.rng(Stream::PPL_Decision), rp = c.rng(Stream::POL_Plot);
    i32 op = w.opinion(p, r.id);
    i32 target = compat(p, r) + fx_round(fx_mul(fx_sub(f.legitimacy, F(1, 2)), fx_from_int(600)))
               + fx_round(fx_mul(fx_sub(f.cohesion, F(1, 2)), fx_from_int(500))) + p.traits[T_LOYAL] * 2 - (p.plot ? 100 : 0)
               + facts_about(w, p, r.id) + (p.office ? 60 : 0);
    if (p.spouse == r.id || p.parent == r.id || r.parent == p.id) target += 400;
    target = std::clamp(target, -1000, 1000);
    fx rate = fx_mul(F(8, 100), fx_add(FX_ONE, fx_max(0, tr(p, T_HOT))));
    i32 nop = op + fx_round(fx_mul(fx_from_int(target - op), rate)) + fx_round(ro.bell(fx_from_int(15)));
    nop = std::clamp(nop, -1000, 1000);
    c.emit(OP_SET_OPINION, r.id, nop);

    fx o = FXR(nop, 1000), coh = f.cohesion;
    // The decision noise is drawn only where a branch below uses it (perf, S11 round 3). PPL_Decision has no
    // other draw in this intent and draws are counter-based, so skipping an unused draw changes nothing.
    auto noise = [&]() { return fx_mul(rd.bell(F(15, 100)), fx_add(FX_ONE, fx_max(0, tr(p, T_HOT)))); };
    if (!p.plot) {
        if (!f.plot) {
            if (p.office && p.role != ROLE_HEIR && p.spouse != r.id && p.parent != r.id) {
                fx u = fx_mul(F(-12, 10), o);
                u = fx_add(u, fx_mul(F(6, 10), tr(p, T_AMBITIOUS)));
                u = fx_sub(u, fx_mul(F(5, 10), tr(p, T_LOYAL)));
                u = fx_add(u, fx_mul(F(3, 10), tr(p, T_BOLD)));
                u = fx_sub(u, fx_mul(F(8, 10), coh));
                u = fx_sub(fx_add(u, noise()), F(25, 100));
                if (u > 0 && rp.chance(F(3, 10))) c.emit(OP_FORM_PLOT, f.id);
            }
        } else {
            // Recruitment runs along relationship edges: the leader or a friend must be known.
            const Situation& s = w.situation(f.plot);
            const Rel* lr = w.rel(p, s.wanting[0]);
            i32 friends = 0;
            for (auto& e : p.rels) if (e.opinion > 200) { const Person* q = living_row(w, e.to); if (q && q->plot == s.id) ++friends; }
            if (!lr && !friends && !p.office) return;                  // office holders are reached by letter at court
            fx ol = FXR(lr ? lr->opinion : 0, 1000);
            fx u = fx_mul(-FX_ONE, o);
            u = fx_add(u, fx_mul(F(1, 2), ol));
            u = fx_sub(u, fx_mul(F(1, 2), tr(p, T_LOYAL)));
            u = fx_add(u, fx_mul(F(3, 10), tr(p, T_AMBITIOUS)));
            u = fx_sub(u, fx_mul(F(6, 10), coh));
            u = fx_add(u, fx_mul(F(1, 10), fx_from_int(friends > 3 ? 3 : friends)));
            u = fx_sub(fx_add(u, noise()), F(15, 100));
            if (p.office) u = fx_add(u, F(1, 10));
            if (p.spouse == r.id || p.parent == r.id) u = fx_sub(u, FX_ONE);
            if (u > 0 && rp.chance(F(1, 2))) c.emit(OP_JOIN_PLOT, f.plot);
        }
        return;
    }
    const Situation& s = w.situation(p.plot);
    if (s.wanting[0] == p.id) {
        fx share = plot_share(w, s);
        fx need = fx_sub(fx_add(F(10, 100), fx_mul(F(45, 100), coh)), fx_mul(F(5, 100), tr(p, T_BOLD)));
        if (share >= need) { c.emit(OP_DECLARE_REVOLT, s.id); return; }
        fx u = fx_mul(F(-12, 10), o);
        u = fx_add(u, fx_mul(F(6, 10), tr(p, T_AMBITIOUS)));
        u = fx_sub(u, fx_mul(F(5, 10), tr(p, T_LOYAL)));
        u = fx_add(fx_sub(u, fx_mul(F(8, 10), coh)), noise());
        if (u < F(-45, 100)) c.emit(OP_LEAVE_PLOT, s.id);
    } else {
        fx u = fx_mul(-FX_ONE, o);
        u = fx_sub(u, fx_mul(F(1, 2), tr(p, T_LOYAL)));
        u = fx_add(u, fx_mul(F(3, 10), tr(p, T_AMBITIOUS)));
        u = fx_add(fx_sub(u, fx_mul(F(6, 10), coh)), noise());
        if (u < F(-4, 10)) c.emit(OP_LEAVE_PLOT, s.id);
    }
}

// ---------------------------------------------------------------- P8 yearly: demography
static const TagId kRoleOfGood[NUM_GOODS] = {ROLE_FARMER, ROLE_HERDER, ROLE_LABORER, ROLE_LABORER, ROLE_MINER, ROLE_ARTISAN, ROLE_ARTISAN, ROLE_ARTISAN};
TagId role_of_good(u8 g) { return g < NUM_GOODS ? kRoleOfGood[g] : (TagId)ROLE_LABORER; }

void intent_demography(Ctx& c) {
    const World& w = c.w;
    const Settlement& s = w.settlement(c.issuer);
    const Province& pv = w.province(s.province);
    bool plague = pv.plague_until > c.tick;
    fx fs = s.food_security;
    fx mort = fx_add(FX_ONE, fx_mul(fx_from_int(4), fx_max(0, fx_sub(F(1, 2), fs))));   // hunger kills below half a month
    if (plague) mort = fx_mul(mort, fx_from_int(4));
    fx birth_p = fx_mul(fx_mul(F(24, 100), fx_add(F(35, 100), fx_mul(F(65, 100), fs))), w.P.growth_rate);
    // Split-off households take the most rewarding trade here: price over base, times local yield.
    u8 need_good = GOOD_STAPLE; fx bestv = 0;
    for (u8 g = 0; g < NUM_GOODS; ++g) {
        fx v = fx_mul(fx_div(s.price_smoothed[g], kGoodBase[g]), s.yield[g]);
        if (g == GOOD_STAPLE) v = fx_mul(v, F(13, 10));                         // the fields always need hands
        if (s.workers[g] >= s.land[g]) v = v / 4;                               // no land left: a quarter yield
        if (g == GOOD_TOOL || g == GOOD_LUXURY)                                  // a smithy needs iron to work
            v = fx_mul(v, fx_clamp(fx_ratio(s.stock[GOOD_METAL], s.demand[GOOD_METAL] + FX_ONE), 0, FX_ONE));
        if (v > bestv) { bestv = v; need_good = g; }
    }
    fx ruin = s.households.empty() ? 0 : FXR(s.ruined, (i64)s.households.size());
    for (size_t hi = 0; hi < s.households.size(); ++hi) {
        w.prefetch_household_ahead(s.households, hi);
        const EntityId hid = s.households[hi];
        const Household& h = w.household(hid);
        const u64 heh = rng_entity(w.R, hid);           // the household's prefix, shared by its three cursors (same bits)
        RngCursor d(w.R, hid, heh, Stream::DEM_Death, (u64)c.tick), b(w.R, hid, heh, Stream::DEM_Birth, (u64)c.tick),
                  m(w.R, hid, heh, Stream::DEM_Migration, (u64)c.tick);
        u32 dmask = 0, survivors = 0; bool fem = false, male = false, promoted = false;
        for (u32 i = 0; i < h.members.size(); ++i) {
            i64 age = (c.tick - h.members[i].birth_tick) / TICKS_PER_YEAR;
            if (h.members[i].promoted_id) { promoted = true; ++survivors; continue; }   // lives as a Person row
            if (d.chance(fx_mul(death_p(age), mort))) { dmask |= 1u << i; continue; }
            ++survivors;
            if (h.members[i].sex == 1 && age >= 16 && age <= 45) fem = true;
            if (h.members[i].sex == 0 && age >= 16 && age <= 65) male = true;
        }
        u32 births = 0, sexbits = 0;
        if (fem && male && survivors < MAX_MEMBERS && b.chance(birth_p)) {
            births = 1; sexbits = b.below(2);
            if (b.unit() < F(2, 100) && survivors + 2 <= MAX_MEMBERS) { births = 2; sexbits |= b.below(2) << 1; }
        }
        u32 smask = 0;
        if (survivors + births >= 8) {
            u32 moved = 0;
            for (u32 i = 1; i < h.members.size() && moved < 3; ++i) {
                if ((dmask & (1u << i)) || h.members[i].promoted_id) continue;
                i64 age = (c.tick - h.members[i].birth_tick) / TICKS_PER_YEAR;
                if (age >= 16 && age <= 30) { smask |= 1u << i; ++moved; }
            }
        }
        if (dmask || births || smask) c.emit(OP_HOUSEHOLD_YEAR, hid, dmask, births | (sexbits << 8), smask, need_good);
        bool push = fs < F(35, 100) || ruin > F(3, 10);
        if (push && !promoted && survivors > 0 && m.chance(F(15, 100))) {
            i32 best = -1;
            for (u32 j : w.routes[id_index(s.id)]) {
                const Settlement& t = w.settlements[j];
                if (t.food_security <= fx_add(fs, F(2, 10)) && ruin <= F(3, 10)) continue;
                if (best < 0 || t.food_security > w.settlements[(size_t)best].food_security) best = (i32)j;
            }
            if (best >= 0) c.emit(OP_MIGRATE, hid, (i64)w.settlements[(size_t)best].id);
        }
    }
    u32 t = settlement_tier_for_pop(s.population), mt = (u32)fx_floor(w.P.max_tier);
    if (t > mt) t = mt;
    if (t != s.tier) c.emit(OP_SET_TIER, s.id, t);
}

// ---------------------------------------------------------------- appliers
bool apply_people(World& w, const Command& c, const i64* ext) {
    (void)ext;
    switch (c.op) {
    case OP_MARRY: {
        EntityId a = c.issuer, b = c.target;
        if (!alive(w, a) || !alive(w, b) || a == b) return true;
        if (w.person(a).spouse || w.person(b).spouse) return true;
        Person& pa = w.person(a);
        pa.spouse = b;
        w.set_opinion(pa, b, (i16)std::max<i32>(w.opinion(pa, b), 300), BOND_SPOUSE);
        Person& pb = w.person(b);
        pb.spouse = a;
        w.set_opinion(pb, a, (i16)std::max<i32>(w.opinion(pb, a), 300), BOND_SPOUSE);
        i32 ra = rank(w, w.person(a)), rb = rank(w, w.person(b));
        EntityId fa = w.person(a).liege, fb = w.person(b).liege;
        // The lower-ranked spouse joins the other's household and court (heirs and rulers stay).
        EntityId mover = ra < rb ? a : (rb < ra ? b : (ra >= 2 ? 0 : b)), host = mover == a ? b : a;
        if (mover) {
            Person& m = w.person(mover);
            const Person& h = w.person(host);
            EntityId office = m.office;
            m.residence = h.residence; m.location = h.residence; m.plot = 0;
            if (m.liege != h.liege) { m.liege = h.liege; m.office = 0; if (office) w.appoint_governor(office, 0); }
        }
        fx imp = (ra >= 2 || rb >= 2) ? F(35, 100) : F(1, 10);
        EventId ev = w.emit(EK_MARRIED, w.person(host ? host : a).residence, {{a, AR_AGENT}, {b, AR_TARGET}}, 0, 0, FX_ONE, imp);
        if (fa && fb && fa != fb && ra >= 2 && rb >= 2 && faction_alive(w, fa) && faction_alive(w, fb) && !w.pacted(fa, fb)) {
            auto add = [&](EntityId x, EntityId y) {
                auto& v = w.faction(x).treaties;
                War t{y, TK_MARRIAGE_PACT, w.tick, ev};
                v.insert(std::lower_bound(v.begin(), v.end(), t, [](const War& p, const War& q) { return p.other < q.other; }), t);
            };
            add(fa, fb); add(fb, fa);
            EventId pe = w.emit(EK_MARRIAGE_PACT, w.faction(fa).capital, {{fa, AR_AGENT}, {fb, AR_AGENT}, {a, AR_INSTRUMENT}, {b, AR_INSTRUMENT}},
                                ev, 0, FX_ONE, F(6, 10));
            w.witness(pe);
        }
        return true;
    }
    case OP_BIRTH: {
        EntityId mo = c.issuer, fa = c.target;
        if (!alive(w, mo) || !alive(w, fa) || w.person(mo).spouse != fa) return true;
        i32 rm = rank(w, w.person(mo)), rf = rank(w, w.person(fa));
        EntityId dyn = rf >= rm ? fa : mo, other = dyn == fa ? mo : fa;      // raised in the higher house
        EntityId liege = w.person(dyn).liege, home = w.person(dyn).residence;
        EntityId kid = w.spawn_person(home, liege, ROLE_CHILD, dyn, w.tick, other);
        bool royal = liege && faction_alive(w, liege) && w.faction(liege).leader == dyn;
        w.emit(EK_BIRTH, home, {{kid, AR_BENEFICIARY}, {dyn, AR_AGENT}, {other, AR_AGENT}}, 0, 0, FX_ONE, royal ? F(3, 10) : F(5, 100));
        if (royal) {                                                    // primogeniture: the ruler's own line first
            Faction& f = w.faction(liege);
            if (!f.heir || !alive(w, f.heir) || w.person(f.heir).parent != dyn) {
                if (f.heir && alive(w, f.heir) && w.person(f.heir).role == ROLE_HEIR) w.person(f.heir).role = ROLE_NOBLE;
                f.heir = kid;
            }
        }
        return true;
    }
    case OP_SHARE_FACT: {
        EntityId to = c.target;
        EventId ev = (EventId)c.a[0];
        Person* op = w.find_person(to);
        if (!op || !(op->flags & PF_ALIVE) || !ev || id_index(ev) >= w.events.size()) return true;
        Person& o = *op;
        u8 hops = 1;
        if (const Person* from = living_row(w, c.issuer))
            for (auto& f : from->facts) if (f.event == ev) { hops = (u8)std::min(250, f.hops + 1); break; }
        w.learn(o, w.event(ev), hops, (u8)std::clamp<i64>(c.a[1], 0, 255));
        return true;
    }
    case OP_UPBRING: {
        if (!alive(w, c.issuer)) return true;
        Person& p = w.person(c.issuer);
        if (c.a[0] == 1) {
            if (p.role != ROLE_CHILD) return true;
            bool heir = p.liege && faction_alive(w, p.liege) && w.faction(p.liege).heir == p.id;
            p.role = heir ? ROLE_HEIR : ROLE_NOBLE;
            return true;
        }
        if (!alive(w, p.parent)) return true;
        const Person& par = w.person(p.parent);
        i8 pt[NUM_TRAITS];
        for (int t = 0; t < NUM_TRAITS; ++t) pt[t] = par.traits[t];
        Person& q = w.person(c.issuer);
        for (int t = 0; t < NUM_TRAITS; ++t) q.traits[t] = (i8)(q.traits[t] + (pt[t] - q.traits[t]) / 6);
        return true;
    }
    case OP_PROMOTE: {                                                  // journaled (§11.2) or system-issued
        EntityId hid = c.target;
        if (id_index(hid) >= w.households.size() || !(w.household(hid).flags & HF_ALIVE)) return true;
        EntityId owner = w.settlement(w.household(hid).settlement).owner;
        w.promote_member(hid, (u32)c.a[0], c.a[1] ? (TagId)c.a[1] : w.household(hid).role, owner, 0);
        return true;
    }
    default: return false;
    }
}
} // namespace chr
