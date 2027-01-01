// The common man at his ruler's court (cloud W; SIM_CONTRACT 20.8, politics.court_subjects): a strong neighbour asks a tribute of the
// ruler a player serves, and the answer is carried by him, or by the ruler's own people when the five days are up.
//   [1] a demand comes to such a court, with politics.court_subjects 0 never, and without a player in the world nothing differs
//   [2] the ruler's answer is fixed for the embassy: as it is, he pays (the treasury) or sends it home (the grievance)
//   [3] his own purse pays: peace, the neighbour has the coin, the treasury is whole
//   [4] kinder, as it was, ruder: the sting and the wars grow in that order, for the same embassies
//   [5] nobody carries it: the ruler's answer comes by itself on the fifth day
//   [6] the war that follows has that answer for its cause, and the man in it
//   [7] who may not: a second answer, a man of another realm, a ruler who is a player, an embassy that is not there
//   [8] saved in the middle and loaded: the same
//   [9] what it costs the world: wars in thirty years, with and without
// BEAR_PLANT=1: every way is taken for "as it is" -> [4] fails.
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"

using namespace chr;

namespace {
const std::string kPreset = "../data/config/presets/old_empire.json";
const std::string kSchema = "../data/config/schema.json";
int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string n(i64 v) { return std::to_string(v); }
bool alive(const World& w, EntityId f) { return f && id_index(f) < w.factions.size() && (w.faction(f).flags & FF_ALIVE); }
bool create(Chronicle& g, u64 seed, const char* subjects) {
    Knobs k; std::string err;
    if (!k.load(kSchema, kPreset, {{"politics.model", "living"}, {"politics.court_subjects", subjects}}, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return g.create(k, seed);
}
// The weakest crown whose neighbour outweighs it.
EntityId small_realm(const World& w) {
    for (auto& f : w.factions) {
        if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !f.capital || !f.leader || !f.wars.empty()) continue;
        for (EntityId s : f.settlements) for (u32 j : w.routes[id_index(s)]) {
            const EntityId o = w.settlements[j].owner;
            if (o && o != f.id && alive(w, o) && w.faction(o).kind == FK_REALM && war_power(w, o) > 2 * war_power(w, f.id) && !w.pacted(o, f.id)) return f.id;
        }
    }
    return 0;
}
EntityId join(Chronicle& g, EntityId fid) {
    g.player_join(0, g.world().faction(fid).capital, 0, g.world().tick + 1);
    g.run_until(g.world().tick + 1, nullptr);
    for (auto& s : g.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
void directive(Chronicle& ch, EntityId pid, EntityId fid, u8 kind, EntityId target) {
    u32 seq = 0;
    for (auto& s : ch.world().slots) if (s.slot == 0) seq = s.last_client_seq;
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq + 1; pc.op = OP_P_DIRECTIVE;
    pc.args[0] = (i64)fid; pc.args[1] = kind; pc.args[2] = (i64)target;
    ch.submit_command(pc, ch.world().tick + 1);
    const Tick t0 = ch.world().tick;
    for (Tick t = t0 + 1; ch.world().tick == t0 && t < t0 + 120; ++t) ch.run_until(t, nullptr);
}
struct Asked { std::vector<u8> bytes; EntityId fid = 0, pid = 0; };
}  // namespace

int main() {
    const Tick T0 = 2ll * TICKS_PER_YEAR;
    const bool plant = std::getenv("BEAR_PLANT") != nullptr;
    std::vector<Asked> all;
    int never = 0, worlds = 0;
    i64 wars_on = 0, wars_off = 0, asked_n = 0;
    for (u64 seed = 1; seed <= 6; ++seed) {
        for (int on = 0; on < 2; ++on) {
            Chronicle g(nullptr, 64);
            if (!create(g, seed, on ? "1" : "0")) return 2;
            g.run_until(T0, nullptr);
            const EntityId fid = small_realm(g.world());
            if (!fid) break;
            worlds += on;
            const EntityId pid = join(g, fid);
            const World& w = g.world();
            if (!pid || w.person(pid).liege != fid) { std::printf("NOTE seed %s: the newcomer serves another\n", n((i64)seed).c_str()); break; }
            const Tick from = w.tick;
            for (int d = 0; d < 30 * 360; d += 5) {
                g.run_until(from + d * TICKS_PER_DAY, nullptr);
                const EntityId now = w.person_exists(pid) && (w.person(pid).flags & PF_ALIVE) ? w.person(pid).liege : 0;
                if (!alive(w, now)) continue;
                for (auto& e : embassies(w, now)) {
                    if (!e.demand || w.tick - e.since > 5 * TICKS_PER_DAY - 1) continue;
                    if (on && all.size() < 24 && e.until - w.tick > 2 * TICKS_PER_DAY) all.push_back({g.save_bytes(), now, pid});
                    asked_n += on; never += !on;
                }
            }
            for (auto& ev : w.events) if (ev.tick >= from && ev.kind == EK_WAR_DECLARED) (on ? wars_on : wars_off)++;
        }
    }
    check(!all.empty() && never == 0, "bear.a_strong_neighbour_asks_his_ruler", n(worlds) + " worlds, 30 years each: " + n(asked_n) + " demands, without the knob " + n(never));
    check(wars_on <= wars_off * 5 / 4, "bear.what_it_costs_the_world", "wars in 30 years, all worlds: " + n(wars_on) + " with it, " + n(wars_off) + " without");
    int paid = 0, home = 0, bad = 0, wars[3] = {0, 0, 0}, lapsed = 0, named = 0, named_bad = 0, silent = 0, own_bad = 0, save_bad = 0;
    i64 sting[3] = {0, 0, 0};
    std::string err;
    for (size_t i = 0; i < all.size(); ++i) {
        const Asked& a = all[i];
        bool pays = false; EntityId from = 0;
        for (int way = 0; way < 4; ++way) {                         // 0 kinder, 1 as it is, 2 ruder, 3 his own purse
            Chronicle g(nullptr, 64);
            if (!g.load_bytes(a.bytes, kSchema, err)) { check(false, "bear.load", err); return 1; }
            World& w = g.world_mut();
            Embassy e; for (auto& x : embassies(w, a.fid)) if (x.demand) e = x;
            from = e.from; pays = court_pays(w, a.fid, e);
            const EntityId town = w.faction(from).settlements[0], me = w.faction(a.fid).leader, them = w.faction(from).leader;
            const fxl own0 = w.faction(a.fid).treasury, their0 = w.faction(from).treasury;
            const i32 op0 = w.opinion(w.person(them), me);
            static const u8 kinds[4] = {DIR_BEAR_KINDER, DIR_BEAR_AS_IS, DIR_BEAR_RUDER, DIR_BEAR_PAID};
            if (way == 0) {                                          // who may not
                bad += directive_check(w, a.pid, from, DIR_BEAR_AS_IS, town) != DR_NOT_SWORN;
                bad += directive_check(w, a.pid, a.fid, DIR_BEAR_AS_IS, w.faction(a.fid).capital) != DR_NO_PARTNER;
                bad += directive_check(w, a.pid, a.fid, DIR_PAY_DEMAND, town) == DR_OK;
            }
            directive(g, a.pid, a.fid, plant && way < 3 ? (u8)DIR_BEAR_AS_IS : kinds[way], town);
            bad += !embassies(w, a.fid).empty() && embassies(w, a.fid)[0].from == from;
            bad += directive_check(w, a.pid, a.fid, DIR_BEAR_AS_IS, town) == DR_OK;
            const bool war = w.at_war(a.fid, from);
            const fxl coin = fxl_from_int(e.coin);
            // (a minute's own business moves a treasury by little: half the sum tells the two apart)
            const bool gave = own0 - w.faction(a.fid).treasury > coin / 2, got = w.faction(from).treasury - their0 > coin / 2;
            if (way == 3) { own_bad += war || gave || !got; continue; }
            if (pays) { paid += way == 1; bad += war || !gave || !got; continue; }
            home += way == 1; bad += gave || got;
            wars[way] += war; sting[way] += op0 - w.opinion(w.person(them), me);
            if (war) {
                for (const War& x : w.faction(a.fid).wars) if (x.other == from) {
                    const Event& we = w.event(x.cause);
                    const bool ok = we.causes[0] && w.event(we.causes[0]).subkind == DIR_SEND_HOME && w.event(we.causes[0]).actors[0].id == a.pid && w.event(we.causes[0]).payload[1] == (i64)(plant ? (u8)DIR_BEAR_AS_IS : kinds[way]);
                    named += ok; named_bad += !ok;
                }
            }
        }
        if (i < 8) {                                                 // nobody goes: the fifth day
            Chronicle g(nullptr, 64), h(nullptr, 64), h2(nullptr, 64);
            g.load_bytes(a.bytes, kSchema, err); h.load_bytes(a.bytes, kSchema, err);
            const Tick t0 = g.world().tick;
            g.run_until(t0 + 7 * TICKS_PER_DAY, nullptr);
            h.run_until(t0 + TICKS_PER_DAY, nullptr);
            h2.load_bytes(h.save_bytes(), kSchema, err); h2.run_until(t0 + 7 * TICKS_PER_DAY, nullptr);
            save_bad += g.save_bytes() != h2.save_bytes();
            bool seen = false;
            for (auto& ev : g.world().events) if (ev.tick > t0 && ev.kind == EK_POLICY_ENACTED && ev.actors[1].id == a.fid && ev.actors[2].id == from) seen |= ev.subkind == (pays ? DIR_PAY_DEMAND : DIR_SEND_HOME) && ev.actors[0].id != a.pid;
            lapsed += seen; ++silent;
        }
    }
    check(paid > 0 && home > 0 && bad == 0, "bear.the_rulers_answer_as_it_is", n((i64)all.size()) + " embassies: " + n(paid) + " paid by the treasury, " + n(home) + " sent home, " + n(bad) + " wrong");
    check(own_bad == 0 && !all.empty(), "bear.his_own_purse_buys_peace", n(own_bad) + " wrong");
    check(wars[0] <= wars[1] && wars[1] <= wars[2] && wars[0] < wars[2] && sting[0] < sting[1] && sting[1] < sting[2], "bear.a_kinder_word_and_a_ruder_one",
          "wars " + n(wars[0]) + " / " + n(wars[1]) + " / " + n(wars[2]) + ", the sting " + n(sting[0]) + " / " + n(sting[1]) + " / " + n(sting[2]));
    check(silent > 0 && lapsed == silent, "bear.the_fifth_day_without_him", n(lapsed) + " of " + n(silent));
    check(named > 0 && named_bad == 0, "bear.the_war_names_the_man_who_carried_it", n(named) + " of " + n(named + named_bad));
    check(save_bad == 0, "bear.save_and_load_the_same");
    std::printf("bear: %s (%d failures)\n", g_fails ? "FAILED" : "ok", g_fails);
    return g_fails ? 1 : 0;
}
