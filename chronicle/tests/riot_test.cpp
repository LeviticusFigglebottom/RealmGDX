// A hungry town rises (§20.27; economy.model=living): bread at twice its price for a week, no siege, and nothing from its ruler for ten days.
//   RT1 every rising has its ground: the price, the peace of the walls, no cart come or coming; a town rises at most once in two years
//   RT2 every rising ends on the third day, once: fed, heard (then a cart of the ruler's truly comes or is on its way), or not heard
//   RT3 it happens in every one of the six worlds within a century without a player, and it is no weekly thing: under one in ten town-years
//   RT4 no grain is made by it: what is sent left a barn; the ruler paid, and his purse is not below nothing for it
//   RT5 the same twice, on 1 thread and on 8, and across a save between the rising and its end
//   RT6 a player who rules is not spent for: no cart goes from his purse by itself
//   --plant 1: the ground is looked at as if every town had been helped yesterday; RT1 must fail. --plant 2: the ends are struck out; RT2 must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include "theme.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <string>
using namespace chr;
static int g_fail = 0;
static void check(bool ok, const char* id, const std::string& what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); g_fail += !ok; }
static bool make(Chronicle& ch, const char* p, u64 seed) {
    std::string err; Knobs k;
    if (!k.load("../data/config/schema.json", std::string("../data/config/presets/") + p + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    ch.create(k, seed);
    return true;
}
static double ratio(const Settlement& s) { return (double)s.price_smoothed[GOOD_STAPLE] / (double)kGoodBase[GOOD_STAPLE]; }
static fxl grain(const World& w) { fxl n = 0; for (auto& s : w.settlements) n += s.stock[GOOD_STAPLE]; for (auto& p : w.parties) if (p.flags & PTF_ALIVE) n += p.cargo[GOOD_STAPLE]; return n; }
int main(int argc, char** argv) {
    const int plant = argc > 2 && !std::strcmp(argv[1], "--plant") ? std::atoi(argv[2]) : 0;
    const char* presets[] = {"daggerfall_classic", "old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "dark_age"};
    long rose = 0, groundless = 0, soon = 0, ended = 0, bad_end = 0, none = 0; bool each = true, rare = true; std::string line, causes; std::map<int, long> ends, why, reason;
    for (const char* p : presets) {
        long n = 0; double town_years = 0; const int seeds = 3, years = std::strcmp(p, "daggerfall_classic") ? 100 : 25;
        for (int seed = 1; seed <= seeds; ++seed) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, p, seed)) return 1;
            std::map<EntityId, std::pair<double, bool>> eve; std::map<EntityId, int> last, open, relief; size_t cur = 0;
            for (int d = 1; d <= years * 360; ++d) {
                const World& w = ch.world();
                for (auto& s : w.settlements) { eve[s.id] = {ratio(s), s.besieger != 0}; town_years += s.population ? 1 / 360.0 : 0; }
                ch.run_until((Tick)d * TICKS_PER_DAY, nullptr);
                for (; cur < w.events.size(); ++cur) {
                    const Event& e = w.events[cur];
                    if (e.kind == EK_RELIEF) { relief[e.place] = d; continue; }
                    if (e.kind != EK_RIOT) continue;
                    if (e.subkind == RIOT_ROSE) {
                        ++rose; ++n;
                        const int since = plant == 1 ? 1 : relief.count(e.place) ? d - relief[e.place] : 999;
                        const bool cheap = e.payload[0] < 200 || eve[e.place].first < 1.5, shut = eve[e.place].second && w.settlement(e.place).besieger;
                        if ((cheap || shut || since < 10) && groundless < 3) std::printf("  %s seed %d day %d: price %lld, the eve %.2f, shut %d, last cart %d days ago\n", p, seed, d, (long long)e.payload[0], eve[e.place].first, (int)shut, since);
                        groundless += cheap || shut || since < 10; ++reason[e.payload[1]];
                        soon += last.count(e.place) && d - last[e.place] < 719; last[e.place] = d; open[e.place] = d;
                        ++why[e.causes[0] ? w.event(e.causes[0]).kind : 0];
                    } else if (plant != 2) {
                        ++ended; ++ends[e.subkind];
                        const bool cart = relief.count(e.place) && d - relief[e.place] <= 4;
                        bad_end += !open.count(e.place) || d - open[e.place] != 3 || (e.subkind == RIOT_HEARD && !cart) || !e.causes[0] || w.event(e.causes[0]).kind != EK_RIOT;
                        open.erase(e.place);
                    }
                }
            }
            for (auto& [s, d] : open) none += d <= years * 360 - 4;
        }
        const double per = 100.0 * n / town_years; each = each && n > 0; rare = rare && per < 10;
        char b[90]; std::snprintf(b, sizeof b, " %s %.1f a century, %.2f in 100 town-years;", p, 100.0 * n / (seeds * years), per); line += b;
    }
    for (auto& [k, n] : why) causes += " " + std::to_string(k) + ":" + std::to_string(n);
    check(rose > 60 && groundless == 0 && soon == 0, "RT1", std::to_string(rose) + " risings, " + std::to_string(groundless) + " without ground, " + std::to_string(soon) + " too soon after another; why nothing came: the purse " + std::to_string(reason[RW_PURSE]) + ", no barn " + std::to_string(reason[RW_BARNS]) + ", not told " + std::to_string(reason[RW_UNTOLD]) + "; by the kind of their cause" + causes);
    check(ended > 0 && bad_end == 0 && none == 0, "RT2", std::to_string(ended) + " ended, " + std::to_string(bad_end) + " wrongly, " + std::to_string(none) + " never; heard " + std::to_string(ends[RIOT_HEARD]) + ", not heard " + std::to_string(ends[RIOT_UNHEARD]) + ", fed " + std::to_string(ends[RIOT_FED]));
    check(each && rare, "RT3", line);
    if (!plant) {
        {   // RT4, RT6: a town made hungry by hand
            bool one = false, mine = true; fxl before = 0, after = 0; double purse = 0;
            for (int k = 0; k < 2; ++k) {
                Chronicle ch(nullptr, 1u << 30);
                if (!make(ch, "shattered_provinces", 4)) return 1;
                ch.run_until(20 * TICKS_PER_YEAR, nullptr);
                World& w = ch.world_mut();
                Settlement* s = nullptr; for (auto& x : w.settlements) if (x.owner && !x.besieger && w.faction(x.owner).leader && w.faction(x.owner).wars.empty() && w.faction(x.owner).settlements.size() > 1 && (!s || x.population > s->population)) s = &x;
                Faction& f = w.faction(s->owner);
                if (k) w.person(f.leader).flags |= PF_PLAYER;
                s->stock[GOOD_STAPLE] = 0; s->price_smoothed[GOOD_STAPLE] = kGoodBase[GOOD_STAPLE] * 3; f.treasury = fxl_from_int(50000);
                size_t at = w.events.size(); Tick t = w.tick;
                for (int d = 1; d < 200 && w.events.size() == at; ++d) { t += TICKS_PER_DAY; w.tick = t; riot_day(w, t); }      // nobody else moves: only the rising
                if (w.events.size() == at || w.events[at].place != s->id) { size_t i = at; for (; i < w.events.size() && w.events[i].place != s->id; ++i) {} if (i == w.events.size()) { at = w.events.size(); for (int d = 0; d < 200; ++d) { t += TICKS_PER_DAY; w.tick = t; riot_day(w, t); if (w.events.back().place == s->id) break; } } }
                before = grain(w);
                for (int d = 0; d < 3; ++d) { t += TICKS_PER_DAY; w.tick = t; riot_day(w, t); }
                after = grain(w);
                bool cart = false; for (auto& q : w.parties) cart |= (q.flags & PTF_RELIEF) && q.goal == s->id;
                if (k == 0) { one = cart && before == after && f.treasury < fxl_from_int(50000) && f.treasury >= 0; purse = (double)f.treasury / FX_ONE; }
                else mine = !cart && f.treasury == fxl_from_int(50000);
            }
            check(one, "RT4", "the ruler's cart left a barn (" + std::to_string(fxl_floor(before)) + " measures before and " + std::to_string(fxl_floor(after)) + " after), and he paid: " + std::to_string((long)purse) + " of 50000 left");
            check(mine, "RT6", "a player who rules is not spent for");
        }
        std::vector<u64> h; bool caught = false;
        for (int k = 0; k < 4; ++k) {
            Chronicle ch(nullptr, k == 1 ? 1 : 1u << 30);
            if (!make(ch, "dark_age", 3)) return 1;
            int d = 1; for (; d < 4000; ++d) { ch.run_until((Tick)d * TICKS_PER_DAY, nullptr); if (!ch.world().events.empty() && ch.world().events.back().kind == EK_RIOT && ch.world().events.back().subkind == RIOT_ROSE) break; }
            caught = d < 4000;
            if (k == 3) { const auto b = ch.save_bytes(); Chronicle c2(nullptr, 1u << 30); std::string err; if (!c2.load_bytes(b, "../data/config/schema.json", err)) { check(false, "RT5", err); break; } c2.run_until((Tick)(d + 400) * TICKS_PER_DAY, nullptr); h.push_back(c2.state_hash(nullptr)); }
            else { ch.run_until((Tick)(d + 400) * TICKS_PER_DAY, nullptr); h.push_back(ch.state_hash(nullptr)); }
        }
        check(caught && h.size() == 4 && h[0] == h[1] && h[1] == h[2] && h[2] == h[3], "RT5", "the same again, and across a save between the rising and its end");
    }
    std::printf(g_fail ? "riot: FAILED\n" : "riot: ok\n");
    return g_fail ? 1 : 0;
}
