// Pure read-only world POI / dungeon sites & positioned historical events test (RECORDS.md §4).
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "sites.h"
#include "theme.h"
#include "world_sites.h"

using namespace chr;

namespace {
// The data folder, found from the working directory (chronicle/ as tests/world_sites.sh runs it, or the repository
// root) or CHRONICLE_DATA. Run from the root, the old fixed "../data" path failed to load the knobs, and every check
// that needs a world failed with it: 5 classic and 5 v2 failures (PC_HANDOFF section 2, "10 v2 failures").
std::string g_data;
bool readable(const std::string& p) { FILE* f = std::fopen(p.c_str(), "rb"); if (f) std::fclose(f); return f != nullptr; }
bool find_data() {
    std::vector<std::string> cand;
    if (const char* e = std::getenv("CHRONICLE_DATA")) cand.push_back(e);
    cand.push_back("../data"); cand.push_back("data"); cand.push_back("../../data");
    for (const auto& c : cand) if (readable(c + "/config/schema.json")) { g_data = c; return true; }
    return false;
}
std::string kPreset = "../data/config/presets/old_empire.json";
std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}

bool make_world(Chronicle& ch, u64 seed, const Sets& sets, const std::string& preset = "") {
    Knobs k; std::string err;
    const std::string pp = preset.empty() ? kPreset : g_data + "/config/presets/" + preset + ".json";
    if (!k.load(kSchema, pp, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
bool cell_wet(const World& w, i32 x, i32 z) {
    if (w.map.empty()) return false;
    const size_t c = (size_t)w.map.cell_of(x, z);
    return !w.map.water.empty() ? (w.map.water[c] != 0) : (c < w.map.biome.size() && w.map.biome[c] == BC_WATER);
}
// Non-shipwreck sites standing in sea, lake or river.
int count_wet(const World& w, const std::vector<PoiSiteRow>& rows) {
    int wet = 0;
    for (const auto& r : rows) {
        if (r.poi_code == POI_SHIPWRECK) continue;
        if (cell_wet(w, r.x, r.z) || r.biome_class == BC_WATER) ++wet;
    }
    return wet;
}
int count_dungeons(const std::vector<PoiSiteRow>& rows) {
    int n = 0;
    for (const auto& r : rows) n += r.kind == SR_DUNGEON;
    return n;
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
        wet_sites += count_wet(cw.world(), build_world_sites(cw.world(), ""));
    }
    check(wet_sites == 0, label, "zero non-shipwreck sites on water cells across seeds 1,2,7 (wet=" + std::to_string(wet_sites) + ")");
}

// The planted faults: the wet and dungeon counters must see a site moved onto water and a world stripped of its
// dungeons, or the sweep below proves nothing.
void verify_planted() {
    Chronicle ch(nullptr, 64);
    Sets s = {{"world.size", "small"}, {"world.generator", "v2"}};
    if (!make_world(ch, 1, s)) { check(false, "planted", "world creation"); return; }
    ch.run_until(TICKS_PER_YEAR * 25, nullptr);
    const World& w = ch.world();
    auto rows = build_world_sites(w, "");
    i32 wx = -1, wz = -1;
    for (i32 cz = 0; cz < w.map.h && wx < 0; ++cz)
        for (i32 cx = 0; cx < w.map.w; ++cx)
            if (w.map.water[(size_t)cz * w.map.w + cx] == 1) { wx = cx * w.map.cell_vox + w.map.cell_vox / 2; wz = cz * w.map.cell_vox + w.map.cell_vox / 2; break; }
    bool caught_wet = false, caught_dry = false;
    for (auto& r : rows) {
        if (r.poi_code == POI_SHIPWRECK || wx < 0) continue;
        auto planted = rows;
        planted[(size_t)(&r - rows.data())].x = wx; planted[(size_t)(&r - rows.data())].z = wz;
        caught_wet = count_wet(w, planted) == count_wet(w, rows) + 1;
        break;
    }
    std::vector<PoiSiteRow> no_dungeons;
    for (const auto& r : rows) if (r.kind != SR_DUNGEON) no_dungeons.push_back(r);
    caught_dry = count_dungeons(rows) > 0 && count_dungeons(no_dungeons) == 0;
    check(caught_wet, "planted", "a site moved onto the sea is counted wet");
    check(caught_dry, "planted", "a world stripped of dungeons is counted dungeonless");
}

// v2 across every landmass and preset (living politics and economy, as New Journey makes them): no wet
// non-shipwreck site and no world without a dungeon, at years 25 and 100.
void verify_v2_sweep() {
    const char* landmasses[] = {"continent", "coastline", "inland", "island", "archipelago"};
    const char* presets[] = {"old_empire", "dark_age", "frontier_colonies", "free_cities", "shattered_provinces", "daggerfall_classic"};
    int worlds = 0, wet = 0, dry = 0, failed = 0;
    std::string worst;
    for (const char* lm : landmasses)
        for (const char* pr : presets)
            for (u64 seed = 1; seed <= 2; ++seed) {
                Chronicle ch(nullptr, 64);
                Sets s = {{"world.size", "small"}, {"world.generator", "v2"}, {"world.landmass", lm},
                          {"politics.model", "living"}, {"economy.model", "living"}};
                if (!make_world(ch, seed, s, pr)) { ++failed; continue; }
                for (int y : {25, 100}) {
                    ch.run_until(TICKS_PER_YEAR * (Tick)y, nullptr);
                    auto rows = build_world_sites(ch.world(), "");
                    const int ww = count_wet(ch.world(), rows), nd = count_dungeons(rows);
                    ++worlds; wet += ww; dry += nd == 0;
                    if ((ww || nd == 0) && worst.empty())
                        worst = std::string(" first: ") + pr + " " + lm + " seed " + std::to_string(seed) + " y" + std::to_string(y);
                }
            }
    check(failed == 0, "v2 sweep", "world creation (" + std::to_string(failed) + " failed)");
    check(wet == 0, "v2 sweep", "zero wet non-shipwreck sites, 5 landmasses x 6 presets x 2 seeds x y25/y100 (" +
          std::to_string(worlds) + " worlds, wet=" + std::to_string(wet) + ")" + worst);
    check(dry == 0, "v2 sweep", "every world has a dungeon (" + std::to_string(dry) + " without)" + worst);
}
} // namespace

int main() {
    if (!find_data()) {
        std::printf("FAIL [setup]: data/config/schema.json not found from here; run tests/world_sites.sh or set CHRONICLE_DATA\n");
        std::printf("world_sites_test: 1 failures\n");
        return 2;
    }
    kPreset = g_data + "/config/presets/old_empire.json";
    kSchema = g_data + "/config/schema.json";
    verify_mode("classic", "classic");
    verify_mode("v2", "v2");
    verify_planted();
    verify_v2_sweep();
    std::printf("world_sites_test: %d failures\n", g_fails);
    return g_fails ? 1 : 0;
}
