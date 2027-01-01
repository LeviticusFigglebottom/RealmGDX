// Lairs (src/lairs.cpp; GAME_PLAN 4.6, ledger P38) and the guard against a standstill (G033):
//   [1] gate: no den in a classic world, none with monsters.pressure=none; the wilder the world, the more dens a town has
//   [2] left alone a den grows and breeds out into more dens; hunted by a strong watch it is thinned out
//   [3] a raid hits a real town: food gone, less safe, the event names the den, somebody there knows of it, and the
//       notice board gets a threat about beasts whose subject is that den; the den's site remembers the raid
//   [4] a player clears the den: empty in the history, the threat answered, no raid from it for a year; the save keeps it
//   [7] a year on the roads by a town, with its den and with it emptied by the player: carts are held up there by beasts far
//       less (planted: the den he empties is another town's)
//   [5] a map that has not moved for fifty years gets more shocks, and one that moves gets none more
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "lairs.h"
#include "pipeline.h"
#include "situations.h"
#include "world_sites.h"

using namespace chr;
namespace {
using Sets = std::vector<std::pair<std::string, std::string>>;
int g_fails = 0;
void check(bool ok, const char* tag, const std::string& d = "") { std::printf("%s [%s]%s%s\n", ok ? "PASS" : "FAIL", tag, d.empty() ? "" : ": ", d.c_str()); g_fails += !ok; }
bool make_world(Chronicle& ch, const std::string& preset, u64 seed, Sets sets, bool living = true) {
    if (living) { sets.push_back({"politics.model", "living"}); sets.push_back({"economy.model", "living"}); }
    Knobs k; std::string err;
    if (!k.load("../data/config/schema.json", "../data/config/presets/" + preset + ".json", sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
size_t dens(const World& w, bool alive = true) { size_t n = 0; for (auto& s : w.sites) n += s.kind == SR_LAIR && (!alive || s.population); return n; }
size_t beasts(const World& w) { size_t n = 0; for (auto& s : w.sites) if (s.kind == SR_LAIR) n += s.population; return n; }
size_t raids(const World& w, EntityId den) { size_t n = 0; for (auto& e : w.events) n += e.kind == EK_MONSTER_RAID && (!den || e.actors[1].id == den); return n; }
std::string S(size_t n) { return std::to_string(n); }
} // namespace

int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    {   // [1]
        Chronicle a(nullptr, 64), b(nullptr, 64), c(nullptr, 64), d(nullptr, 64);
        if (!make_world(a, "dark_age", 1, {}, false) || !make_world(b, "dark_age", 1, {{"monsters.pressure", "none"}}) ||
            !make_world(c, "dark_age", 1, {}) || !make_world(d, "old_empire", 1, {})) return 1;
        const double dc = (double)dens(c.world()) / (double)c.world().settlements.size(), dd = (double)dens(d.world()) / (double)d.world().settlements.size();
        check(!dens(a.world(), false) && !dens(b.world(), false) && dc > 3 * dd && dd > 0, "1 gate",
              "classic " + S(dens(a.world(), false)) + ", no monsters " + S(dens(b.world(), false)) + ", dens a town: Dark Age " + std::to_string(dc) + ", Old Empire " + std::to_string(dd));
        // What the valley reads: the living dens and no invented ones beside them; an emptied den is not on the map.
        World& w = c.world_mut();
        EntityId one = 0; for (auto& s : w.sites) if (s.kind == SR_LAIR && s.population) one = s.id;
        const size_t before = build_world_sites(w, "lair").size();
        lair_cull(w, one, 99);
        check(before == dens(w) + 1 && build_world_sites(w, "lair").size() == before - 1, "1 the map shows the dens that live", S(before));
    }
    {   // [2] no watch anywhere, no board: nothing thins them out
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "dark_age", 2, {{"quests.density", "0"}})) return 1;
        World& w = ch.world_mut();
        const size_t d0 = dens(w), b0 = beasts(w);
        for (Tick t = 0; t < 10 * TICKS_PER_YEAR; t += TICKS_PER_DAY) { w.tick = t; for (auto& s : w.settlements) s.garrison = 0; lairs_day(w, t); }
        const size_t d1 = dens(w), b1 = beasts(w);
        check(d1 > d0 && b1 > 2 * b0, "2 left alone they grow and breed out", "dens " + S(d0) + " to " + S(d1) + ", beasts " + S(b0) + " to " + S(b1));
        for (Tick t = 10 * TICKS_PER_YEAR; t < 16 * TICKS_PER_YEAR; t += TICKS_PER_DAY) { w.tick = t; for (auto& s : w.settlements) s.garrison = 60; lairs_day(w, t); }
        check(beasts(w) * 2 < b1, "2 a strong watch hunts them down", "beasts " + S(b1) + " to " + S(beasts(w)));
    }
    {   // [3], [4]
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "dark_age", 3, {})) return 1;
        World& w = ch.world_mut();
        EntityId town = 0;
        for (auto& s : w.settlements) if (!town && s.population > 60 && lair_of_town(w, s.id) && !has_open_situation(w, s.id, SK_THREAT)) town = s.id;
        const EntityId den = lair_of_town(w, town);
        const fxl food = w.settlement(town).stock[GOOD_STAPLE]; const fx safe = w.settlement(town).safety;
        const EventId ev = lair_raid(w, den, 0);
        open_lair_threat(w, town, den, ev);
        size_t told = 0;
        w.each_settlement_living(town, [&](const Person& p) { for (auto& f : p.facts) told += f.event == ev; });
        const Situation* th = nullptr;
        for (EntityId id : w.open_situations) if (w.situation(id).kind == SK_THREAT && w.situation(id).place == town) th = &w.situation(id);
        check(ev && w.event(ev).place == town && w.event(ev).actors[1].id == den && w.settlement(town).stock[GOOD_STAPLE] < food && w.settlement(town).safety < safe,
              "3 the raid falls on its town", "food " + S((size_t)fxl_floor(food)) + " to " + S((size_t)fxl_floor(w.settlement(town).stock[GOOD_STAPLE])));
        check(told > 0, "3 people there know of it", S(told));
        check(th && th->subkind == 1 && th->subjects[1] == den, "3 the board asks for help against that den");
        check(w.site(den).history.size() == 1 && w.site(den).history[0] == ev, "3 the den's site remembers it");

        ch.player_join(0, town, 0, 60);
        ch.run_until(120, nullptr);
        EntityId other = 0;
        for (auto& s : w.settlements) if (s.id != town) { const EntityId l = lair_of_town(w, s.id); if (l && l != den) other = s.id; }
        Deed d; d.kind = DK_KILL; d.subkind = DS_CLEAR_LAIR; d.slot = 0; d.bubble_seq = 1; d.agent = w.slot_row(0) ? w.slot_row(0)->person : 0;
        d.place = plant ? other : town; d.magnitude = FX_ONE; d.witness_count = 1; d.witnesses[0] = d.agent;
        ch.submit_deed(d, 180);
        ch.run_until(240, nullptr);
        check(d.agent && !lair_alive(w, den) && w.site(den).threat == 0 && !has_open_situation(w, town, SK_THREAT), "4 the den he cleared is empty in the history, and the threat is answered");
        const std::vector<u8> bytes = ch.save_bytes();
        const size_t r0 = raids(w, den);
        ch.run_until(TICKS_PER_YEAR, nullptr);
        check(raids(w, den) == r0, "4 no raid comes from it in the year after", S(raids(w, den) - r0));
        Chronicle back(nullptr, 64); std::string err;
        const bool ok = back.load_bytes(bytes, "../data/config/schema.json", err);
        if (ok) back.run_until(TICKS_PER_YEAR, nullptr);
        check(ok && back.state_hash(nullptr) == ch.state_hash(nullptr), "4 saved after it and played on: the same year", err);
    }
    {   // [5]
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "old_empire", 1, plant ? Sets{{"sim.stagnation_guard", "false"}} : Sets{})) return 1;
        World& w = ch.world_mut();
        const fx s49 = standstill_scale(w, 49 * TICKS_PER_YEAR), s50 = standstill_scale(w, 50 * TICKS_PER_YEAR), s95 = standstill_scale(w, 95 * TICKS_PER_YEAR);
        w.tick = 60 * TICKS_PER_YEAR;
        w.emit(EK_SETTLEMENT_CAPTURED, w.settlements[0].id, {}, 0, 0, FX_ONE, FXR(1, 2));
        check(s49 == FX_ONE && s50 == fx_from_int(2) && s95 == fx_from_int(4) && standstill_scale(w, 60 * TICKS_PER_YEAR) == FX_ONE, "5 fifty still years bring more shocks, a moved border ends it");
    }
    {   // [6] G032: beasts driven from their ground, and a prophet
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "old_empire", 4, {})) return 1;
        World& w = ch.world_mut();
        bool came = false; EntityId place = 0;
        for (auto& p : w.provinces) if (!came) { came = beasts_migrate(w, p.id); if (came) for (auto& e : w.events) if (e.kind == EK_INJECTOR_STARTED) place = e.place; }
        const EntityId den = came ? lair_of_town(w, place) : 0;
        check(came && den && raids(w, den) == 1 && has_open_situation(w, place, SK_THREAT), "6 beasts come in from another province and fall on the town as they come");
        EventId ev = 0; for (auto& p : w.provinces) if (!ev && prophet_arises(w, p.id)) ev = w.events.back().id;
        const EntityId who = ev ? w.event(ev).actors[0].id : 0; size_t told = 0;
        if (ev) w.each_settlement_living(w.event(ev).place, [&](const Person& p) { for (auto& f : p.facts) told += f.event == ev; });
        check(who && w.person(who).traits[T_PIOUS] > 24 && w.person(who).fame > FXR(1, 4) && told > 0, "6 a prophet of the town's own people, and they speak of it", S(told));
        size_t n[2] = {};
        for (int off = 0; off < 2; ++off) {
            Chronicle c2(nullptr, 64);
            Sets s; if (off || plant) s.push_back({"sim.injector_set", "[\"plague\",\"drought\",\"ore_strike\"]"});
            if (!make_world(c2, "daggerfall_classic", 1, s)) return 1;
            c2.run_until(60 * TICKS_PER_YEAR, nullptr);
            for (auto& e : c2.world().events) n[off] += e.kind == EK_INJECTOR_STARTED;
        }
        check(n[0] > 0 && n[1] == 0, "6 both come by themselves in sixty years, none when the rule leaves them out", S(n[0]) + " / " + S(n[1]));
    }
    {   // [7]
        size_t held[2] = {}, towns = 0;
        for (u64 seed = 1; seed <= 2; ++seed) {
            Chronicle ch(nullptr, 64); std::string err;
            if (!make_world(ch, "dark_age", seed, {})) return 1;
            ch.run_until(TICKS_PER_YEAR, nullptr);
            const std::vector<u8> bytes = ch.save_bytes();
            std::vector<EntityId> pick;
            for (auto& s : ch.world().settlements) if (pick.size() < 5 && s.population >= 120 && lair_of_town(ch.world(), s.id)) pick.push_back(s.id);
            for (size_t k = 0; k < pick.size(); ++k, ++towns) for (int cleared = 0; cleared < 2; ++cleared) {
                Chronicle c(nullptr, 64);
                if (!c.load_bytes(bytes, "../data/config/schema.json", err)) return 1;
                World& w = c.world_mut();
                c.player_join(0, pick[k], 0, TICKS_PER_YEAR + 60);
                c.run_until(TICKS_PER_YEAR + 120, nullptr);
                if (cleared) lair_cull(w, lair_of_town(w, plant ? pick[(k + 1) % pick.size()] : pick[k]), 99);
                const size_t e0 = w.events.size();
                c.run_until(TICKS_PER_YEAR + 180 * TICKS_PER_DAY, nullptr);
                for (size_t i = e0; i < w.events.size(); ++i) held[cleared] += w.events[i].kind == EK_CARAVAN_DELAYED && w.events[i].subkind == CH_BEASTS && w.events[i].place == pick[k];
            }
        }
        check(held[0] > 20 && held[1] * 2 < held[0], "7 a town whose den is emptied has a road beasts leave alone", S(held[0]) + " carts held up by " + S(towns) + " towns, " + S(held[1]) + " with the den empty");
    }
    std::printf("lairs: %s\n", g_fails ? "FAIL" : "ok");
    return g_fails ? 1 : 0;
}
