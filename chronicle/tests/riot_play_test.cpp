// A player at a town that has risen for bread (OP_P_RIOT, SIM_CONTRACT §20.28). The same world, saved on the evening of a rising, is
// gone on with once for each way.
//   RP1 a quiet town, a wrong way, a wrong sum, a second end: refused with the reason, and nothing has moved
//   RP2 BREAD   the town's barn has just so much more; it ends that minute, by him; its people think better of him; nothing ends it a second time
//   RP3 WORD    a cart leaves a barn that night, paid from the ruler's chest and what he answered for; no grain is made
//   RP4 WORD    where the chest is empty no cart goes: none_to_send, and not a penny is taken; with enough of his own there is one
//   RP5 CROWD, WATCH: the granary open or the square empty, by who won; officers and townspeople mind it opposite ways
//   RP6 the same twice, and across a save after it
//   --plant: what he does never reaches the history; RP2, RP3 and RP5 must fail.
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include <cstdio>
#include <cstring>
#include <functional>
#include <string>
using namespace chr;
static int g_fail = 0; static bool g_plant = false;
static const char* kSchema = "../data/config/schema.json";
static void check(bool ok, const char* id, const std::string& what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); g_fail += !ok; }
static std::string n(i64 v) { return std::to_string((long long)v); }
static void act(Chronicle& ch, EntityId pid, u32 seq, EntityId town, i64 way, i64 amount) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq; pc.op = OP_P_RIOT;
    pc.args[0] = (i64)town; pc.args[1] = way; pc.args[2] = amount; pc.args[3] = 0;
    if (!g_plant) ch.submit_command(pc, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
}
static const Event* last_riot(const World& w, EntityId town) { for (size_t i = w.events.size(); i > 0; --i) if (w.events[i - 1].kind == EK_RIOT && w.events[i - 1].place == town) return &w.events[i - 1]; return nullptr; }
static fxl grain(const World& w) { fxl g = 0; for (auto& s : w.settlements) g += s.stock[GOOD_STAPLE]; for (auto& p : w.parties) if (p.flags & PTF_ALIVE) g += p.cargo[GOOD_STAPLE]; return g; }
static i64 reject(const World& w) { return w.diagnostics.size() >= 4 ? w.diagnostics.back() : 0; }
// What the town's own people of name, and the realm's officers, think of him: two sums.
static std::pair<i64, i64> regard(const World& w, EntityId town, EntityId pid) {
    i64 a = 0, b = 0; const EntityId fid = w.settlement(town).owner;
    w.each_faction_living(fid, [&](const Person& p) {
        if (p.id == pid) return;
        const bool officer = p.id == w.faction(fid).leader || p.office || p.role == ROLE_RULER || p.role == ROLE_HEIR;
        if (officer) b += w.opinion(p, pid); else if (p.residence == town) a += w.opinion(p, pid);
    });
    return {a, b};
}
int main(int argc, char** argv) {
    g_plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    std::vector<u8> eve; EntityId pid = 0, town = 0; int day = 0; u64 seed = 0;
    for (seed = 1; seed <= 6 && !town; ++seed) {                       // the first rising in a world he lives in, of a town whose ruler could still send a cart
        Chronicle ch(nullptr, 1u << 30); Knobs k; std::string err;
        if (!k.load(kSchema, "../data/config/presets/dark_age.json", {{"politics.model", "living"}, {"economy.model", "living"}}, err) || !ch.create(k, seed)) { std::printf("world: %s\n", err.c_str()); return 2; }
        ch.run_until(20 * TICKS_PER_YEAR + 9 * TICKS_PER_HOUR, nullptr);
        EntityId home = 0; for (auto& s : ch.world().settlements) if (s.population > 200 && s.owner && (!home || s.population > ch.world().settlement(home).population)) home = s.id;
        ch.player_join(0, home, 0, ch.world().tick + 1); ch.run_until(ch.world().tick + 1, nullptr);
        for (auto& s : ch.world().slots) if (s.slot == 0) pid = s.person;
        for (day = 1; day <= 3600 && !town; ++day) {
            const size_t from = ch.world().events.size();
            ch.run_until(ch.world().tick + TICKS_PER_DAY, nullptr);
            for (size_t i = from; i < ch.world().events.size(); ++i) {
                const Event& e = ch.world().events[i];
                if (e.kind != EK_RIOT || e.subkind != RIOT_ROSE) continue;
                i64 folk = 0; ch.world().each_faction_living(ch.world().settlement(e.place).owner, [&](const Person& p) { folk += p.residence == e.place && p.id != ch.world().faction(ch.world().settlement(e.place).owner).leader && !p.office && p.role != ROLE_HEIR; });
                if (riot_state(ch.world(), e.place, 0).load > 0 && folk > 0 && ch.world().person(pid).flags & PF_ALIVE) { town = e.place; eve = ch.save_bytes(); break; }
            }
        }
    }
    if (!town) { check(false, "RP0", "no rising found to stand at"); return 1; }
    std::printf("     dark_age seed %llu, day %d after he came\n", (unsigned long long)seed - 1, day - 1);
    auto with = [&](const std::function<void(Chronicle&, World&)>& f) { Chronicle ch(nullptr, 1u << 30); std::string err; if (!ch.load_bytes(eve, kSchema, err)) { check(false, "load", err); return; } f(ch, ch.world_mut()); };
    // ---- RP1
    with([&](Chronicle& ch, World& w) {
        EntityId quiet = 0; for (auto& s : w.settlements) if (s.id != town && s.owner && s.population > 100 && !riot_state(w, s.id, 0).rose) quiet = s.id;
        const bool why = riot_check(w, pid, quiet, RWAY_BREAD, 5) == RX_NO_RIOT && riot_check(w, pid, town, 9, 5) == RX_BAD_WAY && riot_check(w, pid, town, RWAY_BREAD, 0) == RX_BAD_AMOUNT
            && riot_check(w, pid, town, RWAY_CROWD, 2) == RX_BAD_AMOUNT && riot_check(w, 0, town, RWAY_BREAD, 5) == RX_NO_ACTOR && riot_check(w, pid, pid, RWAY_BREAD, 5) == RX_BAD_TOWN && riot_check(w, pid, town, RWAY_BREAD, 5) == RX_OK;
        const fxl before = w.settlement(quiet).stock[GOOD_STAPLE]; const size_t ev = w.events.size();
        act(ch, pid, 1, quiet, RWAY_BREAD, 5);
        const bool told = g_plant || reject(w) == 700 + RX_NO_RIOT, still = w.settlement(quiet).stock[GOOD_STAPLE] == before && (w.events.size() == ev || !last_riot(w, quiet) || last_riot(w, quiet)->subkind == RIOT_ROSE);
        act(ch, pid, 2, town, RWAY_BREAD, 40);
        const size_t one = w.events.size(); act(ch, pid, 3, town, RWAY_WATCH, 1);
        check(why && told && still && (g_plant || (reject(w) == 700 + RX_NO_RIOT && w.events.size() == one)), "RP1", "refused with its reason, nothing moved; a second end is refused");
    });
    // ---- RP2
    with([&](Chronicle& ch, World& w) {
        const fxl bread = w.settlement(town).stock[GOOD_STAPLE]; const fx unrest = w.settlement(town).unrest; const auto r0 = regard(w, town, pid); const EventId rose = riot_state(w, town, 0).rose;
        act(ch, pid, 1, town, RWAY_BREAD, 40);
        const Event* e = last_riot(w, town);
        const bool ended = e && e->subkind == RIOT_GIVEN && e->causes[0] == rose && e->actors[3].id == pid && e->payload[0] == 40;
        const bool more = w.settlement(town).stock[GOOD_STAPLE] == bread + fxl_from_int(40) && w.settlement(town).unrest <= unrest; const auto r1 = regard(w, town, pid);
        int again = 0; const size_t at = w.events.size(); ch.run_until(w.tick + 6 * TICKS_PER_DAY, nullptr);
        for (size_t i = at; i < w.events.size(); ++i) again += w.events[i].kind == EK_RIOT && w.events[i].place == town;
        check(ended && more && r1.first > r0.first && again == 0, "RP2", "40 measures more in the barn, over by him; the town's regard " + n(r0.first) + " to " + n(r1.first) + "; ended again " + n(again) + " times");
    });
    // ---- RP3
    with([&](Chronicle& ch, World& w) {
        const fxl all = grain(w), chest = w.faction(w.settlement(town).owner).treasury;
        act(ch, pid, 1, town, RWAY_WORD, 500);
        const fxl left = w.faction(w.settlement(town).owner).treasury;
        bool cart = false; for (auto& q : w.parties) cart |= (q.flags & PTF_RELIEF) && q.goal == town && q.cargo[GOOD_STAPLE] > 0;
        const Event* e = last_riot(w, town);
        check(cart && all == grain(w) && left >= 0 && left < chest + fxl_from_int(50) && left != chest && e->subkind == RIOT_HEARD && e->actors[3].id == pid, "RP3", "a cart is on the road; the chest " + n(fxl_floor(chest)) + " to " + n(fxl_floor(left)) + ", no grain made");
    });
    // ---- RP4
    with([&](Chronicle& ch, World& w) {
        Faction& f = w.faction(w.settlement(town).owner); f.treasury = 0;
        const RiotState none = riot_state(w, town, 0), some = riot_state(w, town, 200000);
        act(ch, pid, 1, town, RWAY_WORD, 1);
        const bool no = (g_plant || reject(w) == 700 + RX_NO_CART) && f.treasury == 0 && last_riot(w, town)->subkind == RIOT_ROSE;
        act(ch, pid, 2, town, RWAY_WORD, 200000);
        check(none.rose && !none.load && some.load > 0 && no && (g_plant || last_riot(w, town)->subkind == RIOT_HEARD), "RP4", "an empty chest sends nothing and takes nothing; answered for, " + n(some.load) + " measures in " + n(some.days) + " days");
    });
    // ---- RP5
    std::string line; bool sides = true;
    for (int way : {RWAY_CROWD, RWAY_WATCH}) for (int won : {1, 0}) with([&](Chronicle& ch, World& w) {
        const auto r0 = regard(w, town, pid); act(ch, pid, 1, town, way, won); const auto r1 = regard(w, town, pid);
        const u16 want = (way == RWAY_CROWD) == (won == 1) ? RIOT_OPENED : RIOT_CLEARED; const Event* e = last_riot(w, town);
        sides = sides && e->subkind == want && (way == RWAY_CROWD ? r1.first > r0.first && r1.second < r0.second : r1.first < r0.first && r1.second > r0.second);
        line += std::string(way == RWAY_CROWD ? " crowd" : " watch") + (won ? " won" : " lost") + ": town " + n(r1.first - r0.first) + ", officers " + n(r1.second - r0.second) + ";";
    });
    check(sides, "RP5", line);
    // ---- RP6
    u64 h[3] = {};
    for (int k = 0; k < 3; ++k) with([&](Chronicle& ch, World& w) {
        act(ch, pid, 1, town, RWAY_WORD, 500); const Tick end = w.tick + 120 * TICKS_PER_DAY;
        if (k < 2) { ch.run_until(end, nullptr); h[k] = ch.state_hash(nullptr); return; }
        const auto b = ch.save_bytes(); Chronicle c2(nullptr, 1u << 30); std::string err;
        if (!c2.load_bytes(b, kSchema, err)) { check(false, "RP6", err); return; }
        c2.run_until(end, nullptr); h[k] = c2.state_hash(nullptr);
    });
    check(h[0] && h[0] == h[1] && h[1] == h[2], "RP6", "the same again, and across a save after it");
    std::printf(g_fail ? "riot_play: FAILED\n" : "riot_play: ok\n");
    return g_fail ? 1 : 0;
}
