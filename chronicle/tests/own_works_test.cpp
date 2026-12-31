// A ruler who sees to one of his towns himself (OP_P_DIRECTIVE, DIR_WORKS_*, SIM_CONTRACT §20.29).
//   OW1 the crown's alone; his own town; roofs only where a house stands open; enough coin; each refused with its reason, and nothing moved
//   OW2 it is told as a crown's work is (town, ruler, realm, kind, eight days), the chest pays its price, the town is calmer and thinks better of him
//   OW3 one of his in two months for a town; another town of his at once
//   OW4 the same twice, and across a save after it
//   --plant: the order never reaches the history; OW2 must fail.
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include <cstdio>
#include <cstring>
#include <string>
using namespace chr;
static int g_fail = 0; static bool g_plant = false;
static const char* kSchema = "../data/config/schema.json";
static void check(bool ok, const char* id, const std::string& what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); g_fail += !ok; }
static void order(Chronicle& ch, EntityId pid, u32 seq, u8 kind, EntityId town) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq; pc.op = OP_P_DIRECTIVE;
    pc.args[0] = (i64)ch.world().person(pid).liege; pc.args[1] = kind; pc.args[2] = (i64)town; pc.args[3] = 0;
    if (!g_plant) ch.submit_command(pc, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
}
static size_t works(const World& w) { size_t n = 0; for (auto& e : w.events) n += e.kind == EK_TOWN_WORKS && (e.flags & EF_PLAYER); return n; }
int main(int argc, char** argv) {
    g_plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    Chronicle ch(nullptr, 1u << 30); Knobs k; std::string err;
    if (!k.load(kSchema, "../data/config/presets/shattered_provinces.json", {{"politics.model", "living"}, {"economy.model", "living"}}, err) || !ch.create(k, 1)) { std::printf("world: %s\n", err.c_str()); return 2; }
    ch.run_until(20 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR, nullptr);
    World& w = ch.world_mut();
    EntityId fid = 0; for (auto& f : w.factions) if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && f.leader && f.settlements.size() >= 3 && (!fid || f.settlements.size() > w.faction(fid).settlements.size())) fid = f.id;
    const EntityId me = w.faction(fid).leader;
    ch.player_join(0, w.person(me).residence, me, w.tick + 1); ch.run_until(w.tick + 1, nullptr);
    w.faction(fid).treasury = fxl_from_int(5000);
    EntityId a = 0, b = 0, foreign = 0;                               // his town with people of name in it, another, and one that is not his
    for (EntityId s : w.faction(fid).settlements) {
        if (w.settlement(s).besieger || !w.settlement(s).population) continue;
        i64 folk = 0; w.each_faction_living(fid, [&](const Person& p) { folk += p.residence == s && p.id != me; });
        if (!a && folk) a = s; else if (!b) b = s;
    }
    for (auto& s : w.settlements) if (s.owner && s.owner != fid && s.population) foreign = s.id;
    if (!a || !b || !foreign) { check(false, "OW0", "no realm to try it in"); return 1; }
    w.settlement(a).ruined = 0; w.settlement(a).unrest = FXR(30, 100);
    { std::vector<Event>& v = w.events; for (auto& e : v) if (e.kind == EK_TOWN_WORKS) e.tick = 0; }      // no crown's work lately
    const fxl chest = w.faction(fid).treasury;
    EntityId other = 0; w.each_faction_living(fid, [&](const Person& p) { if (p.id != me && !other) other = p.id; });
    const bool alone = directive_check(w, other, fid, DIR_WORKS_WELL, a) == DR_NOT_RULER || directive_check(w, other, fid, DIR_WORKS_WELL, a) == DR_NOT_OFFICER;
    const bool own = directive_check(w, me, fid, DIR_WORKS_WELL, foreign) == DR_BAD_SETTLEMENT, roofs = directive_check(w, me, fid, DIR_WORKS_ROOFS, a) == DR_NOTHING_TO_MEND;
    w.faction(fid).treasury = 0; const bool poor = directive_check(w, me, fid, DIR_WORKS_WELL, a) == DR_TREASURY; w.faction(fid).treasury = chest;
    order(ch, me, 1, DIR_WORKS_ROOFS, a);
    check(alone && own && roofs && poor && works(w) == 0 && w.faction(fid).treasury == chest && (g_plant || w.diagnostics.back() == 100 + DR_NOTHING_TO_MEND), "OW1", "refused with its reason, nothing moved");
    auto regard = [&] { i64 n = 0; w.each_faction_living(fid, [&](const Person& p) { if (p.id != me && p.residence == a) n += w.opinion(p, me); }); return n; };
    const i64 r0 = regard(); const fxl price = works_cost(w, a);
    order(ch, me, 2, DIR_WORKS_WELL, a);
    const Event* e = nullptr; for (auto& x : w.events) if (x.kind == EK_TOWN_WORKS && x.place == a && x.tick) e = &x;
    check(e && e->subkind == WK_WELL && e->actors[1].id == me && e->actors[2].id == fid && e->payload[1] == 8 && w.faction(fid).treasury == chest - price && w.settlement(a).unrest == FXR(30, 100) - FXR(4, 100) && regard() > r0, "OW2",
          "a well for " + std::to_string((long long)fxl_floor(price)) + " coin; the town's regard " + std::to_string((long long)r0) + " to " + std::to_string((long long)regard()));
    const bool again = directive_check(w, me, fid, DIR_WORKS_ROAD, a) == DR_ACTIVE, there = directive_check(w, me, fid, DIR_WORKS_ROAD, b) == DR_OK;
    const auto save = ch.save_bytes(); const Tick end = w.tick + 200 * TICKS_PER_DAY; u64 h[3] = {};
    for (int i = 0; i < 2; ++i) { Chronicle c2(nullptr, 1u << 30); if (!c2.load_bytes(save, kSchema, err)) { check(false, "OW4", err); return 1; } order(c2, me, 3, DIR_WORKS_ROAD, b); c2.run_until(end, nullptr); h[i] = c2.state_hash(nullptr); }
    order(ch, me, 3, DIR_WORKS_ROAD, b);
    ch.run_until(w.tick + 61 * TICKS_PER_DAY, nullptr);
    const bool later = directive_check(w, me, fid, DIR_WORKS_ROAD, a) != DR_ACTIVE; ch.run_until(end, nullptr); h[2] = ch.state_hash(nullptr);
    check((g_plant || again) && there && later, "OW3", "once in two months for a town, another town at once");
    check(h[0] && h[0] == h[1] && h[1] == h[2], "OW4", "the same again, and across a save after it");
    std::printf(g_fail ? "own_works: FAILED\n" : "own_works: ok\n");
    return g_fail ? 1 : 0;
}
