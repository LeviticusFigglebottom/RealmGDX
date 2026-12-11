#pragma once
// M3 streaming foundation, engine-independent core (namespace sm). No godot-cpp: the Godot class TerrainStreamer
// (../terrain_streamer.*) wraps it, and gdx/tests/stream_tests.cpp builds native tests against the same code.
//
//  - WorldMap: a small seeded map (16 m cells) with temperature, rainfall, elevation and blurred biome weights
//    chosen from data/biomes placement ranges.
//  - MapTerrain: a vw::TerrainFn over the map. Pure: a section depends only on (map, prefabs, section coords).
//    Height = bilinear over a 4-voxel lattice of the biome-blended height + a small bump; strata, cover and flora
//    (oak/birch/pine/bush/fern/boulder/stump) from the biome data. Flora and prefabs that cross section borders are
//    evaluated per section from anchors whose box overlaps it (the HeightfieldTerrain walls rule).
//  - LOD tiles: 1/4 m voxels (4x4x4 full voxels) over a column (64^2 voxels) or a chunk (4x4 columns). The ground
//    top of an LOD cell is ceil4(max ground over the cell's footprint grown by one voxel), so an LOD cell is never
//    lower than any full-res column it touches. With a downward skirt on every tile edge this makes the LOD /
//    full-res seam crack-free by construction (docs/STREAMING.md section 3).
//  - Far tiles: a 2 m heightfield whose vertices are a lower bound of the ground (min over the neighbourhood minus a
//    margin), drawn under everything out to the far radius, so it can never poke through nearer geometry.
//  - PrefabStamp: immutable voxel blocks stamped by MapTerrain (the prefab cache stub's realisation path).
#include "../world/vw_core.h"
#include <array>
#include <atomic>
#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

namespace sm {

using vw::SEC;
constexpr int LAT = 4;          // height lattice step (voxels)
constexpr int LODS = 4;         // LOD voxel = 4 full voxels (1/4 m at 1/16 m voxels)
constexpr int ANCHOR = 64;      // flora anchor cell (voxels)
constexpr int FLORA_REACH = 60; // max horizontal reach of a flora shape from its anchor point (voxels)

struct FloraDef {
	enum Op : uint8_t { NONE = 0, OAK, BIRCH, PINE, BUSH, FERN, BOULDER, STUMP };
	Op op = NONE;
	float density_per_ha = 0.0f;
	float slope_max = 1.0f;          // rise per run (lattice slope); above it the anchor is skipped
	float scale_lo = 1.0f, scale_hi = 1.0f;
	uint16_t trunk = 0, trunk_n = 1, leaf = 0, leaf_n = 1;
};
struct CoverDef { uint16_t mat = 0, n = 1; float density = 0.0f; int max_h = 2; };

struct BiomeProfile {
	std::string id;
	// placement (data/biomes placement): ranges used to score a map cell
	float temp_lo = 0, temp_hi = 20, rain_lo = 0, rain_hi = 1, elev_lo = 0, elev_hi = 1000, weight = 1;
	// terrain (data/biomes terrain), map metres
	float base_m = 20, relief_m = 20, roughness = 0.5f, warp = 0.0f, ridge = 0.0f;
	int octaves = 4;
	// strata: top (1 voxel), sub down to sub_depth, deep down to deep_depth, then stone (uniform)
	uint16_t top = 1, top_n = 1, sub = 2, sub_n = 1, deep = 3, deep_n = 1, stone = 3, cliff = 3, cliff_n = 1;
	int sub_depth = 13, deep_depth = 96;  // voxels below the top
	std::vector<CoverDef> cover;
	std::vector<FloraDef> flora;
	float far_rgb[3] = { 0.3f, 0.45f, 0.2f };  // far-field colour (linear), from the top material
};

struct MapParams {
	uint32_t seed = 1;
	int size = 256;            // cells per side (256 x 16 m = 4 km)
	int cell = 256;            // voxels per cell (16 m at 1/16 m)
	int blur = 3;              // biome weight blur radius (cells)
	float vscale = 0.7f;       // voxels per map metre (vertical compression into the streamed height)
	int y0 = 40;               // voxel y of map elevation 0
	int height = 512;          // streamed world height (voxels); trees are clipped below it
	float flora_mult = 1.0f;   // multiplies every data density_per_ha
	float cover_mult = 1.0f;   // multiplies every ground_cover density
};

class WorldMap {
public:
	MapParams p;
	std::vector<BiomeProfile> biomes;
	int nb = 0;
	int org_x = 0, org_z = 0;              // voxel coords of the map's (0,0) corner (map centred on the origin)
	std::vector<float> temp, rain, elev;   // per cell
	std::vector<uint8_t> pick;             // per cell, argmax biome before blur
	std::vector<float> wts;                // per cell * nb, blurred weights (sum 1)
	std::vector<int> bseed;                // per biome noise seed

	void build();                          // deterministic in (p, biomes)
	uint64_t hash() const;                 // FNV over every field (golden / determinism tests)
	// bilinear biome weights at a voxel position (cell centres)
	void weights_at(float vx, float vz, float *w) const;
	// smooth (lattice-level) height in voxels at a voxel position, no bump, not rounded
	float height_f(float vx, float vz) const;
	int biome_at(int vx, int vz) const;    // argmax of weights_at
	int cell_biome(int cx, int cz) const { return pick[(size_t)clampi(cz, 0, p.size - 1) * p.size + clampi(cx, 0, p.size - 1)]; }
	static int clampi(int v, int a, int b) { return v < a ? a : (v > b ? b : v); }
private:
	float shape(int b, float xm, float zm) const;
};

// Immutable voxel block stamped by MapTerrain (air voxels in the block do not overwrite).
struct PrefabStamp {
	int ox = 0, oy = 0, oz = 0, nx = 0, ny = 0, nz = 0;
	std::vector<uint16_t> v;  // index x + nx * (z + nz * y)
	std::string key;
};

// Per-section timing sample (worker thread index, milliseconds).
struct TimeSample { float ms; int thread; };
int thread_index();  // small stable index per OS thread (first use order)

class MapTerrain : public vw::TerrainFn {
public:
	explicit MapTerrain(std::shared_ptr<const WorldMap> m);
	std::shared_ptr<const WorldMap> map;
	std::shared_ptr<const std::vector<PrefabStamp>> prefabs;  // replaced wholesale (copy on write), never mutated
	const uint64_t uid;  // cache key (thread-local column caches)

	// ---- the TerrainFn
	void generate(int sx, int sy, int sz, uint16_t *out) const override;

	// ---- pure column queries (same math as generate)
	int ground(int gx, int gz) const;           // y of the top solid ground voxel
	int column_biome(int gx, int gz) const;     // dithered biome pick used for materials
	float lattice(int lx, int lz) const { return map->height_f((float)(lx * LAT), (float)(lz * LAT)); }

	// Column block: ground heights for [x0, x0+nx) x [z0, z0+nz) (any size), plus biome pick and cliff flag.
	struct Block {
		int x0 = 0, z0 = 0, nx = 0, nz = 0, hmin = 0, hmax = 0;
		std::vector<int16_t> h;
		std::vector<uint8_t> b, cliff;
		int at(int gx, int gz) const { return h[(size_t)(gz - z0) * nx + (gx - x0)]; }
	};
	void block(int x0, int z0, int nx, int nz, Block &B, bool mats = true) const;

	// ---- flora anchors
	struct Plant {
		FloraDef::Op op = FloraDef::NONE;
		int x = 0, y = 0, z = 0;      // base point (ground top + 1)
		float s = 1.0f;
		uint16_t trunk = 0, trunk_n = 1, leaf = 0, leaf_n = 1;
		int bx0, by0, bz0, bx1, by1, bz1;  // bounding box (half-open)
		uint32_t h;                   // hash for shape details
	};
	bool plant_at(int ax, int az, Plant &P) const;
	// material of a plant at voxel (x,y,z), 0 = not part of it
	uint16_t plant_voxel(const Plant &P, int x, int y, int z, bool *hard = nullptr) const;  // hard: trunk/stone (overwrites)
	// Stamp plants and prefabs into a grid: cell (i,j,k) samples voxel (ox + i*s + off, oy + j*s + off, oz + k*s + off).
	// out index i + nx * (k + nz * j). Only writes where the shape is present (trunks / stone over leaves, as generate).
	void stamp_flora(int ox, int oy, int oz, int s, int off, int nx, int ny, int nz, uint16_t *out) const;

	// ---- timing (generate calls)
	mutable std::mutex tm;
	mutable std::vector<TimeSample> gen_times;
	bool record_times = true;
	bool flora = true;          // tests: off gives the bare ground + cover layer
	int plants_skipped_unsupported = 0;
private:
	void stamp_prefabs(int ox, int oy, int oz, int s, int off, int nx, int ny, int nz, uint16_t *out) const;
};

// ---------------------------------------------------------------- LOD tiles (1/4 m voxels)
struct LodMesh {
	vw::MeshBuf m;            // one surface (vertex layout as vw::MeshBuf: pos, nrm, col(rgb*ao, sky), uv(sway, surface), uv2)
	std::vector<float> skirt; // per edge cell: (edge, cell, top_lo, bottom) records for the seam test (voxels)
	int cx0 = 0, cz0 = 0, ncx = 0, ncz = 0;   // LOD cell range
	int cells_solid = 0;
};
// Columns per LOD tile: n = 1 (one 64^2 column, 16x16 cells) or 4 (a 4x4-column chunk, 64x64 cells).
// sx, sz: the tile's first section column. Pure: depends only on the terrain.
void build_lod_tile(const MapTerrain &T, const vw::Material *mats, const vw::MeshParams &mp, int sx, int sz, int ncol, bool skirts, LodMesh &out);
// LOD ground top (exclusive, voxels, multiple of 4) for the LOD cell column whose first voxel is (gx, gz).
int lod_top(const MapTerrain &T, int gx, int gz);

// ---------------------------------------------------------------- far tiles (heightfield under everything)
struct FarParams { int tile = 2048; int cell = 32; int sample = 16; int margin = 24; };
struct FarMesh { vw::MeshBuf m; int tx = 0, tz = 0; std::vector<float> h; int n = 0; };  // h: (n+1)^2 vertex heights (voxels)
void build_far_tile(const MapTerrain &T, const FarParams &fp, const vw::MeshParams &mp, int tx, int tz, FarMesh &out);

// ---------------------------------------------------------------- seam check
// Numeric edge check for an LOD column tile (sx, sz) whose edges in edge_mask (bit e: 0 +x, 1 -x, 2 +z, 3 -z) border
// full-res columns: on every voxel row along the plane, faces of the tile's mesh facing out of it must cover
// [hN, b), hN = full-res ground top across the plane, b = the tile's LOD top (b >= hN is checked too). Reads the
// tile's actual mesh buffers. Returns the number of uncovered rows; rows / gap_vox accumulate.
int64_t seam_check_tile(const MapTerrain &T, const vw::Material *mats, int sx, int sz, int edge_mask, bool skirts, int64_t &rows, int64_t &gap_vox);

// ---------------------------------------------------------------- helpers
// Collision solidity of ground cover (round 2): every biome's cover material that is not also a ground (top, sub,
// deep, stone, cliff) or flora (trunk, leaf) material gets solid_tab 0, or (cover_collides) its default
// sway <= 0 solidity back. Cover is decorative and at most 3 voxels tall; a solid 1-voxel moss carpet made a
// section's collision ~7x more triangles. Affects collision only (meshes, sky and generation do not read solid_tab).
// pinned (optional, 65536): ids that are never made non-solid (vw::World::mat_pinned: volume palette materials).
void set_cover_collision(const WorldMap &map, const vw::Material *mats, uint8_t *solid_tab, bool cover_collides,
		const uint8_t *pinned = nullptr);
uint64_t fnv(const void *p, size_t n, uint64_t h = 1469598103934665603ull);
uint32_t mix32(uint32_t a, uint32_t b, uint32_t c);

}  // namespace sm
