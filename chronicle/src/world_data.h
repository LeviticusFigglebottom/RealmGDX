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
enum GovV2 : u8 { GOV_MONARCHY = 11, GOV_COUNCIL, GOV_THEOCRACY, GOV_FREE_CITY, GOV_CHIEFDOM };
struct WorldData {
    fx gov_w[5] = {};                // politics.government_mix weights (monarchy, council, theocracy, free_city, chiefdom)
    bool loaded = false;
    std::vector<BiomeDef> biomes;   // enabled surface, non-overlay biomes, sorted by id
};

// Reads <data_dir>/biomes/_index.json and every listed surface biome. Honours biomes.enabled and biomes.weights.
bool load_world_data(WorldData& d, const std::string& data_dir, const Knobs& k, std::string& err);
} // namespace chr
