// Pasture and fishing water (worldgen.cpp; economy.model=living): a town that has grown still has room for its herders.
// PR's month (30 December 2026) met meat and fish at four times their worth on the first morning, in the home town of the Old
// Empire's first seed: 456 herders and fishers on ground for 425, in poor country, and an empty store for a hundred years.
//   PA1 over the six presets, four seeds each, at the years 50, 75 and 100: at most one town in ten has meat at the ceiling
//       (3.5 of its base or more), and the greatest town of a world not oftener than one time in ten
//   PA2 the home town of that first journey pays under twice the base
//   PA3 the ground was not simply given away: meat is still dear (over 1.3) in some towns and cheap (under 0.8) in others,
//       and bread is at the ceiling in no more than one town in twenty
//   --plant: the pastures as the first herders alone would have them (as before); PA1 and PA2 must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include <cstdio>
#include <cstring>
#include <string>
using namespace chr;
static int g_fail = 0;
static void check(bool ok, const char* id, const char* what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what); if (!ok) ++g_fail; }
static double ratio(const Settlement& s, int g) { return (double)s.price_smoothed[g] / (double)kGoodBase[g]; }

int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    const char* presets[] = {"old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"};
    int towns = 0, at_top = 0, bread_top = 0, dear = 0, cheap = 0, worlds = 0, great_top = 0;
    double first_home = 0;
    for (const char* p : presets) for (u64 seed = 1; seed <= 4; ++seed) {
        std::string err; Knobs k;
        if (!k.load("../data/config/schema.json", std::string("../data/config/presets/") + p + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return 1; }
        Chronicle ch(nullptr, 1u << 30);
        ch.create(k, seed);
        if (plant) for (auto& s : ch.world_mut().settlements) s.land[GOOD_FARE] = s.workers[GOOD_FARE] * 13 / 10 + 8;
        for (int year = 50; year <= 100; year += 25) {
            ch.run_until(year * TICKS_PER_YEAR, nullptr);
            const Settlement* great = nullptr;
            for (auto& s : ch.world().settlements) {
                if (!s.population) continue;
                const double m = ratio(s, GOOD_FARE);
                ++towns; at_top += m >= 3.5; dear += m > 1.3; cheap += m < 0.8; bread_top += ratio(s, GOOD_STAPLE) >= 3.5;
                if (!great || s.population > great->population) great = &s;
            }
            if (!great) continue;
            ++worlds; great_top += ratio(*great, GOOD_FARE) >= 3.5;
            if (year == 100 && seed == 1 && p == presets[0]) first_home = ratio(*great, GOOD_FARE);
        }
    }
    char b[256];
    std::snprintf(b, sizeof b, "meat at the ceiling in %d of %d towns, and in the greatest town %d of %d times", at_top, towns, great_top, worlds);
    check(towns > 1000 && at_top * 10 <= towns && great_top * 10 <= worlds, "PA1", b);
    std::snprintf(b, sizeof b, "the first journey's home town pays %.2f of the base", first_home);
    check(first_home > 0 && first_home < 2.0, "PA2", b);
    std::snprintf(b, sizeof b, "meat is dear in %d towns and cheap in %d; bread at the ceiling in %d of %d", dear, cheap, bread_top, towns);
    check(dear * 20 >= towns && cheap * 20 >= towns && bread_top * 20 <= towns, "PA3", b);
    std::printf(g_fail ? "pasture: FAILED\n" : "pasture: ok\n");
    return g_fail ? 1 : 0;
}
