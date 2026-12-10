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

void generate_map_terrain(World& w);        // height, moisture, biome
void assign_map_provinces(World& w);        // nearest settlement + province per cell (after provinces exist)
} // namespace chr
