// M3 Sites and Buildings: the SiteDescriptor that content stamps a settlement from (SIM_CONTRACT §1.2 Sites,
// §6.5, §6.9, §17.2 `site_descriptor`; GAME_PLAN §4.11, M3). The descriptor is a read-only view over saved
// state (Settlement, Site, Building rows and the Event log); it is never saved and never hashed.
// Tokens are core tokens (STRUCTURES type ids, §14.2 roles); display nouns stay in the theme.
#pragma once
#include <string>
#include <vector>
#include "world.h"

namespace chr {
// Plot grid: one Map cell (16 m) per plot, filled in a square spiral around the green, skipping the road
// corridors toward each route neighbour and any plot whose lot would overlap a lot already laid out (its own
// or a neighbouring settlement's). Each new building takes the next free plot (slot 0 = the green).
constexpr i32 PLOT_VOX = 256;

struct SiteRoad { EntityId to = 0; i32 from[2] = {}; i32 end[2] = {}; };
struct SiteDescriptor {
    EntityId settlement = 0, site = 0;
    Tick tick = 0;                       // when the descriptor was taken
    u32 name_seed = 0;
    u8 tier = 0;
    TagId founding_reason = 0;
    Tick founded = 0;
    CultureId culture = 0; TagId faith = 0; EntityId owner = 0;
    u16 biome = 0;                       // core biome class
    u8 wealth_tier = 0;                  // 0 poor, 1 modest, 2 comfortable, 3 rich (from prosperity)
    fx prosperity = 0;
    u32 population = 0, households = 0;
    u16 ruined = 0; u8 fire_active = 0;
    const Site* row = nullptr;
    std::vector<SiteRoad> roads;
    std::vector<const Building*> buildings;   // ascending slot
};
// Host words (theme side) the core does not own: the settlement's name and the registry biome id.
struct SiteText { std::string name, biome; };

bool site_descriptor(const World& w, EntityId settlement, SiteDescriptor& out);
// One-line canonical JSON (schema "realm-site-descriptor/1"): integers only, keys in a fixed order, so the
// CLI and the GDExtension print byte-identical text for the same world.
std::string site_descriptor_json(const World& w, const SiteDescriptor& d, const SiteText& text);
std::string site_plan_json(const World& w, const SiteDescriptor& d);   // site_plan.cpp (v2 worlds; "null" otherwise)
u32 building_plan_seed(const World& w, const Building& b);
// Invariants of the Building table (tests): every living household has exactly one standing-or-ruined dwelling
// it owns in its own settlement, no building is owned by a household that is gone or elsewhere, slots are
// 0..n-1 per settlement, and no two lots of a settlement share a plot. Returns the number of violations.
u64 site_invariant_violations(const World& w);
// Pairs of building lots that overlap, across all settlements (part of site_invariant_violations; 0 when the plot
// spiral works: a plot covered by any existing lot, a neighbour's included, is skipped).
u64 lot_overlaps(const World& w);

// Core token text.
const char* building_type_token(TagId t);       // "cottage" ...
u8 building_role_of(TagId t);                   // BuildingRole
const char* building_role_token(u8 r);          // "dwelling" ...
const char* building_change_token(u8 c);        // "founded" ...
const char* site_role_token(TagId k);           // "settlement" ...
const char* tier_token(u8 tier);                // "hamlet" ... "metropolis"
const char* founding_reason_token(TagId r);     // "found.fields" ...
const char* biome_class_token(u16 b);           // "meadow" ...
const char* event_kind_token(u16 k);            // "tier_change" ... (M1 kinds; "ek.<n>" style fallback is the caller's)
} // namespace chr
