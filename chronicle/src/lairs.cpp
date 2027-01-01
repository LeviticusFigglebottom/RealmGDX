// Dens that grow, breed out, raid and are hunted. All state is in the SITE row: population (beasts), threat (what the
// caravans of sys_economy.cpp fear), history (its raids). Draws: MON_LairGrowth and MON_Spawn (scaled by monsters.pressure),
// MON_Raid (monsters.raid_rate), MON_Migrate (monsters.migration_rate), MON_Response; one counter draw per (den, tick).
// Serial, in ascending id; a world without a den draws nothing.
#include "lairs.h"
#include <algorithm>
#include "animals.h"
#include "pipeline.h"
#include "situations.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
constexpr u16 kFull = 24;                  // a den this strong is as dreadful as dens get (threat 1)
constexpr size_t kRaidsKept = 16;          // raids a den's row remembers

fx threat_of(u16 beasts) { return beasts ? fx_min(FX_ONE, fx_add(F(1, 10), FXR(beasts, kFull))) : 0; }
void set_beasts(Site& s, i32 n) { s.population = (u16)std::clamp(n, 0, 60); s.threat = threat_of(s.population); }

// The most beasts the land keeps in one den.
i32 keep_of(const World& w) { return 8 + fx_floor(fx_mul(w.P.lair_pressure, fx_from_int(8))); }
// The most living dens a world has.
size_t dens_wanted(const World& w, i64 num, i64 den) {
    return (size_t)std::max(0, fx_round(fx_mul(FXR((i64)w.settlements.size() * num, den), w.P.lair_pressure)));
}

bool raided_within(const World& w, const Site& l, Tick t, Tick span) {
    return !l.history.empty() && t - w.event(l.history.back()).tick <= span;
}

void remember_raid(Site& l, EventId ev) {
    if (l.history.size() >= kRaidsKept) l.history.erase(l.history.begin());
    l.history.push_back(ev);
}

EntityId town_of(const World& w, const Site& l) {
    if (w.map.empty()) return 0;
    const size_t cell = (size_t)w.map.cell_of(l.cell_x, l.cell_z);
    if (cell >= w.map.nearest.size()) return 0;
    const u16 ni = w.map.nearest[cell];
    return ni < w.settlements.size() ? w.settlements[ni].id : 0;
}

// A dry spot 300 to 900 m out of `s`, nearer to it than to any other town, and not beside another den.
bool find_ground(const World& w, const Settlement& s, RngCursor& r, i32& x, i32& z) {
    if (w.map.empty()) return false;
    for (int k = 0; k < 24; ++k) {
        const i32 dx = r.range(-900, 900), dz = r.range(-900, 900);
        const i64 d2 = (i64)dx * dx + (i64)dz * dz;
        if (d2 < 300 * 300 || d2 > 900 * 900) continue;
        x = s.x + dx * 16; z = s.z + dz * 16;
        const i32 edge = w.map.w * w.map.cell_vox;
        if (x < 1024 || z < 1024 || x > edge - 1024 || z > edge - 1024) continue;
        const size_t cell = (size_t)w.map.cell_of(x, z);
        if (w.map.biome[cell] == BC_WATER || w.map.nearest[cell] != id_index(s.id)) continue;
        bool near = false;
        for (const Site& o : w.sites)
            if (o.kind == SR_LAIR && (i64)(o.cell_x - x) * (o.cell_x - x) + (i64)(o.cell_z - z) * (o.cell_z - z) < 3200ll * 3200ll) near = true;
        if (!near) return true;
    }
    return false;
}

bool dig_den(World& w, const Settlement& s, RngCursor& r, i32 beasts) {
    i32 x = 0, z = 0;
    if (!find_ground(w, s, r, x, z)) return false;
    Site st;
    st.id = make_id(T_SITE, w.sites.size() + 1);
    st.created = w.tick; st.kind = SR_LAIR;
    st.biome = w.map.biome[(size_t)w.map.cell_of(x, z)];
    st.cell_x = x; st.cell_z = z;
    st.plan_seed = (u32)(rng(w.R, st.id, Stream::CNT_SettlementPlan, 0, 0) >> 32);
    set_beasts(st, beasts);
    w.sites.push_back(st);
    return true;
}
} // namespace

bool lair_alive(const World& w, EntityId id) {
    return id && id_type(id) == T_SITE && id_serial(id) > 0 && id_index(id) < w.sites.size() &&
           w.sites[id_index(id)].kind == SR_LAIR && w.sites[id_index(id)].population > 0;
}

EntityId lair_town(const World& w, const Site& l) { return town_of(w, l); }

EntityId lair_of_town(const World& w, EntityId sid) {
    EntityId best = 0; u16 most = 0;
    for (const Site& l : w.sites)
        if (l.kind == SR_LAIR && l.population > most && town_of(w, l) == sid) { best = l.id; most = l.population; }
    return best;
}

void lairs_make(World& w) {
    if (!w.P.economy_living || w.P.lair_pressure <= 0 || w.map.empty()) return;
    const size_t want = dens_wanted(w, 3, 10);
    RngCursor r(w.R, make_id(T_LAIR, 1), Stream::WG_Lairs, 0);
    // One den a town at most, the towns drawn without putting any back.
    std::vector<u32> towns(w.settlements.size());
    for (u32 i = 0; i < (u32)towns.size(); ++i) towns[i] = i;
    for (size_t made = 0, k = 0; made < want && k < towns.size(); ++k) {
        std::swap(towns[k], towns[k + r.below((u32)(towns.size() - k))]);
        if (dig_den(w, w.settlements[towns[k]], r, r.range(3, 3 + keep_of(w) / 2))) ++made;
    }
}

u32 lair_hunt_bag(i32 men) { return 1 + (u32)std::max(0, men) / 16; }

void lair_cull(World& w, EntityId id, u32 killed) {
    if (!lair_alive(w, id)) return;
    Site& l = w.site(id);
    set_beasts(l, (i32)l.population - (i32)killed);
    if (!l.population) l.last_entered_tick = w.tick;      // empty since
}

EventId lair_raid(World& w, EntityId id, EventId cause) {
    if (!lair_alive(w, id)) return 0;
    const EntityId sid = town_of(w, w.site(id));
    if (!sid || !w.settlement(sid).population) return 0;
    const fx th = w.site(id).threat;
    Settlement& s = w.settlement(sid);
    // What they carry off and spoil: at most a twentieth of the food in store, and one head of a herd left out.
    const fxl lost = fxl_mul(s.stock[GOOD_STAPLE], fx_mul(th, F(1, 20)));
    s.stock[GOOD_STAPLE] -= lost;
    s.safety = fx_max(F(15, 100), fx_sub(s.safety, fx_mul(th, F(5, 100))));
    bool head = false;
    if (id_index(sid) < w.settlement_animals.size())
        for (EntityId aid : w.settlement_animals[id_index(sid)]) {
            const Animal& a = w.animal(aid);
            if ((a.flags & AF_HERD) && !(a.flags & AF_PENNED) && a.count > 2) { animal_reduce_count(w, aid, 1); head = true; break; }
        }
    const EventId ev = w.emit(EK_MONSTER_RAID, sid, {{sid, AR_VICTIM}, {id, AR_AGENT}}, cause, 0, th, F(28, 100), fxl_floor(lost), head ? 1 : 0, EF_GORE);
    remember_raid(w.site(id), ev);
    w.witness(ev);
    return ev;
}

void lairs_day(World& w, Tick t) {
    if (!w.P.economy_living || w.P.lair_pressure <= 0) return;
    const size_t ns = w.sites.size();
    size_t living = 0; bool any = false;
    for (const Site& l : w.sites) if (l.kind == SR_LAIR) { any = true; living += l.population > 0; }
    if (!any) return;
    const i64 dom = day_of_month(t);
    const bool winter = (month_of(t) / std::max<i64>(1, w.P.days_per_season / 30)) % 4 == 3;
    const i32 keep = keep_of(w);
    for (size_t i = 0; i < ns; ++i) {
        if (w.sites[i].kind != SR_LAIR || (i64)(mix64(w.sites[i].id) % 30) != dom) continue;
        const EntityId id = w.sites[i].id;
        const EntityId sid = town_of(w, w.sites[i]);
        if (!sid) continue;
        if (!w.sites[i].population) {
            // Found again, after monsters.recolonize_years at the soonest.
            RngCursor rs(w.R, id, Stream::MON_Spawn, (u64)t);
            if (t - w.sites[i].last_entered_tick >= w.P.lair_empty_ticks && living < dens_wanted(w, 3, 10) && rs.chance(F(1, 60))) {
                set_beasts(w.sites[i], 2 + (i32)rs.below(2)); ++living;
            }
            continue;
        }
        // It grows towards what the land keeps, slower as it fills.
        const i32 n = w.sites[i].population;
        RngCursor rg(w.R, id, Stream::MON_LairGrowth, (u64)t);
        if (n < keep && rg.chance(fx_mul(fx_mul(F(9, 100), w.P.lair_growth), FXR(keep - n, keep)))) set_beasts(w.sites[i], n + 1 + n / 8);
        // A full den breeds out: a third of it takes an empty den, or digs a new one round the next town.
        if (w.sites[i].population * 5 >= keep * 4 && living < dens_wanted(w, 5, 10)) {
            RngCursor rm(w.R, id, Stream::MON_Migrate, (u64)t);
            if (rm.chance(F(3, 100))) {
                const i32 out = w.sites[i].population / 3;
                size_t old = ns;
                for (size_t k = 0; k < ns && old == ns; ++k)
                    if (w.sites[k].kind == SR_LAIR && !w.sites[k].population && t - w.sites[k].last_entered_tick >= w.P.lair_empty_ticks) old = k;
                std::vector<u32> roads = w.routes[id_index(sid)];     // a player's place has no ground of its own for a den
                if (!w.places.empty()) roads.erase(std::remove_if(roads.begin(), roads.end(), [&](u32 j) { return w.place_of(w.settlements[j].id) != nullptr; }), roads.end());
                bool went = false;
                if (old < ns) { set_beasts(w.sites[old], out); went = true; }
                else went = dig_den(w, roads.empty() ? w.settlement(sid) : w.settlements[roads[rm.below((u32)roads.size())]], rm, out);
                if (went) { set_beasts(w.sites[i], (i32)w.sites[i].population - out); ++living; }
            }
        }
        // It raids: the fuller the den the oftener, twice as often in winter.
        RngCursor rr(w.R, id, Stream::MON_Raid, (u64)t);
        const fx hungry = fx_mul(F(7, 100), w.sites[i].threat);
        if (rr.chance(winter ? fx_mul(hungry, fx_from_int(2)) : hungry)) {
            // One raid, one victim: a player's place on this ground takes its share of them (places.cpp).
            const EventId at_place = w.places.empty() ? 0 : place_takes_raid(w, id, sid, t);
            if (at_place) remember_raid(w.sites[i], at_place);
            const EventId ev = at_place ? 0 : lair_raid(w, id, 0);
            // What nobody has asked help with yet goes on the board: the town wants the den dealt with.
            if (ev && w.P.quests_density > 0) open_lair_threat(w, sid, id, ev);
        }
        // The town's men go after a den that has raided within the year: the bigger the watch, the surer. A quiet one is
        // let be (hunted unasked, no den ever lived beside a large town, where the player's journey begins), and one hunt
        // thins a strong den; it does not empty it.
        const Settlement& s = w.settlement(sid);
        const i32 men = s.garrison;
        RngCursor rh(w.R, id, Stream::MON_Response, (u64)t);
        if (men >= 3 && raided_within(w, w.sites[i], t, TICKS_PER_YEAR) && rh.chance(fx_min(F(12, 100), FXR(men, 250)))) {
            const u32 kill = lair_hunt_bag(men) + rh.below(3);
            lair_cull(w, id, kill);
            if (!lair_alive(w, id)) {
                --living;
                Settlement& st = w.settlement(sid);
                st.safety = fx_min(FX_ONE, fx_add(st.safety, F(5, 100)));
                const EventId ce = w.emit(EK_SITE_CLEARED, sid, {{sid, AR_AGENT}, {id, AR_TARGET}}, 0, 0, FX_ONE, F(25, 100));
                w.witness(ce);
            }
        }
    }
}

// The strongest den outside the province leaves its ground for the emptiest town here (its old den stands empty); where the
// world has no other den a pack comes in from beyond the map. They are hungry: they fall on the town as they come.
bool beasts_migrate(World& w, EntityId pid) {
    std::vector<EntityId> towns = w.province(pid).settlements;
    if (!w.places.empty()) towns.erase(std::remove_if(towns.begin(), towns.end(), [&](EntityId s) { return w.place_of(s) != nullptr; }), towns.end());
    if (towns.empty() || w.map.empty()) return false;
    RngCursor r(w.R, pid, Stream::INJ_MonsterMigration, (u64)w.tick);
    const EntityId sid = towns[r.below((u32)towns.size())];
    if (!w.settlement(sid).population || lair_of_town(w, sid)) return false;
    size_t from = w.sites.size();
    for (size_t i = 0; i < w.sites.size(); ++i) {
        const Site& l = w.sites[i];
        if (l.kind != SR_LAIR || !l.population) continue;
        const EntityId t = town_of(w, l);
        if (!t || w.settlement(t).province == pid) continue;
        if (from == w.sites.size() || l.population > w.sites[from].population) from = i;
    }
    const EntityId old = from < w.sites.size() ? w.sites[from].id : 0;
    const i32 n = std::max<i32>(old ? w.sites[from].population : 0, 5 + (i32)r.below(4));
    // An empty den by this town is taken before a new one is dug, so the rows do not grow with the years.
    size_t den = w.sites.size();
    for (size_t i = 0; i < w.sites.size() && den == w.sites.size(); ++i)
        if (w.sites[i].kind == SR_LAIR && !w.sites[i].population && town_of(w, w.sites[i]) == sid) den = i;
    if (den < w.sites.size()) set_beasts(w.sites[den], n);
    else if (!dig_den(w, w.settlement(sid), r, n)) return false;
    if (old) lair_cull(w, old, 99);
    const EntityId now = w.sites[den].id;
    const EventId ev = w.emit(EK_INJECTOR_STARTED, sid, {{sid, AR_VICTIM}, {now, AR_AGENT}, {old, AR_INSTRUMENT}}, 0, 0, w.sites[den].threat, F(4, 10), n, 0, 0, EO_INJECTOR);
    w.events.back().subkind = INK_MONSTER_MIGRATION;
    w.witness(ev);
    const EventId raid = lair_raid(w, now, ev);
    if (raid && w.P.quests_density > 0) open_lair_threat(w, sid, now, raid);
    return true;
}

// The most pious grown notable of the province who holds no crown preaches, and many follow: he is known far off, his
// town grows restless and its lord's right is doubted. A place without such a man has no prophet.
bool prophet_arises(World& w, EntityId pid) {
    const Province& pv = w.province(pid);
    EntityId who = 0, town = 0; i32 most = 24;
    for (EntityId sid : pv.settlements)
        w.each_settlement_living(sid, [&](const Person& p) {
            if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || (p.flags & (PF_PLAYER | PF_OUTLAW | PF_CAPTIVE)) || p.role == ROLE_CHILD ||
                p.role == ROLE_RULER || p.traits[T_PIOUS] <= most) return;
            who = p.id; town = sid; most = p.traits[T_PIOUS];
        });
    if (!who) return false;
    Person& p = w.person(who);
    p.fame = fx_min(FX_ONE, fx_add(p.fame, F(35, 100)));
    Settlement& s = w.settlement(town);
    s.unrest = fx_min(FX_ONE, fx_add(s.unrest, F(15, 100)));
    if (s.owner && (w.faction(s.owner).flags & FF_ALIVE)) {
        Faction& f = w.faction(s.owner);
        f.legitimacy = fx_max(F(5, 100), fx_sub(f.legitimacy, F(4, 100)));
    }
    const EventId ev = w.emit(EK_INJECTOR_STARTED, town, {{who, AR_AGENT}, {town, AR_TARGET}}, 0, 0, FX_ONE, F(45, 100), 0, 0, 0, EO_INJECTOR);
    w.events.back().subkind = INK_PROPHET;
    w.witness(ev);
    return true;
}

bool moves_a_border(u16 k) {
    switch (k) {
    case EK_SETTLEMENT_CAPTURED: case EK_ANNEXED: case EK_REVOLT: case EK_REALM_FELL: case EK_COLONY_FOUNDED: case EK_COLONY_JOINED:
        return true;
    default: return false;
    }
}

fx standstill_scale(const World& w, Tick t) {
    if (!w.P.politics_living || !w.P.stagnation_guard) return FX_ONE;
    const i64 still = (t - w.border_moved) / TICKS_PER_YEAR;
    if (still < kStandstillYears) return FX_ONE;
    return fx_min(fx_from_int(4), fx_from_int((i32)(2 + (still - kStandstillYears) / 10)));
}
} // namespace chr
