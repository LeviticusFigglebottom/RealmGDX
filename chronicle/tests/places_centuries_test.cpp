// A player's place over the centuries (SIM_CONTRACT §20.19, src/places.cpp; docs/cloud/dg/CENTURIES.md).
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
#include "pipeline.h"
#include "sites.h"
#include "theme.h"

using namespace chr;

namespace {
const std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;
std::string num(i64 v) { return std::to_string((long long)v); }
double fd(fx v) { return (double)v / (double)FX_ONE; }

// What the world is like as a whole: the figures VISION 4.2 judges.
struct Shape { u32 pop = 0, realms = 0; double eff = 0, top = 0, glut = 0, ceiling = 0; };
Shape shape_of(const World& w) {
    Shape s;
    double sum = 0, sq = 0, top = 0;
    for (const Faction& f : w.factions) if ((f.flags & FF_ALIVE) && !f.settlements.empty()) {
        const double n = (double)f.settlements.size();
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
            if (id_index(h.event) >= w.events.size() || w.event(h.event).kind != EK_HOUSEHOLD_CAME) return "settler without a coming";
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
        std::printf("D %3d %3u %2zu | came %2d left %d,%d,%d | raid %d,%d,%d dead %d lost %d help %d taken %d fire %d lair %d | food %.2f/%.2f days %.0f | safe %.2f/%.2f | empty %.2f | realm %d hold %zu unrest %.2f tier %d | W %u/%u R %u/%u E %.2f/%.2f T %.2f/%.2f g %.2f/%.2f c %.2f/%.2f | nb %u/%u | %.3f/%.3f\n",
                    d * 10, s.population, s.households.size(), (int)came, (int)roof, (int)hunger, (int)fear, (int)rob, (int)beast, (int)war, (int)dead, (int)lost, (int)help, (int)taken, (int)fires, (int)lair,
                    live ? fm : 0, live ? fs / (double)live : 0, live ? store / (double)live : 0, sm, sa / (double)n, (double)empty / (double)n, (int)id_serial(s.owner), s.owner ? w.faction(s.owner).settlements.size() : 0,
                    fd(s.unrest), s.tier, x.pop, y.pop, x.realms, y.realms, x.eff, y.eff, x.top, y.top, x.glut, y.glut, x.ceiling, y.ceiling, np, np0, ta / (d * 10), tb / (d * 10));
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
} // namespace

int main(int argc, char** argv) {
    if (argc >= 5 && !std::strcmp(argv[1], "--bands")) {
        std::vector<u64> v; for (int i = 4; i < argc; ++i) v.push_back((u64)std::atoi(argv[i]));
        return bands(argv[2], std::atoi(argv[3]), v);
    }
    if (argc >= 5 && !std::strcmp(argv[1], "--survey"))
        return survey(argv[2], (u64)std::atoi(argv[3]), std::atoi(argv[4]), argc > 5 ? argv[5] : "stay", argc > 6 ? std::atoi(argv[6]) : 6, argc > 7 ? std::atoi(argv[7]) : 2000, argc > 8 ? std::atoi(argv[8]) : 0);
    return 0;
}
