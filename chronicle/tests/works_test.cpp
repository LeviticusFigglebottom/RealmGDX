// The crown's works (§20.26; economy.model=living): the month's wages are paid for something the town lacks, and it has a name while a player is there.
//   W1 without a player no work is told, and the history is the same as one in which nobody looked
//   W2 every work has its cause: roofs only where houses stand open, the granary only with bread for less than thirty days (forty the day before, or a cart sent out of it that day), the well after a
//      sickness and the road after a lost cart, or in their turn; the ruler of the realm pays, and what he pays leaves his purse
//   W3 whoever lives for two years in the largest town meets works there or in his realm, in four at least of the five worlds that have them; the crowns of the Wide
//      Country fight too much to have anything over, and there it is known to be none
//   W4 the same twice, and across a save in the middle
//   --plant: every work is called a roof; W2 must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include "theme.h"
#include <cstdio>
#include <cstring>
#include <map>
#include <string>
using namespace chr;
constexpr u64 kSeeds = 3;                 // worlds of each kind
static int g_fail = 0;
static void check(bool ok, const char* id, const std::string& what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); g_fail += !ok; }
static bool make(Chronicle& ch, const char* p, u64 seed) {
    std::string err; Knobs k;
    if (!k.load("../data/config/schema.json", std::string("../data/config/presets/") + p + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    ch.create(k, seed);
    return true;
}
static void join(Chronicle& ch, EntityId town, bool in) {
    JournalEntry e; e.arrival = ch.world().tick + 1; e.kind = in ? JK_PLAYER_JOIN : JK_PLAYER_LEAVE; e.slot = 0; e.payload[0] = (i64)town;
    ch.submit(e);
}
static EntityId largest(const World& w) { EntityId b = 0; u32 n = 0; for (auto& s : w.settlements) if (s.owner && s.population > n) { n = s.population; b = s.id; } return b; }
int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    const char* presets[] = {"old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"};
    long told = 0, wrong = 0, silent = 0; std::string line; bool met = true; int near = 0; std::map<int, int> kinds;
    for (const char* p : presets) {
        long home = 0, realm = 0, all = 0, towns = 0; std::map<std::pair<u64, EntityId>, int> by;      // a town of each world: the same number in two worlds is two towns
        for (u64 seed = 1; seed <= kSeeds; ++seed) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, p, seed)) return 1;
            ch.run_until(60 * TICKS_PER_YEAR, nullptr);
            for (auto& e : ch.world().events) silent += e.kind == EK_TOWN_WORKS;
            const EntityId town = largest(ch.world());
            join(ch, town, true);
            const Tick t0 = ch.world().tick;
            for (int d = 1; d <= 720; ++d) {
                World& w = ch.world_mut(); const size_t cur = w.events.size();
                std::map<EntityId, std::pair<bool, bool>> was; std::map<EntityId, EntityId> held;      // before the day: houses open, bread short; whose town it was
                for (auto& s : w.settlements) held[s.id] = s.owner, was[s.id] = {s.ruined > 0, s.stock[GOOD_STAPLE] < fxl_mul(fxl_from_int(s.population), FXR(75, 100)) * 40};
                ch.run_until(t0 + d * TICKS_PER_DAY, nullptr);
                for (size_t i = cur; i < w.events.size(); ++i) {
                    Event& e = w.events[i];
                    if (e.kind != EK_TOWN_WORKS) continue;
                    if (plant) e.subkind = WK_ROOFS;
                    ++told; ++all; ++kinds[e.subkind]; ++by[{seed, e.place}]; home += e.place == town; realm += w.settlement(e.place).owner == w.settlement(town).owner;
                    const Settlement& s = w.settlement(e.place);
                    bool sick = false, robbed = false, gave = false;      // gave: its own barn sent a cart to a hungry town that very day
                    for (auto& x : w.events) if (x.tick > e.tick - TICKS_PER_YEAR && x.tick <= e.tick) { sick |= x.kind == EK_PLAGUE && x.actors[0].id == s.province; robbed |= x.kind == EK_CARAVAN_LOST && x.actors[0].id == s.id; gave |= x.kind == EK_RELIEF && x.subkind == RELIEF_SENT && x.actors[1].id == s.id && x.tick == e.tick; }
                    const int k = (int)((e.tick / TICKS_PER_DAY / 30 + (i64)id_index(s.id)) % 3);
                    const bool ok = e.subkind == WK_ROOFS ? was[e.place].first || s.ruined : e.subkind == WK_GRANARY ? was[e.place].second || gave :
                        e.subkind == WK_WELL ? sick || k == 2 : e.subkind == WK_ROAD ? robbed || k == 1 : e.subkind == WK_BRIDGE && k == 0;
                    wrong += !ok || (e.actors[2].id != s.owner && e.actors[2].id != held[e.place]) || e.payload[0] < 8 || theme::describe(w, e).find("WORKS") != 0;
                }
            }
            for (auto& s : ch.world().settlements) towns += s.owner != 0;
        }
        char b[160]; std::snprintf(b, sizeof b, " %s: home %.1f a year, his realm %.1f, all %.1f, %zu of %ld towns;", p, home / (2.0 * kSeeds), realm / (2.0 * kSeeds), all / (2.0 * kSeeds), by.size(), towns);
        line += b; if (std::strcmp(p, "daggerfall_classic")) { met = met && by.size() * 6 >= (size_t)towns; near += home + realm > 0; } else met = met && all < told / 20;
    }
    check(silent == 0, "W1", std::to_string(silent) + " works told in 18 histories of sixty years without a player");
    std::string ks; for (auto& [k, n] : kinds) ks += " " + std::to_string(k) + ":" + std::to_string(n);
    check(told > 50 && wrong == 0, "W2", std::to_string(told) + " works, " + std::to_string(wrong) + " without their cause; by kind" + ks);
    check(met && near >= 4, "W3", line);
    if (!plant) {
        std::vector<u64> h;
        for (int k = 0; k < 3; ++k) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, "free_cities", 2)) return 1;
            ch.run_until(40 * TICKS_PER_YEAR, nullptr); join(ch, largest(ch.world()), true);
            const Tick t0 = ch.world().tick;
            ch.run_until(t0 + 200 * TICKS_PER_DAY, nullptr);
            if (k == 2) { const auto b = ch.save_bytes(); Chronicle c2(nullptr, 1u << 30); std::string err; if (!c2.load_bytes(b, "../data/config/schema.json", err)) { check(false, "W4", err); break; } c2.run_until(t0 + 500 * TICKS_PER_DAY, nullptr); h.push_back(c2.state_hash(nullptr)); }
            else { ch.run_until(t0 + 500 * TICKS_PER_DAY, nullptr); h.push_back(ch.state_hash(nullptr)); }
        }
        check(h.size() == 3 && h[0] == h[1] && h[1] == h[2], "W4", "the same twice, and across a save");
    }
    std::printf(g_fail ? "works: FAILED\n" : "works: ok\n");
    return g_fail ? 1 : 0;
}
