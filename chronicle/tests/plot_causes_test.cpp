// Plots with a cause (SIM_CONTRACT 20.22; politics.model=living): in one vast realm a lord plots for a wrong done to his own house.
//   PC1 240 worlds of The Old Empire: on the day New Journey opens a plot stands against the ruler of the newcomer's town and still
//       does two weeks later (WarWorlds.plotted) in 28 to 64 of them (7 to 16 of 60; before: 3), sixteen at least begun for a wrong
//   PC2 every plot begun for a wrong names it: its first cause is the event that did the wrong, to the leader or his house, by the ruler
//       of that day; three kinds of wrong at least are met with
//   PC3 the levy: a greedy ruler of a poor land is held to it by his governors, once in three years each; one who asks what is borne by none
//   PC4 a succession: the elder child set aside holds it against the new ruler, the younger and duller one does not; the save keeps it
//   PC5 where no realm is vast (free_cities, daggerfall_classic) and under politics.model=auto nobody has such a wrong
//   PC6 the same world on 1 thread and on 8, and across a save while a plot begun for a wrong stands
//   --plant: every lord forgets his own wrongs every midnight; PC1 must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include <algorithm>
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <set>
#include <string>
#include <thread>
#include <vector>
#include "../cli/pool.h"
using namespace chr;
static int g_fail = 0;
static void check(bool ok, const std::string& what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str()); if (!ok) ++g_fail; }
static const char* SCHEMA = "../data/config/schema.json";
// The day a journey in The Old Empire opens (JourneyStart.opening_start: two days before the harvest feast of year 100, at three).
static constexpr Tick kOpening = 100 * TICKS_PER_YEAR + 196 * TICKS_PER_DAY + 900;
static bool make(Chronicle& ch, const char* p, u64 seed, const char* model = "living") {
    std::string err; Knobs k;
    if (!k.load(SCHEMA, std::string("../data/config/presets/") + p + ".json", {{"politics.model", model}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    ch.create(k, seed);
    return true;
}
static EntityId largest(const World& w) {
    EntityId best = 0; u32 pop = 0;
    for (auto& s : w.settlements) if (s.population > pop) { best = s.id; pop = s.population; }
    return best;
}
static bool own_wrong(const World& w, const Fact& f) {
    if (!f.subject || f.valence > -30) return false;
    const u16 k = w.event(f.event).kind;
    return k == EK_SUCCESSION || k == EK_OFFICE_GRANTED || k == EK_HEAVY_TAXES || k == EK_EXECUTION || k == EK_SETTLEMENT_CAPTURED || k == EK_SACKED || k == EK_FAMINE;
}
static void forget(World& w) {
    for (auto& f : w.factions) if (f.flags & FF_ALIVE) w.each_faction_living(f.id, [&](Person& p) {
        for (size_t i = p.facts.size(); i-- > 0;) if (own_wrong(w, p.facts[i])) p.facts.erase(p.facts.begin() + (long)i);
    });
}
struct Found { bool lasts = false, plot = false, wronged = false; int members = 0, wrongs = 0, bad = 0; std::string line; std::set<int> kinds; };
static Found newcomer(u64 seed, bool plant) {
    Found r;
    Chronicle ch(nullptr, 1u << 30);
    if (!make(ch, "old_empire", seed)) return r;
    const World& w = ch.world();
    if (plant) for (Tick t = TICKS_PER_DAY; t < 100 * TICKS_PER_YEAR; t += TICKS_PER_DAY) { ch.run_until(t, nullptr); forget(ch.world_mut()); }
    ch.run_until(100 * TICKS_PER_YEAR, nullptr);
    const EntityId town = largest(w);
    ch.run_until(kOpening, nullptr);
    ch.player_join(0, town, 0, w.tick + 1);
    ch.run_until(w.tick + 60, nullptr);
    EntityId me = 0;
    for (auto& s : w.slots) if (s.slot == 0) me = s.person;
    const EntityId realm = me ? w.person(me).liege : 0, plot = realm ? w.faction(realm).plot : 0;
    std::string whose = "no plot";
    if (plot) {
        r.plot = true;
        const Situation& s = w.situation(plot);
        w.each_faction_living(realm, [&](const Person& q) { r.members += (q.flags & PF_ALIVE) && q.plot == plot; });
        const Event& e = w.event(s.event);
        r.wronged = e.kind == EK_PLOT_FORMED && e.payload[0] > 0;
        whose = std::string(e.kind == EK_PLOT_FORMED ? grudge_token((u8)e.payload[0]) : "disputed seat") + ", sworn " + std::to_string(r.members) + ", " + std::to_string((w.tick - s.created) / TICKS_PER_MONTH) + " months old";
    }
    ch.run_until(w.tick + 14 * TICKS_PER_DAY, nullptr);
    r.lasts = plot && w.person(me).liege && w.faction(w.person(me).liege).plot == plot;
    r.line = std::string(r.lasts ? "lasts  " : plot ? "ends   " : "       ") + whose;
    for (auto& e : w.events) {                                   // PC2, over the whole history
        if (e.kind != EK_PLOT_FORMED || (e.flags & EF_PLAYER) || !e.payload[0]) continue;
        ++r.wrongs; r.kinds.insert((int)e.payload[0]);
        bool ok = e.causes[0] && e.payload[0] < GR_COUNT;
        if (ok) {
            const Event& c = w.event(e.causes[0]);
            const EntityId lead = e.actors[0].id;
            static const u16 want[] = {0, EK_SUCCESSION, EK_OFFICE_GRANTED, EK_HEAVY_TAXES, EK_EXECUTION, 0};
            const u16 k = want[e.payload[0]];
            ok = c.tick <= e.tick && (k ? c.kind == k : c.kind == EK_FAMINE || c.kind == EK_SACKED || c.kind == EK_SETTLEMENT_CAPTURED);
            if (k == EK_HEAVY_TAXES) ok = ok && c.actors[0].id == lead;
            if (k == EK_OFFICE_GRANTED) ok = ok && c.actors[0].id != lead;
        }
        r.bad += !ok;
    }
    return r;
}
int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant"), survey = argc > 1 && !std::strcmp(argv[1], "--survey");
    const int worlds = 240;                       // (sixty said more of their own chance than of the rule: 5 of the first 60, 40 of 240)
    {   // PC1, PC2
        std::vector<Found> f((size_t)worlds);
        std::atomic<int> next{0};
        const char* j = std::getenv("JOBS");
        std::vector<std::thread> pool;
        for (int t = 0; t < std::clamp(j ? std::atoi(j) : 2, 1, 8); ++t)
            pool.emplace_back([&] { for (int i; (i = next++) < worlds;) f[(size_t)i] = newcomer((u64)i + 1, plant); });
        for (auto& t : pool) t.join();
        int lasts = 0, wronged = 0, wrongs = 0, bad = 0; std::set<int> kinds; std::string seeds;
        for (int i = 0; i < worlds; ++i) {
            const Found& r = f[(size_t)i];
            if (survey) std::printf("  seed %2d %s\n", i + 1, r.line.c_str());
            if (r.lasts) { ++lasts; wronged += r.wronged; seeds += " " + std::to_string(i + 1); }
            wrongs += r.wrongs; bad += r.bad; kinds.insert(r.kinds.begin(), r.kinds.end());
        }
        check(lasts >= 28 && lasts <= 64 && wronged >= 16, "PC1 a lasting plot against a newcomer's ruler in " + std::to_string(lasts) + " of " + std::to_string(worlds) + " worlds of The Old Empire, " + std::to_string(wronged) + " of them begun for a wrong:" + seeds);
        if (plant) { std::printf(g_fail ? "plot_causes: FAILED\n" : "plot_causes: ok\n"); return g_fail ? 1 : 0; }
        std::string names; for (int k : kinds) names += std::string(" ") + grudge_token((u8)k);
        check(wrongs > 0 && bad == 0 && kinds.size() >= 3, "PC2 " + std::to_string(wrongs) + " plots in these histories begun for a wrong, " + std::to_string(bad) + " without its event; kinds:" + names);
        if (survey) return g_fail ? 1 : 0;
    }
    {   // PC3
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "old_empire", 1)) return 1;
        ch.run_until(30 * TICKS_PER_YEAR + 40 * TICKS_PER_DAY, nullptr);
        World& w = ch.world_mut();
        const EntityId realm = w.settlement(largest(w)).owner, ruler = w.faction(realm).leader;
        int governors = 0;
        w.each_faction_living(realm, [&](const Person& p) { governors += (p.flags & PF_ALIVE) && p.liege == realm && p.office && p.id != ruler; });
        auto complaints = [&](i8 greed, fx prosperity, Tick t) {
            w.person(ruler).traits[T_GREEDY] = greed;
            for (EntityId s : w.faction(realm).settlements) w.settlement(s).prosperity = prosperity;
            const size_t n = w.events.size();
            tax_day(w, t);
            int k = 0;
            for (size_t i = n; i < w.events.size(); ++i) k += w.events[i].kind == EK_HEAVY_TAXES;
            return k;
        };
        forget(w);
        const int fair = complaints(0, FXR(8, 10), w.tick), greedy = complaints(80, FXR(3, 10), w.tick), again = complaints(80, FXR(3, 10), w.tick + TICKS_PER_YEAR);
        int hold = 0;
        w.each_faction_living(realm, [&](const Person& p) { hold += p.liege == realm && grudge_of(w, p, w.tick).kind == GR_TAXES; });
        check(vast_realm(w, realm) && governors > 2 && fair == 0 && greedy == governors && again == 0 && hold == governors,
              "PC3 of " + std::to_string(governors) + " governors " + std::to_string(fair) + " complain of a fair levy, " + std::to_string(greedy) + " of a greedy one, " + std::to_string(again) + " again a year on; " + std::to_string(hold) + " hold it against the ruler");
    }
    {   // PC4
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "old_empire", 1)) return 1;
        ch.run_until(30 * TICKS_PER_YEAR + 40 * TICKS_PER_DAY, nullptr);
        World& w = ch.world_mut();
        const EntityId home = largest(w), realm = w.settlement(home).owner, old = w.faction(realm).leader;
        EntityId kid[3];
        for (int i = 0; i < 3; ++i) {                             // the eldest, the heir, the youngest
            kid[i] = w.spawn_person(home, realm, ROLE_NOBLE, old, w.tick - (40 - 5 * i) * TICKS_PER_YEAR);
            Person& p = w.person(kid[i]);
            p.attributes[2] = p.attributes[3] = i == 1 ? 60 : 40;
        }
        Command c{}; c.issuer = realm; c.op = OP_SUCCEED; c.target = realm; c.a[0] = (i64)kid[1];
        apply_command(w, c, nullptr);
        const GrudgeView a = grudge_of(w, w.person(kid[0]), w.tick), b = grudge_of(w, w.person(kid[2]), w.tick);
        const bool sits = w.faction(realm).leader == kid[1];
        const auto bytes = ch.save_bytes();
        Chronicle c2(nullptr, 1u << 30);
        std::string err;
        const bool loaded = c2.load_bytes(bytes, SCHEMA, err);
        const GrudgeView a2 = loaded ? grudge_of(c2.world(), c2.world().person(kid[0]), c2.world().tick) : GrudgeView{};
        check(sits && a.kind == GR_PASSED_OVER && a.weight > FXR(1, 2) && b.kind == GR_NONE && a2.kind == a.kind && a2.weight == a.weight && a2.event == a.event,
              "PC4 the elder child set aside: " + std::string(grudge_token(a.kind)) + "; the younger and duller: " + grudge_token(b.kind) + "; loaded from a save: " + grudge_token(a2.kind));
        // Fifteen years later it has faded to a quarter, and under another ruler it is gone.
        const fx later = grudge_of(w, w.person(kid[0]), w.tick + 15 * TICKS_PER_YEAR).weight;
        w.faction(realm).leader = kid[2];
        check(later > 0 && later * 3 < a.weight && grudge_of(w, w.person(kid[0]), w.tick).kind == GR_NONE, "PC4 it fades in fifteen years, and goes with the ruler it is held against");
    }
    {   // PC5
        int found = 0, n = 0;
        struct Row { const char* p; const char* m; } rows[] = {{"free_cities", "living"}, {"daggerfall_classic", "living"}, {"old_empire", "auto"}};
        for (auto& q : rows) for (u64 s = 1; s <= 3; ++s) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, q.p, s, q.m)) return 1;
            ch.run_until(100 * TICKS_PER_YEAR, nullptr);
            for (auto& e : ch.world().events) found += e.kind == EK_HEAVY_TAXES || (e.kind == EK_PLOT_FORMED && e.payload[0]);
            ++n;
        }
        check(found == 0, "PC5 " + std::to_string(found) + " such wrongs in " + std::to_string(n) + " histories without a vast living realm");
    }
    {   // PC6
        u64 seed = 0; Tick at = 0;
        std::vector<u8> bytes;
        for (u64 s = 1; s <= 30 && !seed; ++s) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, "old_empire", s)) return 1;
            for (int y = 10; y <= 60 && !seed; ++y) {
                ch.run_until(y * TICKS_PER_YEAR, nullptr);
                for (auto& f : ch.world().factions)
                    if ((f.flags & FF_ALIVE) && f.plot && ch.world().event(ch.world().situation(f.plot).event).payload[0]) { seed = s; at = ch.world().tick; bytes = ch.save_bytes(); break; }
            }
        }
        std::vector<u64> h;
        for (int threads : {1, 8}) {
            ThreadPool pool(threads);
            Chronicle ch(&pool, 1);
            if (!make(ch, "old_empire", seed)) return 1;
            ch.run_until(at + 10 * TICKS_PER_YEAR, nullptr);
            h.push_back(ch.state_hash(nullptr));
        }
        Chronicle c2(nullptr, 1u << 30);
        std::string err;
        if (seed && c2.load_bytes(bytes, SCHEMA, err)) { c2.run_until(at + 10 * TICKS_PER_YEAR, nullptr); h.push_back(c2.state_hash(nullptr)); }
        check(seed && h.size() == 3 && h[0] == h[1] && h[1] == h[2], "PC6 seed " + std::to_string(seed) + ", saved in year " + std::to_string(at / TICKS_PER_YEAR) + " while a plot begun for a wrong stands: the same ten years on, on 1 thread, on 8 and from the save");
    }
    std::printf(g_fail ? "plot_causes: FAILED\n" : "plot_causes: ok\n");
    return g_fail ? 1 : 0;
}
