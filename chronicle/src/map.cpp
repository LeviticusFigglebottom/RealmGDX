// Map generation (WG_Height, WG_Climate, WG_Biomes, WG_Resources). Integer value noise on lattices
// drawn from the counter RNG with entity 0 and key = lattice index (§4.4 worldgen rule).
#include <algorithm>
#include "map.h"
#include "world.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }

// One octave of value noise: lattice of fx [0,1) values every `step` cells, bilinear.
struct Octave {
    i32 step = 1, lw = 0, lh = 0;
    std::vector<fx> v;
    void build(const World& w, Stream s, u32 field, i32 cells_w, i32 cells_h, i32 step_) {
        step = step_; lw = cells_w / step + 2; lh = cells_h / step + 2;
        v.resize((size_t)lw * lh);
        for (i32 j = 0; j < lh; ++j)
            for (i32 i = 0; i < lw; ++i) {
                u64 key = ((u64)field << 48) ^ ((u64)(u32)step << 40) ^ ((u64)(u32)j << 20) ^ (u64)(u32)i;
                v[(size_t)j * lw + i] = (fx)(rng(w.R, 0, s, key, 0) >> 48);
            }
    }
    fx at(i32 cx, i32 cz) const {
        i32 ix = cx / step, iz = cz / step;
        fx tx = FXR(cx % step, step), tz = FXR(cz % step, step);
        fx a = v[(size_t)iz * lw + ix], b = v[(size_t)iz * lw + ix + 1];
        fx c = v[(size_t)(iz + 1) * lw + ix], d = v[(size_t)(iz + 1) * lw + ix + 1];
        return fx_lerp(fx_lerp(a, b, tx), fx_lerp(c, d, tx), tz);
    }
};
struct Fbm {
    Octave o[4];
    void build(const World& w, Stream s, u32 field, i32 cw, i32 ch, i32 base_step) {
        for (int k = 0; k < 4; ++k) o[k].build(w, s, field, cw, ch, std::max(1, base_step >> k));
    }
    fx at(i32 cx, i32 cz) const {                       // weights 8:4:2:1 / 15
        i64 s = (i64)o[0].at(cx, cz) * 8 + (i64)o[1].at(cx, cz) * 4 + (i64)o[2].at(cx, cz) * 2 + o[3].at(cx, cz);
        return (fx)(s / 15);
    }
};
} // namespace

void generate_map_terrain(World& w) {
    if (w.P.gen_v2) { generate_map_v2(w); return; }
    Map& m = w.map;
    const Params& P = w.P;
    m.cell_vox = 256;
    while ((P.world_edge_vox + m.cell_vox - 1) / m.cell_vox > 2048) m.cell_vox *= 2;   // > 32 km: coarser cells
    m.w = m.h = (P.world_edge_vox + m.cell_vox - 1) / m.cell_vox;
    const size_t N = (size_t)m.w * m.h;
    m.height.assign(N, 0); m.moisture.assign(N, 0); m.biome.assign(N, 0);
    // Lattice spacing ~1.5 km for the first octave, in cells.
    i32 base = std::max(4, (i32)(24000 / m.cell_vox));
    Fbm hn, mn;
    hn.build(w, Stream::WG_Height, 1, m.w, m.h, base);
    mn.build(w, Stream::WG_Climate, 2, m.w, m.h, base);
    fx contrast = fx_add(F(6, 10), fx_mul(F(4, 10), P.mountainousness));
    for (i32 z = 0; z < m.h; ++z)
        for (i32 x = 0; x < m.w; ++x) {
            fx hv = fx_add(F(1, 2), fx_mul(fx_sub(hn.at(x, z), F(1, 2)), fx_mul(contrast, F(17, 10))));
            // Landmass: where the sea is (world.landmass).
            fx fxp = FXR(x, m.w), fzp = FXR(z, m.h);
            if (P.landmass == "coastline") {
                if (fxp < F(3, 10)) hv = fx_sub(hv, fx_mul(F(6, 10), fx_sub(FX_ONE, fx_div(fxp, F(3, 10)))));
            } else if (P.landmass == "continent" || P.landmass == "island") {
                fx e = fx_min(fx_min(fxp, fx_sub(FX_ONE, fxp)), fx_min(fzp, fx_sub(FX_ONE, fzp)));
                fx band = P.landmass == "island" ? F(35, 100) : F(15, 100);
                if (e < band) hv = fx_sub(hv, fx_mul(F(6, 10), fx_sub(FX_ONE, fx_div(e, band))));
            }
            hv = fx_clamp(hv, 0, FX_ONE - 1);
            fx mv = fx_clamp(fx_add(F(1, 2), fx_mul(fx_sub(mn.at(x, z), F(1, 2)), fx_mul(P.rainfall, F(18, 10)))), 0, FX_ONE - 1);
            size_t i = (size_t)z * m.w + x;
            m.height[i] = (u8)(hv >> 8); m.moisture[i] = (u8)(mv >> 8);
            u8 b;
            if (hv < P.sea_level) b = BC_WATER;
            else if (hv > F(76, 100)) b = BC_MOUNTAIN;
            else if (hv > F(63, 100)) b = BC_UPLAND;
            else if (mv > F(66, 100) && hv < fx_add(P.sea_level, F(14, 100))) b = BC_WETLAND;
            else if (mv > F(53, 100)) b = BC_FOREST;
            else b = BC_MEADOW;
            m.biome[i] = b;
        }
}

void cell_resources(const World& w, i32 cx, i32 cz, fx out[NUM_RES]) {
    const Map& m = w.map;
    cx = std::clamp(cx, 0, m.w - 1); cz = std::clamp(cz, 0, m.h - 1);
    size_t i = (size_t)cz * m.w + cx;
    u8 b = m.biome[i];
    //                        water   meadow     forest     upland     mountain   wetland
    static const fx fert[]  = {0, F(10, 10), F(4, 10),  F(3, 10),  F(5, 100), F(6, 10)};
    static const fx past[]  = {0, F(7, 10),  F(3, 10),  F(8, 10),  F(2, 10),  F(6, 10)};
    static const fx fore[]  = {0, F(25, 100), F(12, 10), F(6, 10),  F(1, 10),  F(4, 10)};
    static const fx ston[]  = {0, F(25, 100), F(3, 10),  F(9, 10),  F(12, 10), F(1, 10)};
    // Local variation from the moisture byte (deterministic, no extra draw).
    fx var = fx_add(F(7, 10), FXR(m.moisture[i], 425));
    out[RES_FERTILITY] = fx_mul(fx_mul(fert[b], var), w.P.resource_richness);
    out[RES_PASTURE] = fx_mul(past[b], w.P.resource_richness);
    out[RES_FOREST] = fx_mul(fx_mul(fore[b], var), w.P.resource_richness);
    out[RES_STONE] = fx_mul(ston[b], w.P.resource_richness);
    // Ore: high ground scaled by a lode lattice (WG_Resources, 2 km cells).
    i32 lode_cells = std::max(1, (i32)(32000 / m.cell_vox));
    u64 key = ((u64)3 << 48) ^ ((u64)(u32)(cz / lode_cells) << 20) ^ (u64)(u32)(cx / lode_cells);
    fx lode = (fx)(rng(w.R, 0, Stream::WG_Resources, key, 0) >> 48);
    fx hi = fx_max(0, fx_sub(FXR(m.height[i], 255), F(5, 10)));
    out[RES_ORE] = fx_mul(fx_mul(fx_max(0, fx_sub(lode, F(35, 100))), fx_add(F(3, 10), fx_mul(hi, fx_from_int(6)))), w.P.resource_richness);
    out[RES_WATER] = b == BC_WATER ? FX_ONE : 0;
    if (!m.water.empty()) {                              // v2: the registry biome's habitability; rivers are water
        u8 rb = m.rbiome[i];
        if (rb < w.wd.biomes.size()) {
            fx hab = fx_add(FXR(2, 10), fx_mul(FXR(8, 10), w.wd.biomes[rb].hab));
            out[RES_FERTILITY] = fx_mul(out[RES_FERTILITY], hab);
            out[RES_PASTURE] = fx_mul(out[RES_PASTURE], hab);
        }
        if (m.water[i] != 0) out[RES_WATER] = FX_ONE;
    }
}

void assign_map_provinces(World& w) {
    Map& m = w.map;
    const size_t N = (size_t)m.w * m.h;
    m.nearest.assign(N, 0xFFFF); m.province.assign(N, 0);
    std::vector<u32> q; q.reserve(N);
    for (size_t s = 0; s < w.settlements.size(); ++s) {
        u32 c = (u32)m.cell_of(w.settlements[s].x, w.settlements[s].z);
        if (m.nearest[c] == 0xFFFF) { m.nearest[c] = (u16)s; q.push_back(c); }
    }
    for (size_t qi = 0; qi < q.size(); ++qi) {             // multi-source BFS, 4-neighbour
        u32 c = q[qi]; i32 x = (i32)(c % (u32)m.w), z = (i32)(c / (u32)m.w);
        const i32 dx[4] = {1, -1, 0, 0}, dz[4] = {0, 0, 1, -1};
        for (int k = 0; k < 4; ++k) {
            i32 nx = x + dx[k], nz = z + dz[k];
            if (nx < 0 || nz < 0 || nx >= m.w || nz >= m.h) continue;
            u32 n = (u32)(nz * m.w + nx);
            if (m.nearest[n] != 0xFFFF) continue;
            m.nearest[n] = m.nearest[c]; q.push_back(n);
        }
    }
    for (size_t i = 0; i < N; ++i)
        m.province[i] = (u16)id_index(w.settlements[m.nearest[i]].province);
    // Dominant biome per province (land only).
    std::vector<std::vector<u32>> cnt(w.provinces.size(), std::vector<u32>(BC_COUNT, 0));
    for (size_t i = 0; i < N; ++i) if (m.biome[i] != BC_WATER) cnt[m.province[i]][m.biome[i]]++;
    for (size_t p = 0; p < w.provinces.size(); ++p) {
        u8 best = BC_MEADOW;
        for (u8 b = 1; b < BC_COUNT; ++b) if (cnt[p][b] > cnt[p][best]) best = b;
        w.provinces[p].biome = best;
    }
}
} // namespace chr
