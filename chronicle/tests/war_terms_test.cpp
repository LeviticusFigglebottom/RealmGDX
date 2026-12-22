// A ruler's war (cloud U, AUDIT_2 #1; players.cpp "a ruler's war", sys_politics.cpp intent_army):
//   [1] the decree raises both hosts at once ("their realm answers in arms"); both wait at home until 08:00 the next morning;
//   [2] the realm the decree named marches out to meet the host: the two meet and fight within days, not months;
//   [3] each day the decree war's hosts are paid from the treasuries (1 coin a man);
//   [4] a second war is refused while the treasury cannot keep the hosts for a season (cant_feed);
//   [5] terms by the war's score: nothing before a battle; after it the winner takes tribute (or the loser pays);
//       the peace drops the decree, ends the upkeep, moves the coin; a town is taken or ceded at a score of 2;
//   [6] save/load in mid-war continues bit-identically.
// Planted faults (by hand, reverted; docs/cloud/u/WAR.md): no enemy host -> [1]/[2] fail; no hold -> [1] fails;
// no upkeep -> [3] fails; no feed rule -> [4] fails; terms ignoring the score -> [5] fails.
#include <cstdio>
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
bool make_world(Chronicle& ch, u64 seed) {
    Knobs k; std::string err;
    if (!k.load(kSchema, kPreset, {}, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
// A realm at peace with a bordering realm at peace, both with a capital (deterministic: lowest ids).
bool pick_pair(const World& w, EntityId& fid, EntityId& town, bool two) {
    for (auto& f : w.factions) {
        if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !f.capital || !f.wars.empty() || f.settlements.size() < 2) continue;
        if (f.treasury < fxl_from_int(2000)) continue;
        for (EntityId s : f.settlements)
            for (u32 j : w.routes[id_index(s)]) {
                const Settlement& o = w.settlements[j];
                if (!o.owner || o.owner == f.id || !(w.faction(o.owner).flags & FF_ALIVE) || w.faction(o.owner).kind != FK_REALM) continue;
                if (!w.faction(o.owner).wars.empty() || w.pacted(f.id, o.owner) || w.faction(o.owner).settlements.size() < 2) continue;
                if (w.realm_population(o.owner) < 800) continue;
                if (two) {                                       // a second bordering realm at peace with it
                    bool more = false;
                    for (EntityId s2 : f.settlements)
                        for (u32 j2 : w.routes[id_index(s2)]) {
                            const EntityId o2 = w.settlements[j2].owner;
                            if (o2 && o2 != f.id && o2 != o.owner && (w.faction(o2).flags & FF_ALIVE) && w.faction(o2).kind == FK_REALM && !w.at_war(f.id, o2) && !w.pacted(f.id, o2)) more = true;
                        }
                    if (!more) continue;
                }
                fid = f.id; town = o.id; return true;
            }
    }
    return false;
}
EntityId crown_player(Chronicle& ch, EntityId fid) {
    ch.player_join(0, ch.world().faction(fid).capital, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    EntityId pid = 0;
    for (auto& s : ch.world().slots) if (s.slot == 0) pid = s.person;
    if (pid) ch.world_mut().faction(fid).leader = pid;        // the player is the crown (the "Rule a Realm" start)
    return pid;
}
void directive(Chronicle& ch, EntityId pid, EntityId fid, u8 kind, EntityId target) {
    u32 seq = 0;
    for (auto& s : ch.world().slots) if (s.slot == 0) seq = s.last_client_seq;
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq + 1; pc.op = OP_P_DIRECTIVE;
    pc.args[0] = (i64)fid; pc.args[1] = kind; pc.args[2] = (i64)target;
    ch.submit_command(pc, ch.world().tick + 1);
    const Tick t0 = ch.world().tick;
    for (Tick t = t0 + 1; ch.world().tick == t0 && t < t0 + 120; ++t) ch.run_until(t, nullptr);   // a loaded world steps on
}
bool army_alive(const World& w, EntityId fid) { const EntityId a = w.faction(fid).army; return a && (w.party(a).flags & PTF_ALIVE); }
const Event* battle_between(const World& w, EntityId a, EntityId b, Tick since) {
    for (size_t i = w.events.size(); i-- > 0;) {
        const Event& e = w.events[i];
        if (e.tick < since) break;
        if (e.kind == EK_BATTLE && ((e.actors[0].id == a && e.actors[1].id == b) || (e.actors[0].id == b && e.actors[1].id == a))) return &e;
    }
    return nullptr;
}
std::string n(i64 v) { return std::to_string(v); }
} // namespace

int main() {
    const Tick T0 = 2 * TICKS_PER_YEAR + 18 * TICKS_PER_HOUR;      // an evening, as every journey begins
    Chronicle ch(nullptr, 64);
    EntityId fid = 0, town = 0;
    for (u64 seed = 1; seed <= 6 && !fid; ++seed) {           // a world where the crown borders two realms at peace
        if (!make_world(ch, seed)) return 2;
        ch.run_until(T0, nullptr);
        if (!pick_pair(ch.world(), fid, town, true)) { fid = 0; std::printf("  (seed %llu: no crown with two neighbours at peace)\n", (unsigned long long)seed); }
    }
    check(fid != 0 || pick_pair(ch.world(), fid, town, false), "setup.pair");
    if (!fid) return 1;
    const EntityId enemy = ch.world().settlement(town).owner;
    const EntityId pid = crown_player(ch, fid);
    check(pid != 0, "setup.crown");
    const World& w = ch.world();
    // ---------------------------------------------------------------- [4a] the card's numbers before the decree
    const i64 levy = war_levy_estimate(w, fid);
    check(levy > 0 && war_feed_need(w, fid) == 0, "cost.levy_estimate_first_war_needs_no_feed", "levy " + n(levy));
    // ---------------------------------------------------------------- [1] both hosts, held to dawn
    const Tick t_decl = w.tick;
    directive(ch, pid, fid, DIR_DECLARE_WAR, town);
    check(w.at_war(fid, enemy) && directive_war(w, fid, enemy), "declare.war_and_decree");
    check(army_alive(w, fid), "declare.own_host");
    check(army_alive(w, enemy), "declare.enemy_answers_in_arms", "troops " + (army_alive(w, enemy) ? n(w.party(w.faction(enemy).army).troops) : "0"));
    if (!army_alive(w, fid) || !army_alive(w, enemy)) { std::printf("war_terms: %d failures\n", g_fails + 1); return 1; }
    const EntityId ha = w.faction(fid).army, hb = w.faction(enemy).army;
    const i32 ax = w.party(ha).x, bx = w.party(hb).x;
    const Tick dawn = t_decl - minute_of_day(t_decl) + TICKS_PER_DAY + 8 * TICKS_PER_HOUR;   // the march hour
    // ---------------------------------------------------------------- [3] upkeep (the night crosses midnight)
    const fxl tr0 = w.faction(fid).treasury, te0 = w.faction(enemy).treasury;
    const i64 up = war_upkeep_day(w, fid), upe = war_upkeep_day(w, enemy);
    ch.run_until(dawn - 1, nullptr);
    check(w.party(ha).x == ax && w.party(hb).x == bx, "hold.both_hosts_wait_for_dawn");
    check(up > 0 && w.faction(fid).treasury == tr0 - fxl_from_int(up), "upkeep.paid_at_midnight",
          n(fxl_floor(tr0)) + " -> " + n(fxl_floor(w.faction(fid).treasury)) + ", upkeep " + n(up));
    check(upe > 0 && (w.faction(enemy).treasury == te0 - fxl_from_int(upe) || (te0 < fxl_from_int(upe) && w.faction(enemy).treasury <= 0)),
          "upkeep.the_enemy_pays_too", n(fxl_floor(te0)) + " -> " + n(fxl_floor(w.faction(enemy).treasury)) + ", upkeep " + n(upe));
    // ---------------------------------------------------------------- [5a] no terms before a battle
    check(terms_check(w, fid, DIR_TERMS_TAKE_TRIBUTE, town).why == DR_TERMS && terms_check(w, fid, DIR_TERMS_WHITE, town).why == DR_TERMS &&
          terms_check(w, fid, DIR_TERMS_PAY_TRIBUTE, town).why == DR_TERMS, "terms.none_before_a_battle");
    // ---------------------------------------------------------------- [6] save in mid-war
    std::vector<u8> mid = ch.save_bytes();
    ch.run_until(dawn + 1 * TICKS_PER_HOUR + 1, nullptr);
    check(w.party(ha).x != ax || w.party(hb).x != bx || battle_between(w, fid, enemy, t_decl), "hold.march_after_dawn");
    // ---------------------------------------------------------------- [4b] the second war
    EntityId town2 = 0;
    for (EntityId s : w.faction(fid).settlements)
        for (u32 j : w.routes[id_index(s)]) {
            const EntityId o = w.settlements[j].owner;
            if (!town2 && o && o != fid && o != enemy && (w.faction(o).flags & FF_ALIVE) && w.faction(o).kind == FK_REALM && !w.at_war(fid, o) && !w.pacted(fid, o))
                town2 = w.settlements[j].id;
        }
    if (town2) {
        const fxl keep = w.faction(fid).treasury;
        ch.world_mut().faction(fid).treasury = fxl_from_int(war_feed_need(w, fid) - 1);
        check(directive_check(w, pid, fid, DIR_DECLARE_WAR, town2) == DR_CANT_FEED, "cost.second_war_cant_feed", "need " + n(war_feed_need(w, fid)));
        ch.world_mut().faction(fid).treasury = fxl_from_int(war_feed_need(w, fid));
        check(directive_check(w, pid, fid, DIR_DECLARE_WAR, town2) == DR_OK, "cost.second_war_when_fed");
        ch.world_mut().faction(fid).treasury = keep;
    } else check(true, "cost.second_war_cant_feed", "no second neighbour (skipped)");
    // ---------------------------------------------------------------- [2] the hosts meet
    const Event* b = nullptr;
    Tick t = w.tick;
    for (; t < dawn + 6 * TICKS_PER_DAY && !b; t += TICKS_PER_HOUR) { ch.run_until(t, nullptr); b = battle_between(w, fid, enemy, t_decl); }
    check(b != nullptr, "meet.battle_within_six_days", b ? ("after " + n((b->tick - dawn) / TICKS_PER_HOUR) + " h of march") : "none");
    if (!b) { std::printf("war_terms: %d failures\n", g_fails); return 1; }
    const bool won = b->actors[0].id == fid;
    i32 sw = 0, sl = 0;
    const i32 sc = war_score(w, fid, enemy, &sw, &sl);
    check(sc == (won ? 1 : -1) && sw + sl == 1, "score.one_battle", "score " + n(sc));
    // ---------------------------------------------------------------- [5b] the terms
    const u8 take = won ? DIR_TERMS_TAKE_TRIBUTE : DIR_TERMS_PAY_TRIBUTE, other = won ? DIR_TERMS_PAY_TRIBUTE : DIR_TERMS_TAKE_TRIBUTE;
    const WarTerms tt = terms_check(w, fid, take, town);
    check(tt.why == DR_OK && tt.amount > 0, won ? "terms.winner_takes_tribute" : "terms.loser_pays_tribute", "amount " + n(tt.amount));
    check(terms_check(w, fid, other, town).why == DR_TERMS, "terms.not_the_other_way");
    check(terms_check(w, fid, won ? DIR_TERMS_TAKE_TOWN : DIR_TERMS_CEDE_TOWN, town).why == DR_TERMS, "terms.a_town_needs_two");
    check(terms_check(w, fid, DIR_TERMS_WHITE, town).why == (won ? DR_OK : DR_TERMS), "terms.white_for_the_winner_only");
    const fxl ta = w.faction(fid).treasury, tb = w.faction(enemy).treasury;
    directive(ch, pid, fid, take, town);
    const i64 da = fxl_floor(w.faction(fid).treasury - ta), db = fxl_floor(w.faction(enemy).treasury - tb);
    check(!w.at_war(fid, enemy), "terms.peace");
    check(da == (won ? tt.amount : -tt.amount) && db == -da, "terms.coin_moves", n(da) + " / " + n(db));
    check(!directive_war(w, fid, enemy) && w.directive_of(fid, DIR_DECLARE_WAR) == nullptr, "terms.decree_dropped");
    const fxl after = w.faction(fid).treasury;
    ch.run_until(w.tick + 2 * TICKS_PER_DAY, nullptr);
    check(w.faction(fid).treasury >= after - fxl_from_int(1) || !army_alive(w, fid), "terms.upkeep_ends");
    // ---------------------------------------------------------------- [5c] a town at a score of two (forced score)
    {
        Chronicle c2(nullptr, 64); std::string err;
        check(c2.load_bytes(mid, kSchema, err), "town.load", err);
        const World& w2 = c2.world();
        // Two battles' worth of victory written as the Chronicle writes them (EK_BATTLE, winner first).
        for (int k = 0; k < 2; ++k)
            c2.world_mut().emit(EK_BATTLE, 0, {{fid, AR_AGENT}, {enemy, AR_VICTIM}}, 0, 0, FX_ONE, FXR(3, 10), 10);
        EntityId etown = 0;
        for (EntityId s : w2.faction(enemy).settlements) if (s != w2.faction(enemy).capital) { etown = s; break; }
        check(war_score(w2, fid, enemy) == 2 && etown && terms_check(w2, fid, DIR_TERMS_TAKE_TOWN, etown).why == DR_OK, "town.take_at_two");
        check(terms_check(w2, fid, DIR_TERMS_TAKE_TOWN, w2.faction(enemy).capital).why == DR_BAD_SETTLEMENT, "town.never_the_capital");
        if (etown) {
            directive(c2, pid, fid, DIR_TERMS_TAKE_TOWN, etown);
            check(w2.settlement(etown).owner == fid && !w2.at_war(fid, enemy), "town.taken_and_peace",
                  "owner ok " + n(w2.settlement(etown).owner == fid) + ", diag " + n(w2.diagnostics.empty() ? -1 : w2.diagnostics.back()));
        }
    }
    // ---------------------------------------------------------------- [5d] losing: a stronger enemy host (test setup,
    // the journaled OP_DEBUG_HOST), the battle lost, the loser pays; a town is ceded at -2
    {
        Chronicle c3(nullptr, 64); std::string err;
        check(c3.load_bytes(mid, kSchema, err), "lose.load", err);
        const World& w3 = c3.world();
        JournalEntry e; e.arrival = w3.tick + 1; e.kind = JK_COMMAND;
        e.payload[0] = OP_DEBUG_HOST; e.payload[1] = (i64)w3.faction(enemy).army; e.payload[2] = 4000;
        c3.submit(e);
        c3.run_until(w3.tick + 60, nullptr);
        check(army_alive(w3, enemy) && w3.party(w3.faction(enemy).army).troops == 4000, "lose.setup_stronger_enemy");
        const Event* lb = nullptr;
        for (Tick t3 = w3.tick; t3 < dawn + 6 * TICKS_PER_DAY && !lb; t3 += TICKS_PER_HOUR) { c3.run_until(t3, nullptr); lb = battle_between(w3, fid, enemy, t_decl); }
        check(lb != nullptr && lb->actors[0].id == enemy, "lose.battle_lost");
        check(war_score(w3, fid, enemy) == -1, "lose.score_minus_one");
        const WarTerms pt = terms_check(w3, fid, DIR_TERMS_PAY_TRIBUTE, town);
        check(pt.why == DR_OK && pt.amount > 0 && terms_check(w3, fid, DIR_TERMS_WHITE, town).why == DR_TERMS &&
              terms_check(w3, fid, DIR_TERMS_CEDE_TOWN, town).why == DR_TERMS, "lose.they_demand_tribute", "amount " + n(pt.amount));
        c3.world_mut().emit(EK_BATTLE, 0, {{enemy, AR_AGENT}, {fid, AR_VICTIM}}, 0, 0, FX_ONE, FXR(3, 10), 10);
        const WarTerms ct = terms_check(w3, fid, DIR_TERMS_CEDE_TOWN, town);
        check(ct.why == DR_OK && ct.town && w3.settlement(ct.town).owner == fid && ct.town != w3.faction(fid).capital, "lose.cede_a_town_at_minus_two");
        const fx leg0 = w3.faction(fid).legitimacy;
        directive(c3, pid, fid, DIR_TERMS_CEDE_TOWN, town);
        check(!w3.at_war(fid, enemy) && ct.town && w3.settlement(ct.town).owner == enemy, "lose.town_ceded_and_peace");
        check(w3.faction(fid).legitimacy < leg0, "lose.the_crown_suffers");
    }
    // ---------------------------------------------------------------- [6] save/load bit-identical
    {
        Chronicle a(nullptr, 64), c(nullptr, 64); std::string err;
        check(a.load_bytes(mid, kSchema, err) && c.load_bytes(mid, kSchema, err), "save.load_mid_war", err);
        a.run_until(dawn + 2 * TICKS_PER_DAY, nullptr);
        c.run_until(dawn + TICKS_PER_DAY, nullptr);
        std::vector<u8> again = c.save_bytes();
        Chronicle d(nullptr, 64);
        check(d.load_bytes(again, kSchema, err), "save.reload", err);
        d.run_until(dawn + 2 * TICKS_PER_DAY, nullptr);
        check(a.state_hash(nullptr) == d.state_hash(nullptr), "save.bit_identical_after_a_reload_in_war");
    }
    std::printf("war_terms: %s (%d failures)\n", g_fails ? "FAILED" : "ok", g_fails);
    return g_fails ? 1 : 0;
}
