// Whoever spoke for a risen town before the bench (SIM_CONTRACT §20.30; economy.model=living).
//   TT1 every call has its ground: a rising that went home unheard, broke the granary open or was driven off, the day before; a hard ruler, no player; the one
//       called is who spoke for it that day, and lives; no ruler who is kind calls anybody
//   TT2 left alone every case ends once, on the day after the bench sat, by its own weight; whoever was sent away lives in another town
//   TT3 it happens in four of the six worlds at least within a century without a player, all three ends occur, and nobody hangs
//   TT4 a player: not today, not twice, not where nobody is called; let go by his word, the man thinks the world of him and the officers less; a fine paid
//       is in the crown's chest and minds no officer; against him, the other way round
//   TT5 the same twice, and across a save between the call and the bench
//   --plant: what the bench says is struck out; TT2 must fail.
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include <cstdio>
#include <cstring>
#include <functional>
#include <map>
#include <string>
using namespace chr;
static int g_fail = 0;
static const char* kSchema = "../data/config/schema.json";
static void check(bool ok, const char* id, const std::string& what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); g_fail += !ok; }
static std::string n(i64 v) { return std::to_string((long long)v); }
static bool make(Chronicle& ch, const char* p, u64 seed) {
    std::string err; Knobs k;
    if (!k.load(kSchema, std::string("../data/config/presets/") + p + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    const char* presets[] = {"daggerfall_classic", "old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "dark_age"};
    long calls = 0, bad = 0, ended = 0, wrong = 0, open_end = 0, died = 0; int worlds = 0; std::map<int, long> how; std::string line;
    for (const char* p : presets) {
        long here = 0; const int years = std::strcmp(p, "daggerfall_classic") ? 100 : 25;
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, p, 1)) return 1;
        size_t cur = 0; std::map<EventId, int> open;
        for (int d = 1; d <= years * 360; ++d) {
            ch.run_until((Tick)d * TICKS_PER_DAY, nullptr);
            const World& w = ch.world();
            for (; cur < w.events.size(); ++cur) {
                const Event& e = w.events[cur];
                if (e.kind != EK_TRIAL) continue;
                if (e.subkind == TRIAL_CALLED) {
                    ++calls; ++here; open[e.id] = d;
                    const Event& r = w.event(e.causes[0]);
                    const Person& who = w.person(e.actors[0].id);
                    const bool ground = r.kind == EK_RIOT && (r.subkind == RIOT_UNHEARD || r.subkind == RIOT_OPENED || r.subkind == RIOT_CLEARED) && r.place == e.place && d - r.tick / TICKS_PER_DAY == 1 && w.person(e.actors[1].id).traits[T_KIND] <= 10
                        && who.residence == e.place && (who.flags & PF_ALIVE) && e.payload[0] == d + 5;
                    bad += !ground;
                } else if (!plant) {
                    ++ended; ++how[e.subkind]; const Event& c = w.event(e.causes[0]);
                    const i32 g = trial_weight(w, c); const u16 want = g >= 70 ? TRIAL_SENT_AWAY : g >= 53 ? TRIAL_FINED : TRIAL_LET_GO;
                    wrong += !open.count(c.id) || d != c.payload[0] + 1 || e.subkind != want || e.actors[0].id != c.actors[0].id || (e.subkind == TRIAL_SENT_AWAY && (w.person(e.actors[0].id).residence == e.place || w.person(e.actors[0].id).residence != (EntityId)e.payload[0]));
                    open.erase(c.id);
                }
            }
        }
        for (auto& [id, d] : open) { if (d > years * 360 - 8) continue; if (ch.world().person(ch.world().event(id).actors[0].id).flags & PF_ALIVE) ++open_end; else ++died; }
        worlds += here > 0; line += std::string(" ") + p + " " + n(here) + " in " + n(years) + " years;";
    }
    check(calls > 20 && bad == 0, "TT1", n(calls) + " called, " + n(bad) + " without ground");
    check(ended > 0 && wrong == 0 && open_end == 0, "TT2", n(ended) + " ended, " + n(wrong) + " wrongly, " + n(open_end) + " never, " + n(died) + " died before it; let go " + n(how[TRIAL_LET_GO]) + ", fined " + n(how[TRIAL_FINED]) + ", sent away " + n(how[TRIAL_SENT_AWAY]));
    check(worlds >= 4 && (plant || (how[TRIAL_LET_GO] && how[TRIAL_FINED] && how[TRIAL_SENT_AWAY])), "TT3", line);
    if (plant) { std::printf("trial: FAILED\n"); return 1; }
    // ---- a player in the world
    std::vector<u8> eve; EntityId pid = 0, town = 0;
    for (u64 seed = 1; seed <= 6 && !town; ++seed) {
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "dark_age", seed)) return 1;
        ch.run_until(20 * TICKS_PER_YEAR + 9 * TICKS_PER_HOUR, nullptr);
        EntityId home = 0; for (auto& s : ch.world().settlements) if (s.owner && (!home || s.population > ch.world().settlement(home).population)) home = s.id;
        ch.player_join(0, home, 0, ch.world().tick + 1); ch.run_until(ch.world().tick + 1, nullptr);
        for (auto& s : ch.world().slots) if (s.slot == 0) pid = s.person;
        for (int d = 1; d <= 3600 && !town; ++d) {
            const size_t from = ch.world().events.size(); ch.run_until(ch.world().tick + TICKS_PER_DAY, nullptr);
            for (size_t i = from; i < ch.world().events.size(); ++i) { const Event& e = ch.world().events[i]; if (e.kind == EK_TRIAL && e.subkind == TRIAL_CALLED && !town) { town = e.place; eve = ch.save_bytes(); } }
        }
    }
    if (!town) { check(false, "TT4", "nobody called in a world he lives in"); return 1; }
    auto with = [&](const std::function<void(Chronicle&, World&)>& f) { Chronicle ch(nullptr, 1u << 30); std::string err; if (!ch.load_bytes(eve, kSchema, err)) { check(false, "load", err); return; } f(ch, ch.world_mut()); };
    auto say = [&](Chronicle& ch, u32 seq, i64 verdict, i64 side, i64 amount) { PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq; pc.op = OP_P_TRIAL; pc.args[0] = (i64)town; pc.args[1] = verdict; pc.args[2] = side; pc.args[3] = amount; ch.submit_command(pc, ch.world().tick + 1); ch.run_until(ch.world().tick + 1, nullptr); };
    auto officers = [&](const World& w) { i64 t = 0; const EntityId fid = w.settlement(town).owner; w.each_faction_living(fid, [&](const Person& q) { if (q.id != pid && (q.id == w.faction(fid).leader || q.office || q.role == ROLE_HEIR)) t += w.opinion(q, pid); }); return t; };
    bool ok = true; std::string said;
    with([&](Chronicle& ch, World& w) {
        const TrialState st = trial_state(w, town); EntityId quiet = 0; for (auto& s : w.settlements) if (s.id != town && !trial_state(w, s.id).called) quiet = s.id;
        ok = ok && trial_check(w, pid, town, TRIAL_LET_GO, TSIDE_FOR, 0) == TX_NOT_TODAY && trial_check(w, pid, quiet, TRIAL_LET_GO, TSIDE_FOR, 0) == TX_NO_TRIAL && trial_check(w, pid, town, 9, TSIDE_FOR, 0) == TX_BAD_VERDICT
            && trial_check(w, pid, town, TRIAL_LET_GO, TSIDE_PAID, 5) == TX_BAD_SIDE && trial_check(w, pid, town, TRIAL_FINED, TSIDE_PAID, 0) == TX_BAD_AMOUNT;
        ch.run_until((Tick)st.day * TICKS_PER_DAY + 10 * TICKS_PER_HOUR, nullptr);
        const i64 o = officers(w), m = w.opinion(w.person(st.who), pid); say(ch, 1, TRIAL_LET_GO, TSIDE_FOR, 0);
        const Event* e = nullptr; for (auto& x : w.events) if (x.kind == EK_TRIAL && x.place == town) e = &x;
        ok = ok && e->subkind == TRIAL_LET_GO && e->actors[3].id == pid && w.opinion(w.person(st.who), pid) >= m + 150 && officers(w) < o; said += " let go: he " + n(m) + " to " + n(w.opinion(w.person(st.who), pid)) + ", officers " + n(officers(w) - o) + ";";
        const size_t ev = w.events.size(); say(ch, 2, TRIAL_SENT_AWAY, TSIDE_AGAINST, 0); int more = 0; ch.run_until(w.tick + 4 * TICKS_PER_DAY, nullptr);
        for (size_t i = ev; i < w.events.size(); ++i) more += w.events[i].kind == EK_TRIAL && w.events[i].place == town;
        ok = ok && more == 0;
    });
    with([&](Chronicle& ch, World& w) {
        const TrialState st = trial_state(w, town); const EntityId fid = w.settlement(town).owner; const fxl chest = w.faction(fid).treasury; const i64 o = officers(w);
        say(ch, 1, TRIAL_FINED, TSIDE_PAID, 600); ok = ok && w.faction(fid).treasury == chest + fxl_from_int(600) / w.P.tax_cp_per_coin && officers(w) == o && w.person(st.who).residence == town; said += " paid: " + n(fxl_floor(w.faction(fid).treasury - chest)) + " coin;";
    });
    with([&](Chronicle& ch, World& w) {
        const TrialState st = trial_state(w, town); ch.run_until((Tick)st.day * TICKS_PER_DAY + 10 * TICKS_PER_HOUR, nullptr); const i64 o = officers(w);
        say(ch, 1, TRIAL_SENT_AWAY, TSIDE_AGAINST, 0); ok = ok && w.person(st.who).residence != town && w.opinion(w.person(st.who), pid) < -100 && officers(w) > o; said += " against: officers " + n(officers(w) - o);
    });
    check(ok, "TT4", said);
    u64 h[3] = {};
    for (int k = 0; k < 3; ++k) with([&](Chronicle& ch, World& w) {
        const Tick end = w.tick + 100 * TICKS_PER_DAY; ch.run_until(w.tick + 2 * TICKS_PER_DAY, nullptr);
        if (k < 2) { ch.run_until(end, nullptr); h[k] = ch.state_hash(nullptr); return; }
        const auto b = ch.save_bytes(); Chronicle c2(nullptr, 1u << 30); std::string err; if (!c2.load_bytes(b, kSchema, err)) { check(false, "TT5", err); return; }
        c2.run_until(end, nullptr); h[k] = c2.state_hash(nullptr);
    });
    check(h[0] && h[0] == h[1] && h[1] == h[2], "TT5", "the same again, and across a save between the call and the bench");
    std::printf(g_fail ? "trial: FAILED\n" : "trial: ok\n");
    return g_fail ? 1 : 0;
}
