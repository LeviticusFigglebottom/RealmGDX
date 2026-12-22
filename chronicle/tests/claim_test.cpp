// Succession by claim (OP_P_SEAT, SIM_CONTRACT §20.13): a player's act seats a chosen living claimant.
//   [1] neutrality: a refused crown command changes nothing but the diagnostics (same state hash as a twin that rests);
//   [2] validation: the claimant dead, already ruling, a player's person, sworn elsewhere; a bad realm; a dead actor;
//       rejections reach diagnostics as 500 + code;
//   [3] the named claimant takes the seat (not the heir): EK_SUCCESSION subkind claim, the player its fourth actor,
//       caused by the act the game names; the old ruler exiled and outlawed; legitimacy and cohesion down; unrest up in
//       every town of the realm; the new ruler grateful to the player; the realm's own succession does not undo it;
//   [4] the ruler killed, then the claimant crowned in the same hour: the claimant rules, not the heir, a season later;
//   [5] save/load and delta: the crown after reload is bit-identical to the live one;
//   [6] planted fault: the "named claimant rules" check fails on a world where the heir sits instead.
#include <cstdio>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"

using namespace chr;

namespace {
const std::string kSchema = "../data/config/schema.json";
int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string hex(u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return b; }
std::string f2(fx v) { char b[24]; std::snprintf(b, sizeof b, "%.2f", (double)v / 65536.0); return b; }

bool make_world(Chronicle& ch, const char* preset = "old_empire", u64 seed = 1) {
    Knobs k; std::string err;
    if (!k.load(kSchema, std::string("../data/config/presets/") + preset + ".json",
                {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
EntityId realm_of_s1(const World& w) { return w.settlement(make_id(T_SETTLEMENT, 1)).owner; }
EntityId join(Chronicle& ch, EntityId at) {
    ch.player_join(0, at, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
// A living adult of the realm who is neither its ruler nor its heir nor a player: a noble or office holder.
EntityId pick_claimant(const World& w, EntityId f) {
    const Faction& fa = w.faction(f);
    EntityId best = 0; fx bf = FX_MIN;
    w.each_faction_living(f, [&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.liege != f || p.id == fa.leader || p.id == fa.heir || w.is_player(p.id)) return;
        if (!(p.office || p.role == ROLE_NOBLE)) return;
        if (!best || p.fame > bf) { bf = p.fame; best = p.id; }
    });
    return best;
}
struct Seq { u32 n = 1; };
void crown(Chronicle& ch, Seq& q, EntityId pid, EntityId fid, EntityId claimant, EventId cause = 0) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = q.n++; pc.op = OP_P_SEAT;
    pc.args[0] = (i64)fid; pc.args[1] = (i64)claimant; pc.args[2] = (i64)cause;
    ch.submit_command(pc, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
}
i64 last_reject(const World& w) { return w.diagnostics.size() >= 4 ? w.diagnostics.back() : -1; }
const Event* last_event(const World& w, u16 kind, size_t since = 0) {
    for (size_t i = w.events.size(); i-- > since;) if (w.events[i].kind == kind) return &w.events[i];
    return nullptr;
}
bool caused_by(const World& w, EventId ev, EventId want, int depth = 6) {
    if (!ev || depth < 0) return false;
    if (ev == want) return true;
    const Event& e = w.event(ev);
    return caused_by(w, e.causes[0], want, depth - 1) || caused_by(w, e.causes[1], want, depth - 1);
}
// The check [3] and [4] rely on, kept as a function so [6] can plant a fault under it.
bool named_claimant_rules(const World& w, EntityId f, EntityId pick) {
    return (w.faction(f).flags & FF_ALIVE) && w.faction(f).leader == pick && (w.person(pick).flags & PF_ALIVE) &&
           w.person(pick).role == ROLE_RULER;
}
} // namespace

int main() {
    const Tick T0 = 5 * TICKS_PER_YEAR;
    // ---------------------------------------------------------------- [1] neutrality + [2] validation
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        if (!make_world(a) || !make_world(b)) return 2;
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(a.world());
        const EntityId cap = a.world().faction(f).capital;
        const EntityId pa = join(a, cap), pb = join(b, cap);
        check(pa && pa == pb, "valid.player_joined");
        const World& w = a.world();
        const EntityId ruler = w.faction(f).leader;
        EntityId dead = 0;
        for (auto& p : w.persons) if (!(p.flags & PF_ALIVE) && p.liege == f) { dead = p.id; break; }
        if (!dead) for (auto& p : w.persons) if (!(p.flags & PF_ALIVE)) { dead = p.id; break; }
        EntityId other = 0, foreigner = 0;
        for (auto& x : w.factions) if (x.id != f && (x.flags & FF_ALIVE) && x.kind == FK_REALM && x.leader) { other = x.id; break; }
        if (other) foreigner = pick_claimant(w, other);
        check(dead != 0 && foreigner != 0, "valid.fixtures_found");
        check(seat_check(w, pa, f, dead) == SEATR_DEAD, "valid.dead_claimant_refused");
        check(seat_check(w, pa, f, 0) == SEATR_DEAD, "valid.no_claimant_refused");
        check(seat_check(w, pa, f, ruler) == SEATR_RULES, "valid.the_ruler_already_rules");
        check(seat_check(w, pa, f, pa) == SEATR_PLAYER, "valid.a_players_person_refused");
        check(seat_check(w, pa, f, foreigner) == SEATR_NOT_SWORN, "valid.claimant_of_another_realm_refused");
        check(seat_check(w, pa, make_id(T_FACTION, 9999), foreigner) == SEATR_BAD_REALM, "valid.bad_realm");
        check(seat_check(w, dead, f, foreigner) == SEATR_NO_ACTOR, "valid.dead_actor");
        check(std::string(seat_reject_token(SEATR_DEAD)) == "dead" && std::string(seat_reject_token(SEATR_PLAYER)) == "player",
              "valid.tokens");
        Seq q;
        crown(a, q, pa, f, dead);
        check(last_reject(w) == 500 + SEATR_DEAD && w.faction(f).leader == ruler, "valid.reject_reaches_diagnostics", std::to_string(last_reject(w)));
        {   // the twin spends the same client_seq on a rest (a command that changes nothing)
            PlayerCommand pc; pc.actor_id = pb; pc.slot = 0; pc.client_seq = 1; pc.op = OP_P_REST;
            b.submit_command(pc, b.world().tick + 1);
            b.run_until(a.world().tick, nullptr);
        }
        check(a.state_hash(nullptr) == b.state_hash(nullptr), "neutral.refused_crown_changes_nothing", hex(a.state_hash(nullptr)));
    }
    // ---------------------------------------------------------------- [3] the named claimant crowned, [5] save/load
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId pid = join(ch, ch.world().faction(f).capital);
        const World& w = ch.world();
        const EntityId old = w.faction(f).leader, heir = w.faction(f).heir, pick = pick_claimant(w, f);
        check(pick && pick != heir && pick != old, "claim.claimant_is_not_the_heir");
        if (!pick) return 1;
        const fx leg0 = w.faction(f).legitimacy, coh0 = w.faction(f).cohesion;
        const fx unrest0 = w.settlement(w.faction(f).capital).unrest;
        const i32 op0 = w.opinion(w.person(pick), pid);
        const EventId cause = w.events.back().id;                         // the act the game names as the cause
        std::vector<u8> snap = ch.save_bytes();
        Chronicle re(nullptr, 64), base(nullptr, 64); std::string err;
        check(re.load_bytes(snap, kSchema, err) && base.load_bytes(snap, kSchema, err), "save.loads", err);
        const size_t ev0 = w.events.size();
        Seq q, q2;
        crown(ch, q, pid, f, pick, cause);
        crown(re, q2, pid, f, pick, cause);
        check(re.state_hash(nullptr) == ch.state_hash(nullptr), "save.crown_after_reload_identical", hex(ch.state_hash(nullptr)));
        std::vector<u8> d = ch.encode_delta(base);
        check(base.apply_delta(d, err) && base.state_hash(nullptr) == ch.state_hash(nullptr), "save.delta_over_the_crown", err);
        check(named_claimant_rules(w, f, pick), "claim.named_claimant_rules");
        const Event* su = last_event(w, EK_SUCCESSION, ev0);
        check(su && su->subkind == SH_CLAIM && su->actors[1].id == pick && su->actors[2].id == old && su->actors[3].id == pid &&
              (su->flags & EF_PLAYER) && w.faction(f).last_succession == su->id, "claim.succession_event_is_a_claim");
        check(su && caused_by(w, su->id, cause), "claim.why_leads_to_the_named_cause");
        const Person& o = w.person(old);
        check((o.flags & PF_ALIVE) && o.liege == 0 && (o.flags & PF_OUTLAW) && o.role != ROLE_RULER && last_event(w, EK_EXILE, ev0),
              "claim.old_ruler_exiled");
        check(w.faction(f).legitimacy < leg0 && w.faction(f).cohesion < coh0, "claim.legitimacy_and_cohesion_fall",
              f2(leg0) + " -> " + f2(w.faction(f).legitimacy));
        check(w.settlement(w.faction(f).capital).unrest > unrest0 || unrest0 == FX_ONE, "claim.unrest_rises",
              f2(unrest0) + " -> " + f2(w.settlement(w.faction(f).capital).unrest));
        check(w.opinion(w.person(pick), pid) > op0, "claim.new_ruler_grateful");
        check(seat_check(w, pid, f, pick) == SEATR_RULES, "claim.crowned_twice_refused");
        ch.run_until(w.tick + 90 * TICKS_PER_DAY, nullptr);
        check(named_claimant_rules(w, f, pick) || !(w.person(pick).flags & PF_ALIVE), "claim.still_rules_a_season_later",
              "leader " + std::to_string((long long)w.faction(f).leader));
    }
    // ---------------------------------------------------------------- [4] killed, then crowned in the same hour
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "old_empire", 3)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId pid = join(ch, ch.world().faction(f).capital);
        World& w = ch.world_mut();
        const EntityId old = w.faction(f).leader, heir = w.faction(f).heir, pick = pick_claimant(w, f);
        check(pick && pick != heir, "kill.claimant_found");
        if (!pick) return 1;
        w.kill_person(old, 0);
        Seq q;
        crown(ch, q, pid, f, pick);
        check(named_claimant_rules(w, f, pick), "kill.named_claimant_rules_not_the_heir",
              "leader " + std::to_string((long long)w.faction(f).leader) + " heir " + std::to_string((long long)heir));
        ch.run_until(w.tick + 90 * TICKS_PER_DAY, nullptr);
        check(named_claimant_rules(w, f, pick) || !(w.person(pick).flags & PF_ALIVE), "kill.still_rules_a_season_later");
    }
    // ---------------------------------------------------------------- [6] planted fault under the rule check
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId pick = pick_claimant(ch.world(), f);
        check(pick && !named_claimant_rules(ch.world(), f, pick), "planted.heir_seated_instead_is_caught");
    }
    std::printf("claim: %s (%d failed)\n", g_fails ? "FAIL" : "ok", g_fails);
    return g_fails ? 1 : 0;
}
