// Economy (8 goods), caravans as Parties, and abstract settlement fire (SIM_CONTRACT §12).
// Intents are READ-ONLY over World and emit Commands; the appliers below run serially.
// Every literal is an exact rational (FXR) so formulas are bit-identical on every build; formula
// order is part of the golden (§3.2).
#include <algorithm>
#include "pipeline.h"
#include "situations.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
constexpr fx tr(const Person& p, int t) { return FXR(p.traits[t], 100); }
//                                   STAPLE     FARE        FUEL        BUILD      METAL      TOOL       CLOTH      LUXURY
constexpr fx kRate[NUM_GOODS]    = {F(46, 10), F(32, 10),  F(16, 10),  F(10, 10), F(12, 10), F(5, 10),  F(7, 10),  F(15, 100)};
constexpr fx kPerCap[NUM_GOODS]  = {F(75, 100), F(25, 100), F(6, 100), F(1, 100), F(2, 1000), F(4, 1000), F(15, 1000), F(1, 1000)};
constexpr i32 CARAVAN_SPEED = 400;          // voxels per tick (1.5 km/h, ox carts)
i64 dist(i32 x0, i32 z0, i32 x1, i32 z1) {
    i64 dx = x1 - x0, dz = z1 - z0;
    return (i64)isqrt_u64((u64)(dx * dx + dz * dz));
}
bool besieged(const World& w, const Settlement& s) {
    return s.besieger && (w.party(s.besieger).flags & PTF_ALIVE) && w.party(s.besieger).goal == s.id;
}
const Person* ruler_of(const World& w, EntityId f) {
    if (!f || !(w.faction(f).flags & FF_ALIVE) || !w.faction(f).leader) return nullptr;
    return &w.person(w.faction(f).leader);
}
fx ruined_share(const Settlement& s) {
    u32 hh = (u32)s.households.size();
    return hh ? fx_min(FX_ONE, FXR(s.ruined, hh)) : 0;
}
// A hostile army (at war with `owner`) within `range` voxels of (x, z)?
EntityId hostile_army_near(const World& w, EntityId owner, i32 x, i32 z, i64 range) {
    if (!owner || w.faction(owner).wars.empty()) return 0;
    const i64 lim = (range + 1) * (range + 1);                         // isqrt(d2) <= range  <=>  d2 < (range+1)^2
    for (EntityId id : w.live_armies) {
        const Party& a = w.party(id);
        if (!w.at_war(owner, a.owner)) continue;
        i64 dx = (i64)x - a.x, dz = (i64)z - a.z;
        if (dx * dx + dz * dz < lim) return a.id;
    }
    return 0;
}
EventId war_cause(const World& w, EntityId a, EntityId b) {
    if (!a || !b) return 0;
    for (auto& x : w.faction(a).wars) if (x.other == b) return x.cause;
    return 0;
}
} // namespace

const fx kGoodBase[NUM_GOODS] = {FX_ONE, F(3, 2), F(6, 5), fx_from_int(2), fx_from_int(4), fx_from_int(8), fx_from_int(3), fx_from_int(20)};

// ---------------------------------------------------------------- P5 daily: economy
void intent_economy(Ctx& c) {
    const World& w = c.w;
    const Settlement& s = w.settlement(c.issuer);
    const Province& pv = w.province(s.province);
    RngCursor prod = c.rng(Stream::ECO_Production), pr = c.rng(Stream::ECO_Price);
    const fxl pop = fxl_from_int(s.population);
    const bool drought = pv.drought_until > c.tick, siege = besieged(w, s);
    const bool at_war = s.owner && !w.faction(s.owner).wars.empty();
    const fx ruin = ruined_share(s);
    fxl st[NUM_GOODS], use[NUM_GOODS];
    for (int g = 0; g < NUM_GOODS; ++g) { st[g] = s.stock[g]; use[g] = 0; }
    fxl tool_need = fxl_mul(pop, kPerCap[GOOD_TOOL]) * 30 + FX_ONE;
    fx tool_ratio = fx_clamp(fx_ratio(s.stock[GOOD_TOOL], tool_need), 0, FX_ONE);
    fx tools = fx_add(F(3, 4), fx_mul(F(1, 4), tool_ratio));
    fx homeless = fx_sub(FX_ONE, fx_mul(F(1, 2), ruin));          // burned-out households work less
    const fx sp_prod = prod.scaled_spread(F(6, 100)), sp_price = pr.scaled_spread(F(3, 100));   // scaled once (perf, S11 round 3)
    // 1. Production. Raw goods first, then crafts limited by their inputs.
    for (int g = 0; g < NUM_GOODS; ++g) {
        u32 wk = s.workers[g], land = s.land[g];
        u32 eff4 = (wk < land ? wk : land) * 4 + (wk > land ? wk - land : 0);    // past the land: 1/4 yield
        fxl out = fxl_mul(fxl_from_int(eff4), kRate[g]) / 4;
        out = fxl_mul(out, s.yield[g]);
        out = fxl_mul(out, tools);
        out = fxl_mul(out, homeless);
        out = fxl_mul(out, fx_add(FX_ONE, prod.bell_scaled(sp_prod)));
        if (drought && g == GOOD_STAPLE) out = fxl_mul(out, F(4, 10));
        if (drought && g == GOOD_FARE) out = fxl_mul(out, F(7, 10));
        if (siege) out = fxl_mul(out, F(1, 2));
        if (g == GOOD_TOOL) {                                     // 1 METAL + 1/2 FUEL per unit
            out = fxl_min(out, fxl_min(st[GOOD_METAL], st[GOOD_FUEL] * 2));
            st[GOOD_METAL] -= out; st[GOOD_FUEL] -= out / 2;
        } else if (g == GOOD_LUXURY) {                            // 1/2 CLOTH + 3/10 METAL per unit
            out = fxl_min(out, fxl_min(st[GOOD_CLOTH] * 2, fxl_mul(st[GOOD_METAL], F(10, 3))));
            st[GOOD_CLOTH] -= out / 2; st[GOOD_METAL] -= fxl_mul(out, F(3, 10));
        }
        if (out < 0) out = 0;
        st[g] += out;
    }
    // 2. Consumption. Food is 1 unit per person-day, a quarter of it FARE; each covers the other.
    fxl need = pop, eat_fare = fxl_min(st[GOOD_FARE], need / 4);
    fxl eat_staple = fxl_min(st[GOOD_STAPLE], need - eat_fare);
    eat_fare += fxl_min(st[GOOD_FARE] - eat_fare, need - eat_fare - eat_staple);
    st[GOOD_STAPLE] -= eat_staple; st[GOOD_FARE] -= eat_fare;
    use[GOOD_STAPLE] = fxl_mul(pop, kPerCap[GOOD_STAPLE]); use[GOOD_FARE] = fxl_mul(pop, kPerCap[GOOD_FARE]);
    for (int g = GOOD_FUEL; g < NUM_GOODS; ++g) {
        fx pc = kPerCap[g];
        if (g == GOOD_LUXURY) pc = fx_mul(pc, fx_from_int(1 + s.tier));
        if (g == GOOD_TOOL && at_war) pc = fx_mul(pc, fx_from_int(3));          // the war eats weapons
        use[g] = fxl_mul(pop, pc);
        st[g] -= fxl_min(st[g], use[g]);
    }
    st[GOOD_STAPLE] -= st[GOOD_STAPLE] / 400;                       // spoilage
    st[GOOD_FARE] -= st[GOOD_FARE] / 100;
    // 3. Prices and indices.
    i64 out[4 * NUM_GOODS];
    fx band = w.P.price_band, band_lo = fx_div(FX_ONE, band);
    for (int g = 0; g < NUM_GOODS; ++g) {
        if (st[g] < 0) st[g] = 0;
        fxl demand = use[g] * 30;
        if (g == GOOD_METAL) demand += fxl_mul(fxl_from_int(s.workers[GOOD_TOOL]), kRate[GOOD_TOOL]) * 30;
        fx ratio = fx_clamp(fx_ratio(demand + FX_ONE, st[g] + FX_ONE), band_lo, band);
        fx price = fx_mul(fx_mul(kGoodBase[g], ratio), fx_add(FX_ONE, pr.bell_scaled(sp_price)));
        fx ps = fx_smooth(s.price_smoothed[g], price, F(1, 10));
        out[g] = st[g]; out[NUM_GOODS + g] = demand;
        out[2 * NUM_GOODS + g] = (i64)((u64)(u32)price | ((u64)(u32)ps << 32));
    }
    fx fs = fx_clamp(fx_ratio(st[GOOD_STAPLE] + st[GOOD_FARE], need * 30 + FX_ONE), 0, FX_ONE);   // a month in store = secure
    if (s.population == 0) fs = FX_ONE;
    auto ratio30 = [&](int g) { return fx_clamp(fx_ratio(st[g], use[g] * 30 + FX_ONE), 0, FX_ONE); };
    const Faction* of = s.owner ? &w.faction(s.owner) : nullptr;
    const Person* r = ruler_of(w, s.owner);
    fx coh = of ? of->cohesion : F(6, 10);
    fx wear = of ? of->war_weariness : 0;
    fx pt = fx_add(fx_mul(F(40, 100), fs), fx_mul(F(15, 100), ratio30(GOOD_BUILD)));
    pt = fx_add(pt, fx_add(fx_mul(F(10, 100), ratio30(GOOD_FUEL)), fx_mul(F(10, 100), tool_ratio)));
    pt = fx_add(pt, fx_add(fx_mul(F(5, 100), ratio30(GOOD_CLOTH)), fx_mul(F(20, 100), fx_sub(FX_ONE, s.unrest))));
    if (siege) pt = fx_sub(pt, F(3, 10));
    pt = fx_sub(pt, fx_mul(F(3, 10), ruin));
    fx pros = fx_smooth(s.prosperity, fx_clamp(pt, 0, FX_ONE), F(1, 30));
    fx ut = fx_add(fx_add(fx_mul(F(1, 2), fx_sub(FX_ONE, fs)), fx_mul(F(35, 100), fx_sub(FX_ONE, coh))), fx_mul(F(15, 100), wear));
    if (r) {                                   // the ruler's character reaches every market (§7.1)
        ut = fx_add(ut, fx_mul(F(12, 100), fx_max(0, tr(*r, T_GREEDY))));          // tolls and taxes
        ut = fx_sub(ut, fx_mul(F(6, 100), fx_max(0, tr(*r, T_KIND))));             // alms, mercy
    }
    ut = fx_add(ut, fx_mul(F(2, 10), ruin));
    fx unrest = fx_smooth(s.unrest, fx_clamp(ut, 0, FX_ONE), F(1, 40));
    i32 gt = (i32)(s.population * 3 / 100 * (1u + s.walls));
    i32 gar = s.garrison;
    if (!siege) gar += (gt - gar) / 50 + (gt > gar ? 1 : (gt < gar ? -1 : 0));
    out[3 * NUM_GOODS + 0] = fs; out[3 * NUM_GOODS + 1] = pros; out[3 * NUM_GOODS + 2] = unrest;
    out[3 * NUM_GOODS + 3] = gar < 0 ? 0 : (gar > 65535 ? 65535 : gar);
    c.emit_ext(OP_ECO_DAY, s.id, out, 4 * NUM_GOODS);
}

// ---------------------------------------------------------------- P5 daily: caravans (Parties)
void intent_caravan(Ctx& c) {
    const World& w = c.w;
    const Party& p = w.party(c.issuer);
    if (!(p.flags & PTF_ALIVE)) return;
    const Settlement& home = w.settlement(p.home);
    // The ECO_Caravan cursor is made where its one draw is taken (perf, S11 round 3): most calls end before
    // any draw, and a cursor made later draws the same values.
    if (p.order == PO_IDLE) {
        if (c.tick < p.arrive) return;                               // resting / refitting
        const fx cap = fx_from_int(40 + 30 * home.tier);
        i32 best = -1; fxl best_v = fxl_from_int(3);
        fxl best_cargo[NUM_GOODS] = {};
        const std::vector<u32>& rts = w.routes[id_index(home.id)];
        const std::vector<i64>& rdist = w.route_dist[id_index(home.id)];
        // The home's side of every route's sums, hoisted out of the route loop (perf, S11 round 2; the same
        // expressions). With no war on, neither the at-war test nor the army scan can reject a route.
        const bool home_at_war = home.owner && !w.faction(home.owner).wars.empty();
        fxl surplus[NUM_GOODS], quarter[NUM_GOODS]; fx ask[NUM_GOODS];
        for (int g = 0; g < NUM_GOODS; ++g) {
            surplus[g] = home.stock[g] - home.demand[g] * 3 / 2;
            quarter[g] = surplus[g] / 4;
            ask[g] = fx_mul(home.price_smoothed[g], F(115, 100));
        }
        const fxl capv = fxl_mul(cap, FX_ONE);
        // Only goods the home has a surplus of can add to a route's value (perf, S11 round 3). With none,
        // every route's value is minus its road cost, never above best_v (3), so no route is picked and no
        // draw is made: return now. Otherwise the inner loop runs over those goods alone (a good outside
        // the list adds 0 to v and leaves its cargo at 0, as before).
        int sg[NUM_GOODS], ns = 0;
        for (int g = 0; g < NUM_GOODS; ++g) if (surplus[g] > 0) sg[ns++] = g;
        if (ns == 0) return;
        for (size_t ri = 0; ri < rts.size(); ++ri) {
            const u32 j = rts[ri];
            const Settlement& d = w.settlements[j];
            if (home_at_war) {
                if (w.at_war(home.owner, d.owner)) continue;
                if (hostile_army_near(w, home.owner, d.x, d.z, 48000)) continue;      // 3 km: not worth the risk
            }
            fxl v = 0, cargo[NUM_GOODS] = {};
            for (int k = 0; k < ns; ++k) {                  // branch-free (perf, S11): a good adds 0 unless its margin holds
                const int g = sg[k];
                const fx margin = fx_sub(d.price_smoothed[g], ask[g]);
                const fxl amt = fxl_min(fxl_min(quarter[g], d.demand[g] / 3 + FX_ONE), capv);
                const bool take = margin > 0;
                cargo[g] = take ? amt : 0;
                v += take ? fxl_mul(amt, margin) : 0;
            }
            v -= fxl_from_int(rdist[ri] / 4000);                                     // a day's road costs
            if (v > best_v) { best_v = v; best = (i32)j; for (int g = 0; g < NUM_GOODS; ++g) best_cargo[g] = cargo[g]; }
        }
        if (best < 0) return;
        RngCursor r = c.rng(Stream::ECO_Caravan);
        if (!r.chance(F(1, 2))) return;
        c.emit_ext(OP_CARAVAN_DEPART, w.settlements[(size_t)best].id, best_cargo, NUM_GOODS);
        return;
    }
    if (c.tick >= p.arrive) { c.emit(OP_CARAVAN_ARRIVE, p.goal); return; }
    // With the owner at peace hostile_army_near finds no foe and no draw is made, so the position (a read of
    // the goal's row and two divisions) is computed only when a war is on (perf, S11 round 3).
    if (!p.owner || w.faction(p.owner).wars.empty()) return;
    i32 x, z; w.party_pos(p, c.tick, x, z);
    EntityId foe = hostile_army_near(w, p.owner, x, z, 32000);       // 2 km
    RngCursor r = c.rng(Stream::ECO_Caravan);
    if (foe && r.chance(F(1, 2))) {
        RngCursor rc = c.rng(Stream::ECO_Caravan, p.leader ? p.leader : p.id);
        c.emit(OP_CARAVAN_LOST, foe, rc.unit(), 0, 0, 0, war_cause(w, p.owner, w.party(foe).owner));
    }
}

// ---------------------------------------------------------------- fire (§12, abstract)
namespace {
struct Brigade { i32 n = 0, bold = 0, loyal = 0; };
Brigade brigade_of(const World& w, EntityId sid) {
    Brigade b;
    w.each_living([&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.residence != sid || p.role == ROLE_CHILD) return;
        ++b.n; b.bold += p.traits[T_BOLD]; b.loyal += p.traits[T_LOYAL];
    });
    if (b.n) { b.bold /= b.n; b.loyal /= b.n; }
    return b;
}
} // namespace

void intent_fire_day(Ctx& c) {
    const World& w = c.w;
    const Settlement& s = w.settlement(c.issuer);
    if (s.fire_active || s.population == 0) return;
    const Province& pv = w.province(s.province);
    bool drought = pv.drought_until > c.tick, siege = besieged(w, s);
    RngCursor ri = c.rng(Stream::FIRE_Ignite);
    fx p = fx_mul(F(3, 100000), fx_from_int(1 + s.tier));
    if (drought) p = fx_mul(p, F(5, 2));
    if (siege) p = fx_mul(p, fx_from_int(4));
    if (ri.chance(p)) {
        EventId cause = siege ? war_cause(w, s.owner, w.party(s.besieger).owner) : (drought ? pv.drought_event : 0);
        // The alarm: usually an hour before the chains form; a fire that smoulders unseen in a loft or
        // a store, or catches in the small hours, gets a head start (a dry spell and a siege make it worse).
        i64 delay = 1;
        fx u = ri.unit();
        if (u < F(4, 100)) delay += ri.range(4, 9);
        else if (u < F(25, 100)) delay += ri.range(1, 3);
        if (drought) delay += 1;
        if (siege) delay += 2;
        c.emit(OP_FIRE_IGNITE, s.id, ri.range(50, 110), delay, 0, 0, cause);
        return;
    }
    if (s.ruined) {                                                   // rebuild drives (FIRE_Rebuild)
        RngCursor rb = c.rng(Stream::FIRE_Rebuild);
        u32 k = std::min<u32>(s.ruined, 1 + (u32)s.households.size() / 30);
        bool can = s.stock[GOOD_BUILD] >= fxl_from_int(3 * k) && s.stock[GOOD_FUEL] >= fxl_from_int(2 * k);
        if (can && rb.chance(fx_mul(F(3, 10), fx_add(F(4, 10), s.prosperity)))) c.emit(OP_FIRE_REBUILD, s.id, k, 0, 0, 0, s.fire_event);
    }
}

void intent_fire_hour(Ctx& c) {
    const World& w = c.w;
    const Settlement& s = w.settlement(c.issuer);
    if (!s.fire_active) return;
    RngCursor rs = c.rng(Stream::FIRE_Spread), rr = c.rng(Stream::FIRE_Response);
    Brigade b = brigade_of(w, s.id);
    fx level = s.fire_response == FRS_ORGANISED ? FX_ONE : (s.fire_response == FRS_BASIC ? F(55, 100) : 0);
    bool drought = w.province(s.province).drought_until > c.tick;
    // Bucket chains: residents by temperament (Bold lead, Loyal hold the line; §7.1), wells by tier.
    fx eff = fx_mul(level, fx_mul(w.P.fire_brigade_share, fx_from_int(4)));
    eff = fx_mul(eff, fx_clamp(fx_add(fx_add(F(7, 10), FXR(b.bold, 300)), FXR(b.loyal, 400)), F(3, 10), F(16, 10)));
    eff = fx_mul(eff, fx_add(FX_ONE, FXR(s.tier, 10)));
    eff = fx_mul(eff, fx_add(FX_ONE, rr.bell(F(15, 100))));
    if (drought) eff = fx_mul(eff, F(7, 10));                        // the wells are low
    bool responding = level > 0 && c.tick >= s.fire_started + 60 * (Tick)(s.fire_delay ? s.fire_delay : 1);
    i32 I = s.fire_intensity;
    i32 grow = fx_round(fx_mul(w.P.fire_spread_rate, fx_add(fx_from_int(18), rs.bell(fx_from_int(6)))));
    grow = grow * (i32)(FX_ONE - std::min<fx>(FX_ONE, fx_mul(F(13, 10), s.fire_burned))) / FX_ONE - 4;   // it burns out what it has eaten
    if (drought) grow = grow * 13 / 10;
    // Buckets cannot quench a fully involved street: past ~100 intensity the chains lose ground, and
    // only the firebreak and the fire running out of houses stop it.
    i32 fight = responding ? fx_round(fx_mul(eff, fx_from_int(40))) : 0;
    if (I > 100) fight = fight * std::max(25, 100 - (I - 100) * 75 / 155) / 100;
    i32 nI = std::clamp(I + grow - fight, 0, 255);
    u8 flags = s.fire_flags;
    if (responding) flags |= FIRE_FOUGHT;
    fx rate = fx_mul(fx_mul(FXR(I, 255), F(35, 1000)), w.P.fire_spread_rate);
    if (flags & FIRE_BREAK) rate = fx_mul(rate, F(35, 100));
    fx burned = fx_min(FX_ONE, fx_add(s.fire_burned, rate));
    if (level == FX_ONE && w.P.firebreaks && burned > F(1, 10)) flags |= FIRE_BREAK;
    bool over = nI == 0 || burned >= F(9, 10) || c.tick - s.fire_started >= 48 * 60;
    c.emit(OP_FIRE_HOUR, s.id, nI, burned, flags);
    if (!over) return;
    // Casualties (FIRE_Casualty): commoners in proportion to the damage; notables by temperament
    // (the Bold go into burning houses).
    RngCursor rc = c.rng(Stream::FIRE_Casualty);
    std::vector<i64> dead;
    i64 commoners = fxl_floor(fxl_mul(fxl_mul(fxl_from_int(s.population), burned), fx_mul(F(1, 100), fx_add(FX_ONE, rc.bell(F(1, 2))))));
    dead.push_back(commoners < 0 ? 0 : commoners);
    w.each_living([&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.residence != s.id || p.role == ROLE_CHILD) return;
        fx pd = fx_mul(burned, fx_add(F(4, 100), fx_mul(F(12, 100), fx_max(0, tr(p, T_BOLD)))));
        if (rc.chance(pd)) dead.push_back((i64)p.id);
    });
    c.emit_ext(OP_FIRE_END, s.id, dead.data(), (u32)dead.size(), 0, 0, s.fire_event);
}

// ---------------------------------------------------------------- appliers
bool apply_economy(World& w, const Command& c, const i64* ext) {
    switch (c.op) {
    case OP_ECO_DAY: {
        Settlement& s = w.settlement(c.target);
        for (int g = 0; g < NUM_GOODS; ++g) {
            fx price = (fx)(u32)(u64)ext[2 * NUM_GOODS + g], ps = (fx)(u32)((u64)ext[2 * NUM_GOODS + g] >> 32);
            if ((g == GOOD_STAPLE || g == GOOD_TOOL) && s.price[g] > 0 && price > fx_mul(s.price[g], F(3, 2)) &&
                price >= fx_mul(fx_mul(w.P.price_band, kGoodBase[g]), F(1, 2)))
                w.emit(EK_PRICE_SHOCK, s.id, {{s.id, AR_VICTIM}}, 0, 0, fx_div(price, s.price[g]), F(15, 100), g);
            s.stock[g] = ext[g]; s.demand[g] = ext[NUM_GOODS + g]; s.price[g] = price; s.price_smoothed[g] = ps;
        }
        fx fs = (fx)ext[3 * NUM_GOODS];
        if (fs < F(15, 100) && !(s.flags & SF_FAMINE) && s.population >= 50) {
            s.flags |= SF_FAMINE;
            const Province& pv = w.province(s.province);
            EventId cause = pv.drought_until > w.tick ? pv.drought_event : (pv.plague_until > w.tick ? pv.plague_event : 0);
            fx imp = fx_min(FX_ONE, fx_add(F(2, 10), FXR(s.population, 6000)));
            EventId ev = w.emit(EK_FAMINE, s.id, {{s.id, AR_VICTIM}, {s.owner, AR_WITNESS}}, cause, 0, fx_sub(FX_ONE, fs), imp);
            w.witness(ev);
            if (w.P.quests_density > 0 && !has_open_situation(w, s.id, SK_SHORTAGE)) {
                EntityId ruler = s.owner && (w.faction(s.owner).flags & FF_ALIVE) ? w.faction(s.owner).leader : 0;
                fx stakes = fx_mul(fx_min(FX_ONE, FXR(s.population, 200)), fx_sub(FX_ONE, fs));
                SituationPredicate pred{0, s.id, PF_SETTLEMENT_STOCK, CMP_GE, F(35, 100)};
                open_m4_situation(w, SK_SHORTAGE, s.id, ruler, 0, 0, s.id, GOOD_STAPLE, 0, ev, cause, stakes, GOOD_STAPLE, pred);
            }
        } else if (fs > F(4, 10)) s.flags &= ~SF_FAMINE;
        s.food_security = fs; s.prosperity = (fx)ext[3 * NUM_GOODS + 1]; s.unrest = (fx)ext[3 * NUM_GOODS + 2];
        s.garrison = (u16)ext[3 * NUM_GOODS + 3];
        return true;
    }
    case OP_CARAVAN_DEPART: {
        Party& p = w.party(c.issuer);
        if (!(p.flags & PTF_ALIVE) || p.order != PO_IDLE) return true;
        Settlement& h = w.settlement(p.home);
        const Settlement& d = w.settlement(c.target);
        if (w.at_war(h.owner, d.owner)) return true;
        fxl total = 0;
        for (int g = 0; g < NUM_GOODS; ++g) {
            fxl amt = fxl_max(0, fxl_min(ext[g], h.stock[g]));
            h.stock[g] -= amt; p.cargo[g] = amt; total += amt;
        }
        if (total <= 0) return true;
        p.owner = h.owner; p.x = h.x; p.z = h.z; p.goal = d.id; p.order = PO_TRADE; p.depart = w.tick;
        p.arrive = w.tick + TICKS_PER_DAY + dist(h.x, h.z, d.x, d.z) / CARAVAN_SPEED;
        return true;
    }
    case OP_CARAVAN_ARRIVE: {
        Party& p = w.party(c.issuer);
        if (!(p.flags & PTF_ALIVE) || p.order == PO_IDLE || p.goal != c.target) return true;
        Settlement& d = w.settlement(p.goal);
        fxl revenue = 0;
        for (int g = 0; g < NUM_GOODS; ++g) { d.stock[g] += p.cargo[g]; revenue += fxl_mul(p.cargo[g], d.price_smoothed[g]); p.cargo[g] = 0; }
        if (p.leader && w.person_exists(p.leader) && (w.person(p.leader).flags & PF_ALIVE))
            w.person(p.leader).wealth += revenue / 10;
        Settlement& h = w.settlement(p.home);
        if (p.order == PO_TRADE) {
            // Return cargo: what is cheap here and dear at home.
            const fx cap = fx_from_int(40 + 30 * h.tier);
            for (int g = 0; g < NUM_GOODS; ++g) {
                fxl surplus = d.stock[g] - d.demand[g] * 3 / 2;
                if (surplus <= 0 || h.price_smoothed[g] <= fx_mul(d.price_smoothed[g], F(115, 100))) continue;
                fxl amt = fxl_max(0, fxl_min(fxl_min(surplus / 4, h.demand[g] / 3 + FX_ONE), fxl_mul(cap, FX_ONE)));
                d.stock[g] -= amt; p.cargo[g] = amt;
            }
            p.x = d.x; p.z = d.z; p.goal = h.id; p.order = PO_RETURN; p.depart = w.tick;
            p.arrive = w.tick + TICKS_PER_DAY + dist(d.x, d.z, h.x, h.z) / CARAVAN_SPEED;
            h.prosperity = fx_min(FX_ONE, fx_add(h.prosperity, fx_min(F(1, 100), fx_narrow(revenue / (fxl)(1 + h.population) / 64))));
        } else {
            p.x = h.x; p.z = h.z; p.goal = 0; p.order = PO_IDLE; p.depart = w.tick; p.arrive = w.tick + 2 * TICKS_PER_DAY;
        }
        return true;
    }
    case OP_CARAVAN_LOST: {
        Party& p0 = w.party(c.issuer);
        if (!(p0.flags & PTF_ALIVE) || p0.order == PO_IDLE) return true;
        const Party& foe = w.party(c.target);
        EntityId home = p0.home, leader = p0.leader, foe_owner = foe.owner;
        fxl value = 0;
        u8 main_good = GOOD_STAPLE; fxl best_amt = 0;
        for (int g = 0; g < NUM_GOODS; ++g) {
            if (p0.cargo[g] > best_amt) { best_amt = p0.cargo[g]; main_good = (u8)g; }
            value += fxl_mul(p0.cargo[g], kGoodBase[g]);
        }
        EventId ev = w.emit(EK_CARAVAN_LOST, home, {{home, AR_VICTIM}, {foe_owner, AR_AGENT}, {leader, AR_VICTIM}, {c.target, AR_INSTRUMENT}},
                            c.cause, 0, fx_narrow(value / 16), F(3, 10), fxl_floor(value), main_good, EF_GORE);
        for (int g = 0; g < NUM_GOODS; ++g) p0.cargo[g] = 0;
        p0.x = w.settlement(home).x; p0.z = w.settlement(home).z; p0.goal = 0; p0.order = PO_IDLE;
        p0.depart = w.tick; p0.arrive = w.tick + 30 * TICKS_PER_DAY;
        w.witness(ev);
        if (w.P.quests_density > 0 && !has_open_situation(w, home, SK_CARAVAN_MISSING)) {
            EntityId howner = w.settlement(home).owner;
            EntityId ruler = howner && (w.faction(howner).flags & FF_ALIVE) ? w.faction(howner).leader : 0;
            SituationPredicate pred{0, c.issuer, PF_PARTY_ARRIVED, CMP_EQ, FX_ONE};
            open_m4_situation(w, SK_CARAVAN_MISSING, home, leader ? leader : ruler, ruler, 0,
                              c.issuer, main_good, foe_owner, ev, c.cause, F(55, 100), main_good, pred);
        }
        if (leader && w.person_exists(leader) && (w.person(leader).flags & PF_ALIVE) && (fx)c.a[0] < F(3, 10)) {
            const Person& l = w.person(leader);
            EventId d = w.emit(EK_DEATH, home, {{leader, AR_VICTIM}, {l.liege, AR_WITNESS}}, ev, 0, FX_ONE, F(15, 100), w.age_years(l.birth_tick), l.role);
            w.kill_person(leader, d);
            EntityId nl = w.promote_from(home, ROLE_MERCHANT, w.settlement(home).owner, ev);   // a new master rises
            w.party(c.issuer).leader = nl;
        }
        return true;
    }
    case OP_FIRE_IGNITE: {
        // The one fire op whose target comes from outside (journal: --ignite, Chronicle.debug_ignite, a save's
        // journal): a stale or invalid settlement id is ignored, never dereferenced.
        if (id_type(c.target) != T_SETTLEMENT || id_hashed(c.target) || id_serial(c.target) == 0 || id_index(c.target) >= w.settlements.size())
            return true;
        Settlement& s = w.settlement(c.target);
        if (s.fire_active) return true;
        s.fire_active = 1; ++w.fires_burning; s.fire_intensity = (u8)c.a[0]; s.fire_burned = 0; s.fire_flags = 0; s.fire_response = w.P.fire_response;
        s.fire_started = w.tick; s.fire_delay = (u8)c.a[1];
        s.fire_event = w.emit(EK_FIRE_STARTED, s.id, {{s.id, AR_VICTIM}}, c.cause, 0, FXR(c.a[0], 255), fx_add(F(15, 100), FXR(s.tier, 20)),
                              c.a[0], 0, 0);
        return true;
    }
    case OP_FIRE_HOUR: {
        Settlement& s = w.settlement(c.target);
        if (!s.fire_active) return true;
        u8 nf = (u8)c.a[2];
        if ((nf & FIRE_FOUGHT) && !(s.fire_flags & FIRE_FOUGHT))
            w.emit(EK_FIRE_FOUGHT, s.id, {{s.id, AR_AGENT}}, s.fire_event, 0, FX_ONE, F(15, 100), s.fire_response, 0);
        if ((nf & FIRE_BREAK) && !(s.fire_flags & FIRE_BREAK)) {
            EventId fb = w.emit(EK_FIREBREAK_CUT, s.id, {{s.id, AR_AGENT}}, s.fire_event, 0, FX_ONE, F(2, 10));
            s.ruined++;                                               // the cheapest neighbour is pulled down
            w.buildings_firebreak(s.id, fb);                          // M3: which house (sites.cpp)
        }
        s.fire_intensity = (u8)c.a[0]; s.fire_burned = (fx)c.a[1]; s.fire_flags = nf;
        return true;
    }
    case OP_FIRE_END: {
        Settlement& s0 = w.settlement(c.target);
        if (!s0.fire_active) return true;
        EntityId sid = s0.id;
        fx burned = s0.fire_burned;
        s0.fire_active = 0; --w.fires_burning; s0.fire_intensity = 0;
        u32 hh = (u32)s0.households.size();
        u32 lost = (u32)fxl_round(fxl_mul(fxl_from_int(hh), burned));
        const u16 ruined_before = s0.ruined;
        s0.ruined = (u16)std::min<u32>(65535, (u32)s0.ruined + lost);
        if (s0.ruined > hh) s0.ruined = (u16)hh;
        for (int g : {GOOD_STAPLE, GOOD_FARE, GOOD_FUEL, GOOD_BUILD, GOOD_CLOTH, GOOD_LUXURY}) s0.stock[g] -= fxl_mul(s0.stock[g], burned);
        fx imp = fx_min(FX_ONE, fx_add(fx_add(F(15, 100), fx_mul(burned, F(12, 10))), FXR(s0.tier, 20)));
        EventId ev = w.emit(EK_FIRE_CONTAINED, sid, {{sid, AR_VICTIM}}, s0.fire_event, 0, burned, imp, lost, s0.fire_response, 0);
        EventId bb = 0;
        if (burned >= F(1, 2))
            bb = w.emit(EK_BUILDING_BURNED, sid, {{sid, AR_VICTIM}}, ev, s0.fire_event, burned, F(8, 10), lost, 0, EF_GORE);
        {
            const u16 now_ruined = w.settlement(sid).ruined;          // M3: the houses that burned (sites.cpp)
            if (now_ruined > ruined_before) w.buildings_burned(sid, (u32)(now_ruined - ruined_before), bb ? bb : ev);
            // The clamp to the households can lower the counter below the ruins already standing: those are cleared.
            else if (now_ruined < ruined_before) w.buildings_cleared(sid, (u32)(ruined_before - now_ruined), ev);
        }
        // Commoner casualties: one member per household in ascending order (never a promoted person).
        i64 dead = ext[0];
        Settlement& s = w.settlement(sid);
        for (size_t i = 0; dead > 0 && i < s.households.size(); ++i) {
            Household& h = w.household(s.households[i]);
            for (size_t m = 0; m < h.members.size(); ++m)
                if (!h.members[m].promoted_id) { h.members.erase(h.members.begin() + (long)m); --dead; break; }
        }
        std::vector<EntityId> empty;
        for (EntityId hid : s.households) if (w.household(hid).members.empty()) empty.push_back(hid);
        for (EntityId hid : empty) {
            w.household(hid).flags &= ~HF_ALIVE;
            auto& v = w.settlement(sid).households;
            v.erase(std::remove(v.begin(), v.end(), hid), v.end());
        }
        w.touched.push_back(sid);
        w.witness(ev);
        for (u32 k = 1; k < c.n_ext; ++k) {
            EntityId pid = (EntityId)ext[k];
            if (!w.person_exists(pid) || !(w.person(pid).flags & PF_ALIVE) || w.person(pid).residence != sid) continue;
            const Person& p = w.person(pid);
            bool ruler = p.liege && (w.faction(p.liege).flags & FF_ALIVE) && w.faction(p.liege).leader == pid;
            EventId d = w.emit(EK_DEATH, sid, {{pid, AR_VICTIM}, {p.liege, AR_WITNESS}}, ev, 0, FX_ONE, ruler ? F(7, 10) : F(2, 10),
                               w.age_years(p.birth_tick), p.role, EF_GORE);
            w.kill_person(pid, d);
        }
        return true;
    }
    case OP_FIRE_REBUILD: {
        Settlement& s = w.settlement(c.target);
        u32 k = std::min<u32>((u32)c.a[0], s.ruined);
        if (!k || s.fire_active || s.stock[GOOD_BUILD] < fxl_from_int(3 * k) || s.stock[GOOD_FUEL] < fxl_from_int(2 * k)) return true;
        s.stock[GOOD_BUILD] -= fxl_from_int(3 * k); s.stock[GOOD_FUEL] -= fxl_from_int(2 * k);
        s.ruined = (u16)(s.ruined - k);
        EventId rb = 0;
        if (s.ruined == 0) {
            rb = w.emit(EK_REBUILT, s.id, {{s.id, AR_BENEFICIARY}}, s.fire_event, 0, FX_ONE, F(3, 10));
            w.witness(rb);
        }
        // M3: which houses (sites.cpp); a partial rebuild has no event of its own, so it answers the fire.
        w.buildings_rebuilt(c.target, k, rb ? rb : w.settlement(c.target).fire_event);
        return true;
    }
    default: return false;
    }
}
} // namespace chr
