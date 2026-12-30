// A player's place over the centuries (SIM_CONTRACT §20.19, src/places.cpp; docs/cloud/dg/CENTURIES.md).
//   [1] lives       100 years in three presets, houses and hearth as they were set: it does not stand empty, nor become a
//                   machine for people or food; every coming and going is true and nobody moves in unasked; nothing dangles
//   [2] safety      one rule owns it: at rest it stays at rest; a den's raid has one victim, the town or the place
//   [2b] fright     one raid is sat out; robbed again and again they go, and nobody new comes for a year; a raid the founder beat
//                   off does not count; nobody runs into a town that is worse for good
//   [3] empty       houses nobody lives in are no prize of war, and are held by whoever holds the next town; no court sits there
//   [4] turns       the founder hands on, dies; the realm falls; the towns next to it die out: the place stands, nothing dangles
//   [5] same        1 and 4 threads; saved at three years and played on; a delta from each to the next
// `--plant NAME` breaks the thing one check looks at; tests/places_centuries.sh runs every plant and wants a FAIL.
// `--bands PRESET YEARS SEEDS...` prints the figures of VISION 4.2 for each seed with and without a place.
// `--survey PRESET SEED YEARS SCENE HOMES FOOD THREADS` prints one run a decade at a time, and the same seed without a place.
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
#include "../cli/pool.h"
#include "chronicle.h"
#include "knobs.h"
#include "lairs.h"
#include "pipeline.h"
#include "sites.h"
#include "theme.h"

using namespace chr;

namespace {
const std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;
std::string num(i64 v) { return std::to_string((long long)v); }
std::string g_plant;
bool plant(const char* n) { return g_plant == n; }
int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
double fd(fx v) { return (double)v / (double)FX_ONE; }

// What the world is like as a whole: the figures VISION 4.2 judges.
struct Shape { u32 pop = 0, realms = 0; double eff = 0, top = 0, glut = 0, ceiling = 0; };
Shape shape_of(const World& w) {
    Shape s;
    double sum = 0, sq = 0, top = 0;
    for (const Faction& f : w.factions) if ((f.flags & FF_ALIVE) && !f.settlements.empty()) {
        double n = 0;                                                   // a hamlet of a player is no town: the same towns are counted in every history
        for (EntityId t : f.settlements) n += !w.place_of(t);
        if (n == 0) continue;
        ++s.realms; sum += n; sq += n * n; top = std::max(top, n);
    }
    if (sum > 0) { s.eff = sum * sum / sq; s.top = top / sum; }
    size_t pairs = 0, glut = 0, dear = 0;
    for (const Settlement& t : w.settlements) {
        s.pop += t.population;
        for (int g = 0; g < NUM_GOODS; ++g) { const double r = (double)t.price[g] / (double)kGoodBase[g]; ++pairs; glut += r < 0.6; dear += r >= 3.7; }
    }
    s.glut = (double)glut / (double)pairs; s.ceiling = (double)dear / (double)pairs;
    return s;
}

// Everything a place could leave dangling. Empty when all is well.
std::string broken(const World& w) {
    if (const u64 n = site_invariant_violations(w)) return num((i64)n) + " site invariants";
    for (const Place& p : w.places) {
        if (!p.settlement || id_index(p.settlement) >= w.settlements.size()) return "place without a settlement";
        if (!w.person_exists(p.founder)) return "founder is nobody";
        const Settlement& s = w.settlement(p.settlement);
        for (const Settler& h : p.settlers) {
            if (!h.household || id_index(h.household) >= w.households.size() || id_index(h.from) >= w.settlements.size()) return "settler is nobody";
            if (!h.event || id_index(h.event) >= w.events.size() || w.event(h.event).kind != EK_HOUSEHOLD_CAME) return "settler without a coming";
        }
        const auto& ps = w.province(s.province).settlements;
        if (std::count(ps.begin(), ps.end(), s.id) != 1) return "not once in its province";
        const auto& r = w.routes[id_index(s.id)];
        if (r.empty() || r.size() != w.route_dist[id_index(s.id)].size()) return "no roads";
        for (u32 j : r) { const auto& b = w.routes[j]; if (std::count(b.begin(), b.end(), (u32)id_index(s.id)) != 1) return "a road goes one way"; }
        if (s.site && w.site(s.site).occupant != s.owner) return "the site has another lord";
        if (s.besieger && !(w.party(s.besieger).flags & PTF_ALIVE) && s.siege_progress > 0 && s.siege_progress >= FX_ONE) return "a dead host besieges";
    }
    for (const Settlement& s : w.settlements) {
        if (s.owner) {
            if (!(w.faction(s.owner).flags & FF_ALIVE)) return "a town of a fallen realm";
            const auto& v = w.faction(s.owner).settlements;
            if (std::count(v.begin(), v.end(), s.id) != 1) return "not once in its realm";
        }
        u32 heads = 0;
        for (EntityId h : s.households) { const Household& hh = w.household(h); if (!(hh.flags & HF_ALIVE) || hh.settlement != s.id || hh.members.empty()) return "a household astray"; heads += (u32)hh.members.size(); }
        if (heads != s.population) return "heads miscounted";
        for (int g = 0; g < NUM_GOODS; ++g) if (s.stock[g] < 0) return "less than nothing in store";
        for (fx v : {s.safety, s.unrest, s.food_security, s.prosperity}) if (v < 0 || v > FX_ONE) return "a share out of 0..1";
    }
    for (const Faction& f : w.factions) if (f.flags & FF_ALIVE) {
        if (f.settlements.empty()) return "a realm of nothing";
        if (empty_place(w, w.settlement(f.capital))) return "a court in empty houses";
        if (w.settlement(f.capital).owner != f.id) return "a court in another realm";
        if (f.leader && (!w.person_exists(f.leader))) return "a throne of nobody";
    }
    return "";
}

struct Game {
    Chronicle ch;
    EntityId me = 0, home = 0, pl = 0;
    explicit Game(TaskRunner* r = nullptr, u32 par_min = 64) : ch(r, par_min) {}
    const World& w() const { return ch.world(); }
    bool start(const std::string& preset, u64 seed, const Sets& more = {}) {
        Sets sets{{"politics.model", "living"}, {"economy.model", "living"}};
        sets.insert(sets.end(), more.begin(), more.end());
        Knobs k; std::string err;
        if (!k.load(kSchema, "../data/config/presets/" + preset + ".json", sets, err) || !ch.create(k, seed)) { std::fprintf(stderr, "world: %s\n", err.c_str()); return false; }
        ch.run_until(2 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR, nullptr);
        for (u32 want = 2; want + 1 > 0 && !home; --want) {
            for (auto& s : w().settlements) {
                u32 same = 0;
                for (u32 j : w().routes[id_index(s.id)]) if (w().settlements[j].province == s.province) ++same;
                if (same >= want && s.owner && !s.besieger && s.households.size() > 30) { home = s.id; break; }
            }
            if (!want) break;
        }
        if (!home) return false;
        ch.player_join(0, home, 0, w().tick + 1);
        ch.run_until(w().tick + 1, nullptr);
        me = w().slot_row(0)->person;
        return me != 0;
    }
    u32 seq() const { return w().slot_row(0)->last_client_seq + 1; }
    void act(EntityId place, u8 action, std::vector<i64> words) {
        ch.submit_place(0, me, seq(), place, action, words, w().tick + 1);
        ch.run_until(w().tick + 1, nullptr);
    }
    bool found(i64 homes, i64 food, i64 fence = 0) {
        static const i32 off[8][2] = {{4000, 700}, {-4000, 700}, {700, 4000}, {700, -4000}, {6000, 3000}, {-6000, -3000}, {3000, -6000}, {-3000, 6000}};
        for (auto& o : off) {
            std::vector<i64> v{(i64)w().settlement(home).x + o[0], (i64)w().settlement(home).z + o[1], homes | 1 << 8 | fence << 16, 40};
            for (i64 x : pack_place_name("Larkrest")) v.push_back(x);
            act(0, PLA_FOUND, v);
            if (!w().places.empty()) break;
        }
        if (w().places.empty()) return false;
        pl = w().places[0].settlement;
        if (food) act(pl, PLA_GIVE, {GOOD_STAPLE, food});
        return true;
    }
    void hand_on(const std::string& name) {
        PlayerCommand pc; pc.actor_id = me; pc.slot = 0; pc.op = OP_P_SUCCEED; pc.client_seq = seq(); pc.args[0] = 1;
        for (size_t i = 0; i < name.size() && i < 24; ++i) pc.args[1 + i / 8] = (i64)((u64)pc.args[1 + i / 8] | (u64)(u8)name[i] << (i % 8 * 8));
        ch.submit_command(pc, w().tick + 1);
        ch.run_until(w().tick + 1, nullptr);
    }
};

double secs(std::chrono::steady_clock::time_point a) { return std::chrono::duration<double>(std::chrono::steady_clock::now() - a).count(); }

int survey(const std::string& preset, u64 seed, int years, const std::string& scene, i64 homes, i64 food, i64 fence) {
    Game a, b;
    if (!a.start(preset, seed) || !b.start(preset, seed) || !a.found(homes, food, fence)) { std::printf("no start %s %d\n", preset.c_str(), (int)seed); return 2; }
    double ta = 0, tb = 0;
    const Tick t0 = a.w().tick;
    b.ch.run_until(t0, nullptr);
    size_t seen = a.w().events.size();
    std::printf("run %s seed %d scene %s homes %d food %d fence %d: home %s %u people\n", preset.c_str(), (int)seed, scene.c_str(), (int)homes, (int)food, (int)fence,
                theme::town(a.w(), a.home).c_str(), a.w().settlement(a.home).population);
    std::printf("year pop hh kids came born left(roof,hunger,fear) raids(rob,beast,war) dead lost helped | food_min food_avg store safe_min safe_avg empty_days | owner tier unrest coin?| world pop0/pop realms eff top glut dear | home pop ratio | s/yr\n");
    std::string bad;
    for (int d = 1; d <= years / 10; ++d) {
        i64 empty = 0, n = 0; double fs = 0, fm = 1, sa = 0, sm = 1, store = 0;
        auto T = std::chrono::steady_clock::now();
        const Tick end = t0 + (Tick)d * 10 * TICKS_PER_YEAR;
        int leg = 0;
        for (Tick at = end - 10 * TICKS_PER_YEAR; at < end;) {               // (World::tick is the last hour lived, not `at`)
            a.ch.run_until(at += 10 * TICKS_PER_DAY, nullptr);
            const Settlement& s = a.w().settlement(a.pl);
            ++n;
            if (!s.population) ++empty;
            else { fs += fd(s.food_security); fm = std::min(fm, fd(s.food_security)); store += (double)fxl_floor(s.stock[0] + s.stock[1]) / s.population; }
            sa += fd(s.safety); sm = std::min(sm, fd(s.safety));
            if (++leg % 36 == 0 && bad.empty()) bad = broken(a.w());
        }
        ta += secs(T); T = std::chrono::steady_clock::now();
        b.ch.run_until(end, nullptr);
        tb += secs(T);
        if (scene == "gone" && d == 1) { a.ch.player_leave(0, a.seq(), a.w().tick + 1); b.ch.player_leave(0, b.seq(), b.w().tick + 1); }
        if (scene == "killed" && d == 2) { World& m = a.ch.world_mut(); m.kill_person(a.me, m.emit(EK_DEATH, a.home, {{a.me, AR_VICTIM}}, 0, 0, FX_ONE, FXR(3, 10))); m.kill_person(b.me, 0); }
        if (scene == "heir" && d % 3 == 0) { a.hand_on("Ada Quillfeather"); b.hand_on("Ada Quillfeather"); }
        const World& w = a.w();
        i64 came = 0, roof = 0, hunger = 0, fear = 0, rob = 0, beast = 0, war = 0, dead = 0, lost = 0, help = 0, taken = 0, sieges = 0, fires = 0, lair = 0;
        for (; seen < w.events.size(); ++seen) {
            const Event& e = w.events[seen];
            if (e.place != a.pl) continue;
            if (e.kind == EK_HOUSEHOLD_CAME) ++came;
            if (e.kind == EK_HOUSEHOLD_LEFT) ++(e.subkind == PWHY_NO_ROOF ? roof : e.subkind == PWHY_HUNGER ? hunger : fear);
            if (e.kind == EK_PLACE_RAIDED) { ++(e.subkind == CH_WAR ? war : e.subkind == CH_BEASTS ? beast : rob); lost += e.payload[0]; dead += e.payload[1]; }
            if (e.kind == EK_PLACE_HELPED) ++help;
            if (e.kind == EK_SETTLEMENT_CAPTURED) ++taken;
            if (e.kind == EK_FIRE_STARTED) ++fires;
            if (e.kind == EK_MONSTER_RAID) ++lair;
        }
        (void)sieges;
        const Settlement& s = w.settlement(a.pl);
        const Shape x = shape_of(w), y = shape_of(b.w());
        u32 np = 0, np0 = 0; int nt = 0;
        for (u32 j : w.routes[id_index(a.pl)]) { np += w.settlements[j].population; np0 += b.w().settlements[j].population; ++nt; }
        const i64 live = n - empty;
        double heads = 0; { size_t hh = 0; for (auto& o : w.settlements) if (o.id != a.pl) { heads += o.population; hh += o.households.size(); } heads /= (double)std::max<size_t>(hh, 1); }
        std::printf("D %3d %3u %2zu | came %2d left %d,%d,%d | raid %d,%d,%d dead %d lost %d help %d taken %d fire %d lair %d | food %.2f/%.2f days %.0f | safe %.2f/%.2f | empty %.2f | realm %d hold %zu unrest %.2f tier %d | W %u/%u R %u/%u E %.2f/%.2f T %.2f/%.2f g %.2f/%.2f c %.2f/%.2f | nb %u/%u | hh %.2f/%.2f | %.3f/%.3f\n",
                    d * 10, s.population, s.households.size(), (int)came, (int)roof, (int)hunger, (int)fear, (int)rob, (int)beast, (int)war, (int)dead, (int)lost, (int)help, (int)taken, (int)fires, (int)lair,
                    live ? fm : 0, live ? fs / (double)live : 0, live ? store / (double)live : 0, sm, sa / (double)n, (double)empty / (double)n, (int)id_serial(s.owner), s.owner ? w.faction(s.owner).settlements.size() : 0,
                    fd(s.unrest), s.tier, x.pop, y.pop, x.realms, y.realms, x.eff, y.eff, x.top, y.top, x.glut, y.glut, x.ceiling, y.ceiling, np, np0, s.households.empty() ? 0.0 : (double)s.population / (double)s.households.size(), heads, ta / (d * 10), tb / (d * 10));
        std::fflush(stdout);
    }
    std::printf("END %s %d %s founder alive %d active %d broken: %s\n", preset.c_str(), (int)seed, scene.c_str(), (int)!!(a.w().person(a.me).flags & PF_ALIVE), (int)!!(a.w().slot_row(0)->flags & PSF_ACTIVE), bad.empty() ? "nothing" : bad.c_str());
    return bad.empty() ? 0 : 1;
}

// `--bands PRESET YEARS SEEDS...`: four histories of each seed, played with a player in the world: as it was, with one sack of
// grain more in the home town's store (the smallest cause there is), and with a place that is kept or stands empty.
int bands(const std::string& preset, int years, const std::vector<u64>& seeds) {
    static const char* kind[4] = {"none", "sack", "kept", "bare"};
    for (u64 seed : seeds) for (int k = 0; k < 4; ++k) {
        Game g;
        if (!g.start(preset, seed)) return 2;
        if (k == 1) g.ch.world_mut().settlement(g.home).stock[GOOD_STAPLE] += fxl_from_int(50);
        if (k >= 2 && !g.found(6, k == 2 ? 2000 : 0)) return 2;
        const Tick t0 = 2 * TICKS_PER_YEAR + 8 * TICKS_PER_DAY;
        u32 pop10 = 0; double cpu = 0;
        for (int y = 10; y <= years; y += y >= 100 ? 50 : 10) {
            const auto T = std::chrono::steady_clock::now();
            g.ch.run_until(t0 + (Tick)y * TICKS_PER_YEAR, nullptr);
            cpu += secs(T);
            const Shape x = shape_of(g.w());
            if (y == 10) pop10 = x.pop;
            if (y != 10 && y != 50 && y % 100) continue;
            u32 near = 0; int wars = 0, taken = 0;
            for (u32 j : g.w().routes[id_index(g.home)]) if (!g.w().place_of(g.w().settlements[j].id)) near += g.w().settlements[j].population;
            for (const Event& e : g.w().events) { wars += e.kind == EK_WAR_DECLARED; taken += e.kind == EK_SETTLEMENT_CAPTURED; }
            std::printf("B %s %d %s %d pop %u rel %.3f realms %u eff %.3f top %.3f glut %.3f dear %.3f home %u near %u wars %d taken %d events %zu cpu %.4f %s\n", preset.c_str(), (int)seed, kind[k], y, x.pop,
                        (double)x.pop / pop10, x.realms, x.eff, x.top, x.glut, x.ceiling, g.w().settlement(g.home).population, near, wars, taken, g.w().events.size(), cpu / y, broken(g.w()).c_str());
            std::fflush(stdout);
        }
    }
    return 0;
}

const Settlement& next_town(const World& w, const Settlement& s) {
    size_t best = 0; i64 bd = -1;
    for (size_t i = 0; i < w.settlements.size(); ++i) {
        const Settlement& o = w.settlements[i];
        if (w.place_of(o.id)) continue;
        const i64 dx = (i64)o.x - s.x, dz = (i64)o.z - s.z, d = dx * dx + dz * dz;
        if (bd < 0 || d < bd) { bd = d; best = i; }
    }
    return w.settlements[best];
}

// Does the den `id` hunt round `town`?
bool lair_ground(const World& w, EntityId id, EntityId town) {
    if (id_type(id) != T_SITE || w.site(id).kind != SR_LAIR) return false;
    const Site& l = w.site(id);
    return w.settlements[w.map.nearest[(size_t)w.map.cell_of(l.cell_x, l.cell_z)]].id == town;
}

std::vector<double> g_stores;      // the fullest store of each life, in years of food
void lives(const std::string& preset, u64 seed, int years) {
    const std::string who = preset + " " + num((i64)seed) + ": ";
    Game g;
    if (!g.start(preset, seed) || !g.found(6, 2000)) { check(false, "life.founded", who); return; }
    const World& w = g.w();
    const Tick t0 = 2 * TICKS_PER_YEAR + 8 * TICKS_PER_DAY;
    std::vector<EntityId> were;
    std::vector<u32> ate;
    size_t seen = w.events.size(), known = w.households.size(), most_hh = 0; u32 most = 0; double days_in = 0, most_store = 0;
    int asked = 0, unasked = 0, went = 0, untrue = 0, beasts = 0, twice = 0, dens = 0;
    std::string bad;
    for (int d = 1; d <= years * 360; ++d) {
        World& m = g.ch.world_mut();
        if (plant("deserted") && d == 3600) m.places[0].hearth = 0;
        if (plant("people")) m.places[0].homes = 24;
        if (plant("store") && d % 30 == 0) m.settlement(g.pl).stock[GOOD_STAPLE] += fxl_from_int(9000);
        if (plant("crowd") && d == 400) for (EntityId h : w.settlement(g.home).households) {
            bool free = true; for (auto& q : w.household(h).members) if (q.promoted_id) free = false;
            if (free) { apply_command(m, Command{g.home, 0, OP_MIGRATE, 0, h, {(i64)g.pl, 0, 0, 0}, 0, 0, 0, 0}, nullptr); break; }
        }
        if (plant("dangling") && d == 720 && !m.places[0].settlers.empty()) m.places[0].settlers[0].event = 0;
        const std::vector<fx> safe = [&] { std::vector<fx> v; for (auto& s : w.settlements) v.push_back(s.safety); return v; }();
        const fx fed = w.settlement(g.pl).food_security;                  // as they saw it when they made up their minds
        g.ch.run_until(t0 + (Tick)d * TICKS_PER_DAY, nullptr);
        const Settlement& s = w.settlement(g.pl);
        if (d > 3600) days_in += s.population > 0;
        most_hh = std::max(most_hh, s.households.size()); most = std::max(most, s.population);
        // For the most who ate there within the year: when all but one have fled, what the many laid in is no harvest of the one.
        ate.push_back(s.population);
        const u32 mouths = *std::max_element(ate.end() - (long)std::min<size_t>(ate.size(), 360), ate.end());
        if (d > 3600 && mouths) most_store = std::max(most_store, (double)fxl_floor(s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE]) / (mouths * 360.0));
        for (EntityId h : s.households)                                  // who is here, was not here yesterday, and is no new house
            if (id_index(h) < known && !std::count(were.begin(), were.end(), h)) {
                bool told = false;
                for (const Settler& q : w.places[0].settlers) if (q.household == h) told = true;
                ++(told ? asked : unasked);
            }
        were = s.households; known = w.households.size();
        for (; seen < w.events.size(); ++seen) {
            const Event& e = w.events[seen];
            if (e.kind == EK_MONSTER_RAID) ++dens;
            if (e.place != g.pl) continue;
            if (e.kind == EK_HOUSEHOLD_LEFT) {
                ++went;
                fx there = safe[id_index(e.actors[1].id)], here = std::min(safe[id_index(g.pl)], s.safety);
                if (plant("untrue")) there = 0;
                const bool lain_before = s.besieger != 0;                // a siege drives people out whatever the next town is like
                if (e.subkind == PWHY_FEAR && !lain_before && there <= here) ++untrue;
                if (e.subkind == PWHY_HUNGER && (fed >= FXR(15, 100) || plant("untrue"))) ++untrue;
            }
            if (e.kind == EK_PLACE_RAIDED && (e.subkind == CH_BEASTS || plant("twice"))) {
                ++beasts;
                const EntityId den = e.actors[1].id;
                bool both = plant("twice");
                for (const Event& o : w.events) if (o.tick == e.tick && o.kind == EK_MONSTER_RAID && o.actors[1].id == den) both = true;
                if (both || !lair_ground(w, den, next_town(w, s).id)) ++twice;
            }
        }
        if (d % 360 == 0 && bad.empty()) bad = broken(w);
    }
    const Place& p = w.places[0];
    check(days_in >= 0.85 * (years - 10) * 360, "life.does_not_stand_empty", who + "lived in " + num((i64)(100 * days_in / ((years - 10) * 360))) + " days of 100, " + num(w.settlement(g.pl).population) + " people at the end; came " + num(p.came) + ", left " + num(p.left));
    check(most_hh <= 6 + 3 && most <= 6 * 9, "life.no_people_machine", who + "at most " + num(most) + " people in " + num((i64)most_hh) + " households, for 6 houses");
    // One world in thirty holds more than four years' food for a while (fifteen ploughs on rich land, twenty mouths), so one run is held
    // to five, and the runs together to two years in the middle (food_in_the_middle below).
    g_stores.push_back(most_store);
    check(most_store <= 5.0, "life.no_food_machine", who + "at most " + num((i64)(most_store * 12)) + " months of food in store");
    check(unasked == 0 && asked >= p.came / 2, "life.nobody_moves_in_unasked", who + num(asked) + " told, " + num(unasked) + " not");
    check(untrue == 0, "life.they_leave_for_true_reasons", who + num(went) + " went, " + num(untrue) + " for nothing");
    check(twice == 0, "safety.one_raid_one_victim", who + num(beasts) + " raids of dens on the place, " + num(dens) + " on towns");
    check(bad.empty(), "life.nothing_dangles", who + (bad.empty() ? "a look every year" : bad));
}

void one_owner() {
    Game g;
    if (!g.start("old_empire", 3) || !g.found(6, 2000)) { check(false, "safety.founded"); return; }
    World& m = g.ch.world_mut();
    fx low = FX_ONE, high = 0;
    for (int d = 0; d < 150; ++d) {
        // The country held as it is, and quiet: only the rules of the place's safety are left to move it.
        m.province(m.settlement(g.pl).province).danger = FX_ONE;
        const EntityId town = next_town(m, m.settlement(g.pl)).id;
        m.settlement(town).safety = FXR(6, 10);
        for (Site& s : m.sites) if (s.kind == SR_LAIR) { s.population = 0; s.threat = 0; s.last_entered_tick = m.tick; }
        m.places[0].last_raid = -1; m.settlement(g.pl).stock[GOOD_STAPLE] = m.settlement(g.pl).stock[GOOD_FARE] = 0;
        g.ch.run_until(m.tick + TICKS_PER_DAY, nullptr);
        if (plant("two_owners") && d % 10 == 0) m.settlement(g.pl).safety += fx_mul(FXR(6, 10) - m.settlement(g.pl).safety, FXR(4, 100));
        if (d >= 120) { low = std::min(low, m.settlement(g.pl).safety); high = std::max(high, m.settlement(g.pl).safety); }
    }
    check(high - low <= 8 && high < FXR(3, 10), "safety.one_owner", "at rest between " + num(low) + " and " + num(high) + " of 65536 for a month");
}

// A fright is not a flight. The robbers are played by hand: `raids` of them two months apart, each beaten off when `held`,
// with the next towns as safe as `next`. How many households ran in the forty days after the last, and do they still come?
struct Fright { int ran = 0; bool shunned = false, forgiven = false, ok = false; };
Fright frighten(int raids, bool held, fx next) {
    Fright out;
    Game g;
    if (!g.start("old_empire", 3, {{"economy.caravan_raid_rate", "0"}}) || !g.found(6, 4000)) return out;
    World& m = g.ch.world_mut();
    auto on = [&](int days, fx mine) {
        for (int d = 0; d < days; ++d) {
            m.province(m.settlement(g.pl).province).danger = FXR(1, 2);
            for (u32 j : m.routes[id_index(g.pl)]) m.settlements[j].safety = next;
            for (Site& s : m.sites) if (s.kind == SR_LAIR) { s.population = 0; s.threat = 0; s.last_entered_tick = m.tick; }
            m.settlement(g.pl).stock[GOOD_STAPLE] = fxl_from_int(4000);
            if (mine) m.settlement(g.pl).safety = mine;
            g.ch.run_until(m.tick + TICKS_PER_DAY, nullptr);
        }
    };
    on(400, 0);
    if (m.settlement(g.pl).households.size() < 3) return out;
    const u16 left = m.places[0].left;
    for (int k = 0; k < raids; ++k) {
        on(60, 0);
        m.places[0].last_raid = m.tick;
        const EventId ev = m.emit(EK_PLACE_RAIDED, g.pl, {{g.pl, AR_VICTIM}, {0, AR_AGENT}, {g.me, AR_VICTIM}}, 0, 0, FXR(4, 10), FXR(45, 100), 10, 0);
        m.events.back().subkind = CH_BANDITS;
        if (held) g.act(g.pl, PLA_ANSWER, {(i64)ev, 1000});
    }
    on(40, FXR(18, 100));
    for (const Event& e : m.events) if (e.kind == EK_HOUSEHOLD_LEFT && e.place == g.pl && e.subkind == PWHY_FEAR) ++out.ran;
    out.ok = m.places[0].left >= left;
    on(50, 0);
    out.shunned = place_needs(m, m.places[0]) & PN_SAFETY;
    on(300, 0);
    out.forgiven = !(place_needs(m, m.places[0]) & PN_SAFETY);
    return out;
}
void frights() {
    const fx safe = FXR(7, 10), worse = FXR(3, 10);                       // of the next towns
    const Fright once = frighten(plant("once") ? 2 : 1, false, safe), often = frighten(plant("often") ? 1 : 2, false, safe),
                 held = frighten(2, !plant("held"), safe), nowhere = frighten(2, false, plant("nowhere") ? safe : worse);
    check(once.ok && !once.ran && !once.shunned, "fright.one_raid_is_sat_out", num(once.ran) + " households ran");
    check(often.ok && often.ran && often.shunned && often.forgiven, "fright.robbed_again_they_go", num(often.ran) + " households ran" + (often.shunned ? ", nobody new comes" : "") + (often.forgiven ? ", until a year has passed" : ""));
    check(held.ok && !held.ran && !held.shunned, "fright.a_place_defended_is_kept", num(held.ran) + " households ran");
    check(nowhere.ok && !nowhere.ran, "fright.not_to_a_worse_town", num(nowhere.ran) + " households ran");
}

void empty_houses() {
    Game g;
    if (!g.start("old_empire", 4) || !g.found(6, 0)) { check(false, "empty.founded"); return; }
    const World& w = g.w();
    const Tick t0 = w.tick;
    int off = 0, court = 0, lords = 0; EntityId last = w.settlement(g.pl).owner;
    for (int d = 1; d <= 120 * 36; ++d) {
        g.ch.run_until(t0 + (Tick)d * 10 * TICKS_PER_DAY, nullptr);
        const Settlement& s = w.settlement(g.pl);
        g.ch.world_mut().settlement(g.pl).stock[GOOD_STAPLE] = 0;
        if (s.population) continue;
        if (s.owner != last) { ++lords; last = s.owner; }
        if (s.owner != next_town(w, s).owner || plant("other_lord")) ++off;       // (it follows at midnight, so one look may be hours early)
        for (const Faction& f : w.factions) if ((f.flags & FF_ALIVE) && (f.capital == g.pl || (plant("court") && f.capital == next_town(w, s).id))) ++court;
    }
    int taken = 0, wars = 0;
    for (const Event& e : w.events) if (e.kind == EK_SETTLEMENT_CAPTURED) { ++wars; taken += e.place == g.pl || plant("prize"); }
    check(taken == 0 && wars > 5, "empty.no_prize_of_war", num(taken) + " of " + num(wars) + " towns taken in 120 years were the empty place");
    check(off <= lords && lords > 0, "empty.held_with_the_next_town", num(lords) + " new lords, each with the town");
    check(court == 0, "empty.no_court");
}

void turns() {
    Game g;
    if (!g.start("old_empire", 3) || !g.found(6, 2000)) { check(false, "turn.founded"); return; }
    World& m = g.ch.world_mut();
    auto on = [&](int years) { g.ch.run_until(m.tick + (Tick)years * TICKS_PER_YEAR, nullptr); };
    auto stands = [&](const char* tag, bool also, const std::string& d) {
        if (plant(tag)) { if (std::string(tag) == "turn.neighbours_die") m.places[0].settlers.push_back(Settler{}); else also = false; }
        const std::string b = broken(m);
        check(b.empty() && also, tag, d + (b.empty() ? "" : "; " + b));
    };
    on(3);
    g.hand_on("Ada Quillfeather");
    on(2);
    stands("turn.handed_on", m.places[0].founder == g.me && m.settlement(g.pl).population > 0 && theme::person_name(m, g.me) == "Ada Quillfeather", "the heir holds it, " + num(m.settlement(g.pl).population) + " people");
    m.kill_person(g.me, m.emit(EK_DEATH, g.home, {{g.me, AR_VICTIM}}, 0, 0, FX_ONE, FXR(3, 10)));
    on(5);
    stands("turn.founder_dies", m.settlement(g.pl).population > 0 && !(m.person(m.places[0].founder).flags & PF_ALIVE), num(m.settlement(g.pl).population) + " people five years after");
    // Its realm falls to another at one stroke, the place among its lands.
    const EntityId was = m.settlement(g.pl).owner; EntityId next = 0;
    for (const Faction& f : m.factions) if (!next && (f.flags & FF_ALIVE) && f.id != was && !f.settlements.empty()) next = f.id;
    const EventId fell = m.emit(EK_ANNEXED, g.home, {{next, AR_AGENT}, {was, AR_VICTIM}}, 0, 0, FX_ONE, FXR(9, 10));
    const std::vector<EntityId> lands = m.faction(was).settlements;
    for (EntityId s : lands) m.set_settlement_owner(s, next, fell);
    on(5);
    stands("turn.realm_falls", next && !(m.faction(was).flags & FF_ALIVE) && m.settlement(g.pl).owner != was, num((i64)lands.size()) + " towns under another crown");
    // The towns its roads lead to die out, all in one night.
    const std::vector<u32> roads = m.routes[id_index(g.pl)];
    for (u32 j : roads) {
        const std::vector<EntityId> hh = m.settlements[j].households;
        for (EntityId h : hh) {
            u32 mask = 0; for (size_t i = 0; i < m.household(h).members.size(); ++i) if (!m.household(h).members[i].promoted_id) mask |= 1u << i;
            apply_command(m, Command{m.settlements[j].id, 0, OP_HOUSEHOLD_YEAR, 0, h, {(i64)mask, 0, 0, 0}, 0, 0, 0, 0}, nullptr);
        }
        m.rebuild_settlement_cache(m.settlements[j]); m.settle_buildings(m.settlements[j].id);
    }
    for (EntityId sid : m.touched) { m.rebuild_settlement_cache(m.settlement(sid)); m.settle_buildings(sid); }
    m.touched.clear();
    u32 left = 0; for (u32 j : roads) left += m.settlements[j].population;
    // Whoever comes in the ten years after comes from a town that has people to give: 8 households the day before.
    const u16 came = m.places[0].came; int from_ghosts = 0;
    for (int d = 0; d < 3600; ++d) {
        std::vector<size_t> hh; for (auto& s : m.settlements) hh.push_back(s.households.size());
        const u16 c = m.places[0].came; const size_t ev = m.events.size();
        g.ch.run_until(m.tick + TICKS_PER_DAY, nullptr);
        if (m.places[0].came != c) for (size_t e = ev; e < m.events.size(); ++e)
            if (m.events[e].kind == EK_HOUSEHOLD_CAME && hh[id_index(m.events[e].actors[1].id)] < 8) ++from_ghosts;
    }
    stands("turn.neighbours_die", left < 40 && !from_ghosts, num(left) + " people left in the towns next to it; " + num(m.settlement(g.pl).population) + " in the place after ten years, " + num(m.places[0].came - came) + " households came, " + num(from_ghosts) + " from a dead town");
}

void same() {
    ThreadPool pool(4);
    Game a, b(&pool, 1);
    std::string err;
    if (!a.start("free_cities", 2) || !b.start("free_cities", 2) || !a.found(6, 2000) || !b.found(6, plant("threads") ? 2001 : 2000)) { check(false, "same.founded"); return; }
    const Tick t0 = 2 * TICKS_PER_YEAR + 8 * TICKS_PER_DAY, end = t0 + 60 * TICKS_PER_YEAR;
    std::vector<std::vector<u8>> snap;
    for (int y : {4, 23, 41}) {                                          // on days of the year when nothing else is saved
        a.ch.run_until(t0 + (Tick)y * TICKS_PER_YEAR + (Tick)y * 7 * TICKS_PER_DAY + 13 * TICKS_PER_HOUR, nullptr);
        snap.push_back(a.ch.save_bytes());
    }
    a.ch.run_until(end, nullptr); b.ch.run_until(end, nullptr);
    const u64 want = a.ch.state_hash(nullptr);
    check(want == b.ch.state_hash(nullptr), "same.threads_1_equals_4", "after 60 years, " + num(a.w().settlement(a.pl).population) + " people");
    int ok = 0, ok_delta = 0;
    std::vector<std::unique_ptr<Chronicle>> at;
    for (size_t i = 0; i < snap.size(); ++i) {
        at.push_back(std::make_unique<Chronicle>(nullptr, 64));
        if (!at[i]->load_bytes(snap[i], kSchema, err)) { check(false, "same.loads", err); return; }
    }
    for (size_t i = 0; i + 1 < snap.size(); ++i) {
        Chronicle base(nullptr, 64);
        if (!base.load_bytes(snap[i], kSchema, err)) break;
        std::vector<u8> d = at[i + 1]->encode_delta(base);
        if (plant("delta")) d[d.size() / 2] ^= 0x5A;
        if (!base.apply_delta(d, err)) continue;
        if (base.state_hash(nullptr) != at[i + 1]->state_hash(nullptr)) continue;
        base.run_until(end, nullptr);                                     // and the world the delta made lives on the same
        ok_delta += base.state_hash(nullptr) == want;
    }
    for (auto& c : at) {
        if (plant("save")) c->world_mut().places[0].homes = 3;
        c->run_until(end, nullptr); ok += c->state_hash(nullptr) == want;
    }
    check(ok == 3, "same.saved_and_played_on", num(ok) + " of 3");
    check(ok_delta == 2, "same.delta_and_played_on", num(ok_delta) + " of 2");
}
} // namespace

int main(int argc, char** argv) {
    if (argc >= 5 && !std::strcmp(argv[1], "--bands")) {
        std::vector<u64> v; for (int i = 4; i < argc; ++i) v.push_back((u64)std::atoi(argv[i]));
        return bands(argv[2], std::atoi(argv[3]), v);
    }
    if (argc >= 5 && !std::strcmp(argv[1], "--survey"))
        return survey(argv[2], (u64)std::atoi(argv[3]), std::atoi(argv[4]), argc > 5 ? argv[5] : "stay", argc > 6 ? std::atoi(argv[6]) : 6, argc > 7 ? std::atoi(argv[7]) : 2000, argc > 8 ? std::atoi(argv[8]) : 0);
    std::string part;
    for (int i = 1; i + 1 < argc; ++i) { if (!std::strcmp(argv[i], "--plant")) g_plant = argv[i + 1]; if (!std::strcmp(argv[i], "--part")) part = argv[i + 1]; }
    // A plant needs one short life, the test itself a century of three.
    if (part.empty() || part == "life") {
        if (g_plant.empty()) { lives("dark_age", 3, 100); lives("frontier_colonies", 1, 100); lives("free_cities", 1, 100);
            lives("free_cities", 2, 100); lives("free_cities", 3, 100); lives("frontier_colonies", 2, 100); lives("frontier_colonies", 3, 100);
            std::sort(g_stores.begin(), g_stores.end());
            const double mid = g_stores[g_stores.size() / 2];
            check(mid <= 2.0, "life.no_food_machine", "food_in_the_middle: " + num((i64)(mid * 12)) + " months in the middle of " + num((i64)g_stores.size()) + " lives");
        }
        else lives("frontier_colonies", 1, 40);
    }
    if (part.empty() || part == "safety") one_owner();
    if (part.empty() || part == "fright") frights();
    if (part.empty() || part == "empty") empty_houses();
    if (part.empty() || part == "turn") turns();
    if (part.empty() || part == "same") same();
    std::printf("places_centuries: %s (%d failure%s)\n", g_fails ? "FAIL" : "ok", g_fails, g_fails == 1 ? "" : "s");
    return g_fails ? 1 : 0;
}
