// The fates of realms are remembered (politics.model=living; SIM_CONTRACT §20.15, spec ledger S07).
//   M1 every preset: a month after it happened nearly every succession, fallen realm and plague is held in mind by a
//      living notable, and so is every war; a year on most still are
//   M2 no mind holds more than two of them, and none of them weighs on an opinion (his own wrong aside)
//   M3 a coup and a crown by claim (a player's doing) are held too, and the town's own view tells who sat and how
//   M4 saved and loaded in between: the same history, minds and view
//   M5 an older save (from before this) opens, goes on, and its next succession is remembered
//   M6 the classic politics keeps none (its goldens stand)
//   --plant 1: the classic politics judged by M1; --plant 2: a mind handed a third fate judged by M2. Both must fail.
#include "chronicle.h"
#include "knobs.h"
#include "m4_views.h"
#include "pipeline.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <set>
#include <string>
#include <vector>
using namespace chr;

static int g_fail = 0;
static void check(bool ok, const std::string& what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str()); if (!ok) ++g_fail; }
static const std::string kSchema = "../data/config/schema.json";
static bool fate(u16 k) { return k == EK_SUCCESSION || k == EK_REALM_FELL || k == EK_PLAGUE; }

static bool make(Chronicle& ch, const std::string& preset, u64 seed, bool living) {
    Knobs k; std::string err;
    std::vector<std::pair<std::string, std::string>> kv;
    if (living) kv = {{"politics.model", "living"}, {"economy.model", "living"}};
    if (!k.load(kSchema, "../data/config/presets/" + preset + ".json", kv, err)) { check(false, "knobs " + err); return false; }
    return ch.create(k, seed);
}
// A succession that set this very person aside (the late ruler's blood, or the lord whose name came second) is no news to him but his own
// wrong, held against who took the seat (SIM_CONTRACT 20.22, tests/plot_causes.sh). Anything else that weighs on an opinion is a fault.
static bool own_wrong(const World& w, const Person& p, const Fact& f) {
    const Event& e = w.event(f.event);
    if (e.kind != EK_SUCCESSION || f.subject != e.actors[1].id || !w.person_exists(e.actors[2].id)) return false;
    const EntityId old = e.actors[2].id;
    return p.id == e.actors[3].id || (p.parent && (p.parent == old || p.parent == w.person(old).parent));
}
static std::set<EventId> held(const World& w, int* most = nullptr, int* weighed = nullptr) {
    std::set<EventId> out;
    w.each_person([&](const Person& p) {
        if (!(p.flags & PF_ALIVE)) return;
        int n = 0;
        for (const Fact& f : p.facts) {
            out.insert(f.event);
            if (!fate(w.event(f.event).kind) || own_wrong(w, p, f)) continue;
            ++n;
            if (weighed && f.subject) ++*weighed;
        }
        if (most && n > *most) *most = n;
    });
    return out;
}
static const FateRow* row_of(const std::vector<FateRow>& v, EventId e) { for (auto& r : v) if (r.event == e) return &r; return nullptr; }
static std::string pct(int a, int b) { return std::to_string(b ? 100 * a / b : 0) + "% of " + std::to_string(b); }
static EntityId join(Chronicle& ch, EntityId at, EntityId adopt) {
    ch.player_join(0, at, adopt, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
static void act(Chronicle& ch, u32& seq, EntityId pid, u16 op, i64 a, i64 b, i64 c = 0) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq++; pc.op = op;
    pc.args[0] = a; pc.args[1] = b; pc.args[2] = c;
    const Tick at = std::max<Tick>(ch.world().next_tick, ch.world().tick + 1);
    ch.submit_command(pc, at);
    ch.run_until(at, nullptr);
}
static EntityId lord_of(const World& w, EntityId f) {        // an office holder who is neither ruler nor heir
    EntityId out = 0;
    w.each_faction_living(f, [&](const Person& p) { if (!out && p.office && p.id != w.faction(f).leader && p.id != w.faction(f).heir && !w.is_player(p.id)) out = p.id; });
    return out;
}

int main(int argc, char** argv) {
    const int plant = argc > 2 && !std::strcmp(argv[1], "--plant") ? std::atoi(argv[2]) : 0;
    const Tick DAY = TICKS_PER_DAY, MONTH = 30 * DAY;
    int most = 0, weighed = 0;
    for (const char* p : {"old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"}) {
        int n[4] = {}, m1[4] = {}, ny[4] = {}, y1[4] = {};          // wars, successions, fallen realms, plagues
        for (u64 seed : {1, 2}) {
            Chronicle ch(nullptr, 1u << 30);
            if (!make(ch, p, seed, plant != 1)) return 1;
            size_t a = 0, b = 0;
            for (int m = 0; m < 50 * 12; ++m) {
                ch.run_until((m + 1) * MONTH - 1, nullptr);
                const World& w = ch.world();
                const auto h = held(w, &most, &weighed);
                auto count = [&](size_t& cur, Tick age, int* all, int* got) {
                    for (; cur < w.events.size() && w.events[cur].tick + age <= w.tick; ++cur) {
                        const Event& e = w.events[cur];
                        const int k = e.kind == EK_WAR_DECLARED ? 0 : e.kind == EK_SUCCESSION ? 1 : e.kind == EK_REALM_FELL ? 2 : e.kind == EK_PLAGUE ? 3 : -1;
                        if (k >= 0) { ++all[k]; got[k] += (int)h.count(e.id); }
                    }
                };
                count(a, MONTH, n, m1);
                count(b, 12 * MONTH, ny, y1);
            }
        }
        bool ok = true; std::string line = std::string("M1 ") + p + ":";
        const char* word[4] = {" wars ", ", successions ", ", fallen realms ", ", plagues "};
        for (int k = 0; k < 4; ++k) {
            ok = ok && m1[k] * 100 >= n[k] * 90 && y1[k] * 100 >= ny[k] * 85;
            line += word[k] + pct(m1[k], n[k]) + " (a year on " + pct(y1[k], ny[k]) + ")";
        }
        check(ok && n[0] && n[1] && n[3], line);
    }
    if (plant == 2) ++most;
    check(most <= 2 && (most > 0 || plant == 1) && !weighed, "M2 at most " + std::to_string(most) + " in one mind, " + std::to_string(weighed) + " that weigh on an opinion");

    {   // M3, M4: a coup, then a crown by claim
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "old_empire", 1, true)) return 1;
        ch.run_until(2 * TICKS_PER_YEAR, nullptr);
        const World& w = ch.world();
        const EntityId town = make_id(T_SETTLEMENT, 1), f = w.settlement(town).owner, lord = lord_of(w, f), old = w.faction(f).leader;
        const EntityId pid = join(ch, w.person(lord).residence, lord);
        u32 seq = 1;
        ch.world_mut().person(pid).fame = FX_ONE;
        act(ch, seq, pid, OP_P_PLOT, (i64)f, PA_START);
        const EntityId sid = w.person(pid).plot;                    // the realm as good as won: the strike cannot fail
        for (Person& p : ch.world_mut().persons)
            if ((p.flags & PF_ALIVE) && p.liege == f && p.id != old && p.id != pid) { p.plot = sid; ch.world_mut().set_opinion(p, old, -900); }
        ch.world_mut().faction(f).legitimacy = 0; ch.world_mut().faction(f).cohesion = 0;
        act(ch, seq, pid, OP_P_PLOT, (i64)f, PA_STRIKE);
        const EventId coup = w.faction(f).last_succession;
        check(coup && w.event(coup).subkind == SH_COUP && w.faction(f).leader == pid, "M3 a coup took the seat");
        ch.run_until(w.tick + MONTH, nullptr);
        const EntityId pick = lord_of(w, f);
        act(ch, seq, pid, OP_P_SEAT, (i64)f, (i64)pick);
        const EventId claim = w.faction(f).last_succession;
        std::string err;
        Chronicle re(nullptr, 1u << 30);
        check(re.load_bytes(ch.save_bytes(), kSchema, err), "M4 the save loads " + err);
        const Tick then = w.tick + MONTH;
        ch.run_until(then, nullptr);
        re.run_until(then, nullptr);
        const auto v = fates_remembered(w, town, 90 * DAY), v2 = fates_remembered(re.world(), town, 90 * DAY);
        const FateRow *c = row_of(v, coup), *d = row_of(v, claim);
        check(c && !std::strcmp(c->what, "coup") && c->ruler == pid && c->old_ruler == old && c->realm == f && c->holders > 0, "M3 the coup is remembered a month later, by whom and against whom");
        check(d && !std::strcmp(d->what, "claim") && !std::strcmp(d->how, "driven_out") && d->ruler == pick && d->holders > 0, "M3 so is the crown by claim");
        bool same = v.size() == v2.size() && re.state_hash(nullptr) == ch.state_hash(nullptr);
        for (size_t i = 0; same && i < v.size(); ++i) same = v[i].event == v2[i].event && v[i].holders == v2[i].holders && v[i].holders_here == v2[i].holders_here;
        check(same && !v.empty(), "M4 the same history and minds across the save");
        check(fates_remembered(w, town, DAY).empty(), "M3 nothing older than asked for");
    }
    {   // M5
        Chronicle ch(nullptr, 1u << 30); std::string err;
        const bool ok = ch.load("build/linux/fates_old.sav", kSchema, err);
        check(ok, "M5 an older save opens " + err);
        if (ok) {
            const size_t ev0 = ch.world().events.size();
            const auto before = held(ch.world());
            int was = 0; for (EventId e : before) was += fate(ch.world().event(e).kind);
            ch.run_until(ch.world().tick + 15 * TICKS_PER_YEAR, nullptr);
            const auto h = held(ch.world());
            int now = 0; for (EventId e : h) now += id_index(e) >= ev0 && ch.world().event(e).kind == EK_SUCCESSION;
            check(was == 0 && now > 0, "M5 it kept " + std::to_string(was) + " before, " + std::to_string(now) + " successions fifteen years on");
        }
    }
    {   // M6
        Chronicle ch(nullptr, 1u << 30);
        make(ch, "dark_age", 1, false);
        ch.run_until(30 * TICKS_PER_YEAR, nullptr);
        int n = 0, ev = 0;
        for (EventId e : held(ch.world())) n += fate(ch.world().event(e).kind);
        for (auto& e : ch.world().events) ev += fate(e.kind);
        check(n == 0 && ev > 0, "M6 the classic politics keeps none of its " + std::to_string(ev));
    }
    std::printf("fates_test: %s\n", g_fail ? "FAIL" : "PASS");
    return g_fail ? 1 : 0;
}
