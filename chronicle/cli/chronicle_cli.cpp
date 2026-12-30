// chronicle_cli: headless Chronicle runner (SIM_CONTRACT §16.2).
//   chronicle_cli --preset <path> --seed S --years N [--hash] [--threads T] [--nudge "<entity>:<trait>:<delta>@<tick>"]
//                 [--set key=value]... [--schema <path>] [--par-min N] [--min-importance X] [--quiet] [--summary]
//                 [--save-at Y:path]... [--load path] [--verify-replay keyframe.sav snapshot.sav]
// The CLI is the "theme" side: theme/theme.cpp turns NameRef seeds and core tokens into words.
// Floats are fine here (display and timing only); the library itself is float-free.
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <string>
#include <vector>
#include "lairs.h"
#include "chronicle.h"
#include "knobs.h"
#include "rules.h"
#include "theme.h"
#include "pool.h"
#include "sites.h"
#include "animals.h"
#include "situations.h"
#include "m4_views.h"
#include "world_sites.h"

using namespace chr;

namespace {
double fxd(fx v) { return v / 65536.0; }

struct WallProfiler : Profiler {
    std::chrono::steady_clock::time_point t0;
    double total[SYS_COUNT] = {}, worst[SYS_COUNT] = {};
    unsigned long long passes[SYS_COUNT] = {}, issuers[SYS_COUNT] = {}, cmds[SYS_COUNT] = {};
    void begin(int) override { t0 = std::chrono::steady_clock::now(); }
    void end(int s, size_t n, size_t c) override {
        double us = std::chrono::duration<double, std::micro>(std::chrono::steady_clock::now() - t0).count();
        total[s] += us; if (us > worst[s]) worst[s] = us; passes[s]++; issuers[s] += n; cmds[s] += c;
    }
    void print() const {
        for (int s = 0; s < SYS_COUNT; ++s) if (passes[s])
            std::printf("  profile %-10s passes %8llu  total %8.1f ms  mean %7.1f us  worst %8.1f us  issuers/pass %6.1f  cmds/pass %6.1f\n",
                        kSystemNames[s], passes[s], total[s] / 1000, total[s] / (double)passes[s], worst[s],
                        (double)issuers[s] / (double)passes[s], (double)cmds[s] / (double)passes[s]);
    }
};

void usage() {
    std::fprintf(stderr, "usage: chronicle_cli --preset <path> --seed S --years N [--hash] [--threads T] "
                         "[--nudge \"<entity>:<trait>:<delta>@<tick>\"] [--set key=value] [--schema path] [--par-min N] "
                         "[--min-importance X] [--quiet] [--summary] [--trace] [--profile] [--save-at Y:path] [--load path] "
                         "[--verify-replay keyframe snapshot] [--config record.json] [--rules] [--no-rules]\n"
                         "  [--players script] [--players-reverse] [--delta-check base_year] [--days D]\n"
                         "  [--site <settlement> [--json] [--site-out path]] [--ignite <settlement>@<tick>[:intensity[:delay_h]]]\n"
                         "  [--animals [all|wild|<settlement>|<animal_id>]] [--prices <settlement|all>] [--caravans]\n"
                         "  [--situations [open|all|<settlement>]] [--situations-all] [--why <event_id>]\n"
                         "  [--sites [all|dungeon|lair|ruin|shrine|battlefield|mass_grave|plague_pit|landmark]] [--poi-events]\n"
                         "  [--open]  at the end print the wars and plots under way and how many players are in them\n"
                         "  [--realms-every]  at every decade print one line of each realm's settlements (tools/world_vitality Rise table)\n"
                         "  [--stream-scale <stream id, e.g. 0x0903>]  print the stream's chance/spread scale after worldgen and exit\n"
                         "  settlement: numeric id | 0x hex id | s<N> (serial) | hamlet (lowest-id tier-0 settlement at the end) | all\n"
                         "  entity: numeric id | 0x hex id | ruler | rulerN (ruler of realm #N)\n"
                         "  trait: bold kind honest greedy pious ambitious loyal hot | 0-7;  tick: minutes | y<years>\n");
}
// --ignite <settlement>@<tick>[:intensity[:delay_h]]: a debug fire (host journal entry, OP_FIRE_IGNITE), the
// history nudge of the M3 site gate (tests/sites.sh). Settlement refs as --site.
i64 settlement_ref(const std::string& t) {
    if (!t.empty() && t[0] == 's') return (i64)make_id(T_SETTLEMENT, (u64)std::atoll(t.c_str() + 1));
    return (i64)std::strtoull(t.c_str(), nullptr, 0);
}
bool parse_ignite(const std::string& s, JournalEntry& e) {
    size_t at = s.find('@');
    if (at == std::string::npos) return false;
    std::string tk = s.substr(at + 1);
    i64 intensity = 110, delay = 1;
    size_t c1 = tk.find(':');
    if (c1 != std::string::npos) {
        std::string rest = tk.substr(c1 + 1); tk = tk.substr(0, c1);
        size_t c2 = rest.find(':');
        intensity = std::atoll(rest.substr(0, c2).c_str());
        if (c2 != std::string::npos) delay = std::atoll(rest.substr(c2 + 1).c_str());
    }
    if (tk.empty()) return false;
    e = JournalEntry();
    e.arrival = (tk[0] == 'y') ? (Tick)std::atoll(tk.c_str() + 1) * TICKS_PER_YEAR : (Tick)std::atoll(tk.c_str());
    e.kind = JK_COMMAND;
    // "hamlet" (the smallest kind of place, a person-sized cause for tools/world_vitality) is resolved once the
    // world exists: -1 stands for it until then.
    e.payload[0] = OP_FIRE_IGNITE; e.payload[1] = s.substr(0, at) == "hamlet" ? -1 : settlement_ref(s.substr(0, at));
    e.payload[2] = intensity < 1 ? 1 : (intensity > 255 ? 255 : intensity); e.payload[3] = delay < 1 ? 1 : (delay > 24 ? 24 : delay);
    return e.payload[1] > 0 || e.payload[1] == -1;
}
bool parse_nudge(const std::string& s, JournalEntry& e) {
    size_t c1 = s.find(':'), c2 = s.find(':', c1 + 1), at = s.find('@');
    if (c1 == std::string::npos || c2 == std::string::npos || at == std::string::npos) return false;
    std::string ent = s.substr(0, c1), tr = s.substr(c1 + 1, c2 - c1 - 1), dl = s.substr(c2 + 1, at - c2 - 1), tk = s.substr(at + 1);
    i64 target;
    if (ent.rfind("ruler", 0) == 0) target = -(ent.size() > 5 ? std::atoll(ent.c_str() + 5) : 1);
    else target = (i64)std::strtoull(ent.c_str(), nullptr, 0);
    i64 trait = -1;
    for (int i = 0; i < 8; ++i) if (tr == theme::trait_name(i)) trait = i;
    if (trait < 0) trait = std::atoll(tr.c_str());
    Tick tick = (tk[0] == 'y') ? (Tick)std::atoll(tk.c_str() + 1) * TICKS_PER_YEAR : (Tick)std::atoll(tk.c_str());
    e = JournalEntry();
    e.arrival = tick; e.kind = JK_COMMAND;
    e.payload[0] = OP_NUDGE_TRAIT; e.payload[1] = target; e.payload[2] = trait; e.payload[3] = std::atoll(dl.c_str());
    return true;
}
// Player script (--players, tests/two_players.sh): one input per line, "<when> <slot> <verb> args...".
//   when: minutes | y<years>[+<minutes>]          refs: s<N> settlement, p<N> province, self, slot<K>
//   verbs: join <s> | leave <seq> | focus <seq> <p> | compress <seq> <factor>
//          cmd <seq> travel <s> | cmd <seq> buy <s> <good> <n> | cmd <seq> pay <person> <coin> | cmd <seq> rest
//          cmd <seq> as <person> ...  (forged actor: must be rejected)  | deed <seq> <kind> <target>
//          cmd <seq> directive <kind 1..5> [settlement] (the realm the actor is sworn to)   refs also: ruler_s<N>, enemy_s<N>
//          cmd <seq> plot <action> [person] [amount] (OP_P_PLOT on the realm the actor is sworn to; action = start | join |
//              back | win_persuade | win_pay | strike | revolt | expose | leave)   refs also: lord_s<N>, claimant_s<N>, court_s<N>
struct PlayerLine { Tick when = 0; u32 line = 0; std::vector<std::string> tok; };
Tick parse_when(const std::string& t) {
    if (t.empty()) return 0;
    if (t[0] == 'd') {
        size_t plus = t.find('+');
        Tick w = (Tick)std::atoll(t.c_str() + 1) * TICKS_PER_DAY;
        return plus == std::string::npos ? w : w + (Tick)std::atoll(t.c_str() + plus + 1);
    }
    if (t[0] != 'y') return (Tick)std::atoll(t.c_str());
    size_t plus = t.find('+');
    Tick w = (Tick)std::atoll(t.c_str() + 1) * TICKS_PER_YEAR;
    return plus == std::string::npos ? w : w + (Tick)std::atoll(t.c_str() + plus + 1);
}
bool load_players(const std::string& path, std::vector<PlayerLine>& out) {
    std::vector<u8> b;
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) return false;
    u8 buf[4096];
    for (size_t n; (n = std::fread(buf, 1, sizeof buf, f)) > 0;) b.insert(b.end(), buf, buf + n);
    std::fclose(f);
    std::string text(b.begin(), b.end()), cur;
    u32 ln = 0;
    for (size_t i = 0; i <= text.size(); ++i) {
        char c = i < text.size() ? text[i] : (char)10;
        if (c != (char)10) { if (c != (char)13) cur += c; continue; }
        ++ln;
        PlayerLine pl; pl.line = ln;
        std::string t;
        for (size_t k = 0; k <= cur.size(); ++k) {
            char d = k < cur.size() ? cur[k] : ' ';
            if (d == '#') break;
            if (d == ' ' || d == (char)9) { if (!t.empty()) pl.tok.push_back(t); t.clear(); } else t += d;
        }
        if (!t.empty()) pl.tok.push_back(t);
        cur.clear();
        if (pl.tok.size() < 3) continue;
        pl.when = parse_when(pl.tok[0]);
        out.push_back(pl);
    }
    std::stable_sort(out.begin(), out.end(), [](const PlayerLine& a, const PlayerLine& c) { return a.when < c.when; });
    return true;
}
i64 player_ref(const World& w, u8 slot, const std::string& t) {
    if (t == "self") { const PlayerSlot* s = w.slot_row(slot); return s ? (i64)s->person : 0; }
    if (t.rfind("slot", 0) == 0) { const PlayerSlot* s = w.slot_row((u8)std::atoi(t.c_str() + 4)); return s ? (i64)s->person : 0; }
    if (t == "caravan_transit") {
        for (EntityId pid : w.live_caravans) {
            const Party& p = w.party(pid);
            if (p.order == PO_TRADE || p.order == PO_RETURN) return (i64)pid;
        }
        return !w.live_caravans.empty() ? (i64)w.live_caravans[0] : 0;
    }
    if (t.rfind("ruler_s", 0) == 0) {                  // the ruler of settlement N's realm (to adopt with join)
        const EntityId sid = make_id(T_SETTLEMENT, (u64)std::atoll(t.c_str() + 7));
        if (id_index(sid) >= w.settlements.size()) return 0;
        const EntityId f = w.settlement(sid).owner;
        return f && (w.faction(f).flags & FF_ALIVE) ? (i64)w.faction(f).leader : 0;
    }
    if (t.rfind("enemy_s", 0) == 0) {                  // the lowest-id town of a realm bordering settlement N's realm
        const EntityId sid = make_id(T_SETTLEMENT, (u64)std::atoll(t.c_str() + 7));
        if (id_index(sid) >= w.settlements.size()) return 0;
        const EntityId f = w.settlement(sid).owner;
        if (!f || !(w.faction(f).flags & FF_ALIVE)) return 0;
        u64 best = 0;
        for (EntityId s : w.faction(f).settlements)
            for (u32 j : w.routes[id_index(s)]) {
                const EntityId o = w.settlements[j].owner;
                if (!o || o == f || !(w.faction(o).flags & FF_ALIVE) || w.at_war(f, o) || w.pacted(f, o)) continue;
                const u64 cand = (u64)w.settlements[j].id;
                if (!best || cand < best) best = cand;
            }
        return (i64)best;
    }
    if (t.rfind("lord_s", 0) == 0 || t.rfind("claimant_s", 0) == 0 || t.rfind("court_s", 0) == 0) {
        // Plots (§20.12), in the realm of settlement N: lord_s = its most famous office holder other than the ruler and
        // heir (a great lord to adopt with join); claimant_s = the person a plot may name as claimant, not of the ruler's
        // blood, most willing to stand (plot_approach_odds; lowest id on a tie); court_s = the officer in no plot, not the
        // ruler, the heir, the actor or kin, most willing to be won (as a player reading the odds would choose).
        const size_t us = t.find("_s");
        const EntityId sid = make_id(T_SETTLEMENT, (u64)std::atoll(t.c_str() + us + 2));
        if (id_index(sid) >= w.settlements.size()) return 0;
        const EntityId f = w.settlement(sid).owner;
        if (!f || !(w.faction(f).flags & FF_ALIVE) || !w.faction(f).leader) return 0;
        const Faction& fa = w.faction(f);
        const Person& r = w.person(fa.leader);
        const PlayerSlot* me = w.slot_row(slot);
        const EntityId self = me ? me->person : 0;
        auto kin = [&](const Person& n) { return n.spouse == r.id || n.parent == r.id || r.parent == n.id || (n.parent && n.parent == r.parent); };
        EntityId best = 0; fx bf = FX_MIN;
        w.each_faction_living(f, [&](const Person& p) {
            if (!(p.flags & PF_ALIVE) || p.liege != f || p.id == fa.leader || p.id == self || (p.flags & PF_PLAYER) || p.role == ROLE_CHILD) return;
            if (t[0] == 'l') { if (p.office && p.id != fa.heir && (p.fame > bf || !best)) { bf = p.fame; best = p.id; } return; }
            const bool claim = t[0] == 'c' && t[1] == 'l';
            if (kin(p) || (claim ? !plot_claimant_ok(w, f, p.id) : (p.plot || p.id == fa.heir || !(p.office || p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL)))) return;
            const fx a = self ? plot_approach_odds(w, self, f, p.id, claim ? (u8)PA_BACK : (u8)PA_WIN_PERSUADE, 0).accept : 0;
            if (!best || a > bf) { bf = a; best = p.id; }
        });
        return (i64)best;
    }
    if (t.rfind("sit", 0) == 0) return (i64)make_id(T_SITUATION, (u64)std::atoll(t.c_str() + 3));
    if (t[0] == 's') return (i64)make_id(T_SETTLEMENT, (u64)std::atoll(t.c_str() + 1));
    if (t[0] == 'p') return (i64)make_id(T_PROVINCE, (u64)std::atoll(t.c_str() + 1));
    if (t[0] == 'c') return (i64)make_id(T_PARTY, (u64)std::atoll(t.c_str() + 1));
    if (t[0] == 'b') return (i64)make_id(T_BUILDING, (u64)std::atoll(t.c_str() + 1));
    if (t[0] == 'a') return (i64)make_id(T_ANIMAL, (u64)std::atoll(t.c_str() + 1));
    return (i64)std::strtoull(t.c_str(), nullptr, 0);
}
// Submits one script line (the client knows its own person once it has joined: refs resolve now).
bool submit_player_line(Chronicle& ch, const PlayerLine& pl) {
    const World& w = ch.world();
    u8 slot = (u8)std::atoi(pl.tok[1].c_str());
    const std::string& verb = pl.tok[2];
    auto arg = [&](size_t i) { return i < pl.tok.size() ? pl.tok[i] : std::string("0"); };
    auto num = [&](size_t i) { return (u32)std::atoll(arg(i).c_str()); };
    if (verb == "join") { ch.player_join(slot, (EntityId)player_ref(w, slot, arg(3)), pl.tok.size() > 4 ? (EntityId)player_ref(w, slot, arg(4)) : 0, pl.when); return true; }
    if (verb == "leave") { ch.player_leave(slot, num(3), pl.when); return true; }
    if (verb == "focus") { ch.set_focus_province(slot, (EntityId)player_ref(w, slot, arg(4)), num(3), pl.when); return true; }
    if (verb == "compress") { ch.request_compression(slot, (u16)num(4), num(3), pl.when); return true; }
    if (verb == "deed") {
        Deed d; d.slot = slot; d.bubble_seq = num(3); d.kind = (u16)num(4);
        d.agent = (EntityId)player_ref(w, slot, "self"); d.targets[0] = (EntityId)player_ref(w, slot, arg(5));
        d.place = w.person_exists(d.agent) ? w.person(d.agent).location : 0; d.magnitude = FX_ONE;
        ch.submit_deed(d, pl.when); return true;
    }
    if (verb == "deed_deliver" || verb == "deed_escort" || verb == "deed_raid" ||
        verb == "deed_burn" || verb == "deed_kill_bandit" || verb == "deed_mediate" ||
        verb == "deed_debt" || verb == "deed_rescue") {
        Deed d; d.slot = slot; d.bubble_seq = num(3);
        d.agent = (EntityId)player_ref(w, slot, "self");
        d.place = w.person_exists(d.agent) ? w.person(d.agent).location : 0;
        d.magnitude = FX_ONE;
        d.witness_count = 1;
        d.witnesses[0] = d.agent;
        if (verb == "deed_deliver") {
            d.kind = DK_TRADE; d.subkind = DS_DELIVER_GOODS;
            d.place = (EntityId)player_ref(w, slot, arg(4));
            d.targets[0] = d.place;
            d.payload[0] = std::atoll(arg(5).c_str());
            d.payload[1] = std::atoll(arg(6).c_str());
            if (d.payload[1] <= 0) d.payload[1] = 200;
        } else if (verb == "deed_escort") {
            d.kind = DK_ESCORT; d.subkind = DS_ESCORT_CARAVAN;
            d.targets[0] = (EntityId)player_ref(w, slot, arg(4));
        } else if (verb == "deed_raid") {
            d.kind = DK_THEFT; d.subkind = DS_RAID_CARAVAN;
            d.targets[0] = (EntityId)player_ref(w, slot, arg(4));
            if (pl.tok.size() > 5) d.payload[0] = std::atoll(arg(5).c_str());
        } else if (verb == "deed_burn") {
            d.kind = DK_ARSON; d.subkind = DS_BURN_BUILDING;
            EntityId tgt = (EntityId)player_ref(w, slot, arg(4));
            d.targets[0] = tgt;
            if (id_type(tgt) == T_SETTLEMENT) d.place = tgt;
            d.payload[0] = pl.tok.size() > 5 ? (i64)std::atoll(arg(5).c_str()) : (i64)GOOD_STAPLE;
            d.payload[1] = pl.tok.size() > 6 ? std::atoll(arg(6).c_str()) : 85;
        } else if (verb == "deed_kill_bandit") {
            d.kind = DK_KILL; d.subkind = DS_KILL_BANDIT_CAPTAIN;
            d.place = (EntityId)player_ref(w, slot, arg(4));
            d.targets[0] = pl.tok.size() > 5 ? (EntityId)player_ref(w, slot, arg(5)) : 0;
        } else if (verb == "deed_mediate") {
            d.kind = DK_MEDIATE; d.subkind = DS_MEDIATE_FEUD;
            d.place = (EntityId)player_ref(w, slot, arg(4));
            d.targets[0] = pl.tok.size() > 5 ? (EntityId)player_ref(w, slot, arg(5)) : 0;
        } else if (verb == "deed_debt") {
            d.kind = DK_GIFT; d.subkind = DS_SETTLE_DEBT;
            d.place = (EntityId)player_ref(w, slot, arg(4));
            d.targets[0] = pl.tok.size() > 5 ? (EntityId)player_ref(w, slot, arg(5)) : 0;
        } else if (verb == "deed_rescue") {
            d.kind = DK_RESCUE; d.subkind = DS_RESCUE_MISSING;
            d.place = (EntityId)player_ref(w, slot, arg(4));
            d.targets[0] = pl.tok.size() > 5 ? (EntityId)player_ref(w, slot, arg(5)) : 0;
        }
        ch.submit_deed(d, pl.when);
        return true;
    }
    if (verb != "cmd") return false;
    PlayerCommand pc; pc.slot = slot; pc.client_seq = num(3); pc.actor_id = (EntityId)player_ref(w, slot, "self");
    size_t k = 4;
    if (arg(k) == "as") { pc.actor_id = (EntityId)player_ref(w, slot, arg(k + 1)); k += 2; }
    std::string op = arg(k);
    if (op == "travel") { pc.op = OP_P_TRAVEL; pc.args[0] = player_ref(w, slot, arg(k + 1)); }
    else if (op == "buy") { pc.op = OP_P_BUY; pc.args[0] = player_ref(w, slot, arg(k + 1)); pc.args[1] = std::atoll(arg(k + 2).c_str()); pc.args[2] = std::atoll(arg(k + 3).c_str()); }
    else if (op == "sell") { pc.op = OP_P_SELL; pc.args[0] = player_ref(w, slot, arg(k + 1)); pc.args[1] = std::atoll(arg(k + 2).c_str()); pc.args[2] = std::atoll(arg(k + 3).c_str()); }
    else if (op == "pay") { pc.op = OP_P_PAY; pc.args[0] = player_ref(w, slot, arg(k + 1)); pc.args[1] = std::atoll(arg(k + 2).c_str()); }
    else if (op == "rest") pc.op = OP_P_REST;
    else if (op == "directive") {                       // directive <kind 1..5> [settlement]: the realm the actor is sworn to
        pc.op = OP_P_DIRECTIVE;
        const EntityId me = (EntityId)pc.actor_id;
        EntityId f = me && w.person_exists(me) ? w.person(me).liege : 0;
        if ((!f || id_type(f) != T_FACTION) && me && w.person_exists(me) && w.person(me).residence) f = w.settlement(w.person(me).residence).owner;
        pc.args[0] = (i64)f; pc.args[1] = std::atoll(arg(k + 1).c_str());
        pc.args[2] = pl.tok.size() > k + 2 ? player_ref(w, slot, arg(k + 2)) : 0;
    }
    else if (op == "plot") {                            // plot <action> [person] [amount]: the realm the actor is sworn to
        pc.op = OP_P_PLOT;
        const EntityId me = (EntityId)pc.actor_id;
        pc.args[0] = me && w.person_exists(me) ? (i64)w.person(me).liege : 0;
        for (u8 a = 1; a < PA_COUNT; ++a) if (arg(k + 1) == plot_action_token(a)) pc.args[1] = a;
        pc.args[2] = pl.tok.size() > k + 2 ? player_ref(w, slot, arg(k + 2)) : 0;
        pc.args[3] = std::atoll(arg(k + 3).c_str());
    }
    else return false;
    ch.submit_command(pc, pl.when);
    return true;
}
std::string hash_line(const Chronicle& c) {
    std::vector<ChunkHash> chunks;
    u64 H = c.state_hash(&chunks);
    char b[64];
    std::snprintf(b, sizeof b, "year=%-3lld tick=%-10lld H=0x%016llx", (long long)year_of(c.world().tick), (long long)c.world().tick, (unsigned long long)H);
    std::string s = b;
    for (auto& k : chunks) { std::snprintf(b, sizeof b, " %s=%08llx", k.tag, (unsigned long long)(k.hash >> 32)); s += b; }
    return s;
}
bool read_file(const std::string& p, std::vector<u8>& b) {
    FILE* f = std::fopen(p.c_str(), "rb");
    if (!f) return false;
    u8 buf[65536];
    for (size_t n; (n = std::fread(buf, 1, sizeof buf, f)) > 0;) b.insert(b.end(), buf, buf + n);
    std::fclose(f);
    return true;
}
} // namespace

int main(int argc, char** argv) {
    std::string preset, schema, load_path, vr_key, vr_snap, map_dump;
    u64 seed = 1; i64 years = 100; i64 extra_days = 0; int threads = 8; u32 par_min = 64;
    bool hash = false, quiet = false, summary = false, trace = false, profile = false, rules_only = false, no_rules = false;
    fx min_imp = FXR(5, 10);
    std::vector<std::pair<std::string, std::string>> sets;
    std::vector<JournalEntry> nudges;
    std::map<i64, std::string> save_at;
    std::string players_path; bool players_reverse = false; bool show_open = false; i64 delta_year = -1;
    std::vector<u8> delta_base;
    std::string site_ref, site_out; bool site_json = false;
    std::string animals_ref, prices_ref, situations_ref, sites_ref;
    bool show_animals = false, show_caravans = false, show_situations = false, situations_all = false;
    bool show_sites = false, show_poi_events = false;
    u64 why_ev = 0;
    bool realms_every = false;                                // --realms-every: one "realms at year" line per decade
    i64 stream_scale = -1;                                    // --stream-scale <stream id>: print its 13.3 scales and exit
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        auto next = [&]() -> std::string { if (i + 1 >= argc) { usage(); std::exit(2); } return argv[++i]; };
        if (a == "--preset" || a == "--config") preset = next();
        else if (a == "--rules") rules_only = true;
        else if (a == "--no-rules") no_rules = true;
        else if (a == "--schema") schema = next();
        else if (a == "--seed") seed = std::strtoull(next().c_str(), nullptr, 0);
        else if (a == "--years") years = std::atoll(next().c_str());
        else if (a == "--days") extra_days = std::atoll(next().c_str());
        else if (a == "--threads") threads = std::atoi(next().c_str());
        else if (a == "--par-min") par_min = (u32)std::atoi(next().c_str());
        else if (a == "--hash") hash = true;
        else if (a == "--open") show_open = true;
        else if (a == "--quiet") quiet = true;
        else if (a == "--summary") summary = true;
        else if (a == "--trace") trace = true;
        else if (a == "--profile") profile = true;
        else if (a == "--load") load_path = next();
        else if (a == "--verify-replay") { vr_key = next(); vr_snap = next(); }
        else if (a == "--save-at") { std::string v = next(); size_t c = v.find(':'); if (c == std::string::npos) { usage(); return 2; } save_at[std::atoll(v.c_str())] = v.substr(c + 1); }
        else if (a == "--min-importance") { bool ok; min_imp = parse_decimal_fx(next(), ok); }
        else if (a == "--set") { std::string kv = next(); size_t eq = kv.find('='); if (eq == std::string::npos) { usage(); return 2; } sets.push_back({kv.substr(0, eq), kv.substr(eq + 1)}); }
        else if (a == "--players") players_path = next();
        else if (a == "--players-reverse") players_reverse = true;
        else if (a == "--delta-check") delta_year = std::atoll(next().c_str());
        else if (a == "--nudge") { JournalEntry e; if (!parse_nudge(next(), e)) { usage(); return 2; } nudges.push_back(e); }
        else if (a == "--ignite") { JournalEntry e; if (!parse_ignite(next(), e)) { usage(); return 2; } nudges.push_back(e); }
        else if (a == "--site") site_ref = next();
        else if (a == "--site-out") site_out = next();
        else if (a == "--map-dump") map_dump = next();
        else if (a == "--json") site_json = true;
        else if (a == "--animals") {
            show_animals = true;
            if (i + 1 < argc && argv[i + 1][0] != '-') animals_ref = argv[++i];
            else animals_ref = "all";
        }
        else if (a == "--prices") prices_ref = next();
        else if (a == "--caravans") show_caravans = true;
        else if (a == "--situations") {
            show_situations = true;
            if (i + 1 < argc && argv[i + 1][0] != '-') situations_ref = argv[++i];
            else situations_ref = "open";
        }
        else if (a == "--situations-all") { show_situations = true; situations_all = true; if (situations_ref.empty()) situations_ref = "all"; }
        else if (a == "--why") {
            std::string v = next();
            if (!v.empty() && v[0] == 'e') why_ev = (u64)make_id(T_EVENT, (u64)std::atoll(v.c_str() + 1));
            else why_ev = std::strtoull(v.c_str(), nullptr, 0);
        }
        else if (a == "--sites") {
            show_sites = true;
            if (i + 1 < argc && argv[i + 1][0] != '-') sites_ref = argv[++i];
            else sites_ref = "all";
        }
        else if (a == "--poi-events") show_poi_events = true;
        else if (a == "--realms-every") realms_every = true;
        else if (a == "--stream-scale") stream_scale = (i64)std::strtoll(next().c_str(), nullptr, 0);
        else { usage(); return 2; }
    }
    if (schema.empty()) {
        if (preset.empty()) schema = "../data/config/schema.json";
        else { size_t k = preset.find_last_of("/\\"); schema = (k == std::string::npos ? std::string(".") : preset.substr(0, k)) + "/../schema.json"; }
    }
    ThreadPool pool(threads);
    Chronicle ch(&pool, par_min);
    std::string err;

    if (!vr_key.empty()) {                                    // §15.3 --verify-replay
        std::vector<u8> sb;
        Chronicle snap(nullptr, par_min);
        if (!read_file(vr_snap, sb) || !snap.load_bytes(sb, schema, err)) { std::fprintf(stderr, "snapshot: %s\n", err.c_str()); return 1; }
        if (!ch.load(vr_key, schema, err)) { std::fprintf(stderr, "keyframe: %s\n", err.c_str()); return 1; }
        // The keyframe's journal is a prefix of the snapshot's: replay with the snapshot's journal.
        size_t cur = ch.world().journal_cursor;
        ch.world_mut().journal = snap.world().journal;
        if (cur > ch.world().journal.size()) { std::fprintf(stderr, "journal mismatch\n"); return 1; }
        Tick target = snap.world().tick;
        Tick from = ch.world().tick;
        ch.run_until(target, nullptr);
        u64 a = ch.state_hash(nullptr), b = snap.state_hash(nullptr);
        size_t replayed = 0;                                  // journal entries applied between keyframe and snapshot
        for (auto& e : snap.world().journal) if (e.arrival > from && e.arrival <= target) ++replayed;
        std::printf("verify-replay: keyframe tick %lld -> snapshot tick %lld (%zu journal entries, %zu replayed in between): replay H=0x%016llx snapshot H=0x%016llx %s\n",
                    (long long)from, (long long)target, snap.world().journal.size(), replayed, (unsigned long long)a, (unsigned long long)b,
                    a == b ? "MATCH" : "MISMATCH");
        return a == b ? 0 : 3;
    }

    Knobs knobs;
    auto t0 = std::chrono::steady_clock::now();
    if (!load_path.empty()) {
        if (!ch.load(load_path, schema, err)) { std::fprintf(stderr, "load error: %s\n", err.c_str()); return 1; }
        std::printf("loaded %s at tick %lld (year %lld)\n", load_path.c_str(), (long long)ch.world().tick, (long long)year_of(ch.world().tick));
    } else {
        if (preset.empty()) { usage(); return 2; }
        if (!knobs.load(schema, preset, sets, err)) { std::fprintf(stderr, "config error: %s\n", err.c_str()); return 1; }
        // Validation rules (CONFIG_SCHEMA §7, S14): errors block Generate, "adjust" rules apply their fix.
        if (!no_rules) {
            RuleReport rr;
            if (!evaluate_rules(knobs, schema, true, rr, err)) { std::fprintf(stderr, "rules: %s\n", err.c_str()); return 1; }
            if (rules_only) { std::printf("%s", format_rule_report(rr).c_str()); return rr.errors ? 1 : 0; }
            for (auto& h : rr.hits)
                if (h.severity == "error" || h.severity == "adjust" || (h.severity == "warn" && !quiet))
                    std::fprintf(stderr, "rule %s [%s] %s%s\n", h.id.c_str(), h.severity.c_str(), h.message.c_str(),
                                 h.action.empty() ? "" : ("  {" + h.action + "}").c_str());
            if (rr.errors) { std::fprintf(stderr, "config rejected by %d error rule(s) (--no-rules to override)\n", rr.errors); return 1; }
        }
        if (!ch.create(knobs, seed)) { std::fprintf(stderr, "create: %s\n", ch.world().wd_error.c_str()); return 1; }
        if (stream_scale >= 0) {
            const RngCtx& R = ch.world().R;
            const u32 k = stream_slot((Stream)stream_scale);
            std::printf("stream 0x%04llx chance_scale %lld spread_scale %lld (16.16)\n", (unsigned long long)stream_scale,
                        (long long)R.chance_scale[k], (long long)R.spread_scale[k]);
            return 0;
        }
    }
    WallProfiler prof;
    if (profile) ch.set_profiler(&prof);
    auto t1 = std::chrono::steady_clock::now();
    for (auto& n : nudges) {
        if (n.payload[0] == OP_FIRE_IGNITE && n.payload[1] == -1) {   // --ignite hamlet@...: the lowest-id tier-0 place
            for (auto& s : ch.world().settlements) if (s.tier == 0) { n.payload[1] = (i64)s.id; break; }
            if (n.payload[1] == -1) { std::fprintf(stderr, "--ignite hamlet: this world has no hamlet\n"); return 2; }
        }
        ch.submit(n);
    }
    const World& w = ch.world();
    u32 pop = 0; size_t notables = 0, caravans = 0;
    for (auto& s : w.settlements) pop += s.population;
    w.each_person([&](const Person& p) { if (p.flags & PF_ALIVE) ++notables; });
    for (auto& p : w.parties) if (p.kind == PK_CARAVAN) ++caravans;
    std::printf("chronicle_cli preset=%s seed=%llu years=%lld threads=%d settlements=%zu provinces=%zu realms=%zu notables=%zu households=%zu population=%u caravans=%zu map=%dx%d\n",
                load_path.empty() ? knobs.preset_id.c_str() : "(save)", (unsigned long long)w.R.seed, (long long)years, threads, w.settlements.size(),
                w.provinces.size(), w.factions.size(), notables, w.households.size(), pop, caravans, w.map.w, w.map.h);
    for (auto& m : knobs.missing()) std::printf("note: knob %s not in schema; using built-in default\n", m.c_str());

    size_t ev_cursor = load_path.empty() ? 0 : w.events.size();
    auto flush_events = [&](const Chronicle& c) {
        if (quiet) { ev_cursor = c.world().events.size(); return; }
        const World& ww = c.world();
        for (; ev_cursor < ww.events.size(); ++ev_cursor) {
            const Event& e = ww.events[ev_cursor];
            if (!theme::is_major(e, min_imp)) continue;
            std::printf("[%s] #%-6llu %s\n", theme::date(e.tick).c_str(), (unsigned long long)id_serial(e.id), theme::describe(ww, e).c_str());
        }
    };
    auto print_trace = [&](const Chronicle& c) {
        if (!trace) return;
        const World& ww = c.world();
        u32 tp = 0; double fs = 0, st[8] = {}, pr[8] = {}; size_t hh = 0;
        for (auto& s : ww.settlements) { tp += s.population; fs += fxd(s.food_security); hh += s.households.size();
            for (int g = 0; g < 8; ++g) { st[g] += s.stock[g] / 65536.0 / (s.population + 1); pr[g] += fxd(s.price[g]); } }
        double n = (double)ww.settlements.size();
        std::printf("  trace y%lld pop %u hh %zu fs %.2f stock/cap", (long long)year_of(ww.tick), tp, hh, fs / n);
        for (int g = 0; g < 8; ++g) std::printf(" %.1f", st[g] / n);
        std::printf(" price"); for (int g = 0; g < 8; ++g) std::printf(" %.2f", pr[g] / n);
        { unsigned wk[9] = {}, ld[8] = {}; double yl[8] = {};
          for (auto& s : ww.settlements) for (int g = 0; g < 8; ++g) { wk[g] += s.workers[g]; ld[g] += s.land[g]; yl[g] += fxd(s.yield[g]); }
          std::printf(" wk/land/yield"); for (int g = 0; g < 8; ++g) std::printf(" %u/%u/%.2f", wk[g], ld[g], yl[g] / n); }
        std::printf(":");
        for (auto& f : ww.factions) if (f.flags & FF_ALIVE)
            std::printf(" [#%llu s%zu coh %.2f leg %.2f adm %.1f/%.1f]", (unsigned long long)id_serial(f.id), f.settlements.size(),
                        fxd(f.cohesion), fxd(f.legitimacy), fxd(f.admin_capacity), fxd(f.admin_load));
        std::printf("\n");
    };
    auto on_decade = [&](const Chronicle& c) {
        flush_events(c);
        print_trace(c);
        if (hash) std::printf("%s\n", hash_line(c).c_str());
        if (realms_every) {
            // A per-decade view of who holds how many settlements, read by world_vitality.py's per-realm rise measure
            // (names joined by '|'; a realm with no settlement is left out). Output only: the sim is untouched.
            const World& cw = c.world();
            std::printf("realms at year %lld:", (long long)year_of(cw.tick));
            for (auto& f : cw.factions)
                if ((f.flags & FF_ALIVE) && !f.settlements.empty())
                    std::printf(" %s=%zu|", theme::realm_name(cw, f.id).c_str(), f.settlements.size());
            size_t peopled = 0;
            for (auto& s : cw.settlements) peopled += s.population > 0;
            std::printf("\ntowns with people at year %lld: %zu\n", (long long)year_of(cw.tick), peopled);
        }
        if (delta_year >= 0 && year_of(c.world().tick) == delta_year) delta_base = c.save_bytes();
        auto it = save_at.find(year_of(c.world().tick));
        if (it != save_at.end()) {
            bool ok = c.save(it->second);
            std::printf("saved %s at year %lld: %s\n", it->second.c_str(), (long long)year_of(c.world().tick), ok ? "ok" : "FAILED");
        }
    };
    flush_events(ch);
    if (load_path.empty()) {
        if (hash) std::printf("%s\n", hash_line(ch).c_str());
        print_trace(ch);
        if (auto it = save_at.find(0); it != save_at.end()) {
            bool ok = ch.save(it->second);
            std::printf("saved %s at year 0: %s\n", it->second.c_str(), ok ? "ok" : "FAILED");
        }
    }
    // Non-decade save points run to that year, save, then continue (up to tick `upto`).
    // A non-decade --delta-check base year is a snapshot point too.
    auto save_points = [&](Tick upto) {
        std::map<i64, std::string> points;
        for (auto& sa : save_at) if (sa.first % 10 != 0) points[sa.first] = sa.second;
        if (delta_year >= 0 && delta_year % 10 != 0 && !points.count(delta_year)) points[delta_year] = "";
        for (auto& sa : points) {
            if (sa.first * TICKS_PER_YEAR < w.next_tick || sa.first > years || sa.first * TICKS_PER_YEAR > upto) continue;
            ch.run_until(sa.first * TICKS_PER_YEAR, on_decade);
            flush_events(ch);
            if (sa.first == delta_year) delta_base = ch.save_bytes();
            if (sa.second.empty()) continue;
            bool ok = ch.save(sa.second);
            std::printf("saved %s at year %lld: %s\n", sa.second.c_str(), (long long)sa.first, ok ? "ok" : "FAILED");
        }
    };
    const Tick end_tick = years * TICKS_PER_YEAR + extra_days * TICKS_PER_DAY;
    if (!players_path.empty()) {
        // Players are clients: each input is submitted when the world reaches the tick before its
        // arrival (so "self" can name the person a join created). Entries sharing an arrival tick are
        // submitted in file order, or reversed with --players-reverse; P0 applies them by (slot, seq)
        // either way (arrival-order invariance, tests/two_players.sh).
        std::vector<PlayerLine> lines;
        if (!load_players(players_path, lines)) { std::fprintf(stderr, "cannot read %s\n", players_path.c_str()); return 1; }
        for (size_t i = 0; i < lines.size();) {
            size_t j = i;
            while (j < lines.size() && lines[j].when == lines[i].when) ++j;
            Tick when = lines[i].when;
            if (when < w.next_tick) { i = j; continue; }                     // already in the loaded journal
            if (when > end_tick) break;
            if (when > 0) { save_points(when - 1); ch.run_until(when - 1, on_decade); flush_events(ch); }
            for (size_t k = 0; k < j - i; ++k) {
                const PlayerLine& pl = lines[players_reverse ? j - 1 - k : i + k];
                if (!submit_player_line(ch, pl)) { std::fprintf(stderr, "%s:%u: bad player line\n", players_path.c_str(), pl.line); return 2; }
            }
            i = j;
        }
    }
    save_points(end_tick);
    ch.run_until(end_tick, on_decade);
    flush_events(ch);
    if (hash && (extra_days > 0 || (years > 0 && years % 10 != 0)))
        std::printf("%s\n", hash_line(ch).c_str());
    if (!players_path.empty()) {
        std::printf("players: %zu slot(s), %zu rejected input(s), compression x%u, region %zu province(s)\n", w.slots.size(), w.diagnostics.size() / 4,
                    (unsigned)w.compression_factor(), w.region_provinces().size());
        for (auto& s : w.slots) {
            const Person& p = w.person(s.person);
            std::printf("  slot %u person 0x%llx %s loc #%llu focus #%llu seq %u wealth %.2f rels %zu facts %zu\n", (unsigned)s.slot,
                        (unsigned long long)s.person, (s.flags & PSF_ACTIVE) ? "active" : "left", (unsigned long long)id_serial(p.location),
                        (unsigned long long)id_serial(s.focus_province), s.last_client_seq, p.wealth / 65536.0, p.rels.size(), p.facts.size());
        }
        for (size_t d = 0; d + 3 < w.diagnostics.size(); d += 4)
            std::printf("  rejected tick %lld slot %lld seq %lld reason %lld\n", (long long)w.diagnostics[d], (long long)w.diagnostics[d + 1],
                        (long long)w.diagnostics[d + 2], (long long)w.diagnostics[d + 3]);
    }
    if (delta_year >= 0) {
        // Delta round trip (§19.1 item 17, §20.5): base snapshot -> delta -> apply to a fresh load of the base
        // must reproduce this world byte for byte.
        if (delta_base.empty()) { std::fprintf(stderr, "delta-check: no snapshot at year %lld\n", (long long)delta_year); return 1; }
        Chronicle base(nullptr, par_min), back(nullptr, par_min);
        if (!base.load_bytes(delta_base, schema, err) || !back.load_bytes(delta_base, schema, err)) { std::fprintf(stderr, "delta-check: %s\n", err.c_str()); return 1; }
        Chronicle::DeltaStats st;
        std::vector<u8> d = ch.encode_delta(base, &st);
        bool ok = back.apply_delta(d, err);
        std::vector<u8> full = ch.save_bytes();
        bool same = ok && back.save_bytes() == full;
        std::vector<u8> d0 = ch.encode_delta(ch);                            // no change: header + empty tables
        Chronicle self(nullptr, par_min);
        bool ok0 = self.load_bytes(full, schema, err) && self.apply_delta(d0, err);
        // Versioned encoders (§20.5): bumping KNOB or ANML chunk_version on BOTH the empty delta d0 and
        // the non-empty delta d must be refused with zero mutation to the target world (no partial apply).
        auto check_bad_ver = [&](const std::vector<u8>& src_delta, const std::vector<u8>& base_snap, const char* tag) -> bool {
            std::vector<u8> dv = src_delta;
            size_t pos = 4 + 8 + 8 + 8 + 8;
            while (pos + 14 <= dv.size()) {
                u32 blen = (u32)dv[pos + 10] | ((u32)dv[pos + 11] << 8) | ((u32)dv[pos + 12] << 16) | ((u32)dv[pos + 13] << 24);
                if (std::memcmp(dv.data() + pos, tag, 4) == 0) {
                    ++dv[pos + 4];
                    Chronicle vchk(nullptr, par_min);
                    std::string verr;
                    if (!vchk.load_bytes(base_snap, schema, verr)) return false;
                    u64 h0 = vchk.state_hash(nullptr);
                    size_t ev0 = vchk.world().events.size();
                    return !vchk.apply_delta(dv, verr) &&
                           verr.find("chunk version") != std::string::npos && verr.find(tag) != std::string::npos &&
                           vchk.state_hash(nullptr) == h0 && vchk.world().events.size() == ev0 &&
                           vchk.save_bytes() == base_snap;
                }
                pos += 14 + (size_t)blen;
            }
            return false;
        };
        bool stale_refused = check_bad_ver(d0, full, "KNOB") && check_bad_ver(d0, full, "ANML") &&
                             check_bad_ver(d, delta_base, "KNOB") && check_bad_ver(d, delta_base, "ANML");
        std::printf("delta-check: year %lld -> %lld: delta %llu bytes (full save %zu), rows patched %u reshaped %u added %u; apply %s; "
                    "other chunk version %s (KNOB+ANML); empty delta %zu bytes %s\n",
                    (long long)delta_year, (long long)year_of(w.tick), (unsigned long long)st.bytes, full.size(), st.patched, st.reshaped, st.added,
                    same ? "BYTE-IDENTICAL" : ("FAILED " + err).c_str(), stale_refused ? "refused" : "ACCEPTED (FAILED)", d0.size(), ok0 && stale_refused ? "ok" : "FAILED");
        if (!same || !ok0 || !stale_refused) return 3;
    }
    auto t2 = std::chrono::steady_clock::now();
    if (!site_ref.empty()) {
        // M3 SiteDescriptor (sites.h): `--site X --json` prints the canonical one-line JSON (the same bytes the
        // GDExtension's get_site_descriptor_json returns); without --json, a one-line text summary.
        // `--site all` does every settlement, then a world line (history changes by kind, and how far the
        // per-building ruins follow the abstract `ruined` counter).
        std::vector<EntityId> sids;
        if (site_ref == "all") for (auto& s : w.settlements) sids.push_back(s.id);
        else if (site_ref == "hamlet") { for (auto& s : w.settlements) if (s.tier == 0) { sids.push_back(s.id); break; } }
        else sids.push_back((EntityId)settlement_ref(site_ref));
        std::string all_js;
        u64 ch[BH_COUNT] = {}, nb = 0, ruined_b = 0, ruined_s = 0, off = 0, towns_off = 0;
        for (EntityId sid : sids) {
            SiteDescriptor d;
            if (!site_descriptor(w, sid, d)) { std::fprintf(stderr, "site: no settlement %s\n", site_ref.c_str()); return 1; }
            SiteText tx{theme::town(w, d.settlement), theme::biome_name(d.biome)};
            std::string js = site_descriptor_json(w, d, tx);
            all_js += js; all_js += '\n';
            u32 n[BT_COUNT] = {}, ruined = 0, rdw = 0, aband = 0; size_t marks = 0;
            u32 c[BH_COUNT] = {};
            for (const Building* b : d.buildings) {
                n[b->type < BT_COUNT ? b->type : 0]++;
                ruined += (b->flags & BF_RUINED) != 0; aband += (b->flags & BF_ABANDONED) != 0; marks += b->history.size();
                if ((b->flags & BF_RUINED) && (b->type == BT_COTTAGE || b->type == BT_FARMSTEAD)) ++rdw;
                for (auto& m : b->history) if (m.change < BH_COUNT) { ++c[m.change]; ++ch[m.change]; }
            }
            nb += d.buildings.size(); ruined_b += rdw; ruined_s += d.ruined;
            u32 diff = rdw > d.ruined ? rdw - d.ruined : d.ruined - rdw;
            off += diff; towns_off += diff != 0;
            if (site_json) std::printf("%s\n", js.c_str());
            else
                std::printf("site %s (#%llu, %s, %s): %zu buildings (cottage %u, farmstead %u, barn %u, shrine %u, well %u), ruined %u "
                            "(dwellings %u, settlement.ruined %u), abandoned %u, %zu history rows (founded %u built %u expanded %u burned %u "
                            "rebuilt %u abandoned %u converted %u reoccupied %u demolished %u), site history %zu, plan_rev %u\n",
                            tx.name.c_str(), (unsigned long long)id_serial(sid), tier_token(d.tier), tx.biome.c_str(), d.buildings.size(),
                            n[BT_COTTAGE], n[BT_FARMSTEAD], n[BT_BARN], n[BT_WAYSIDE_SHRINE], n[BT_WELL], ruined, rdw, (unsigned)d.ruined, aband, marks,
                            c[BH_FOUNDED], c[BH_BUILT], c[BH_EXPANDED], c[BH_BURNED], c[BH_REBUILT], c[BH_ABANDONED], c[BH_CONVERTED], c[BH_REOCCUPIED],
                            c[BH_DEMOLISHED], d.row->history.size(), (unsigned)d.row->plan_rev);
        }
        if (sids.size() > 1 && !site_json)
            std::printf("sites world: %zu settlements, %llu buildings; history founded %llu built %llu expanded %llu burned %llu rebuilt %llu "
                        "abandoned %llu converted %llu reoccupied %llu demolished %llu cleared %llu; ruined dwellings %llu vs settlement.ruined %llu "
                        "(off by %llu in %llu towns); lot overlaps %llu; invariant violations %llu\n",
                        sids.size(), (unsigned long long)nb, (unsigned long long)ch[BH_FOUNDED], (unsigned long long)ch[BH_BUILT],
                        (unsigned long long)ch[BH_EXPANDED], (unsigned long long)ch[BH_BURNED], (unsigned long long)ch[BH_REBUILT],
                        (unsigned long long)ch[BH_ABANDONED], (unsigned long long)ch[BH_CONVERTED], (unsigned long long)ch[BH_REOCCUPIED],
                        (unsigned long long)ch[BH_DEMOLISHED], (unsigned long long)ch[BH_CLEARED], (unsigned long long)ruined_b, (unsigned long long)ruined_s,
                        (unsigned long long)off, (unsigned long long)towns_off, (unsigned long long)lot_overlaps(w),
                        (unsigned long long)site_invariant_violations(w));
        if (!site_out.empty()) {
            FILE* f = std::fopen(site_out.c_str(), "wb");
            if (!f || std::fwrite(all_js.data(), 1, all_js.size(), f) != all_js.size()) { std::fprintf(stderr, "site: cannot write %s\n", site_out.c_str()); return 1; }
            std::fclose(f);
        }
    }

    if (show_animals) {
        std::vector<EntityId> aids;
        if (animals_ref == "all") {
            aids = w.live_animals;
        } else if (animals_ref == "wild") {
            for (EntityId aid : w.live_animals) if (w.animal(aid).owner == 0) aids.push_back(aid);
        } else if (!animals_ref.empty() && animals_ref[0] == 'a') {
            EntityId aid = make_id(T_ANIMAL, (u64)std::atoll(animals_ref.c_str() + 1));
            if (w.animal_exists(aid)) aids.push_back(aid);
        } else {
            EntityId ref = (EntityId)settlement_ref(animals_ref);
            if (id_type(ref) == T_SETTLEMENT) aids = animals_in_settlement(w, ref);
            else if (id_type(ref) == T_ANIMAL && w.animal_exists(ref)) aids.push_back(ref);
            else aids = animals_at(w, ref);
        }
        if (site_json) {
            std::printf("%s\n", animals_json(w, aids).c_str());
        } else {
            u64 total_heads = 0; size_t wild_rows = 0, herd_rows = 0;
            for (EntityId aid : aids) {
                const Animal& a = w.animal(aid);
                total_heads += a.count;
                if (a.owner == 0) ++wild_rows;
                if (a.flags & AF_HERD) ++herd_rows;
                std::string nm = theme::animal_name(a.name_seed);
                u32 hs0 = animal_head_seed(w, a, 0);
                u32 hs1 = a.count > 1 ? animal_head_seed(w, a, 1) : 0;
                std::printf("animal #%llu %s (%s) count=%u owner=0x%llx loc=0x%llx bold=%d hot=%d hp=%u val=%.2f plan_seed=%u head1=%u%s%s\n",
                            (unsigned long long)id_serial(a.id), animal_species_token(a.species), animal_kind_token(a.kind),
                            (unsigned)a.count, (unsigned long long)a.owner, (unsigned long long)a.location,
                            (int)a.bold, (int)a.hot, (unsigned)a.health, fxd(a.value),
                            (unsigned)hs0, (unsigned)hs1, nm.empty() ? "" : " name=", nm.c_str());
            }
            std::printf("animals summary: %zu rows (%zu herds, %zu wild packs), %llu total heads\n",
                        aids.size(), herd_rows, wild_rows, (unsigned long long)total_heads);
        }
    }
    if (!prices_ref.empty()) {
        std::vector<EntityId> sids;
        if (prices_ref == "all") for (auto& s : w.settlements) sids.push_back(s.id);
        else sids.push_back((EntityId)settlement_ref(prices_ref));
        for (EntityId sid : sids) {
            PriceBoard pb;
            if (!settlement_prices(w, sid, pb)) { std::fprintf(stderr, "prices: no settlement %s\n", prices_ref.c_str()); return 1; }
            if (site_json) {
                std::printf("%s\n", settlement_prices_json(pb).c_str());
            } else {
                std::printf("prices %s (#%llu) tick=%lld:\n", theme::town(w, sid).c_str(), (unsigned long long)id_serial(sid), (long long)pb.tick);
                for (u8 g = 0; g < NUM_GOODS; ++g) {
                    const PriceGoodRow& r = pb.goods[g];
                    std::printf("  [%u] %-13s (%-6s) base=%.2f price=%.2f smooth=%.2f ratio=%.2fx trend=%+.2f %-6s stock=%.1f demand=%.1f shock=#%llu\n",
                                (unsigned)g, theme::good_theme_id(g), good_core_token(g), fxd(r.base), fxd(r.price),
                                fxd(r.price_smoothed), fxd(r.index_ratio), fxd(r.trend), price_band_token(r.band),
                                r.stock / 65536.0, r.demand / 65536.0, (unsigned long long)id_serial(r.last_shock_event));
                }
            }
        }
    }
    if (show_caravans) {
        std::vector<PartySnapshot> cs = active_caravans(w);
        if (site_json) {
            std::printf("%s\n", caravans_json(cs).c_str());
        } else {
            size_t moving = 0;
            for (const auto& c : cs) {
                if (c.order != PO_IDLE) ++moving;
                std::printf("caravan #%llu %s origin=#%llu dest=#%llu progress=%d/1000 pos=(%d,%d) guards=%u str=%.1f cargo=[",
                            (unsigned long long)id_serial(c.id), party_order_token(c.order),
                            (unsigned long long)id_serial(c.origin), (unsigned long long)id_serial(c.goal),
                            (int)c.progress, (int)c.x, (int)c.z, (unsigned)c.troops, fxd(c.strength));
                for (u8 g = 0; g < NUM_GOODS; ++g) std::printf("%s%.1f", g ? "," : "", c.cargo[g] / 65536.0);
                std::printf("]\n");
            }
            std::printf("caravans summary: %zu active (%zu in transit)\n", cs.size(), moving);
        }
    }
    if (show_situations) {
        EntityId filter_s = 0;
        bool inc_closed = situations_all;
        if (situations_ref == "all") inc_closed = true;
        else if (situations_ref != "open" && !situations_ref.empty()) filter_s = (EntityId)settlement_ref(situations_ref);
        std::vector<EntityId> sits = active_situations(w, filter_s, inc_closed);
        if (site_json) {
            std::printf("%s\n", situations_json(w, sits).c_str());
        } else {
            std::map<u8, u32> by_kind, by_state;
            for (EntityId sid : sits) {
                const Situation& s = w.situation(sid);
                SituationClockInfo ci = situation_clock(w, s, w.tick);
                by_kind[s.kind]++; by_state[s.state]++;
                std::vector<EventId> why = event_why_ids(w, s.close_event ? s.close_event : s.event, 6);
                std::printf("situation #%llu %-15s %-8s place=%s (#%llu) ladder=%-8s stage=%-6s days_left=%lld strikes=%u urgency=%.2f player=%s why=[",
                            (unsigned long long)id_serial(s.id), situation_kind_token(s.kind), situation_state_token(s.state),
                            theme::town(w, s.place).c_str(), (unsigned long long)id_serial(s.place),
                            clock_ladder_token(s.ladder), clock_stage_token(ci.stage), (long long)ci.days_remaining,
                            (unsigned)s.strikes, fxd(ci.urgency),
                            event_worldline(w, s.close_event ? s.close_event : s.event, 12) ? "yes" : "no");
                for (size_t k = 0; k < why.size(); ++k) std::printf("%s#%llu", k ? "->" : "", (unsigned long long)id_serial(why[k]));
                std::printf("]\n");
            }
            std::printf("situations summary: %zu rows (shortage=%u feud=%u threat=%u debt=%u missing=%u caravan_missing=%u; open=%u resolved=%u moot=%u failed=%u)\n",
                        sits.size(), by_kind[SK_SHORTAGE], by_kind[SK_FEUD], by_kind[SK_THREAT], by_kind[SK_DEBT],
                        by_kind[SK_MISSING], by_kind[SK_CARAVAN_MISSING],
                        by_state[SS_OPEN], by_state[SS_RESOLVED], by_state[SS_MOOT], by_state[SS_FAILED]);
        }
    }
    if (why_ev) {
        std::vector<EventId> chain = event_why_ids(w, why_ev, 12);
        std::printf("why #%llu (player_linked=%s, depth=%zu):\n",
                    (unsigned long long)id_serial(why_ev), event_worldline(w, why_ev, 12) ? "true" : "false", chain.size());
        for (EventId ev : chain) {
            const Event& e = w.event(ev);
            std::printf("  #%llu [%s] %s\n", (unsigned long long)id_serial(e.id), theme::date(e.tick).c_str(), theme::describe(w, e).c_str());
        }
    }
    auto json_esc = [](const std::string& in) -> std::string {
        std::string out;
        out.reserve(in.size() + 4);
        for (unsigned char c : in) {
            if (c == '"') out += "\\\"";
            else if (c == '\\') out += "\\\\";
            else if (c == '\n') out += "\\n";
            else if (c == '\r') out += "\\r";
            else if (c == '\t') out += "\\t";
            else if (c >= 0x20) out += (char)c;
        }
        return out;
    };
    if (show_sites) {
        const std::string filt = (sites_ref.empty() || sites_ref == "all") ? std::string() : sites_ref;
        std::vector<PoiSiteRow> rows = build_world_sites(w, filt);
        if (site_json) {
            std::string o = "[";
            for (size_t i = 0; i < rows.size(); ++i) {
                const PoiSiteRow& r = rows[i];
                const std::string bname = (r.rbiome < w.wd.biomes.size()) ? w.wd.biomes[r.rbiome].id : std::string(theme::biome_name(r.biome_class));
                char numbuf[64];
                if (i) o += ',';
                o += "{\"schema\":\"realm-poi-site/1\",\"id\":" + std::to_string((unsigned long long)r.id)
                   + ",\"kind\":\"" + site_role_token(r.kind) + "\",\"poi\":\"" + theme::poi_id(r.poi_code)
                   + "\",\"x\":" + std::to_string(r.x) + ",\"z\":" + std::to_string(r.z)
                   + ",\"biome\":\"" + json_esc(bname) + "\",\"biome_class\":" + std::to_string(r.biome_class)
                   + ",\"realm\":" + std::to_string((unsigned long long)r.realm)
                   + ",\"near\":" + std::to_string((unsigned long long)r.near);
                std::snprintf(numbuf, sizeof numbuf, "%.1f", (double)r.near_dm / 10.0);
                o += std::string(",\"near_m\":") + numbuf;
                o += ",\"year\":" + std::to_string((long long)r.year) + ",\"since\":" + std::to_string((long long)r.since);
                std::snprintf(numbuf, sizeof numbuf, "%.4f", fxd(r.threat));
                o += std::string(",\"threat\":") + numbuf + ",\"dark\":" + (r.dark ? "true" : "false")
                   + ",\"occupant\":\"" + theme::occupant_id(r.occupant_code) + "\",\"hoard_value\":" + std::to_string(r.hoard_value);
                std::snprintf(numbuf, sizeof numbuf, "%.4f", fxd(r.sanctity));
                o += std::string(",\"sanctity\":") + numbuf
                   + ",\"story\":\"" + json_esc(theme::site_story(w, r)) + "\",\"plan_seed\":" + std::to_string(r.plan_seed);
                if (r.kind == SR_DUNGEON) {
                    o += std::string(",\"origin\":\"") + theme::dungeon_origin_id(r.origin) + "\",\"depth_tier\":" + std::to_string(r.depth_tier);
                } else if (r.kind == SR_LAIR) {
                    o += ",\"depth_tier\":" + std::to_string(r.depth_tier);
                }
                o += ",\"history\":[";
                for (size_t hi = 0; hi < r.history.size(); ++hi) {
                    const PoiSiteHistory& h = r.history[hi];
                    const char* tok = event_kind_token(h.event_kind);
                    if (hi) o += ',';
                    o += "{\"year\":" + std::to_string((long long)h.year)
                       + ",\"change\":\"" + site_history_change_token(h.change)
                       + "\",\"event_kind\":\"" + tok + "\",\"kind_token\":\"" + tok
                       + "\",\"detail\":\"" + json_esc(theme::site_history_detail(w, h)) + "\"}";
                }
                o += "],\"source\":{";
                if (r.src_event && r.src_dead > 0) {
                    o += "\"battle\":" + std::to_string((unsigned long long)r.src_event) + ",\"sides\":[";
                    bool sf = true;
                    if (r.src_sides[0]) { o += std::to_string((unsigned long long)r.src_sides[0]); sf = false; }
                    if (r.src_sides[1]) { if (!sf) o += ','; o += std::to_string((unsigned long long)r.src_sides[1]); }
                    o += "],\"dead\":" + std::to_string(r.src_dead);
                } else if (r.src_settlement) {
                    o += "\"settlement\":" + std::to_string((unsigned long long)r.src_settlement) + ",\"tier\":\"" + tier_token(r.src_tier) + "\"";
                }
                o += "}}";
            }
            o += "]\n";
            std::fwrite(o.data(), 1, o.size(), stdout);
        } else {
            for (const PoiSiteRow& r : rows) {
                const std::string bname = (r.rbiome < w.wd.biomes.size()) ? w.wd.biomes[r.rbiome].id : std::string(theme::biome_name(r.biome_class));
                std::printf("site #%llu %-11s %-16s pos=(%d,%d) biome=%-18s near_m=%.1f since=%lld threat=%.2f%s\n",
                            (unsigned long long)id_serial(r.id), site_role_token(r.kind), theme::poi_id(r.poi_code),
                            r.x, r.z, bname.c_str(), (double)r.near_dm / 10.0, (long long)r.since, fxd(r.threat),
                            r.kind == SR_DUNGEON ? (" depth=" + std::to_string(r.depth_tier) + " origin=" + theme::dungeon_origin_id(r.origin)).c_str() : "");
            }
            std::printf("sites summary: %zu rows (filter=%s)\n", rows.size(), filt.empty() ? "all" : filt.c_str());
        }
    }
    if (show_poi_events) {
        std::vector<PoiEventRow> rows = build_poi_events(w);
        if (site_json) {
            std::string o = "[";
            for (size_t i = 0; i < rows.size(); ++i) {
                const PoiEventRow& r = rows[i];
                const char* tok = event_kind_token(r.event_kind);
                const std::string bname = (r.rbiome < w.wd.biomes.size()) ? w.wd.biomes[r.rbiome].id : std::string(theme::biome_name(r.biome_class));
                if (i) o += ',';
                o += "{\"event_id\":" + std::to_string((unsigned long long)r.event_id)
                   + ",\"tick\":" + std::to_string((long long)r.tick)
                   + ",\"year\":" + std::to_string((long long)r.year)
                   + ",\"kind\":" + std::to_string(r.event_kind)
                   + ",\"event_kind\":\"" + tok + "\",\"kind_token\":\"" + tok
                   + "\",\"place\":" + std::to_string((unsigned long long)r.place)
                   + ",\"x\":" + std::to_string(r.x) + ",\"z\":" + std::to_string(r.z)
                   + ",\"realm\":" + std::to_string((unsigned long long)r.realm)
                   + ",\"biome\":\"" + json_esc(bname) + "\",\"biome_class\":" + std::to_string(r.biome_class)
                   + ",\"p0\":" + std::to_string((long long)r.p0) + ",\"p1\":" + std::to_string((long long)r.p1) + "}";
            }
            o += "]\n";
            std::fwrite(o.data(), 1, o.size(), stdout);
        } else {
            for (const PoiEventRow& r : rows) {
                std::printf("poi_event #%llu y=%lld %-20s place=#%llu pos=(%d,%d) p0=%lld p1=%lld\n",
                            (unsigned long long)id_serial(r.event_id), (long long)r.year,
                            event_kind_token(r.event_kind), (unsigned long long)id_serial(r.place),
                            r.x, r.z, (long long)r.p0, (long long)r.p1);
            }
            std::printf("poi_events summary: %zu rows\n", rows.size());
        }
    }

    if (!map_dump.empty()) {
        // Worldgen lane: the Map layers, settlements and realms at the end of the run, as one JSON object for
        // tools/worldgen/map_sheet.py (fx values printed as raw 16.16 integers).
        const Map& m = w.map;
        std::string o = "{\"w\":" + std::to_string(m.w) + ",\"h\":" + std::to_string(m.h) + ",\"cell_vox\":" + std::to_string(m.cell_vox)
            + ",\"year\":" + std::to_string((long long)year_of(w.tick)) + ",\"v2\":" + (m.water.empty() ? "false" : "true")
            + ",\"river_min_flow\":" + std::to_string(m.river_min_flow) + ",\"wind\":" + std::to_string(m.wind) + ",\"biome_ids\":[";
        for (size_t b = 0; b < w.wd.biomes.size(); ++b) o += (b ? ",\"" : "\"") + w.wd.biomes[b].id + "\"";
        o += "]";
        auto arr8 = [&](const char* k, const std::vector<u8>& v) { o += ",\""; o += k; o += "\":["; for (size_t i = 0; i < v.size(); ++i) { if (i) o += ','; o += std::to_string(v[i]); } o += "]"; };
        auto arr32 = [&](const char* k, const std::vector<i32>& v) { o += ",\""; o += k; o += "\":["; for (size_t i = 0; i < v.size(); ++i) { if (i) o += ','; o += std::to_string(v[i]); } o += "]"; };
        auto arru = [&](const char* k, const std::vector<u32>& v) { o += ",\""; o += k; o += "\":["; for (size_t i = 0; i < v.size(); ++i) { if (i) o += ','; o += std::to_string(v[i]); } o += "]"; };
        arr8("height", m.height); arr8("biome", m.biome); arr8("water", m.water); arr8("rbiome", m.rbiome);
        if (!m.road.empty()) arr8("road", m.road);
        arr32("elev", m.elev); arr32("temp", m.temp); arr32("rain", m.rain); arru("flow", m.flow);
        std::vector<i32> prov(m.province.begin(), m.province.end()); arr32("province", prov);
        o += ",\"settlements\":[";
        for (size_t i = 0; i < w.settlements.size(); ++i) {
            const Settlement& s = w.settlements[i];
            o += (i ? ",{" : "{");
            o += "\"id\":" + std::to_string(id_serial(s.id)) + ",\"x\":" + std::to_string(s.x) + ",\"z\":" + std::to_string(s.z)
               + ",\"tier\":" + std::to_string(s.tier) + ",\"pop\":" + std::to_string(s.population) + ",\"owner\":" + std::to_string(s.owner ? id_serial(s.owner) : 0)
               + ",\"culture\":" + std::to_string(s.culture) + ",\"name\":\"" + theme::town(w, s.id) + "\"";
            {   // v2 site plan essentials (kind by role, tier name, walls) for the map sheet
                SiteDescriptor sd;
                std::string pj = site_descriptor(w, s.id, sd) ? site_plan_json(w, sd) : std::string("null");
                auto field = [&](const char* k) -> std::string {
                    size_t p = pj.find(std::string("\"") + k + "\":\"");
                    if (p == std::string::npos) return "";
                    p += std::strlen(k) + 4; size_t q = pj.find('"', p);
                    return pj.substr(p, q - p);
                };
                o += ",\"kind_id\":\"" + field("kind_id") + "\",\"tier_name\":\"" + field("tier_name") + "\",\"walls\":\"" + field("type") + "\"";
            }
            o += "}";
        }
        o += "],\"realms\":[";
        bool first = true;
        for (auto& f : w.factions) {
            if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM) continue;
            o += first ? "{" : ",{"; first = false;
            o += "\"id\":" + std::to_string(id_serial(f.id)) + ",\"name\":\"" + theme::realm_name(w, f.id) + "\",\"capital\":" + std::to_string(f.capital ? id_serial(f.capital) : 0)
               + ",\"settlements\":" + std::to_string(f.settlements.size()) + ",\"culture\":" + std::to_string(f.culture)
               + ",\"government\":" + std::to_string(f.government) + ",\"created\":" + std::to_string((long long)f.created)
               + ",\"claims\":" + std::to_string(f.claims.size()) + ",\"pacts\":" + std::to_string(f.treaties.size()) + "}";
        }
        o += "],\"culture_homes\":[";
        for (size_t k = 0; k < w.wd.homes.size(); ++k) {
            const CultureHome& h = w.wd.homes[k];
            std::string cid, bid;
            for (auto& c : w.wd.cultures) if (c.index == h.culture) cid = c.id;
            if (h.biome < w.wd.biomes.size()) bid = w.wd.biomes[h.biome].id;
            o += (k ? ",{" : "{");
            o += "\"culture\":" + std::to_string(h.culture) + ",\"id\":\"" + cid + "\",\"biome\":\"" + bid + "\",\"x\":" + std::to_string(h.x) + ",\"z\":" + std::to_string(h.z) + "}";
        }
        o += "],\"routes\":[";
        first = true;
        for (size_t i = 0; i < w.routes.size(); ++i) for (u32 j : w.routes[i]) if (j > i) { o += first ? "" : ","; first = false; o += "[" + std::to_string(i) + "," + std::to_string(j) + "]"; }
        o += "]}";
        FILE* f = std::fopen(map_dump.c_str(), "wb");
        if (f) { std::fwrite(o.data(), 1, o.size(), f); std::fclose(f); }
    }

    if (show_open) {                                    // what is under way at the end (tests/same_history.sh: a save in mid-war)
        size_t wars = 0, plots = 0, pwar = 0, pplot = 0;
        for (auto& f : w.factions) if (f.flags & FF_ALIVE) { wars += f.wars.size(); plots += f.plot != 0; }
        for (auto& sl : w.slots) {
            if (!(sl.flags & PSF_ACTIVE) || !w.person_exists(sl.person)) continue;
            const Person& p = w.person(sl.person);
            pplot += p.plot != 0;
            pwar += p.liege && id_type(p.liege) == T_FACTION && !w.faction(p.liege).wars.empty();
        }
        std::printf("open: wars %zu, plots %zu, players in a realm at war %zu, players in a plot %zu\n", wars / 2, plots, pwar, pplot);
        // Lairs (src/lairs.cpp) and the longest time in which no border moved (the guard against a standstill, G033).
        size_t dens = 0, empty = 0, beasts = 0; int raids = 0, cleared = 0, moved = 0, prophets = 0; std::vector<EntityId> hit;
        for (auto& st : w.sites) if (st.kind == SR_LAIR) { if (st.population) { ++dens; beasts += st.population; } else ++empty; }
        Tick last = 0, still = 0;
        for (auto& e : w.events) {
            if (e.kind == EK_MONSTER_RAID) { ++raids; hit.push_back(e.place); }
            if (e.kind == EK_SITE_CLEARED && id_type(e.actors[1].id) == T_SITE && w.site(e.actors[1].id).kind == SR_LAIR) ++cleared;
            if (e.kind == EK_INJECTOR_STARTED) { moved += e.subkind == INK_MONSTER_MIGRATION; prophets += e.subkind == INK_PROPHET; }
            if (moves_a_border(e.kind)) { still = std::max(still, e.tick - last); last = e.tick; }
        }
        still = std::max(still, w.tick - last);
        std::sort(hit.begin(), hit.end()); hit.erase(std::unique(hit.begin(), hit.end()), hit.end());
        std::printf("lairs: living %zu (beasts %zu), empty %zu, raids %d on %zu towns, hunted down %d times, beasts on the move %d, prophets %d; longest standstill %lld years\n",
                    dens, beasts, empty, raids, hit.size(), cleared, moved, prophets, (long long)(still / TICKS_PER_YEAR));
    }

    if (summary) {
        std::printf("--- summary at year %lld ---\n", (long long)year_of(w.tick));
        std::map<u16, int> kinds;
        for (auto& e : w.events) kinds[e.kind]++;
        u32 total = 0;
        for (auto& s : w.settlements) total += s.population;
        size_t alive_n = 0, hashed = 0;
        w.each_person([&](const Person& p) { if (p.flags & PF_ALIVE) { ++alive_n; if (p.flags & PF_HASHED) ++hashed; } });
        std::printf("population %u, notables %zu (promoted %zu), events %zu: wars %d, mutinies %d (recognised %d), captures %d, battles %d, "
                    "realms fallen %d, annexations %d, successions %d, plots revealed %d, executions %d, plagues %d, droughts %d, famines %d, "
                    "fires %d (great %d, rebuilt %d, sacks %d), marriages %d (pacts %d), caravans lost %d, fallen commanders %d\n",
                    total, alive_n, hashed, w.events.size(), kinds[EK_WAR_DECLARED], kinds[EK_REVOLT], kinds[EK_REVOLT_RECOGNISED], kinds[EK_SETTLEMENT_CAPTURED],
                    kinds[EK_BATTLE], kinds[EK_REALM_FELL], kinds[EK_ANNEXED], kinds[EK_SUCCESSION], kinds[EK_PLOT_REVEALED], kinds[EK_EXECUTION],
                    kinds[EK_PLAGUE], kinds[EK_DROUGHT], kinds[EK_FAMINE], kinds[EK_FIRE_STARTED], kinds[EK_BUILDING_BURNED], kinds[EK_REBUILT],
                    kinds[EK_SACKED], kinds[EK_MARRIED], kinds[EK_MARRIAGE_PACT], kinds[EK_CARAVAN_LOST], kinds[EK_FELL_IN_BATTLE]);
        for (auto& f : w.factions) {
            if (!(f.flags & FF_ALIVE)) continue;
            std::printf("  %-44s settlements %3zu  pop %6u  cohesion %.2f  legitimacy %.2f  admin %.1f/%.1f  ruler %s\n",
                        theme::realm_name(w, f.id).c_str(), f.settlements.size(), w.realm_population(f.id), fxd(f.cohesion), fxd(f.legitimacy),
                        fxd(f.admin_capacity), fxd(f.admin_load), theme::person_name(w, f.leader).c_str());
        }
    }
    if (profile) prof.print();
    double gen_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
    double run_ms = std::chrono::duration<double, std::milli>(t2 - t1).count();
    std::fprintf(stderr, "perf: worldgen %.1f ms, sim %.1f ms (%lld years), steps %llu, passes %llu (parallel %llu), commands %llu\n",
                 gen_ms, run_ms, (long long)years, (unsigned long long)ch.stats.ticks, (unsigned long long)ch.stats.passes,
                 (unsigned long long)ch.stats.parallel_passes, (unsigned long long)ch.stats.commands);
    return 0;
}
