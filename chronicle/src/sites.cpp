// M3 Sites and Buildings (SIM_CONTRACT §6.5, §6.9, §12; GAME_PLAN §4.4 "building history", §4.11, M3).
//
// Buildings are sim state (BLDG chunk) driven only by outcomes the sim already decides:
//   founding (worldgen: the green's well and wayside shrine plus the first households' houses),
//   growth (a new household moves into a vacant house, or builds one on the next plot: the boom),
//   expansion (a house whose household reaches 6 members gains a storey),
//   fire (the abstract fire's `ruined` dwellings, FirebreakCut and FireContained/BuildingBurned),
//   rebuilding (OP_FIRE_REBUILD, which already decides how many dwellings are rebuilt and when),
//   abandonment (a household dies out or migrates) and conversion (a vacant house reoccupied by a
//   household of the other kind changes type: cottage <-> farmstead).
// None of this draws on a stream any other system uses, emits an Event or changes a field other systems
// read, so every pre-M3 chunk (persons, events, ...) is bit-identical with and without it. The one draw is
// the fire's origin plot: FIRE_Spread keyed by the Site (entity) and the fire's event (key), the M3 use
// of that stream that §12 reserves for per-building spread.
#include "sites.h"
#include <algorithm>
#include <cstdio>

namespace chr {
namespace {
constexpr i32 LOT_HALF = 112;            // a plot's lot: 14 m square inside the 16 m plot (1 m margins)
constexpr i32 GREEN_HALF = 24;           // the well's lot on the green

bool is_dwelling(TagId t) { return t == BT_COTTAGE || t == BT_FARMSTEAD; }
TagId dwelling_type_of(const Household& h) { return h.good == GOOD_STAPLE ? BT_FARMSTEAD : BT_COTTAGE; }

// Square spiral over plot cells (i, j) around the green, skipping cells a road passes through. The roads
// run from the green toward each route neighbour (the Map routes are immutable).
struct PlotGeo {
    struct Dir { i64 dx, dz; i128 lim2_d2; };
    i32 sx, sz;
    Dir dirs_buf[16];
    u32 ndirs = 0;
    std::vector<Dir> dirs_extra;
    PlotGeo(const World& w, const Settlement& s) : sx(s.x), sz(s.z) {
        constexpr i128 lim = (i128)(PLOT_VOX * 55 / 100);
        constexpr i128 lim2 = lim * lim;
        const size_t si = id_index(s.id);
        if (si < w.routes.size()) {
            for (u32 n : w.routes[si]) {
                const Settlement& o = w.settlements[n];
                if (!w.places.empty() && n > si && w.place_of(o.id)) continue;   // an old town's streets do not turn to a new place
                const i64 dx = (i64)o.x - s.x, dz = (i64)o.z - s.z;
                if (dx || dz) {
                    const Dir d{dx, dz, lim2 * ((i128)dx * dx + (i128)dz * dz)};
                    if (ndirs < 16) dirs_buf[ndirs++] = d;
                    else dirs_extra.push_back(d);
                }
            }
        }
    }
    bool road(i32 i, i32 j) const {
        const i64 cx = (i64)i * PLOT_VOX, cz = (i64)j * PLOT_VOX;
        for (u32 k = 0; k < ndirs; ++k) {
            const Dir& d = dirs_buf[k];
            const i128 dot = (i128)cx * d.dx + (i128)cz * d.dz;
            if (dot <= 0) continue;
            const i128 cr = (i128)cx * d.dz - (i128)cz * d.dx;
            if (cr * cr < d.lim2_d2) return true;
        }
        for (const Dir& d : dirs_extra) {
            const i128 dot = (i128)cx * d.dx + (i128)cz * d.dz;
            if (dot <= 0) continue;
            const i128 cr = (i128)cx * d.dz - (i128)cz * d.dx;
            if (cr * cr < d.lim2_d2) return true;
        }
        return false;
    }
    // Cell of cursor (r, t): r = 0 is the green (0, 0); ring r >= 1 has 8r cells, walked counter-clockwise.
    static void cell(i32 r, i32 t, i32& i, i32& j) {
        if (r == 0) { i = 0; j = 0; return; }
        i32 side = t / (2 * r), o = t % (2 * r);
        switch (side) {
        case 0: i = r; j = -r + 1 + o; break;
        case 1: i = r - 1 - o; j = r; break;
        default: if (side == 2) { i = -r; j = r - 1 - o; } else { i = -r + 1 + o; j = -r; } break;
        }
    }
    void lot(i32 i, i32 j, TagId type, i32 out[4]) const {
        i32 cx = sx + i * PLOT_VOX, cz = sz + j * PLOT_VOX, h = type == BT_WELL ? GREEN_HALF : LOT_HALF;
        out[0] = cx - h; out[1] = cz - h; out[2] = cx + h; out[3] = cz + h;
    }
};
constexpr i32 MAX_PLOT_RING = 4096;      // 8192 plots across (131 km): never reached

// ---- the plot index (World::lot_buckets / lot_next): flat open-addressing table by lot-centre bucket ----
constexpr u32 LOT_EMPTY = 0xFFFFFFFFu;
i64 floor_div(i64 a, i64 b) { return a >= 0 ? a / b : -((-a + b - 1) / b); }
u64 bucket_key(i64 bx, i64 bz) { return ((u64)(u32)(i32)bx << 32) | (u64)(u32)(i32)bz; }
u64 lot_bucket(const i32 l[4]) { return bucket_key(floor_div(((i64)l[0] + l[2]) / 2, PLOT_VOX), floor_div(((i64)l[1] + l[3]) / 2, PLOT_VOX)); }
inline size_t lot_hash(u64 k) { return (size_t)((k ^ (k >> 33)) * 0xFF51AFD7ED558CCDull >> 32); }
void lot_table_grow(World& w, size_t new_cap) {
    std::vector<World::LotBucket> nb(new_cap, World::LotBucket{0, LOT_EMPTY});
    const size_t mask = new_cap - 1;
    for (const auto& e : w.lot_buckets) {
        if (e.head == LOT_EMPTY) continue;
        size_t i = lot_hash(e.key) & mask;
        while (nb[i].head != LOT_EMPTY) i = (i + 1) & mask;
        nb[i] = e;
    }
    w.lot_buckets.swap(nb);
}
void index_lot(World& w, u32 bi) {
    if (w.lot_buckets.empty()) w.lot_buckets.assign(1024, World::LotBucket{0, LOT_EMPTY});
    else if ((size_t)(w.lot_bucket_used + 1) * 2 > w.lot_buckets.size()) lot_table_grow(w, w.lot_buckets.size() * 2);
    if (bi >= w.lot_next.size()) w.lot_next.resize((size_t)bi + 1, LOT_EMPTY);
    const u64 k = lot_bucket(w.buildings[bi].lot);
    const size_t mask = w.lot_buckets.size() - 1;
    size_t i = lot_hash(k) & mask;
    while (w.lot_buckets[i].head != LOT_EMPTY && w.lot_buckets[i].key != k) i = (i + 1) & mask;
    if (w.lot_buckets[i].head == LOT_EMPTY) {
        w.lot_buckets[i] = World::LotBucket{k, bi};
        w.lot_next[bi] = LOT_EMPTY;
        ++w.lot_bucket_used;
    } else {
        w.lot_next[bi] = w.lot_buckets[i].head;
        w.lot_buckets[i].head = bi;
    }
}
void ensure_lot_index(World& w) {
    if (w.lot_index_ok && w.plot_cursor.size() == w.settlements.size()) return;
    size_t cap = 1024;
    while (cap < w.buildings.size() * 2) cap <<= 1;
    w.lot_buckets.assign(cap, World::LotBucket{0, LOT_EMPTY});
    w.lot_bucket_used = 0;
    w.lot_next.assign(w.buildings.size(), LOT_EMPTY);
    for (u32 i = 0; i < (u32)w.buildings.size(); ++i) index_lot(w, i);
    w.plot_cursor.assign(w.settlements.size(), World::PlotCursor{});
    w.lot_index_ok = true;
}
bool lots_overlap(const i32 a[4], const i32 b[4]) { return a[0] < b[2] && b[0] < a[2] && a[1] < b[3] && b[1] < a[3]; }
// Lots are at most 2 * LOT_HALF < PLOT_VOX wide, so two overlapping lots have centres in adjacent buckets.
bool lot_covered(const World& w, const i32 l[4]) {
    if (w.lot_buckets.empty()) return false;
    const size_t mask = w.lot_buckets.size() - 1;
    const i64 bx = floor_div(((i64)l[0] + l[2]) / 2, PLOT_VOX), bz = floor_div(((i64)l[1] + l[3]) / 2, PLOT_VOX);
    for (i64 dx = -1; dx <= 1; ++dx)
        for (i64 dz = -1; dz <= 1; ++dz) {
            const u64 k = bucket_key(bx + dx, bz + dz);
            size_t i = lot_hash(k) & mask;
            for (;;) {
                const auto& e = w.lot_buckets[i];
                if (e.head == LOT_EMPTY) break;
                if (e.key == k) {
                    for (u32 bi = e.head; bi != LOT_EMPTY; bi = w.lot_next[bi])
                        if (lots_overlap(l, w.buildings[bi].lot)) return true;
                    break;
                }
                i = (i + 1) & mask;
            }
        }
    return false;
}
// The settlement's next free plot: the first spiral cell after its cursor that is not a road corridor and whose
// lot overlaps no lot already laid out (its own or another settlement's). Every skipped cell stays unusable
// (routes are fixed, lots are never removed), so the result does not depend on when the cursor was last moved.
bool next_plot(World& w, const Settlement& s, TagId type, i32 lot[4]) {
    ensure_lot_index(w);
    World::PlotCursor& c = w.plot_cursor[id_index(s.id)];
    PlotGeo geo(w, s);
    while (c.r <= MAX_PLOT_RING) {
        i32 i, j;
        PlotGeo::cell(c.r, c.t, i, j);
        if (c.r == 0 || ++c.t >= 8 * c.r) { ++c.r; c.t = 0; }
        if (geo.road(i, j)) continue;
        geo.lot(i, j, type, lot);
        if (!lot_covered(w, lot)) return true;
    }
    return false;
}
u32 site_plan_seed(const World& w, const Site& st) { return (u32)(rng(w.R, st.id, Stream::CNT_SettlementPlan, st.plan_rev, 0) >> 32); }
void site_bump(const World& w, Site& st) { ++st.plan_rev; st.plan_seed = site_plan_seed(w, st); }

void mark(Building& b, Tick t, u8 change, EventId ev, u32 detail = 0) {
    b.history.push_back(BuildingMark{ev, t, change, detail});
    ++b.plan_rev;
}
void grow_footprint(World& w, const Settlement& s, const i32 l[4], bool first) {
    if (!s.site) return;
    Site& st = w.site(s.site);
    if (first) { for (int k = 0; k < 4; ++k) st.footprint[k] = l[k]; return; }
    st.footprint[0] = std::min(st.footprint[0], l[0]); st.footprint[1] = std::min(st.footprint[1], l[1]);
    st.footprint[2] = std::max(st.footprint[2], l[2]); st.footprint[3] = std::max(st.footprint[3], l[3]);
}

// Appends a building on the settlement's next free plot (0 if the settlement has no room left).
EntityId add_building(World& w, EntityId sid, TagId type, EntityId owner, Tick t, u8 change, EventId ev) {
    size_t si = id_index(sid);
    if (w.settlement_buildings.size() < w.settlements.size()) w.settlement_buildings.resize(w.settlements.size());
    std::vector<u32>& list = w.settlement_buildings[si];
    if (list.size() >= 65535) return 0;
    const Settlement& s = w.settlement(sid);
    Building b;
    if (!next_plot(w, s, type, b.lot)) return 0;
    b.id = make_id(T_BUILDING, w.buildings.size() + 1);
    b.flags = type == BT_WELL ? (u32)BF_WELL : 0u;
    b.created = t; b.settlement = sid; b.site = s.site; b.slot = (u16)list.size(); b.type = type;
    b.owner = owner; b.built = t; b.style_culture = s.culture;
    b.history.push_back(BuildingMark{ev, t, change, 0});
    list.push_back((u32)w.buildings.size());
    w.buildings.push_back(b);
    index_lot(w, (u32)w.buildings.size() - 1);
    grow_footprint(w, s, w.buildings.back().lot, list.size() == 1);
    return w.buildings.back().id;
}

const Household* owner_household(const World& w, const Building& b) {
    if (id_type(b.owner) != T_HOUSEHOLD || id_index(b.owner) >= w.households.size()) return nullptr;
    return &w.household(b.owner);
}
bool valid_building(const World& w, EntityId id) { return id && id_type(id) == T_BUILDING && id_index(id) < w.buildings.size(); }

// Site condition: 255 x the share of the town's dwellings standing.
void site_condition(World& w, EntityId sid) {
    const Settlement& s = w.settlement(sid);
    if (!s.site) return;
    u32 total = 0, down = 0;
    for (u32 bi : w.settlement_buildings[id_index(sid)]) {
        const Building& b = w.buildings[bi];
        if (!is_dwelling(b.type) || (b.flags & BF_CLEARED)) continue;
        ++total;
        if (b.flags & BF_RUINED) ++down;
    }
    w.site(s.site).condition = (u8)(total ? 255 - (255 * down) / total : 255);
}
i64 dist2_lot(const Building& a, const Building& b) {
    i64 dx = ((i64)a.lot[0] + a.lot[2]) / 2 - ((i64)b.lot[0] + b.lot[2]) / 2;
    i64 dz = ((i64)a.lot[1] + a.lot[3]) / 2 - ((i64)b.lot[1] + b.lot[3]) / 2;
    return dx * dx + dz * dz;
}
} // namespace

u64 lot_overlaps(const World& w) {
    // Pairs of lots (any settlements) that overlap, by a sort on x0 and a sweep (no index needed).
    std::vector<u32> o(w.buildings.size());
    for (u32 i = 0; i < (u32)o.size(); ++i) o[i] = i;
    std::sort(o.begin(), o.end(), [&](u32 a, u32 b) { return w.buildings[a].lot[0] != w.buildings[b].lot[0] ? w.buildings[a].lot[0] < w.buildings[b].lot[0] : a < b; });
    u64 n = 0;
    for (size_t a = 0; a < o.size(); ++a) {
        const i32* la = w.buildings[o[a]].lot;
        for (size_t b = a + 1; b < o.size() && w.buildings[o[b]].lot[0] < la[2]; ++b)
            if (lots_overlap(la, w.buildings[o[b]].lot)) ++n;
    }
    return n;
}

u64 site_invariant_violations(const World& w) {
    u64 bad = 0;
    for (auto& h : w.households) {
        if (!(h.flags & HF_ALIVE)) continue;
        if (!valid_building(w, h.dwelling)) { ++bad; continue; }
        const Building& b = w.building(h.dwelling);
        if (b.settlement != h.settlement || b.owner != h.id || !is_dwelling(b.type) || (b.flags & BF_CLEARED)) ++bad;
    }
    for (auto& b : w.buildings) {
        if (id_type(b.owner) != T_HOUSEHOLD) continue;
        const Household* h = owner_household(w, b);
        if (!h || !(h->flags & HF_ALIVE) || h->settlement != b.settlement || (is_dwelling(b.type) && h->dwelling != b.id)) ++bad;
    }
    for (size_t si = 0; si < w.settlement_buildings.size(); ++si) {
        const auto& list = w.settlement_buildings[si];
        std::vector<std::pair<i64, i64>> centres;
        for (size_t k = 0; k < list.size(); ++k) {
            const Building& b = w.buildings[list[k]];
            if (b.slot != k || id_index(b.settlement) != si) ++bad;
            centres.push_back({((i64)b.lot[0] + b.lot[2]) / 2, ((i64)b.lot[1] + b.lot[3]) / 2});
        }
        std::sort(centres.begin(), centres.end());
        for (size_t k = 1; k < centres.size(); ++k) if (centres[k] == centres[k - 1]) ++bad;
    }
    bad += lot_overlaps(w);
    return bad;
}

u32 building_plan_seed(const World& w, const Building& b) { return (u32)(rng(w.R, b.id, Stream::CNT_BuildingPlan, b.plan_rev, 0) >> 32); }

void generate_sites(World& w) {
    w.sites.clear(); w.buildings.clear();
    w.settlement_buildings.assign(w.settlements.size(), {});
    w.lot_buckets.clear(); w.lot_bucket_used = 0; w.lot_next.clear(); w.plot_cursor.assign(w.settlements.size(), World::PlotCursor{}); w.lot_index_ok = true;
    for (auto& s0 : w.settlements) {
        EntityId sid = s0.id;
        Site st;
        st.id = make_id(T_SITE, w.sites.size() + 1);
        st.created = s0.founded; st.kind = SR_SETTLEMENT;
        st.biome = w.map.biome.empty() ? 0 : w.map.biome[(size_t)w.map.cell_of(s0.x, s0.z)];
        st.cell_x = s0.x; st.cell_z = s0.z;
        st.occupant = s0.owner;
        st.plan_seed = site_plan_seed(w, st);
        s0.site = st.id;
        w.sites.push_back(st);
        // Founding: the green (a well) and a wayside shrine, then the first 3-5 households' houses; the other
        // households of year 0 built their houses between the founding and year 0, in order (the growth
        // before the chronicle begins). No draws: the founding size comes from the settlement's name seed.
        const Settlement& s = w.settlement(sid);
        const Tick T0 = s.founded;
        add_building(w, sid, BT_WELL, 0, T0, BH_FOUNDED, 0);
        add_building(w, sid, BT_WAYSIDE_SHRINE, 0, T0, BH_FOUNDED, 0);
        std::vector<EntityId> hh = w.settlement(sid).households;
        const u32 H = (u32)hh.size(), F = std::min<u32>(H, 3 + w.settlement(sid).name_seed % 3);
        u32 farms = 0;
        for (u32 i = 0; i < H; ++i) {
            Tick t = i < F ? T0 : T0 + (Tick)(i - F + 1) * (-T0) / (Tick)(H - F + 1);
            u8 ch = i < F ? BH_FOUNDED : BH_BUILT;
            TagId type = dwelling_type_of(w.household(hh[i]));
            EntityId bid = add_building(w, sid, type, hh[i], t, ch, 0);
            w.household(hh[i]).dwelling = bid;
            if (w.household(hh[i]).members.size() >= 6) w.building(bid).storeys = 2;   // built to the household's size
            if (type == BT_FARMSTEAD && (farms++ % 2) == 0) add_building(w, sid, BT_BARN, hh[i], t, ch, 0);
        }
        site_condition(w, sid);
    }
}

// After a settlement's households changed (births, splits, deaths, migration, fire casualties): houses
// whose household is gone are abandoned; every household without a house here takes the first vacant
// standing house (its own kind first, else the other kind, converted), else builds on the first cleared
// plot (BF_CLEARED, see buildings_cleared), else on the next free plot;
// a household of 6 or more gains a storey. Serial, in ascending building slot and household id.
// Parallel-safe per-settlement part of settle_buildings: vacates abandoned buildings, houses households into
// existing vacant/cleared plots, expands 6+ member houses, and queues any households needing add_building().
// Writes only to buildings in settlement_buildings[sid] and households in settlement(sid).households (disjoint per sid).
void World::settle_buildings_local(EntityId sid, std::vector<u32>& vac0, std::vector<u32>& vac1, std::vector<u32>& clr, BuildingLocalOut& out) {
    out.need_build.clear();
    out.farms = 0;
    out.grew = false;
    out.has_ruined_dwelling = false;
    if (id_index(sid) >= settlement_buildings.size() || !settlement(sid).site) return;
    vac0.clear(); vac1.clear(); clr.clear();
    std::vector<u32>* vac[2] = {&vac0, &vac1};
    size_t vf[2] = {0, 0}, cf = 0;
    u32 farms = 0;
    bool has_ruined = false;
    const std::vector<u32>& list = settlement_buildings[id_index(sid)];
    for (size_t li = 0; li < list.size(); ++li) {
        if (li + 12 < list.size()) __builtin_prefetch(&buildings[list[li + 12]]);
        if (li + 6 < list.size()) {
            const Building& nb = buildings[list[li + 6]];
            if (id_type(nb.owner) == T_HOUSEHOLD && id_index(nb.owner) < households.size()) __builtin_prefetch(&households[id_index(nb.owner)]);
        }
        const u32 bi = list[li];
        Building& b = buildings[bi];
        if (b.owner) {
            const Household* h = owner_household(*this, b);
            if (h) {
                bool gone = !(h->flags & HF_ALIVE) || h->settlement != sid || (is_dwelling(b.type) && h->dwelling != b.id);
                if (b.type == BT_BARN && !gone && valid_building(*this, h->dwelling)) {
                    const Building& home = building(h->dwelling);
                    gone = home.settlement != sid || home.type != BT_FARMSTEAD;
                }
                if (gone) {
                    u32 serial = (u32)id_serial(b.owner);
                    b.owner = 0;
                    b.flags |= BF_ABANDONED;
                    if (b.condition > 160) b.condition = 160;
                    mark(b, tick, BH_ABANDONED, 0, serial);
                }
            }
        }
        if (!is_dwelling(b.type)) continue;
        if (b.flags & BF_CLEARED) { if (!b.owner) clr.push_back(bi); continue; }
        if (b.type == BT_FARMSTEAD) ++farms;
        if (b.flags & BF_RUINED) has_ruined = true;
        else if (!b.owner) vac[b.type == BT_FARMSTEAD]->push_back(bi);
    }
    bool grew = false;
    const std::vector<EntityId>& hh = settlement(sid).households;
    for (size_t hi = 0; hi < hh.size(); ++hi) {
        if (hi + 12 < hh.size()) __builtin_prefetch(&households[id_index(hh[hi + 12])]);
        if (hi + 6 < hh.size()) { const EntityId dw = households[id_index(hh[hi + 6])].dwelling; if (valid_building(*this, dw)) __builtin_prefetch(&buildings[id_index(dw)]); }
        const EntityId hid = hh[hi];
        Household& h = household(hid);
        bool housed = false;
        if (valid_building(*this, h.dwelling)) {
            const Building& d = building(h.dwelling);
            if (d.settlement == sid && d.owner == hid) housed = true;
        }
        if (!housed) {
            const TagId want = dwelling_type_of(h);
            const int k = want == BT_FARMSTEAD;
            if (vf[k] < vac[k]->size() || vf[1 - k] < vac[1 - k]->size()) {
                const int q = vf[k] < vac[k]->size() ? k : 1 - k;
                Building& pick = buildings[(*vac[q])[vf[q]++]];
                pick.owner = hid;
                pick.flags &= ~BF_ABANDONED;
                pick.condition = 255;
                mark(pick, tick, BH_REOCCUPIED, 0, (u32)id_serial(hid));
                if (pick.type != want) {
                    TagId old = pick.type;
                    pick.type = want;
                    pick.style_culture = h.culture;
                    mark(pick, tick, BH_CONVERTED, 0, old);
                    if (want == BT_FARMSTEAD) ++farms; else --farms;
                }
                h.dwelling = pick.id;
            } else if (cf < clr.size()) {
                Building& c = buildings[clr[cf++]];
                c.flags &= ~(BF_CLEARED | BF_ABANDONED);
                c.type = want; c.owner = hid; c.storeys = 1;
                c.condition = 255; c.burn = 0; c.built = tick; c.style_culture = h.culture;
                mark(c, tick, BH_BUILT, 0, (u32)id_serial(hid));
                h.dwelling = c.id;
                grew = true;
                if (want == BT_FARMSTEAD) {
                    ++farms;
                    if (farms % 2 == 1) out.need_build.push_back(hid); // needs barn only (already has dwelling)
                }
            } else {
                out.need_build.push_back(hid);
                continue;
            }
        }
        // Step 3 (Expansion) merged with Step 2 while h and h.dwelling are hot in cache.
        if (h.members.size() >= 6 && valid_building(*this, h.dwelling)) {
            Building& b = building(h.dwelling);
            if (b.storeys < 2 && !(b.flags & (BF_RUINED | BF_CLEARED)) && b.owner == hid) {
                b.storeys = 2;
                mark(b, tick, BH_EXPANDED, 0, 2);
            }
        }
    }
    out.farms = farms;
    out.grew = grew;
    out.has_ruined_dwelling = has_ruined;
}

void World::settle_buildings_finish(EntityId sid, BuildingLocalOut& out) {
    if (id_index(sid) >= settlement_buildings.size() || !settlement(sid).site) return;
    u32 farms = out.farms;
    bool grew = out.grew;
    for (EntityId hid : out.need_build) {
        Household& h = household(hid);
        const TagId want = dwelling_type_of(h);
        // Check if this entry was a cleared-plot farmstead needing only its barn.
        if (valid_building(*this, h.dwelling) && building(h.dwelling).settlement == sid && building(h.dwelling).owner == hid) {
            add_building(*this, sid, BT_BARN, hid, tick, BH_BUILT, 0);
            continue;
        }
        EntityId bid = add_building(*this, sid, want, hid, tick, BH_BUILT, 0);
        if (!bid) continue;
        grew = true;
        if (want == BT_FARMSTEAD) {
            ++farms;
            if (farms % 2 == 1) add_building(*this, sid, BT_BARN, hid, tick, BH_BUILT, 0);
        }
        household(hid).dwelling = bid;
        if (household(hid).members.size() >= 6) {
            Building& b = building(bid);
            if (b.storeys < 2 && !(b.flags & (BF_RUINED | BF_CLEARED)) && b.owner == hid) {
                b.storeys = 2;
                mark(b, tick, BH_EXPANDED, 0, 2);
            }
        }
    }
    if (grew) {
        if (out.has_ruined_dwelling) site_condition(*this, sid);
        else site(settlement(sid).site).condition = 255;
    }
}

void World::settle_buildings(EntityId sid) {
    if (id_index(sid) >= settlement_buildings.size() || !settlement(sid).site) return;
    BuildingLocalOut out;
    settle_buildings_local(sid, scratch_vac[0], scratch_vac[1], scratch_clr, out);
    settle_buildings_finish(sid, out);
}

// FirebreakCut: the cheapest standing house is pulled down (lowest household wealth, fewest storeys, the
// outermost plot), mirroring `ruined++` in OP_FIRE_HOUR.
void World::buildings_firebreak(EntityId sid, EventId ev) {
    if (id_index(sid) >= settlement_buildings.size()) return;
    Building* pick = nullptr;
    for (u32 bi : settlement_buildings[id_index(sid)]) {
        Building& b = buildings[bi];
        if (!is_dwelling(b.type) || (b.flags & (BF_RUINED | BF_CLEARED))) continue;
        if (!pick) { pick = &b; continue; }
        const Household* hb = owner_household(*this, b); const Household* hp = owner_household(*this, *pick);
        fxl wb = hb ? hb->wealth : 0, wp = hp ? hp->wealth : 0;
        if (wb != wp ? wb < wp : (b.storeys != pick->storeys ? b.storeys < pick->storeys : b.slot > pick->slot)) pick = &b;
    }
    if (!pick) return;
    pick->flags |= BF_RUINED | BF_FIREBREAK;
    pick->condition = 0;
    mark(*pick, tick, BH_DEMOLISHED, ev);
    site_condition(*this, sid);
}

// FireContained: `n` = the dwellings the abstract fire added to `ruined`. The fire starts at one standing
// house (FIRE_Spread, entity = the Site, key = the event) and takes the n standing houses nearest to it;
// barns inside that radius burn with them (they are not counted in `ruined`).
void World::buildings_burned(EntityId sid, u32 n, EventId ev) {
    if (!n || id_index(sid) >= settlement_buildings.size() || !settlement(sid).site) return;
    std::vector<u32> cand;
    for (u32 bi : settlement_buildings[id_index(sid)])
        if (is_dwelling(buildings[bi].type) && !(buildings[bi].flags & (BF_RUINED | BF_CLEARED))) cand.push_back(bi);
    if (cand.empty()) return;
    const Site& st = site(settlement(sid).site);
    u32 o = cand[(size_t)(((rng(R, st.id, Stream::FIRE_Spread, (u64)ev, 0) >> 32) * cand.size()) >> 32)];
    const Building& origin = buildings[o];
    std::vector<std::pair<i64, u32>> by;
    for (u32 bi : cand) by.push_back({dist2_lot(origin, buildings[bi]), bi});
    std::sort(by.begin(), by.end());                   // ties: lower index = lower slot
    if (n > by.size()) n = (u32)by.size();
    i64 radius = 0;
    for (u32 k = 0; k < n; ++k) {
        Building& b = buildings[by[k].second];
        radius = by[k].first;
        b.flags |= BF_RUINED; b.flags &= ~BF_BURNING;
        b.condition = 0; b.burn = 255;
        mark(b, tick, BH_BURNED, ev);
    }
    for (u32 bi : settlement_buildings[id_index(sid)]) {
        Building& b = buildings[bi];
        if (b.type != BT_BARN || (b.flags & (BF_RUINED | BF_CLEARED)) || dist2_lot(origin, b) > radius) continue;
        b.flags |= BF_RUINED; b.condition = 0; b.burn = 255;
        mark(b, tick, BH_BURNED, ev);
    }
    site_condition(*this, sid);
}

// OP_FIRE_REBUILD: `n` dwellings rebuilt (the applier's own count). Occupied ruins first, richest household
// first (§12 "ordered by owner wealth"), then empty ruins, lower slot first; a farm's burned barn is rebuilt
// with it. Rebuilding uses the town's current culture (conquest layering, STRUCTURES §12).
void World::buildings_rebuilt(EntityId sid, u32 n, EventId ev) {
    if (!n || id_index(sid) >= settlement_buildings.size()) return;
    struct K { u8 empty; fxl wealth; u16 slot; u32 bi; };
    std::vector<K> cand;
    for (u32 bi : settlement_buildings[id_index(sid)]) {
        const Building& b = buildings[bi];
        if (!is_dwelling(b.type) || !(b.flags & BF_RUINED)) continue;
        const Household* h = owner_household(*this, b);
        cand.push_back({(u8)(h ? 0 : 1), h ? h->wealth : 0, b.slot, bi});
    }
    std::sort(cand.begin(), cand.end(), [](const K& a, const K& b) {
        if (a.empty != b.empty) return a.empty < b.empty;
        if (a.wealth != b.wealth) return a.wealth > b.wealth;
        return a.slot < b.slot;
    });
    const CultureId cul = settlement(sid).culture;
    for (u32 k = 0; k < n && k < cand.size(); ++k) {
        Building& b = buildings[cand[k].bi];
        b.flags &= ~(BF_RUINED | BF_FIREBREAK | BF_BURNING);
        b.condition = 255; b.burn = 0; b.built = tick; b.style_culture = cul;
        mark(b, tick, BH_REBUILT, ev);
        if (b.type != BT_FARMSTEAD || !b.owner) continue;
        for (u32 bj : settlement_buildings[id_index(sid)]) {
            Building& barn = buildings[bj];
            if (barn.type != BT_BARN || barn.owner != b.owner || !(barn.flags & BF_RUINED)) continue;
            barn.flags &= ~(BF_RUINED | BF_BURNING);
            barn.condition = 255; barn.burn = 0; barn.built = tick; barn.style_culture = cul;
            mark(barn, tick, BH_REBUILT, ev);
        }
    }
    settlement(sid).buildings_dirty = true;
    site_condition(*this, sid);
}

// OP_FIRE_END clamps `ruined` to the town's households: when the town has fewer households than ruins left
// standing, the counter drops without a rebuild. The ruins it no longer counts are cleared away (the rubble is
// carted off; the row and its plot stay, and the next household that needs a house builds on the plot):
// empty ruins first, outermost slot first, then occupied ruins of the poorest households (who then take or
// build another house). Without this the ruins would stay forever, never rebuilt and never reoccupied.
void World::buildings_cleared(EntityId sid, u32 n, EventId ev) {
    if (!n || id_index(sid) >= settlement_buildings.size()) return;
    struct K { u8 owned; fxl wealth; u16 slot; u32 bi; };
    std::vector<K> cand;
    for (u32 bi : settlement_buildings[id_index(sid)]) {
        const Building& b = buildings[bi];
        if (!is_dwelling(b.type) || !(b.flags & BF_RUINED)) continue;
        const Household* h = owner_household(*this, b);
        cand.push_back({(u8)(h ? 1 : 0), h ? h->wealth : 0, b.slot, bi});
    }
    std::sort(cand.begin(), cand.end(), [](const K& a, const K& b) {
        if (a.owned != b.owned) return a.owned < b.owned;
        if (a.wealth != b.wealth) return a.wealth < b.wealth;
        return a.slot > b.slot;
    });
    for (u32 k = 0; k < n && k < cand.size(); ++k) {
        Building& b = buildings[cand[k].bi];
        u32 serial = (u32)id_serial(b.owner);
        b.flags &= ~(BF_RUINED | BF_FIREBREAK | BF_BURNING | BF_ABANDONED);
        b.flags |= BF_CLEARED;
        b.owner = 0; b.condition = 0; b.burn = 0;
        mark(b, tick, BH_CLEARED, ev, serial);
    }
    settlement(sid).buildings_dirty = true;
    site_condition(*this, sid);
}

// emit() hook: settlement events that change the place go into its Site's history.
void World::site_event(const Event& e) {
    if (id_type(e.place) != T_SETTLEMENT || id_index(e.place) >= settlements.size()) return;
    const Settlement& s = settlement(e.place);
    if (!s.site || id_index(s.site) >= sites.size()) return;
    bool physical;
    switch (e.kind) {
    case EK_TIER_CHANGE: case EK_FIREBREAK_CUT: case EK_FIRE_CONTAINED: case EK_BUILDING_BURNED: case EK_REBUILT: case EK_SACKED:
        physical = true; break;
    case EK_FIRE_STARTED: case EK_SETTLEMENT_CAPTURED: case EK_COLONY_FOUNDED: case EK_COLONY_JOINED:
    case EK_PLACE_FOUNDED: case EK_PLACE_RAIDED: case EK_PLACE_HELD:
        physical = false; break;
    default: return;
    }
    Site& st = site(s.site);
    st.history.push_back(e.id);
    if (physical) site_bump(*this, st);
}

// ---- SiteDescriptor ----
const char* building_type_token(TagId t) {
    static const char* n[] = {"none", "cottage", "farmstead", "barn", "wayside_shrine", "well"};
    return t < BT_COUNT ? n[t] : "unknown";
}
u8 building_role_of(TagId t) {
    switch (t) {
    case BT_COTTAGE: return BR_DWELLING;
    case BT_FARMSTEAD: case BT_BARN: return BR_FARMSTEAD;
    case BT_WAYSIDE_SHRINE: return BR_TEMPLE;
    case BT_WELL: return BR_WELL;
    default: return BR_DWELLING;
    }
}
const char* building_role_token(u8 r) {
    static const char* n[] = {"dwelling", "market", "tavern", "temple", "smithy", "granary", "warehouse", "barracks", "hall", "well",
                              "wall", "gate", "gallows", "crypt", "jail", "workshop", "farmstead", "mill", "dock", "seat", "tower",
                              "bath", "venue", "school", "hospice", "bank", "stable", "bridge"};
    return r <= BR_BRIDGE ? n[r] : "unknown";
}
const char* building_change_token(u8 c) {
    static const char* n[] = {"founded", "built", "expanded", "burned", "rebuilt", "abandoned", "converted", "reoccupied", "demolished", "cleared"};
    return c < BH_COUNT ? n[c] : "unknown";
}
const char* site_role_token(TagId k) {
    static const char* n[] = {"settlement", "dungeon", "lair", "ruin", "shrine", "battlefield", "execution", "burial", "mass_grave",
                              "plague_pit", "waystation", "landmark", "resource"};
    return k <= SR_RESOURCE ? n[k] : "unknown";
}
const char* tier_token(u8 t) {
    static const char* n[] = {"hamlet", "village", "town", "city", "metropolis"};
    return t < 5 ? n[t] : "metropolis";
}
const char* founding_reason_token(TagId r) {
    static const char* n[] = {"found.none", "found.fields", "found.pasture", "found.woods", "found.quarry", "found.mine", "found.harbour",
                              "found.crossroads"};
    return r <= FR_CROSSROADS ? n[r] : "found.unknown";
}
const char* biome_class_token(u16 b) {
    static const char* n[] = {"water", "meadow", "forest", "upland", "mountain", "wetland"};
    return b < BC_COUNT ? n[b] : "unknown";
}
const char* event_kind_token(u16 k) {
    switch (k) {
    case EK_TIER_CHANGE: return "tier_change";
    case EK_FIRE_STARTED: return "fire_started";
    case EK_FIRE_FOUGHT: return "fire_fought";
    case EK_FIREBREAK_CUT: return "firebreak_cut";
    case EK_FIRE_CONTAINED: return "fire_contained";
    case EK_BUILDING_BURNED: return "building_burned";
    case EK_REBUILT: return "rebuilt";
    case EK_SACKED: return "sacked";
    case EK_SETTLEMENT_CAPTURED: return "settlement_captured";
    case EK_COLONY_FOUNDED: return "colony_founded";
    case EK_COLONY_JOINED: return "colony_joined";
    case EK_DEED: return "deed";
    case EK_PRICE_SHOCK: return "price_shock";
    case EK_FAMINE: return "famine";
    case EK_DROUGHT: return "drought";
    case EK_CARAVAN_LOST: return "caravan_lost";
    case EK_SITUATION_OPENED: return "situation_opened";
    case EK_SITUATION_CLOSED: return "situation_closed";
    case EK_SITE_CLEARED: return "site_cleared";
    case EK_THREAT_ESCALATED: return "threat_escalated";
    case EK_CARAVAN_RECOVERED: return "caravan_recovered";
    case EK_RECONCILED: return "reconciled";
    case EK_FEUD_ESCALATED: return "feud_escalated";
    case EK_DEBT_FORGIVEN: return "debt_forgiven";
    case EK_DEBT_COLLECTED: return "debt_collected";
    case EK_MISSING_PRESUMED_DEAD: return "missing_presumed_dead";
    case EK_FOUNDED: return "founded";
    case EK_BATTLE: return "battle";
    case EK_PLAGUE: return "plague";
    case EK_ORE_STRIKE: return "mine_strike";
    case EK_MONSTER_RAID: return "monster_raid";
    case EK_FLOOD: return "flood";
    case EK_SHIPWRECK: return "shipwreck";
    case EK_RITE: return "rite";
    case EK_PLACE_FOUNDED: return "place_founded";
    case EK_HOUSEHOLD_CAME: return "household_came";
    case EK_HOUSEHOLD_LEFT: return "household_left";
    case EK_PLACE_RAIDED: return "place_raided";
    case EK_PLACE_HELPED: return "place_helped";
    case EK_PLACE_HELD: return "place_held";
    default: return "event";
    }
}

bool site_descriptor(const World& w, EntityId sid, SiteDescriptor& d) {
    d = SiteDescriptor();
    if (id_type(sid) != T_SETTLEMENT || id_serial(sid) == 0 || id_index(sid) >= w.settlements.size()) return false;
    const Settlement& s = w.settlement(sid);
    if (!s.site || id_index(s.site) >= w.sites.size() || id_index(sid) >= w.settlement_buildings.size()) return false;
    d.settlement = sid; d.site = s.site; d.tick = w.tick; d.name_seed = s.name_seed; d.tier = s.tier;
    d.founding_reason = s.founding_reason; d.founded = s.founded; d.culture = s.culture; d.faith = s.faith; d.owner = s.owner;
    d.row = &w.site(s.site); d.biome = d.row->biome;
    d.prosperity = s.prosperity;
    d.wealth_tier = (u8)(s.prosperity < FXR(35, 100) ? 0 : s.prosperity < FXR(6, 10) ? 1 : s.prosperity < FXR(8, 10) ? 2 : 3);
    d.population = s.population; d.households = (u32)s.households.size();
    d.ruined = s.ruined; d.fire_active = s.fire_active;
    // Roads: from the green to the footprint's edge toward each route neighbour (the Map routes).
    const i32* f = d.row->footprint;
    i64 half = std::max<i64>(std::max<i64>((i64)f[2] - s.x, (i64)s.x - f[0]), std::max<i64>((i64)f[3] - s.z, (i64)s.z - f[1])) + PLOT_VOX;
    for (u32 n : w.routes[id_index(sid)]) {
        const Settlement& o = w.settlements[n];
        if (!w.places.empty() && n > id_index(sid) && w.place_of(o.id)) continue;   // as PlotGeo: its streets stay as they were
        i64 dx = (i64)o.x - s.x, dz = (i64)o.z - s.z;
        u64 len = isqrt_u64((u64)(dx * dx + dz * dz));
        if (!len) continue;
        i64 reach = std::min<i64>(half, (i64)len);
        SiteRoad r; r.to = o.id; r.from[0] = s.x; r.from[1] = s.z;
        r.end[0] = (i32)(s.x + dx * reach / (i64)len); r.end[1] = (i32)(s.z + dz * reach / (i64)len);
        d.roads.push_back(r);
    }
    for (u32 bi : w.settlement_buildings[id_index(sid)]) d.buildings.push_back(&w.buildings[bi]);
    return true;
}

namespace {
struct J {
    std::string s;
    void raw(const char* t) { s += t; }
    void key(const char* k) { if (!s.empty() && s.back() != '{' && s.back() != '[') s += ','; s += '"'; s += k; s += "\":"; }
    void str(const char* k, const std::string& v) {
        key(k); s += '"';
        for (char c : v) { if (c == '"' || c == '\\') s += '\\'; if ((unsigned char)c >= 0x20) s += c; }
        s += '"';
    }
    void i(const char* k, i64 v) { key(k); char b[32]; std::snprintf(b, sizeof b, "%lld", (long long)v); s += b; }
    void u(const char* k, u64 v) { key(k); char b[32]; std::snprintf(b, sizeof b, "%llu", (unsigned long long)v); s += b; }
    void fxv(const char* k, fx v) {                    // 4 decimals, integer arithmetic only
        key(k);
        i64 a = v < 0 ? -(i64)v : (i64)v;
        i64 q = (a * 10000 + 32768) >> 16;
        char b[48]; std::snprintf(b, sizeof b, "%s%lld.%04lld", v < 0 ? "-" : "", (long long)(q / 10000), (long long)(q % 10000));
        s += b;
    }
    void arr(const char* k, const i32* v, int n) {
        key(k); s += '[';
        for (int x = 0; x < n; ++x) { char b[16]; std::snprintf(b, sizeof b, "%s%d", x ? "," : "", (int)v[x]); s += b; }
        s += ']';
    }
    void open(const char* k, char c) { if (k) key(k); else if (!s.empty() && s.back() != '[' && s.back() != '{') s += ','; s += c; }
    void close(char c) { s += c; }
};
} // namespace

std::string site_descriptor_json(const World& w, const SiteDescriptor& d, const SiteText& text) {
    J j;
    j.open(nullptr, '{');
    j.str("schema", "realm-site-descriptor/1");
    j.u("settlement", d.settlement); j.u("site", d.site); j.i("tick", d.tick); j.i("year", year_of(d.tick));
    j.str("name", text.name); j.u("name_seed", d.name_seed);
    j.str("kind", site_role_token(d.row->kind)); j.str("settlement_kind", tier_token(d.tier)); j.i("tier", d.tier);
    j.str("founding_reason", founding_reason_token(d.founding_reason)); j.i("founded", d.founded);
    j.i("culture", d.culture); j.i("faith", d.faith); j.u("owner", d.owner);
    j.str("biome_class", biome_class_token(d.biome)); j.str("biome", text.biome);
    j.i("wealth_tier", d.wealth_tier); j.fxv("prosperity", d.prosperity);
    j.i("population", d.population); j.i("households", d.households);
    i32 c[2] = {d.row->cell_x, d.row->cell_z};
    j.arr("centre", c, 2); j.arr("footprint", d.row->footprint, 4);
    j.u("plan_seed", d.row->plan_seed); j.i("plan_rev", d.row->plan_rev); j.i("archetype_version", d.row->archetype_version);
    j.i("condition", d.row->condition); j.i("ruined", d.ruined); j.i("fire_active", d.fire_active);
    j.open("roads", '[');
    for (auto& r : d.roads) { j.open(nullptr, '{'); j.u("to", r.to); j.arr("from", r.from, 2); j.arr("end", r.end, 2); j.close('}'); }
    j.close(']');
    j.open("buildings", '[');
    for (const Building* b : d.buildings) {
        j.open(nullptr, '{');
        j.u("id", b->id); j.i("slot", b->slot); j.str("type", building_type_token(b->type));
        j.str("role", building_role_token(building_role_of(b->type)));
        j.arr("lot", b->lot, 4); j.i("storeys", b->storeys); j.i("condition", b->condition); j.i("burn", b->burn);
        j.open("flags", '[');
        static const char* fl[] = {"ruined", "burning", "under_construction", "abandoned", "firebreak", "well", "cleared"};
        bool first = true;
        for (int k = 0; k < 7; ++k) if (b->flags & (1u << k)) { if (!first) j.s += ','; first = false; j.s += '"'; j.s += fl[k]; j.s += '"'; }
        j.close(']');
        j.u("owner", b->owner); j.i("built", b->built); j.i("plan_rev", b->plan_rev); j.u("plan_seed", building_plan_seed(w, *b));
        j.i("archetype_version", b->archetype_version); j.i("style_culture", b->style_culture); j.i("district", b->district);
        j.open("history", '[');
        for (auto& m : b->history) {
            j.open(nullptr, '{');
            j.i("tick", m.tick); j.i("year", m.tick >= 0 ? year_of(m.tick) : -((-m.tick + TICKS_PER_YEAR - 1) / TICKS_PER_YEAR));
            j.str("change", building_change_token(m.change)); j.u("event", m.event);
            j.i("event_kind", m.event && id_index(m.event) < w.events.size() ? w.event(m.event).kind : 0);
            j.u("detail", m.detail);
            j.close('}');
        }
        j.close(']');
        j.close('}');
    }
    j.close(']');
    j.open("history", '[');
    for (EventId ev : d.row->history) {
        if (id_index(ev) >= w.events.size()) continue;
        const Event& e = w.event(ev);
        j.open(nullptr, '{');
        j.u("event", ev); j.i("tick", e.tick); j.i("year", year_of(e.tick)); j.i("kind", e.kind); j.str("kind_token", event_kind_token(e.kind));
        j.i("p0", e.payload[0]); j.i("p1", e.payload[1]);
        j.close('}');
    }
    j.close(']');
    if (!w.wd.kinds.empty()) { j.key("plan"); j.s += site_plan_json(w, d); }   // worldgen lane v2 (site_plan.cpp)
    j.close('}');
    return j.s;
}
} // namespace chr
