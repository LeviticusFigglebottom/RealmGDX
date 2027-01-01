// A ruler's war (cloud U, AUDIT_2 #1; players.cpp "a ruler's war", sys_politics.cpp intent_army):
//   [1] the decree raises both hosts at once ("their realm answers in arms"); both wait at home until 08:00 the next morning;
//   [2] the realm the decree named marches out to meet the host: the two meet and fight within days, not months;
//   [3] each day the decree war's hosts are paid from the treasuries (1 coin a man);
//   [4] a second war is refused while the treasury cannot keep the hosts for a season (cant_feed);
//   [5] terms by the war's score: nothing before a battle; after it the winner takes tribute (or the loser pays);
//       the peace drops the decree, ends the upkeep, moves the coin; a town is taken or ceded at a score of 2;
//   [6] save/load in mid-war continues bit-identically;
//   [7] neighbours who fear the declaring realm are named before the march, join the enemy's host at it, once, and
//       leave an equal alone; the heralds may be called back until then, at the cost of standing;
//   [8] under the walls of a player's capital the victor dictates a peace (land, coin) and the reign goes on; only a
//       realm with one town and an empty chest falls, and the player lives on as a subject.
//   [9] politics.war_levy_floor_share: a realm's fewest hands follow its people, from 40 to 120; at 0 they are 40.
//   [10] a player's days at the walls (BP_SIEGE): a storm won does a third of the siege, walls held buy time, a sally won
//       raises it and counts as a battle won, the gates open only past half; the same act replays the same.
//   [11] a small crown's league (DIR_CALL_LEAGUE): those who would answer are named with their men and the price; it binds them
//       by treaty, costs coin and the strong neighbour's good will, and their men march in the caller's host.
//   [12] a player's ruler is not killed by the dice of a battle he never saw.   [13] a war another ruler brings to a player's
//       realm is held like a decree war.   [14] a league partner's call to arms: answered, refused, or left three days.
//   [20] a player's deed is known at once where it was done, and elsewhere when word has come (SPEC_LEDGER G052).
//   [19] sieges, causes of war and coups in worlds without a player (SPEC_LEDGER S02, S04, S06).
//   [18] embassies at his court: a tribute asked, a pact offered, silence, politics.court_initiative 0.
//   [17] envoys: a gift, a pact, a friend's defence both ways, a broken word.
//   [16] a realm that is losing to him does not end the war for nothing.
//   [15] sixty years on, a player's realm has begun no war, league or union its ruler did not order.
// Planted faults (by hand, reverted; docs/cloud/u/WAR.md): no enemy host -> [1]/[2] fail; no hold -> [1] fails;
// no upkeep -> [3] fails; no feed rule -> [4] fails; terms ignoring the score -> [5] fails; war_answer not called -> [7] fails; war_dictate returning false -> [8] fails; the floor left at 40 -> [9] fails;
// a storm that gains nothing, a sally that never raises, a fresh host driven off by one sally, no rest for the beaten host, gates open at any time -> [10] fails.
#include <algorithm>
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
fx F0(i64 a, i64 b) { return FXR(a, b); }
bool faction_alive_test(const World& w, EntityId x) { return x && id_type(x) == T_FACTION && (w.faction(x).flags & FF_ALIVE) && w.faction(x).kind == FK_REALM; }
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
    // ---------------------------------------------------------------- [9] the floor: 40, or a share of the people up to 120
    {
        Chronicle cf(nullptr, 64); std::string err;
        check(cf.load_bytes(ch.save_bytes(), kSchema, err), "floor.load", err);
        World& m = cf.world_mut();
        std::vector<std::pair<EntityId, i64>> was;
        for (auto& f : m.factions) if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && !army_alive(m, f.id)) was.push_back({f.id, war_levy_estimate(m, f.id, true)});
        m.P.war_floor = FXR(1, 10);
        i64 raised = 0, wrong = 0, marched = 0;
        for (auto& x : was) {
            const i64 now = war_levy_estimate(m, x.first, true), want = std::max<i64>(x.second, std::clamp<i64>((i64)m.realm_population(x.first) / 10, 40, 120));
            if (now > x.second) ++raised;
            if (std::abs(now - want) > 1) ++wrong;
            if (war_answer_men(m, x.first) != std::max<i64>(40, x.second)) ++marched;
        }
        check(raised > 0 && wrong == 0, "floor.follows_the_people_between_40_and_120", n(raised) + " realms call out more, " + n(wrong) + " wrong");
        check(marched == 0, "floor.the_townsfolk_march_for_nobody_else");
    }
    // ---------------------------------------------------------------- [1a] the next morning is never the morning of the decree
    {
        const Tick day = (w.tick / TICKS_PER_DAY) * TICKS_PER_DAY, dawn = day + w.P.war_march_hour * TICKS_PER_HOUR, next = dawn + TICKS_PER_DAY;
        const Tick early = day + 6 * TICKS_PER_HOUR + 31;
        check(w.P.war_march_hour == 8 && war_march_tick(w, early) == next && war_march_tick(w, day + 18 * TICKS_PER_HOUR) == next && war_march_tick(w, dawn) == next,
              "march.declared_at_half_past_six_it_marches_tomorrow");
        check(war_march_tick(w, day + TICKS_PER_HOUR) == dawn && war_march_tick(w, day + 2 * TICKS_PER_HOUR) == dawn, "march.declared_in_the_night_it_marches_in_the_morning");
        check(early < dawn, "march.planted_the_rule_of_before_had_it_march_within_90_minutes", n(dawn - early) + " minutes");
    }
    // ---------------------------------------------------------------- [1] both hosts, held to dawn
    const std::vector<u8> peace = ch.save_bytes();            // the evening before the decree, for [12]
    const Tick t_decl = w.tick;
    directive(ch, pid, fid, DIR_DECLARE_WAR, town);
    check(w.at_war(fid, enemy) && directive_war(w, fid, enemy), "declare.war_and_decree");
    check(army_alive(w, fid), "declare.own_host");
    check(army_alive(w, enemy), "declare.enemy_answers_in_arms", "troops " + (army_alive(w, enemy) ? n(w.party(w.faction(enemy).army).troops) : "0"));
    if (!army_alive(w, fid) || !army_alive(w, enemy)) { std::printf("war_terms: %d failures\n", g_fails + 1); return 1; }
    std::vector<u8> eve = ch.save_bytes();                    // the evening of the declaration, for [7] and [8]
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
    // ---------------------------------------------------------------- [7] the neighbours answer together
    {
        Chronicle c4(nullptr, 64); std::string err;
        check(c4.load_bytes(eve, kSchema, err), "answer.load", err);
        const World& w4 = c4.world();
        JournalEntry e; e.arrival = w4.tick + 1; e.kind = JK_COMMAND;  // a great host: every neighbour is afraid
        e.payload[0] = OP_DEBUG_HOST; e.payload[1] = (i64)w4.faction(fid).army; e.payload[2] = 4000;
        c4.submit(e);
        c4.run_until(w4.tick + 60, nullptr);
        const std::vector<EntityId> who = war_answerers(w4, fid, enemy);
        check(!who.empty() && (i32)who.size() <= w4.P.war_answer_max, "answer.neighbours_named_before_the_march", n((i64)who.size()) + " would answer");
        i64 men = 0;
        for (EntityId x : who) men += war_power(w4, x);
        const i64 before = w4.party(w4.faction(enemy).army).troops;
        check(terms_check(w4, fid, DIR_RECALL_WAR, town).why == DR_OK, "answer.recall_open_before_the_march");
        std::vector<u8> night = c4.save_bytes();
        c4.run_until(dawn, nullptr);
        // An unpaid host melts by up to a twentieth at midnight.
        const i64 after = w4.party(w4.faction(enemy).army).troops;
        check(after >= before - before / 20 + men, "answer.joined_at_the_march", n(before) + " + " + n(men) + " -> " + n(after));
        i64 told = 0;
        for (auto& ev : w4.events) if (ev.kind == EK_ALLIANCE_CALL && ev.subkind == AC_WAR_ANSWERED && ev.actors[1].id == fid) ++told;
        check(told == (i64)who.size(), "answer.history_names_each", n(told));
        check(terms_check(w4, fid, DIR_RECALL_WAR, town).why == DR_TERMS, "answer.no_recall_after_the_march");
        c4.run_until(dawn + TICKS_PER_HOUR, nullptr);
        i64 told2 = 0;
        for (auto& ev : w4.events) if (ev.kind == EK_ALLIANCE_CALL && ev.subkind == AC_WAR_ANSWERED && ev.actors[1].id == fid) ++told2;
        check(told2 == told, "answer.once");
        Chronicle c5(nullptr, 64);
        check(c5.load_bytes(night, kSchema, err), "recall.load", err);
        const World& w5 = c5.world();
        const fx leg = w5.faction(fid).legitimacy;
        directive(c5, pid, fid, DIR_RECALL_WAR, town);
        check(!w5.at_war(fid, enemy) && w5.faction(fid).legitimacy < leg && !w5.directive_of(fid, DIR_DECLARE_WAR), "recall.peace_at_the_cost_of_standing");
        // An enemy who is no weaker gets no help: a small crown is not ganged up on.
        Chronicle c6(nullptr, 64);
        check(c6.load_bytes(eve, kSchema, err), "answer.load_even", err);
        JournalEntry e6 = e; e6.arrival = c6.world().tick + 1; e6.payload[2] = 40;
        c6.submit(e6);
        c6.run_until(c6.world().tick + 60, nullptr);
        check(war_answerers(c6.world(), fid, enemy).empty(), "answer.none_against_an_equal");
    }
    // ---------------------------------------------------------------- [8] a lost war: a player's capital under siege
    {
        std::string err;
        auto lost = [&](Chronicle& c, bool bare) {                      // our host gone, theirs before the capital
            check(c.load_bytes(eve, kSchema, err), "fall.load", err);
            World& m = c.world_mut();
            Party& o = m.party(m.faction(fid).army); m.party_died(o); m.faction(fid).army = 0;
            if (bare) {                                                 // one town and an empty chest
                std::vector<EntityId> all = m.faction(fid).settlements;
                for (EntityId s : all) if (s != m.faction(fid).capital) m.set_settlement_owner(s, enemy, 0);
                m.faction(fid).treasury = 0;
            }
            Party& h = m.party(m.faction(enemy).army);
            const Settlement& cap = m.settlement(m.faction(fid).capital);
            h.troops = 4000; h.x = cap.x; h.z = cap.z; h.goal = cap.id; h.created -= 2 * TICKS_PER_DAY;
            m.settlement(cap.id).siege_progress = FX_ONE - 1;
            c.run_until(m.tick + 3 * TICKS_PER_HOUR, nullptr);
        };
        {                                                               // the siege itself, from its first hour
            Chronicle c9(nullptr, 64);
            check(c9.load_bytes(eve, kSchema, err), "siege.load", err);
            World& m = c9.world_mut();
            Party& o = m.party(m.faction(fid).army); m.party_died(o); m.faction(fid).army = 0; m.faction(fid).treasury = 0;
            EntityId tn = 0;
            for (EntityId s : m.faction(fid).settlements) if (s != m.faction(fid).capital) { tn = s; break; }
            Party& h = m.party(m.faction(enemy).army);
            h.x = m.settlement(tn).x; h.z = m.settlement(tn).z; h.goal = tn; h.created -= 2 * TICKS_PER_DAY; h.troops = 60;
            const Tick s0 = m.tick;
            i64 days = -1;
            for (int d = 1; d <= 8 && days < 0; ++d) {
                c9.run_until(s0 + d * TICKS_PER_DAY, nullptr);
                if (m.settlement(tn).owner == enemy) days = d;
                if (army_alive(m, fid)) break;                          // the realm called out a new host: not this case
            }
            check(days > 0 && days <= m.P.war_siege_days + 1, "siege.a_realm_without_a_host_loses_the_town_in_days", n(days));
        }
        {                                                               // the town the decree named has been taken: still the same war
            Chronicle ca(nullptr, 64);
            check(ca.load_bytes(eve, kSchema, err), "named_town.load", err);
            World& m = ca.world_mut();
            check(directive_war(m, fid, enemy), "named_town.a_decree_war_before");
            EntityId other = 0;
            for (EntityId s : m.faction(enemy).settlements) if (s != town) { other = s; break; }
            m.set_settlement_owner(town, fid, 0);
            check(other && directive_war(m, fid, enemy) && directive_war(m, enemy, fid), "named_town.taken_and_still_a_decree_war");
            const Directive* d0 = m.directive_of(fid, DIR_DECLARE_WAR);
            const Tick until = d0 ? d0->until : 0;
            for (Directive& d : m.directives) if (d.kind == DIR_DECLARE_WAR) d.until = m.tick + 60;
            expire_directives(m, m.tick + 2 * TICKS_PER_DAY);
            check(until && m.directive_of(fid, DIR_DECLARE_WAR), "named_town.the_decree_holds_until_the_peace");
            drop_war_directives(m, fid, enemy);
            check(!m.directive_of(fid, DIR_DECLARE_WAR), "named_town.and_ends_with_it");
        }
        {                                                               // [10] a player's days at the walls
            auto siege_day = [&](Chronicle& x, EntityId host, EntityId at, u8 act, u8 out, bool with_town, i64 n0, i64 l0, i64 n1, i64 l1) {
                u32 seq = 0;
                for (auto& q : x.world().slots) if (q.slot == 0) seq = q.last_client_seq;
                PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq + 1; pc.op = OP_P_BATTLE;
                pc.args[0] = (i64)host; pc.args[1] = (i64)at; pc.args[2] = BP_SIEGE | out << 4 | act << 8 | (with_town ? 1 << 12 : 0);
                pc.args[3] = n0 | l0 << 16 | n1 << 32 | l1 << 48;
                x.submit_command(pc, x.world().tick + 1);
                const Tick b0 = x.world().tick;
                for (Tick t = b0 + 1; x.world().tick == b0 && t < b0 + 120; ++t) x.run_until(t, nullptr);
            };
            auto besiege = [&](Chronicle& x, EntityId of, EntityId by, fx done) {   // `by`'s host before a town of `of`
                x.load_bytes(eve, kSchema, err);
                World& m = x.world_mut();
                Party& o = m.party(m.faction(of).army); m.party_died(o); m.faction(of).army = 0; m.faction(of).treasury = 0;
                Party& h = m.party(m.faction(by).army);
                const EntityId at = m.faction(of).capital;
                h.x = m.settlement(at).x; h.z = m.settlement(at).z; h.goal = at; h.created -= 2 * TICKS_PER_DAY; h.troops = 90;
                m.settlement(at).besieger = h.id; m.settlement(at).siege_progress = done;
                return std::pair<EntityId, EntityId>(h.id, at);
            };
            Chronicle a1(nullptr, 64);
            auto [h1, t1] = besiege(a1, enemy, fid, F0(1, 10));
            const u16 g0 = a1.world().settlement(t1).garrison;
            siege_day(a1, h1, t1, SA_STORM, BO_OURS, false, 8, 2, 8, 8);
            const fx p1 = a1.world().settlement(t1).siege_progress;
            check(p1 > F0(4, 10) && p1 < F0(1, 2) && a1.world().party(h1).troops < 90 && a1.world().settlement(t1).garrison <= g0,
                  "siege.a_storm_won_does_a_third_of_it", n(p1 * 100 / FX_ONE) + "%, " + n(a1.world().party(h1).troops) + " of 90 men");
            siege_day(a1, h1, t1, SA_YIELD, 0, false, 0, 0, 0, 0);
            check(a1.world().settlement(t1).owner == enemy && a1.world().settlement(t1).siege_progress < F0(6, 10), "siege.no_gate_opens_before_half");
            siege_day(a1, h1, t1, SA_PRESS, 0, false, 0, 0, 0, 0);
            siege_day(a1, h1, t1, SA_YIELD, 0, false, 0, 0, 0, 0);
            a1.run_until(a1.world().tick + 2 * TICKS_PER_HOUR, nullptr);
            check(a1.world().settlement(t1).owner == fid, "siege.past_half_the_gates_open");
            Chronicle a2(nullptr, 64);
            auto [h2, t2] = besiege(a2, fid, enemy, F0(3, 10));
            siege_day(a2, h2, t2, SA_STORM, BO_OURS, true, 6, 1, 8, 8);
            const fx p2 = a2.world().settlement(t2).siege_progress;
            check(p2 < F0(2, 10) && a2.world().party(h2).troops < 90 && army_alive(a2.world(), enemy), "siege.walls_held_buy_time", n(p2 * 100 / FX_ONE) + "%");
            std::vector<u8> mid = a2.save_bytes();
            const i32 s0 = war_score(a2.world(), fid, enemy, nullptr, nullptr, nullptr, nullptr);
            siege_day(a2, h2, t2, SA_SALLY, BO_OURS, true, 6, 1, 8, 8);
            check(a2.world().settlement(t2).besieger == 0 && war_score(a2.world(), fid, enemy, nullptr, nullptr, nullptr, nullptr) == s0 + 1,
                  "siege.a_sally_won_raises_it_and_counts_as_a_battle");
            const i32 rx = a2.world().party(h2).x, rz = a2.world().party(h2).z;
            a2.run_until(a2.world().tick + 12 * TICKS_PER_HOUR, nullptr);
            check(a2.world().party(h2).x == rx && a2.world().party(h2).z == rz, "siege.the_beaten_host_rests_before_it_comes_again");
            Chronicle a5(nullptr, 64);
            auto [h5, t5] = besiege(a5, fid, enemy, F0(1, 10));
            siege_day(a5, h5, t5, SA_SALLY, BO_OURS, true, 6, 1, 8, 8);
            check(a5.world().settlement(t5).besieger == h5 && a5.world().settlement(t5).siege_progress < F0(2, 100), "siege.a_fresh_host_is_not_driven_off_by_one_sally",
                  n(a5.world().settlement(t5).siege_progress * 100 / FX_ONE) + "%");
            siege_day(a5, h5, t5, SA_SALLY, BO_OURS, true, 6, 1, 8, 8);
            check(a5.world().settlement(t5).besieger == 0, "siege.the_second_drives_it_off");
            Chronicle a3(nullptr, 64), a4(nullptr, 64);
            check(a3.load_bytes(mid, kSchema, err) && a4.load_bytes(mid, kSchema, err), "siege.load_mid", err);
            siege_day(a3, h2, t2, SA_SALLY, BO_THEIRS, true, 6, 6, 8, 1); siege_day(a4, h2, t2, SA_SALLY, BO_THEIRS, true, 6, 6, 8, 1);
            check(a3.world().settlement(t2).siege_progress > p2 && a3.save_bytes() == a4.save_bytes(), "siege.a_sally_lost_helps_them_and_replays_the_same");
            siege_day(a3, h2, t2, SA_YIELD, 0, false, 0, 0, 0, 0);
            const auto& dg = a3.world().diagnostics;
            check(dg.size() >= 4 && dg.back() == 207, "siege.only_the_host's_own_ruler_orders_it", dg.empty() ? "" : n(dg.back()));
        }
        Chronicle c7(nullptr, 64);
        lost(c7, false);
        const World& w7 = c7.world();
        const Event* dic = nullptr;
        for (auto& ev : w7.events) if (ev.kind == EK_POLICY_ENACTED && ev.subkind == DIR_TERMS_DICTATED) dic = &ev;
        check(dic && !w7.at_war(fid, enemy), "fall.peace_is_dictated_under_the_walls");
        check(w7.settlement(w7.faction(fid).capital).owner == fid && (w7.faction(fid).flags & FF_ALIVE) && w7.faction(fid).leader == pid, "fall.the_reign_goes_on");
        check(dic && dic->actors[3].id && w7.settlement(dic->actors[3].id).owner == enemy && dic->payload[1] > 0, "fall.land_and_coin_are_the_price",
              dic ? "coin " + n(dic->payload[1]) : "");
        Chronicle c8(nullptr, 64);
        lost(c8, true);
        const World& w8 = c8.world();
        check(!(w8.faction(fid).flags & FF_ALIVE), "fall.a_realm_with_nothing_left_falls");
        check((w8.person(pid).flags & PF_ALIVE) && w8.person(pid).liege == enemy && w8.person(pid).role != ROLE_RULER, "fall.life_goes_on_without_a_crown");
        c8.run_until(w8.tick + 3 * TICKS_PER_DAY, nullptr);
        check((w8.person(pid).flags & PF_ALIVE) && w8.person(pid).liege != fid, "fall.the_world_runs_on");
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
    // ---------------------------------------------------------------- [11] a small crown calls a league
    {
        Chronicle g(nullptr, 64); std::string err;
        EntityId small = 0, big = 0, btown = 0;
        for (u64 seed = 1; seed <= 12 && !small; ++seed) {
            Knobs k;
            if (!k.load(kSchema, kPreset, {{"politics.model", "living"}, {"politics.war_levy_floor_share", "0.1"}}, err)) return 2;
            g.create(k, seed);
            g.run_until(T0, nullptr);
            const World& m = g.world();
            for (auto& f : m.factions) {
                if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !f.capital || !f.wars.empty() || f.treasury < fxl_from_int(500) || small) continue;
                for (EntityId sid : f.settlements)
                    for (u32 j : m.routes[id_index(sid)]) {
                        const EntityId o = m.settlements[j].owner;
                        if (small || !o || o == f.id || !faction_alive_test(m, o) || !m.faction(o).wars.empty()) continue;
                        if (league_check(m, f.id, o).why == DR_OK) { small = f.id; big = o; btown = m.settlements[j].id; }
                    }
            }
        }
        check(small != 0, "league.a_small_realm_and_those_who_would_answer");
        if (small) {
            const World& m = g.world();
            const EntityId who = crown_player(g, small);
            const LeagueCall call = league_check(m, small, big);
            i64 men = 0;
            for (EntityId x : league_marchers(m, call.partners)) men += war_answer_men(m, x);
            check((i32)league_marchers(m, call.partners).size() <= m.P.war_league_max, "league.no_more_than_the_knob_march");
            check(call.why == DR_OK && !call.partners.empty() && (i32)call.partners.size() >= 1, "league.named_before_the_call", n((i64)call.partners.size()) + " realms, " + n(men) + " men");
            check(league_check(m, big, small).why == DR_NOT_FEARED, "league.no_call_against_a_weaker_neighbour");
            const fxl coin = m.faction(small).treasury;
            const i32 op0 = m.opinion(m.person(m.faction(big).leader), who);
            directive(g, who, small, DIR_CALL_LEAGUE, btown);
            check(league_with(m, small, big).size() == call.partners.size() && league_check(m, small, big).why == DR_ACTIVE, "league.bound_by_treaty_once");
            check(m.faction(small).treasury == coin - call.cost && call.cost == fxl_from_int(25 * (i64)call.partners.size()), "league.the_envoys_cost");
            check(m.opinion(m.person(m.faction(big).leader), who) < op0, "league.the_strong_neighbour_bears_a_grudge");
            const i64 own = war_levy_estimate(m, small), theirs = war_power(m, big);
            directive(g, who, small, DIR_DECLARE_WAR, btown);
            const Tick t1 = m.tick;
            std::vector<u8> eve2 = g.save_bytes();
            g.run_until(war_march_tick(m, t1) + 1, nullptr);
            const i64 host = army_alive(m, small) ? m.party(m.faction(small).army).troops : 0;
            check(host >= own + men - (own + men) / 10 && host <= own + men && host > own, "league.its_men_march_in_the_callers_host", n(own) + " + " + n(men) + " -> " + n(host) + " against " + n(theirs));
            Chronicle g2(nullptr, 64);
            check(g2.load_bytes(eve2, kSchema, err), "league.load", err);
            Chronicle g3(nullptr, 64);
            g3.load_bytes(eve2, kSchema, err);
            g2.run_until(m.tick + TICKS_PER_DAY, nullptr); g3.run_until(m.tick, nullptr); g3.run_until(m.tick + TICKS_PER_DAY, nullptr); g.run_until(m.tick + TICKS_PER_DAY, nullptr);
            check(g2.save_bytes() == g3.save_bytes() && g2.save_bytes() == g.save_bytes(), "league.save_and_load_the_same");
        }
    }
    // ---------------------------------------------------------------- [12] a player's ruler does not die in a battle he never saw
    {
        Chronicle b(nullptr, 64); std::string err;
        check(b.load_bytes(peace, kSchema, err), "commander.load", err);
        World& m = b.world_mut();
        m.person(pid).traits[T_BOLD] = 90; m.person(pid).birth_tick = m.tick - 30 * TICKS_PER_YEAR;   // the kind of ruler who rides in front
        directive(b, pid, fid, DIR_DECLARE_WAR, town);
        b.run_until(m.tick + 2, nullptr);
        const EntityId ours = m.faction(fid).army, theirs = m.faction(enemy).army;
        check(ours && theirs, "commander.both_hosts_stand");
        if (ours && theirs) {
            check(m.party(ours).leader != pid, "commander.an_officer_leads_the_host_of_a_player");
            m.party(ours).leader = pid;                              // a host from an older save
            const EntityId foe = m.party(theirs).leader;
            Command c{ours, 0, OP_BATTLE, 0, theirs, {FX_ONE, FX_ONE, 0, 0}, 0, 0, 0, 0};       // both leaders draw the worst lot
            apply_command(m, c, nullptr);
            check((m.person(pid).flags & PF_ALIVE) && m.faction(fid).leader == pid, "commander.the_dice_do_not_kill_a_player");
            check(!foe || !(m.person(foe).flags & PF_ALIVE), "commander.the_other_side's_captain_may_fall");
        }
    }
    // ---------------------------------------------------------------- [13] a war another ruler brings is held like a decree war
    {
        Chronicle b(nullptr, 64), b2(nullptr, 64); std::string err;
        check(b.load_bytes(peace, kSchema, err), "brought.load", err);
        World& m = b.world_mut();
        const i64 men = war_levy_estimate(m, fid, true);
        Command c{0, 0, OP_DEBUG_HOST, 0, enemy, {(i64)fid, 0, 0, 0}, 0, 0, 0, 0};
        apply_command(m, c, nullptr);
        check(m.at_war(fid, enemy) && directive_war(m, fid, enemy), "brought.it_stands_as_his_decree");
        check(army_alive(m, fid) && army_alive(m, enemy) && (i64)m.party(m.faction(fid).army).troops == men, "brought.both_hosts_are_called_up", n(men) + " men");
        const std::vector<u8> night = b.save_bytes();
        const Tick dawn1 = war_march_tick(m, m.tick);
        const i32 x0 = m.party(m.faction(enemy).army).x;
        b.run_until(dawn1 - 1, nullptr);
        check(army_alive(m, enemy) && m.party(m.faction(enemy).army).x == x0, "brought.a_night's_warning");
        std::vector<EntityId> beside = war_answerers(m, enemy, fid);
        i64 come = 0; for (EntityId x : beside) come += war_answer_men(m, x);
        const i64 own = (i64)m.party(m.faction(fid).army).troops;
        b.run_until(dawn1 + 1, nullptr);
        check(army_alive(m, fid) && (i64)m.party(m.faction(fid).army).troops == own + come, "brought.those_who_fear_him_stand_with_us", n((i64)beside.size()) + " realms, " + n(come) + " men");
        const Event* met = nullptr;
        for (int d = 0; d < 8 && !met; ++d) { b.run_until(m.tick + TICKS_PER_DAY, nullptr); met = battle_between(m, fid, enemy, dawn1); if (!met) met = battle_between(m, enemy, fid, dawn1); }
        check(met != nullptr, "brought.the_hosts_meet_within_a_week");
        check(b2.load_bytes(night, kSchema, err), "brought.reload", err);
        b2.run_until(m.tick, nullptr);
        check(b2.save_bytes() == b.save_bytes(), "brought.save_and_load_the_same");
    }
    // ---------------------------------------------------------------- [14] a call to arms: asked, answered, refused, or let lapse
    {
        Chronicle g(nullptr, 64); std::string err;
        EntityId me = 0, friend_ = 0, foe = 0;
        for (u64 seed = 1; seed <= 12 && !me; ++seed) {            // (the Old Empire stands whole for its first century: a land of many lords)
                                                                    // three realms at peace: ours, a partner, and one we do not border
            Knobs k;
            if (!k.load(kSchema, "../data/config/presets/shattered_provinces.json", {{"politics.model", "living"}}, err)) return 2;
            g.create(k, seed);
            g.run_until(T0, nullptr);
            const World& m = g.world();
            for (auto& a : m.factions) for (auto& b : m.factions) for (auto& c : m.factions) {
                if (me || a.id == b.id || b.id == c.id || a.id == c.id) continue;
                bool ok3 = true;
                for (const Faction* f : {&a, &b, &c}) if (!(f->flags & FF_ALIVE) || f->kind != FK_REALM || !f->capital || !f->wars.empty() || !f->leader || !f->treaties.empty()) ok3 = false;
                for (EntityId sid : a.settlements) for (u32 j : m.routes[id_index(sid)]) if (m.settlements[j].owner == c.id) ok3 = false;   // the enemy lies beyond our border
                if (ok3) { me = a.id; friend_ = b.id; foe = c.id; }
            }
        }
        check(me != 0, "call.three_realms");
        if (me) {
            const EntityId who = crown_player(g, me);
            World& m = g.world_mut();
            const EntityId ftown = m.faction(foe).capital;
            Command lc{me, 0, OP_LEAGUE, 0, foe, {0, (i64)friend_, 0, 0}, 0, 0, 0, 0};
            apply_command(m, lc, nullptr);
            check(league_with(m, me, foe).size() == 1 && war_calls(m, me).empty(), "call.a_league_at_peace_calls_nobody");
            {                                                      // the same league, and it is he who is attacked
                Chronicle h(nullptr, 64);
                check(h.load_bytes(g.save_bytes(), kSchema, err), "called_for_him.load", err);
                World& x = h.world_mut();
                Command ac{0, 0, OP_DEBUG_HOST, 0, foe, {(i64)me, 0, 0, 0}, 0, 0, 0, 0};
                apply_command(x, ac, nullptr);
                const Tick dawn1 = war_march_tick(x, x.tick);
                h.run_until(dawn1 - 1, nullptr);
                std::vector<EntityId> come = war_answerers(x, foe, me);
                const bool feared = std::find(come.begin(), come.end(), friend_) != come.end();
                if (!feared) come.push_back(friend_);
                i64 more = 0; for (EntityId f : come) more += war_answer_men(x, f);
                const i64 own = army_alive(x, me) ? (i64)x.party(x.faction(me).army).troops : 0;
                h.run_until(dawn1 + 1, nullptr);
                check(!feared && army_alive(x, me) && (i64)x.party(x.faction(me).army).troops == own + more, "called_for_him.his_league_stands_in_his_host", n(own) + " + " + n(more));
            }
            Command wc{0, 0, OP_DEBUG_HOST, 0, foe, {(i64)friend_, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(m, wc, nullptr);
            const std::vector<WarCall> calls = war_calls(m, me);
            check(calls.size() == 1 && calls[0].partner == friend_ && calls[0].threat == foe && calls[0].until == m.tick + 3 * TICKS_PER_DAY, "call.the_partner's_war_calls_him");
            const std::vector<u8> asked = g.save_bytes();
            directive(g, who, me, DIR_DECLARE_WAR, ftown);
            check(m.at_war(me, foe) && war_calls(m, me).empty() && !league_with(m, me, foe).empty(), "call.answered_by_a_decree_beyond_the_border");
            Chronicle r(nullptr, 64);
            check(r.load_bytes(asked, kSchema, err), "call.load", err);
            World& q = r.world_mut();
            const i32 op1 = q.opinion(q.person(q.faction(friend_).leader), who);
            directive(r, who, me, DIR_LEAVE_LEAGUE, ftown);
            check(!q.at_war(me, foe) && league_with(q, me, foe).empty() && league_with(q, friend_, foe).empty() && war_calls(q, me).empty(), "call.refused_he_is_out_of_the_league");
            check(q.opinion(q.person(q.faction(friend_).leader), who) < op1, "call.the_partner_remembers_it");
            directive(r, who, me, DIR_LEAVE_LEAGUE, ftown);
            check(!q.diagnostics.empty() && q.diagnostics.back() == 100 + DR_NO_PARTNER, "call.nothing_to_leave_twice");
            Chronicle l(nullptr, 64), l2(nullptr, 64);
            l.load_bytes(asked, kSchema, err); l2.load_bytes(asked, kSchema, err);
            const World& z = l.world();
            const Tick t0 = z.tick;
            l.run_until(t0 + 2 * TICKS_PER_DAY, nullptr);
            const bool still = !z.at_war(friend_, foe) || league_with(z, me, foe).size() == 1;
            l.run_until(t0 + 4 * TICKS_PER_DAY, nullptr);
            const Event* told = nullptr;
            for (auto& ev : z.events) if (ev.kind == EK_POLICY_ENACTED && ev.subkind == DIR_LEAVE_LEAGUE) told = &ev;
            check(still && told && told->payload[1] == 0 && league_with(z, me, foe).empty(), "call.three_days'_silence_is_a_refusal");
            l2.run_until(t0 + TICKS_PER_DAY, nullptr);
            Chronicle l3(nullptr, 64);
            check(l3.load_bytes(l2.save_bytes(), kSchema, err), "call.reload", err);
            l3.run_until(t0 + 4 * TICKS_PER_DAY, nullptr);
            check(l3.save_bytes() == l.save_bytes(), "call.save_and_load_the_same");
        }
    }
    // ---------------------------------------------------------------- [15] nothing is done in a player's name
    {
        int behind = 0, others = 0, runs = 0;
        std::string what;
        for (u64 seed = 1; seed <= 8; ++seed) {
            Chronicle g(nullptr, 64);
            if (!make_world(g, seed)) return 2;
            g.run_until(T0, nullptr);
            EntityId f0 = 0, t0 = 0;
            if (!pick_pair(g.world(), f0, t0, false)) continue;
            const EntityId who = crown_player(g, f0);
            World& m = g.world_mut();
            m.person(who).traits[T_BOLD] = 100; m.person(who).traits[T_AMBITIOUS] = 100; m.person(who).traits[T_KIND] = -100;   // the temper that goes to war
            const Tick from = m.tick;
            g.run_until(from + 60 * TICKS_PER_YEAR, nullptr);
            ++runs;
            for (auto& ev : m.events) {
                if (ev.tick < from) continue;
                const bool act = ev.kind == EK_WAR_DECLARED || ev.kind == EK_ANNEXED || (ev.kind == EK_ALLIANCE_CALL && ev.subkind == AC_LEAGUE_FORMED);
                if (!act) continue;
                if (ev.actors[0].id == f0) { ++behind; what += " " + n((i64)ev.kind); } else ++others;
            }
        }
        check(runs > 0 && behind == 0 && others > 0, "played.no_war_union_or_league_he_did_not_order", n(runs) + " reigns of 60 years: " + n(behind) + " by his realm" + what + ", " + n(others) + " by others");
    }
    // ---------------------------------------------------------------- [16] the loser does not end a player's war for nothing
    {
        int months = 0, ended = 0, runs = 0, let_go = 0;
        for (int k = 0; k < 24; ++k) {                              // the same war with its enemy's peace drawn on other months
            Chronicle b(nullptr, 64); std::string err;
            if (!b.load_bytes(eve, kSchema, err)) { check(false, "price.load", err); break; }
            World& m = b.world_mut();
            const bool ahead = k % 2 == 0;
            for (EntityId x : {fid, enemy}) if (army_alive(m, x)) { m.party_died(m.party(m.faction(x).army)); m.faction(x).army = 0; }   // no more battles: only the score decides
            m.faction(fid).treasury = 0; m.faction(enemy).treasury = 0;
            m.faction(enemy).war_weariness = FX_ONE;
            for (int r = 0; r < 8; ++r) m.emit(EK_BATTLE, 0, {{ahead ? fid : enemy, AR_AGENT}, {ahead ? enemy : fid, AR_VICTIM}}, 0, 0, FX_ONE, FXR(3, 10), 10);
            m.person(m.faction(enemy).leader).traits[T_KIND] = (i8)(40 + 2 * k);
            ++runs;
            for (int d = 0; d < 18 && m.at_war(fid, enemy); ++d) {
                const i32 sc = war_score(m, fid, enemy);
                b.run_until(m.tick + TICKS_PER_MONTH, nullptr);
                if (sc > 0) { ++months; if (!m.at_war(fid, enemy) && (m.faction(enemy).flags & FF_ALIVE) && (m.faction(fid).flags & FF_ALIVE)) ++ended; }
                else if (!m.at_war(fid, enemy)) ++let_go;
            }
        }
        check(months >= 20 && ended == 0, "price.a_losing_realm_waits_for_his_terms", n(runs) + " wars, " + n(months) + " months ahead, " + n(ended) + " ended for nothing");
        check(let_go > 0, "price.one_that_is_ahead_may_let_it_go", n(let_go));
    }
    // ---------------------------------------------------------------- [17] envoys in peace: a gift, a pact, a friend's defence, a broken word
    {
        Chronicle g(nullptr, 64), g2(nullptr, 64); std::string err;
        check(g.load_bytes(peace, kSchema, err), "envoy.load", err);
        World& m = g.world_mut();
        m.faction(fid).treasury = fxl_from_int(1000);
        const EntityId them = m.faction(enemy).leader;
        m.set_opinion(m.person(them), pid, 0);
        directive(g, pid, fid, DIR_ENVOY_PACT, town);
        check(pact_friends(m, fid).empty() && m.diagnostics.back() == 100 + DR_COLD, "envoy.a_cold_court_swears_nothing");
        const fxl c0 = m.faction(fid).treasury, t0 = m.faction(enemy).treasury;
        directive(g, pid, fid, DIR_ENVOY_GIFT, town);
        check(m.faction(fid).treasury == c0 - fxl_from_int(60) && m.faction(enemy).treasury == t0 + fxl_from_int(60) && m.opinion(m.person(them), pid) == 120, "envoy.a_gift_costs_coin_and_warms");
        directive(g, pid, fid, DIR_ENVOY_GIFT, town);
        check(m.faction(fid).treasury == c0 - fxl_from_int(60) && m.diagnostics.back() == 100 + DR_ACTIVE, "envoy.not_twice_in_a_month");
        directive(g, pid, fid, DIR_ENVOY_PACT, town);
        check(pact_friends(m, fid).size() == 1 && pact_friends(m, enemy).size() == 1, "envoy.a_pact_binds_both");
        check(directive_check(m, pid, fid, DIR_DECLARE_WAR, town) == DR_PACTED, "envoy.no_war_on_a_friend");
        EntityId third = 0;                                        // somebody with no part in it attacks: first the friend, then us
        for (auto& f : m.factions) if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && f.leader && f.capital && f.id != fid && f.id != enemy && f.wars.empty() && !m.pacted(f.id, enemy) && !m.pacted(f.id, fid)) { third = f.id; break; }
        check(third != 0, "envoy.a_third_realm");
        const std::vector<u8> sworn = g.save_bytes();
        if (third) {
            Command a1{0, 0, OP_DEBUG_HOST, 0, third, {(i64)enemy, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(m, a1, nullptr);
            const std::vector<WarCall> k = war_calls(m, fid);
            check(k.size() == 1 && k[0].pact && k[0].partner == enemy && k[0].threat == third, "envoy.a_friend_attacked_calls");
            const i32 op1 = m.opinion(m.person(them), pid);
            directive(g, pid, fid, DIR_LEAVE_LEAGUE, m.faction(third).capital);
            check(pact_friends(m, fid).empty() && war_calls(m, fid).empty() && m.opinion(m.person(them), pid) < op1, "envoy.staying_home_ends_the_pact");
            check(g2.load_bytes(sworn, kSchema, err), "envoy.reload", err);
            World& x = g2.world_mut();
            Command a2{0, 0, OP_DEBUG_HOST, 0, enemy, {(i64)third, 0, 0, 0}, 0, 0, 0, 0};      // the friend is the one who attacks
            Chronicle g3(nullptr, 64); g3.load_bytes(sworn, kSchema, err);
            apply_command(g3.world_mut(), a2, nullptr);
            check(g3.world().at_war(enemy, third) && war_calls(g3.world(), fid).empty(), "envoy.a_friend's_own_war_calls_nobody");
            Command a3{0, 0, OP_DEBUG_HOST, 0, third, {(i64)fid, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(x, a3, nullptr);
            const Tick dawn1 = war_march_tick(x, x.tick);
            const std::vector<EntityId> come = defenders_of(x, fid, third);
            g2.run_until(dawn1 - 1, nullptr);
            const i64 own = army_alive(x, fid) ? (i64)x.party(x.faction(fid).army).troops : 0, men = war_answer_men(x, enemy);
            g2.run_until(dawn1 + 1, nullptr);
            check(come.size() == 1 && come[0] == enemy && army_alive(x, fid) && (i64)x.party(x.faction(fid).army).troops >= own + men, "envoy.a_friend_stands_with_us", n(own) + " + " + n(men));
        }
        Chronicle g4(nullptr, 64); g4.load_bytes(sworn, kSchema, err);
        World& y = g4.world_mut();
        const fx leg = y.faction(fid).legitimacy;
        y.set_opinion(y.person(them), pid, 700);                    // the dearest of friends
        directive(g4, pid, fid, DIR_BREAK_PACT, town);
        check(pact_friends(y, fid).empty() && pact_friends(y, enemy).empty() && y.faction(fid).legitimacy < leg && y.opinion(y.person(them), pid) < 0, "envoy.a_broken_word_is_remembered");
        Chronicle s1(nullptr, 64), s2(nullptr, 64);
        s1.load_bytes(sworn, kSchema, err); s1.run_until(s1.world().tick + 40 * TICKS_PER_DAY, nullptr);
        s2.load_bytes(sworn, kSchema, err); s2.run_until(s2.world().tick + 11 * TICKS_PER_DAY, nullptr);
        Chronicle s3(nullptr, 64); s3.load_bytes(s2.save_bytes(), kSchema, err);
        Chronicle s0(nullptr, 64); s0.load_bytes(sworn, kSchema, err);
        s3.run_until(s0.world().tick + 40 * TICKS_PER_DAY, nullptr);
        check(s1.save_bytes() == s3.save_bytes(), "envoy.save_and_load_the_same");
    }
    // ---------------------------------------------------------------- [18] courts that come to him: a tribute asked, a pact offered
    {
        int months = 0, demands = 0, offers = 0, wars = 0, home = 0, small = 0, none = 0;
        std::vector<u8> asked; EntityId af = 0, ap = 0;
        for (u64 seed = 1; seed <= 8; ++seed)
            for (int quiet = 0; quiet < 2; ++quiet) {
                Knobs k; std::string err;
                if (!k.load(kSchema, kPreset, {{"politics.model", "living"}, {"politics.court_initiative", quiet ? "0" : "1"}}, err)) return 2;
                Chronicle g(nullptr, 64);
                g.create(k, seed);
                g.run_until(T0, nullptr);
                EntityId f0 = 0, big = 0;                              // the weakest crown with a neighbour that outweighs it
                for (auto& f : g.world().factions) {
                    if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !f.capital || !f.wars.empty() || f0) continue;
                    for (EntityId sid : f.settlements) for (u32 j : g.world().routes[id_index(sid)]) {
                        const EntityId o = g.world().settlements[j].owner;
                        if (!f0 && o && o != f.id && faction_alive_test(g.world(), o) && war_power(g.world(), o) > 2 * war_power(g.world(), f.id) && !g.world().pacted(o, f.id)) { f0 = f.id; big = o; }
                    }
                }
                if (!f0) continue;
                (void)big;
                if (!quiet) ++small;
                const EntityId who = crown_player(g, f0);
                World& m = g.world_mut();
                const Tick from = m.tick;
                for (int d = 0; d < 36 * 30 && (m.faction(f0).flags & FF_ALIVE); d += 5) {
                    g.run_until(from + d * TICKS_PER_DAY, nullptr);
                    if (!quiet && asked.empty()) for (auto& e : embassies(m, f0)) if (e.demand) { asked = g.save_bytes(); af = f0; ap = who; }
                }
                if (!quiet) months += (int)((m.tick - from) / TICKS_PER_MONTH);
                for (auto& ev : m.events) {
                    if (ev.tick < from) continue;
                    const bool emb = ev.kind == EK_ALLIANCE_CALL && ev.actors[1].id == f0 && (ev.subkind == AC_PACT_OFFERED || ev.subkind == AC_TRIBUTE_ASKED);
                    if (quiet) { none += emb; continue; }
                    demands += emb && ev.subkind == AC_TRIBUTE_ASKED; offers += emb && ev.subkind == AC_PACT_OFFERED;
                    home += ev.kind == EK_POLICY_ENACTED && ev.subkind == DIR_SEND_HOME;
                    wars += ev.kind == EK_WAR_DECLARED && ev.actors[1].id == f0;
                }
            }
        check(demands > 0 && none == 0, "court.a_strong_neighbour_asks_a_tribute", n(small) + " small crowns, " + n(months) + " months: " + n(demands) + " demands, " + n(offers) + " offers, " + n(home) + " sent home by silence, " + n(wars) + " wars brought");
        check(home > 0 && wars > 0, "court.silence_is_an_answer_and_may_be_war");
        check(!asked.empty(), "court.a_demand_to_answer");
        if (!asked.empty()) {
            std::string err;
            Chronicle a(nullptr, 64), b(nullptr, 64), c(nullptr, 64), d(nullptr, 64);
            a.load_bytes(asked, kSchema, err); b.load_bytes(asked, kSchema, err);
            World& x = a.world_mut();
            const Embassy e = embassies(x, af)[0];
            const EntityId t = x.faction(e.from).settlements[0];
            x.faction(af).treasury = fxl_from_int(e.coin);
            const i32 op0 = x.opinion(x.person(x.faction(e.from).leader), ap);
            directive(a, ap, af, DIR_PAY_DEMAND, t);
            check(x.faction(af).treasury == 0 && embassies(x, af).empty() && !x.at_war(af, e.from) && x.opinion(x.person(x.faction(e.from).leader), ap) > op0, "court.a_tribute_paid_buys_peace", n(e.coin) + " coin");
            x.set_opinion(x.person(x.faction(e.from).leader), ap, 249);
            const bool cold = directive_check(x, ap, af, DIR_ENVOY_PACT, t) == DR_COLD;
            x.set_opinion(x.person(x.faction(e.from).leader), ap, 250);
            check(cold && directive_check(x, ap, af, DIR_ENVOY_PACT, t) == DR_OK, "court.a_great_court_is_harder_to_win");
            World& y = b.world_mut();
            directive(b, ap, af, DIR_SEND_HOME, t);
            check(embassies(y, af).empty() && y.opinion(y.person(y.faction(e.from).leader), ap) < op0, "court.sent_home_is_a_grievance", y.at_war(af, e.from) ? "and war" : "no war this time");
            c.load_bytes(asked, kSchema, err); d.load_bytes(asked, kSchema, err);
            const Tick t0 = c.world().tick;
            c.run_until(t0 + 12 * TICKS_PER_DAY, nullptr);
            d.run_until(t0 + 2 * TICKS_PER_DAY, nullptr);
            Chronicle d2(nullptr, 64); d2.load_bytes(d.save_bytes(), kSchema, err); d2.run_until(t0 + 12 * TICKS_PER_DAY, nullptr);
            check(embassies(c.world(), af).empty() && c.save_bytes() == d2.save_bytes(), "court.save_and_load_the_same");
        }
    }
    // ---------------------------------------------------------------- [19] the history remembers sieges, says why, and takes crowns by force
    {
        int laid = 0, lifted = 0, open_end = 0, wars = 0, named = 0, coups = 0, taught = 0, stale = 0, taken = 0, player_flag = 0;
        for (u64 seed = 1; seed <= 4; ++seed) {
            Chronicle g(nullptr, 64);
            Knobs k; std::string err;
            if (!k.load(kSchema, kPreset, {{"politics.model", "living"}}, err)) return 2;
            g.create(k, seed);
            const World& m = g.world();
            for (int y = 10; y <= 150; y += 10) {
                g.run_until((Tick)y * TICKS_PER_YEAR, nullptr);
                for (auto& st : m.settlements)                      // a town said to be besieged has a host before it, or lost it today
                    if (st.besieger && (!(m.party(st.besieger).flags & PTF_ALIVE) || m.party(st.besieger).goal != st.id) && m.tick - m.party(st.besieger).created > TICKS_PER_DAY) ++stale;
            }
            for (auto& ev : m.events) {
                if (ev.kind == EK_SIEGE_LAID) { ++laid; if (ev.causes[0] && m.event(ev.causes[0]).kind == EK_WAR_DECLARED) ++named; }
                if (ev.kind == EK_SETTLEMENT_CAPTURED) ++taken;
                if (ev.kind == EK_SIEGE_LIFTED) { ++lifted; if (!ev.causes[0] || m.event(ev.causes[0]).kind != EK_SIEGE_LAID) ++open_end; }
                if (ev.kind == EK_WAR_DECLARED) { ++wars; if (ev.causes[0]) ++taught; }
                if (ev.kind == EK_SUCCESSION && ev.subkind == SH_COUP) { ++coups; if (ev.flags & EF_PLAYER) ++player_flag; }
            }
        }
        check(laid > 20 && lifted > 10 && named * 10 >= laid * 9 && std::abs(laid - lifted - taken) * 5 <= laid, "history.sieges_are_told_with_their_war", n(laid) + " laid, " + n(lifted) + " lifted, " + n(taken) + " towns taken");
        check(open_end * 20 <= lifted && stale <= 2, "history.a_siege_given_up_is_lifted", n(open_end) + " without a beginning, " + n(stale) + " stale");
        check(wars > 20 && taught * 10 >= wars * 7, "history.most_wars_say_why", n(taught) + " of " + n(wars));
        check(coups > 0 && player_flag == 0, "history.a_crown_is_taken_by_force", n(coups) + " in 600 years");
    }
    // ---------------------------------------------------------------- [20] a name travels with the news
    {
        Chronicle g(nullptr, 64); std::string err;
        check(g.load_bytes(peace, kSchema, err), "news.load", err);
        World& m = g.world_mut();
        const EntityId here = m.faction(fid).capital;
        m.settlement(here).fire_active = 0;
        Deed d; d.kind = DK_ARSON; d.agent = pid; d.place = here; d.magnitude = FX_ONE; d.slot = 0; d.bubble_seq = 1;
        d.subkind = DS_BURN_BUILDING; d.targets[0] = here; d.payload[0] = GOOD_FARE; d.payload[1] = 90; d.witness_count = 1; d.witnesses[0] = pid;   // an evil deed of a man everybody watches
        std::vector<std::pair<i64, EntityId>> far;                 // the realm's notables of other towns, by the days word needs
        std::vector<i32> was;
        m.each_living([&](const Person& p) {
            if ((p.flags & PF_NOTABLE) && p.liege == fid && p.residence != here && p.role != ROLE_CHILD && p.id != pid && p.residence) far.push_back({news_days(m, here, p.residence), p.id});
        });
        std::sort(far.begin(), far.end());
        check(far.size() >= 2, "news.notables_elsewhere", n((i64)far.size()));
        const auto heard = [&](const World& w0, EntityId x, EventId ev) { for (auto& f : w0.person(x).facts) if (f.event == ev) return true; return false; };
        g.submit_deed(d, m.tick + 1);
        g.run_until(m.tick + 2, nullptr);
        EventId ev = 0;
        for (auto& e : m.events) if (e.kind == EK_DEED && e.actors[0].id == pid && e.deed_kind == DK_ARSON) ev = e.id;
        check(ev != 0 && !m.news.empty(), "news.a_ruler's_deed_is_on_the_road");
        const Tick told = m.tick;
        int early = 0;
        for (auto& x : far) if (heard(m, x.second, ev)) ++early;
        check(early == 0, "news.the_court_does_not_know_yet", n(early));
        if (ev && !far.empty()) {
            const std::vector<u8> road = g.save_bytes();
            const i64 first = far.front().first, last = far.back().first;
            // Midnight ends the first day: whoever lives d days away hears at the d-th midnight.
            const auto midnight = [&](i64 k) { return (told / TICKS_PER_DAY + k) * TICKS_PER_DAY + 1; };
            int before = 0, after = 0;
            g.run_until(midnight(first) - 2, nullptr);
            for (auto& x : far) if (x.first >= first && heard(m, x.second, ev)) ++before;
            g.run_until(midnight(first), nullptr);
            for (auto& x : far) if (x.first == first && (heard(m, x.second, ev) || !(m.person(x.second).flags & PF_ALIVE))) ++after;
            check(before == 0 && after > 0, "news.it_comes_on_the_day_of_the_road", "nearest " + n(first) + ", farthest " + n(last) + " days");
            int ahead = 0, waiting = 0;
            for (auto& x : far) if (x.first > first) { ++waiting; if (heard(m, x.second, ev)) ++ahead; }
            check(waiting > 0 && ahead == 0, "news.farther_towns_do_not_know_yet", n(waiting) + " still to hear");
            Chronicle h(nullptr, 64);
            check(h.load_bytes(road, kSchema, err) && h.world().news.size() >= 1, "news.the_road_is_saved", err);
            h.run_until(midnight(first), nullptr);
            check(h.save_bytes() == g.save_bytes(), "news.save_and_load_the_same");
            g.run_until(midnight(41), nullptr);
            check(m.news.empty(), "news.gone_when_everybody_has_heard");
        }
    }
    std::printf("war_terms: %s (%d failures)\n", g_fails ? "FAILED" : "ok", g_fails);
    return g_fails ? 1 : 0;
}
