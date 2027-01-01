// A player's town, its year reckoned day by day (docs/cloud/pr/YEAR_TO_DAYS.md; Chronicle::town_days_pass, intent_town_day).
//   Y1 without a player nothing is another: the same hash with the pass switched off
//   Y2 nobody twice, nobody left out: joined on any day of the town's year, gone in the middle of one, back again in the same: in every
//      year of the town each household that stood at its beginning is reckoned exactly once, and a house of that year not at all
//   Y3 the year is spread: things happen on many days, each told by an event with a name; no other town tells of any
//   Y4 saved and loaded in the middle of a year: bit for bit the same world a year on; and a save made before (no TDAY) loads, goes
//      the old way to the town's next own day, and by days from there
//   Y5 five years by the old way and by the new: births and deaths within 5 in 100 over all worlds
//   Y7 who moves out does so with somebody of another house, both with a name; nobody is taken from a marriage, no house is left empty
//   Y6 what a day costs in the largest town
//   --plant 1: every town by days, without a player: Y1 must fail.  --plant 2: by days from the first midnight, not from the town's own
//   day: Y2 must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include "../theme/theme.h"
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <memory>
#include <set>
#include <string>
#include <vector>
using namespace chr;
static const char* kSchema = "../data/config/schema.json";
static int g_fail = 0, g_n = 0;
static void check(bool ok, const char* id, const std::string& what) { ++g_n; std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); if (!ok) ++g_fail; }
static bool make(Chronicle& ch, const std::string& preset, u64 seed) {
    std::string err; Knobs k;
    if (!k.load(kSchema, "../data/config/presets/" + preset + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    ch.create(k, seed);
    return true;
}
static EntityId largest(const World& w) { const Settlement* b = nullptr; for (auto& s : w.settlements) if (!b || s.population > b->population) b = &s; return b->id; }
static void join(Chronicle& ch, EntityId town, bool in) {
    JournalEntry e; e.arrival = ch.world().tick + 1; e.kind = in ? JK_PLAYER_JOIN : JK_PLAYER_LEAVE; e.slot = 0; e.payload[0] = (i64)town;
    ch.submit(e);
}
static std::string hash_of(const Chronicle& ch) { char b[24]; std::snprintf(b, sizeof b, "%016llx", (unsigned long long)ch.state_hash(nullptr)); return b; }
typedef std::map<std::string, long> Sum;

int main(int argc, char** argv) {
    const int plant = argc > 2 && !std::strcmp(argv[1], "--plant") ? std::atoi(argv[2]) : 0;
    const Tick DAY = TICKS_PER_DAY, YEAR = TICKS_PER_YEAR;
    const char* presets[] = {"old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "dark_age", "daggerfall_classic"};
    {   // Y1
        bool same = true; std::string d;
        for (const char* p : {"old_empire", "dark_age"}) {
            std::string h[2];
            for (int off = 0; off < 2; ++off) {
                Chronicle ch(nullptr, 1u << 30);
                if (!make(ch, p, 3)) return 1;
                ch.world_mut().town_days_off = off;
                if (plant == 1 && !off) for (auto& s : ch.world().settlements) ch.world_mut().town_days.push_back({s.id, -1});
                ch.run_until(12 * YEAR, nullptr);
                h[off] = hash_of(ch);
            }
            same = same && h[0] == h[1]; d += std::string(p) + " " + h[0] + (h[0] == h[1] ? " = " : " / ") + h[1] + "; ";
        }
        check(same, "Y1", "without a player bit for bit the same: " + d);
    }
    {   // Y2, Y3
        long twice = 0, left_out = 0, early = 0, looked = 0, years = 0, nameless = 0, elsewhere = 0, events = 0; std::set<long> days; std::string first;
        for (int n = 0; n < 9; ++n) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, n % 2 ? "dark_age" : "frontier_colonies", 5)) return 1;
            ch.run_until(20 * YEAR - 1, nullptr);
            const EntityId town = largest(ch.world());
            const Tick own = town_year_begin(town, ch.world().tick) + YEAR;                         // its next own day
            std::vector<std::pair<EntityId, Tick>> seen; ch.world_mut().reckoned = &seen;
            const int at[9] = {0, 1, 40, 179, 330, 358, 359, 360, 361};                              // days after the last own day: he comes
            std::map<int, std::set<EntityId>> stood;                                                 // whose houses stood in the town at the beginning of its year y (who moves here from another town in it was reckoned there)
            auto go = [&](Tick to) {
                for (int y = 0; y < 4; ++y) { const Tick b = own + y * YEAR; if (ch.world().tick < b - 1 && b - 1 <= to) { ch.run_until(b - 1, nullptr); for (EntityId h : ch.world().settlement(town).households) stood[y].insert(h); } }
                ch.run_until(to, nullptr);
            };
            go(own - YEAR + at[n] * DAY + 700);
            size_t cur = ch.world().events.size();
            join(ch, town, true);
            if (plant == 2) { go(ch.world().tick + DAY); for (auto& r : ch.world_mut().town_days) r.since = -1; }
            if (n % 3) {                                                                             // he goes in the middle of the second year, and is back in the same (n % 3 == 1) or later
                go(own + YEAR + (100 + 20 * n) * DAY + 300);
                join(ch, town, false);
                go(own + YEAR + (n % 3 == 1 ? 200 + 10 * n : 400) * DAY + 300);
                join(ch, town, true);
            }
            go(own + 4 * YEAR - 1);
            const World& w = ch.world();
            for (int y = -1; y < 4; ++y) {                                                           // the town's years, from the one he came in
                const Tick b = own + y * YEAR, e = b + YEAR;
                std::map<EntityId, int> k;
                for (auto& [h, t] : seen) if (t >= b && t < e && w.household(h).settlement == town) ++k[h];
                ++years;
                for (auto& h : w.households) {
                    if (h.settlement != town || !(h.flags & HF_ALIVE)) continue;                     // (who has died out was reckoned when it did)
                    const int c = k.count(h.id) ? k[h.id] : 0;
                    ++looked;
                    if (h.created >= b && h.created < e) { early += c > 0; continue; }
                    if (h.created >= e) continue;
                    if (y < 0 || !stood[y].count(h.id)) continue;
                    twice += c > 1; left_out += c < 1;
                    if (c != 1 && first.empty()) first = "case " + std::to_string(n) + " year " + std::to_string(y) + " times " + std::to_string(c);
                }
            }
            for (; cur < w.events.size(); ++cur) {
                const Event& e = w.events[cur];
                if (e.kind < EK_TOWN_BIRTH || e.kind > EK_TOWN_HOUSE) continue;
                ++events; elsewhere += e.place != town; nameless += theme::given_name((u32)e.payload[0]).empty() || theme::describe(w, e).find("EVENT") == 0;
                if (n == 0 && e.tick >= own && e.tick < own + YEAR) days.insert((long)((e.tick - own) / DAY));
            }
        }
        check(twice == 0 && left_out == 0 && early == 0 && looked > 9000, "Y2", std::to_string(looked) + " houses in " + std::to_string(years) + " years: twice " + std::to_string(twice) + ", left out " + std::to_string(left_out) +
              ", a house of that year " + std::to_string(early) + (first.empty() ? "" : "; " + first));
        check(events > 100 && elsewhere == 0 && nameless == 0 && days.size() >= 25, "Y3", std::to_string(events) + " told, " + std::to_string(elsewhere) + " elsewhere, " + std::to_string(nameless) + " without a name; in one year on " + std::to_string(days.size()) + " different days");
    }
    {   // Y4
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "old_empire", 7)) return 1;
        ch.run_until(10 * YEAR, nullptr);
        const EntityId town = largest(ch.world());
        const Tick own = town_year_begin(town, ch.world().tick) + YEAR;
        join(ch, town, true);
        ch.run_until(own + 130 * DAY + 77, nullptr);
        std::string err; Chronicle back(nullptr, 1u << 30), old(nullptr, 1u << 30);
        const bool l1 = back.load_bytes(ch.save_bytes(), kSchema, err);
        const bool there = ch.world().town_days.size() == 1 && back.world().town_days.size() == 1;
        const std::string h0 = hash_of(ch), h1 = hash_of(back);
        ch.run_until(own + 2 * YEAR, nullptr); back.run_until(own + 2 * YEAR, nullptr);
        check(l1 && there && h0 == h1 && hash_of(ch) == hash_of(back), "Y4a", "saved in the middle of a year, the same world two years on: " + hash_of(ch) + " " + hash_of(back) + " " + err);
        // a journey begun before: the old way ran it, and its save knows no TDAY
        Chronicle was(nullptr, 1u << 30);
        if (!make(was, "old_empire", 7)) return 1;
        was.world_mut().town_days_off = true;
        was.run_until(10 * YEAR, nullptr); join(was, town, true); was.run_until(own + 130 * DAY + 77, nullptr);
        const bool l2 = was.world().town_days.empty() && old.load_bytes(was.save_bytes(), kSchema, err);
        std::vector<std::pair<EntityId, Tick>> seen; old.world_mut().reckoned = &seen;
        const std::string b0 = hash_of(old);
        old.run_until(own + 132 * DAY, nullptr);
        const Tick since = old.world().town_days.empty() ? -1 : old.world().town_days[0].since;
        old.run_until(own + 3 * YEAR - 1, nullptr);
        long by_then = 0, bad = 0; std::map<EntityId, int> k;
        for (auto& [h, t] : seen) if (old.world().household(h).settlement == town) { if (t < own + YEAR) ++by_then; else if (t < own + 2 * YEAR) ++k[h]; }
        for (auto& h : old.world().households) if (h.settlement == town && (h.flags & HF_ALIVE) && h.created < own + YEAR) bad += !k.count(h.id) || k[h.id] != 1;
        check(l2 && b0 == hash_of(was) && since == own + 131 * DAY && by_then == 0 && bad == 0, "Y4b", "an old save: its row on the first midnight, nobody reckoned again in the year that was, everybody once in the next (" +
              std::to_string(by_then) + ", " + std::to_string(bad) + ")");
    }
    {   // Y7
        long houses = 0, couples = 0, one_name = 0, lost = 0, broken = 0; std::string line;
        for (u64 seed = 1; seed <= 3; ++seed) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, "old_empire", seed)) return 1;
            ch.run_until(30 * YEAR, nullptr);
            const EntityId town = largest(ch.world());
            const Tick own = town_year_begin(town, ch.world().tick) + YEAR;
            join(ch, town, true);
            ch.run_until(own - 1, nullptr);
            const World& w = ch.world();
            size_t cur = w.events.size();
            for (int d = 0; d < 720; ++d) {
                std::map<EntityId, std::vector<Member>> was; for (EntityId h : w.settlement(town).households) was[h] = w.household(h).members;
                ch.run_until(own + d * DAY, nullptr);
                for (; cur < w.events.size(); ++cur) {
                    const Event& e = w.events[cur];
                    if (e.kind != EK_TOWN_HOUSE) continue;
                    ++houses;
                    const u32 a = (u32)(u64)e.payload[0], b = (u32)((u64)e.payload[0] >> 32);
                    if (!b) continue;
                    ++couples; one_name += a == b;
                    if (line.empty()) line = theme::describe(w, e);
                    // whom with: in the new house, out of a house where the two eldest stayed
                    const Member& m = w.household(e.actors[2].id).members.back(); int from = 0;
                    for (auto& [h, ms] : was) for (size_t i = 0; i < ms.size(); ++i) if (ms[i].birth_tick == m.birth_tick && ms[i].twin_index == m.twin_index && ms[i].sex == m.sex && h != e.actors[1].id) {
                        int older = 0; for (auto& o : ms) older += o.birth_tick < m.birth_tick; from += older >= 2; }
                    broken += !from;
                }
                ch.run_until(own + d * DAY + DAY - 1, nullptr);
            }
            for (EntityId h : w.settlement(town).households) lost += w.household(h).members.empty();
        }
        check(couples * 100 >= houses * 60 && houses > 30 && one_name * 20 <= couples && broken == 0 && lost == 0, "Y7", std::to_string(couples) + " of " + std::to_string(houses) + " new houses by two of two houses, " + std::to_string(broken) + " taken from a marriage, " + std::to_string(lost) + " empty houses; " + line);
    }
    {   // Y5
        Sum s[2]; int pop = 0;
        for (const char* p : presets) for (u64 seed = 1; seed <= 6; ++seed) for (int off = 0; off < 2; ++off) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, p, seed)) return 1;
            ch.world_mut().town_days_off = off;
            ch.run_until(30 * YEAR, nullptr);
            const EntityId town = largest(ch.world());
            const Tick own = town_year_begin(town, ch.world().tick) + YEAR;
            join(ch, town, true);
            ch.run_until(own - 1, nullptr);
            if (!off) pop += (int)ch.world().settlement(town).population;
            // counted from the members themselves, alike for both ways: who was born since, and who is no more
            const World& w = ch.world();
            std::set<EntityId> of; for (EntityId h : w.settlement(town).households) of.insert(h);
            for (int d = 0; d < 5 * 360; ++d) {
                const Tick t = own + d * DAY;
                const bool due = true;                                 // every midnight for both: who is lost to a war or a raid on another day is lost in both
                std::map<EntityId, u32> before; std::set<EntityId> prom;
                if (due) for (EntityId h : w.settlement(town).households) before[h] = (u32)w.household(h).members.size();
                const size_t nh = w.households.size();
                ch.run_until(t, nullptr);
                if (due) {
                    long born = 0, now = 0, was = 0;
                    for (auto& [h, n] : before) { was += n; const Household& hh = w.household(h); if (hh.flags & HF_ALIVE) for (auto& m : hh.members) { ++now; born += m.birth_tick == t; } }
                    for (size_t i = nh; i < w.households.size(); ++i) if (w.households[i].settlement == town && w.households[i].created == t) now += (long)w.households[i].members.size();
                    s[off]["born"] += born; s[off]["dead"] += was + born - now;
                }
                ch.run_until(t + DAY - 1, nullptr);
            }
        }
        const double b = (double)s[0]["born"] / (double)s[1]["born"], d = (double)s[0]["dead"] / (double)s[1]["dead"];
        char t[200]; std::snprintf(t, sizeof t, "five years in 36 towns of %d people: born %ld by days, %ld in one (%.3f); dead %ld, %ld (%.3f)", pop, s[0]["born"], s[1]["born"], b, s[0]["dead"], s[1]["dead"], d);
        check(b > 0.95 && b < 1.05 && d > 0.95 && d < 1.05, "Y5", t);
    }
    {   // Y6
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "daggerfall_classic", 1)) return 1;
        ch.run_until(100 * YEAR, nullptr);
        const EntityId town = largest(ch.world());
        join(ch, town, true);
        ch.run_until(town_year_begin(town, ch.world().tick) + YEAR + 5 * DAY, nullptr);
        double ms[2];
        for (int off = 0; off < 2; ++off) {
            ch.world_mut().town_days_off = off;                     // (with it off the row goes at the first midnight, and with it the rest of the year)
            if (off) ch.run_until(ch.world().tick + 2 * DAY, nullptr);
            auto a = std::chrono::steady_clock::now();
            ch.run_until(ch.world().tick + 20 * DAY, nullptr);
            ms[off] = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - a).count() / 20.0;
        }
        char t[200]; std::snprintf(t, sizeof t, "a day of the world with %u people in his town: %.3f ms by days, %.3f ms the old way", ch.world().settlement(town).population, ms[0], ms[1]);
        check(ms[0] - ms[1] < 1.0, "Y6", t);
    }
    std::printf("TOWN YEAR: %d checks, %d failed\n", g_n, g_fail);
    return g_fail ? 1 : 0;
}
