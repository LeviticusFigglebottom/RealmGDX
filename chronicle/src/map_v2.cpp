// Map v2 (world.generator = v2, worldgen lane; GAME_PLAN 4.1): the landmass shaped from the seed (coast on any
// side, a continent, an island, an archipelago or inland lakes), domain-warped height with ridged ranges and
// valleys, rivers by flow accumulation over a priority-flood fill, lakes in the basins it fills, temperature from
// the climate knobs and altitude, rainfall with coasts, uplift and rain shadow, and registry biomes chosen by
// their climate envelopes (data/biomes, loaded into World::wd). Fixed point only; every draw is a lattice value
// rng(seed, 0, WG_*, key) (SIM_CONTRACT 4.4 worldgen rule). Classic worlds never run this file.
#include <algorithm>
#include <queue>
#include <tuple>
#include "map.h"
#include "world.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }

fx smooth01(fx e0, fx e1, fx x) {
    if (e1 <= e0) return x >= e1 ? FX_ONE : 0;
    fx t = fx_clamp(fx_div(fx_sub(x, e0), fx_sub(e1, e0)), 0, FX_ONE);
    return fx_mul(fx_mul(t, t), fx_sub(fx_from_int(3), fx_mul(fx_from_int(2), t)));
}
fx fabs_fx(fx v) { return v < 0 ? -v : v; }

// One octave of lattice value noise (values fx in [0,1)), bilinear with a smoothstep weight.
struct Lattice {
    i32 step = 1, lw = 0, lh = 0;
    std::vector<fx> v;
    void build(const World& w, Stream s, u32 field, i32 cw, i32 ch, i32 step_) {
        step = std::max(1, step_); lw = cw / step + 3; lh = ch / step + 3;
        v.resize((size_t)lw * lh);
        for (i32 j = 0; j < lh; ++j)
            for (i32 i = 0; i < lw; ++i) {
                u64 key = ((u64)field << 48) ^ ((u64)(u32)step << 36) ^ ((u64)(u32)j << 18) ^ (u64)(u32)i;
                v[(size_t)j * lw + i] = (fx)(rng(w.R, 0, s, key, 0) >> 48);
            }
    }
    fx at(i32 cx, i32 cz) const {
        cx = std::max(0, cx); cz = std::max(0, cz);
        i32 ix = std::min(cx / step, lw - 2), iz = std::min(cz / step, lh - 2);
        fx tx = FXR(cx % step, step), tz = FXR(cz % step, step);
        tx = fx_mul(fx_mul(tx, tx), fx_sub(fx_from_int(3), fx_mul(fx_from_int(2), tx)));
        tz = fx_mul(fx_mul(tz, tz), fx_sub(fx_from_int(3), fx_mul(fx_from_int(2), tz)));
        fx a = v[(size_t)iz * lw + ix], b = v[(size_t)iz * lw + ix + 1];
        fx c = v[(size_t)(iz + 1) * lw + ix], d = v[(size_t)(iz + 1) * lw + ix + 1];
        return fx_lerp(fx_lerp(a, b, tx), fx_lerp(c, d, tx), tz);
    }
    // At a sub-cell position (fx cells): warped samples move smoothly instead of in whole-cell steps.
    fx at_fx(fx px, fx pz) const {
        px = fx_max(0, px); pz = fx_max(0, pz);
        const i32 cx = fx_floor(px), cz = fx_floor(pz);
        i32 ix = std::min(cx / step, lw - 2), iz = std::min(cz / step, lh - 2);
        fx tx = fx_min(FX_ONE, (fx)((((i64)(cx - ix * step) << 16) + (px & 0xFFFF)) / step));
        fx tz = fx_min(FX_ONE, (fx)((((i64)(cz - iz * step) << 16) + (pz & 0xFFFF)) / step));
        tx = fx_mul(fx_mul(tx, tx), fx_sub(fx_from_int(3), fx_mul(fx_from_int(2), tx)));
        tz = fx_mul(fx_mul(tz, tz), fx_sub(fx_from_int(3), fx_mul(fx_from_int(2), tz)));
        fx a = v[(size_t)iz * lw + ix], b = v[(size_t)iz * lw + ix + 1];
        fx c = v[(size_t)(iz + 1) * lw + ix], d = v[(size_t)(iz + 1) * lw + ix + 1];
        return fx_lerp(fx_lerp(a, b, tx), fx_lerp(c, d, tx), tz);
    }
};
// n octaves, halving step, weights 2^(n-1) .. 1.
struct Noise {
    std::vector<Lattice> o;
    void build(const World& w, Stream s, u32 field, i32 cw, i32 ch, i32 base, int n) {
        o.resize((size_t)n);
        for (int k = 0; k < n; ++k) o[(size_t)k].build(w, s, field * 16 + (u32)k, cw, ch, std::max(1, base >> k));
    }
    fx at(i32 cx, i32 cz) const {
        i64 s = 0, tw = 0;
        for (size_t k = 0; k < o.size(); ++k) { i64 wt = (i64)1 << (o.size() - 1 - k); s += (i64)o[k].at(cx, cz) * wt; tw += wt; }
        return (fx)(s / tw);
    }
    fx at_fx(fx px, fx pz) const {
        i64 s = 0, tw = 0;
        for (size_t k = 0; k < o.size(); ++k) { i64 wt = (i64)1 << (o.size() - 1 - k); s += (i64)o[k].at_fx(px, pz) * wt; tw += wt; }
        return (fx)(s / tw);
    }
};
fx unit_draw(const World& w, Stream s, u64 key) { return (fx)(rng(w.R, 0, s, key, 0) >> 48); }

// 16 compass directions (cos, sin) as fx literals.
const fx kDirX[16] = {FX_ONE, F(9239, 10000), F(7071, 10000), F(3827, 10000), 0, -F(3827, 10000), -F(7071, 10000), -F(9239, 10000),
                      -FX_ONE, -F(9239, 10000), -F(7071, 10000), -F(3827, 10000), 0, F(3827, 10000), F(7071, 10000), F(9239, 10000)};
const fx kDirZ[16] = {0, F(3827, 10000), F(7071, 10000), F(9239, 10000), FX_ONE, F(9239, 10000), F(7071, 10000), F(3827, 10000),
                      0, -F(3827, 10000), -F(7071, 10000), -F(9239, 10000), -FX_ONE, -F(9239, 10000), -F(7071, 10000), -F(3827, 10000)};

const i32 DX8[8] = {1, -1, 0, 0, 1, 1, -1, -1}, DZ8[8] = {0, 0, 1, -1, 1, -1, 1, -1};

// Soft envelope fit: 1 inside [lo, hi], falling to 0 at `soft` outside.
fx fit(fx v, fx lo, fx hi, fx soft) {
    if (v >= lo && v <= hi) return FX_ONE;
    fx d = v < lo ? fx_sub(lo, v) : fx_sub(v, hi);
    return fx_max(0, fx_sub(FX_ONE, fx_div(d, soft)));
}
// One landmass lobe: an ellipse (radii ra along its axis, rc across) turned to one of 16 directions.
struct Lobe { fx x, z, ra, rc; u32 dir; };
fx lobe_d(const Lobe& l, fx px, fx pz) {
    fx dx = fx_sub(px, l.x), dz = fx_sub(pz, l.z);
    fx u = fx_div(fx_add(fx_mul(dx, kDirX[l.dir]), fx_mul(dz, kDirZ[l.dir])), l.ra);
    fx v = fx_div(fx_sub(fx_mul(dz, kDirX[l.dir]), fx_mul(dx, kDirZ[l.dir])), l.rc);
    return fx_sqrt(fx_add(fx_mul(u, u), fx_mul(v, v)));
}
} // namespace

void generate_map_v2(World& w) {
    Map& m = w.map;
    const Params& P = w.P;
    m.cell_vox = 256;
    while ((P.world_edge_vox + m.cell_vox - 1) / m.cell_vox > 2048) m.cell_vox *= 2;
    m.w = m.h = (P.world_edge_vox + m.cell_vox - 1) / m.cell_vox;
    const i32 W = m.w, H = m.h;
    const size_t N = (size_t)W * H;
    const i32 cell_m = m.cell_vox / 16;                             // metres per cell
    m.height.assign(N, 0); m.moisture.assign(N, 0); m.biome.assign(N, 0);
    m.elev.assign(N, 0); m.temp.assign(N, 0); m.rain.assign(N, 0); m.flow.assign(N, 0);
    m.water.assign(N, 0); m.rbiome.assign(N, 255); m.coast_d.assign(N, 0);

    // ---- 1. Shape: warp, base relief, ranges, landmass mask.
    const i32 km_cells = std::max(4, 1000 / cell_m);                // cells per km
    Noise warp_x, warp_z, base, ridge, range_mask, coast_n, coast_l, coast_f;
    const i32 warp_amp = std::max(2, W / 7);
    const i32 pad = warp_amp + 2, PW = W + 2 * pad, PH = H + 2 * pad;          // warped samples never clamp at the edge
    warp_x.build(w, Stream::WG_Warp, 1, W, H, km_cells * 2, 3);
    warp_z.build(w, Stream::WG_Warp, 2, W, H, km_cells * 2, 3);
    base.build(w, Stream::WG_Height, 11, PW, PH, std::max(4, km_cells * 3 / 2), 5);
    ridge.build(w, Stream::WG_Height, 12, PW, PH, std::max(4, km_cells), 3);
    range_mask.build(w, Stream::WG_Height, 13, W, H, std::max(4, km_cells * 2), 2);
    coast_n.build(w, Stream::WG_Height, 14, PW, PH, std::max(4, km_cells / 2), 4);
    coast_l.build(w, Stream::WG_Height, 15, PW, PH, std::max(6, W / 4), 2);           // bays and headlands
    coast_f.build(w, Stream::WG_Height, 16, PW, PH, std::max(3, km_cells / 6), 2);    // coves and spits

    // Landmass parameters, all drawn on WG_Height entity 0 keys 0x5000+.
    const std::string& lm = P.landmass;
    const u32 dir = (u32)(rng(w.R, 0, Stream::WG_Height, 0x5000, 0) >> 60);          // 0..15: where the sea lies
    fx cx = fx_add(F(38, 100), fx_mul(F(24, 100), unit_draw(w, Stream::WG_Height, 0x5001)));
    fx cz = fx_add(F(38, 100), fx_mul(F(24, 100), unit_draw(w, Stream::WG_Height, 0x5002)));
    fx rx = fx_add(F(30, 100), fx_mul(F(14, 100), unit_draw(w, Stream::WG_Height, 0x5003)));
    fx rz = fx_add(F(30, 100), fx_mul(F(14, 100), unit_draw(w, Stream::WG_Height, 0x5004)));
    if (lm == "island") { rx = fx_mul(rx, F(72, 100)); rz = fx_mul(rz, F(72, 100)); }
    // Lobes (keys 0x5200+): a continent or island is a main ellipse with 2-5 overlapping satellite lobes of
    // their own size, elongation and bearing; an archipelago island is 1-3 such lobes. So no landmass is one oval.
    auto lobe = [&](fx x, fx z, fx r, u64 key) -> Lobe {
        fx el = unit_draw(w, Stream::WG_Height, key);                                   // 0 round .. 1 long
        u32 d = (u32)(rng(w.R, 0, Stream::WG_Height, key + 1, 0) >> 60);
        return {fx_clamp(x, F(10, 100), F(90, 100)), fx_clamp(z, F(10, 100), F(90, 100)),
                fx_mul(r, fx_add(FX_ONE, fx_mul(el, F(70, 100)))), fx_mul(r, fx_sub(FX_ONE, fx_mul(el, F(38, 100)))), d};
    };
    std::vector<Lobe> lobes, bays;
    if (lm == "continent" || lm == "island") {
        const fx r0 = fx_mul(fx_add(rx, rz), F(1, 2));
        lobes.push_back(lobe(cx, cz, fx_mul(r0, F(65, 100)), 0x5200));
        const u32 nl = 2 + (u32)(rng(w.R, 0, Stream::WG_Height, 0x5202, 0) >> 62);   // 2..5 satellites
        for (u32 k = 0; k < nl; ++k) {
            const u64 kk = 0x5210 + (u64)k * 8;
            const u32 d = (u32)(rng(w.R, 0, Stream::WG_Height, kk, 0) >> 60);
            const fx off = fx_mul(r0, fx_add(F(60, 100), fx_mul(F(55, 100), unit_draw(w, Stream::WG_Height, kk + 1))));
            const fx rr = fx_mul(r0, fx_add(F(25, 100), fx_mul(F(35, 100), unit_draw(w, Stream::WG_Height, kk + 2))));
            lobes.push_back(lobe(fx_add(cx, fx_mul(off, kDirX[d])), fx_add(cz, fx_mul(off, kDirZ[d])), rr, kk + 3));
        }
        // 1..2 bays: lobes of sea cut into the land from its rim (keys 0x5300+).
        const u32 nbay = 1 + (u32)(rng(w.R, 0, Stream::WG_Height, 0x5302, 0) >> 63);
        for (u32 k = 0; k < nbay; ++k) {
            const u64 kk = 0x5310 + (u64)k * 8;
            const u32 d = (u32)(rng(w.R, 0, Stream::WG_Height, kk, 0) >> 60);
            const fx off = fx_mul(r0, fx_add(F(65, 100), fx_mul(F(30, 100), unit_draw(w, Stream::WG_Height, kk + 1))));
            const fx rr = fx_mul(r0, fx_add(F(22, 100), fx_mul(F(22, 100), unit_draw(w, Stream::WG_Height, kk + 2))));
            bays.push_back(lobe(fx_add(cx, fx_mul(off, kDirX[d])), fx_add(cz, fx_mul(off, kDirZ[d])), rr, kk + 3));
        }
    } else if (lm == "archipelago") {
        u32 nb = 6 + (u32)(rng(w.R, 0, Stream::WG_Height, 0x5010, 0) >> 61);           // 6..13 islands
        for (u32 b = 0; b < nb; ++b) {
            const fx bx = fx_add(F(12, 100), fx_mul(F(76, 100), unit_draw(w, Stream::WG_Height, 0x5100 + b * 4)));
            const fx bz = fx_add(F(12, 100), fx_mul(F(76, 100), unit_draw(w, Stream::WG_Height, 0x5101 + b * 4)));
            const fx br = fx_add(F(5, 100), fx_mul(F(9, 100), unit_draw(w, Stream::WG_Height, 0x5102 + b * 4)));
            const u64 kb = 0x5400 + (u64)b * 32;
            lobes.push_back(lobe(bx, bz, fx_mul(br, F(85, 100)), kb));
            const u32 ns = 1 + (u32)(rng(w.R, 0, Stream::WG_Height, kb + 2, 0) >> 63);    // 1..2 more lobes
            for (u32 k = 0; k < ns; ++k) {
                const u64 kk = kb + 4 + (u64)k * 8;
                const u32 d = (u32)(rng(w.R, 0, Stream::WG_Height, kk, 0) >> 60);
                const fx off = fx_mul(br, fx_add(F(50, 100), fx_mul(F(40, 100), unit_draw(w, Stream::WG_Height, kk + 1))));
                const fx rr = fx_mul(br, fx_add(F(30, 100), fx_mul(F(25, 100), unit_draw(w, Stream::WG_Height, kk + 2))));
                lobes.push_back(lobe(fx_add(bx, fx_mul(off, kDirX[d])), fx_add(bz, fx_mul(off, kDirZ[d])), rr, kk + 3));
            }
        }
    }
    const fx mtn = fx_clamp(P.mountainousness, 0, fx_from_int(3));
    std::vector<fx> h(N);
    for (i32 z = 0; z < H; ++z)
        for (i32 x = 0; x < W; ++x) {
            const size_t i = (size_t)z * W + x;
            // Warped position in fx cells (sub-cell, so the relief has no whole-cell terraces).
            const fx wxf = fx_add(fx_from_int(x), fx_mul(fx_sub(warp_x.at(x, z), F(1, 2)), fx_from_int(2 * warp_amp)));
            const fx wzf = fx_add(fx_from_int(z), fx_mul(fx_sub(warp_z.at(x, z), F(1, 2)), fx_from_int(2 * warp_amp)));
            const fx sxp = fx_add(wxf, fx_from_int(pad)), szp = fx_add(wzf, fx_from_int(pad));
            fx b = fx_add(F(1, 2), fx_mul(fx_sub(base.at_fx(sxp, szp), F(1, 2)), F(19, 10)));
            fx r = fx_sub(FX_ONE, fabs_fx(fx_sub(fx_mul(fx_from_int(2), ridge.at_fx(sxp, szp)), FX_ONE)));   // 1 on ridge lines
            r = fx_mul(fx_mul(r, r), r);
            fx rm = smooth01(F(42, 100), F(68, 100), range_mask.at(x, z));
            fx ridge_h = fx_mul(fx_mul(r, rm), fx_mul(F(55, 100), mtn));
            fx px = fx_div(wxf, fx_from_int(W)), pz = fx_div(wzf, fx_from_int(H));        // warped position 0..1
            // Coast wiggle at the warped position: fine noise plus broad bays and headlands.
            fx cn = fx_add(fx_add(fx_mul(fx_sub(coast_n.at_fx(sxp, szp), F(1, 2)), F(65, 100)),
                                  fx_mul(fx_sub(coast_l.at_fx(sxp, szp), F(1, 2)), F(80, 100))),
                           fx_mul(fx_sub(coast_f.at_fx(sxp, szp), F(1, 2)), F(30, 100)));
            fx L = FX_ONE;
            if (lm == "coastline") {
                fx proj = fx_add(fx_mul(fx_sub(px, F(1, 2)), -kDirX[dir]), fx_mul(fx_sub(pz, F(1, 2)), -kDirZ[dir]));
                L = smooth01(-F(42, 100), F(5, 100), fx_add(proj, fx_mul(cn, F(40, 100))));
            } else if (lm == "continent" || lm == "island" || lm == "archipelago") {
                const bool arch = lm == "archipelago";
                fx d = FX_MAX;
                for (auto& lb : lobes) d = fx_min(d, lobe_d(lb, px, pz));
                L = fx_sub(FX_ONE, smooth01(arch ? F(55, 100) : F(70, 100), arch ? F(120, 100) : F(118, 100),
                                            fx_add(d, fx_mul(cn, arch ? F(50, 100) : F(60, 100)))));
                for (auto& bl : bays) L = fx_min(L, smooth01(F(70, 100), F(120, 100), fx_add(lobe_d(bl, px, pz), fx_mul(cn, F(40, 100)))));
                // Sea at the map edge (continent, island): the land fades out in the outer 14 percent.
                if (!arch) {
                    fx e = fx_min(fx_min(FXR(x, W), FXR(W - 1 - x, W)), fx_min(FXR(z, H), FXR(H - 1 - z, H)));
                    e = fx_add(e, fx_mul(cn, F(12, 100)));                                     // a ragged fade, not a frame
                    L = fx_mul(L, smooth01(0, F(14, 100), e));
                    b = fx_sub(b, fx_mul(F(60, 100), fx_sub(FX_ONE, smooth01(0, F(10, 100), e))));   // and the relief sinks there
                    ridge_h = fx_mul(ridge_h, smooth01(0, F(10, 100), e));
                }
            }
            h[i] = fx_add(fx_add(fx_mul(F(40, 100), b), fx_mul(F(48, 100), L)), ridge_h);
        }

    // ---- 2. Sea level: the share of the map under sea. A continent needs sea on every side (at least 35 percent),
    // an island at least 55 percent, an archipelago 62 percent.
    fx sea_share = fx_clamp(P.sea_level, 0, F(90, 100));
    if (lm == "island") sea_share = fx_max(sea_share, F(55, 100));
    if (lm == "archipelago") sea_share = fx_max(sea_share, F(62, 100));
    if (lm == "continent") sea_share = fx_max(sea_share, F(35, 100));
    fx sea_h = -FX_ONE, hmax = -FX_ONE, hmin = FX_MAX;
    for (size_t i = 0; i < N; ++i) { hmax = fx_max(hmax, h[i]); hmin = fx_min(hmin, h[i]); }
    if (lm != "inland" && sea_share > 0) {
        std::vector<fx> s = h;
        size_t k = (size_t)(((i64)N * sea_share) >> 16);
        if (k >= N) k = N - 1;
        std::nth_element(s.begin(), s.begin() + (long)k, s.end());
        sea_h = s[k];
    } else sea_h = fx_sub(hmin, 1);
    // Elevation in metres: the highest peak stands (500 + 1100 x mountainousness) x size factor, where the size factor
    // is edge_km / 8 clamped to 0.4 .. 2.5, so slopes stay near the envelopes' rise-over-run limits on every world size
    // (a 4 km world peaks near 800 m, a 16 km world near 3.2 km; capped at 4.2 km).
    const fx size_f = fx_clamp(FXR(P.world_edge_vox, 16 * 8000), F(2, 5), F(5, 2));
    const fx relief_m = fx_min(fx_from_int(4200), fx_mul(fx_add(fx_from_int(500), fx_mul(fx_from_int(1100), fx_min(mtn, fx_from_int(2)))), size_f));
    for (size_t i = 0; i < N; ++i) {
        if (h[i] > sea_h) {
            fx e = fx_div(fx_sub(h[i], sea_h), fx_max(1, fx_sub(hmax, sea_h)));
            m.elev[i] = fx_add(fx_from_int(2), fx_mul(fx_mul(e, e), relief_m));
        } else {
            fx e = fx_div(fx_sub(sea_h, h[i]), fx_max(1, fx_sub(sea_h, hmin)));
            m.elev[i] = -fx_add(fx_from_int(1), fx_mul(e, fx_from_int(120)));
            m.water[i] = 1;
        }
    }
    // A sea cell cut off from the map edge and every larger body is still sea (lagoon); that is fine.

    // ---- 3. Hydrology: priority-flood fill (outlets: sea and the map edge), flow along the fill order.
    std::vector<fx> fill(N);
    std::vector<i32> recv(N, -1);
    std::vector<u32> order; order.reserve(N);
    {
        using Q = std::pair<fx, u32>;
        std::priority_queue<Q, std::vector<Q>, std::greater<Q>> q;
        std::vector<u8> done(N, 0);
        for (i32 z = 0; z < H; ++z)
            for (i32 x = 0; x < W; ++x) {
                const size_t i = (size_t)z * W + x;
                if (m.water[i] == 1 || x == 0 || z == 0 || x == W - 1 || z == H - 1) { done[i] = 1; fill[i] = m.elev[i]; q.push({fill[i], (u32)i}); }
            }
        const fx eps = F(1, 64);                                                     // 1.5 cm per step: always drains
        while (!q.empty()) {
            Q t = q.top(); q.pop();
            const u32 c = t.second; order.push_back(c);
            const i32 x = (i32)(c % (u32)W), z = (i32)(c / (u32)W);
            for (int d = 0; d < 8; ++d) {
                i32 nx = x + DX8[d], nz = z + DZ8[d];
                if (nx < 0 || nz < 0 || nx >= W || nz >= H) continue;
                const size_t n = (size_t)nz * W + nx;
                if (done[n]) continue;
                done[n] = 1; recv[n] = (i32)c;
                // A jittered step (1.5 to 9 cm) so rivers through drained basins wander instead of running straight.
                fx step = fx_add(eps, (fx)(mix64(w.R.seed_h ^ ((u64)n * 0x9E3779B97F4A7C15ull)) >> 58) * 64);
                fill[n] = fx_max(m.elev[n], fx_add(fill[c], step));
                q.push({fill[n], (u32)n});
            }
        }
    }
    // Lakes: cells the fill raised by at least the lake depth, about 3.5 percent of the relief (deeper basins for a
    // low world.lake_density). Shallower basins drain: the river runs through them along the fill.
    const fx lake_depth = P.lake_density > 0 ? fx_div(fx_max(fx_from_int(9), fx_mul(relief_m, F(35, 1000))), P.lake_density) : FX_MAX;
    for (size_t i = 0; i < N; ++i)
        if (m.water[i] == 0 && fx_sub(fill[i], m.elev[i]) >= lake_depth) m.water[i] = 2;

    // ---- 4. Climate. Temperature: base + axis gradient x spread + local noise - lapse. The axis is tilted by a
    // seeded angle (up to about 27 degrees off north-south) and domain-warped along itself by broad noise, so
    // isotherms bend round the land instead of running as straight belts; a meso-scale field (its own lattice)
    // adds warm and cool pockets a few km across.
    Noise tnoise, rnoise, cwarp, meso;
    tnoise.build(w, Stream::WG_Climate, 21, W, H, std::max(4, km_cells * 2), 3);
    rnoise.build(w, Stream::WG_Climate, 22, W, H, std::max(4, km_cells * 3 / 2), 4);
    cwarp.build(w, Stream::WG_Climate, 23, W, H, std::max(6, W / 4), 3);
    meso.build(w, Stream::WG_Climate, 24, W, H, std::max(4, km_cells), 3);
    const fx tilt = fx_mul(fx_sub(unit_draw(w, Stream::WG_Climate, 0x6004), F(1, 2)), F(100, 100));   // -0.5 .. 0.5
    const fx tilt_n = fx_sqrt(fx_add(FX_ONE, fx_mul(tilt, tilt)));
    const fx spread = fx_clamp(P.climate_spread, 0, fx_from_int(3));
    const u32 axis_flip = (u32)(rng(w.R, 0, Stream::WG_Climate, 0x6000, 0) >> 63);   // which pole is cold
    // A world's own lean around the knobs: up to 2.5 C warmer or colder, up to 0.12 wetter or drier.
    const fx t_bias = fx_mul(fx_sub(unit_draw(w, Stream::WG_Climate, 0x6002), F(1, 2)), fx_from_int(5));
    const fx r_bias = fx_mul(fx_sub(unit_draw(w, Stream::WG_Climate, 0x6003), F(1, 2)), F(24, 100));
    for (i32 z = 0; z < H; ++z)
        for (i32 x = 0; x < W; ++x) {
            const size_t i = (size_t)z * W + x;
            fx g;
            if (P.climate_axis == "radial") {
                fx dx = fx_sub(FXR(x, W), F(1, 2)), dz = fx_sub(FXR(z, H), F(1, 2));
                fx rd = fx_add(fx_sqrt(fx_add(fx_mul(dx, dx), fx_mul(dz, dz))), fx_mul(fx_sub(cwarp.at(x, z), F(1, 2)), F(24, 100)));
                g = fx_mul(fx_sub(F(30, 100), rd), fx_from_int(34));
            } else if (P.climate_axis == "noise") {
                g = fx_mul(fx_sub(tnoise.at(x, z), F(1, 2)), fx_from_int(36));
            } else {
                fx t = fx_div(fx_add(fx_mul(fx_sub(FXR(x, W), F(1, 2)), tilt), fx_sub(FXR(z, H), F(1, 2))), tilt_n);
                t = fx_add(t, fx_mul(fx_sub(cwarp.at(x, z), F(1, 2)), F(64, 100)));
                g = fx_mul(axis_flip ? -t : t, fx_from_int(22));
            }
            fx local = fx_mul(fx_sub(meso.at(x, z), F(1, 2)), fx_from_int(10));
            fx lapse = fx_mul(fx_max(0, m.elev[i]), F(65, 10000));                       // 6.5 C per km
            m.temp[i] = fx_sub(fx_add(fx_add(P.climate_c, t_bias), fx_add(fx_mul(g, spread), fx_mul(local, spread))), lapse);
        }
    // Coast distance (cells, 8-neighbour steps, capped).
    {
        std::vector<u32> q; q.reserve(N);
        for (size_t i = 0; i < N; ++i) { if (m.water[i] == 1) { m.coast_d[i] = 0; q.push_back((u32)i); } else m.coast_d[i] = 0xFFFF; }
        for (size_t qi = 0; qi < q.size(); ++qi) {
            const u32 c = q[qi]; const i32 x = (i32)(c % (u32)W), z = (i32)(c / (u32)W);
            if (m.coast_d[c] >= 4000) continue;
            for (int d = 0; d < 8; ++d) {
                i32 nx = x + DX8[d], nz = z + DZ8[d];
                if (nx < 0 || nz < 0 || nx >= W || nz >= H) continue;
                const size_t n = (size_t)nz * W + nx;
                if (m.coast_d[n] != 0xFFFF) continue;
                m.coast_d[n] = (u16)(m.coast_d[c] + 1); q.push_back((u32)n);
            }
        }
    }
    // Rainfall: base x world.rainfall + noise + sea air + uplift - rain shadow behind high ground.
    m.wind = (u8)(rng(w.R, 0, Stream::WG_Climate, 0x6001, 0) >> 62);
    if (lm == "coastline") {                                                       // wind from the sea
        fx sx = -kDirX[dir], sz = -kDirZ[dir];                                     // inland direction
        if (fabs_fx(sx) >= fabs_fx(sz)) m.wind = sx > 0 ? 0 : 2; else m.wind = sz > 0 ? 1 : 3;
    }
    std::vector<fx> shadow(N, 0);
    {
        const i32 lines = (m.wind == 0 || m.wind == 2) ? H : W, len = (m.wind == 0 || m.wind == 2) ? W : H;
        for (i32 l = 0; l < lines; ++l) {
            fx barrier = 0;
            for (i32 s = 0; s < len; ++s) {
                i32 x, z;
                if (m.wind == 0) { x = s; z = l; } else if (m.wind == 2) { x = W - 1 - s; z = l; }
                else if (m.wind == 1) { x = l; z = s; } else { x = l; z = H - 1 - s; }
                const size_t i = (size_t)z * W + x;
                fx e = fx_max(0, m.elev[i]);
                shadow[i] = fx_clamp(fx_div(fx_sub(barrier, e), fx_from_int(1400)), 0, FX_ONE);
                barrier = fx_max(e, fx_sub(barrier, fx_from_int(cell_m * 2)));          // the shadow fades 2 m per metre downwind
            }
        }
    }
    const fx rain_k = fx_clamp(P.rainfall, 0, fx_from_int(3));
    for (size_t i = 0; i < N; ++i) {
        const i32 x = (i32)(i % (size_t)W), z = (i32)(i / (size_t)W);
        fx r = fx_add(fx_add(F(48, 100), r_bias), fx_mul(fx_sub(rnoise.at(x, z), F(1, 2)), fx_mul(F(80, 100), fx_max(F(5, 10), spread))));
        if (m.coast_d[i] != 0xFFFF) r = fx_add(r, fx_mul(F(18, 100), fx_max(0, fx_sub(FX_ONE, FXR(m.coast_d[i], std::max(8, km_cells * 2))))));
        r = fx_add(r, fx_mul(F(15, 100), fx_min(FX_ONE, fx_div(fx_max(0, m.elev[i]), fx_from_int(1500)))));
        r = fx_sub(r, fx_mul(F(45, 100), shadow[i]));
        m.rain[i] = fx_clamp(fx_mul(r, rain_k), 0, FX_ONE);
    }

    // ---- 5. Flow accumulation (upstream first = reverse fill order) and rivers.
    std::vector<u64> acc(N, 0);
    for (size_t k = order.size(); k-- > 0;) {
        const u32 c = order[k];
        acc[c] += (u64)(64 + (m.rain[c] >> 10));                                        // 64..128 per cell
        if (recv[c] >= 0) acc[(size_t)recv[c]] += acc[c];
    }
    for (size_t i = 0; i < N; ++i) m.flow[i] = (u32)std::min<u64>(acc[i] >> 6, 0xFFFFFFFFu);
    const fx rd = fx_max(F(5, 100), P.river_density);
    m.river_min_flow = (u32)std::max<i64>(12, fx_floor(fx_div(fx_from_int(std::max<i64>(1, (i64)N / 70)), rd)));
    if (P.river_density <= 0) m.river_min_flow = 0xFFFFFFFFu;
    for (size_t i = 0; i < N; ++i)
        if (m.water[i] == 0 && m.flow[i] >= m.river_min_flow) {
            m.water[i] = 3;
            // Valleys: rivers cut a little into the land (more for bigger rivers), never below the sea.
            fx cut = fx_min(fx_from_int(12), fx_mul(fx_from_int((i32)isqrt_u64(m.flow[i])), F(25, 100)));
            m.elev[i] = fx_max(fx_from_int(1), fx_sub(m.elev[i], cut));
        }
    for (size_t i = 0; i < N; ++i) if (m.water[i] == 2) m.elev[i] = fill[i];          // lake surface

    // ---- 6. Biomes by envelope (registry), patch noise, target count, smoothing.
    const auto& B = w.wd.biomes;
    const size_t NB = B.size();
    std::vector<Lattice> patch(NB);
    const i32 patch_cells = std::max(4, fx_floor(fx_mul(P.patch_km, fx_from_int(1000 / cell_m))));
    for (size_t b = 0; b < NB; ++b) patch[b].build(w, Stream::WG_Biomes, 100 + (u32)b, W, H, patch_cells);
    // The patch lattices are read at a warped position, so patch edges do not follow the lattice rows.
    std::vector<fx> ppx(N), ppz(N);
    {
        Noise pwx, pwz;
        pwx.build(w, Stream::WG_Biomes, 92, W, H, std::max(4, patch_cells / 2), 2);
        pwz.build(w, Stream::WG_Biomes, 93, W, H, std::max(4, patch_cells / 2), 2);
        const fx amp = fx_from_int(std::max(2, patch_cells * 6 / 10));
        for (i32 z = 0; z < H; ++z)
            for (i32 x = 0; x < W; ++x) {
                const size_t i = (size_t)z * W + x;
                ppx[i] = fx_add(fx_from_int(x), fx_mul(fx_sub(pwx.at(x, z), F(1, 2)), fx_mul(amp, fx_from_int(2))));
                ppz[i] = fx_add(fx_from_int(z), fx_mul(fx_sub(pwz.at(x, z), F(1, 2)), fx_mul(amp, fx_from_int(2))));
            }
    }
    // River / lake proximity (cells), for river-preferring biomes.
    std::vector<u16> wet_d(N, 0xFFFF);
    {
        std::vector<u32> q;
        for (size_t i = 0; i < N; ++i) if (m.water[i] >= 2) { wet_d[i] = 0; q.push_back((u32)i); }
        for (size_t qi = 0; qi < q.size(); ++qi) {
            const u32 c = q[qi]; const i32 x = (i32)(c % (u32)W), z = (i32)(c / (u32)W);
            if (wet_d[c] >= 12) continue;
            for (int d = 0; d < 4; ++d) {
                i32 nx = x + DX8[d], nz = z + DZ8[d];
                if (nx < 0 || nz < 0 || nx >= W || nz >= H) continue;
                const size_t n = (size_t)nz * W + nx;
                if (wet_d[n] != 0xFFFF) continue;
                wet_d[n] = (u16)(wet_d[c] + 1); q.push_back((u32)n);
            }
        }
    }
    // Regional slope for the envelopes' slope_max: rise over run of the land across about 64 m each way (larger of
    // the two axes), so a biome follows the lie of the land, not one rough cell.
    std::vector<fx> slope(N, 0);
    const i32 sb = std::max(1, 64 / cell_m);
    for (i32 z = 0; z < H; ++z)
        for (i32 x = 0; x < W; ++x) {
            const size_t i = (size_t)z * W + x;
            i32 x0 = std::max(0, x - sb), x1 = std::min(W - 1, x + sb), z0 = std::max(0, z - sb), z1 = std::min(H - 1, z + sb);
            fx gx = fx_div(fabs_fx(fx_sub(fx_max(0, m.elev[(size_t)z * W + x1]), fx_max(0, m.elev[(size_t)z * W + x0]))), fx_from_int(std::max(1, x1 - x0) * cell_m));
            fx gz = fx_div(fabs_fx(fx_sub(fx_max(0, m.elev[(size_t)z1 * W + x]), fx_max(0, m.elev[(size_t)z0 * W + x]))), fx_from_int(std::max(1, z1 - z0) * cell_m));
            slope[i] = fx_max(gx, gz);
        }
    // Ecotones: the envelopes read temperature and rainfall through a fine jitter (about +-1.6 C, +-0.05), so
    // neighbouring biomes interfinger along their boundary instead of meeting on a clean isotherm.
    std::vector<fx> tj(N), rj(N);
    {
        Noise jt, jr;
        jt.build(w, Stream::WG_Biomes, 90, W, H, std::max(3, km_cells / 3), 2);
        jr.build(w, Stream::WG_Biomes, 91, W, H, std::max(3, km_cells / 3), 2);
        for (i32 z = 0; z < H; ++z)
            for (i32 x = 0; x < W; ++x) {
                const size_t i = (size_t)z * W + x;
                tj[i] = fx_add(m.temp[i], fx_mul(fx_sub(jt.at(x, z), F(1, 2)), F(32, 10)));
                rj[i] = fx_add(m.rain[i], fx_mul(fx_sub(jr.at(x, z), F(1, 2)), F(10, 100)));
            }
    }
    const fx fid = P.climate_fidelity;
    const u16 coast_band = (u16)std::max(3, 160 / cell_m);                          // about 160 m of shore
    const u16 river_band = (u16)std::max(2, 64 / cell_m);
    auto score = [&](size_t i, size_t b) -> fx {
        const BiomeDef& d = B[b];
        if (d.coast == BN_REQUIRED && m.coast_d[i] > coast_band) return 0;
        if (d.river == BN_REQUIRED && wet_d[i] > river_band) return 0;
        fx ft = fit(tj[i], d.t_lo, d.t_hi, fx_from_int(4));
        fx fr = fit(rj[i], d.r_lo, d.r_hi, F(12, 100));
        fx ew = fx_from_int(std::max(60, (d.e_hi - d.e_lo) / 20 + 40));
        fx fe = fit(fx_max(0, m.elev[i]), fx_from_int(d.e_lo), fx_from_int(d.e_hi), ew);
        fx fs = slope[i] <= d.slope_max ? FX_ONE : fx_max(0, fx_sub(FX_ONE, fx_div(fx_sub(slope[i], d.slope_max), fx_max(F(1, 4), d.slope_max))));
        fx env = fx_mul(fx_mul(fx_mul(ft, fr), fe), fs);
        fx pn = patch[b].at_fx(ppx[i], ppz[i]);
        fx s = fx_add(fx_mul(fid, fx_mul(env, fx_add(F(55, 100), fx_mul(F(90, 100), pn)))),
                      fx_mul(fx_sub(FX_ONE, fid), fx_mul(pn, F(60, 100))));
        if (d.coast == BN_REQUIRED || d.river == BN_REQUIRED) s = fx_mul(s, F(16, 10));   // the shore belongs to shore biomes
        if (d.river == BN_PREFER && wet_d[i] <= river_band * 2) s = fx_mul(s, F(13, 10));
        // Exotic families (volcanic, arcane, dark) are places, not the default land: half their score.
        if (d.family == "volcanic" || d.family == "arcane" || d.family == "dark") s = fx_mul(s, F(5, 10));
        // Rough-land biomes (slope_max 2 or more: karst, canyons, cliffs) belong on rough ground: 0.4 of their score on
        // flat land, full at a regional slope of 0.5, so gentle land keeps the nearest gentle envelope.
        if (d.slope_max >= fx_from_int(2)) s = fx_mul(s, fx_add(F(4, 10), fx_mul(F(6, 10), fx_min(FX_ONE, fx_mul(slope[i], fx_from_int(2))))));
        return fx_mul(s, d.weight);
    };
    std::vector<u8> keep(NB, 1);
    auto assign = [&](size_t i) -> u8 {
        fx best = -1; u8 bi = 255;
        for (size_t b = 0; b < NB; ++b) {
            if (!keep[b]) continue;
            fx s = score(i, b);
            if (s > best) { best = s; bi = (u8)b; }
        }
        if (best <= 0) {                                                           // nothing fits: nearest envelope
            fx bd = FX_MAX;
            for (size_t b = 0; b < NB; ++b) {
                if (!keep[b]) continue;
                fx dt = fx_add(fx_max(0, fx_sub(B[b].t_lo, m.temp[i])), fx_max(0, fx_sub(m.temp[i], B[b].t_hi)));
                fx dr = fx_mul(fx_add(fx_max(0, fx_sub(B[b].r_lo, m.rain[i])), fx_max(0, fx_sub(m.rain[i], B[b].r_hi))), fx_from_int(30));
                if (B[b].coast == BN_REQUIRED || B[b].river == BN_REQUIRED) dt = fx_add(dt, fx_from_int(100));
                if (fx_add(dt, dr) < bd) { bd = fx_add(dt, dr); bi = (u8)b; }
            }
        }
        return bi;
    };
    for (size_t i = 0; i < N; ++i) if (m.water[i] != 1 && m.water[i] != 2) m.rbiome[i] = assign(i);
    // Target count: 0 = auto, clamp(area / (patch^2 x 1.5), 5, enabled).
    const i64 area_km2_x100 = (i64)W * H * cell_m * cell_m / 10000;               // km^2 x 100
    const i64 patch2_x100 = std::max<i64>(1, (i64)fx_mul(fx_mul(P.patch_km, P.patch_km), F(150, 100)) * 100 / 65536);
    i32 target = P.biome_target > 0 ? P.biome_target : (i32)std::clamp<i64>(area_km2_x100 / patch2_x100, 5, (i64)NB);
    target = std::clamp<i32>(target, 1, (i32)NB);
    auto majority = [&](int passes) {
        std::vector<u8> nb(N);
        for (int p = 0; p < passes; ++p) {
            nb = m.rbiome;
            for (i32 z = 1; z < H - 1; ++z)
                for (i32 x = 1; x < W - 1; ++x) {
                    const size_t i = (size_t)z * W + x;
                    if (m.rbiome[i] == 255) continue;
                    u8 cand[8]; int cn[8]; int nc = 0;
                    for (int d = 0; d < 8; ++d) {
                        u8 v = m.rbiome[(size_t)(z + DZ8[d]) * W + x + DX8[d]];
                        if (v == 255) continue;
                        int k = 0; while (k < nc && cand[k] != v) ++k;
                        if (k == nc) { cand[nc] = v; cn[nc] = 0; ++nc; }
                        ++cn[k];
                    }
                    for (int k = 0; k < nc; ++k)
                        if (cn[k] >= 5 && cand[k] != m.rbiome[i]) { nb[i] = cand[k]; break; }
                }
            m.rbiome.swap(nb);
        }
    };
    majority(2);
    {
        std::vector<i64> cnt(NB, 0);
        for (size_t i = 0; i < N; ++i) if (m.rbiome[i] != 255) cnt[m.rbiome[i]]++;
        std::vector<u32> idx;
        for (size_t b = 0; b < NB; ++b) if (cnt[b] > 0) idx.push_back((u32)b);
        std::sort(idx.begin(), idx.end(), [&](u32 a, u32 b) { return cnt[a] != cnt[b] ? cnt[a] > cnt[b] : a < b; });
        if ((i32)idx.size() > target) {
            std::fill(keep.begin(), keep.end(), 0);
            for (i32 k = 0; k < target; ++k) keep[idx[(size_t)k]] = 1;
            for (size_t i = 0; i < N; ++i) if (m.rbiome[i] != 255 && !keep[m.rbiome[i]]) m.rbiome[i] = assign(i);
            majority(1);
        }
    }
    // Specks: a patch smaller than about 0.04 km^2 takes the biome most of its border has.
    {
        const i32 min_cells = std::max(6, 40000 / (cell_m * cell_m));
        std::vector<i32> comp(N, -1);
        std::vector<u32> cells, q;
        for (size_t s = 0; s < N; ++s) {
            if (m.rbiome[s] == 255 || comp[s] >= 0) continue;
            const u8 lab = m.rbiome[s];
            cells.clear(); q.clear(); q.push_back((u32)s); comp[s] = (i32)s;
            std::vector<i64> border(NB, 0);
            for (size_t qi = 0; qi < q.size(); ++qi) {
                const u32 c = q[qi]; cells.push_back(c);
                const i32 x = (i32)(c % (u32)W), z = (i32)(c / (u32)W);
                for (int d = 0; d < 4; ++d) {
                    i32 nx = x + DX8[d], nz = z + DZ8[d];
                    if (nx < 0 || nz < 0 || nx >= W || nz >= H) continue;
                    const size_t n = (size_t)nz * W + nx;
                    if (m.rbiome[n] == lab) { if (comp[n] < 0) { comp[n] = (i32)s; q.push_back((u32)n); } }
                    else if (m.rbiome[n] != 255) border[m.rbiome[n]]++;
                }
            }
            if ((i32)cells.size() >= min_cells) continue;
            i64 bb = 0; u8 bl = lab;
            for (size_t b = 0; b < NB; ++b) if (border[b] > bb) { bb = border[b]; bl = (u8)b; }
            for (u32 c : cells) m.rbiome[c] = bl;
        }
    }

    // ---- 7. Classic layers every World-tier system reads: height byte, moisture byte, biome class.
    const i32 sea_byte = fx_floor(fx_mul(fx_clamp(P.sea_level, 0, FX_ONE), fx_from_int(255)));
    const fx top_m = fx_add(fx_from_int(2), relief_m);
    for (size_t i = 0; i < N; ++i) {
        i32 hb;
        if (m.elev[i] > 0) hb = sea_byte + 1 + fx_floor(fx_mul(fx_div(m.elev[i], top_m), fx_from_int(254 - sea_byte)));
        else hb = sea_byte - 1 - fx_floor(fx_mul(fx_div(-m.elev[i], fx_from_int(121)), fx_from_int(std::max(0, sea_byte - 1))));
        m.height[i] = (u8)std::clamp(hb, 0, 255);
        m.moisture[i] = (u8)std::clamp(m.rain[i] >> 8, 0, 255);
        if (m.water[i] == 1 || m.water[i] == 2) m.biome[i] = BC_WATER;
        else m.biome[i] = m.rbiome[i] < NB ? B[m.rbiome[i]].cls : (u8)BC_MEADOW;
    }
}

// Roads by caravan use (v2, after the caravans exist). A view of the Map: no draws, nothing the simulation reads.
// Each route (w.routes) gets a use: every caravan of a town splits its trips over the town's road neighbours by
// their population over distance (caravans trade only along a route), plus foot traffic of both ends. The busiest
// fifth are highways (3), the next 35 percent roads (2), the rest tracks (1). Each route is laid, busiest first,
// as the cheapest path over the cells: 8-neighbour steps, climb in metres weighed heavily, a river crossing costs
// a ford or a bridge, sea and lakes are closed (a route between two landmasses is a sea lane and draws no road),
// and a cell that already carries a road costs half, so later routes join the trunk roads.
void generate_roads_v2(World& w) {
    Map& m = w.map;
    if (m.water.empty()) return;
    const i32 W = m.w, H = m.h;
    const size_t N = (size_t)W * H;
    m.road.assign(N, 0);
    const u32 S = (u32)w.settlements.size();
    struct Edge { u32 a, b; i64 use; };
    std::vector<Edge> edges;
    std::vector<std::vector<i64>> share(S);
    for (u32 i = 0; i < S; ++i) {
        const auto& rt = w.routes[i];
        share[i].assign(rt.size(), 0);
        i64 tot = 0;
        for (size_t k = 0; k < rt.size(); ++k) {
            share[i][k] = (i64)w.settlements[rt[k]].population * 1024 / (1 + w.route_dist[i][k] / 4000);
            tot += share[i][k];
        }
        for (size_t k = 0; k < rt.size(); ++k) share[i][k] = tot > 0 ? share[i][k] * 1000 * (i64)w.settlements[i].caravans / tot : 0;
    }
    for (u32 i = 0; i < S; ++i)
        for (size_t k = 0; k < w.routes[i].size(); ++k) {
            const u32 j = w.routes[i][k];
            if (j <= i) continue;
            i64 use = share[i][k] + ((i64)w.settlements[i].population + w.settlements[j].population) / 4;
            const auto& rj = w.routes[j];
            for (size_t q = 0; q < rj.size(); ++q) if (rj[q] == i) use += share[j][q];
            edges.push_back({i, j, use});
        }
    std::sort(edges.begin(), edges.end(), [](const Edge& x, const Edge& y) {
        return x.use != y.use ? x.use > y.use : (x.a != y.a ? x.a < y.a : x.b < y.b);
    });
    const size_t ne = edges.size();
    std::vector<i64> dist;
    std::vector<i32> from;
    for (size_t e = 0; e < ne; ++e) {
        const u8 rank = e * 5 < ne ? 3 : (e * 100 < ne * 55 ? 2 : 1);
        const Settlement& A = w.settlements[edges[e].a];
        const Settlement& B = w.settlements[edges[e].b];
        const i32 ax = std::clamp(A.x / m.cell_vox, 0, W - 1), az = std::clamp(A.z / m.cell_vox, 0, H - 1);
        const i32 bx = std::clamp(B.x / m.cell_vox, 0, W - 1), bz = std::clamp(B.z / m.cell_vox, 0, H - 1);
        const i32 span = std::max(std::abs(ax - bx), std::abs(az - bz));
        const i32 mg = std::max(24, span / 2);
        const i32 x0 = std::max(0, std::min(ax, bx) - mg), x1 = std::min(W - 1, std::max(ax, bx) + mg);
        const i32 z0 = std::max(0, std::min(az, bz) - mg), z1 = std::min(H - 1, std::max(az, bz) + mg);
        const i32 BW = x1 - x0 + 1, BH = z1 - z0 + 1;
        dist.assign((size_t)BW * BH, -1); from.assign((size_t)BW * BH, -1);
        auto li = [&](i32 x, i32 z) { return (size_t)(z - z0) * BW + (x - x0); };
        using Q = std::tuple<i64, i64, u32>;                                   // f, g, local index
        std::priority_queue<Q, std::vector<Q>, std::greater<Q>> q;
        auto heur = [&](i32 x, i32 z) -> i64 {
            i64 dx = std::abs(x - bx), dz = std::abs(z - bz);
            return 5 * std::max(dx, dz) + 2 * std::min(dx, dz);            // half the flat octile cost: admissible
        };
        dist[li(ax, az)] = 0; q.push({heur(ax, az), 0, (u32)li(ax, az)});
        bool found = false;
        while (!q.empty()) {
            auto [f, g, c] = q.top(); q.pop();
            (void)f;
            if (g != dist[c]) continue;
            const i32 x = x0 + (i32)(c % (u32)BW), z = z0 + (i32)(c / (u32)BW);
            if (x == bx && z == bz) { found = true; break; }
            const size_t gi = (size_t)z * W + x;
            for (int d = 0; d < 8; ++d) {
                const i32 nx = x + DX8[d], nz = z + DZ8[d];
                if (nx < x0 || nz < z0 || nx > x1 || nz > z1) continue;
                const size_t gn = (size_t)nz * W + nx;
                const u8 wv = m.water[gn];
                if (wv == 1 || wv == 2) continue;
                i64 step = d < 4 ? 10 : 14;
                const i64 climb = std::abs((i64)fx_floor(m.elev[gn]) - (i64)fx_floor(m.elev[gi]));
                step += climb * 8 + (climb * climb) / 2;                         // steep ground is avoided hard
                if (wv == 3 && m.water[gi] != 3) step += 80;                    // a ford or a bridge
                if (m.road[gn]) step = step / 2;                                // join a road already laid
                const size_t ln = li(nx, nz);
                const i64 ng = g + step;
                if (dist[ln] < 0 || ng < dist[ln]) { dist[ln] = ng; from[ln] = (i32)c; q.push({ng + heur(nx, nz), ng, (u32)ln}); }
            }
        }
        if (!found) continue;                                                  // across water: a sea lane
        for (i32 c = (i32)li(bx, bz); c >= 0; c = from[(size_t)c]) {
            const size_t gi = (size_t)(z0 + c / BW) * W + (x0 + c % BW);
            m.road[gi] = std::max(m.road[gi], rank);
        }
    }
}
} // namespace chr
