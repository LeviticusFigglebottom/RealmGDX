// Map tier (SIM_CONTRACT §1.2): the worldgen grid. 16 m cells (256 voxels) with height, moisture,
// biome class, the nearest settlement and the province id. Regenerated from seed + knobs (not saved,
// not hashed while it is immutable). Party home province (§8.1) is an O(1) lookup here.
#pragma once
#include <vector>
#include "core_tokens.h"
#include "fixed.h"
#include "rng.h"

namespace chr {
struct World;

struct Map {
    i32 w = 0, h = 0;                  // cells
    i32 cell_vox = 256;                // voxels per cell (16 m); coarser only above 32 km (documented)
    std::vector<u8> height;            // 0..255 (sea level = P.sea_level * 255)
    std::vector<u8> moisture;          // 0..255
    std::vector<u8> biome;             // BiomeClass
    std::vector<u16> nearest;          // settlement index (BFS over cells, ties by settlement index)
    std::vector<u16> province;         // province index (0-based)
    // v2 layers (world.generator = v2; empty on classic worlds).
    std::vector<fx> elev;              // ground height in metres above sea (fx), negative under water
    std::vector<fx> temp;              // mean annual temperature, degrees C (fx), after lapse
    std::vector<fx> rain;              // rainfall 0..1 (fx)
    std::vector<u32> flow;             // catchment in cells (rain-weighted, whole cells)
    std::vector<u8> water;             // 0 land, 1 sea, 2 lake, 3 river
    std::vector<u8> rbiome;            // index into World::wd.biomes (255 = water)
    std::vector<u16> coast_d;          // cells to the nearest sea cell (capped)
    std::vector<u8> road;              // road rank by caravan use: 0 none, 1 track, 2 road, 3 highway (genesis view)
    u32 river_min_flow = 0;            // flow at which a cell is a river
    u8 wind = 0;                       // prevailing wind: 0 from west, 1 from north, 2 from east, 3 from south

    bool empty() const { return w == 0; }
    i32 cell_of(i32 x_vox, i32 z_vox) const {
        i32 cx = x_vox / cell_vox, cz = z_vox / cell_vox;
        cx = cx < 0 ? 0 : (cx >= w ? w - 1 : cx);
        cz = cz < 0 ? 0 : (cz >= h ? h - 1 : cz);
        return cz * w + cx;
    }
    u16 province_at(i32 x_vox, i32 z_vox) const { return province[(size_t)cell_of(x_vox, z_vox)]; }
};

// Resource fields of one cell (fx, about 0..1.5): fertility, pasture (incl. fish), forest, stone, ore.
enum Resource : u8 { RES_FERTILITY = 0, RES_PASTURE, RES_FOREST, RES_STONE, RES_ORE, RES_WATER, NUM_RES };
void cell_resources(const World& w, i32 cx, i32 cz, fx out[NUM_RES]);

void generate_map_terrain(World& w);        // height, moisture, biome (dispatches to v2 when P.gen_v2)
void generate_map_v2(World& w);             // map_v2.cpp
void generate_roads_v2(World& w);           // map_v2.cpp: the `road` layer from routes and caravans (no draws)
void assign_map_provinces(World& w);        // nearest settlement + province per cell (after provinces exist)
} // namespace chr
