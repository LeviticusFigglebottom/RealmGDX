// Politics: realms (admin, cohesion, legitimacy, taxes, levies), war and peace, annexation, plots
// uncovered, injectors, armies (hourly), succession and revolt reactions. READ-ONLY intents.
#include <algorithm>
#include "pipeline.h"
#include "lairs.h"

namespace chr {
namespace {
constexpr fx tr(const Person& p, int t) { return FXR(p.traits[t], 100); }
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
i64 dist(i32 x0, i32 z0, i32 x1, i32 z1) {
    i64 dx = x1 - x0, dz = z1 - z0;
    return (i64)isqrt_u64((u64)(dx * dx + dz * dz));
}
fx war_curve(const World& w) {
    i64 y = year_of(w.tick);
    const std::string& c = w.P.war_curve;
    if (c == "rising") return fx_min(fx_from_int(2), fx_add(F(1, 2), FXR(y, 100)));
    if (c == "falling") return fx_max(F(3, 10), fx_sub(F(3, 2), FXR(y, 100)));
    if (c == "cyclic") { i64 m = y % 40 - 20; return fx_add(F(1, 2), FXR(m < 0 ? -m : m, 20)); }
    return FX_ONE;
}
// docs/VISION.md section 4: an imperial court's strength (below) wanes. After this long the old empire must hold
// by its own means like any realm, so no world stays one realm's for good (the vitality soak's convergence band).
constexpr i64 kImperialMandateTicks = 150LL * TICKS_PER_YEAR;
// A New Journey opens after a hundred years of history. "One vast realm; will it hold?" is a question only while it
// stands: in a world made of one vast realm (FF_MANDATE) every first realm has that strength for its first century, and
// the player arrives as it ends (cloud PR, 2026-12-23; without it the realm was gone by then in half the worlds).
constexpr i64 kFirstCenturyTicks = 100LL * TICKS_PER_YEAR;
bool imperial_strength(const World& w, const Faction& f, Tick now) {
    if (!w.P.politics_v2 || id_serial(f.id) != 1 || f.origin || w.P.bounded) return false;   // where no realm may be great there is no imperial court
    if ((f.flags & FF_MANDATE) && now < kFirstCenturyTicks) return true;
    return now < kImperialMandateTicks && (rng(w.R, 0, Stream::WG_Factions, 0x9000, 0) >> 32) % 3 == 0;
}

bool party_alive(const World& w, EntityId id) { return id && (w.party(id).flags & PTF_ALIVE); }
bool faction_alive(const World& w, EntityId id) { return id && (w.faction(id).flags & FF_ALIVE); }
std::vector<EntityId> neighbour_realms(const World& w, const Faction& f) {
    std::vector<EntityId> out;
    for (EntityId s : f.settlements)
        for (u32 j : w.routes[id_index(s)]) {
            EntityId o = w.settlements[j].owner;
            if (o && o != f.id && faction_alive(w, o)) out.push_back(o);
        }
    std::sort(out.begin(), out.end()); out.erase(std::unique(out.begin(), out.end()), out.end());
    return out;
}
EventId war_cause(const World& w, EntityId a, EntityId b) {
    for (auto& x : w.faction(a).wars) if (x.other == b) return x.cause;
    return 0;
}
void faction_decide(Ctx& c, const Faction& f, u32 pop, fx coh, fx wear, fx ls, fx war_boost, fx peace_boost, fx mean_op);

// ---------------------------------------------------------------- Roads up (politics.model=living)
// docs/VISION.md section 2.1 and docs/WORLD_VITALITY.md run F: a small realm's ways up to dominance, each from
// character and circumstance and each with a loop back, so no realm keeps what it wins for free.
//   1. Leagues: when a realm holds fear_share of the world's towns, its smaller neighbours band together against it
//      (OP_LEAGUE, EK_ALLIANCE_CALL naming the threat), by their rulers' temper and grudges: they send men to each
//      other's walls when it besieges one of them (intent_army), weigh their joint strength when they make war on
//      it, and call each other to its wars once together they outnumber it; a feared realm's own towns rise more
//      often (OP_UPRISING, past fear_share, by the square of its share). Loop back: a league forms against
//      WHOEVER grows, the riser included, and disbands once the threat falls under league_ease.
//   2. A conquest's momentum (apply.cpp OP_SIEGE): the town's share of the loser's treasury (it pays the next host)
//      and a lift to the victor's legitimacy (a wider court, war more likely through 3) that tapers to nothing as
//      the victor nears fear_share and fades as legitimacy drifts back to its mean. Loop back: every town adds
//      admin load, an overstretched court frays (cohesion) and its far towns rise (OP_UPRISING).
//   3. An able or beloved ruler (ruler_standing: wits and presence, the court's opinion, legitimacy) widens the
//      court's capacity and makes war more likely. Loop back: rulers die, and a succession costs legitimacy.
//   4. Claims by marriage (apply.cpp OP_SUCCEED): when a ruler dies, a realm bound to it by marriage whose ruling
//      house descends from the late ruler gains a claim (wars three times as likely); with no heir of the blood at
//      home, the descendant's realm takes the realm whole (a union), unless that would make it feared (then only
//      the claim). Loop back: a claim is spent at the peace that ends a war between the two (OP_MAKE_PEACE);
//      foreign towns are twice the work to rule and rise more often; a grown realm is met by a league.
//   5. Rich towns hire swords (kSellswordProsperity): prosperous trading towns of a realm not yet feared add paid
//      men to the levy. Loop back: the host's upkeep drains the treasury and a broke realm raises no host; a
//      feared realm's towns stop paying.
//   6. A breakaway that keeps going (apply.cpp OP_SIEGE): a realm that rose against another and takes a town from it
//      gains twice the momentum and a claim on its old lord. Loop back: as 1, 2 and 4.
// Tuned on the vitality soak (docs/WORLD_VITALITY.md run F): a league that forms before a realm is dominant stops
// most rises before they happen (a fear at 0.30-0.35 left a rise in 15-30% of runs); at 0.40 the realm may rise and
// the league pulls it back down.
// Feared (Params::fear_share): a realm holding over 40% of the world's towns, or over what the world's own rule lets its
// greatest realm hold (politics.max_realm_share) where that is less: in a land of a dozen lords a fifth of it is terrible
// (cloud PR, 2026-12-24; with one measure for all, the dozen lords' greatest held a quarter and was nobody's enemy).
fx league_ease(const World& w) { return fx_mul(w.P.fear_share, F(3, 4)); }   // the league disbands once it holds under three quarters of that
constexpr fx kStrikeMonthly = FXR(6, 100);   // a plot two months old: the monthly chance its leader, of ordinary temper, strikes (cloud U)
constexpr fx kLeagueChance = FXR(6, 100);     // monthly chance a neighbour's ruler of ordinary temper calls a league
// A feared realm is resented too: its towns rise more often (faction_decide). The soak held it at the league's fear: at 0.45-0.50 a frontier colony or a dark-age kingdom kept 0.8 of the world for
// a century (the convergence band); at 0.40 it does not.
constexpr fx kFearedPeace = FXR(10, 100);   // a feared realm's added monthly peace chance at fear_share (x share^2)
constexpr i32 kOverdue = 12;                  // ... and so many times, at any time, while a realm stands two towns or more over the rule: some hold them from the first map on
constexpr i32 kParting = 60;                  // so many times likelier a rising is while a realm at its limit has a new ruler
constexpr fx kCallToArms = FXR(25, 100);      // monthly chance a league member joins a partner's war on the threat
constexpr fx kSellswordProsperity = FXR(6, 10);   // a town at least this prosperous (and trading) hires swords

u32 held_towns(const World& w) {
    u32 n = 0;
    for (auto& g : w.factions) if (g.flags & FF_ALIVE) n += (u32)g.settlements.size();
    return n;
}
fx town_share(const World& w, EntityId id, u32 total) {
    return faction_alive(w, id) ? FXR((i64)w.faction(id).settlements.size(), std::max<u32>(1, total)) : 0;
}
// Towns a realm holds beyond the world's own rule (Params::bounded); 0 within it, negative while it has room.
i32 towns_over(const World& w, const Faction& f) { return w.P.bounded ? (i32)f.settlements.size() - w.towns_allowed() : INT32_MIN; }
// The threat a league treaty stands against: the target of the treaty's EK_ALLIANCE_CALL.
EntityId league_threat(const World& w, const War& t) {
    if (t.kind != TK_LEAGUE || !t.cause || id_index(t.cause) >= w.events.size()) return 0;
    return w.event(t.cause).actors[1].id;
}
EventId league_against(const World& w, const Faction& f, EntityId threat) {
    for (auto& t : f.treaties) if (t.kind == TK_LEAGUE && league_threat(w, t) == threat) return t.cause;
    return 0;
}
// The people of a league against `threat`: this realm's and every partner's bound to it against that threat.
u32 league_people(const World& w, const Faction& f, EntityId threat) {
    u32 n = w.realm_population(f.id);
    for (auto& t : f.treaties) if (league_threat(w, t) == threat && faction_alive(w, t.other)) n += w.realm_population(t.other);
    return n;
}
// The court's mean opinion of the ruler (-1..1).
fx court_opinion(const World& w, const Faction& f) {
    i64 op_sum = 0, op_n = 0;
    w.each_faction_living(f.id, [&](const Person& p) {
        if ((p.flags & PF_ALIVE) && p.liege == f.id && p.id != f.leader && p.role != ROLE_CHILD) { op_sum += w.opinion(p, f.leader); ++op_n; }
    });
    return op_n ? FXR(op_sum / op_n, 1000) : 0;
}
// An able or beloved ruler (-0.5..1): wits and presence above the ordinary (each 20..80, 50 the mean), half the court's
// opinion, and legitimacy above a half (which a conquest's momentum lifts).
fx ruler_standing(const World& w, const Faction& f, fx mean_op) {
    if (!f.leader) return 0;
    const Person& r = w.person(f.leader);
    fx s = FXR((i32)r.attributes[2] + (i32)r.attributes[3] - 100, 100);
    s = fx_add(s, fx_mul(F(1, 2), mean_op));
    s = fx_add(s, fx_sub(f.legitimacy, F(1, 2)));
    return fx_clamp(s, -F(1, 2), FX_ONE);
}
} // namespace

fx realm_tax_rate(const World& w, const Faction& f) {
    fx tax = F(2, 100);
    if (f.leader) tax = fx_mul(tax, fx_add(FX_ONE, fx_mul(F(1, 2), tr(w.person(f.leader), T_GREEDY))));
    if (!w.directives.empty()) {
        if (w.directive_of(f.id, DIR_RAISE_TAXES)) tax = fx_mul(tax, w.P.dir_tax_raise);
        else if (w.directive_of(f.id, DIR_LOWER_TAXES)) tax = fx_mul(tax, w.P.dir_tax_lower);
    }
    return tax;
}

// The levy a province bears without a murmur: two in a hundred where people live as they always did, more where they thrive (§20.22).
static fx tax_borne(const World& w, const Province& pv, EntityId realm) {
    i64 n = 0; fxl sum = 0;
    for (EntityId sid : pv.settlements) {
        const Settlement& s = w.settlement(sid);
        if (s.owner == realm) { sum += fxl_mul(fxl_from_int(s.population), fx_sub(s.prosperity, fx_mul(F(1, 2), s.unrest))); n += s.population; }
    }
    if (!n) return FX_ONE;
    return fx_mul(F(2, 100), fx_clamp(fx_add(F(1, 2), fx_narrow(sum / n)), F(1, 2), F(3, 2)));
}
constexpr i64 kTaxMemory = 3LL * TICKS_PER_YEAR;       // a governor complains of the same ruler's levy again after so long
// The turn of the year in one vast realm: a governor whose province is asked for a tenth more than it bears holds it against the ruler.
int election_day_of(EntityId realm) { return (int)((mix64(realm ^ 0x564F544553ull) >> 16) % 360); }
namespace {
constexpr int kInOffice = 42;       // what it is worth to have been there last year (a noble's wits and bearing are 100 in the middle)
constexpr int kVoteSpread = 14;     // the electors' whims
// How the electors weigh somebody: as at a ruler's death (intent_reaction, RK_SUCCESSION).
fx elector_score(const Person& p, RngCursor& r) {
    fx sc = fx_from_int(p.attributes[2] + p.attributes[3]);
    sc = fx_add(sc, fx_mul(fx_from_int(50), tr(p, T_AMBITIOUS)));
    return fx_add(fx_add(sc, p.fame), r.bell(fx_from_int(kVoteSpread)));
}
} // namespace
void elections_day(World& w, Tick t) {
    const int today = (int)day_of_year(t);
    for (size_t i = 0; i < w.factions.size(); ++i) {
        const EntityId fid = w.factions[i].id;
        if (election_day_of(fid) != today) continue;
        const Faction& f = w.faction(fid);
        if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !f.leader || f.settlements.empty() || (f.government != GOV_COUNCIL && f.government != GOV_FREE_CITY)) continue;
        const EntityId head = f.leader;
        if (w.is_player(head) || !(w.person(head).flags & PF_ALIVE)) continue;
        RngCursor r(w.R, fid, Stream::POL_Succession, 0xE1EC00000000ull + (u64)year_of(t));     // a key no reaction uses (they key by the reaction)
        EntityId best = 0; fx bs = FX_MIN;
        w.each_faction_living(fid, [&](const Person& p) {
            if (!(p.flags & PF_ALIVE) || (p.flags & PF_OUTLAW) || p.liege != fid || p.id == head || w.is_player(p.id)) return;
            if (!(p.office || p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL || p.role == ROLE_MERCHANT || p.role == ROLE_HEIR)) return;
            const i64 age = w.age_years(p.birth_tick);
            if (age < 25 || age > 75) return;
            const fx sc = elector_score(p, r);
            if (sc > bs) { bs = sc; best = p.id; }
        });
        if (!best) continue;                                              // nobody to stand: nothing to vote on
        fx hs = fx_add(elector_score(w.person(head), r), fx_from_int(kInOffice));
        hs = fx_add(hs, fx_mul(fx_from_int(40), fx_mul(fx_from_int(2), fx_sub(f.legitimacy, F(1, 2)))));     // a head who has lost the town's trust
        hs = fx_add(hs, fx_mul(fx_from_int(40), court_opinion(w, f)));
        const bool again = hs >= bs;
        const EntityId won = again ? head : best;
        const i64 share = std::clamp<i64>(50 + fx_round(again ? fx_sub(hs, bs) : fx_sub(bs, hs)) / 2, 51, 95);
        const EventId ev = w.emit(EK_ELECTION, f.capital, {{fid, AR_TARGET}, {won, AR_BENEFICIARY}, {again ? best : head, AR_VICTIM}}, f.last_succession, 0, FX_ONE, again ? F(25, 100) : F(45, 100), share);
        w.events.back().subkind = again ? 0 : 1;
        if (again) continue;
        Faction& g = w.faction(fid);
        if (g.heir == won) g.heir = 0;
        g.leader = won;
        Person& n = w.person(won);
        const EntityId office = n.office;
        n.role = ROLE_RULER; n.plot = 0; n.office = 0;
        Person& o = w.person(head);
        o.role = ROLE_NOBLE; o.plot = 0;                                   // he stays, and is somebody of the town again
        w.set_opinion(o, won, (i16)std::max<i32>(-1000, w.opinion(o, won) - 200));
        ++w.faction_gen;
        const EventId se = w.emit(EK_SUCCESSION, g.capital, {{fid, AR_TARGET}, {won, AR_BENEFICIARY}, {head, AR_VICTIM}}, ev, 0, FX_ONE, F(6, 10), 1);
        w.events.back().subkind = SH_VOTE;
        w.faction(fid).last_succession = se;
        w.witness(se);
        if (office) w.appoint_governor(office, se);
    }
}
void tax_day(World& w, Tick t) {
    for (size_t i = 0; i < w.factions.size(); ++i) {
        const EntityId fid = w.factions[i].id;
        const EntityId ruler = w.factions[i].leader;
        if (!ruler || !vast_realm(w, fid)) continue;
        const fx rate = realm_tax_rate(w, w.faction(fid));
        std::vector<std::pair<EntityId, EntityId>> who;           // {governor, province}
        w.each_faction_living(fid, [&](const Person& p) {
            if (!(p.flags & PF_ALIVE) || p.liege != fid || !p.office || p.id == ruler || (p.flags & PF_PLAYER)) return;
            for (auto& x : p.facts) if (x.subject == ruler && t - x.learned < kTaxMemory && w.event(x.event).kind == EK_HEAVY_TAXES) return;
            who.push_back({p.id, p.office});
        });
        for (auto& q : who) {
            const Province& pv = w.province(q.second);
            const fx borne = tax_borne(w, pv, fid);
            if (fx_mul(rate, F(10, 11)) < borne) continue;
            const EventId ev = w.emit(EK_HEAVY_TAXES, pv.capital, {{q.first, AR_VICTIM}, {ruler, AR_AGENT}, {fid, AR_TARGET}}, w.faction(fid).last_succession, 0,
                                      FX_ONE, F(15, 100), (i64)rate * 10000 / FX_ONE, (i64)borne * 10000 / FX_ONE);
            w.remember_wrong(ev, fid);
        }
    }
}

// Live cadence (§20.9): while a player is joined and time.live_politics_days < 30, the decision part of the
// faction and injector passes also runs every N days (decide_only), and every per-pass chance of both the monthly
// and the extra passes is divided by the passes per month, so the rate per month is kept. Otherwise FX_ONE and
// the monthly pass takes exactly the pre-knob path (no extra draw, no changed chance).
namespace {
fx live_chance_scale(const World& w) { return w.live_politics() ? FXR(1, w.live_passes_per_month()) : FX_ONE; }

// ---------------------------------------------------------------- P7 monthly: factions
void faction_pass(Ctx& c, bool decide_only) {
    const World& w = c.w;
    const Faction& f = w.faction(c.issuer);
    if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM) return;
    const fx ls = live_chance_scale(w);
    // A player in the world: the war-declaration chance is also multiplied by politics.live_war_boost.
    const fx war_boost = w.live_player() ? fx_mul(ls, w.P.live_war_boost) : FX_ONE;
    const fx peace_boost = w.live_player() ? fx_mul(ls, w.P.live_peace_boost) : FX_ONE;
    if (decide_only) {
        // Extra live pass: no stats (cohesion, legitimacy, treasury and weariness stay monthly), only the draws.
        if (!f.leader) return;
        faction_decide(c, f, w.realm_population(f.id), f.cohesion, f.war_weariness, ls, war_boost, peace_boost,
                       w.P.politics_living ? court_opinion(w, f) : 0);
        return;
    }
    u32 pop = w.realm_population(f.id);
    const Settlement& cap = w.settlement(f.capital);
    u32 cp = (u32)id_index(cap.province);
    const Person* ruler = f.leader ? &w.person(f.leader) : nullptr;
    // Taxes: Greedy rulers levy more (and pay for it in unrest, sys_economy.cpp); a tax directive scales it.
    // v2: imperial strength. On about a third of worlds (one WG_Factions draw on entity 0, key 0x9000, the same
    // every month) the first and greatest realm of the opening map has a court that can hold it: 2.5x admin
    // capacity, no extra load for foreign holdings, no overstretch fraying and a fifth of the uprisings. It holds,
    // weakened; elsewhere it must hold by its own means and mostly breaks.
    const bool strong = imperial_strength(w, f, c.tick);
    const fx tax = realm_tax_rate(w, f);
    fxl load = 0, income = 0;
    for (EntityId sid : f.settlements) {
        const Settlement& s = w.settlement(sid);
        u32 hops = w.province_hops[cp][id_index(s.province)];
        if (hops > 10) hops = 10;
        fx l1 = FXR((2 + s.tier) * (10 + 3 * hops), 40);
        // v2 politics (world.generator=v2): a holding of another culture is twice the work to rule.
        if (w.P.politics_v2 && !strong && s.culture != f.culture) l1 = fx_mul(l1, fx_from_int(2));
        load += l1;
        income += fxl_mul(fxl_from_int(s.population), fx_mul(s.prosperity, tax));
    }
    i32 wits_pres = ruler ? ruler->attributes[2] + ruler->attributes[3] : 60;
    fx capacity = fx_mul(w.P.admin_mult, fx_add(fx_add(fx_from_int(6), fx_mul(F(3, 2), fx_from_int(cap.tier))),
                                                fx_add(FXR(wits_pres, 40), fx_mul(fx_from_int(4), f.legitimacy))));
    if (strong) capacity = fx_mul(capacity, F(25, 10));
    fx mean_op = court_opinion(w, f);
    // Roads up 3 (living): an able or beloved ruler's court holds more (up to half again).
    if (w.P.politics_living && ruler) capacity = fx_mul(capacity, fx_add(FX_ONE, fx_mul(F(1, 2), fx_max(0, ruler_standing(w, f, mean_op)))));
    fx ratio = fx_div(capacity, fx_max(FX_ONE, fx_narrow(load)));
    fx dcoh = fx_mul(F(12, 10000), fx_sub(fx_min(ratio, fx_from_int(2)), FX_ONE));
    dcoh = fx_add(dcoh, fx_mul(F(15, 10000), fx_sub(f.legitimacy, F(1, 2))));
    dcoh = fx_add(dcoh, fx_mul(F(15, 10000), mean_op));
    dcoh = fx_sub(dcoh, fx_mul(F(3, 1000), f.war_weariness));
    // v2: an overstretched crown frays twice as fast (the realm is bigger than its court can hold).
    if (w.P.politics_v2 && !strong && ratio < FX_ONE) dcoh = fx_sub(dcoh, fx_mul(F(24, 10000), fx_sub(FX_ONE, ratio)));
    fx coh = fx_clamp(fx_add(f.cohesion, dcoh), F(2, 100), FX_ONE);
    fx lt = fx_add(F(1, 2), fx_mul(F(2, 10), fx_sub(f.cohesion, F(1, 2))));
    if (ruler) {
        lt = fx_add(lt, fx_mul(F(1, 10), FXR(ruler->attributes[3] - 50, 50)));
        lt = fx_add(lt, fx_mul(F(5, 100), tr(*ruler, T_PIOUS)));                // the temples bless him
    } else lt = fx_sub(lt, F(2, 10));
    fx legit = fx_clamp(fx_smooth(f.legitimacy, lt, F(1, 100)), 0, FX_ONE);
    fxl upkeep = f.army && party_alive(w, f.army) ? fxl_mul(fxl_from_int(w.party(f.army).troops), F(5, 100)) : 0;
    fx wear = f.wars.empty() ? fx_mul(f.war_weariness, F(9, 10))
                             : fx_add(f.war_weariness, f.army ? F(2, 100) : F(3, 100));
    wear = fx_clamp(wear, 0, FX_ONE);
    c.emit(OP_FACTION_STATS, f.id, coh, legit, (i64)((u64)(u32)capacity | ((u64)(u32)fx_narrow(load) << 32)), wear);
    c.emit(OP_FACTION_STATS, f.id, f.treasury + income - upkeep, 0, 0, 0, 0, 1);
    if (!ruler) return;
    faction_decide(c, f, pop, coh, wear, ls, war_boost, peace_boost, mean_op);
}
} // namespace

void intent_faction(Ctx& c) { faction_pass(c, false); }
void intent_faction_live(Ctx& c) { faction_pass(c, true); }

namespace {
// The realm's draws (peace, war, levy, annexation, fealty, plot). ls scales every chance (FX_ONE: unchanged);
// war_boost / peace_boost (ls times politics.live_war_boost / live_peace_boost with a player joined, else FX_ONE)
// scale war declaration and peace instead.
void faction_decide(Ctx& c, const Faction& f, u32 pop, fx coh, fx wear, fx ls, fx war_boost, fx peace_boost, fx mean_op) {
    const World& w = c.w;
    const Person* ruler = &w.person(f.leader);
    // A player's realm makes no war, peace, league or union its ruler did not order (cloud U): the draws are made as for any
    // realm, so nothing else in the month shifts, and what they would decide is left to him (players.cpp).
    const bool played = w.is_player(f.leader);
    // DIRV: null in every world without directives; a realm may hold a make-peace and a muster decree together.
    const Directive* dir_peace = w.directives.empty() ? nullptr : w.directive_of(f.id, DIR_MAKE_PEACE);
    const Directive* dir_muster = w.directives.empty() ? nullptr : w.directive_of(f.id, DIR_MUSTER);
    // v2 uprisings need the capital's province and the realm's imperial strength (the same pure counter draw as
    // faction_pass: rng() on a fixed key, so recomputing it here is identical and consumes nothing).
    const u32 cp = (u32)id_index(w.settlement(f.capital).province);
    const bool strong = imperial_strength(w, f, c.tick);
    RngCursor rw = c.rng(Stream::POL_War), rdp = c.rng(Stream::POL_Diplomacy), rj = c.rng(Stream::POL_Justice);
    // v2: politics.max_realm_share holds in play too, not only at worldgen: over = share of the world's people / cap.
    fx over = 0;
    if (w.P.politics_v2) {
        u64 all = 0;
        for (auto& s : w.settlements) all += s.population;
        over = fx_div(FXR(pop, std::max<u64>(1, all)), fx_max(F(5, 100), w.P.max_realm_share));
    }
    std::vector<EntityId> nbs = neighbour_realms(w, f);
    for (auto& war : f.wars) {                                   // peace
        fx p = fx_add(F(2, 100), fx_mul(F(15, 100), wear));
        if (ruler->traits[T_KIND] > 0) p = fx_add(p, fx_mul(F(5, 100), tr(*ruler, T_KIND)));
        p = fx_sub(p, fx_mul(F(2, 100), fx_max(0, tr(*ruler, T_BOLD))));
        if (w.pacted(f.id, war.other)) p = fx_add(p, F(5, 100));
        if (w.P.politics_v2) {
            // v2: wars are fought for a few towns, not to the last: each town taken in this war (War.kind counts
            // them under v2) brings peace nearer, and so does a war older than three years.
            p = fx_add(p, fx_mul(F(10, 100), fx_from_int(war.kind)));
            if (c.tick - war.since > 3 * TICKS_PER_YEAR) p = fx_add(p, F(4, 100));
        }
        // Roads up, loop back (cloud Z, 2026-12-22): a realm already feared (holding fear_share of the world's towns)
        // sues for peace more readily, by the square of its share over fear_share: its wars end before it swallows
        // a weakened rival whole (v2 shattered_provinces: the second realm took the leagued first and held 0.8).
        if (w.P.politics_living) {
            const u32 held_p = held_towns(w);
            const fx mine_p = town_share(w, f.id, held_p);
            if (mine_p >= w.P.fear_share) { fx r = fx_div(mine_p, w.P.fear_share); p = fx_add(p, fx_mul(kFearedPeace, fx_mul(r, r))); }
        }
        // A make-peace directive raises the chance of the SAME draw (no extra draw) and becomes a cause of the treaty.
        const EventId by = dir_peace ? dir_peace->event : 0;
        if (by) p = fx_add(p, w.P.dir_peace_bonus);
        p = fx_max(F(5, 1000), p);
        if (peace_boost != FX_ONE) p = fx_mul(p, peace_boost);
        // A realm that is losing to a player's cannot end the war by itself: it sues, and he names the price (players.cpp
        // terms_check). One that is ahead or even may still let it go.
        const bool his_to_end = !played && faction_alive(w, war.other) && w.is_player(w.faction(war.other).leader) && war_score(w, war.other, f.id) > 0;
        if (rdp.chance(p) && (!played || by) && !his_to_end) { c.emit(OP_MAKE_PEACE, war.other, (i64)by, 0, 0, 0, war.cause); break; }
    }
    // Roads up 1 and 3 (politics.model=living): leagues against the strongest, and the ruler's standing.
    const bool living = w.P.politics_living;
    const u32 held = living ? held_towns(w) : 0;
    const fx standing = living ? ruler_standing(w, f, mean_op) : 0;
    const i32 too_many = towns_over(w, f);                  // the world's rule counts towns, as the map shows them
    if (living) {
        RngCursor rl = c.rng(Stream::POL_Policy);
        const fx mine = town_share(w, f.id, held);
        bool acted = false;
        for (auto& t : f.treaties) {                             // a league whose threat has waned disbands
            if (t.kind != TK_LEAGUE) continue;
            EntityId th = league_threat(w, t);
            if (!faction_alive(w, th) || town_share(w, th, held) < league_ease(w)) { c.emit(OP_LEAGUE, th, 1, 0, 0, 0, t.cause); acted = true; break; }
        }
        // Call to arms: a league partner is at war with the threat and the league together outnumbers it, so this
        // realm joins the war (Loyal rulers keep faith, Kind ones hang back). The war's cause is the league. (A weaker
        // league does not march; it sends men to its partners' walls instead: intent_army's siege.)
        for (auto& t : f.treaties) {
            if (acted || t.kind != TK_LEAGUE || over > FX_ONE || f.wars.size() >= 2) continue;   // as any war: the share cap
            EntityId th = league_threat(w, t);
            if (!faction_alive(w, th) || w.at_war(f.id, th) || w.pacted(f.id, th) || !w.at_war(t.other, th)) continue;
            if (league_people(w, f, th) < w.realm_population(th)) continue;   // only when together they outnumber it
            fx p = fx_mul(kCallToArms, fx_add(FX_ONE, fx_sub(fx_mul(F(1, 2), tr(*ruler, T_LOYAL)), fx_mul(F(1, 2), tr(*ruler, T_KIND)))));
            if (rl.chance(p) && !played) c.emit(OP_DECLARE_WAR, th, 0, 0, 0, 0, t.cause);
            acted = true;                                        // one call answered (or refused) a month
        }
        // The strongest neighbour, if it holds over fear_share of the world's towns and twice this realm's share,
        // is feared: the ruler may call (or join) a league against it with another of its smaller neighbours.
        EntityId th = 0; fx ts = 0;
        for (EntityId o : nbs) { fx sh = town_share(w, o, held); if (sh > ts) { ts = sh; th = o; } }
        if (!acted && th && ts >= w.P.fear_share && fx_mul(mine, fx_from_int(2)) < ts && !league_against(w, f, th) && !w.pacted(f.id, th)) {
            const Faction& tf = w.faction(th);
            // Temper: Bold, Hot and Ambitious rulers move against a rising power, Kind ones less; a grudge against
            // its ruler doubles the chance, a friendship nearly stops it.
            fx p = fx_mul(kLeagueChance, fx_max(F(2, 10), fx_add(FX_ONE, fx_mul(F(1, 2), fx_sub(fx_add(fx_add(tr(*ruler, T_BOLD), tr(*ruler, T_HOT)),
                                                                                                         tr(*ruler, T_AMBITIOUS)), tr(*ruler, T_KIND))))));
            if (tf.leader) p = fx_mul(p, fx_clamp(fx_sub(FX_ONE, FXR(w.opinion(*ruler, tf.leader), 1000)), F(2, 10), fx_from_int(2)));
            p = fx_mul(p, fx_div(ts, w.P.fear_share));                // the bigger the threat, the sooner
            if (ls != FX_ONE) p = fx_mul(p, ls);
            if (rl.chance(p)) {
                // The partner: another smaller neighbour of the threat, not at war with this realm, whose ruler
                // thinks worst of the threat's ruler (then lowest id); already in a league against it, preferred.
                std::vector<EntityId> tnbs = neighbour_realms(w, tf);
                EntityId best = 0; i64 bk = 0;
                for (EntityId g : tnbs) {
                    if (g == f.id || !faction_alive(w, g) || w.at_war(f.id, g) || w.pacted(f.id, g)) continue;
                    const Faction& gf = w.faction(g);
                    if (w.is_player(gf.leader)) continue;          // nobody swears for him: he calls a league, or none (players.cpp)
                    if (!gf.leader || fx_mul(town_share(w, g, held), fx_from_int(2)) >= ts) continue;
                    i64 k = (tf.leader ? -(i64)w.opinion(w.person(gf.leader), tf.leader) : 0) + (league_against(w, gf, th) ? 5000 : 0);
                    if (!best || k > bk) { best = g; bk = k; }
                }
                // The league's cause: the threat's latest war, when it is at war (what made its neighbours afraid).
                EventId why = 0; Tick since = -1;
                for (auto& x : tf.wars) if (x.since > since) { since = x.since; why = x.cause; }
                if (best && !played) c.emit(OP_LEAGUE, th, 0, (i64)best, (i64)ts, 0, why);
            }
        }
    }
    if (f.wars.size() < 2 && over <= FX_ONE && too_many < 0) {                   // war (v2: never past the share cap)
        fx temper = fx_add(FX_ONE, fx_mul(F(1, 2), fx_add(tr(*ruler, T_BOLD), tr(*ruler, T_AMBITIOUS))));
        temper = fx_max(F(1, 10), fx_sub(temper, fx_mul(F(3, 10), tr(*ruler, T_KIND))));
        if (living) temper = fx_mul(temper, fx_add(FX_ONE, standing));    // an able, beloved or victorious ruler
        for (EntityId o : nbs) {
            if (w.at_war(f.id, o) || w.pacted(f.id, o)) continue;
            u32 their = w.realm_population(o), ours = pop;
            EventId league = living ? league_against(w, f, o) : 0;
            if (living) {
                // A league weighs its joint strength against the threat, and deters the threat from its members.
                if (league) ours = league_people(w, f, o);
                if (league_against(w, w.faction(o), f.id)) their = league_people(w, w.faction(o), f.id);
            }
            fx rr = fx_clamp(FXR(ours, their ? their : 1), 0, fx_from_int(3));
            bool claim = std::binary_search(f.claims.begin(), f.claims.end(), o);
            fx p = fx_mul(fx_mul(F(12, 1000), war_curve(w)), fx_mul(temper, rr));
            if (claim) p = fx_mul(p, fx_from_int(3));
            if (league) p = fx_mul(p, fx_from_int(2));             // a league presses its war on the threat
            if (coh < F(3, 10)) p = fx_mul(p, F(3, 10));
            // Grudges: the ruler's own opinion of the rival ruler.
            const Faction& of = w.faction(o);
            if (of.leader) p = fx_mul(p, fx_clamp(fx_sub(FX_ONE, FXR(w.opinion(*ruler, of.leader), 1000)), F(3, 10), fx_from_int(2)));
            if (war_boost != FX_ONE) p = fx_mul(p, war_boost);
            if (rw.chance(p) && !played) { c.emit(OP_DECLARE_WAR, o, 0, 0, 0, 0, league); break; }
        }
    }
    if (!f.wars.empty() && !party_alive(w, f.army) && (f.treasury > 0 || (w.P.politics_v2 && pop >= 800))) {
        // Levies answer in proportion to cohesion; Bold rulers call up more men.
        fx levy = fx_mul(fx_add(F(6, 10), fx_mul(F(4, 10), coh)), fx_add(FX_ONE, fx_mul(F(2, 10), tr(*ruler, T_BOLD))));
        if (dir_muster) levy = fx_mul(levy, w.P.dir_muster_levy);   // muster directive
        i64 troops = fxl_floor(fxl_mul(fxl_from_int(pop * 25 / 1000), levy));
        i64 afford = fxl_floor(f.treasury) / 2;
        if (living && town_share(w, f.id, held) < w.P.fear_share) {
            // Roads up 5: prosperous trading towns hire swords of their own purse, up to half their own levy again, for a
            // realm not yet feared (a great realm's towns see no need to pay for its wars).
            for (EntityId sid : f.settlements) {
                const Settlement& s = w.settlement(sid);
                if (s.tier < 2 || !s.caravans || s.prosperity < kSellswordProsperity) continue;
                i64 hired = fx_floor(fx_mul(fx_from_int((i32)(s.population * 25 / 1000)),
                                            fx_sub(s.prosperity, F(1, 2))));
                troops += hired; afford += hired;
            }
        }
        // v2: a small realm still calls out its townsfolk (at least 40 men once it has 800 souls), paid or not.
        if (w.P.politics_v2 && pop >= 800) { if (troops < 40) troops = 40; if (afford < 40) afford = 40; }
        c.emit(OP_RAISE_ARMY, f.id, troops < afford ? troops : afford, 0, 0, 0, f.wars[0].cause);
    }
    // Roads up, loop back (cloud PR, 2026-12-23): nobody joins a feared crown of their own will. Where two or three realms
    // are left no league can form, and what rose against the great one was annexed or swore fealty to it again within
    // years (frontier_colonies: one realm kept two thirds of the world for a century). It must win its towns by war.
    const bool shunned = living && !strong && (too_many >= 0 || town_share(w, f.id, held) >= w.P.fear_share);
    if (f.wars.empty() && !shunned)                              // peaceful annexation of a weak neighbour
        for (EntityId o : nbs) {
            const Faction& t = w.faction(o);
            if (w.realm_population(o) * 4 >= pop || t.cohesion >= F(1, 2) || w.pacted(f.id, o)) continue;
            fx pa = fx_mul(F(2, 100), fx_add(FX_ONE, tr(*ruler, T_AMBITIOUS)));
            if (ls != FX_ONE) pa = fx_mul(pa, ls);
            if (rdp.chance(pa) && !played) { c.emit(OP_ANNEX, o); break; }
        }
    {                                                            // free holds along the roads swear fealty (S10)
        EntityId cand = 0;
        for (EntityId sid : f.settlements)
            for (u32 j : w.routes[id_index(sid)]) {
                const Settlement& o = w.settlements[j];
                if (!o.owner && o.population > 0 && (!cand || o.id < cand)) cand = o.id;
            }
        if (cand && !shunned) {
            RngCursor rc = c.rng(Stream::POL_Colony);
            fx p = fx_mul(F(15, 1000), fx_add(FX_ONE, fx_mul(F(1, 2), tr(*ruler, T_AMBITIOUS))));
            p = fx_mul(p, fx_max(F(2, 10), fx_add(F(1, 2), f.legitimacy)));
            if (ls != FX_ONE) p = fx_mul(p, ls);
            if (rc.chance(p)) c.emit(OP_JOIN_COLONY, cand);
        }
    }
    // Roads up, the loop back on whoever rose: a feared realm's towns take heart from its rivals and rise more often,
    // by twice the square of its share over fear_share (twice at a half, five times at 0.8). It bites even when
    // no rival is left to call a league (a league needs two). An imperial court that can hold its realm (`strong`:
    // the opening map's first realm on about a third of worlds, within kImperialMandateTicks) did not rise, and its
    // towns are used to it: it is spared, as it is spared most uprisings.
    fx feared = FX_ONE;
    if (living && !strong) {
        const fx mine = town_share(w, f.id, held);
        if (mine >= w.P.fear_share) { fx r = fx_div(mine, w.P.fear_share); feared = fx_mul(fx_from_int(2), fx_mul(r, r)); }
    }
    if (w.P.politics_v2 && f.settlements.size() >= 2) {
        // v2: a town held against its grain may rise and declare itself free (OP_UPRISING): towns of another
        // culture, unquiet towns and cities far from the court, more often when the crown's cohesion is low.
        // One draw per town on POL_Plot keyed by the town (plots otherwise draw per person).
        // A realm as great as the world's rule allows comes apart when its ruler dies: for a season after a succession its far lords
        // ask why they should kneel again (a partition; cloud PR, 2026-12-24). Without it the greatest stand at their limit for ever.
        const bool parting = too_many >= 0 && f.last_succession && c.tick - w.event(f.last_succession).tick < 4 * TICKS_PER_MONTH;
        for (EntityId sid : f.settlements) {
            if (sid == f.capital) continue;
            const Settlement& s = w.settlement(sid);
            if (s.besieger || s.population < 150) continue;
            u32 hops = w.province_hops[cp][id_index(s.province)];
            fx p = fx_mul(F(25, 100000), fx_sub(FX_ONE, fx_mul(F(8, 10), coh)));
            if (strong) p = fx_mul(p, F(20, 100));
            if (over > F(8, 10)) p = fx_mul(p, fx_mul(fx_from_int(3), fx_mul(over, over)));   // near or past the cap
            if (feared != FX_ONE) p = fx_mul(p, feared);
            if (parting) p = fx_mul(p, fx_from_int(kParting));
            else if (too_many > 1) p = fx_mul(p, fx_from_int(kOverdue));
            p = fx_mul(p, fx_add(FX_ONE, fx_mul(fx_from_int(2), s.unrest)));
            if (s.culture != f.culture) p = fx_mul(p, fx_from_int(2));
            if (s.tier >= 2) p = fx_mul(p, F(3, 2));
            if (hops >= 2) p = fx_mul(p, F(3, 2));
            RngCursor ru(w.R, sid, Stream::POL_Plot, (u64)c.tick);
            // There a rising is no single town's: its neighbours go with it, a quarter of the realm or half of what is too much.
            if (ru.chance(p)) { c.emit(OP_UPRISING, sid, too_many > 0 || parting ? std::max<i32>(too_many / 2, (i32)f.settlements.size() / 4) : 0); break; }
        }
    }
    if (f.plot) {                                                // the court may uncover the plot
        const Situation& s = w.situation(f.plot);
        if (living && plot_may_strike(w, f.id)) {                // the plotters' own blow for the crown (players.cpp apply_strike)
            RngCursor rk(w.R, s.wanting[0], Stream::POL_Plot, 0x57A1ull << 32 | (u64)(u32)(c.tick / TICKS_PER_DAY));
            const Person& ld = w.person(s.wanting[0]);
            fx ps = fx_mul(kStrikeMonthly, fx_max(F(3, 10), fx_add(FX_ONE, fx_add(tr(ld, T_BOLD), fx_mul(F(1, 2), tr(ld, T_AMBITIOUS))))));
            if (ls != FX_ONE) ps = fx_mul(ps, ls);
            if (rk.chance(ps)) { c.emit(OP_STRIKE, f.id, rk.unit()); return; }
        }
        fx p = plot_leak(w, s);
        if (ls != FX_ONE) p = fx_mul(p, ls);
        if (rj.chance(p)) {
            bool execute = ruler->traits[T_KIND] < -20 || rj.unit() < F(3, 10);
            c.emit(OP_REVEAL_PLOT, s.id, execute ? 1 : 0);
        }
    }
}

} // namespace

// The chance a month that the court finds the plot out by itself.
fx plot_leak(const World& w, const Situation& s) {
    i64 members = 0;
    w.each_faction_living(s.subjects[0], [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.plot == s.id) ++members; });
    const Person& lead = w.person(s.wanting[0]);
    const fx p = fx_add(F(15, 1000), FXR(members, 160));          // bigger plots leak
    return fx_max(F(1, 100), fx_sub(p, fx_mul(F(2, 100), tr(lead, T_HONEST) < 0 ? -tr(lead, T_HONEST) : 0)));
}

// ---------------------------------------------------------------- P7 monthly: injectors (and live passes, §20.9)
void intent_injector(Ctx& c) {
    const World& w = c.w;
    const Province& pv = w.province(c.issuer);
    if (pv.settlements.empty()) return;
    const fx ls = live_chance_scale(w);
    auto sc = [&](fx p) { return ls == FX_ONE ? p : fx_mul(p, ls); };
    const fx still = standstill_scale(w, c.tick);           // lairs.h: a map that has not moved for fifty years gets more shocks
    auto ij = [&](fx p) { return still == FX_ONE ? sc(p) : fx_mul(sc(p), still); };
    RngCursor r = c.rng(Stream::INJ_Roll);
    bool plague = r.chance(ij(F(1, 1000))), drought = r.chance(ij(F(2, 1000))), strike = r.chance(ij(F(1, 1000)));
    u32 pick = r.below((u32)pv.settlements.size());
    if (w.P.inj_plague && plague && pv.plague_until <= c.tick) c.emit(OP_INJECTOR, pv.id, 0, 12 * TICKS_PER_MONTH);
    if (w.P.inj_drought && drought && pv.drought_until <= c.tick) c.emit(OP_INJECTOR, pv.id, 1, 6 * TICKS_PER_MONTH);
    if (w.P.inj_ore && strike) c.emit(OP_INJECTOR, pv.id, 2, (i64)pv.settlements[pick]);
    if (w.P.politics_living && w.P.economy_living) {       // draws of their own: a classic world's are untouched (lairs.cpp)
        RngCursor more(w.R, pv.id, Stream::INJ_Roll, (u64)c.tick ^ (0x4D4F5645ull << 32));   // "MOVE"
        const bool beasts = more.chance(ij(F(1, 1000))), prophet = more.chance(ij(F(1, 1000)));
        if (w.P.inj_migration && beasts) c.emit(OP_INJECTOR, pv.id, INK_MONSTER_MIGRATION);
        if (w.P.inj_prophet && prophet) c.emit(OP_INJECTOR, pv.id, INK_PROPHET);
    }
    // Colony founding (S10): in a town that owes nobody fealty, its most ambitious free notable may
    // gather the free holds of the province under a charter (POL_Colony, scaled by
    // politics.colony_founding). Bigger towns and more ambitious founders move first.
    bool free_land = false;
    for (EntityId sid : pv.settlements) if (!w.settlement(sid).owner && w.settlement(sid).population >= 120) free_land = true;
    if (!free_land) return;
    RngCursor rc = c.rng(Stream::POL_Colony);
    for (EntityId sid : pv.settlements) {
        const Settlement& s = w.settlement(sid);
        if (s.owner || s.population < 120) continue;
        const Person* best = nullptr;
        w.each_settlement_living(sid, [&](const Person& p) {
            if (!(p.flags & PF_ALIVE) || p.liege || p.residence != sid || (p.flags & PF_OUTLAW) || p.role == ROLE_CHILD) return;
            if (w.age_years(p.birth_tick) < 20) return;
            if (!best || p.traits[T_AMBITIOUS] > best->traits[T_AMBITIOUS]) best = &p;
        });
        if (!best) continue;
        fx p = fx_mul(F(2, 1000), fx_add(FX_ONE, tr(*best, T_AMBITIOUS)));
        p = fx_mul(p, fx_clamp(FXR(s.population, 300), F(1, 2), fx_from_int(2)));
        p = sc(p);
        if (rc.chance(p)) { c.emit(OP_FOUND_COLONY, sid, (i64)best->id); return; }
    }
}

// ---------------------------------------------------------------- P4 hourly: armies
void intent_army(Ctx& c) {
    const World& w = c.w;
    const Party& a = w.party(c.issuer);
    if (!(a.flags & PTF_ALIVE)) return;
    if (a.flags & PTF_IN_BUBBLE) return;                          // fighting an instanced battle: held until it closes
    if (!faction_alive(w, a.owner)) { c.emit(OP_DISBAND, a.id); return; }
    const Faction& f = w.faction(a.owner);
    auto move_to = [&](i32 tx, i32 tz) {
        i64 d = dist(a.x, a.z, tx, tz), step = (i64)a.speed * TICKS_PER_HOUR;
        if (w.P.army_speed != FX_ONE && w.live_player()) step = std::max<i64>(1, step * (i64)w.P.army_speed / (i64)FX_ONE);
        if (w.road_weather.host_loss && w.road_weather_at(a.x, a.z)) step = std::max<i64>(1, step * (10000 - w.road_weather.host_loss) / 10000);   // §20.18
        if (d <= step) c.emit(OP_ARMY_MOVE, a.id, tx, tz);
        else c.emit(OP_ARMY_MOVE, a.id, a.x + (tx - a.x) * step / d, a.z + (tz - a.z) * step / d);
    };
    const Settlement& home = w.settlement(a.home);
    if (f.wars.empty()) {
        const bool mustered = !w.directives.empty() && w.directive_of(f.id, DIR_MUSTER);   // a muster directive keeps the host under arms at home
        if (dist(a.x, a.z, home.x, home.z) < 800) { if (!mustered) c.emit(OP_DISBAND, a.id); }
        else move_to(home.x, home.z);
        return;
    }
    for (EntityId oid : w.live_armies) {                          // meet an enemy host within 1 km
        const Party& o = w.party(oid);
        if (o.id == a.id || !w.at_war(a.owner, o.owner)) continue;
        if (o.flags & PTF_IN_BUBBLE) continue;                    // in an instanced battle: not met here
        { i64 dx = (i64)o.x - a.x, dz = (i64)o.z - a.z; if (dx * dx + dz * dz >= 16001ll * 16001ll) continue; }   // isqrt > 16000
        if (a.id < o.id) {
            RngCursor rb = c.rng(Stream::POL_Battle);
            fx ra = rb.bell(F(25, 100)), rb2 = rb.bell(F(25, 100));
            fx da = rb.unit(), db = rb.unit();                    // commanders' fate
            c.emit(OP_BATTLE, o.id, ra, rb2, da, db, war_cause(w, a.owner, o.owner));
        }
        return;                                                   // the lower id initiates
    }
    if (!w.directives.empty()) {                                  // a decree war (cloud U, players.cpp): no draw
        if (war_host_holds(w, a)) return;                         // the host waits at home until the morning
        if (const EntityId o = war_intercept(w, a)) {             // the realm the decree named goes out to meet it
            move_to(w.party(o).x, w.party(o).z);
            return;
        }
    }
    EntityId goal = a.goal;
    if (!goal || !w.at_war(a.owner, w.settlement(goal).owner) || empty_place(w, w.settlement(goal))) {
        goal = 0; i64 best = -1;
        for (auto& s : w.settlements) {
            if (!w.at_war(a.owner, s.owner) || empty_place(w, s)) continue;
            i64 dx = (i64)s.x - a.x, dz = (i64)s.z - a.z, d2 = dx * dx + dz * dz;
            if (best >= 0 && d2 >= (best + 1) * (best + 1)) continue;      // isqrt(d2) > best: cannot win (exact)
            i64 d = (i64)isqrt_u64((u64)d2);
            if (best < 0 || d < best) { best = d; goal = s.id; }
        }
        if (!goal) { move_to(home.x, home.z); return; }
        c.emit(OP_ARMY_TARGET, goal);
    }
    const Settlement& g = w.settlement(goal);
    if (dist(a.x, a.z, g.x, g.z) <= 800) {
        // Siege: weeks for a hamlet, months for a walled town (at least 10 days).
        i64 defenders = (i64)g.garrison * (1 + 2 * g.walls) + 20;
        if (w.P.politics_v2) defenders += (i64)g.population / 25 * (1 + g.walls);   // v2: the townsfolk man the walls
        if (w.P.politics_living && g.owner && league_against(w, w.faction(g.owner), a.owner)) {
            // Roads up 1: a league sends men to a partner's walls against the threat (up to three times the defence).
            const u32 own = w.realm_population(g.owner);
            defenders = fx_floor(fx_mul(fx_from_int((i32)std::min<i64>(defenders, 1 << 14)),
                                        fx_clamp(FXR(league_people(w, w.faction(g.owner), a.owner), own ? own : 1), FX_ONE, fx_from_int(3))));
        }
        fx prog = fx_div(FXR(a.troops, defenders), fx_from_int(4000));
        RngCursor rs = c.rng(Stream::FIRE_Ignite, goal);         // will the town be put to the torch?
        fx hour = fx_min(prog, F(1, 240));
        if (w.P.siege_rate != FX_ONE && w.live_player()) hour = fx_mul(hour, w.P.siege_rate);
        // §20.18: a host that lies before a town in deep mud or snow digs and carries by so much less.
        if (w.road_weather.host_loss && w.road_weather_at(g.x, g.z)) hour = fx_mul(hour, FXR(10000 - w.road_weather.host_loss, 10000));
        // A decree war (cloud U, players.cpp): a realm whose host is beaten and gone cannot hold a town for months. Its
        // siege is over within politics.war_siege_days, so a war already lost comes to its end.
        if (!w.directives.empty() && directive_war(w, a.owner, g.owner) && !party_alive(w, w.faction(g.owner).army))
            hour = fx_max(hour, fx_div(FX_ONE, fx_from_int(24 * w.P.war_siege_days)) + 1);
        c.emit(OP_SIEGE, goal, hour, rs.unit(), 0, 0, war_cause(w, a.owner, g.owner));
    } else move_to(g.x, g.z);
}

// ---------------------------------------------------------------- P1 reactions
void intent_reaction(Ctx& c) {
    const World& w = c.w;
    const Reaction& re = *c.reaction;
    if (!faction_alive(w, re.target)) return;
    const Faction& f = w.faction(re.target);
    if (re.kind == RK_SUCCESSION) {
        // A claimant a player crowned (OP_P_SEAT, SH_CLAIM) after the late ruler's death already sits: the realm's
        // own succession does not unseat them. Only a claim does this, so a world without OP_P_SEAT is unchanged.
        if (f.leader && w.person_exists(f.leader) && (w.person(f.leader).flags & PF_ALIVE) && f.last_succession &&
            w.event(f.last_succession).kind == EK_SUCCESSION && w.event(f.last_succession).subkind == SH_CLAIM &&
            w.event(f.last_succession).actors[1].id == f.leader) return;
        RngCursor rs = RngCursor(w.R, re.target, Stream::POL_Succession, (u64)re.seq);   // key = reaction seq (unique)
        auto ok = [&](EntityId id) { return id && w.person_exists(id) && (w.person(id).flags & PF_ALIVE) && w.person(id).liege == f.id; };
        EntityId pick = 0;
        if (f.succession_law == SUCC_PRIMOGENITURE) {
            if (ok(f.heir)) pick = f.heir;
            else {                                                 // the late ruler's eldest living child
                Tick bt = 0;
                w.each_faction_living(f.id, [&](const Person& p) {
                    if (p.parent == f.leader && ok(p.id) && (!pick || p.birth_tick < bt)) { pick = p.id; bt = p.birth_tick; }
                });
            }
        }
        EntityId best = 0, second = 0; fx bs = FX_MIN, ss = FX_MIN;
        w.each_faction_living(f.id, [&](const Person& p) {         // electors weigh the great nobles
            if (!(p.flags & PF_ALIVE) || p.liege != f.id || p.id == f.leader || !(p.office || p.role == ROLE_HEIR)) return;
            fx sc = fx_from_int(p.attributes[2] + p.attributes[3]);
            sc = fx_add(sc, fx_mul(fx_from_int(50), tr(p, T_AMBITIOUS)));
            sc = fx_add(fx_add(sc, p.fame), rs.bell(fx_from_int(20)));
            if (sc > bs) { second = best; ss = bs; best = p.id; bs = sc; }
            else if (sc > ss) { second = p.id; ss = sc; }
        });
        if (!pick) pick = best;
        EntityId claimant = 0;
        bool young = pick && w.age_years(w.person(pick).birth_tick) < 16;
        if ((f.succession_law == SUCC_ELECTIVE || young) && rs.chance(F(25, 100))) {
            EntityId cand = pick == best ? second : best;
            if (cand && w.person(cand).traits[T_AMBITIOUS] > 0) claimant = cand;
        }
        // Where nobody of the late ruler's own house takes the seat the lords weigh each other: whose name came second (§20.22).
        const EntityId rival = pick && pick == best && second && w.person(pick).parent != f.leader && vast_realm(w, f.id) ? second : 0;
        c.emit(OP_SUCCEED, f.id, (i64)pick, (i64)claimant, (i64)rival, 0, re.cause);
    } else if (re.kind == RK_RESPOND_REVOLT) {
        EntityId rebel = w.event(re.cause).actors[0].id;
        if (!faction_alive(w, rebel)) return;
        RngCursor rw = RngCursor(w.R, re.target, Stream::POL_RevoltResponse, (u64)re.seq);
        fx p = F(6, 10);
        if (f.leader) {
            const Person& r = w.person(f.leader);
            p = fx_sub(fx_add(p, fx_mul(F(1, 2), tr(r, T_BOLD))), fx_mul(F(1, 4), tr(r, T_KIND)));
        }
        if (rw.chance(p)) c.emit(OP_DECLARE_WAR, rebel, 0, 0, 0, 0, re.cause);
        else c.emit(OP_RESPOND_REVOLT, rebel, 0, 0, 0, 0, re.cause);
    }
}
} // namespace chr
