// Host data for the v2 world generator (`world.generator = v2`, worldgen lane): the biome registry's placement
// envelopes, read from data/biomes/*.json next to the schema. Registry ids are data, never literals in src/;
// the core keeps them only to hand them back to the host (descriptor, map layers).
#pragma once
#include <string>
#include <vector>
#include "core_tokens.h"
#include "fixed.h"

namespace chr {
class Knobs;

enum BiomeNeed : u8 { BN_ANY = 0, BN_PREFER = 1, BN_REQUIRED = 2 };

struct BiomeDef {
    std::string id;                 // registry id (data)
    std::string family;             // registry family (data)
    u8 cls = 1;                     // BiomeClass the World tier economy reads (resources, animals)
    fx t_lo = 0, t_hi = 0;          // temperature_c envelope (fx degrees C)
    fx r_lo = 0, r_hi = FX_ONE;     // rainfall envelope (0..1)
    i32 e_lo = 0, e_hi = 9000;      // elevation_m envelope (whole metres)
    u8 coast = BN_ANY, river = BN_ANY;
    fx weight = FX_ONE;             // default_weight x biomes.weights
    fx hab = FX_ONE / 2;            // habitability
    u8 max_tier = 4;                // settlement.max_tier of the biome (0 hamlet .. 4 metropolis)
    fx min_patch_km2 = FX_ONE / 2;
    fx slope_max = fx_from_int(3);  // placement.slope_max (rise over run)
};

// v2 governments (Faction.government): classic uses 1 (major) / 2 (minor) / 3 (colony); v2 uses 11..15 in the
// order of politics.government_mix's domain.
// One settlement kind of data/structures/settlements.json (structure lists kept as their data text; the site plan,
// site_plan.cpp, reads them: "a|b" alternatives, "x2"/"x2+"/"x N" counts, "?" maybe, "(GOV)"/"(threat)" conditions).
struct KindDef {
    std::string id;
    u8 tier_lo = 0, tier_hi = 4;
    std::vector<std::string> required, typical, optional, districts;
    std::vector<std::pair<std::string, u32>> layout;   // layout id, weight
    std::string walls;
    u32 hh_lo = 0, hh_hi = 0;
};
// One people culture of data/cultures (v2 genesis): `index` is its CultureId, the place of its id in the sorted
// list of every registry culture (SIM_CONTRACT 14.3, as the host maps a CultureId back to an id).
struct CultureDef {
    std::string id;
    u16 index = 0;
    fx weight = FX_ONE;                                     // seeding.default_weight x culture.weights
    std::vector<std::pair<std::string, fx>> homeland;       // seeding.homeland_biomes
    std::vector<std::pair<std::string, fx>> tolerated;      // seeding.tolerated_families
    std::vector<std::string> avoid;                         // seeding.avoid_families
    i8 means[8] = {};                                       // trait_means
};
// Where a culture of this world began (v2): its homeland centre and the biome region round it.
struct CultureHome { i32 x = 0, z = 0; u16 culture = 0; u8 biome = 255; };
enum GovV2 : u8 { GOV_MONARCHY = 11, GOV_COUNCIL, GOV_THEOCRACY, GOV_FREE_CITY, GOV_CHIEFDOM };
struct WorldData {
    std::vector<KindDef> kinds;      // data/structures/settlements.json kinds (v2 site plans), data order
    std::vector<std::string> structure_types;   // data/themes/fantasy/structures/types.json ids, sorted
    fx gov_w[5] = {};                // politics.government_mix weights (monarchy, council, theocracy, free_city, chiefdom)
    bool loaded = false;
    std::vector<BiomeDef> biomes;   // enabled surface, non-overlay biomes, sorted by id
    std::vector<CultureDef> cultures;   // enabled people cultures, sorted by id (empty: the classic culture seeding)
    std::vector<CultureHome> homes;     // filled by v2 genesis, one per culture slot
};

// Reads <data_dir>/biomes/_index.json and every listed surface biome. Honours biomes.enabled and biomes.weights.
bool load_world_data(WorldData& d, const std::string& data_dir, const Knobs& k, std::string& err);
} // namespace chr
