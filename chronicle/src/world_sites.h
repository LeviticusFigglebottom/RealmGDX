// Worldgen / Cloud K & L pure read-only site & positioned-event views (docs/prod/worldgen/RECORDS.md §4).
// Pure functions of World state: NO RNG stream draws, NO state mutation, NO hash impact on classic or v2 worlds.
// Core code speaks only integer enums and core tokens; theme strings live in chronicle/theme/.
#pragma once
#include <string>
#include <vector>
#include "world.h"

namespace chr {

enum PoiCode : u16 {
    POI_NONE = 0,
    POI_RUIN_SEAT,
    POI_RUIN_SANCTUM,
    POI_BATTLEFIELD,
    POI_BURIAL_MOUND,
    POI_PLAGUE_PIT,
    POI_STANDING_STONES,
    POI_WILD_LAIR,
    POI_ABANDONED_MINE,
    POI_CAVE_MOUTH,
    POI_RUINED_TOWER,
    POI_WAYSHRINE,
    POI_OUTPOST_CAMP,
    POI_SHIPWRECK,
};

enum DungeonOrigin : u8 {
    DO_NONE = 0,
    DO_RUIN_KEEP,
    DO_MINE,
    DO_CAVE,
    DO_SANCTUM,
};

enum OccupantCode : u8 {
    OCC_NONE = 0,
    OCC_RAIDER_HOLD,
    OCC_SECT_SANCTUM,
    OCC_BURROW_PACK,
    OCC_NEST,
    OCC_FLOODED_RUIN,
};

enum SiteHistoryChange : u8 {
    SHC_MADE = 0,
    SHC_REOCCUPIED,
    SHC_CLEARED,
    SHC_DAMAGED,
};

struct PoiSiteHistory {
    i64 year = 0;
    u8 change = SHC_MADE;
    u16 event_kind = EK_NONE;
    u8 occupant_code = OCC_NONE;
    i32 count_val = 0;
    EntityId actor = 0;
};

struct PoiSiteRow {
    EntityId id = 0;
    TagId kind = SR_RUIN;
    u16 poi_code = POI_NONE;
    i32 x = 0, z = 0;
    u16 biome_class = 0;
    u16 rbiome = 255;              // index into World::wd.biomes, or 255 on classic/unmapped
    EntityId realm = 0;
    EntityId near = 0;
    i32 near_dm = 0;               // distance to nearest settlement in decimetres (0.1 m)
    i64 year = 0;
    i64 since = 0;
    fx threat = 0;
    u8 dark = 0;
    u8 occupant_code = OCC_NONE;
    i32 hoard_value = 0;
    fx sanctity = 0;
    u32 plan_seed = 0;
    u8 origin = DO_NONE;           // dungeon only
    u8 depth_tier = 0;             // dungeon & lair: 1..6
    // Source linkage (settlement or battle event)
    EntityId src_settlement = 0;
    EventId src_event = 0;
    EntityId src_sides[2] = {};
    i32 src_dead = 0;
    u8 src_tier = 0;
    std::vector<PoiSiteHistory> history;
};

struct PoiEventRow {
    EventId event_id = 0;
    Tick tick = 0;
    i64 year = 0;
    u16 event_kind = EK_NONE;
    EntityId place = 0;
    i32 x = 0, z = 0;
    EntityId realm = 0;
    u16 biome_class = 0;
    u16 rbiome = 255;
    i64 p0 = 0;
    i64 p1 = 0;
};

const char* site_history_change_token(u8 c);

// Build all non-settlement POI and dungeon sites as a pure read-only view over `w`.
// If `kind_filter` is non-empty, only rows with `site_role_token(kind) == kind_filter` are returned.
std::vector<PoiSiteRow> build_world_sites(const World& w, const std::string& kind_filter = "");

// Build positioned historical events relevant to POI placement / cause attribution (`poi_events`).
std::vector<PoiEventRow> build_poi_events(const World& w);

} // namespace chr
