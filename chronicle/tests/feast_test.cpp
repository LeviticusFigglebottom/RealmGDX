// The harvest feast and the famine that ends (economy.model=living; spec ledger S01, S05).
//   F1 every preset holds feasts, at most one a town a year, all on kFeastDay
//   F2 a town in famine that midnight keeps none; a rich one has kFeastPlenty days of food in store
//   F3 no famine outlasts five years (towns starved for up to 149 beside empty fields)
//   F4 the classic economy has no feast (its goldens stand)
//   --plant 1: the classic economy judged by F1; --plant 2: a famine flag held down by hand judged by F3. Both must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <set>
#include <string>
#include <vector>
using namespace chr;

static int g_fail = 0;
static void check(bool ok, const std::string& what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str()); if (!ok) ++g_fail; }

int main(int argc, char** argv) {
    const int plant = argc > 2 && !std::strcmp(argv[1], "--plant") ? std::atoi(argv[2]) : 0;
    const Tick DAY = TICKS_PER_DAY;
    const char* presets[] = {"old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"};
    for (const char* p : presets) {
        std::string err;
        Knobs k;
        std::vector<std::pair<std::string, std::string>> living = {{"politics.model", "living"}, {"economy.model", "living"}};
        if (plant == 1) living.clear();
        if (!k.load("../data/config/schema.json", std::string("../data/config/presets/") + p + ".json", living, err)) { check(false, "knobs " + err); return 1; }
        Chronicle ch(nullptr, 1u << 30);
        ch.create(k, 3);
        const int years = !std::strcmp(p, "daggerfall_classic") ? 40 : 80;
        size_t cur = 0; int feasts = 0, rich = 0, wrong_day = 0, twice = 0, hungry = 0, thin = 0; long worst = 0;
        std::map<u64, long> since;
        for (long d = 0; d < years * 360L; ++d) {
            ch.run_until((d + 1) * DAY - 1, nullptr);
            const World& w = ch.world();
            for (auto& s : w.settlements) {
                bool f = (s.flags & SF_FAMINE) != 0;
                if (plant == 2 && &s == &w.settlements[0]) f = true;
                if (!f) { since.erase(s.id); continue; }
                since.emplace(s.id, d);
                worst = std::max(worst, d - since[s.id]);
            }
            if ((d + 1) % 360 != kFeastDay) continue;
            std::set<u64> starving; std::map<u64, double> days;
            for (auto& s : w.settlements) {
                if ((s.flags & SF_FAMINE) && s.food_security < FXR(30, 100)) starving.insert(s.id);
                days[s.id] = s.population ? (double)(s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE]) / 65536.0 / s.population : 0;
            }
            cur = w.events.size();
            ch.run_until((d + 2) * DAY - 1, nullptr); ++d;
            std::set<u64> seen;
            for (; cur < ch.world().events.size(); ++cur) {
                const Event& e = ch.world().events[cur];
                if (e.kind != EK_FEAST) continue;
                ++feasts; rich += e.subkind == FEAST_RICH;
                wrong_day += day_of_year(e.tick) != kFeastDay;
                twice += !seen.insert(e.place).second;
                hungry += starving.count(e.place) > 0;
                // The store of the evening before, or what is left after the feast with what was eaten at it: a wagon may come in that night.
                const Settlement& at = ch.world().settlement(e.place);
                const double after = at.population ? (double)(at.stock[GOOD_STAPLE] + at.stock[GOOD_FARE]) / 65536.0 / at.population + 3.0 : 0;
                thin += e.subkind == FEAST_RICH && std::max(days[e.place], after) < (double)kFeastPlenty - 2.0;
            }
        }
        char b[240];
        std::snprintf(b, sizeof b, "%s: %d feasts in %d years, %d rich, %d off the day, %d twice", p, feasts, years, rich, wrong_day, twice);
        check(feasts > 0 && rich > 0 && rich < feasts && !wrong_day && !twice, std::string("F1 ") + b);
        std::snprintf(b, sizeof b, "%s: %d in a famine, %d rich ones on thin stores", p, hungry, thin);
        check(!hungry && !thin, std::string("F2 ") + b);
        std::snprintf(b, sizeof b, "%s: the longest famine lasted %ld days", p, worst);
        check(worst <= 5 * 360, std::string("F3 ") + b);
    }
    Knobs k; std::string err;
    k.load("../data/config/schema.json", "../data/config/presets/old_empire.json", {}, err);
    Chronicle ch(nullptr, 1u << 30); ch.create(k, 3); ch.run_until(5 * TICKS_PER_YEAR, nullptr);
    int n = 0; for (auto& e : ch.world().events) n += e.kind == EK_FEAST;
    check(n == 0, "F4 the classic economy holds none");
    std::printf("feast_test: %s\n", g_fail ? "FAIL" : "PASS");
    return g_fail ? 1 : 0;
}
