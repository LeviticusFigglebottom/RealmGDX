// Pure read-only world POI / dungeon sites & positioned historical events (RECORDS.md §4).
// Integer-only, deterministic via mix64(seed, ...): zero RNG stream draws, zero state mutation, zero hash impact.
#include "world_sites.h"
#include <algorithm>
#include "sites.h"

namespace chr {
namespace {

u64 sh(u64 a, u64 b, u64 c) {
    return mix64(a ^ (b * 0x9E3779B97F4A7C15ull) ^ (c * 0xBF58476D1CE4E5B9ull));
}

bool valid_settlement(const World& w, EntityId id) {
    return id && id_type(id) == T_SETTLEMENT && id_index(id) < w.settlements.size();
}
bool valid_faction(const World& w, EntityId id) {
    return id && id_type(id) == T_FACTION && id_index(id) < w.factions.size();
}
bool valid_party(const World& w, EntityId id) {
    return id && id_type(id) == T_PARTY && id_index(id) < w.parties.size();
}

bool cell_is_land(const World& w, i32 cx, i32 cz) {
    if (cx < 0 || cz < 0 || cx >= w.map.w || cz >= w.map.h) return false;
    const size_t idx = (size_t)cz * (size_t)w.map.w + (size_t)cx;
    if (!w.map.water.empty()) return w.map.water[idx] == 0;
    return idx < w.map.biome.size() && w.map.biome[idx] != BC_WATER;
}

bool cell_is_coast(const World& w, i32 cx, i32 cz) {
    if (cx < 0 || cz < 0 || cx >= w.map.w || cz >= w.map.h) return false;
    const size_t idx = (size_t)cz * (size_t)w.map.w + (size_t)cx;
    if (!w.map.coast_d.empty()) return w.map.coast_d[idx] <= 3;
    for (i32 dz = -2; dz <= 2; ++dz)
        for (i32 dx = -2; dx <= 2; ++dx) {
            i32 nx = cx + dx, nz = cz + dz;
            if (nx >= 0 && nz >= 0 && nx < w.map.w && nz < w.map.h) {
                size_t ni = (size_t)nz * (size_t)w.map.w + (size_t)nx;
                if (ni < w.map.biome.size() && w.map.biome[ni] == BC_WATER) return true;
            }
        }
    return false;
}

void clamp_and_find_land(const World& w, i32& x, i32& z, i32 anchor_x, i32 anchor_z, u64 seed_k) {
    const i32 margin = std::max<i32>(w.map.cell_vox, 256);
    const i32 edge = std::max<i32>(w.P.world_edge_vox, w.map.w * w.map.cell_vox);
    const i32 lo = margin;
    const i32 hi = std::max<i32>(lo + 1, edge - margin);
    if (x < lo) x = lo; else if (x > hi) x = hi;
    if (z < lo) z = lo; else if (z > hi) z = hi;
    if (w.map.empty()) return;
    const i32 cell = w.map.cell_of(x, z);
    i32 cx = cell % w.map.w, cz = cell / w.map.w;
    if (cell_is_land(w, cx, cz)) return;
    // Full-perimeter deterministic ring search up to radius 16 cells to snap onto nearby dry land.
    const i32 start_side = (i32)(seed_k & 3u);
    for (i32 r = 1; r <= 16; ++r) {
        for (i32 s = 0; s < 4; ++s) {
            const i32 side = (start_side + s) & 3;
            for (i32 k = -r; k <= r; ++k) {
                i32 nx = cx, nz = cz;
                if (side == 0) { nx = cx + r; nz = cz + k; }
                else if (side == 1) { nx = cx - k; nz = cz + r; }
                else if (side == 2) { nx = cx - r; nz = cz - k; }
                else { nx = cx + k; nz = cz - r; }
                if (cell_is_land(w, nx, nz)) {
                    x = nx * w.map.cell_vox + w.map.cell_vox / 2;
                    z = nz * w.map.cell_vox + w.map.cell_vox / 2;
                    return;
                }
            }
        }
    }
    // Fallback 1: walk back toward the dry-land anchor settlement so wide bays never trap a site in sea.
    for (i32 step = 1; step <= 16; ++step) {
        i32 tx = x + (i32)(((i64)anchor_x - (i64)x) * step / 16);
        i32 tz = z + (i32)(((i64)anchor_z - (i64)z) * step / 16);
        const i32 tc = w.map.cell_of(tx, tz);
        i32 tcx = tc % w.map.w, tcz = tc / w.map.w;
        if (cell_is_land(w, tcx, tcz)) {
            x = tcx * w.map.cell_vox + w.map.cell_vox / 2;
            z = tcz * w.map.cell_vox + w.map.cell_vox / 2;
            return;
        }
    }
    // Fallback 2: anchor settlement coordinates if dry land, else nearest dry settlement.
    const i32 ac = w.map.cell_of(anchor_x, anchor_z);
    if (cell_is_land(w, ac % w.map.w, ac / w.map.w)) {
        x = anchor_x;
        z = anchor_z;
        return;
    }
    u64 best_d2 = ~0ull;
    i32 best_x = anchor_x, best_z = anchor_z;
    for (const Settlement& st : w.settlements) {
        const i32 sc = w.map.cell_of(st.x, st.z);
        if (!cell_is_land(w, sc % w.map.w, sc / w.map.w)) continue;
        i64 dx = (i64)x - st.x, dz = (i64)z - st.z;
        u64 d2 = (u64)(dx * dx + dz * dz);
        if (d2 < best_d2) { best_d2 = d2; best_x = st.x; best_z = st.z; }
    }
    x = best_x;
    z = best_z;
}

void offset_vox(const World& w, i32 bx, i32 bz, i32 min_m, i32 max_m, u64 h, i32& ox, i32& oz) {
    // 16 discrete directions (integer unit vectors scaled by 1000) for deterministic radial placement.
    static const i32 kCos[16] = {1000, 924, 707, 383, 0, -383, -707, -924, -1000, -924, -707, -383, 0, 383, 707, 924};
    static const i32 kSin[16] = {0, 383, 707, 924, 1000, 924, 707, 383, 0, -383, -707, -924, -1000, -924, -707, -383};
    const u32 dir = (u32)(h & 15u);
    const i32 span = std::max<i32>(1, max_m - min_m + 1);
    const i32 dist_vox = (min_m + (i32)((h >> 8) % (u64)span)) * 16;
    ox = bx + (i32)((i64)dist_vox * kCos[dir] / 1000);
    oz = bz + (i32)((i64)dist_vox * kSin[dir] / 1000);
    clamp_and_find_land(w, ox, oz, bx, bz, h >> 16);
}

void offset_vox_coast(const World& w, i32 bx, i32 bz, i32 min_m, i32 max_m, u64 h, i32& ox, i32& oz) {
    // Place coastal landmarks (e.g. shipwrecks) on dry shoreline cells adjacent to sea.
    offset_vox(w, bx, bz, min_m, max_m, h, ox, oz);
    if (w.map.empty()) return;
    const i32 cell = w.map.cell_of(ox, oz);
    i32 cx = cell % w.map.w, cz = cell / w.map.w;
    if (cell_is_land(w, cx, cz) && cell_is_coast(w, cx, cz)) return;
    const i32 start_side = (i32)((h >> 24) & 3u);
    for (i32 r = 1; r <= 12; ++r) {
        for (i32 s = 0; s < 4; ++s) {
            const i32 side = (start_side + s) & 3;
            for (i32 k = -r; k <= r; ++k) {
                i32 nx = cx, nz = cz;
                if (side == 0) { nx = cx + r; nz = cz + k; }
                else if (side == 1) { nx = cx - k; nz = cz + r; }
                else if (side == 2) { nx = cx - r; nz = cz - k; }
                else { nx = cx + k; nz = cz - r; }
                if (cell_is_land(w, nx, nz) && cell_is_coast(w, nx, nz)) {
                    ox = nx * w.map.cell_vox + w.map.cell_vox / 2;
                    oz = nz * w.map.cell_vox + w.map.cell_vox / 2;
                    return;
                }
            }
        }
    }
}

void fill_spatial(const World& w, PoiSiteRow& row) {
    row.year = year_of(w.tick);
    if (w.map.empty() || w.settlements.empty()) return;
    const size_t cell = (size_t)w.map.cell_of(row.x, row.z);
    if (cell < w.map.biome.size()) row.biome_class = w.map.biome[cell];
    if (cell < w.map.rbiome.size()) row.rbiome = w.map.rbiome[cell];
    if (cell < w.map.province.size()) {
        const u16 pi = w.map.province[cell];
        if (pi < w.provinces.size()) row.realm = w.provinces[pi].owner;
    }
    // Nearest settlement: prefer map.nearest, fallback to linear nearest.
    EntityId best_id = 0;
    u64 best_d2 = ~0ull;
    if (cell < w.map.nearest.size() && w.map.nearest[cell] < w.settlements.size()) {
        const Settlement& s = w.settlements[w.map.nearest[cell]];
        best_id = s.id;
        i64 dx = (i64)row.x - s.x, dz = (i64)row.z - s.z;
        best_d2 = (u64)(dx * dx + dz * dz);
    } else {
        for (const Settlement& s : w.settlements) {
            i64 dx = (i64)row.x - s.x, dz = (i64)row.z - s.z;
            u64 d2 = (u64)(dx * dx + dz * dz);
            if (d2 < best_d2) { best_d2 = d2; best_id = s.id; }
        }
    }
    row.near = best_id;
    // 1 m = 16 voxels -> decimetres = dist_vox * 10 / 16.
    u64 dvox = isqrt_u64(best_d2);
    row.near_dm = (i32)(dvox * 10ull / 16ull);
}

u8 clamp_depth(u64 h, u8 lo, u8 hi) {
    if (hi < lo) hi = lo;
    if (lo < 1) lo = 1;
    if (hi > 6) hi = 6;
    return (u8)(lo + (h % (u64)(hi - lo + 1)));
}

EntityId resolve_event_place(const World& w, const Event& e) {
    if (valid_settlement(w, e.place)) return e.place;
    for (const Actor& a : e.actors) {
        if (!a.id) continue;
        if (valid_party(w, a.id)) {
            const Party& p = w.party(a.id);
            if (valid_settlement(w, p.home)) return p.home;
            if (valid_faction(w, p.owner) && valid_settlement(w, w.faction(p.owner).capital))
                return w.faction(p.owner).capital;
        }
        if (valid_faction(w, a.id) && valid_settlement(w, w.faction(a.id).capital))
            return w.faction(a.id).capital;
        if (id_type(a.id) == T_PERSON && w.person_exists(a.id)) {
            const Person& per = w.person(a.id);
            if (valid_settlement(w, per.residence)) return per.residence;
        }
    }
    return 0;
}

bool is_poi_relevant_event(u16 kind) {
    switch (kind) {
    case EK_SACKED:
    case EK_SETTLEMENT_CAPTURED:
    case EK_BATTLE:
    case EK_BUILDING_BURNED:
    case EK_CARAVAN_LOST:
    case EK_FAMINE:
    case EK_PLAGUE:
    case EK_MISSING_PRESUMED_DEAD:
    case EK_RITE:
    case EK_FLOOD:
    case EK_SHIPWRECK:
    case EK_FIRE_STARTED:
    case EK_SITE_CLEARED:
    case EK_THREAT_ESCALATED:
        return true;
    default:
        return false;
    }
}

} // namespace

const char* site_history_change_token(u8 c) {
    switch (c) {
    case SHC_MADE: return "made";
    case SHC_REOCCUPIED: return "reoccupied";
    case SHC_CLEARED: return "cleared";
    case SHC_DAMAGED: return "damaged";
    default: return "made";
    }
}

std::vector<PoiSiteRow> build_world_sites(const World& w, const std::string& kind_filter) {
    std::vector<PoiSiteRow> all;
    if (w.settlements.empty()) return all;

    const u64 wseed = w.P.seed;
    const i64 now_year = year_of(w.tick);
    u32 syn_serial = 1;
    auto next_id = [&]() -> EntityId {
        // Synthetic view-only site EntityIds start at serial 0x40000001u so they never collide with saved Sites.
        return make_id(T_SITE, 0x40000000u + (syn_serial++));
    };

    // 1. Real non-settlement Site rows already present in World::sites.
    bool living_dens = false;                    // the dens are rows of their own (lairs.cpp): none is made up beside them
    for (const Site& s : w.sites) {
        if (s.kind == SR_LAIR) living_dens = true;
        if (s.kind == SR_SETTLEMENT || (s.kind == SR_LAIR && !s.population)) continue;
        PoiSiteRow r;
        r.id = s.id;
        r.kind = s.kind;
        r.x = s.cell_x;
        r.z = s.cell_z;
        clamp_and_find_land(w, r.x, r.z, w.settlements[0].x, w.settlements[0].z, sh(wseed, s.id, 9));
        r.biome_class = s.biome;
        r.since = s.created >= 0 ? year_of(s.created) : -((-s.created + TICKS_PER_YEAR - 1) / TICKS_PER_YEAR);
        r.threat = s.threat;
        r.dark = s.dark;
        r.hoard_value = (i32)(s.hoard_value >> 16);
        r.sanctity = s.sanctity;
        r.plan_seed = s.plan_seed ? s.plan_seed : (u32)sh(wseed, s.id, 1);
        switch (s.kind) {
        case SR_DUNGEON: r.poi_code = POI_CAVE_MOUTH; r.origin = DO_CAVE; r.depth_tier = clamp_depth(r.plan_seed, 1, 4); break;
        case SR_LAIR: r.poi_code = POI_WILD_LAIR; r.depth_tier = s.population >= 12 ? 2 : 1; break;
        case SR_RUIN: r.poi_code = POI_RUINED_TOWER; break;
        case SR_SHRINE: r.poi_code = POI_STANDING_STONES; break;
        case SR_BATTLEFIELD: r.poi_code = POI_BATTLEFIELD; break;
        case SR_BURIAL:
        case SR_MASS_GRAVE: r.poi_code = POI_BURIAL_MOUND; break;
        case SR_PLAGUE_PIT: r.poi_code = POI_PLAGUE_PIT; break;
        default: r.poi_code = POI_OUTPOST_CAMP; break;
        }
        for (EventId ev : s.history) {
            if (id_index(ev) < w.events.size()) {
                const Event& e = w.event(ev);
                r.history.push_back({year_of(e.tick), SHC_MADE, e.kind, OCC_NONE, 0, 0});
            }
        }
        fill_spatial(w, r);
        all.push_back(std::move(r));
    }

    // 2. Settlement-driven historical ruins, dungeons, mines, shrines, and plague pits.
    u32 ruin_count = 0, mine_count = 0, plague_count = 0;
    for (const Settlement& s : w.settlements) {
        const Site* srow = (s.site && id_index(s.site) < w.sites.size()) ? &w.site(s.site) : nullptr;
        EventId sack_ev = 0, cap_ev = 0, burn_ev = 0, plague_ev = 0;
        if (srow) {
            for (EventId ev : srow->history) {
                if (id_index(ev) >= w.events.size()) continue;
                const Event& e = w.event(ev);
                if (e.kind == EK_SACKED) sack_ev = ev;
                else if (e.kind == EK_SETTLEMENT_CAPTURED) cap_ev = ev;
                else if (e.kind == EK_BUILDING_BURNED || e.kind == EK_FIRE_STARTED) burn_ev = ev;
                else if (e.kind == EK_PLAGUE) plague_ev = ev;
            }
        }

        // 2a. Sacked or heavily burned settlements -> ruin + companion ruin_keep / sanctum dungeon.
        if ((sack_ev || s.ruined >= 3) && ruin_count < 24) {
            ++ruin_count;
            const u64 h = sh(wseed, s.id, 101);
            const i64 since_y = sack_ev ? year_of(w.event(sack_ev).tick) : (burn_ev ? year_of(w.event(burn_ev).tick) : std::max<i64>(1, now_year - 12));
            const u16 ev_kind = sack_ev ? EK_SACKED : (cap_ev ? EK_SETTLEMENT_CAPTURED : EK_BUILDING_BURNED);

            PoiSiteRow ruin;
            ruin.id = next_id();
            ruin.kind = SR_RUIN;
            ruin.poi_code = (s.tier >= 1) ? POI_RUIN_SEAT : POI_RUINED_TOWER;
            offset_vox(w, s.x, s.z, 220, 480, h, ruin.x, ruin.z);
            ruin.since = since_y;
            ruin.threat = FXR(4, 10);
            ruin.dark = 0;
            ruin.occupant_code = (now_year - since_y >= 10) ? OCC_RAIDER_HOLD : OCC_NONE;
            ruin.hoard_value = 1 + (i32)(s.tier);
            ruin.plan_seed = (u32)(sh(wseed, s.id, 102) & 0xFFFFFFFFu);
            ruin.src_settlement = s.id;
            ruin.src_event = sack_ev ? sack_ev : burn_ev;
            ruin.src_tier = s.tier;
            ruin.history.push_back({since_y, SHC_MADE, ev_kind, OCC_NONE, 0, 0});
            if (ruin.occupant_code != OCC_NONE) {
                ruin.history.push_back({std::min<i64>(now_year, since_y + 8), SHC_REOCCUPIED, EK_THREAT_ESCALATED, ruin.occupant_code, 0, 0});
            }
            fill_spatial(w, ruin);
            const i32 rx = ruin.x, rz = ruin.z;
            all.push_back(std::move(ruin));

            // Companion dungeon under the ruin.
            PoiSiteRow dung;
            dung.id = next_id();
            dung.kind = SR_DUNGEON;
            const bool is_sanctum = (s.tier >= 2) && ((h >> 24) % 3 == 0);
            dung.poi_code = is_sanctum ? POI_RUIN_SANCTUM : POI_RUIN_SEAT;
            dung.origin = is_sanctum ? DO_SANCTUM : DO_RUIN_KEEP;
            dung.depth_tier = clamp_depth(h >> 28, (u8)std::min<u32>(3, 1 + s.tier), (u8)std::min<u32>(5, 2 + s.tier));
            dung.x = rx + 24;
            dung.z = rz - 24;
            clamp_and_find_land(w, dung.x, dung.z, s.x, s.z, h >> 32);
            dung.since = since_y;
            dung.threat = is_sanctum ? FXR(6, 10) : FXR(5, 10);
            dung.dark = is_sanctum ? 1 : 0;
            dung.occupant_code = is_sanctum ? OCC_SECT_SANCTUM : OCC_RAIDER_HOLD;
            dung.hoard_value = 2 + (i32)dung.depth_tier;
            dung.sanctity = is_sanctum ? -FXR(3, 10) : 0;
            dung.plan_seed = (u32)(sh(wseed, s.id, 103) & 0xFFFFFFFFu);
            dung.src_settlement = s.id;
            dung.src_event = sack_ev ? sack_ev : burn_ev;
            dung.src_tier = s.tier;
            dung.history.push_back({since_y, SHC_MADE, ev_kind, OCC_NONE, 0, 0});
            dung.history.push_back({std::min<i64>(now_year, since_y + 12), SHC_REOCCUPIED, EK_THREAT_ESCALATED, dung.occupant_code, 0, 0});
            fill_spatial(w, dung);
            all.push_back(std::move(dung));
        }

        // 2b. Mining settlements -> abandoned mine dungeon nearby.
        if (s.founding_reason == FR_MINE && mine_count < 20) {
            ++mine_count;
            const u64 h = sh(wseed, s.id, 201);
            PoiSiteRow mine;
            mine.id = next_id();
            mine.kind = SR_DUNGEON;
            mine.poi_code = POI_ABANDONED_MINE;
            mine.origin = DO_MINE;
            mine.depth_tier = clamp_depth(h, 2, 5);
            offset_vox(w, s.x, s.z, 280, 620, h, mine.x, mine.z);
            mine.since = std::max<i64>(-60, year_of(s.founded) + 5);
            mine.threat = FXR(45, 100);
            mine.dark = 0;
            mine.occupant_code = ((h >> 12) & 1u) ? OCC_BURROW_PACK : OCC_NEST;
            mine.hoard_value = 2 + (i32)mine.depth_tier;
            mine.plan_seed = (u32)(sh(wseed, s.id, 202) & 0xFFFFFFFFu);
            mine.src_settlement = s.id;
            mine.src_tier = s.tier;
            mine.history.push_back({mine.since, SHC_MADE, EK_ORE_STRIKE, OCC_NONE, 0, 0});
            fill_spatial(w, mine);
            all.push_back(std::move(mine));
        }

        // 2c. Plague-struck settlements -> plague pit outside town.
        if (plague_ev && plague_count < 20) {
            ++plague_count;
            const u64 h = sh(wseed, s.id, 301);
            const i64 py = year_of(w.event(plague_ev).tick);
            PoiSiteRow pit;
            pit.id = next_id();
            pit.kind = SR_PLAGUE_PIT;
            pit.poi_code = POI_PLAGUE_PIT;
            offset_vox(w, s.x, s.z, 140, 280, h, pit.x, pit.z);
            pit.since = py;
            pit.threat = FXR(1, 10);
            pit.dark = 1;
            pit.sanctity = -FXR(2, 10);
            pit.plan_seed = (u32)(sh(wseed, s.id, 302) & 0xFFFFFFFFu);
            pit.src_settlement = s.id;
            pit.src_event = plague_ev;
            pit.src_tier = s.tier;
            pit.history.push_back({py, SHC_MADE, EK_PLAGUE, OCC_NONE, 0, 0});
            fill_spatial(w, pit);
            all.push_back(std::move(pit));
        }
    }

    // 3. Major battles -> battlefield + mass grave mound for bloody engagements.
    u32 battle_count = 0;
    for (const Event& e : w.events) {
        if (e.kind == EK_PLAGUE && plague_count < 20 && valid_settlement(w, e.place)) {
            // Also catch province/settlement plagues not already on a Site.history.
            const Settlement& s = w.settlement(e.place);
            bool seen = false;
            for (const PoiSiteRow& prev : all) if (prev.kind == SR_PLAGUE_PIT && prev.src_settlement == s.id) { seen = true; break; }
            if (!seen) {
                ++plague_count;
                const u64 h = sh(wseed, e.id, 311);
                PoiSiteRow pit;
                pit.id = next_id();
                pit.kind = SR_PLAGUE_PIT;
                pit.poi_code = POI_PLAGUE_PIT;
                offset_vox(w, s.x, s.z, 140, 280, h, pit.x, pit.z);
                pit.since = year_of(e.tick);
                pit.threat = FXR(1, 10);
                pit.dark = 1;
                pit.sanctity = -FXR(2, 10);
                pit.plan_seed = (u32)(sh(wseed, e.id, 312) & 0xFFFFFFFFu);
                pit.src_settlement = s.id;
                pit.src_event = e.id;
                pit.src_tier = s.tier;
                pit.history.push_back({pit.since, SHC_MADE, EK_PLAGUE, OCC_NONE, 0, 0});
                fill_spatial(w, pit);
                all.push_back(std::move(pit));
            }
        }
        if (e.kind != EK_BATTLE || battle_count >= 24) continue;
        const i32 dead = (i32)std::max<i64>(0, e.payload[0]) + (i32)std::max<i64>(0, e.payload[1]);
        if (dead < 30) continue;
        EntityId anchor = resolve_event_place(w, e);
        if (!valid_settlement(w, anchor)) continue;
        ++battle_count;
        const Settlement& s = w.settlement(anchor);
        const u64 h = sh(wseed, e.id, 401);
        EntityId sides[2] = {};
        int si = 0;
        for (const Actor& a : e.actors) {
            EntityId f = 0;
            if (valid_faction(w, a.id)) f = a.id;
            else if (valid_party(w, a.id)) f = w.party(a.id).owner;
            if (f && si < 2 && (si == 0 || sides[0] != f)) sides[si++] = f;
        }
        PoiSiteRow bf;
        bf.id = next_id();
        bf.kind = SR_BATTLEFIELD;
        bf.poi_code = POI_BATTLEFIELD;
        offset_vox(w, s.x, s.z, 320, 960, h, bf.x, bf.z);
        bf.since = year_of(e.tick);
        bf.threat = FXR(15, 100);
        bf.dark = 1;
        bf.plan_seed = (u32)(sh(wseed, e.id, 402) & 0xFFFFFFFFu);
        bf.src_settlement = anchor;
        bf.src_event = e.id;
        bf.src_sides[0] = sides[0];
        bf.src_sides[1] = sides[1];
        bf.src_dead = dead;
        bf.history.push_back({bf.since, SHC_MADE, EK_BATTLE, OCC_NONE, dead, sides[0]});
        fill_spatial(w, bf);
        const i32 bx = bf.x, bz = bf.z;
        all.push_back(std::move(bf));

        if (dead >= 120) {
            PoiSiteRow mg;
            mg.id = next_id();
            mg.kind = SR_MASS_GRAVE;
            mg.poi_code = POI_BURIAL_MOUND;
            offset_vox(w, bx, bz, 90, 220, h >> 12, mg.x, mg.z);
            mg.since = year_of(e.tick);
            mg.threat = FXR(5, 100);
            mg.dark = 1;
            mg.sanctity = -FXR(1, 10);
            mg.plan_seed = (u32)(sh(wseed, e.id, 403) & 0xFFFFFFFFu);
            mg.src_settlement = anchor;
            mg.src_event = e.id;
            mg.src_sides[0] = sides[0];
            mg.src_sides[1] = sides[1];
            mg.src_dead = dead;
            mg.history.push_back({mg.since, SHC_MADE, EK_BATTLE, OCC_NONE, dead, sides[0]});
            fill_spatial(w, mg);
            all.push_back(std::move(mg));
        }
    }

    // 4. Ancient shrines, wild lairs, caves, watch ruins, and coastal wrecks anchored per settlement band.
    // Guarantees every world (classic or v2, even at year 0) has rich POI and dungeon sites for Cloud K & L.
    const size_t nset = w.settlements.size();
    const size_t step = std::max<size_t>(1, nset / 16);
    for (size_t i = 0; i < nset; i += step) {
        const Settlement& s = w.settlements[i];
        const u64 h = sh(wseed, s.id, 501);

        // 4a. Wilderness cave or ancient sanctum dungeon.
        {
            PoiSiteRow dung;
            dung.id = next_id();
            dung.kind = SR_DUNGEON;
            const u32 roll = (u32)(h % 5u);
            if (roll == 0) {
                dung.poi_code = POI_RUIN_SANCTUM;
                dung.origin = DO_SANCTUM;
                dung.dark = 1;
                dung.sanctity = -FXR(2, 10);
                dung.occupant_code = OCC_SECT_SANCTUM;
            } else if (roll == 1) {
                dung.poi_code = POI_RUINED_TOWER;
                dung.origin = DO_RUIN_KEEP;
                dung.occupant_code = OCC_RAIDER_HOLD;
            } else {
                dung.poi_code = POI_CAVE_MOUTH;
                dung.origin = DO_CAVE;
                dung.occupant_code = (roll == 2) ? OCC_BURROW_PACK : ((roll == 3) ? OCC_NEST : OCC_FLOODED_RUIN);
            }
            dung.depth_tier = clamp_depth(h >> 8, 1, 4);
            offset_vox(w, s.x, s.z, 340, 880, h >> 4, dung.x, dung.z);
            dung.since = -60 - (i64)((h >> 16) % 240u);
            dung.threat = FXR(35, 100) + (fx)(dung.depth_tier) * FXR(8, 100);
            dung.hoard_value = 1 + (i32)dung.depth_tier;
            dung.plan_seed = (u32)(sh(wseed, s.id, 502) & 0xFFFFFFFFu);
            dung.src_settlement = s.id;
            dung.src_tier = s.tier;
            dung.history.push_back({dung.since, SHC_MADE, EK_FOUNDED, OCC_NONE, 0, 0});
            fill_spatial(w, dung);
            all.push_back(std::move(dung));
        }

        // 4b. Wild lair (depth_tier 1..2).
        if ((h >> 20) % 2 == 0) {
            PoiSiteRow lair;
            lair.id = next_id();                 // (drawn also where it is not used: the other sites keep their ids)
            lair.kind = SR_LAIR;
            lair.poi_code = POI_WILD_LAIR;
            lair.depth_tier = clamp_depth(h >> 22, 1, 2);
            offset_vox(w, s.x, s.z, 420, 1100, h >> 24, lair.x, lair.z);
            lair.since = std::max<i64>(1, now_year - (i64)((h >> 28) % 40u));
            lair.threat = FXR(3, 10);
            lair.plan_seed = (u32)(sh(wseed, s.id, 503) & 0xFFFFFFFFu);
            lair.src_settlement = s.id;
            lair.history.push_back({lair.since, SHC_MADE, EK_MONSTER_RAID, OCC_NONE, 0, 0});
            fill_spatial(w, lair);
            if (!living_dens) all.push_back(std::move(lair));
        }

        // 4c. Ancient shrine (standing stones or wayshrine).
        if ((h >> 30) % 2 == 0) {
            PoiSiteRow shrn;
            shrn.id = next_id();
            shrn.kind = SR_SHRINE;
            shrn.poi_code = ((h >> 31) & 1u) ? POI_STANDING_STONES : POI_WAYSHRINE;
            offset_vox(w, s.x, s.z, 260, 760, h >> 33, shrn.x, shrn.z);
            shrn.since = -120 - (i64)((h >> 36) % 260u);
            shrn.sanctity = FXR(2, 10);
            shrn.plan_seed = (u32)(sh(wseed, s.id, 504) & 0xFFFFFFFFu);
            shrn.src_settlement = s.id;
            fill_spatial(w, shrn);
            all.push_back(std::move(shrn));
        }

        // 4d. Coastal landmark (shipwreck) when settlement sits near sea.
        if (!w.map.empty()) {
            const i32 cell = w.map.cell_of(s.x, s.z);
            if (cell_is_coast(w, cell % w.map.w, cell / w.map.w)) {
                PoiSiteRow wr;
                wr.id = next_id();
                wr.kind = SR_LANDMARK;
                wr.poi_code = POI_SHIPWRECK;
                offset_vox_coast(w, s.x, s.z, 180, 480, h >> 40, wr.x, wr.z);
                wr.since = std::max<i64>(1, now_year - (i64)((h >> 44) % 50u));
                wr.hoard_value = 1;
                wr.plan_seed = (u32)(sh(wseed, s.id, 505) & 0xFFFFFFFFu);
                wr.src_settlement = s.id;
                wr.history.push_back({wr.since, SHC_MADE, EK_SHIPWRECK, OCC_NONE, 0, 0});
                fill_spatial(w, wr);
                all.push_back(std::move(wr));
            }
        }
    }

    // Sort deterministically by id ascending.
    std::sort(all.begin(), all.end(), [](const PoiSiteRow& a, const PoiSiteRow& b) { return a.id < b.id; });

    if (kind_filter.empty()) return all;
    std::vector<PoiSiteRow> filtered;
    for (auto& r : all) {
        if (kind_filter == site_role_token(r.kind)) filtered.push_back(std::move(r));
    }
    return filtered;
}

std::vector<PoiEventRow> build_poi_events(const World& w) {
    std::vector<PoiEventRow> out;
    if (w.settlements.empty()) return out;
    for (const Event& e : w.events) {
        if (!is_poi_relevant_event(e.kind)) continue;
        EntityId place = resolve_event_place(w, e);
        if (!valid_settlement(w, place)) continue;
        const Settlement& s = w.settlement(place);
        PoiEventRow r;
        r.event_id = e.id;
        r.tick = e.tick;
        r.year = year_of(e.tick);
        r.event_kind = e.kind;
        r.place = place;
        r.x = s.x;
        r.z = s.z;
        r.realm = s.owner;
        r.p0 = e.payload[0];
        r.p1 = e.payload[1];
        if (!w.map.empty()) {
            const size_t cell = (size_t)w.map.cell_of(r.x, r.z);
            if (cell < w.map.biome.size()) r.biome_class = w.map.biome[cell];
            if (cell < w.map.rbiome.size()) r.rbiome = w.map.rbiome[cell];
        }
        out.push_back(r);
    }
    return out;
}

} // namespace chr
