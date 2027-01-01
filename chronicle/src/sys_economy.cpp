// Economy (8 goods), caravans as Parties, and abstract settlement fire (SIM_CONTRACT §12).
// Intents are READ-ONLY over World and emit Commands; the appliers below run serially.
// Every literal is an exact rational (FXR) so formulas are bit-identical on every build; formula
// order is part of the golden (§3.2).
#include <algorithm>
#include "lairs.h"
#include "pipeline.h"
#include "situations.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
constexpr fx tr(const Person& p, int t) { return FXR(p.traits[t], 100); }
//                                   STAPLE     FARE        FUEL        BUILD      METAL      TOOL       CLOTH      LUXURY
constexpr fx kRate[NUM_GOODS]    = {F(46, 10), F(32, 10),  F(16, 10),  F(10, 10), F(12, 10), F(5, 10),  F(7, 10),  F(15, 100)};
constexpr fx kPerCap[NUM_GOODS]  = {F(75, 100), F(25, 100), F(6, 100), F(1, 100), F(2, 1000), F(4, 1000), F(15, 1000), F(1, 1000)};
// v2 surplus carrying/upkeep sink (gated on P.gen_v2 or economy.model=living, so classic goldens stay bit-exact):
// baseline per-capita demand stays unchanged (preserving 500y food security & population stability),
// while excess non-food stock above a 40-day reserve undergoes maintenance/wear/export decay so
// long histories stay in healthy tradeable bands instead of accumulating infinite 0.25x gluts.
constexpr i32 kExcessDecayV2[NUM_GOODS] = {0, 0, 16, 12, 16, 8, 16, 10};
// economy.model=living, and the v2 map: how many days of a good's use a town holds before it reads as plenty.
// Timber, stone and tools are held longer (a burnt street is rebuilt from the yard, a war eats three times the
// tools), so their price reads a store of HOLD days as fair and the surplus sink keeps 4/3 of it. (A flat 40-day
// sink starved burnt towns of timber to rebuild: famines doubled and v2 worlds lost their people.)
constexpr i32 kHoldDaysLiving[NUM_GOODS] = {30, 30, 90, 90, 30, 90, 30, 30};
// economy.model=living: how many days of a good's use a caravan leaves in the town it buys from. Wares held for 30
// days are worn down past 40 (above), so the old 45 kept iron, cloth and luxuries at home for good while the next town
// had none; what stands over a town's own fair store is for sale. Timber, stone and tools keep 45.
inline i64 keep_days(const World& w, int g) { return w.P.economy_living ? std::min<i64>(45, kHoldDaysLiving[g]) : 45; }
// ... and how many days of the buyer's use one load brings: a month's wares, not ten days', which left a town without a
// trade of its own empty again before the next cart.
inline i64 load_days(const World& w) { return w.P.economy_living ? 30 : 10; }
// economy.model=living: what the wild takes of the outlying fields (monsters.pressure over the ordinary): a
// share that grows as the town's safety falls, and half of it behind walls. The loops back: a town made safe (its captain
// slain, its roads guarded) loses less at once; a hungry one draws more hands to the plough, and its people move to walls.
inline fx wild_toll(const World& w, const Settlement& s) {
    if (w.P.wild <= 0) return 0;
    const fx t = fx_mul(fx_mul(F(12, 100), w.P.wild), fx_max(0, fx_sub(FX_ONE, s.safety)));
    return fx_min(F(35, 100), s.walls ? t / 2 : t);
}
// economy.model=living: smiths and makers of luxuries work to their town's want: at full stretch while its store of their
// ware is under a fair one (HOLD days), slower past it, not at all from 4/3 of it, where the surplus sink begins. Before,
// smiths melted all the iron there was into tools nobody lacked, and iron and luxuries stood at the price ceiling for
// centuries (docs/WORLD_VITALITY.md, the ceiling).
inline fx craft_effort(fxl stock, fxl use_a_day, int g) {
    const fxl third = use_a_day * (i64)kHoldDaysLiving[g] / 3;
    if (third <= 0) return 0;
    return fx_clamp(fx_ratio(fxl_max(0, third * 4 - stock), third), 0, FX_ONE);
}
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
i64 route_distance(const World& w, EntityId a, EntityId b) {
    const size_t ai = id_index(a);
    const u32 bi = (u32)id_index(b);
    if (ai < w.routes.size()) {
        const auto& rts = w.routes[ai];
        const auto& rdist = w.route_dist[ai];
        for (size_t i = 0; i < rts.size(); ++i) if (rts[i] == bi) return rdist[i];
    }
    const Settlement& sa = w.settlement(a);
    const Settlement& sb = w.settlement(b);
    return dist(sa.x, sa.z, sb.x, sb.z);
}
// Exact bit-identical positive ratio helpers (den > 0).
inline fx fx_ratio01_pos(fxl num, fxl den) {
    if (num <= 0) return 0;
    if (num >= den) return FX_ONE;
    if (num < (1ll << 46) && den < (1ll << 62))
        return (fx)(((u64)num * 65536ull + ((u64)den >> 1)) / (u64)den);
    return fx_clamp(fx_ratio(num, den), 0, FX_ONE);
}
inline fx fx_ratio_band_pos(fxl num, fxl den, fx band_lo, fx band) {
    if (den == FX_ONE) return num < band_lo ? band_lo : (num > band ? band : (fx)num);
    if (num < (1ll << 46) && den < (1ll << 44)) {
        const u64 n = (u64)num * 65536ull + ((u64)den >> 1);
        const u64 d = (u64)den;
        if (n >= d * (u64)band) return band;
        if (n < d * ((u64)band_lo + 1ull)) return band_lo;
        return (fx)(n / d);
    }
    if (num < (1ll << 46) && den < (1ll << 62)) {
        const fxl q = (fxl)(((u64)num * 65536ull + ((u64)den >> 1)) / (u64)den);
        return q < band_lo ? band_lo : (q > band ? band : (fx)q);
    }
    return fx_clamp(fx_ratio(num, den), band_lo, band);
}
} // namespace

const fx kGoodBase[NUM_GOODS] = {FX_ONE, F(3, 2), F(6, 5), fx_from_int(2), fx_from_int(4), fx_from_int(8), fx_from_int(3), fx_from_int(20)};

// A tax directive's push on the unrest target of every town of the realm (0 without one).
fx directive_unrest(const World& w, const Faction& f) {
    if (w.directives.empty() || !(f.flags & FF_ALIVE)) return 0;
    if (w.directive_of(f.id, DIR_RAISE_TAXES)) return w.P.dir_unrest_raise;
    if (w.directive_of(f.id, DIR_LOWER_TAXES)) return -w.P.dir_unrest_lower;
    return 0;
}

// ---------------------------------------------------------------- P5 daily: economy
void prepare_economy_pass(const World& w, EcoPassCache& ec) {
    ec.sp_prod = fx_mul(F(6, 100), w.R.spread_scale[stream_slot(Stream::ECO_Production)]);
    ec.sp_price = fx_mul(F(3, 100), w.R.spread_scale[stream_slot(Stream::ECO_Price)]);
    ec.band = w.P.price_band;
    ec.band_lo = fx_div(FX_ONE, ec.band);
    ec.shock_min_staple = fx_mul(fx_mul(ec.band, kGoodBase[GOOD_STAPLE]), F(1, 2));
    ec.shock_min_tool = fx_mul(fx_mul(ec.band, kGoodBase[GOOD_TOOL]), F(1, 2));
    ec.fac.resize(w.factions.size() + 1);
    ec.fac[0] = {F(6, 10), 0, 0, 0, 0, 0};
    for (size_t i = 0; i < w.factions.size(); ++i) {
        const Faction& f = w.factions[i];
        fx gu = 0, ku = 0;
        if ((f.flags & FF_ALIVE) && f.leader) {
            const Person& r = w.person(f.leader);
            gu = fx_mul(F(12, 100), fx_max(0, tr(r, T_GREEDY)));
            ku = fx_mul(F(6, 100), fx_max(0, tr(r, T_KIND)));
        }
        ec.fac[i + 1] = {f.cohesion, f.war_weariness, gu, ku, (u8)(!f.wars.empty() ? 1 : 0), directive_unrest(w, f)};
    }
}

inline fxl fxl_mul_fast(fxl a, fxl b) { return (a * b + 0x8000) >> 16; }
void economy_day_settlement(World& w, u32 si, Tick tick, u32 pass, Sink& out_sink, const EcoPassCache& ec, EcoPassCache::SettSnap* snap) {
    Settlement& s = w.settlements[si];
    const Province& pv = w.province(s.province);
    const World::SettRng& sr = w.sett_rng[si];
    const u64 pre_prod = mix64(sr.h_prod ^ (u64)tick);
    const u64 pre_pr = mix64(sr.h_price ^ (u64)tick);
    const fxl pop = fxl_from_int(s.population);
    const bool drought = pv.drought_until > tick, siege = s.besieger && (w.party(s.besieger).flags & PTF_ALIVE) && w.party(s.besieger).goal == s.id;
    const size_t fi = s.owner ? (size_t)id_serial(s.owner) : 0;
    const EcoPassCache::Fac& fe = ec.fac[fi];
    const bool at_war = fe.at_war != 0;
    const fx ruin = s.ruined ? ruined_share(s) : 0;
    fxl st[NUM_GOODS], use[NUM_GOODS];
    for (int g = 0; g < NUM_GOODS; ++g) st[g] = s.stock[g];
    const bool pop_fast = s.population < (1u << 16);
    const fxl tool_need = (pop_fast ? (fxl)s.population * (fxl)kPerCap[GOOD_TOOL] : fxl_mul(pop, kPerCap[GOOD_TOOL])) * 30 + FX_ONE;
    const fx tool_ratio = fx_ratio01_pos(s.stock[GOOD_TOOL], tool_need);
    const fx tools = tool_ratio == FX_ONE ? FX_ONE : fx_add(F(3, 4), fx_mul(F(1, 4), tool_ratio));
    const fx homeless = ruin == 0 ? FX_ONE : fx_sub(FX_ONE, fx_mul(F(1, 2), ruin));
    const fx sp_prod = ec.sp_prod, sp_price = ec.sp_price;
    fx eff_tool = FX_ONE, eff_lux = FX_ONE;
    const fx toll = wild_toll(w, s);
    if (w.P.economy_living) {
        eff_tool = craft_effort(s.stock[GOOD_TOOL], fxl_mul(pop, kPerCap[GOOD_TOOL]) * (at_war ? 3 : 1), GOOD_TOOL);
        eff_lux = craft_effort(s.stock[GOOD_LUXURY], fxl_mul(pop, kPerCap[GOOD_LUXURY]) * (1 + s.tier), GOOD_LUXURY);
    }
    const bool prod_fast = pop_fast && sp_prod >= 0 && sp_prod < (1 << 18);
    // 1. Production. Raw goods first, then crafts limited by their inputs.
    for (int g = 0; g < NUM_GOODS; ++g) {
        const u32 wk = s.workers[g];
        if (wk == 0) continue; // eff4 == 0 => out == 0; counter-based RNG skips draws identically
        const u32 land = s.land[g];
        const u32 eff4 = (wk < land ? wk : land) * 4 + (wk > land ? wk - land : 0);
        // economy.model=living: the few left in a starving place work only the best of its empty fields, not the mean one.
        const bool best_fields = g == GOOD_STAPLE && w.P.economy_living && (s.flags & SF_FAMINE) && wk < land / 4;
        const fx yld = best_fields ? fx_mul(s.yield[g], F(14, 10)) : s.yield[g];
        const fx bfac = fx_add(FX_ONE, bell_scaled_pre4(pre_prod, (u32)g * 4, sp_prod));
        fxl out;
        if (prod_fast && wk < (1u << 16) && land < (1u << 16) && yld >= 0 && yld < (1 << 18)) {
            out = ((fxl)eff4 * (fxl)kRate[g]) >> 2;
            out = fxl_mul_fast(out, yld);
            if (tools != FX_ONE) out = fxl_mul_fast(out, tools);
            if (homeless != FX_ONE) out = fxl_mul_fast(out, homeless);
            out = fxl_mul_fast(out, bfac);
            if (drought && g == GOOD_STAPLE) out = fxl_mul_fast(out, F(4, 10));
            if (drought && g == GOOD_FARE) out = fxl_mul_fast(out, F(7, 10));
            if (siege) out = fxl_mul_fast(out, F(1, 2));
        } else {
            out = fxl_mul(fxl_from_int(eff4), kRate[g]) / 4;
            out = fxl_mul(out, yld);
            if (tools != FX_ONE) out = fxl_mul(out, tools);
            if (homeless != FX_ONE) out = fxl_mul(out, homeless);
            out = fxl_mul(out, bfac);
            if (drought && g == GOOD_STAPLE) out = fxl_mul(out, F(4, 10));
            if (drought && g == GOOD_FARE) out = fxl_mul(out, F(7, 10));
            if (siege) out = fxl_mul(out, F(1, 2));
        }
        if (g == GOOD_TOOL) {
            if (eff_tool != FX_ONE) out = fxl_mul(out, eff_tool);
            out = fxl_min(out, fxl_min(st[GOOD_METAL], st[GOOD_FUEL] * 2));
            st[GOOD_METAL] -= out; st[GOOD_FUEL] -= out / 2;
        } else if (g == GOOD_LUXURY) {
            if (eff_lux != FX_ONE) out = fxl_mul(out, eff_lux);
            out = fxl_min(out, fxl_min(st[GOOD_CLOTH] * 2, fxl_mul(st[GOOD_METAL], F(10, 3))));
            st[GOOD_CLOTH] -= out / 2; st[GOOD_METAL] -= fxl_mul(out, F(3, 10));
        }
        if (out < 0) out = 0;
        if (toll > 0 && g == GOOD_STAPLE) out -= fxl_mul(out, toll);
        st[g] += out;
    }
    // 2. Consumption.
    const fxl need = pop;
    // economy.model=living: short commons in a famine, four fifths of a full meal, until the store is back. On poor land
    // without tools a farmer grows food for about one mouth, so the store never filled however few were left to eat it.
    const fxl eat = (w.P.economy_living && (s.flags & SF_FAMINE)) ? need * 4 / 5 : need;
    fxl eat_fare = fxl_min(st[GOOD_FARE], eat / 4);
    const fxl eat_staple = fxl_min(st[GOOD_STAPLE], eat - eat_fare);
    eat_fare += fxl_min(st[GOOD_FARE] - eat_fare, eat - eat_fare - eat_staple);
    st[GOOD_STAPLE] -= eat_staple; st[GOOD_FARE] -= eat_fare;
    if (pop_fast) {
        const fxl ip = (fxl)s.population;
        use[GOOD_STAPLE] = ip * (fxl)kPerCap[GOOD_STAPLE];
        use[GOOD_FARE] = ip * (fxl)kPerCap[GOOD_FARE];
        for (int g = GOOD_FUEL; g < NUM_GOODS; ++g) {
            fx pc = kPerCap[g];
            if (g == GOOD_LUXURY) pc = fx_mul(pc, fx_from_int(1 + s.tier));
            if (g == GOOD_FUEL && w.P.hearth != FX_ONE) pc = fx_mul(pc, w.P.hearth);   // a cold country burns more
            if (g == GOOD_TOOL && at_war) pc = fx_mul(pc, fx_from_int(3));
            use[g] = ip * (fxl)pc;
            st[g] -= fxl_min(st[g], use[g]);
        }
    } else {
        use[GOOD_STAPLE] = fxl_mul(pop, kPerCap[GOOD_STAPLE]); use[GOOD_FARE] = fxl_mul(pop, kPerCap[GOOD_FARE]);
        for (int g = GOOD_FUEL; g < NUM_GOODS; ++g) {
            fx pc = kPerCap[g];
            if (g == GOOD_LUXURY) pc = fx_mul(pc, fx_from_int(1 + s.tier));
            if (g == GOOD_FUEL && w.P.hearth != FX_ONE) pc = fx_mul(pc, w.P.hearth);   // a cold country burns more
            if (g == GOOD_TOOL && at_war) pc = fx_mul(pc, fx_from_int(3));
            use[g] = fxl_mul(pop, pc);
            st[g] -= fxl_min(st[g], use[g]);
        }
    }
    st[GOOD_STAPLE] -= st[GOOD_STAPLE] / 400;
    st[GOOD_FARE] -= st[GOOD_FARE] / 100;
    if (w.P.gen_v2 || w.P.economy_living) {
        const bool hold = (w.P.economy_living || w.P.gen_v2);
        for (int g = GOOD_FUEL; g < NUM_GOODS; ++g) {
            const i64 days = hold ? (i64)kHoldDaysLiving[g] * 4 / 3 : 40;
            fxl rsv = use[g] * days;
            if (g == GOOD_METAL) {
                const u32 tw = s.workers[GOOD_TOOL];
                fxl melt = tw < (1u << 16) ? (fxl)tw * (fxl)kRate[GOOD_TOOL] : fxl_mul(fxl_from_int(tw), kRate[GOOD_TOOL]);
                if (eff_tool != FX_ONE) melt = fxl_mul(melt, eff_tool);
                rsv += melt * days;
            }
            if (st[g] > rsv) st[g] -= (st[g] - rsv) / kExcessDecayV2[g];
        }
    }
    // 3. Prices and indices.
    fxl dem[NUM_GOODS];
    fx pr_out[NUM_GOODS], ps_out[NUM_GOODS];
    const fx band = ec.band, band_lo = ec.band_lo;
    if (snap) { snap->owner = s.owner; snap->x = s.x; snap->z = s.z; }
    for (int g = 0; g < NUM_GOODS; ++g) {
        if (st[g] < 0) st[g] = 0;
        fxl dem_base = use[g];
        if (g == GOOD_METAL) {
            const u32 tw = s.workers[GOOD_TOOL];
            fxl melt = tw < (1u << 16) ? (fxl)tw * (fxl)kRate[GOOD_TOOL] : fxl_mul(fxl_from_int(tw), kRate[GOOD_TOOL]);
            if (eff_tool != FX_ONE) melt = fxl_mul(melt, eff_tool);
            dem_base += melt;
        }
        const fxl demand = dem_base * (((w.P.economy_living || w.P.gen_v2)) ? (i64)kHoldDaysLiving[g] : 30);
        const fx ratio = fx_ratio_band_pos(demand + FX_ONE, st[g] + FX_ONE, band_lo, band);
        const fx price = fx_mul(fx_mul(kGoodBase[g], ratio), fx_add(FX_ONE, bell_scaled_pre4(pre_pr, (u32)g * 4, sp_price)));
        const fx ps = fx_smooth(s.price_smoothed[g], price, F(1, 10));
        dem[g] = demand; pr_out[g] = price; ps_out[g] = ps;
        if (snap) { snap->price_sm[g] = ps; snap->dem_base[g] = dem_base; }
    }
    fx fs = s.population == 0 ? FX_ONE : fx_ratio01_pos(st[GOOD_STAPLE] + st[GOOD_FARE], need * 30 + FX_ONE);
    auto ratio30 = [&](int g) { return fx_ratio01_pos(st[g], use[g] * 30 + FX_ONE); };
    fx pt = fx_add(fx_mul(F(40, 100), fs), fx_mul(F(15, 100), ratio30(GOOD_BUILD)));
    pt = fx_add(pt, fx_add(fx_mul(F(10, 100), ratio30(GOOD_FUEL)), fx_mul(F(10, 100), tool_ratio)));
    pt = fx_add(pt, fx_add(fx_mul(F(5, 100), ratio30(GOOD_CLOTH)), fx_mul(F(20, 100), fx_sub(FX_ONE, s.unrest))));
    if (siege) pt = fx_sub(pt, F(3, 10));
    pt = fx_sub(pt, fx_mul(F(3, 10), ruin));
    const fx pros = fx_smooth(s.prosperity, fx_clamp(pt, 0, FX_ONE), F(1, 30));
    fx ut = fx_add(fx_add(fx_mul(F(1, 2), fx_sub(FX_ONE, fs)), fx_mul(F(35, 100), fx_sub(FX_ONE, fe.coh))), fx_mul(F(15, 100), fe.wear));
    ut = fx_add(ut, fe.greedy_ut);
    ut = fx_sub(ut, fe.kind_ut);
    if (fe.dir_ut) ut = fx_add(ut, fe.dir_ut);                                  // a tax directive of the realm
    ut = fx_add(ut, fx_mul(F(2, 10), ruin));
    const fx unrest = fx_smooth(s.unrest, fx_clamp(ut, 0, FX_ONE), F(1, 40));
    const i32 gt = (i32)(s.population * 3 / 100 * (1u + s.walls));
    i32 gar = s.garrison;
    if (!siege) gar += (gt - gar) / 50 + (gt > gar ? 1 : (gt < gar ? -1 : 0));
    gar = gar < 0 ? 0 : (gar > 65535 ? 65535 : gar);

    // Fast path: 99.99% of settlement-days emit neither EK_PRICE_SHOCK nor EK_FAMINE and only write disjoint
    // scalar fields on their own Settlement row (never read by any other settlement during this pass).
    const bool shock_staple = s.price[GOOD_STAPLE] > 0 && pr_out[GOOD_STAPLE] > fx_mul(s.price[GOOD_STAPLE], F(3, 2)) &&
                              pr_out[GOOD_STAPLE] >= ec.shock_min_staple;
    const bool shock_tool = s.price[GOOD_TOOL] > 0 && pr_out[GOOD_TOOL] > fx_mul(s.price[GOOD_TOOL], F(3, 2)) &&
                            pr_out[GOOD_TOOL] >= ec.shock_min_tool;
    const bool new_famine = fs < F(15, 100) && !(s.flags & SF_FAMINE) && s.population >= 50;
    if (!shock_staple && !shock_tool && !new_famine) {
        for (int g = 0; g < NUM_GOODS; ++g) {
            s.stock[g] = st[g]; s.demand[g] = dem[g]; s.price[g] = pr_out[g]; s.price_smoothed[g] = ps_out[g];
        }
        if (fs > F(4, 10)) s.flags &= ~SF_FAMINE;
        s.food_security = fs; s.prosperity = pros; s.unrest = unrest; s.garrison = (u16)gar;
        return;
    }
    // Event-emitting settlement: defer through OP_ECO_DAY so events & M4 situations apply in exact order_key order.
    i64 ext_buf[4 * NUM_GOODS];
    for (int g = 0; g < NUM_GOODS; ++g) {
        ext_buf[g] = st[g]; ext_buf[NUM_GOODS + g] = dem[g];
        ext_buf[2 * NUM_GOODS + g] = (i64)((u64)(u32)pr_out[g] | ((u64)(u32)ps_out[g] << 32));
    }
    ext_buf[3 * NUM_GOODS + 0] = fs; ext_buf[3 * NUM_GOODS + 1] = pros;
    ext_buf[3 * NUM_GOODS + 2] = unrest; ext_buf[3 * NUM_GOODS + 3] = gar;
    Ctx c{w, tick, s.id, out_sink, 0};
    c.issuer_h = sr.eh; c.key_pass = pass; c.key_lazy = true;
    c.emit_ext(OP_ECO_DAY, s.id, ext_buf, 4 * NUM_GOODS);
}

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
    fx eff_tool = FX_ONE, eff_lux = FX_ONE;
    const fx toll = wild_toll(w, s);
    if (w.P.economy_living) {
        eff_tool = craft_effort(s.stock[GOOD_TOOL], fxl_mul(pop, kPerCap[GOOD_TOOL]) * (at_war ? 3 : 1), GOOD_TOOL);
        eff_lux = craft_effort(s.stock[GOOD_LUXURY], fxl_mul(pop, kPerCap[GOOD_LUXURY]) * (1 + s.tier), GOOD_LUXURY);
    }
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
            if (eff_tool != FX_ONE) out = fxl_mul(out, eff_tool);
            out = fxl_min(out, fxl_min(st[GOOD_METAL], st[GOOD_FUEL] * 2));
            st[GOOD_METAL] -= out; st[GOOD_FUEL] -= out / 2;
        } else if (g == GOOD_LUXURY) {                            // 1/2 CLOTH + 3/10 METAL per unit
            if (eff_lux != FX_ONE) out = fxl_mul(out, eff_lux);
            out = fxl_min(out, fxl_min(st[GOOD_CLOTH] * 2, fxl_mul(st[GOOD_METAL], F(10, 3))));
            st[GOOD_CLOTH] -= out / 2; st[GOOD_METAL] -= fxl_mul(out, F(3, 10));
        }
        if (out < 0) out = 0;
        if (toll > 0 && g == GOOD_STAPLE) out -= fxl_mul(out, toll);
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
        if (g == GOOD_FUEL && w.P.hearth != FX_ONE) pc = fx_mul(pc, w.P.hearth);   // a cold country burns more
        if (g == GOOD_TOOL && at_war) pc = fx_mul(pc, fx_from_int(3));          // the war eats weapons
        use[g] = fxl_mul(pop, pc);
        st[g] -= fxl_min(st[g], use[g]);
    }
    st[GOOD_STAPLE] -= st[GOOD_STAPLE] / 400;                       // spoilage
    st[GOOD_FARE] -= st[GOOD_FARE] / 100;
    if (w.P.gen_v2 || w.P.economy_living) {
        const bool hold = (w.P.economy_living || w.P.gen_v2);
        for (int g = GOOD_FUEL; g < NUM_GOODS; ++g) {
            const i64 days = hold ? (i64)kHoldDaysLiving[g] * 4 / 3 : 40;
            fxl rsv = use[g] * days;
            if (g == GOOD_METAL) rsv += fxl_mul(fxl_mul(fxl_from_int(s.workers[GOOD_TOOL]), kRate[GOOD_TOOL]), eff_tool) * days;
            if (st[g] > rsv) st[g] -= (st[g] - rsv) / kExcessDecayV2[g];
        }
    }
    // 3. Prices and indices.
    i64 out[4 * NUM_GOODS];
    fx band = w.P.price_band, band_lo = fx_div(FX_ONE, band);
    for (int g = 0; g < NUM_GOODS; ++g) {
        if (st[g] < 0) st[g] = 0;
        const i64 hold_days = ((w.P.economy_living || w.P.gen_v2)) ? (i64)kHoldDaysLiving[g] : 30;
        fxl demand = use[g] * hold_days;
        if (g == GOOD_METAL) demand += fxl_mul(fxl_mul(fxl_from_int(s.workers[GOOD_TOOL]), kRate[GOOD_TOOL]), eff_tool) * hold_days;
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
    if (of) { const fx du = directive_unrest(w, *of); if (du) ut = fx_add(ut, du); }   // a tax directive of the realm
    ut = fx_add(ut, fx_mul(F(2, 10), ruin));
    fx unrest = fx_smooth(s.unrest, fx_clamp(ut, 0, FX_ONE), F(1, 40));
    i32 gt = (i32)(s.population * 3 / 100 * (1u + s.walls));
    i32 gar = s.garrison;
    if (!siege) gar += (gt - gar) / 50 + (gt > gar ? 1 : (gt < gar ? -1 : 0));
    out[3 * NUM_GOODS + 0] = fs; out[3 * NUM_GOODS + 1] = pros; out[3 * NUM_GOODS + 2] = unrest;
    out[3 * NUM_GOODS + 3] = gar < 0 ? 0 : (gar > 65535 ? 65535 : gar);
    c.emit_ext(OP_ECO_DAY, s.id, out, 4 * NUM_GOODS);
}

// Outlaws on the way to a town: half its province's danger and what it lacks of ordinary safety (lairs are the hazard
// pass's own). A cart is plundered and held up by the same measure (caravan_hazards).
fx outlaw_danger(const World& w, const Settlement& s) {
    const size_t prov = id_index(s.province);
    const fx d = prov < w.provinces.size() ? fx_mul(w.provinces[prov].danger, F(1, 2)) : 0;
    return fx_clamp(fx_add(d, fx_max(0, fx_sub(F(1, 2), s.safety))), 0, FX_ONE);
}

// What a carter still reckons a trip worth on that road: two and a half times the danger is taken off, so to a town whose
// safety is at its floor nobody goes
// (while a player is in the world and economy.caravan_raid_rate is on, like the hazards themselves).
fx cart_nerve(fx from, fx to) { return fx_clamp(fx_sub(FX_ONE, fx_mul(F(5, 2), fx_max(from, to))), 0, FX_ONE); }

void relief_came(World& w, Party& p, fxl load);       // below

// ---------------------------------------------------------------- P5 daily: caravans (Parties)
void run_caravan_chunk(World& w, const EcoPassCache::SettSnap* sett, const EntityId* ids, size_t n,
                       Tick tick, u32 pass, fx caravan_q, bool any_hostile, CaravanSink& out) {
    const bool wary = w.P.car_raid > 0 && w.live_player();
    for (size_t i = 0; i < n; ++i) {
        if (i + 6 < n) __builtin_prefetch(&w.parties[id_index(ids[i + 6])]);
        const EntityId pid = ids[i];
        const u32 pi = (u32)id_index(pid);
        Party& p = w.parties[pi];
        if (!(p.flags & PTF_ALIVE)) continue;
        const World::PartyRng& pr = w.party_rng[pi];
        if (p.order != PO_IDLE) {
            if (tick >= p.arrive) {
                const u32 hi = (u32)id_index(p.home);
                if (p.order == PO_RETURN) {
                    const fxl any_cg = p.cargo[0] | p.cargo[1] | p.cargo[2] | p.cargo[3] |
                                       p.cargo[4] | p.cargo[5] | p.cargo[6] | p.cargo[7];
                    if (any_cg == 0) {
                        // Empty return arrival touches no Settlement or Person: complete in-place in parallel.
                        const EcoPassCache::SettSnap& hs = sett[hi];
                        p.x = hs.x; p.z = hs.z; p.goal = 0; p.order = PO_IDLE;
                        p.depart = tick; p.arrive = tick + 2 * TICKS_PER_DAY;
                        ++out.inline_cmds;
                        continue;
                    }
                }
                u32 lrow = p.leader_row;
                u8 has_lr = 0;
                if (p.leader) {
                    const u32 idx = lrow & ~World::ROW_HASHED;
                    const bool ok_cached = (lrow != 0xFFFFFFFFu) &&
                        ((lrow & World::ROW_HASHED) ? (idx < w.hpersons.size() && w.hpersons[idx].id == p.leader)
                                                    : (idx < w.persons.size() && w.persons[idx].id == p.leader));
                    if (ok_cached) {
                        has_lr = 1;
                    } else if (w.find_person_row(p.leader, lrow)) {
                        p.leader_row = lrow;
                        has_lr = 1;
                    }
                }
                const u64 ok = mix64(mix64(pr.h_apply ^ (u64)tick) ^ (u64)pass);
                out.ops.push_back(CaravanOp{ok, pid, p.goal, pi, hi, (u32)id_index(p.goal), lrow, 0, 0, 0, 0, 0, has_lr});
                continue;
            }
            if (!any_hostile || !p.owner || id_serial(p.owner) >= w.faction_has_hostile_army.size() ||
                !w.faction_has_hostile_army[id_serial(p.owner)]) continue;
            const u64 pre_c = mix64(pr.h_caravan ^ (u64)tick);
            if ((fx)(mix64(pre_c) >> 48) >= caravan_q) continue;
            i32 x, z; w.party_pos(p, tick, x, z);
            EntityId foe = hostile_army_near(w, p.owner, x, z, 32000);
            if (foe) {
                const EntityId l_ent = p.leader ? p.leader : pid;
                RngCursor rc = (l_ent == pid) ? RngCursor(w.R, pid, pr.eh, Stream::ECO_Caravan, (u64)tick)
                                              : RngCursor(w.R, l_ent, Stream::ECO_Caravan, (u64)tick);
                const u64 ok = mix64(mix64(pr.h_apply ^ (u64)tick) ^ (u64)pass);
                out.ops.push_back(CaravanOp{ok, pid, foe, pi, (u32)id_index(p.home), 0, 0, rc.unit(), war_cause(w, p.owner, w.party(foe).owner), 0, 2, 0, 0});
            }
            continue;
        }
        if (tick < p.arrive) continue;
        const u64 pre_c = mix64(pr.h_caravan ^ (u64)tick);
        if ((fx)(mix64(pre_c) >> 48) >= caravan_q) continue;
        const size_t hi = id_index(p.home);
        const Settlement& home = w.settlements[hi];
        const EcoPassCache::SettSnap& hsnap = sett[hi];
        const fx cap = fx_from_int(40 + 30 * home.tier);
        const fxl capv = fxl_mul(cap, FX_ONE);
        const bool cap_fast = capv < (1ll << 30);
        const bool pass_shut = w.road_weather.pass == RP_SHUT && w.road_weather_at(home.x, home.z);
        fxl qcap[NUM_GOODS]; fx ask[NUM_GOODS];
        int sg[NUM_GOODS], ns = 0;
        for (int g = 0; g < NUM_GOODS; ++g) {
            const fxl sur = home.stock[g] - hsnap.dem_base[g] * keep_days(w, g);
            if (sur > 0) {
                sg[ns++] = g;
                qcap[g] = fxl_min(sur / 4, capv);
                ask[g] = fx_mul(hsnap.price_sm[g], F(115, 100));
            }
        }
        if (ns == 0) continue;
        const bool home_at_war = home.owner && !w.faction(home.owner).wars.empty();
        const bool home_hostile_army = any_hostile && home_at_war && id_serial(home.owner) < w.faction_has_hostile_army.size() &&
                                       w.faction_has_hostile_army[id_serial(home.owner)] != 0;
        const std::vector<u32>& rts = w.routes[hi];
        const std::vector<i64>& rdist = w.route_dist[hi];
        i32 best = -1; i64 best_dist = 0; fxl best_v = fxl_from_int(3);
        for (size_t ri = 0; ri < rts.size(); ++ri) {
            const u32 j = rts[ri];
            const EcoPassCache::SettSnap& d = sett[j];
            if (pass_shut && w.over_mountain(home.x, home.z, d.x, d.z)) continue;   // §20.18: nobody sets out over a shut pass
            if (home_at_war) {
                if (w.at_war(home.owner, d.owner)) continue;
                if (home_hostile_army && hostile_army_near(w, home.owner, d.x, d.z, 48000)) continue;
            }
            fxl v = 0;
            for (int k = 0; k < ns; ++k) {
                const int g = sg[k];
                const fx margin = fx_sub(d.price_sm[g], ask[g]);
                if (margin > 0) {
                    const fxl amt = fxl_min(qcap[g], d.dem_base[g] * load_days(w) + FX_ONE);
                    v += cap_fast ? ((amt * (i64)margin + 0x8000) >> 16) : fxl_mul(amt, margin);
                }
            }
            if (wary) v = fxl_mul(v, cart_nerve(outlaw_danger(w, home), outlaw_danger(w, w.settlements[j])));
            v -= fxl_from_int(rdist[ri] / 4000);
            if (v > best_v) { best_v = v; best = (i32)j; best_dist = rdist[ri]; }
        }
        if (best < 0) continue;
        const EcoPassCache::SettSnap& d = sett[(size_t)best];
        CaravanCargo cg{};
        u8 mask = 0;
        for (int k = 0; k < ns; ++k) {
            const int g = sg[k];
            const fx margin = fx_sub(d.price_sm[g], ask[g]);
            if (margin > 0) {
                const fxl amt = fxl_min(qcap[g], d.dem_base[g] * load_days(w) + FX_ONE);
                cg.v[g] = amt;
                if (amt > 0) mask |= (u8)(1u << g);
            }
        }
        const u32 cidx = (u32)out.cargos.size();
        out.cargos.push_back(cg);
        const u64 ok = mix64(mix64(pr.h_apply ^ (u64)tick) ^ (u64)pass);
        out.ops.push_back(CaravanOp{ok, pid, w.settlements[(size_t)best].id, pi, (u32)hi, (u32)best, 0, best_dist, 0, cidx, 1, mask, 0});
    }
}

void apply_caravan_op(World& w, const EcoPassCache::SettSnap* sett, const CaravanOp& op, const CaravanCargo* cargo) {
    if (op.kind == 0) {
        Party& p = w.parties[op.party_idx];
        if (!(p.flags & PTF_ALIVE) || p.order == PO_IDLE || p.goal != op.target) return;
        const size_t di = op.target_idx;
        const size_t hi = op.home_idx;
        Settlement& d = w.settlements[di];
        const EcoPassCache::SettSnap& dsnap = sett[di];
        const EcoPassCache::SettSnap& hsnap = sett[hi];
        const fxl relief = p.cargo[GOOD_STAPLE];
        fxl revenue = 0;
        for (int g = 0; g < NUM_GOODS; ++g) {
            const fxl cg = p.cargo[g];
            if (cg != 0) {
                d.stock[g] += cg;
                const fx ps = dsnap.price_sm[g];
                revenue += (cg > 0 && cg < (1ll << 30)) ? (((cg * (i64)ps) + 0x8000) >> 16) : fxl_mul(cg, ps);
                p.cargo[g] = 0;
            }
        }
        if (p.flags & PTF_RELIEF) { relief_came(w, w.parties[op.party_idx], relief); revenue = 0; }   // nobody's trade
        if (revenue >= 10 && p.leader) {
            Person* lp = nullptr;
            if (op.has_leader_row) {
                Person& cand = w.row(op.leader_row);
                if (cand.id == p.leader) lp = &cand;
            }
            if (!lp) lp = w.find_person(p.leader);
            if (lp && (lp->flags & PF_ALIVE)) lp->wealth += revenue / 10;
        }
        if (p.order == PO_TRADE) {
            Settlement& h = w.settlements[hi];
            const fx cap = fx_from_int(40 + 30 * h.tier);
            const fxl capv = fxl_mul(cap, FX_ONE);
            for (int g = 0; g < NUM_GOODS; ++g) {
                const fxl surplus = d.stock[g] - dsnap.dem_base[g] * keep_days(w, g);
                if (surplus <= 0 || hsnap.price_sm[g] <= fx_mul(dsnap.price_sm[g], F(115, 100))) continue;
                const fxl amt = fxl_max(0, fxl_min(fxl_min(surplus / 4, hsnap.dem_base[g] * load_days(w) + FX_ONE), capv));
                d.stock[g] -= amt; p.cargo[g] = amt;
            }
            const Tick leg = (p.arrive > p.depart) ? (p.arrive - p.depart) : (TICKS_PER_DAY + route_distance(w, d.id, h.id) / CARAVAN_SPEED);
            p.x = dsnap.x; p.z = dsnap.z; p.goal = h.id; p.order = PO_RETURN; p.depart = w.tick;
            p.arrive = w.tick + leg;
            if (revenue > 0)
                h.prosperity = fx_min(FX_ONE, fx_add(h.prosperity, fx_min(F(1, 100), fx_narrow((revenue / (fxl)(1 + h.population)) >> 6))));
        } else {
            p.x = hsnap.x; p.z = hsnap.z; p.goal = 0; p.order = PO_IDLE; p.depart = w.tick; p.arrive = w.tick + 2 * TICKS_PER_DAY;
        }
        return;
    }
    if (op.kind == 1) {
        Party& p = w.parties[op.party_idx];
        if (!(p.flags & PTF_ALIVE) || p.order != PO_IDLE) return;
        Settlement& h = w.settlements[op.home_idx];
        const EcoPassCache::SettSnap& dsnap = sett[op.target_idx];
        if (h.owner && dsnap.owner && w.at_war(h.owner, dsnap.owner)) return;
        fxl total = 0;
        const fxl* ext = cargo->v;
        for (int g = 0; g < NUM_GOODS; ++g) {
            if (op.cargo_mask & (1u << g)) {
                const fxl amt = fxl_max(0, fxl_min(ext[g], h.stock[g]));
                h.stock[g] -= amt; p.cargo[g] = amt; total += amt;
            } else {
                p.cargo[g] = 0;
            }
        }
        if (total <= 0) return;
        p.owner = h.owner; p.x = h.x; p.z = h.z; p.goal = op.target; p.order = PO_TRADE; p.depart = w.tick;
        const i64 d_vox = op.a0 > 0 ? op.a0 : route_distance(w, h.id, op.target);
        p.arrive = w.tick + TICKS_PER_DAY + d_vox / CARAVAN_SPEED;
        return;
    }
    // Rare OP_CARAVAN_LOST: delegate to canonical applier.
    Command cmd{op.issuer, 0, OP_CARAVAN_LOST, 0, op.target, {op.a0, 0, 0, 0}, op.cause, op.order_key, 0, 0};
    apply_economy(w, cmd, nullptr);
}

void intent_caravan(Ctx& c) {
    const World& w = c.w;
    const Party& p = w.party(c.issuer);
    if (!(p.flags & PTF_ALIVE)) return;
    const Settlement& home = w.settlement(p.home);
    // The ECO_Caravan cursor is made where its one draw is taken (perf, S11 round 3): most calls end before
    // any draw, and a cursor made later draws the same values.
    if (p.order == PO_IDLE) {
        if (c.tick < p.arrive) return;                               // resting / refitting
        // ECO_Caravan takes one fixed-probability draw F(1, 2) independent of route choice: checking it first
        // skips 50% of all idle caravan route searches with 100% bit-identical results.
        RngCursor r = c.rng(Stream::ECO_Caravan);
        if (!r.chance(F(1, 2))) return;
        const fx cap = fx_from_int(40 + 30 * home.tier);
        i32 best = -1; i64 best_dist = 0; fxl best_v = fxl_from_int(3);
        const bool wary = w.P.car_raid > 0 && w.live_player();
    const std::vector<u32>& rts = w.routes[id_index(home.id)];
        const std::vector<i64>& rdist = w.route_dist[id_index(home.id)];
        const bool home_at_war = home.owner && !w.faction(home.owner).wars.empty();
        const bool home_hostile_army = home_at_war && id_serial(home.owner) < w.faction_has_hostile_army.size() &&
                                       w.faction_has_hostile_army[id_serial(home.owner)] != 0;
        const fxl capv = fxl_mul(cap, FX_ONE);
        const bool pass_shut = w.road_weather.pass == RP_SHUT && w.road_weather_at(home.x, home.z);
        fxl qcap[NUM_GOODS]; fx ask[NUM_GOODS];
        int sg[NUM_GOODS], ns = 0;
        for (int g = 0; g < NUM_GOODS; ++g) {
            const fxl sur = home.stock[g] - home.demand[g] * 3 / 2;
            if (sur > 0) {
                sg[ns++] = g;
                qcap[g] = fxl_min(sur / 4, capv);
                ask[g] = fx_mul(home.price_smoothed[g], F(115, 100));
            }
        }
        if (ns == 0) return;
        for (size_t ri = 0; ri < rts.size(); ++ri) {
            const u32 j = rts[ri];
            const Settlement& d = w.settlements[j];
            if (pass_shut && w.over_mountain(home.x, home.z, d.x, d.z)) continue;   // §20.18: nobody sets out over a shut pass
            if (home_at_war) {
                if (w.at_war(home.owner, d.owner)) continue;
                if (home_hostile_army && hostile_army_near(w, home.owner, d.x, d.z, 48000)) continue;
            }
            fxl v = 0;
            for (int k = 0; k < ns; ++k) {
                const int g = sg[k];
                const fx margin = fx_sub(d.price_smoothed[g], ask[g]);
                if (margin > 0) {
                    const fxl amt = fxl_min(qcap[g], d.demand[g] / 3 + FX_ONE);
                    v += fxl_mul(amt, margin);
                }
            }
            if (wary) v = fxl_mul(v, cart_nerve(outlaw_danger(w, home), outlaw_danger(w, w.settlements[j])));
            v -= fxl_from_int(rdist[ri] / 4000);
            if (v > best_v) { best_v = v; best = (i32)j; best_dist = rdist[ri]; }
        }
        if (best < 0) return;
        const Settlement& d = w.settlements[(size_t)best];
        fxl best_cargo[NUM_GOODS] = {};
        for (int k = 0; k < ns; ++k) {
            const int g = sg[k];
            const fx margin = fx_sub(d.price_smoothed[g], ask[g]);
            if (margin > 0) best_cargo[g] = fxl_min(qcap[g], d.demand[g] / 3 + FX_ONE);
        }
        c.emit_ext(OP_CARAVAN_DEPART, d.id, best_cargo, NUM_GOODS, best_dist);
        return;
    }
    if (c.tick >= p.arrive) { c.emit(OP_CARAVAN_ARRIVE, p.goal); return; }
    if (!p.owner || id_serial(p.owner) >= w.faction_has_hostile_army.size() || !w.faction_has_hostile_army[id_serial(p.owner)]) return;
    RngCursor r = c.rng(Stream::ECO_Caravan);
    if (!r.chance(F(1, 2))) return;
    i32 x, z; w.party_pos(p, c.tick, x, z);
    EntityId foe = hostile_army_near(w, p.owner, x, z, 32000);       // 2 km
    if (foe) {
        RngCursor rc = c.rng(Stream::ECO_Caravan, p.leader ? p.leader : p.id);
        c.emit(OP_CARAVAN_LOST, foe, rc.unit(), 0, 0, 0, war_cause(w, p.owner, w.party(foe).owner));
    }
}

// ---------------------------------------------------------------- relief (§20.21; cloud PR, 2026-12-24, by the lead's word)
// A merchant's cart holds a day's bread for a hundred, so a town whose granary burnt stood at the price ceiling for a month and
// was dear for a season: trade brings wares, not a harvest. Its ruler can do more. From the day a town has bread for ten days
// or less (three times its fair price, the ceiling a day or two off) until it has four weeks' again, the towns of the same realm
// that have grain over their own fair store give half of it, five days of the hungry town's bread at most, every other day, to wagons the ruler
// pays: half its price from the treasury, and no more than half of what lies there. They are that town's own caravan, on the caravans' road, in the caravans' time, half as long again in winter; what befalls a caravan befalls them.
// Where no town of the realm has any to give, the ruler buys it (2026-12-30): from the nearest town of a crown it is not at war with, or of none,
// at that town's full price, and the coin goes to its crown. In three hungry towns of ten the own realm had nothing, and nothing came at all.
// Nothing is made: every measure leaves a barn. Loops back: a poor realm sends little or nothing, a realm that feeds
// one town has less for its next war, and a store that stands near its fair measure again calls for no more. No draw.
constexpr int kReliefCarts = 4;           // as many on the road to one town
constexpr i64 kReliefEvery = 2;           // days between one load and the next: a ruler hears, writes, and wagons are found
constexpr i64 kReliefDays = 5;            // days of the hungry town's bread in one load
constexpr i64 kReliefFrom = 10;           // days of bread in store at which its ruler hears of it
constexpr i64 kReserveHead = 4;           // coin a head a crown keeps by it before it pays for works (works_month): twice what worldgen gives it
constexpr i64 kReliefUntil = 28;          // ... and at which, with what is on the way, no more is sent
// One cart for the hungry town `d`, from the nearest town of the realm with grain to spare and its cart at home; if there is none, the nearest abroad.
// `shamed` (riot_day): a barn keeps ten days' bread instead of thirty, and the whole purse is open instead of half. The load, 0 when nothing goes.
struct ReliefPlan { EntityId from = 0, cart = 0; i64 far = 0; fxl load = 0; fx price = 0; };
static ReliefPlan relief_plan(const World& w, const Settlement& d, Tick t, bool shamed, fxl pledge) {
    const Faction& f = w.faction(d.owner);
    const fxl a_day = fxl_mul(fxl_from_int(d.population), kPerCap[GOOD_STAPLE]);
    const i64 keep = shamed ? kReliefFrom : kHoldDaysLiving[GOOD_STAPLE];
    const bool at_war = !f.wars.empty();
    ReliefPlan r;
    if (at_war && hostile_army_near(w, d.owner, d.x, d.z, 48000)) return r;
    for (int abroad = 0; abroad < 2 && !r.cart; ++abroad) for (EntityId pid : w.live_caravans) {
        const Party& p = w.party(pid);
        if (p.order != PO_IDLE || t < p.arrive || p.home == d.id) continue;
        const Settlement& h = w.settlement(p.home);
        if ((h.owner != d.owner) != (abroad == 1) || h.besieger || h.population < 50 || w.at_war(d.owner, h.owner)) continue;
        const fxl spare = h.stock[GOOD_STAPLE] - fxl_mul(fxl_from_int(h.population), kPerCap[GOOD_STAPLE]) * keep;
        if (spare < a_day) continue;
        const i64 far = route_distance(w, h.id, d.id);
        if (r.from && far >= r.far) continue;
        if (at_war && hostile_army_near(w, d.owner, h.x, h.z, 48000)) continue;
        r.from = h.id; r.cart = pid; r.far = far;
    }
    if (!r.cart) return r;
    const Settlement& h = w.settlement(r.from);
    const fxl spare = h.stock[GOOD_STAPLE] - fxl_mul(fxl_from_int(h.population), kPerCap[GOOD_STAPLE]) * keep;
    r.load = fxl_min(spare / 2, a_day * kReliefDays);
    const fx full = fx_max(1, h.price_smoothed[GOOD_STAPLE]);
    r.price = h.owner != d.owner ? full : full / 2;
    const fxl purse = (shamed ? f.treasury : f.treasury / 2) + pledge;
    if (fxl_mul(r.load, r.price) > purse) r.load = fxl_div(purse, r.price);
    if (r.load < a_day / 2) r.load = 0;                                // not worth a wagon
    return r;
}
static i64 relief_ticks(Tick t, i64 far) { const Tick leg = TICKS_PER_DAY + far / CARAVAN_SPEED; return month_of(t) >= 9 ? leg * 3 / 2 : leg; }
static fxl send_relief(World& w, Settlement& d, Tick t, bool shamed) {
    const ReliefPlan r = relief_plan(w, d, t, shamed, 0);
    if (!r.load) return 0;
    Settlement& h = w.settlement(r.from);
    Faction& payer = w.faction(d.owner);
    h.stock[GOOD_STAPLE] -= r.load;
    payer.treasury -= fxl_mul(r.load, r.price);
    if (h.owner != d.owner && h.owner) w.faction(h.owner).treasury += fxl_mul(r.load, r.price);
    ++w.faction_gen;
    Party& p = w.party(r.cart);
    for (int g = 0; g < NUM_GOODS; ++g) p.cargo[g] = 0;
    p.cargo[GOOD_STAPLE] = r.load;
    p.owner = h.owner; p.x = h.x; p.z = h.z; p.goal = d.id; p.order = PO_TRADE; p.depart = t; p.flags |= PTF_RELIEF;
    p.arrive = t + relief_ticks(t, r.far);
    p.cause = w.emit(EK_RELIEF, d.id, {{d.id, AR_BENEFICIARY}, {r.from, AR_AGENT}, {payer.leader, AR_AGENT}, {r.cart, AR_INSTRUMENT}}, 0, 0, FX_ONE, F(20, 100),
                     fxl_floor(r.load), (p.arrive - t + TICKS_PER_DAY - 1) / TICKS_PER_DAY);
    w.events.back().subkind = RELIEF_SENT;
    return r.load;
}
void relief_day(World& w, Tick t) {
    std::vector<std::pair<EntityId, fxl>> coming;                  // (town, grain on the way), one entry a cart
    for (EntityId pid : w.live_caravans) {
        Party& p = w.party(pid);
        if (!(p.flags & PTF_RELIEF)) continue;
        if (p.order != PO_TRADE) p.flags &= ~(u32)PTF_RELIEF;      // lost on the road
        else coming.push_back({p.goal, p.cargo[GOOD_STAPLE]});
    }
    for (size_t i = 0; i < w.settlements.size(); ++i) {
        Settlement& d = w.settlements[i];
        if (d.population < 50 || !d.owner) { d.flags &= ~(u32)SF_RELIEF; continue; }
        const fxl bread = d.stock[GOOD_STAPLE], a_day = fxl_mul(fxl_from_int(d.population), kPerCap[GOOD_STAPLE]);
        if (bread <= a_day * kReliefFrom) d.flags |= SF_RELIEF;
        else if (bread >= a_day * kReliefUntil) d.flags &= ~(u32)SF_RELIEF;
        if (!(d.flags & SF_RELIEF) || d.besieger || (t / TICKS_PER_DAY + (i64)i) % kReliefEvery) continue;
        const Faction& f = w.faction(d.owner);
        if (!(f.flags & FF_ALIVE) || !f.leader || f.treasury <= 0) continue;
        fxl has = d.stock[GOOD_STAPLE]; int carts = 0;
        for (auto& c : coming) if (c.first == d.id) { has += c.second; ++carts; }
        if (carts >= kReliefCarts || has >= a_day * kReliefUntil) continue;
        if (const fxl load = send_relief(w, d, t, false)) coming.push_back({d.id, load});
    }
}

// ---------------------------------------------------------------- a hungry town rises (§20.27; cloud PR, 2026-12-30, by the lead's word)
// Bread at twice its price (smoothed: so for a good week), no siege, and in ten days neither a cart of the ruler's come nor one on its way: from
// then on one day in twelve the town goes and stands before its granary. What it stands there for is on record (causes[0]): the last cart lost, a
// fire, a drought, a war. Three days later it is over. Bread has come of itself, or the ruler sends a cart after all, past his thrift: shame
// opens a purse that need did not; or he has nothing, and the town's people think the worse of him and its unrest grows. Nothing is made: that
// cart is a cart like any (send_relief). A player who rules answers for himself. No town rises twice within two years: once it has stood there, it is not believed so soon again.
constexpr i64 kRiotQuiet = 10, kRiotLasts = 3, kRiotAgain = 720, kRiotOdds = 12;
static bool relief_since(const World& w, EntityId sid, Tick from) {
    for (EntityId pid : w.live_caravans) if ((w.party(pid).flags & PTF_RELIEF) && w.party(pid).goal == sid) return true;
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick >= from; --i) if (w.events[i - 1].kind == EK_RELIEF && w.events[i - 1].place == sid) return true;
    return false;
}
static EventId riot_cause(const World& w, const Settlement& s, Tick t) {
    EventId war = 0;
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick > t - 120 * TICKS_PER_DAY; --i) {
        const Event& e = w.events[i - 1];
        if (e.kind == EK_CARAVAN_LOST && e.place == s.id) return e.id;
        if ((e.kind == EK_FIRE_STARTED || e.kind == EK_SACKED || e.kind == EK_SETTLEMENT_CAPTURED || e.kind == EK_SIEGE_LAID) && e.place == s.id) return e.id;
        if (e.kind == EK_DROUGHT && id_index(e.place) < w.settlements.size() && id_type(e.place) == T_SETTLEMENT && w.settlement(e.place).province == s.province) return e.id;
        if (!war && e.kind == EK_WAR_DECLARED) for (const Actor& a : e.actors) if (a.id == s.owner) war = e.id;
    }
    return war;
}
// Whether somebody has already made an end of the rising `rose` (OP_P_RIOT).
static bool riot_ended(const World& w, const Event& rose) {
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick >= rose.tick; --i) if (w.events[i - 1].kind == EK_RIOT && w.events[i - 1].causes[0] == rose.id) return true;
    return false;
}
void riot_day(World& w, Tick t) {
    std::vector<std::pair<EntityId, EventId>> over;                    // risings of three days ago
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick > t - (kRiotLasts + 1) * TICKS_PER_DAY; --i) {
        const Event& e = w.events[i - 1];
        if (e.kind == EK_RIOT && e.subkind == RIOT_ROSE && t / TICKS_PER_DAY - e.tick / TICKS_PER_DAY == kRiotLasts && !riot_ended(w, e)) over.push_back({e.place, e.id});
    }
    for (auto& [sid, rose] : over) {
        Settlement& s = w.settlement(sid);
        const EntityId fid = s.owner, ruler = fid && (w.faction(fid).flags & FF_ALIVE) ? w.faction(fid).leader : 0;
        u16 step = RIOT_UNHEARD;
        if (s.price_smoothed[GOOD_STAPLE] < kGoodBase[GOOD_STAPLE] * 3 / 2) step = RIOT_FED;
        else if (relief_since(w, sid, t - kRiotLasts * TICKS_PER_DAY)) step = RIOT_HEARD;
        else if (ruler && !s.besieger && !w.is_player(ruler) && w.faction(fid).treasury > 0 && send_relief(w, s, t, true)) step = RIOT_HEARD;
        s.unrest = fx_clamp(fx_add(s.unrest, step == RIOT_UNHEARD ? F(10, 100) : -F(15, 100)), 0, FX_ONE);
        const EventId ev = w.emit(EK_RIOT, sid, {{sid, AR_AGENT}, {ruler, AR_TARGET}, {fid, AR_TARGET}}, rose, 0, FX_ONE, F(20, 100));
        w.events.back().subkind = step;
        w.witness(ev);
    }
    const u64 day = (u64)(t / TICKS_PER_DAY);
    for (size_t i = 0; i < w.settlements.size(); ++i) {
        const Settlement& s = w.settlements[i];
        if (s.population < 150 || !s.owner || s.besieger || s.price_smoothed[GOOD_STAPLE] < kGoodBase[GOOD_STAPLE] * 2) continue;
        RngCursor r(w.R, s.id, Stream::POL_Plot, 0x5107ull << 32 | day);
        if (!r.chance(FXR(1, kRiotOdds))) continue;
        const Faction& f = w.faction(s.owner);
        if (!(f.flags & FF_ALIVE) || !f.leader || relief_since(w, s.id, t - kRiotQuiet * TICKS_PER_DAY)) continue;
        bool lately = false;
        for (size_t k = w.events.size(); k > 0 && !lately && w.events[k - 1].tick > t - kRiotAgain * TICKS_PER_DAY; --k) lately = w.events[k - 1].kind == EK_RIOT && w.events[k - 1].place == s.id;
        if (lately) continue;
        const fxl two_days = fxl_mul(fxl_from_int(s.population * 2), kPerCap[GOOD_STAPLE]);
        const u8 why = f.treasury < fxl_mul(two_days, kGoodBase[GOOD_STAPLE]) ? RW_PURSE : s.flags & SF_RELIEF ? RW_BARNS : RW_UNTOLD;
        const EventId ev = w.emit(EK_RIOT, s.id, {{s.id, AR_AGENT}, {f.leader, AR_TARGET}, {f.id, AR_TARGET}}, riot_cause(w, s, t), 0, FXR(s.population, std::max<u32>(1, w.realm_population(f.id))), F(35, 100),
                                  (i64)s.price_smoothed[GOOD_STAPLE] * 100 / kGoodBase[GOOD_STAPLE], why);
        w.events.back().subkind = RIOT_ROSE;
        w.witness(ev);
    }
}

// ---------------------------------------------------------------- a player at the risen town (OP_P_RIOT, §20.28)
// The history does with a rising what it does without him; here is what he can do about it, once, while it lasts. Every way is an end:
//   BREAD  grain out of his own pack goes into the town's barn; the town goes home fed for an evening, by him.
//   WORD   he moves the ruler, and may answer for some of the price himself: his coin goes into the crown's chest, and the cart is a cart like any
//          (send_relief, past the ruler's thrift). Where no cart would leave, nothing happens and nothing is taken: RX_NO_CART.
//   CROWD, WATCH  blows, fought in the Bubble; whichever side won, the granary stands open or the square is empty.
// The ruler's officers mind with whom he stood (as at a tax refused), the town's own people of name mind it the other way round. No draw.
constexpr i32 kRiotSide = 60, kRiotBread = 80, kRiotWord = 40;
const char* riot_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_town", "bad_way", "bad_amount", "no_riot", "none_to_send"};
    return r < RX_COUNT ? n[r] : "unknown";
}
RiotState riot_state(const World& w, EntityId sid, i64 pledge_cp) {
    RiotState st;
    if (id_type(sid) != T_SETTLEMENT || id_serial(sid) == 0 || id_index(sid) >= w.settlements.size()) return st;
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick > w.tick - (kRiotLasts + 1) * TICKS_PER_DAY; --i) {
        const Event& e = w.events[i - 1];
        if (e.kind != EK_RIOT || e.place != sid) continue;
        if (e.subkind == RIOT_ROSE) { st.rose = e.id; st.since = e.tick; st.until = (e.tick / TICKS_PER_DAY + kRiotLasts) * TICKS_PER_DAY; }
        break;                                                         // the last word on it: an end, or the rising itself
    }
    const Settlement& s = w.settlement(sid);
    if (!st.rose || !s.owner || !(w.faction(s.owner).flags & FF_ALIVE)) return st;
    st.ruler = w.faction(s.owner).leader;
    if (!st.ruler || s.besieger) return st;
    const ReliefPlan r = relief_plan(w, s, w.tick, true, fxl_from_int(std::max<i64>(0, pledge_cp)) / w.P.tax_cp_per_coin);
    if (r.load) { st.from = r.from; st.load = fxl_floor(r.load); st.days = (relief_ticks(w.tick, r.far) + TICKS_PER_DAY - 1) / TICKS_PER_DAY; }
    return st;
}
RiotReject riot_check(const World& w, EntityId actor, EntityId sid, i64 way, i64 amount) {
    if (!w.is_player(actor) || !(w.person(actor).flags & PF_ALIVE)) return RX_NO_ACTOR;
    if (id_type(sid) != T_SETTLEMENT || id_serial(sid) == 0 || id_index(sid) >= w.settlements.size()) return RX_BAD_TOWN;
    if (way <= RWAY_NONE || way >= RWAY_COUNT) return RX_BAD_WAY;
    if (amount < (way == RWAY_BREAD ? 1 : 0) || amount > (way == RWAY_BREAD ? 100000 : way == RWAY_WORD ? 100000000 : 1)) return RX_BAD_AMOUNT;
    const RiotState st = riot_state(w, sid, way == RWAY_WORD ? amount : 0);
    if (!st.rose) return RX_NO_RIOT;
    if (way == RWAY_WORD && !st.load) return RX_NO_CART;
    return RX_OK;
}
void apply_player_riot(World& w, const Command& c) {
    const EntityId sid = c.target;
    const i64 way = c.a[0], amount = c.a[1];
    const RiotReject no = riot_check(w, c.issuer, sid, way, amount);
    if (no != RX_OK) {
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
        w.diagnostics.push_back(c.seq); w.diagnostics.push_back(700 + (i64)no);
        return;
    }
    Settlement& s = w.settlement(sid);
    const EventId rose = riot_state(w, sid, 0).rose;
    const EntityId fid = s.owner, ruler = fid && (w.faction(fid).flags & FF_ALIVE) ? w.faction(fid).leader : 0;
    u16 step = RIOT_GIVEN;
    i32 town = 0, crown = 0;
    if (way == RWAY_BREAD) { s.stock[GOOD_STAPLE] += fxl_from_int(amount); town = kRiotBread; }
    else if (way == RWAY_WORD) {
        w.faction(fid).treasury += fxl_from_int(amount) / w.P.tax_cp_per_coin;
        send_relief(w, s, w.tick, true);
        step = RIOT_HEARD; town = kRiotWord;
    } else {
        step = (way == RWAY_CROWD) == (amount == 1) ? RIOT_OPENED : RIOT_CLEARED;
        town = way == RWAY_CROWD ? kRiotSide : -kRiotSide; crown = -town;
    }
    s.unrest = fx_clamp(fx_add(s.unrest, step == RIOT_CLEARED ? F(10, 100) : step == RIOT_OPENED ? -F(5, 100) : -F(15, 100)), 0, FX_ONE);
    w.each_faction_living(fid, [&](Person& p) {
        if (p.id == c.issuer) return;
        const bool officer = p.id == ruler || p.office || p.role == ROLE_RULER || p.role == ROLE_HEIR;
        const i32 by = officer ? crown : p.residence == sid ? town : 0;
        if (by) w.set_opinion(p, c.issuer, (i16)std::clamp<i32>(w.opinion(p, c.issuer) + by, -1000, 1000));
    });
    const EventId ev = w.emit(EK_RIOT, sid, {{sid, AR_AGENT}, {ruler, AR_TARGET}, {fid, AR_TARGET}, {c.issuer, AR_AGENT}}, rose, 0, FX_ONE, F(30, 100), amount, way, EF_PLAYER, EO_PLAYER);
    w.events.back().subkind = step;
    w.witness(ev);
}

// ---------------------------------------------------------------- what a full chest pays for (§20.26; cloud PR, 2026-12-30, by the lead's word)
// A crown takes two in a hundred a month and spent it on hosts and on bread for the hungry, and on nothing else: in a quiet land it lay there
// and grew for ever (free_cities: 2.8 coin a head at the start, 21 after 200 years, 28 with bread bought abroad). Now what lies over
// the crown's reserve goes back out, a twelfth of it a month, as wages in its towns, half in the poorest (roads, wells, roofs), and helps there
// as a caravan's takings do, never by more than a hundredth. The reserve is twice what a crown begins with in a new world: with once that much
// a ruler could not pay for enough bread, and a burnt granary was made good on day 47 instead of 41 (relief_day).
// Loops back: a poorer realm pays nothing; the more there is, the faster it goes, so it stands still at the reserve and a year's taxes. A player who rules spends his own. No draw.
// While a player is in the world the work has a name, by what the town lacks: roofs where a fire's houses still stand open, the granary where there
// is bread for less than its fair thirty days, the well in a year of sickness, the road in a year in which a cart was lost on it; where nothing of this
// is so the bridge, the road and the well take turns. Read only: the history goes the same way without the word.
constexpr i64 kWorkDays = 8;
static u16 work_wanted(const World& w, const Settlement& s, Tick t) {
    if (s.ruined) return WK_ROOFS;
    if (s.stock[GOOD_STAPLE] < fxl_mul(fxl_from_int(s.population), kPerCap[GOOD_STAPLE]) * kHoldDaysLiving[GOOD_STAPLE]) return WK_GRANARY;
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick > t - TICKS_PER_YEAR; --i) {
        const Event& e = w.events[i - 1];
        if (e.kind == EK_PLAGUE && e.actors[0].id == s.province) return WK_WELL;
        if (e.kind == EK_CARAVAN_LOST && e.actors[0].id == s.id) return WK_ROAD;
    }
    static const u16 kTurn[] = {WK_BRIDGE, WK_ROAD, WK_WELL};
    return kTurn[(size_t)((t / TICKS_PER_DAY / 30 + (i64)id_index(s.id)) % 3)];
}
void works_month(World& w, Tick t) {
    if (t / TICKS_PER_DAY % 30 != 0) return;
    for (auto& f : w.factions) {
        if (!(f.flags & FF_ALIVE) || !f.leader || f.settlements.empty() || w.is_player(f.leader)) continue;    // a player spends his own
        const fxl reserve = fxl_mul(fxl_from_int((i64)w.realm_population(f.id) * kReserveHead), w.P.starting_wealth);
        if (f.treasury <= reserve) continue;
        // Half of it to the poorest of them, the other half to one in five of the rest, who take turns: else a few hungry towns had it all for ever.
        std::vector<EntityId> at; fx least = FX_MAX;
        const size_t n = f.settlements.size(), turn = (size_t)(t / TICKS_PER_DAY / 30);
        for (EntityId sid : f.settlements) {
            const Settlement& s = w.settlement(sid);
            if (s.population && !s.besieger && s.prosperity < least) { least = s.prosperity; at.assign(1, sid); }
        }
        if (at.empty()) continue;
        const size_t others = (n + 3) / 5;                             // none in a realm of one town, one in one of two to six
        for (size_t i = 0; i < others; ++i) {
            const Settlement& s = w.settlement(f.settlements[(turn * others + i) % n]);
            if (s.population && !s.besieger && s.id != at[0]) at.push_back(s.id);
        }
        const fxl wages = (f.treasury - reserve) / 12;
        f.treasury -= wages;
        ++w.faction_gen;
        const EntityId fid = f.id, ruler = f.leader;
        for (size_t i = 0; i < at.size(); ++i) {
            const fxl part = at.size() == 1 ? wages : i ? wages / 2 / (fxl)(at.size() - 1) : wages / 2;
            Settlement& s = w.settlement(at[i]);
            s.prosperity = fx_min(FX_ONE, fx_add(s.prosperity, fx_min(F(1, 100), fx_narrow(part / (fxl)(1 + s.population) / 64))));
            if (!w.live_player() || part < fxl_from_int(kWorkDays)) continue;
            w.emit(EK_TOWN_WORKS, at[i], {{at[i], AR_BENEFICIARY}, {ruler, AR_AGENT}, {fid, AR_TARGET}}, 0, 0, FX_ONE, F(4, 100), fxl_floor(part), kWorkDays);
            w.events.back().subkind = work_wanted(w, w.settlement(at[i]), t);
        }
    }
}

// ---------------------------------------------------------------- a ruler who sees to it himself (§20.29; cloud PR, 2026-12-31, by the lead's word)
// A player who rules is not spent for (works_month leaves his realm out). He says which town and which work: eight days, for so many coin a head, out
// of his own chest whatever lies in it. It helps the town as the other crowns' works do, its unrest eases, and its people of name know who paid. A
// town has one work at a time and one of his in two months, so coin does not buy a town's heart by the week. No draw. Loops back: the chest is empty.
constexpr i64 kOwnWorkLeast = 80, kOwnWorkMost = 1500, kOwnWorkHeads = 2, kOwnWorkAgain = 60;
constexpr i32 kOwnWorkWarms = 25;
u16 works_wanted(const World& w, EntityId sid) { return work_wanted(w, w.settlement(sid), w.tick); }
fxl works_cost(const World& w, EntityId sid) { return fxl_from_int(std::clamp<i64>((i64)w.settlement(sid).population / kOwnWorkHeads, kOwnWorkLeast, kOwnWorkMost)); }
DirectiveReject works_check(const World& w, EntityId sid, u16 work) {
    const Settlement& s = w.settlement(sid);
    if (!s.population || s.besieger) return DR_BAD_SETTLEMENT;
    if (work == WK_ROOFS && !s.ruined) return DR_NOTHING_TO_MEND;
    for (size_t i = w.events.size(); i > 0 && w.events[i - 1].tick > w.tick - kOwnWorkAgain * TICKS_PER_DAY; --i) if (w.events[i - 1].kind == EK_TOWN_WORKS && w.events[i - 1].place == sid) return DR_ACTIVE;
    return w.faction(s.owner).treasury < works_cost(w, sid) ? DR_TREASURY : DR_OK;
}
void apply_works(World& w, EntityId ruler, EntityId sid, u16 work) {
    Settlement& s = w.settlement(sid);
    const EntityId fid = s.owner;
    const fxl coin = works_cost(w, sid);
    w.faction(fid).treasury -= coin;
    ++w.faction_gen;
    s.prosperity = fx_min(FX_ONE, fx_add(s.prosperity, fx_min(F(1, 100), fx_narrow(coin / (fxl)(1 + s.population) / 64))));
    s.unrest = fx_clamp(fx_sub(s.unrest, F(4, 100)), 0, FX_ONE);
    w.each_faction_living(fid, [&](Person& p) {
        if (p.id != ruler && p.residence == sid) w.set_opinion(p, ruler, (i16)std::min<i32>(1000, w.opinion(p, ruler) + kOwnWorkWarms));
    });
    w.emit(EK_TOWN_WORKS, sid, {{sid, AR_BENEFICIARY}, {ruler, AR_AGENT}, {fid, AR_TARGET}}, 0, 0, FX_ONE, F(20, 100), fxl_floor(coin), kWorkDays, EF_PLAYER, EO_PLAYER);
    w.events.back().subkind = work;
}

// The wagons are there: the grain is in the store already; the town knows whom to thank.
void relief_came(World& w, Party& p, fxl load) {
    p.flags &= ~(u32)PTF_RELIEF;
    const EntityId owner = p.owner;
    const EventId ev = w.emit(EK_RELIEF, p.goal, {{p.goal, AR_BENEFICIARY}, {p.home, AR_AGENT}, {owner && (w.faction(owner).flags & FF_ALIVE) ? w.faction(owner).leader : 0, AR_AGENT}, {p.id, AR_INSTRUMENT}},
                              p.cause, 0, FX_ONE, F(25, 100), fxl_floor(load), (w.tick - p.depart + TICKS_PER_DAY - 1) / TICKS_PER_DAY);
    w.events.back().subkind = RELIEF_CAME;
    p.cause = 0;
    w.witness(ev);
}

// ---------------------------------------------------------------- live caravan hazards (§20.11)
// Without a player the Chronicle lands a caravan at the first daily pass after Party.arrive, so it is never really
// late. While a player slot is active (World::live_player; the caller checks), every caravan on the road takes,
// once a day before the caravan pass, three looks at its road at its interpolated position:
//   weather  TRV_Weather (key = tick): the season's chance (spring 3 %, summer 1.5 %, autumn 4 %, winter 8 %), x2 in
//            the uplands and mountains, x1.5 in wetland, x economy.caravan_weather_delay: held 1-2 days (winter 1-3);
//   war      TRV_Encounter (key = tick): a host at war with the caravan's realm within 8 km of it (or 3 km of its
//            goal): 40 % x economy.caravan_war_delay of a 1-3 day detour (the 2 km raid stays the daily pass's);
//   road     TRV_Encounter (key = tick ^ "ROAD"): danger = half the province danger + (0.5 - safety of the nearest town)+ +
//            the threat of the worst den of that town within 4 km, clamped to 1. A loaded caravan is plundered with
//            danger x 1 % x economy.caravan_raid_rate (EK_CARAVAN_LOST, subkind bandits | beasts, actor 1 = the town
//            it was lost near; a caravan_missing Situation as the army raid opens), else held 1-2 days with
//            danger x 15 % x the same knob.
// The days add up (at most 5 a day) and push the leg's depart and arrive alike (the leg, and so the return leg,
// keeps its length); the start point is moved so the caravan stays where it stands (EK_CARAVAN_DELAYED, subkind =
// the hazard that cost most days, place = the town nearest to it, payload {days, new arrival}). Each draw is one
// counter draw keyed on (caravan, tick); caravans are visited in ascending id. No player: never called.
const char* caravan_hazard_token(u8 h) {
    static const char* n[] = {"none", "weather", "war", "bandits", "beasts", "mud", "snow", "storm", "pass_shut"};
    return h < CH_COUNT ? n[h] : "unknown";
}
namespace {
void caravan_raided(World& w, Party& p, EntityId near, u8 why, EntityId agent) {
    const EntityId home = p.home, leader = p.leader, pid = p.id;
    fxl value = 0;
    u8 main_good = GOOD_STAPLE; fxl best_amt = 0;
    for (int g = 0; g < NUM_GOODS; ++g) {
        if (p.cargo[g] > best_amt) { best_amt = p.cargo[g]; main_good = (u8)g; }
        value += fxl_mul(p.cargo[g], kGoodBase[g]);
    }
    EventId ev = w.emit(EK_CARAVAN_LOST, home, {{home, AR_VICTIM}, {near, AR_TARGET}, {leader, AR_VICTIM}, {pid, AR_INSTRUMENT}},
                        0, 0, fx_narrow(value / 16), F(3, 10), fxl_floor(value), main_good, EF_GORE);
    w.events.back().subkind = why;
    Party& p0 = w.party(pid);
    for (int g = 0; g < NUM_GOODS; ++g) p0.cargo[g] = 0;
    p0.x = w.settlement(home).x; p0.z = w.settlement(home).z; p0.goal = 0; p0.order = PO_IDLE;
    p0.depart = w.tick; p0.arrive = w.tick + 30 * TICKS_PER_DAY;
    w.witness(ev);
    if (w.P.quests_density > 0 && !has_open_situation(w, home, SK_CARAVAN_MISSING)) {
        EntityId howner = w.settlement(home).owner;
        EntityId ruler = howner && (w.faction(howner).flags & FF_ALIVE) ? w.faction(howner).leader : 0;
        SituationPredicate pred{0, pid, PF_PARTY_ARRIVED, CMP_EQ, FX_ONE};
        open_m4_situation(w, SK_CARAVAN_MISSING, home, leader ? leader : ruler, ruler, 0,
                          pid, 0, agent, ev, 0, F(55, 100), main_good, pred);
    }
}
// How dangerous the country is at (x, z), 0..1, and whose danger it is: half the province's danger and what the nearest
// town's safety lacks of a half (robbers), or the strongest den of that town within 4 km (beasts). Only that town's own dens
// count: a world has a dozen within 4 km of any road, and when the strongest of all of them spoke, a town that had emptied its
// den lost as many carts as before (docs/cloud/w/CARTS_AND_DENS.md).
void road_danger(const World& w, const std::vector<u32>& lairs, size_t prov, i32 x, i32 z, EntityId near, fx& danger, u8& why, EntityId& who) {
    const Settlement& ns = w.settlement(near);
    const fx bandits = fx_add(fx_mul(prov < w.provinces.size() ? w.provinces[prov].danger : 0, F(1, 2)), fx_max(0, fx_sub(F(1, 2), ns.safety)));
    fx beasts = 0; EntityId lair = 0;
    const i64 lim = 64001ll * 64001ll;
    for (u32 li : lairs) {
        const Site& st = w.sites[li];
        const i64 dx = (i64)st.cell_x - x, dz = (i64)st.cell_z - z;
        if (dx * dx + dz * dz < lim && st.threat > beasts && lair_town(w, st) == near) { beasts = st.threat; lair = st.id; }
    }
    danger = fx_clamp(fx_add(bandits, beasts), 0, FX_ONE);
    why = beasts > bandits ? (u8)CH_BEASTS : (u8)CH_BANDITS;
    who = why == CH_BEASTS ? lair : 0;
}
} // namespace

EntityId hostile_host_near(const World& w, EntityId owner, i32 x, i32 z, i64 range) { return hostile_army_near(w, owner, x, z, range); }

constexpr u32 kPassWaitDays = 3;      // a caravan at a shut pass waits so long before it looks again
void caravan_hazards(World& w, Tick t) {
    const Params& P = w.P;
    // Outlaws once gone, a town's roads grow safe again: a twenty-fifth of what they lack of the ordinary (6/10) every ten days,
    // most of it back within the year. While a threat stands open there it does not heal; who clears it breaks the chain.
    // A player's place is left out: its safety has one owner, keep_watch (places.cpp).
    if (P.car_raid > 0 && (t / TICKS_PER_DAY) % 10 == 0)
        for (auto& s : w.settlements)
            if (s.safety < F(6, 10) && (w.places.empty() || !w.place_of(s.id)) && !has_open_situation(w, s.id, SK_THREAT)) s.safety = fx_add(s.safety, fx_max(1, fx_mul(fx_sub(F(6, 10), s.safety), F(4, 100))));
    if (w.live_caravans.empty() || (P.car_weather <= 0 && P.car_war <= 0 && P.car_raid <= 0)) return;
    std::vector<EntityId> ids;
    for (EntityId pid : w.live_caravans) {
        const Party& p = w.party(pid);
        if ((p.flags & PTF_ALIVE) && (p.order == PO_TRADE || p.order == PO_RETURN) && p.goal && p.arrive > p.depart) ids.push_back(pid);
    }
    if (ids.empty()) return;
    std::sort(ids.begin(), ids.end());
    std::vector<u32> lairs;
    if (P.car_raid > 0)
        for (u32 i = 0; i < (u32)w.sites.size(); ++i) if (w.sites[i].kind == SR_LAIR && w.sites[i].threat > 0) lairs.push_back(i);
    const i32 sm = std::max<i32>(1, P.days_per_season / 30);
    const i32 season = (i32)((month_of(t) / sm) % 4);             // 0 spring, 1 summer, 2 autumn, 3 winter
    static const fx kSeason[4] = {F(3, 100), F(15, 1000), F(4, 100), F(8, 100)};
    for (EntityId pid : ids) {
        Party& p = w.party(pid);
        i32 x, z; w.party_pos(p, t, x, z);
        EntityId near = p.goal;
        u8 biome = BC_MEADOW;
        size_t prov = id_index(w.settlement(p.goal).province);
        if (!w.map.empty()) {
            const size_t cell = (size_t)w.map.cell_of(x, z);
            const u16 ni = w.map.nearest[cell];
            if (ni < w.settlements.size()) near = w.settlements[ni].id;
            biome = w.map.biome[cell];
            if (w.map.province[cell] < w.provinces.size()) prov = w.map.province[cell];
        }
        u32 days[CH_COUNT] = {};
        EntityId agent[CH_COUNT] = {};
        // The players' own sky where the host has told it (§20.18), the season's dice everywhere else.
        i32 foot_x = x, foot_z = z;
        if (P.car_weather > 0 && w.road_weather_at(x, z)) {
            const RoadWeather& rw = w.road_weather;
            const Settlement& hs = w.settlement(p.home);
            const Settlement& gs = w.settlement(p.goal);
            const bool high = rw.pass != RP_OPEN && w.over_mountain(hs.x, hs.z, gs.x, gs.z);
            if (high && rw.pass == RP_SHUT) {
                if (t < p.depart) continue;                          // it stands at the foot of the pass already
                if (t < p.arrive) {
                    days[CH_PASS_SHUT] = kPassWaitDays;
                    // It stands on the near side: at the leg's start when it has got past the first height on paper.
                    if (!w.over_mountain(x, z, gs.x, gs.z)) { foot_x = p.x; foot_z = p.z; }
                }
            } else if (rw.haul_loss) {
                RngCursor r(w.R, pid, Stream::TRV_Weather, (u64)t);
                const fx pw = fx_mul(FXR((i64)rw.haul_loss * (high ? 2 : 1), 10000), P.car_weather);
                if (r.chance(pw)) days[rw.why] = 1 + (rw.why == CH_STORM ? r.below(2) : 0);
            }
        } else if (P.car_weather > 0) {
            fx pw = fx_mul(kSeason[season], P.car_weather);
            if (biome == BC_UPLAND || biome == BC_MOUNTAIN) pw = fx_mul(pw, fx_from_int(2));
            else if (biome == BC_WETLAND) pw = fx_mul(pw, F(3, 2));
            RngCursor r(w.R, pid, Stream::TRV_Weather, (u64)t);
            if (r.chance(pw)) days[CH_WEATHER] = 1 + r.below(season == 3 ? 3 : 2);
        }
        if (P.car_war > 0 && p.owner && (w.faction(p.owner).flags & FF_ALIVE) && !w.faction(p.owner).wars.empty()) {
            EntityId foe = hostile_army_near(w, p.owner, x, z, 128000);
            if (!foe) { const Settlement& g = w.settlement(p.goal); foe = hostile_army_near(w, p.owner, g.x, g.z, 48000); }
            if (foe) {
                RngCursor r(w.R, pid, Stream::TRV_Encounter, (u64)t);
                if (r.chance(fx_mul(F(4, 10), P.car_war))) { days[CH_WAR] = 1 + r.below(3); agent[CH_WAR] = w.party(foe).owner; }
            }
        }
        if (P.car_raid > 0) {
            fx danger = 0; u8 why = CH_BANDITS; EntityId who = 0;
            road_danger(w, lairs, prov, x, z, near, danger, why, who);
            if (danger > 0) {
                bool loaded = false;
                for (int g = 0; g < NUM_GOODS; ++g) if (p.cargo[g] > 0) loaded = true;
                RngCursor r(w.R, pid, Stream::TRV_Encounter, (u64)t ^ (0x524F4144ull << 32));   // "ROAD"
                const bool plundered = r.chance(fx_mul(fx_mul(danger, F(1, 100)), P.car_raid));
                if (plundered && loaded) { caravan_raided(w, p, near, why, who); continue; }
                if (r.chance(fx_mul(fx_mul(danger, F(15, 100)), P.car_raid))) { days[why] = 1 + r.below(2); agent[why] = who; }
            }
        }
        u32 total = 0; u8 main = CH_NONE;
        for (u8 k = 1; k < CH_COUNT; ++k) { total += days[k]; if (days[k] > days[main]) main = k; }
        if (!total) continue;
        if (total > 5) total = 5;
        if (days[CH_PASS_SHUT]) { x = foot_x; z = foot_z; }
        const Tick d = (Tick)total * TICKS_PER_DAY, leg = p.arrive - p.depart;
        p.depart += d; p.arrive += d;
        const Tick el = t - p.depart;                                 // the caravan stays where it stands
        const Settlement& g = w.settlement(p.goal);
        if (el <= 0 || el >= leg) { p.x = x; p.z = z; }
        else {
            p.x = (i32)(((i64)x * leg - (i64)g.x * el) / (leg - el));
            p.z = (i32)(((i64)z * leg - (i64)g.z * el) / (leg - el));
        }
        EventId ev = w.emit(EK_CARAVAN_DELAYED, near, {{p.home, AR_VICTIM}, {agent[main], AR_AGENT}, {p.goal, AR_TARGET}, {pid, AR_INSTRUMENT}},
                            0, 0, fx_from_int((i32)total), F(15, 100), (i64)total, (i64)p.arrive);
        w.events.back().subkind = main;
        (void)ev;
    }
}

// ---------------------------------------------------------------- fire (§12, abstract)
namespace {
struct Brigade { i32 n = 0, bold = 0, loyal = 0; };
Brigade brigade_of(const World& w, EntityId sid) {
    Brigade b;
    w.each_settlement_living(sid, [&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.residence != sid || p.role == ROLE_CHILD) return;
        ++b.n; b.bold += p.traits[T_BOLD]; b.loyal += p.traits[T_LOYAL];
    });
    if (b.n) { b.bold /= b.n; b.loyal /= b.n; }
    return b;
}
} // namespace

void intent_fire_day(Ctx& c) {
    const World& w = c.w;
    const size_t si = id_index(c.issuer);
    const Settlement& s = w.settlements[si];
    if (s.fire_active || s.population == 0) return;
    const Province& pv = w.province(s.province);
    const bool drought = pv.drought_until > c.tick, siege = besieged(w, s);
    fx p = fx_mul(F(3, 100000), fx_from_int(1 + s.tier));
    if (drought) p = fx_mul(p, F(5, 2));
    if (siege) p = fx_mul(p, fx_from_int(4));
    const fx qi = fx_clamp(fx_mul(p, w.R.chance_scale[stream_slot(Stream::FIRE_Ignite)]), 0, FX_ONE);
    const u64 pre_ign = mix64(w.sett_rng[si].h_fire_ign ^ (u64)c.tick);
    if ((fx)(mix64(pre_ign) >> 48) < qi) {
        c.issuer_h = w.sett_rng[si].eh;
        RngCursor ri = c.rng(Stream::FIRE_Ignite);
        ri.unit();   // draw 0 (already checked above)
        EventId cause = siege ? war_cause(w, s.owner, w.party(s.besieger).owner) : (drought ? pv.drought_event : 0);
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
        u32 k = std::min<u32>(s.ruined, 1 + (u32)s.households.size() / 30);
        bool can = s.stock[GOOD_BUILD] >= fxl_from_int(3 * k) && s.stock[GOOD_FUEL] >= fxl_from_int(2 * k);
        if (can) {
            const fx qr = fx_clamp(fx_mul(fx_mul(F(3, 10), fx_add(F(4, 10), s.prosperity)), w.R.chance_scale[stream_slot(Stream::FIRE_Rebuild)]), 0, FX_ONE);
            const u64 pre_reb = mix64(w.sett_rng[si].h_fire_reb ^ (u64)c.tick);
            if ((fx)(mix64(pre_reb) >> 48) < qr) {
                c.issuer_h = w.sett_rng[si].eh;
                c.emit(OP_FIRE_REBUILD, s.id, k, 0, 0, 0, s.fire_event);
            }
        } else if (w.P.economy_living) {                              // living: short of timber, they build by hand
            const fx qh = fx_clamp(fx_mul(fx_mul(F(1, 10), fx_add(F(4, 10), s.prosperity)), w.R.chance_scale[stream_slot(Stream::FIRE_Rebuild)]), 0, FX_ONE);
            const u64 pre_reb = mix64(w.sett_rng[si].h_fire_reb ^ (u64)c.tick);
            if ((fx)(mix64(pre_reb) >> 48) < qh) {
                c.issuer_h = w.sett_rng[si].eh;
                c.emit(OP_FIRE_REBUILD, s.id, 1, 1, 0, 0, s.fire_event);
            }
        }
    }
}

void fire_day_serial_pass(const World& w, Tick tick, u32 pass, Sink& out) {
    const fx ign_scale = w.R.chance_scale[stream_slot(Stream::FIRE_Ignite)];
    const fx reb_scale = w.R.chance_scale[stream_slot(Stream::FIRE_Rebuild)];
    fx qi_base[6];
    for (int t = 0; t < 6; ++t) qi_base[t] = fx_clamp(fx_mul(fx_mul(F(3, 100000), fx_from_int(1 + t)), ign_scale), 0, FX_ONE);
    bool any_drought = false;
    for (const auto& pv : w.provinces) if (pv.drought_until > tick) { any_drought = true; break; }
    const size_t n = w.settlements.size();
    for (size_t si = 0; si < n; ++si) {
        if (si + 4 < n) __builtin_prefetch(&w.settlements[si + 4]);
        const Settlement& s = w.settlements[si];
        if (s.fire_active || s.population == 0) continue;
        const bool drought = any_drought && w.province(s.province).drought_until > tick;
        const bool siege = s.besieger && (w.party(s.besieger).flags & PTF_ALIVE) && w.party(s.besieger).goal == s.id;
        fx qi;
        if (!drought && !siege && s.tier < 6) {
            qi = qi_base[s.tier];
        } else {
            fx p = fx_mul(F(3, 100000), fx_from_int(1 + s.tier));
            if (drought) p = fx_mul(p, F(5, 2));
            if (siege) p = fx_mul(p, fx_from_int(4));
            qi = fx_clamp(fx_mul(p, ign_scale), 0, FX_ONE);
        }
        const World::SettRng& sr = w.sett_rng[si];
        const u64 pre_ign = mix64(sr.h_fire_ign ^ (u64)tick);
        if ((fx)(mix64(pre_ign) >> 48) < qi) {
            Ctx c{w, tick, s.id, out, 0};
            c.issuer_h = sr.eh; c.key_pass = pass; c.key_lazy = true;
            RngCursor ri = c.rng(Stream::FIRE_Ignite);
            ri.unit();
            EventId cause = siege ? war_cause(w, s.owner, w.party(s.besieger).owner) : (drought ? w.province(s.province).drought_event : 0);
            i64 delay = 1;
            fx u = ri.unit();
            if (u < F(4, 100)) delay += ri.range(4, 9);
            else if (u < F(25, 100)) delay += ri.range(1, 3);
            if (drought) delay += 1;
            if (siege) delay += 2;
            c.emit(OP_FIRE_IGNITE, s.id, ri.range(50, 110), delay, 0, 0, cause);
            continue;
        }
        if (s.ruined) {
            const u32 k = std::min<u32>(s.ruined, 1 + (u32)s.households.size() / 30);
            if (s.stock[GOOD_BUILD] >= fxl_from_int(3 * k) && s.stock[GOOD_FUEL] >= fxl_from_int(2 * k)) {
                const fx qr = fx_clamp(fx_mul(fx_mul(F(3, 10), fx_add(F(4, 10), s.prosperity)), reb_scale), 0, FX_ONE);
                const u64 pre_reb = mix64(sr.h_fire_reb ^ (u64)tick);
                if ((fx)(mix64(pre_reb) >> 48) < qr) {
                    Ctx c{w, tick, s.id, out, 0};
                    c.issuer_h = sr.eh; c.key_pass = pass; c.key_lazy = true;
                    c.emit(OP_FIRE_REBUILD, s.id, k, 0, 0, 0, s.fire_event);
                }
            } else if (w.P.economy_living) {                          // living: short of timber, they build by hand
                const fx qh = fx_clamp(fx_mul(fx_mul(F(1, 10), fx_add(F(4, 10), s.prosperity)), reb_scale), 0, FX_ONE);
                const u64 pre_reb = mix64(sr.h_fire_reb ^ (u64)tick);
                if ((fx)(mix64(pre_reb) >> 48) < qh) {
                    Ctx c{w, tick, s.id, out, 0};
                    c.issuer_h = sr.eh; c.key_pass = pass; c.key_lazy = true;
                    c.emit(OP_FIRE_REBUILD, s.id, 1, 1, 0, 0, s.fire_event);
                }
            }
        }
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
    w.each_settlement_living(s.id, [&](const Person& p) {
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
                open_m4_situation(w, SK_SHORTAGE, s.id, ruler, 0, 0, s.id, 0, 0, ev, cause, stakes, GOOD_STAPLE, pred);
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
        const i64 d_vox = c.a[0] > 0 ? c.a[0] : route_distance(w, h.id, d.id);
        p.arrive = w.tick + TICKS_PER_DAY + d_vox / CARAVAN_SPEED;
        return true;
    }
    case OP_CARAVAN_ARRIVE: {
        Party& p = w.party(c.issuer);
        if (!(p.flags & PTF_ALIVE) || p.order == PO_IDLE || p.goal != c.target) return true;
        Settlement& d = w.settlement(p.goal);
        fxl revenue = 0;
        const fxl relief = p.cargo[GOOD_STAPLE];
        for (int g = 0; g < NUM_GOODS; ++g) { d.stock[g] += p.cargo[g]; revenue += fxl_mul(p.cargo[g], d.price_smoothed[g]); p.cargo[g] = 0; }
        if (p.flags & PTF_RELIEF) { relief_came(w, p, relief); revenue = 0; }
        if (Person* lp = p.leader ? w.find_person(p.leader) : nullptr; lp && (lp->flags & PF_ALIVE))
            lp->wealth += revenue / 10;
        Settlement& h = w.settlement(p.home);
        if (p.order == PO_TRADE) {
            // Return cargo: what is cheap here and dear at home.
            const fx cap = fx_from_int(40 + 30 * h.tier);
            const fxl capv = fxl_mul(cap, FX_ONE);
            for (int g = 0; g < NUM_GOODS; ++g) {
                fxl surplus = d.stock[g] - d.demand[g] * 3 / 2;
                if (surplus <= 0 || h.price_smoothed[g] <= fx_mul(d.price_smoothed[g], F(115, 100))) continue;
                fxl amt = fxl_max(0, fxl_min(fxl_min(surplus / 4, h.demand[g] / 3 + FX_ONE), capv));
                d.stock[g] -= amt; p.cargo[g] = amt;
            }
            const Tick leg = (p.arrive > p.depart) ? (p.arrive - p.depart) : (TICKS_PER_DAY + route_distance(w, d.id, h.id) / CARAVAN_SPEED);
            p.x = d.x; p.z = d.z; p.goal = h.id; p.order = PO_RETURN; p.depart = w.tick;
            p.arrive = w.tick + leg;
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
                              c.issuer, 0, foe_owner, ev, c.cause, F(55, 100), main_good, pred);
        }
        if (leader && w.person_exists(leader) && (w.person(leader).flags & PF_ALIVE) && (fx)c.a[0] < F(3, 10)) {
            const Person& l = w.person(leader);
            EventId d = w.emit(EK_DEATH, home, {{leader, AR_VICTIM}, {l.liege, AR_WITNESS}}, ev, 0, FX_ONE, F(15, 100), w.age_years(l.birth_tick), l.role);
            w.kill_person(leader, d);
            EntityId nl = w.promote_from(home, ROLE_MERCHANT, w.settlement(home).owner, ev);   // a new master rises
            w.party(c.issuer).leader = nl;
            w.party(c.issuer).leader_row = 0xFFFFFFFFu;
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
        w.settlement(sid).eldest_ok = false;
        w.settlement(sid).next_worker_tick = 0;
        w.settlement(sid).buildings_dirty = true;
        w.touched.push_back(sid);
        w.witness(ev);
        for (u32 k = 1; k < c.n_ext; ++k) {
            EntityId pid = (EntityId)ext[k];
            if (!w.person_exists(pid) || !(w.person(pid).flags & PF_ALIVE) || w.person(pid).residence != sid) continue;
            if (w.person(pid).flags & PF_PLAYER) continue;            // a player's life is his own body's (cloud U)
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
        if (!k || s.fire_active) return true;
        if (c.a[1] == 1) {
            // Living economy, owner decision 2026-12-21 (towns recover from hard times): with no timber or fuel to buy,
            // neighbours raise one house by hand from what the land gives, using whatever stock is left.
            k = 1;
            s.stock[GOOD_BUILD] = std::max<fxl>(0, s.stock[GOOD_BUILD] - fxl_from_int(3));
            s.stock[GOOD_FUEL] = std::max<fxl>(0, s.stock[GOOD_FUEL] - fxl_from_int(2));
        } else {
            if (s.stock[GOOD_BUILD] < fxl_from_int(3 * k) || s.stock[GOOD_FUEL] < fxl_from_int(2 * k)) return true;
            s.stock[GOOD_BUILD] -= fxl_from_int(3 * k); s.stock[GOOD_FUEL] -= fxl_from_int(2 * k);
        }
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
