// The instanced battle (OP_P_BATTLE, GAME_PLAN §4.5): a player's command holds two hostile hosts for the Bubble
// (PTF_IN_BUBBLE) and later applies the slice the Bubble fought.
//   [1] the hold: open marks both hosts; for a day they neither march nor fight (the twin without the hold moves);
//       a second open of a held pair is refused (204), a close of an unheld pair too (205);
//   [2] the close: troops -= troops x slice share lost x 45 %; a decided slice moves morale (+0.05 / -0.30) and
//       sends the loser home like OP_BATTLE; EK_BATTLE placed at the player's location, PLAYER-flagged; the hold
//       is released; ABANDONED releases untouched;
//   [3] save/load with a held pair: round trip and the run continues bit-identically (the flag is state);
//   [4] no draw: a world that never sees OP_P_BATTLE is the goldens' world (tests/goldens.sh); here, a world with a
//       player that opens and abandons at once continues with the same hash as its twin that never did.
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
// Two live hosts of realms at war with each other (lowest ids), or {0, 0}.
std::pair<EntityId, EntityId> hostile_pair(const World& w) {
    for (EntityId a : w.live_armies)
        for (EntityId b : w.live_armies)
            if (a < b && w.at_war(w.party(a).owner, w.party(b).owner)) return {a, b};
    return {0, 0};
}
EntityId join(Chronicle& ch, EntityId sid) {
    ch.player_join(0, sid, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
void battle(Chronicle& ch, EntityId pid, u32 seq, EntityId a, EntityId b, i64 phase_outcome, i64 counts) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq; pc.op = OP_P_BATTLE;
    pc.args[0] = (i64)a; pc.args[1] = (i64)b; pc.args[2] = phase_outcome; pc.args[3] = counts;
    const Tick at = std::max<Tick>(ch.world().next_tick, ch.world().tick + 1);   // the gdx next_arrival rule
    ch.submit_command(pc, at);
    ch.run_until(at, nullptr);
}
i64 pack(u32 an, u32 al, u32 bn, u32 bl) { return (i64)an | ((i64)al << 16) | ((i64)bn << 32) | ((i64)bl << 48); }
i64 last_reject(const World& w) { return w.diagnostics.size() >= 4 ? w.diagnostics.back() : -1; }
const Event* last_event(const World& w, u16 kind) {
    for (size_t i = w.events.size(); i-- > 0;) if (w.events[i].kind == kind) return &w.events[i];
    return nullptr;
}
} // namespace

int main() {
    // Find a seed and a month where two hostile hosts are in the field.
    u64 seed = 0; Tick T = 0;
    for (u64 s = 1; s <= 12 && !seed; ++s) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, s)) return 2;
        for (Tick t = TICKS_PER_YEAR; t <= 6 * TICKS_PER_YEAR; t += TICKS_PER_DAY * 5) {
            ch.run_until(t, nullptr);
            if (hostile_pair(ch.world()).first) { seed = s; T = t; break; }
        }
    }
    check(seed != 0, "setup.hostile_hosts", "seed " + std::to_string(seed) + " day " + std::to_string(T / TICKS_PER_DAY));
    if (!seed) return 1;

    // ---------------------------------------------------------------- [1] the hold
    Chronicle ch(nullptr, 64), twin(nullptr, 64);
    make_world(ch, seed); make_world(twin, seed);
    ch.run_until(T, nullptr); twin.run_until(T, nullptr);
    auto pr = hostile_pair(ch.world());
    const EntityId A = pr.first, B = pr.second;
    const EntityId place = ch.world().party(A).home;
    const EntityId pid = join(ch, place);
    join(twin, place);
    battle(ch, pid, 1, A, B, BP_OPEN, 0);
    check((ch.world().party(A).flags & PTF_IN_BUBBLE) && (ch.world().party(B).flags & PTF_IN_BUBBLE), "hold.open_marks_both");
    const Party a0 = ch.world().party(A), b0 = ch.world().party(B);
    twin.run_until(twin.world().tick + 1, nullptr);
    ch.run_until(ch.world().tick + TICKS_PER_DAY, nullptr);
    twin.run_until(twin.world().tick + TICKS_PER_DAY, nullptr);
    const Party& a1 = ch.world().party(A);
    const Party& b1 = ch.world().party(B);
    check(a1.x == a0.x && a1.z == a0.z && b1.x == b0.x && b1.z == b0.z && a1.troops == a0.troops && b1.troops == b0.troops,
          "hold.a_day_without_march_or_battle", "troops " + std::to_string(a1.troops) + "/" + std::to_string(b1.troops));
    const Party& ta = twin.world().party(A);
    const Party& tb = twin.world().party(B);
    check(!(ta.flags & PTF_ALIVE) || !(tb.flags & PTF_ALIVE) || ta.x != a0.x || ta.z != a0.z || tb.x != b0.x || ta.troops != a0.troops,
          "hold.the_twin_moved_on");
    battle(ch, pid, 2, A, B, BP_OPEN, 0);
    check(last_reject(ch.world()) == 204, "hold.second_open_refused", std::to_string(last_reject(ch.world())));

    // ---------------------------------------------------------------- [2] the close
    {
        const u32 ta0 = ch.world().party(A).troops, tb0 = ch.world().party(B).troops;
        const fx ma = ch.world().party(A).morale, mb = ch.world().party(B).morale;
        battle(ch, pid, 3, A, B, BP_CLOSE | (BO_OURS << 4), pack(14, 4, 11, 8));
        const World& w = ch.world();
        const u32 ea = ta0 - (u32)((u64)ta0 * 4 * 45 / (14 * 100)), eb = tb0 - (u32)((u64)tb0 * 8 * 45 / (11 * 100));
        const Party& pa = w.party(A);
        const Party& pb = w.party(B);
        check(pa.troops == ea && (pb.troops == eb || !(pb.flags & PTF_ALIVE)), "close.troops_follow_the_slice",
              std::to_string(pa.troops) + "/" + std::to_string(ea) + " " + std::to_string(pb.troops) + "/" + std::to_string(eb));
        check(pa.morale == fx_min(FXR(12, 10), fx_add(ma, FXR(5, 100))) && pb.morale == fx_max(FXR(2, 10), fx_sub(mb, FXR(3, 10))) && pb.goal == 0,
              "close.morale_and_retreat_as_op_battle");
        check(!(pa.flags & PTF_IN_BUBBLE) && !(pb.flags & PTF_IN_BUBBLE), "close.hold_released");
        const Event* e = last_event(w, EK_BATTLE);
        check(e && (e->flags & EF_PLAYER) && e->place == w.person(pid).location && e->payload[0] == (i64)((ta0 - ea) + (tb0 - eb)),
              "close.ek_battle_at_the_player", e ? std::to_string(e->payload[0]) : "none");
        battle(ch, pid, 4, A, B, BP_CLOSE | (BO_OURS << 4), pack(14, 4, 11, 8));
        // 205 (no battle open) - or 202 when the beaten host fell under 40 and was disbanded by the close.
        check(last_reject(w) == ((w.party(B).flags & PTF_ALIVE) ? 205 : 202), "close.unheld_refused", std::to_string(last_reject(w)));
    }

    // ---------------------------------------------------------------- [3] save/load with a held pair
    {
        Chronicle c2(nullptr, 64), tw(nullptr, 64);
        make_world(c2, seed); make_world(tw, seed);
        c2.run_until(T, nullptr); tw.run_until(T, nullptr);
        const EntityId p2 = join(c2, place);
        join(tw, place);
        battle(c2, p2, 1, A, B, BP_OPEN, 0);
        std::vector<u8> snap = c2.save_bytes();
        Chronicle re(nullptr, 64); std::string err;
        const bool ok = re.load_bytes(snap, kSchema, err);
        check(ok && re.state_hash(nullptr) == c2.state_hash(nullptr) && (re.world().party(A).flags & PTF_IN_BUBBLE), "save.round_trip_held", err);
        const Tick end = c2.world().tick + 10 * TICKS_PER_DAY;
        c2.run_until(end, nullptr); re.run_until(end, nullptr);
        check(c2.state_hash(nullptr) == re.state_hash(nullptr), "save.continues_identically");
        // [4] open and ABANDONED at once vs a twin that never did: no draw, no trace but the journal's seq.
        Chronicle c3(nullptr, 64);
        make_world(c3, seed); c3.run_until(T, nullptr);
        const EntityId p3 = join(c3, place);
        battle(c3, p3, 1, A, B, BP_OPEN, 0);
        battle(c3, p3, 2, A, B, BP_CLOSE | (BO_ABANDONED << 4), 0);
        tw.run_until(c3.world().tick, nullptr);
        const Party& x = c3.world().party(A);
        const Party& y = tw.world().party(A);
        check(x.troops == y.troops && x.morale == y.morale && !(x.flags & PTF_IN_BUBBLE), "abandon.released_untouched");
        const Tick e2 = c3.world().tick + 30 * TICKS_PER_DAY;
        c3.run_until(e2, nullptr); tw.run_until(e2, nullptr);
        u64 h3 = 0, ht = 0;
        for (auto& p : c3.world().parties) h3 = h3 * 1315423911u + p.troops + (u64)p.x * 7 + (u64)p.flags;
        for (auto& p : tw.world().parties) ht = ht * 1315423911u + p.troops + (u64)p.x * 7 + (u64)p.flags;
        check(h3 == ht, "abandon.armies_continue_as_the_twin");
    }
    std::printf("battle_test: %d failure(s)\n", g_fails);
    return g_fails ? 1 : 0;
}
