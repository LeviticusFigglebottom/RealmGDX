// Pure read-only world POI / dungeon sites & positioned historical events test (RECORDS.md §4).
#include <cstdio>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "sites.h"
#include "theme.h"
#include "world_sites.h"

using namespace chr;

namespace {
const std::string kPreset = "../data/config/presets/old_empire.json";
const std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}

bool make_world(Chronicle& ch, u64 seed, const Sets& sets) {
    Knobs k; std::string err;
    if (!k.load(kSchema, kPreset, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}

void verify_mode(const char* label, const char* gen_mode) {
    Chronicle a(nullptr, 64), b(nullptr, 64);
    Sets s = {{"world.size", "small"}, {"world.generator", gen_mode}};
    check(make_world(a, 1, s) && make_world(b, 1, s), label, "world creation");
    a.run_until(TICKS_PER_YEAR * 25, nullptr);
    b.run_until(TICKS_PER_YEAR * 25, nullptr);

    const u64 h_before = a.state_hash(nullptr);
    auto all_a = build_world_sites(a.world(), "");
    auto all_b = build_world_sites(b.world(), "");
    auto dung = build_world_sites(a.world(), "dungeon");
    auto lairs = build_world_sites(a.world(), "lair");
    auto evs_a = build_poi_events(a.world());
    auto evs_b = build_poi_events(b.world());
    const u64 h_after = a.state_hash(nullptr);

    check(h_before == h_after, label, "state_hash untouched by read-only view");
    check(all_a.size() >= 8, label, "non-settlement sites >= 8 (" + std::to_string(all_a.size()) + ")");
    check(dung.size() >= 4, label, "dungeon sites >= 4 (" + std::to_string(dung.size()) + ")");
    check(all_a.size() == all_b.size() && evs_a.size() == evs_b.size(), label, "determinism count match");

    bool det_ok = all_a.size() == all_b.size();
    for (size_t i = 0; i < all_a.size() && det_ok; ++i) {
        if (all_a[i].id != all_b[i].id || all_a[i].x != all_b[i].x || all_a[i].z != all_b[i].z ||
            all_a[i].plan_seed != all_b[i].plan_seed || all_a[i].kind != all_b[i].kind) det_ok = false;
    }
    check(det_ok, label, "site rows bit-identical across runs");

    bool filt_ok = true;
    for (const auto& d : dung) {
        if (d.kind != SR_DUNGEON || d.origin == DO_NONE || d.depth_tier < 1 || d.depth_tier > 6) filt_ok = false;
        if (std::string(theme::dungeon_origin_id(d.origin)).empty()) filt_ok = false;
        if (std::string(theme::poi_id(d.poi_code)).empty()) filt_ok = false;
    }
    for (const auto& l : lairs) {
        if (l.kind != SR_LAIR || l.depth_tier < 1 || l.depth_tier > 6) filt_ok = false;
    }
    check(filt_ok, label, "dungeon/lair origin, depth_tier, poi_id valid");
    check(!evs_a.empty(), label, "positioned poi_events non-empty (" + std::to_string(evs_a.size()) + ")");

    // Coastal bay land-snapping invariant: ZERO non-shipwreck sites may sit on water cells across seeds 1, 2, 7.
    int wet_sites = 0;
    const u64 seeds[3] = {1, 2, 7};
    for (u64 sv : seeds) {
        Chronicle cw(nullptr, 64);
        if (!make_world(cw, sv, s)) { ++wet_sites; continue; }
        cw.run_until(TICKS_PER_YEAR * 25, nullptr);
        const World& ww = cw.world();
        auto rows = build_world_sites(ww, "");
        for (const auto& r : rows) {
            if (r.poi_code == POI_SHIPWRECK) continue;
            if (!ww.map.empty()) {
                const size_t c = (size_t)ww.map.cell_of(r.x, r.z);
                const bool is_water = !ww.map.water.empty() ? (ww.map.water[c] != 0) : (c < ww.map.biome.size() && ww.map.biome[c] == BC_WATER);
                if (is_water || r.biome_class == BC_WATER) ++wet_sites;
            }
        }
    }
    check(wet_sites == 0, label, "zero non-shipwreck sites on water cells across seeds 1,2,7 (wet=" + std::to_string(wet_sites) + ")");
}
} // namespace

int main() {
    verify_mode("classic", "classic");
    verify_mode("v2", "v2");
    std::printf("world_sites_test: %d failures\n", g_fails);
    return g_fails ? 1 : 0;
}
