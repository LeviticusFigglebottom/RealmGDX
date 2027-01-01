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
inline i32 eff_salience(Tick tick, const Fact& f) {
    const Tick diff = tick - f.learned;
    if (diff >= 20 * TICKS_PER_YEAR) return 0;
    if (diff >= 0) {
        const u32 yrs = (u32)((u64)diff / (u64)TICKS_PER_YEAR);
        return (i32)(((u32)f.salience * (20u - yrs)) / 20u);
    }
    const i64 yrs = diff / TICKS_PER_YEAR;
    return (i32)(f.salience * (20 - yrs) / 20);
}
i32 eff_salience(const World& w, const Fact& f) { return eff_salience(w.tick, f); }
// What a person's Facts say about `subject` (permille opinion contribution).
inline i32 facts_about(Tick tick, const Person& p, EntityId subject) {
    if (p.facts.empty()) return 0;
    i64 sum = 0;
    for (const auto& f : p.facts) {
        if (f.subject != subject) continue;
        i64 v = (i64)f.valence * eff_salience(tick, f) / 255;
        if (f.hops) v = v * 3 / 4;
        sum += v;
    }
    sum *= 3;
    return (i32)(sum < -450 ? -450 : (sum > 450 ? 450 : sum));
}
i32 facts_about(const World& w, const Person& p, EntityId subject) { return facts_about(w.tick, p, subject); }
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
// Free cities and other realms of one town (politics.model living; cloud U, SPEC_LEDGER S03): they have few governors or none, so where
// the seat is elected or the realm is one town its nobles and officials may plot too; with no land to break away with, for the seat itself (OP_STRIKE).
bool one_town(const World& w, EntityId f) { return w.P.politics_living && w.faction(f).settlements.size() == 1; }
// Where the seat is elected it might be anybody's: a content realm holds an ambitious man back half as much as one with a born heir.
fx seat_lure(const World& w, const Person& p, fx coh) {
    if (!w.P.politics_living || w.faction(p.liege).succession_law != SUCC_ELECTIVE) return 0;
    return fx_add(fx_mul(F(4, 10), coh), fx_mul(F(4, 10), fx_max(0, tr(p, T_AMBITIOUS))));
}
bool may_plot(const World& w, const Person& p) { return p.office || ((p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL) && w.P.politics_living && p.liege &&
                                                                          (one_town(w, p.liege) || w.faction(p.liege).succession_law == SUCC_ELECTIVE)); }
// §20.22. How much of a grudge turns to plotting: a wrong of full weight, fresh, outweighs a content realm and a ruler well thought of.
constexpr fx kGrudgePlots = FXR(18, 10);
fx grudge_push(const Person& p, const GrudgeView& g, fx coh) {
    if (!g.kind) return 0;
    const fx x = fx_mul(kGrudgePlots, g.weight);
    if (g.kind != GR_PASSED_OVER) return x;
    return fx_add(x, fx_mul(g.weight, fx_add(fx_mul(F(4, 10), coh), fx_mul(F(4, 10), fx_max(0, tr(p, T_AMBITIOUS))))));   // the better the realm, the more was taken from him
}
// Whoever has a wrong of his own to right may plot without an office: the late ruler's blood, a house put out of its lands.
bool may_avenge(const Person& p, const GrudgeView& g) { return g.kind && p.role != ROLE_CHILD && p.role != ROLE_RULER && !(p.flags & PF_PLAYER); }
// A plot begun for a wrong has a cause that others can take up (its kind stands on the event it began with).
constexpr fx kRally = FXR(3, 10);
fx rally(const World& w, const Situation& s) { return s.event && w.event(s.event).kind == EK_PLOT_FORMED && w.event(s.event).payload[0] && !w.is_player(s.wanting[0]) ? kRally : 0; }
fx plot_share(const World& w, const Situation& s) {
    EntityId f = s.subjects[0];
    u32 total = w.realm_population(f), held = 0;
    if (!total) return 0;
    std::vector<EntityId> provs, setts;
    w.each_faction_living(f, [&](const Person& p) {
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
    const i64 age = (c.tick - p.birth_tick) / TICKS_PER_YEAR;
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
            i64 oa = (c.tick - o.birth_tick) / TICKS_PER_YEAR;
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

const char* grudge_token(u8 g) {
    static const char* n[] = {"none", "passed_over", "office_lost", "taxes", "kin_hanged", "town_lost"};
    return g < GR_COUNT ? n[g] : "none";
}
// The heaviest wrong of his own house a person holds against his ruler (§20.22): read from what he remembers, so it fades as memory does,
// is kept by the save as memory is, and goes with the ruler it is held against.
GrudgeView grudge_of(const World& w, const Person& p, Tick t) {
    GrudgeView g;
    if (p.facts.empty() || !p.liege || !vast_realm(w, p.liege)) return g;
    const EntityId ruler = w.faction(p.liege).leader;
    if (!ruler) return g;
    fx sum = 0, most = 0;
    for (const Fact& f : p.facts) {
        if (f.subject != ruler || f.valence > -30) continue;
        const Event& e = w.event(f.event);
        u8 k = GR_NONE;
        switch (e.kind) {
        case EK_SUCCESSION: k = GR_PASSED_OVER; break;
        case EK_OFFICE_GRANTED: k = GR_OFFICE_LOST; break;
        case EK_HEAVY_TAXES: k = GR_TAXES; break;
        case EK_EXECUTION: if (f.valence == -90) k = GR_KIN_HANGED; break;
        case EK_SETTLEMENT_CAPTURED: case EK_SACKED: case EK_FAMINE: if (e.place == p.residence) k = GR_TOWN_LOST; break;
        default: break;
        }
        if (!k) continue;
        const fx x = fx_mul(FXR(-f.valence, 100), FXR(eff_salience(t, f), 255));
        sum = fx_add(sum, x);
        if (x > most) { most = x; g.event = f.event; g.kind = k; }
    }
    g.weight = fx_min(sum, FX_ONE);                  // wrongs add up; the heaviest gives its name
    return g;
}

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

void prepare_notable_pass(const World& w, Tick tick, NotablePassCache& nc) {
    nc.cur_week = (u8)((tick % TICKS_PER_YEAR) / TICKS_PER_WEEK);
    if (nc.fac_gen == w.faction_gen && nc.fac_seed == w.R.seed && nc.fac.size() == w.factions.size() + 1) return;
    nc.rumour_q = fx_clamp(fx_mul(F(6, 10), w.R.chance_scale[stream_slot(Stream::PPL_Rumour)]), 0, FX_ONE);
    nc.op_spread_10 = fx_mul(fx_from_int(10), w.R.spread_scale[stream_slot(Stream::PPL_Opinion)]);
    nc.op_spread_15 = fx_mul(fx_from_int(15), w.R.spread_scale[stream_slot(Stream::PPL_Opinion)]);
    nc.fac.resize(w.factions.size() + 1);
    nc.fac[0] = {0, 0, 0, 0, 0, 0, 0, 0};
    for (size_t i = 0; i < w.factions.size(); ++i) {
        const Faction& f = w.factions[i];
        const bool al = (f.flags & FF_ALIVE) != 0;
        u32 lrow = 0;
        const Person* ldr = (al && f.leader) ? w.find_person_row(f.leader, lrow) : nullptr;
        const i32 lco = al ? (fx_round(fx_mul(fx_sub(f.legitimacy, F(1, 2)), fx_from_int(600))) +
                              fx_round(fx_mul(fx_sub(f.cohesion, F(1, 2)), fx_from_int(500))))
                           : 0;
        nc.fac[i + 1] = {lrow, f.leader, f.plot, f.cohesion, lco, (u8)(al ? 1 : 0), (u8)(ldr ? 1 : 0), (u8)(vast_realm(w, f.id) ? 1 : 0)};
    }
    nc.fac_gen = w.faction_gen;
    nc.fac_seed = w.R.seed;
}

void run_notable_chunk(World& w, const World::NotableSlotEntry* entries, size_t n, Tick tick, u32 pass,
                       const NotablePassCache& nc, Sink& out, NotableSink& nout,
                       bool record_meta, bool allow_valence_skip, bool allow_inplace_op) {
    constexpr size_t B = 32;
    Person* prow[B];
    const Person* other[B];
    u32 other_row[B];
    u32 rel_idx[B];
    EntityId to_id[B];
    bool want_rumour[B];
    if (record_meta) nout.meta.resize(n);
    for (size_t base = 0; base < n; base += B) {
        const size_t m = n - base < B ? n - base : B;
        const World::NotableSlotEntry* es = entries + base;
        // Stage 1: resolve issuer rows directly via row_ref (zero hp_index probe) and prefetch hot lines.
        for (size_t i = 0; i < m; ++i) {
            prow[i] = &w.row(es[i].row_ref);
            World::prefetch_person(prow[i]);
        }
        // Stage 2a: prefetch rels/facts and compute PPL_Rumour draws (no read of p->rels[ri] yet so prefetches overlap).
        for (size_t i = 0; i < m; ++i) {
            const Person* p = prow[i];
            to_id[i] = 0; rel_idx[i] = 0; want_rumour[i] = false;
            if (!(p->flags & PF_ALIVE) || p->role == ROLE_CHILD) continue;
            World::prefetch_range(p->rels.data(), p->rels.size() * sizeof(Rel));
            World::prefetch_range(p->facts.data(), p->facts.size() * sizeof(Fact));
            if (!p->rels.empty()) {
                const u64 pr = mix64(es[i].h_rumour ^ (u64)tick);
                const u32 r0 = (u32)(mix64(pr) >> 32);
                rel_idx[i] = (u32)(((u64)r0 * (u32)p->rels.size()) >> 32);
                // PPL_Rumour draw 1 (F(6, 10) coin flip) is independent of `best`: check early to skip 40% of o.facts fetches & scans.
                want_rumour[i] = !p->facts.empty() && ((fx)(mix64(pr ^ 1ull) >> 48) < nc.rumour_q);
            }
        }
        // Stage 2b: read p->rels[ri] (now prefetched) and prefetch rumour partner's hp_index slot.
        for (size_t i = 0; i < m; ++i) {
            const Person* p = prow[i];
            if (!(p->flags & PF_ALIVE) || p->role == ROLE_CHILD || p->rels.empty()) continue;
            const Rel& r = p->rels[rel_idx[i]];
            if (want_rumour[i] || !(r.bonds & BOND_LIEGE)) {
                to_id[i] = r.to;
                w.prefetch_id(to_id[i]);
            }
        }
        // Stage 3: resolve rumour partner ONCE (with row_ref) and prefetch their row (+ facts ONLY if want_rumour).
        for (size_t i = 0; i < m; ++i) {
            other[i] = nullptr; other_row[i] = 0;
            if (!to_id[i]) continue;
            u32 orow = 0;
            const Person* op = w.find_person_row(to_id[i], orow);
            if (op && (op->flags & PF_ALIVE)) {
                other[i] = op; other_row[i] = orow;
                World::prefetch_person(op);
            }
        }
        for (size_t i = 0; i < m; ++i) {
            if (other[i] && want_rumour[i]) World::prefetch_range(other[i]->facts.data(), other[i]->facts.size() * sizeof(Fact));
        }
        // Stage 4: execute exact notable logic with zero redundant lookups or RNG prefixes.
        for (size_t i = 0; i < m; ++i) {
            const u16 cmd_b = (u16)out.cmds.size();
            const u16 op_b = (u16)nout.opinions.size();
            const u16 undo_b = (u16)nout.undos.size();
            u8 item_noop = 0;
            u8 item_inplace = 0;
            bool item_complex = false;
            bool has_op1 = false, has_op2 = false;
            EntityId op1_tgt = 0, op2_tgt = 0;
            u32 op1_seq = 0, op2_seq = 0;
            i16 op1_val = 0, op2_val = 0;
            u16 op1_bonds = 0;
            u8 op1_hint = 0xFF, op2_hint = 0xFF;
            const World::NotableSlotEntry& e = es[i];
            Person& p = *prow[i];
            auto finish_item = [&]() {
                if (has_op1 || has_op2) {
                    if (allow_inplace_op && !item_complex) {
                        if (has_op1) {
                            Rel& rl = p.rels[op1_hint];
                            if (rl.opinion != op1_val || (rl.bonds & op1_bonds) != op1_bonds || rl.familiarity < 250) {
                                nout.undos.push_back(NotableSink::RelUndo{e.row_ref, op1_hint, rl.familiarity, rl.opinion, rl.bonds});
                                rl.opinion = op1_val; rl.bonds |= op1_bonds;
                                if (rl.familiarity < 250) rl.familiarity += 2;
                            }
                            ++item_inplace;
                        }
                        if (has_op2) {
                            if (op2_hint != 0xFF) {
                                Rel& rl = p.rels[op2_hint];
                                if (rl.opinion != op2_val || (rl.bonds & BOND_LIEGE) != BOND_LIEGE || rl.familiarity < 250) {
                                    nout.undos.push_back(NotableSink::RelUndo{e.row_ref, op2_hint, rl.familiarity, rl.opinion, rl.bonds});
                                    rl.opinion = op2_val; rl.bonds |= BOND_LIEGE;
                                    if (rl.familiarity < 250) rl.familiarity += 2;
                                }
                                ++item_inplace;
                            } else {
                                nout.opinions.push_back(OpinionOp{e.row_ref, p.id, op2_tgt, op2_seq, op2_val, BOND_LIEGE, 0xFF, e.h_apply});
                            }
                        }
                    } else {
                        if (has_op1) nout.opinions.push_back(OpinionOp{e.row_ref, p.id, op1_tgt, op1_seq, op1_val, op1_bonds, op1_hint, e.h_apply});
                        if (has_op2) nout.opinions.push_back(OpinionOp{e.row_ref, p.id, op2_tgt, op2_seq, op2_val, BOND_LIEGE, op2_hint, e.h_apply});
                    }
                }
                if (record_meta)
                    nout.meta[base + i] = NotableSink::ItemMeta{other_row[i], cmd_b, (u16)out.cmds.size(), op_b, (u16)nout.opinions.size(),
                                                                undo_b, (u16)nout.undos.size(),
                                                                (u8)((other[i] && want_rumour[i]) ? 1 : 0), item_noop, item_inplace};
                nout.noop_cmds += item_noop;
                nout.inplace_op_cmds += item_inplace;
            };
            if (!(p.flags & PF_ALIVE)) { finish_item(); continue; }
            u32 seq = 0;
            bool key_ok = false; u64 ok = 0;
            auto get_key = [&]() -> u64 {
                if (!key_ok) { ok = mix64(mix64(e.h_apply ^ (u64)tick) ^ (u64)pass); key_ok = true; }
                return ok;
            };
            if (e.yearly_week == nc.cur_week) {
                Ctx c{w, tick, p.id, out, 0};
                c.issuer_h = e.eh; c.key_pass = pass; c.key_lazy = true; c.seq = seq;
                const Province& pv = w.province(w.settlement(p.residence).province);
                bool plague = pv.plague_until > tick;
                RngCursor d = c.rng(Stream::DEM_NotableDeath);
                fx pd = fx_mul(death_p((tick - p.birth_tick) / TICKS_PER_YEAR), F(8, 10));
                if (plague) pd = fx_mul(pd, fx_from_int(3));
                if (d.chance(pd)) {
                    c.emit(OP_PERSON_DIES, p.id, 0, 0, 0, 0, plague ? pv.plague_event : 0);
                    item_complex = true;
                    nout.has_complex = true;
                    finish_item();
                    continue;
                }
                const size_t before_yl = out.cmds.size();
                yearly_life(c, p);
                seq = c.seq;
                if (!c.key_lazy) { ok = c.order_key; key_ok = true; }
                if (out.cmds.size() > before_yl) {
                    item_complex = true;
                    nout.has_complex = true;
                    nout.has_non_death_complex = true;
                    for (size_t ci = before_yl; ci < out.cmds.size(); ++ci) {
                        const u16 cop = out.cmds[ci].op;
                        if (cop == OP_MARRY || cop == OP_UPBRING) nout.has_trait_or_move = true;
                    }
                }
            }
            if (p.role == ROLE_CHILD) { finish_item(); continue; }
            const size_t fi = p.liege ? (size_t)id_serial(p.liege) : 0;
            const NotablePassCache::Fac& fc = (fi < nc.fac.size()) ? nc.fac[fi] : nc.fac[0];
            bool pre_op_ok = false; u64 pre_op = 0; u32 ro_n = 0;
            if (other[i]) {
                const Rel& r = p.rels[rel_idx[i]];
                const Person& o = *other[i];
                if (want_rumour[i]) {
                    const Fact* best = nullptr; i32 bs = 0;
                    const bool o_full = o.facts.size() >= FACT_CAP;
                    u8 o_min_sal = 255;
                    if (o_full) for (const auto& g : o.facts) if (g.salience < o_min_sal) o_min_sal = g.salience;
                    for (const auto& f : p.facts) {
                        if ((i32)f.salience <= bs) continue;
                        const i32 s = eff_salience(tick, f);
                        if (s <= bs) continue;
                        bool heard = false;
                        for (const auto& g : o.facts) if (g.event == f.event) { heard = true; break; }
                        if (!heard) { bs = s; best = &f; }
                    }
                    if (best) {
                        const u8 sal = (u8)std::clamp<i32>(bs * 3 / 4, 0, 255);
                        if (sal == 0 || (o_full && o_min_sal > sal)) {
                            ++seq; ++item_noop;
                        } else if (allow_valence_skip && id_index(best->event) < w.events.size() &&
                                   fact_valence(w, o, w.events[id_index(best->event)]) == 0) {
                            ++seq; ++item_noop; nout.had_valence_skip = true;
                        } else {
                            if (id_index(best->event) < w.events.size()) World::prefetch_range(&w.events[id_index(best->event)], sizeof(Event));
                            const u8 hops = (u8)std::min(250, (int)best->hops + 1);
                            out.cmds.push_back(Command{p.id, seq++, OP_SHARE_FACT, 0, o.id,
                                                       {(i64)best->event, bs * 3 / 4,
                                                        (i64)e.row_ref | (1ll << 32) | ((i64)hops << 40),
                                                        (i64)other_row[i] | (1ll << 32)},
                                                       0, get_key(), 0, 0});
                        }
                    }
                }
                if (!(r.bonds & BOND_LIEGE)) {
                    pre_op = mix64(e.h_opinion ^ (u64)tick); pre_op_ok = true;
                    i32 tgt = compat(p, o) + ((p.plot && p.plot == o.plot) ? 200 : 0) + ((r.bonds & (BOND_KIN | BOND_SPOUSE)) ? 300 : 0);
                    i32 nop = r.opinion + (tgt - r.opinion) / 25 + fx_round(bell_scaled_pre4(pre_op, 0, nc.op_spread_10));
                    ro_n = 4;
                    has_op1 = true;
                    op1_tgt = o.id; op1_seq = seq++;
                    op1_val = (i16)std::clamp(nop, -1000, 1000);
                    op1_bonds = (fc.alive && fc.leader_id == o.id) ? BOND_LIEGE : 0;
                    op1_hint = (u8)rel_idx[i];
                }
            }
            if (!fc.alive || !fc.has_leader || fc.leader_id == p.id) { finish_item(); continue; }
            const Person& r = w.row(fc.leader_row);
            i32 op = 0; u8 r_hint = 0xFF;
            {
                auto it = std::lower_bound(p.rels.begin(), p.rels.end(), r.id, [](const Rel& x, EntityId v) { return x.to < v; });
                if (it != p.rels.end() && it->to == r.id) { op = it->opinion; r_hint = (u8)(it - p.rels.begin()); }
            }
            i32 target = compat(p, r) + fc.leg_coh_op + p.traits[T_LOYAL] * 2 - (p.plot ? 100 : 0)
                       + facts_about(tick, p, r.id) + (p.office ? 60 : 0);
            if (p.spouse == r.id || p.parent == r.id || r.parent == p.id) target += 400;
            target = std::clamp(target, -1000, 1000);
            const fx rate = fx_mul(F(8, 100), fx_add(FX_ONE, fx_max(0, tr(p, T_HOT))));
            if (!pre_op_ok) { pre_op = mix64(e.h_opinion ^ (u64)tick); pre_op_ok = true; }
            i32 nop = op + fx_round(fx_mul(fx_from_int(target - op), rate)) + fx_round(bell_scaled_pre4(pre_op, ro_n, nc.op_spread_15));
            nop = std::clamp(nop, -1000, 1000);
            has_op2 = true;
            op2_tgt = r.id; op2_seq = seq++; op2_val = (i16)nop; op2_hint = r_hint;

            // Fast exit when no plot branch can possibly trigger (most notables).
            const GrudgeView gv = fc.vast ? grudge_of(w, p, tick) : GrudgeView{};
            const fx gr = grudge_push(p, gv, fc.coh);
            if (!p.plot && !fc.plot && !((may_plot(w, p) || may_avenge(p, gv)) && p.role != ROLE_HEIR && p.spouse != r.id && p.parent != r.id)) { finish_item(); continue; }

            Ctx c{w, tick, p.id, out, key_ok ? ok : 0};
            c.issuer_h = e.eh; c.key_pass = pass; c.key_lazy = !key_ok; c.seq = seq;
            RngCursor rd = c.rng(Stream::PPL_Decision), rp = c.rng(Stream::POL_Plot);
            const fx o_fx = FXR(nop, 1000), coh = fc.coh;
            auto noise = [&]() { return fx_mul(rd.bell(F(15, 100)), fx_add(FX_ONE, fx_max(0, tr(p, T_HOT)))); };
            const size_t before_plot = out.cmds.size();
            if (!p.plot) {
                if (!fc.plot) {
                    fx u = fx_add(gr, fx_mul(F(-12, 10), o_fx));
                    u = fx_add(u, fx_mul(F(6, 10), tr(p, T_AMBITIOUS)));
                    u = fx_sub(u, fx_mul(F(5, 10), tr(p, T_LOYAL)));
                    u = fx_add(u, fx_mul(F(3, 10), tr(p, T_BOLD)));
                    u = fx_sub(u, fx_mul(F(8, 10), coh));
                    u = fx_add(u, seat_lure(w, p, coh));
                    u = fx_sub(fx_add(u, noise()), F(25, 100));
                    if (u > 0 && rp.chance(F(3, 10))) c.emit(OP_FORM_PLOT, p.liege, gv.kind, 0, 0, 0, gv.event);
                } else {
                    const Situation& s = w.situation(fc.plot);
                    const Rel* lr = w.rel(p, s.wanting[0]);
                    i32 friends = 0;
                    for (auto& re : p.rels) if (re.opinion > 200) { const Person* q = living_row(w, re.to); if (q && q->plot == s.id) ++friends; }
                    if (lr || friends || p.office) {
                        fx ol = FXR(lr ? lr->opinion : 0, 1000);
                        fx u = fx_add(fx_add(gr, rally(w, s)), fx_mul(-FX_ONE, o_fx));
                        u = fx_add(u, fx_mul(F(1, 2), ol));
                        u = fx_sub(u, fx_mul(F(1, 2), tr(p, T_LOYAL)));
                        u = fx_add(u, fx_mul(F(3, 10), tr(p, T_AMBITIOUS)));
                        u = fx_sub(u, fx_mul(F(6, 10), coh));
                        u = fx_add(u, fx_mul(F(1, 10), fx_from_int(friends > 3 ? 3 : friends)));
                        u = fx_sub(fx_add(u, noise()), F(15, 100));
                        if (p.office) u = fx_add(u, F(1, 10));
                        if (p.spouse == r.id || p.parent == r.id) u = fx_sub(u, FX_ONE);
                        if (u > 0 && rp.chance(F(1, 2))) c.emit(OP_JOIN_PLOT, fc.plot);
                    }
                }
            } else {
                const Situation& s = w.situation(p.plot);
                if (s.wanting[0] == p.id) {
                    fx share = plot_share(w, s);
                    fx need = fx_sub(fx_add(F(10, 100), fx_mul(F(45, 100), coh)), fx_mul(F(5, 100), tr(p, T_BOLD)));
                    if (share >= need && (!w.P.politics_living || plot_holds_land(w, s))) { c.emit(OP_DECLARE_REVOLT, s.id); }
                    else {
                        fx u = fx_add(gr, fx_mul(F(-12, 10), o_fx));
                        u = fx_add(u, fx_mul(F(6, 10), tr(p, T_AMBITIOUS)));
                        u = fx_sub(u, fx_mul(F(5, 10), tr(p, T_LOYAL)));
                        u = fx_add(fx_add(fx_sub(u, fx_mul(F(8, 10), coh)), seat_lure(w, p, coh)), noise());
                        if (u < F(-45, 100)) c.emit(OP_LEAVE_PLOT, s.id);
                    }
                } else {
                    fx u = fx_add(fx_add(gr, rally(w, s)), fx_mul(-FX_ONE, o_fx));
                    u = fx_sub(u, fx_mul(F(1, 2), tr(p, T_LOYAL)));
                    u = fx_add(u, fx_mul(F(3, 10), tr(p, T_AMBITIOUS)));
                    u = fx_add(fx_sub(u, fx_mul(F(6, 10), coh)), noise());
                    if (u < F(-4, 10)) c.emit(OP_LEAVE_PLOT, s.id);
                }
            }
            if (out.cmds.size() > before_plot) { item_complex = true; nout.has_complex = true; nout.has_non_death_complex = true; }
            finish_item();
        }
    }
}

void refresh_notable_rumour_only(const World& w, const World::NotableSlotEntry& e, u32 other_row, Tick tick, u32 pass,
                                 std::vector<Command>& out_cmds, u32& out_noop) {
    const Person& p = w.row(e.row_ref);
    const Person& o = w.row(other_row);
    const Fact* best = nullptr; i32 bs = 0;
    const bool o_full = o.facts.size() >= FACT_CAP;
    u8 o_min_sal = 255;
    if (o_full) for (const auto& g : o.facts) if (g.salience < o_min_sal) o_min_sal = g.salience;
    for (const auto& f : p.facts) {
        if ((i32)f.salience <= bs) continue;
        const i32 s = eff_salience(tick, f);
        if (s <= bs) continue;
        bool heard = false;
        for (const auto& g : o.facts) if (g.event == f.event) { heard = true; break; }
        if (!heard) { bs = s; best = &f; }
    }
    if (!best) return;
    const u8 sal = (u8)std::clamp<i32>(bs * 3 / 4, 0, 255);
    if (sal == 0 || (o_full && o_min_sal > sal)) { ++out_noop; return; }
    if (id_index(best->event) < w.events.size() && fact_valence(w, o, w.events[id_index(best->event)]) == 0) {
        ++out_noop; return;
    }
    const u8 hops = (u8)std::min(250, (int)best->hops + 1);
    const u64 ok = mix64(mix64(e.h_apply ^ (u64)tick) ^ (u64)pass);
    out_cmds.push_back(Command{p.id, 0, OP_SHARE_FACT, 0, o.id,
                               {(i64)best->event, bs * 3 / 4,
                                (i64)e.row_ref | (1ll << 32) | ((i64)hops << 40),
                                (i64)other_row | (1ll << 32)},
                               0, ok, 0, 0});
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
    const GrudgeView gv = grudge_of(w, p, c.tick);
    const fx gr = grudge_push(p, gv, f.cohesion);
    if (!p.plot) {
        if (!f.plot) {
            if ((may_plot(w, p) || may_avenge(p, gv)) && p.role != ROLE_HEIR && p.spouse != r.id && p.parent != r.id) {
                fx u = fx_add(gr, fx_mul(F(-12, 10), o));
                u = fx_add(u, fx_mul(F(6, 10), tr(p, T_AMBITIOUS)));
                u = fx_sub(u, fx_mul(F(5, 10), tr(p, T_LOYAL)));
                u = fx_add(u, fx_mul(F(3, 10), tr(p, T_BOLD)));
                u = fx_sub(u, fx_mul(F(8, 10), coh));
                u = fx_add(u, seat_lure(w, p, coh));
                u = fx_sub(fx_add(u, noise()), F(25, 100));
                if (u > 0 && rp.chance(F(3, 10))) c.emit(OP_FORM_PLOT, f.id, gv.kind, 0, 0, 0, gv.event);
            }
        } else {
            // Recruitment runs along relationship edges: the leader or a friend must be known.
            const Situation& s = w.situation(f.plot);
            const Rel* lr = w.rel(p, s.wanting[0]);
            i32 friends = 0;
            for (auto& e : p.rels) if (e.opinion > 200) { const Person* q = living_row(w, e.to); if (q && q->plot == s.id) ++friends; }
            if (!lr && !friends && !p.office) return;                  // office holders are reached by letter at court
            fx ol = FXR(lr ? lr->opinion : 0, 1000);
            fx u = fx_add(fx_add(gr, rally(w, s)), fx_mul(-FX_ONE, o));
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
        if (share >= need && (!w.P.politics_living || plot_holds_land(w, s))) { c.emit(OP_DECLARE_REVOLT, s.id); return; }
        fx u = fx_add(gr, fx_mul(F(-12, 10), o));
        u = fx_add(u, fx_mul(F(6, 10), tr(p, T_AMBITIOUS)));
        u = fx_sub(u, fx_mul(F(5, 10), tr(p, T_LOYAL)));
        u = fx_add(fx_add(fx_sub(u, fx_mul(F(8, 10), coh)), seat_lure(w, p, coh)), noise());
        if (u < F(-45, 100)) c.emit(OP_LEAVE_PLOT, s.id);
    } else {
        fx u = fx_add(fx_add(gr, rally(w, s)), fx_mul(-FX_ONE, o));
        u = fx_sub(u, fx_mul(F(1, 2), tr(p, T_LOYAL)));
        u = fx_add(u, fx_mul(F(3, 10), tr(p, T_AMBITIOUS)));
        u = fx_add(fx_sub(u, fx_mul(F(6, 10), coh)), noise());
        if (u < F(-4, 10)) c.emit(OP_LEAVE_PLOT, s.id);
    }
}

// ---------------------------------------------------------------- P8 yearly: demography
static const TagId kRoleOfGood[NUM_GOODS] = {ROLE_FARMER, ROLE_HERDER, ROLE_LABORER, ROLE_LABORER, ROLE_MINER, ROLE_ARTISAN, ROLE_ARTISAN, ROLE_ARTISAN};
TagId role_of_good(u8 g) { return g < NUM_GOODS ? kRoleOfGood[g] : (TagId)ROLE_LABORER; }

Tick town_year_begin(EntityId town, Tick t) {
    const Tick own = (Tick)(mix64(town) % 12) * TICKS_PER_MONTH;                   // chronicle.cpp ensure_sett_slices: its month
    const Tick b = t / TICKS_PER_YEAR * TICKS_PER_YEAR + own;
    return b <= t ? b : b - TICKS_PER_YEAR;
}
bool town_by_days(const World& w, EntityId town, Tick t) {
    for (const TownDays& r : w.town_days) if (r.town == town) return r.since < town_year_begin(town, t);
    return false;
}
// A mother and a father of an age for it, as demography asks it.
bool can_have_children(const World& w, const std::vector<Member>& members) {
    const bool named = w.P.politics_living && !w.elders_only;
    bool mother = false, father = false;
    for (const Member& m : members) {
        const Tick age = w.tick - m.birth_tick;
        if (age < 16 * TICKS_PER_YEAR || (m.promoted_id && !named)) continue;
        if (m.sex == 1) mother |= age < 46 * TICKS_PER_YEAR; else father |= age < 66 * TICKS_PER_YEAR;
    }
    return mother && father;
}
int town_day_of(EntityId household) { return (int)((mix64(household ^ 0x544F574E44415953ull) >> 16) % 360); }

namespace {
// `from` < 0: the whole town at once, as every town is reckoned on its own day. Else the households whose day lies in [from, to].
void demography(Ctx& c, int from, int to) {
    const World& w = c.w;
    const Settlement& s = w.settlement(c.issuer);
    const Province& pv = w.province(s.province);
    bool plague = pv.plague_until > c.tick;
    fx fs = s.food_security;
    const bool starving = w.P.economy_living && (s.flags & SF_FAMINE);
    // economy.model=living: a famine bites harder than a lean year. Where all work the fields already and the land is
    // still too poor for so many (a world born too full), only fewer mouths end it.
    fx mort = fx_add(FX_ONE, fx_mul(fx_from_int(starving ? 8 : 4), fx_max(0, fx_sub(F(1, 2), fs))));   // hunger kills below half a month
    if (plague) mort = fx_mul(mort, fx_from_int(4));
    fx birth_p = fx_mul(fx_mul(F(24, 100), fx_add(F(35, 100), fx_mul(F(65, 100), fs))), w.P.growth_rate);
    if (starving) birth_p = birth_p / 2;
    // economy.model=living weighs a land against the ordinary land for that good (the mean site's yield: ore 0.36, stone
    // 0.60, fields 0.95): by the bare yield a mine at the price ceiling still paid less than any other trade, so the pits
    // emptied while every town wanted iron (docs/WORLD_VITALITY.md, the ceiling).
    static constexpr fx kOrdinaryYield[NUM_GOODS] = {F(95, 100), F(82, 100), F(88, 100), F(60, 100), F(36, 100), FX_ONE, F(85, 100), FX_ONE};
    // Split-off households take the most rewarding trade here: price over base, times local yield.
    u8 need_good = GOOD_STAPLE; fx bestv = 0;
    // v2: a hungry town's new households take to the fields and flocks. Below a month of food in store the land's
    // own trades (STAPLE, FARE) weigh up to 4x (1 + 3 x the shortfall), so a cold town short of food grows its
    // farmers back instead of drifting into crafts while it starves (docs/WORLD_VITALITY.md, run F).
    // economy.model=living: and so does a town in famine on either map (`starving`): see the trades below.
    const fx hunger_w = (w.P.gen_v2 || starving) ? fx_add(FX_ONE, fx_mul(fx_from_int(3), fx_sub(FX_ONE, fx_clamp(fs, 0, FX_ONE)))) : FX_ONE;
    for (u8 g = 0; g < NUM_GOODS; ++g) {
        fx v = fx_mul(fx_div(s.price_smoothed[g], kGoodBase[g]), w.P.economy_living ? fx_div(s.yield[g], kOrdinaryYield[g]) : s.yield[g]);
        if (g == GOOD_STAPLE) v = fx_mul(v, F(13, 10));                         // the fields always need hands
        if ((g == GOOD_STAPLE || g == GOOD_FARE) && hunger_w != FX_ONE) v = fx_mul(v, hunger_w);
        if (s.workers[g] >= s.land[g]) v = v / 4;                               // no land left: a quarter yield
        if (g == GOOD_TOOL || g == GOOD_LUXURY)                                  // a smithy needs iron to work
            v = fx_mul(v, fx_clamp(fx_ratio(s.stock[GOOD_METAL], s.demand[GOOD_METAL] + FX_ONE), 0, FX_ONE));
        if (v > bestv) { bestv = v; need_good = g; }
    }
    // A famine is a want of hands in the fields as often as a want of rain: towns starved for up to 149 years beside
    // empty fields (392 plots, 11 farmers), because a trade is given up only when its own price sinks. In a famine the
    // hands go to whichever of the land's own trades has room and bears best; half the craft households a year.
    // Only where hands are what is wanting: where those in the fields and with the flocks would grow less than two thirds
    // of what the town eats even in an ordinary year with worn tools (x 1.5), or where the famine has seen two turns of the
    // year. Else it is a bad season and the crafts are kept: a drought of three months sent half the woodcutters, masons and smiths to the plough for good, and their goods
    // stood at the ceiling (WORLD_VITALITY.md, run AB).
    bool short_hands = false;
    if (starving) {
        const fxl grown = (fxl)std::min(s.workers[GOOD_STAPLE], s.land[GOOD_STAPLE]) * 46 * s.yield[GOOD_STAPLE]
                        + (fxl)std::min(s.workers[GOOD_FARE], s.land[GOOD_FARE]) * 32 * s.yield[GOOD_FARE];
        short_hands = (s.flags & SF_FAMINE_LONG) || grown * 3 / 2 < fxl_from_int(s.population) * 10;
    }
    if (short_hands) {
        const bool field = s.workers[GOOD_STAPLE] < s.land[GOOD_STAPLE], flock = s.workers[GOOD_FARE] < s.land[GOOD_FARE];
        const fxl by_field = (fxl)46 * s.yield[GOOD_STAPLE], by_flock = (fxl)32 * s.yield[GOOD_FARE];   // a day's work: kRate (sys_economy.cpp) 4.6 and 3.2
        need_good = flock && (!field || by_flock > by_field) ? GOOD_FARE : GOOD_STAPLE;
    }
    // economy.model=living: a household whose trade has sunk below 60% of its worth, while `need_good` pays three
    // times as much here, takes that trade up; about one in five such households a year (a fixed slice of the
    // household's own hash, so no extra draw), never the land's own (STAPLE, FARE) and never a notable's household.
    fx trade_v[NUM_GOODS] = {};
    const bool trades_move = w.P.economy_living && (need_good != GOOD_STAPLE || w.P.gen_v2 || short_hands);   // v2: a sunk trade may take to the fields
    if (trades_move) {
        for (u8 g = 0; g < NUM_GOODS; ++g) {
            fx v = fx_mul(fx_div(s.price_smoothed[g], kGoodBase[g]), w.P.economy_living ? fx_div(s.yield[g], kOrdinaryYield[g]) : s.yield[g]);
            if (g == GOOD_STAPLE) v = fx_mul(v, F(13, 10));
            if ((g == GOOD_STAPLE || g == GOOD_FARE) && hunger_w != FX_ONE) v = fx_mul(v, hunger_w);
            if (s.workers[g] >= s.land[g]) v = v / 4;
            trade_v[g] = v;
        }
    }
    const Tick year_from = from < 0 ? c.tick : town_year_begin(s.id, c.tick);
    const u32 trade_slice = (u32)((year_from / TICKS_PER_YEAR) % 5);
    fx ruin = s.households.empty() ? 0 : FXR(s.ruined, (i64)s.households.size());
    // Precompute settlement-constant death/birth/migration thresholds and migration destination once (exact same bits).
    static constexpr fx kDeathP[8] = {F(45, 1000), F(6, 1000), F(9, 1000), F(18, 1000), F(40, 1000), F(90, 1000), F(200, 1000), F(400, 1000)};
    const fx dscale = w.R.chance_scale[stream_slot(Stream::DEM_Death)];
    fx dp_q[8];
    for (int k = 0; k < 8; ++k) dp_q[k] = fx_clamp(fx_mul(fx_mul(kDeathP[k], mort), dscale), 0, FX_ONE);
    const fx birth_q = fx_clamp(fx_mul(birth_p, w.R.chance_scale[stream_slot(Stream::DEM_Birth)]), 0, FX_ONE);
    const fx mig_q = fx_clamp(fx_mul(starving ? F(30, 100) : F(15, 100), w.R.chance_scale[stream_slot(Stream::DEM_Migration)]), 0, FX_ONE);
    const bool push = fs < F(35, 100) || ruin > F(3, 10);
    EntityId mig_dest = 0;
    if (push) {
        i32 best = -1;
        for (u32 j : w.routes[id_index(s.id)]) {
            const Settlement& t = w.settlements[j];
            if (!w.places.empty() && w.place_of(t.id)) continue;   // a player's place takes one household at a time (places.cpp)
            if (t.food_security <= fx_add(fs, F(2, 10)) && ruin <= F(3, 10)) continue;
            if (best < 0 || t.food_security > w.settlements[(size_t)best].food_security) best = (i32)j;
        }
        // In a famine the hungry walk on past neighbours who starve as they do, to a town two roads off that can feed them.
        if (starving && best < 0)
            for (u32 j : w.routes[id_index(s.id)])
                for (u32 k : w.routes[j]) {
                    const Settlement& t = w.settlements[k];
                    if (t.id == s.id || t.food_security < F(1, 2)) continue;
                    if (!w.places.empty() && w.place_of(t.id)) continue;   // nor does a crowd of the hungry settle on it
                    if (best < 0 || t.food_security > w.settlements[(size_t)best].food_security) best = (i32)k;
                }
        if (best >= 0) mig_dest = w.settlements[(size_t)best].id;
    }
    const u64 dsalt_tag = ((u64)(u16)Stream::DEM_Death << 48) | ((u64)(w.R.salt[stream_domain(Stream::DEM_Death) & 15] & 0xFFFFFFFFull) << 16);
    const u64 bsalt_tag = ((u64)(u16)Stream::DEM_Birth << 48) | ((u64)(w.R.salt[stream_domain(Stream::DEM_Birth) & 15] & 0xFFFFFFFFull) << 16);
    const u64 msalt_tag = ((u64)(u16)Stream::DEM_Migration << 48) | ((u64)(w.R.salt[stream_domain(Stream::DEM_Migration) & 15] & 0xFFFFFFFFull) << 16);
    constexpr Tick Y5 = 5 * TICKS_PER_YEAR, Y15 = 15 * TICKS_PER_YEAR, Y16 = 16 * TICKS_PER_YEAR, Y31 = 31 * TICKS_PER_YEAR;
    constexpr Tick Y40 = 40 * TICKS_PER_YEAR, Y46 = 46 * TICKS_PER_YEAR, Y55 = 55 * TICKS_PER_YEAR, Y65 = 65 * TICKS_PER_YEAR;
    constexpr Tick Y66 = 66 * TICKS_PER_YEAR, Y75 = 75 * TICKS_PER_YEAR, Y85 = 85 * TICKS_PER_YEAR;
    const Tick tick = c.tick;
    const Tick bt5 = tick - Y5, bt15 = tick - Y15, bt16 = tick - Y16, bt31 = tick - Y31;
    const Tick bt40 = tick - Y40, bt46 = tick - Y46, bt55 = tick - Y55, bt65 = tick - Y65;
    const Tick bt66 = tick - Y66, bt75 = tick - Y75, bt85 = tick - Y85;
    const bool young_named = w.P.politics_living && !w.elders_only;
    // Who moves out in a player's town does so with somebody (§20.23), elsewhere alone or with brothers and sisters. Weddings are there to be
    // seen, not to fill the land: a house that can have children only for its wedding (HF_WED) adds no births to the town, they are spread over all
    // that can have them. tests/town_year Y5.
    fx birth_here = birth_q;
    bool weddings = false;
    for (EntityId hid : s.households) if (w.household(hid).flags & HF_WED) { weddings = true; break; }
    if (weddings) {
        i64 wed = 0, others = 0;
        for (EntityId hid : s.households) {
            const Household& h = w.household(hid);
            if (can_have_children(w, h.members)) ++((h.flags & HF_WED) ? wed : others);
        }
        if (wed) birth_here = fx_mul(birth_q, FXR(others, others + wed));
    }
    for (size_t hi = 0; hi < s.households.size(); ++hi) {
        w.prefetch_household_ahead(s.households, hi);
        const EntityId hid = s.households[hi];
        if (from >= 0) { const int d = town_day_of(hid); if (d < from || d > to) continue; }
        const Household& h = w.household(hid);
        if (from >= 0 && h.created >= year_from) continue;            // a house of this very year: its people were reckoned where they came from
        if (w.reckoned) w.reckoned->push_back({hid, c.tick});
        const u64 heh = rng_entity(w.R, hid);
        const u64 dpre = mix64(mix64(heh ^ dsalt_tag) ^ (u64)tick);
        u32 dmask = 0, survivors = 0, dn = 0; bool fem = false, male = false, promoted = false;
        const u32 nm = (u32)h.members.size();
        const Member* ms = h.members.data();
        for (u32 i = 0; i < nm; ++i) {
            const Member& mem = ms[i];
            if (mem.promoted_id) {
                promoted = true; ++survivors;
                // politics.model living (§20.25): whoever has a name is still somebody's mother or father at home. While the eldest were raised it
                // hardly mattered; now their houses stood without a child, and a land lost up to eight in a hundred of its people.
                if (young_named && mem.birth_tick <= bt16) { if (mem.sex == 1) { if (mem.birth_tick > bt46) fem = true; } else if (mem.birth_tick > bt66) male = true; }
                continue;
            }
            const Tick bt = mem.birth_tick;
            const int br = bt > bt40 ? (bt > bt15 ? (bt > bt5 ? 0 : 1) : 2)
                         : (bt > bt65 ? (bt > bt55 ? 3 : 4) : (bt > bt75 ? 5 : (bt > bt85 ? 6 : 7)));
            if ((fx)(mix64(dpre ^ (u64)(dn++)) >> 48) < dp_q[br]) { dmask |= 1u << i; continue; }
            ++survivors;
            if (bt <= bt16) {
                if (mem.sex == 1) { if (bt > bt46) fem = true; }
                else { if (bt > bt66) male = true; }
            }
        }
        u32 births = 0, sexbits = 0;
        if (fem && male && survivors < MAX_MEMBERS) {
            const u64 bpre = mix64(mix64(heh ^ bsalt_tag) ^ (u64)tick);
            if ((fx)(mix64(bpre) >> 48) < birth_here) {
                births = 1;
                sexbits = (u32)((((u64)(u32)(mix64(bpre ^ 1ull) >> 32)) * 2u) >> 32);
                if ((fx)(mix64(bpre ^ 2ull) >> 48) < F(2, 100) && survivors + 2 <= MAX_MEMBERS) {
                    births = 2;
                    sexbits |= ((u32)((((u64)(u32)(mix64(bpre ^ 3ull) >> 32)) * 2u) >> 32)) << 1;
                }
            }
        }
        u32 smask = 0;
        if (survivors + births >= 8) {
            u32 moved = 0;
            for (u32 i = 1; i < nm && moved < 3; ++i) {
                if ((dmask & (1u << i)) || ms[i].promoted_id) continue;
                const Tick bt = ms[i].birth_tick;
                if (bt <= bt16 && bt > bt31) { smask |= 1u << i; ++moved; }
            }
        }
        i64 trade_arg = need_good;
        if (trades_move && !promoted && survivors > 0 && h.good < NUM_GOODS && h.good != need_good
                && h.good != GOOD_STAPLE && h.good != GOOD_FARE && (short_hands ? (u32)((heh >> 40) % 2) == trade_slice % 2
                    : (u32)((heh >> 40) % 5) == trade_slice
                      && s.price_smoothed[h.good] < fx_mul(kGoodBase[h.good], F(6, 10))
                      && fx_mul(trade_v[h.good], fx_from_int(3)) < bestv))
            trade_arg |= (i64)(need_good + 1) << 8;
        if (from >= 0 && (dmask || births || smask)) trade_arg |= 1ll << 32;      // told of (apply.cpp)
        if (dmask || births || smask || ((trade_arg >> 8) & 0xFF)) c.emit(OP_HOUSEHOLD_YEAR, hid, dmask, births | (sexbits << 8), smask, trade_arg);
        if (push && mig_dest && !promoted && survivors > 0) {
            const u64 mpre = mix64(mix64(heh ^ msalt_tag) ^ (u64)tick);
            if ((fx)(mix64(mpre) >> 48) < mig_q) c.emit(OP_MIGRATE, hid, (i64)mig_dest);
        }
    }
    if (from >= 0 && to < 359) return;                                // a town grows a tier once a year, as ever
    u32 t = settlement_tier_for_pop(s.population), mt = (u32)fx_floor(w.P.max_tier);
    if (t > mt) t = mt;
    if (t != s.tier) c.emit(OP_SET_TIER, s.id, t);
}
} // namespace

void intent_demography(Ctx& c) { demography(c, -1, -1); }
void intent_town_day(Ctx& c) {
    const int d = (int)((c.tick - town_year_begin(c.issuer, c.tick)) / TICKS_PER_DAY);
    demography(c, d, d);
}
void intent_town_rest(Ctx& c) { demography(c, (int)((c.tick - town_year_begin(c.issuer, c.tick)) / TICKS_PER_DAY), 359); }

// ---------------------------------------------------------------- the harvest feast
// Once a year every town that can feed itself keeps a feast (kFeastDay): a rich one where the stores are full and the
// town does well, a plain one else. None in a famine, under siege or while the town burns. No draw: the year decides.
void intent_feast(Ctx& c) {
    const World& w = c.w;
    const Settlement& s = w.settlement(c.issuer);
    if ((s.flags & SF_FAMINE) || s.food_security < kFeastFood || s.fire_active) return;
    if (s.besieger && (w.party(s.besieger).flags & PTF_ALIVE) && w.party(s.besieger).goal == s.id) return;
    const bool rich = s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE] >= fxl_from_int(s.population) * kFeastPlenty && s.prosperity >= F(60, 100);
    c.emit(OP_FEAST, s.id, rich ? FEAST_RICH : FEAST_PLAIN);
}

// ---------------------------------------------------------------- appliers
bool apply_people(World& w, const Command& c, const i64* ext) {
    (void)ext;
    switch (c.op) {
    case OP_FEAST: {
        // The town eats a day's food over (a rich one two and the best of its cloth and wine) and is easier for it.
        Settlement& s = w.settlement(c.target);
        const bool rich = c.a[0] == FEAST_RICH;
        const fxl over = fxl_from_int(s.population) * (rich ? 2 : 1);
        const fxl fare = fxl_min(s.stock[GOOD_FARE], over / 2);
        s.stock[GOOD_FARE] -= fare;
        s.stock[GOOD_STAPLE] -= fxl_min(s.stock[GOOD_STAPLE], over - fare);
        if (rich) s.stock[GOOD_LUXURY] -= s.stock[GOOD_LUXURY] / 20;
        s.unrest = fx_max(0, fx_sub(s.unrest, rich ? F(6, 100) : F(3, 100)));
        w.emit(EK_FEAST, s.id, {{s.id, AR_BENEFICIARY}}, 0, 0, FX_ONE, rich ? F(12, 100) : F(5, 100), (i64)s.population);
        w.events.back().subkind = (TagId)c.a[0];
        return true;
    }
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
            w.set_person_residence(m, h.residence); m.location = h.residence; m.plot = 0;
            if (m.liege != h.liege) { w.set_person_liege(m, h.liege); m.office = 0; if (office) w.appoint_governor(office, 0); }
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
        Person* op = (c.a[3] & (1ll << 32)) ? &w.row((u32)c.a[3]) : w.find_person(to);
        if (!op || !(op->flags & PF_ALIVE) || !ev || id_index(ev) >= w.events.size()) return true;
        Person& o = *op;
        u8 hops = 1;
        const Person* from = (c.a[2] & (1ll << 32)) ? &w.row((u32)c.a[2]) : w.find_person(c.issuer);
        if (from && (from->flags & PF_ALIVE))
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
