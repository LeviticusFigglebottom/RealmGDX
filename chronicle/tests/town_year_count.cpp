// How many are born, die, move out and move away in a town's yearly reckoning (docs/cloud/pr/YEAR_TO_DAYS.md): a count, not a gate.
//   town_year_count <preset> <seed> <years> <days of history over>
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include "../theme/theme.h"
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <map>
#include <set>
#include <string>
#include <vector>
using namespace chr;

int main(int argc, char** argv) {
    if (argc < 4) { std::printf("town_year_count <preset> <seed> <years>\n"); return 2; }
    std::string err; Knobs k;
    std::vector<std::pair<std::string, std::string>> none;
    if (!k.load("../data/config/schema.json", std::string("../data/config/presets/") + argv[1] + ".json", none, err)) { std::printf("knobs %s\n", err.c_str()); return 1; }
    Chronicle ch(nullptr, 1u << 30);
    ch.create(k, std::strtoull(argv[2], nullptr, 10));
    const int years = std::atoi(argv[3]);
    ch.run_until((Tick)years * TICKS_PER_YEAR - 1, nullptr);
    struct Row { u32 pop = 0, houses = 0, births = 0, deaths = 0, out = 0, houses_new = 0, away = 0, ended = 0, touched = 0; int month = 0; double ms = 0; };
    std::map<EntityId, Row> rows;
    for (int m = 0; m < 12; ++m) {
        const Tick t = (Tick)years * TICKS_PER_YEAR + (Tick)m * TICKS_PER_MONTH;
        ch.run_until(t - 1, nullptr);
        const World& w = ch.world();
        std::map<EntityId, std::vector<Member>> was; std::map<EntityId, EntityId> home;
        std::vector<EntityId> due;
        for (auto& s : w.settlements) if ((int)(mix64(s.id) % 12) == m && s.population) {
            due.push_back(s.id); Row& r = rows[s.id]; r.pop = s.population; r.houses = (u32)s.households.size(); r.month = m;
            for (EntityId h : s.households) { was[h] = w.household(h).members; home[h] = s.id; }
        }
        ch.run_until(t, nullptr);
        std::multiset<std::pair<Tick, u8>> moved;       // who is in a house made this midnight
        for (auto& h : w.households) if (h.created == t) for (auto& mm : h.members) moved.insert({mm.birth_tick, mm.twin_index});
        for (auto& [hid, before] : was) {
            const Household& h = w.household(hid); Row& r = rows[home[hid]];
            const bool alive = (h.flags & HF_ALIVE) != 0;
            std::multiset<std::pair<Tick, u8>> now; u32 born = 0;
            if (alive) for (auto& mm : h.members) { if (mm.birth_tick == t) ++born; else now.insert({mm.birth_tick, mm.twin_index}); }
            u32 dead = 0, out = 0;
            for (auto& mm : before) {
                auto it = now.find({mm.birth_tick, mm.twin_index});
                if (it != now.end()) { now.erase(it); continue; }
                auto jt = moved.find({mm.birth_tick, mm.twin_index});
                if (jt != moved.end()) { moved.erase(jt); ++out; } else ++dead;
            }
            r.births += born; r.deaths += dead; r.out += out; r.houses_new += out ? 1 : 0; r.ended += alive ? 0 : 1; r.touched += (born || dead || out) ? 1 : 0;
            if (alive && h.settlement != home[hid]) ++r.away;
        }
    }
    std::vector<std::pair<EntityId, Row>> v(rows.begin(), rows.end());
    std::sort(v.begin(), v.end(), [](auto& a, auto& b) { return a.second.pop > b.second.pop; });
    u64 P = 0, B = 0, D = 0, O = 0, H = 0, A = 0, T = 0;
    for (auto& [id, r] : v) { P += r.pop; B += r.births; D += r.deaths; O += r.out; H += r.houses_new; A += r.away; T += r.touched; }
    std::printf("%s seed %s year %d: %zu towns, %llu people; a year to 1000 people: %.1f born, %.1f dead, %.1f move out (%.1f new houses), %.1f houses go away; %.1f houses with something\n", argv[1], argv[2], years,
                v.size(), (unsigned long long)P, 1000.0 * B / P, 1000.0 * D / P, 1000.0 * O / P, 1000.0 * H / P, 1000.0 * A / P, 1000.0 * T / P);
    for (size_t i = 0; i < v.size() && i < 3; ++i) {
        const Row& r = v[i].second;
        std::printf("  %-14s %5u people in %4u houses: %3u born, %3u dead, %3u move out into %3u houses, %3u houses go, %3u houses end; one day in %.1f has something\n", theme::town(ch.world(), v[i].first).c_str(),
                    r.pop, r.houses, r.births, r.deaths, r.out, r.houses_new, r.away, r.ended, r.touched ? 360.0 / r.touched : 0.0);
    }
    return 0;
}
