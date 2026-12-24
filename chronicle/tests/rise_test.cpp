// Roads up for a small realm (politics.model=living; sys_politics.cpp "Roads up", docs/WORLD_VITALITY.md run F).
// Each road is driven through the real appliers and intents and must leave its cause readable in why():
//   [1] gate: politics.model=auto (classic politics) never forms a league, a claim or a union in 300 years;
//   [2] league: OP_LEAGUE binds two smaller realms against the threat (TK_LEAGUE both ways, EK_ALLIANCE_CALL naming
//       the threat and its share, caused by the threat's war); it survives a save and load; a third joins every
//       member; it disbands when asked;
//   [3] momentum: a capture moves the town's share of the loser's treasury to the victor and lifts its legitimacy
//       by kMomentumLift, tapered by its size; a breakaway taking a town from its old lord gains twice that and
//       a claim on it; [3b] a peace between the two spends the claim;
//   [4] claims by marriage: a ruler dies; the realm bound by marriage whose ruler is the late ruler's child gains a
//       claim (EK_INHERITANCE caused by the succession and the pact) when an heir of the blood takes the throne at
//       home, and takes the realm whole (a union) when none does;
//   [5] an able ruler: twin worlds a month apart, the ruler's wits and presence raised in one: a wider court;
//   [6] rich towns: twin worlds at war, the realm's towns prosperous and trading in one: a larger host;
//   [7] a living world over 300 years: leagues form, a league partner's war carries the league as its cause in why(),
//       and the league's threat is named in the chain.
#include <algorithm>
#include <cstdio>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include "situations.h"
#include "theme.h"

using namespace chr;

namespace {
const std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;
const Sets kLiving = {{"politics.model", "living"}, {"economy.model", "living"}};

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
bool make_world(Chronicle& ch, const std::string& preset, u64 seed, const Sets& sets) {
    Knobs k; std::string err;
    if (!k.load(kSchema, "../data/config/presets/" + preset + ".json", sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
Command cmd(EntityId issuer, u16 op, EntityId target, i64 a0 = 0, i64 a1 = 0, i64 a2 = 0, EventId cause = 0) {
    Command c{};
    c.issuer = issuer; c.op = op; c.target = target; c.a[0] = a0; c.a[1] = a1; c.a[2] = a2; c.cause = cause;
    return c;
}
std::vector<EntityId> realms(const World& w) {
    std::vector<EntityId> v;
    for (auto& f : w.factions) if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && f.leader && !f.settlements.empty()) v.push_back(f.id);
    return v;
}
EntityId largest(const World& w) {
    EntityId best = 0;
    for (EntityId f : realms(w)) if (!best || w.faction(f).settlements.size() > w.faction(best).settlements.size()) best = f;
    return best;
}
const War* treaty(const World& w, EntityId a, EntityId b) {
    for (auto& t : w.faction(a).treaties) if (t.other == b) return &t;
    return nullptr;
}
size_t count_kind(const World& w, u16 kind, i64 sub = -1) {
    size_t n = 0;
    for (auto& e : w.events) if (e.kind == kind && (sub < 0 || e.subkind == (TagId)sub)) ++n;
    return n;
}
std::string chain(const World& w, EventId ev) {
    std::string s;
    for (EventId x : event_why_ids(w, ev, 8)) s += "\n      #" + std::to_string(id_serial(x)) + " " + theme::describe(w, w.event(x));
    return s;
}
bool in_chain(const World& w, EventId ev, EventId want) {
    for (EventId x : event_why_ids(w, ev, 12)) if (x == want) return true;
    return false;
}
const char* kMomentumNote = "kMomentumLift 0.02 (x2 for a breakaway), tapered by share / 0.40";
} // namespace

int main() {
    // [1] the gate: classic politics never takes a road up.
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "daggerfall_classic", 1, {{"economy.model", "living"}})) return 1;
        ch.run_until(300 * TICKS_PER_YEAR, nullptr);
        const World& w = ch.world();
        check(!w.P.politics_living && count_kind(w, EK_ALLIANCE_CALL) == 0 && count_kind(w, EK_INHERITANCE) == 0, "1 gate",
              "politics.model=auto: leagues " + std::to_string(count_kind(w, EK_ALLIANCE_CALL)) + ", claims and unions " +
                  std::to_string(count_kind(w, EK_INHERITANCE)));
    }
    // [2] a league against the largest realm.
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "daggerfall_classic", 2, kLiving)) return 1;
        ch.run_until(2 * TICKS_PER_YEAR, nullptr);
        World& w = ch.world_mut();
        EntityId th = largest(w);
        std::vector<EntityId> small;
        for (EntityId f : realms(w)) if (f != th && !w.at_war(f, th) && !w.pacted(f, th)) small.push_back(f);
        EntityId a = 0, b = 0, c3 = 0;
        for (EntityId x : small) for (EntityId y : small) if (!a && x < y && !w.at_war(x, y) && !w.pacted(x, y)) { a = x; b = y; }
        for (EntityId z : small) if (!c3 && z != a && z != b && !w.at_war(z, a) && !w.at_war(z, b) && !w.pacted(z, a) && !w.pacted(z, b)) c3 = z;
        check(th && a && b && c3, "2 setup", "threat and three smaller realms at peace");
        if (th && a && b && c3) {
            // The threat's war (what made its neighbours afraid) is the league's cause.
            apply_command(w, cmd(th, OP_DECLARE_WAR, c3), nullptr);
            const EventId war = w.events.back().id;
            const fx share = FXR(40, 100);
            apply_command(w, cmd(a, OP_LEAGUE, th, 0, (i64)b, share, war), nullptr);
            const Event& le = w.events.back();
            const War* ab = treaty(w, a, b);
            const War* ba = treaty(w, b, a);
            check(le.kind == EK_ALLIANCE_CALL && le.subkind == AC_LEAGUE_FORMED && le.actors[1].id == th && le.payload[0] == share &&
                      ab && ba && ab->kind == TK_LEAGUE && ab->cause == le.id && w.pacted(a, b) && in_chain(w, le.id, war),
                  "2 league formed", theme::describe(w, le) + chain(w, le.id));
            {   // a league survives a save and load (TK_LEAGUE rides in the FCTN treaties) and the world runs on identically
                Chronicle back(nullptr, 64); std::string err;
                bool ok = back.load_bytes(ch.save_bytes(), kSchema, err);
                const War* t2 = ok ? treaty(back.world(), a, b) : nullptr;
                ok = ok && t2 && t2->kind == TK_LEAGUE && t2->cause == ab->cause && back.state_hash(nullptr) == ch.state_hash(nullptr);
                Chronicle twin(nullptr, 64);
                ok = ok && twin.load_bytes(ch.save_bytes(), kSchema, err);
                if (ok) {
                    back.run_until(back.world().tick + 2 * TICKS_PER_YEAR, nullptr);
                    twin.run_until(twin.world().tick + 2 * TICKS_PER_YEAR, nullptr);
                    ok = back.state_hash(nullptr) == twin.state_hash(nullptr);
                }
                check(ok, "2 save and load", err);
            }
            apply_command(w, cmd(th, OP_MAKE_PEACE, c3), nullptr);
            apply_command(w, cmd(c3, OP_LEAGUE, th, 0, (i64)a, share), nullptr);
            check(treaty(w, c3, a) && treaty(w, c3, b) && treaty(w, b, c3) && w.events.back().payload[1] == 3, "2 a third joins",
                  theme::describe(w, w.events.back()));
            apply_command(w, cmd(b, OP_LEAGUE, th, 1), nullptr);
            check(!treaty(w, a, b) && !treaty(w, c3, a) && w.events.back().subkind == AC_LEAGUE_DISBANDED, "2 disbands",
                  theme::describe(w, w.events.back()));
        }
    }
    // [3] a conquest's momentum (and a breakaway's).
    for (int rebel = 0; rebel < 2; ++rebel) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "daggerfall_classic", 3, kLiving)) return 1;
        ch.run_until(2 * TICKS_PER_YEAR, nullptr);
        World& w = ch.world_mut();
        // The smallest realm takes a town (not the capital) of a realm with two or more.
        EntityId v = 0, l = 0, town = 0;
        for (EntityId f : realms(w)) if (!v || w.faction(f).settlements.size() < w.faction(v).settlements.size()) v = f;
        for (EntityId f : realms(w)) {
            if (f == v || l || w.faction(f).settlements.size() < 2 || w.pacted(f, v)) continue;
            l = f;
            for (EntityId s : w.faction(f).settlements) if (s != w.faction(f).capital) { town = s; break; }
        }
        if (!v || !l || !town) { check(false, "3 setup"); continue; }
        if (rebel) w.faction(v).origin = l;
        w.faction(l).treasury = fxl_from_int(1000);
        w.faction(v).legitimacy = FXR(30, 100); w.faction(v).cohesion = FXR(30, 100);
        if (!w.at_war(v, l)) apply_command(w, cmd(v, OP_DECLARE_WAR, l), nullptr);
        const EntityId army = raise_realm_army(w, v, 500, 0);
        const fxl tv0 = w.faction(v).treasury, tl0 = w.faction(l).treasury;
        const u32 tp = w.settlement(town).population, lp = w.realm_population(l);
        u32 held = 0;
        for (auto& g : w.factions) if (g.flags & FF_ALIVE) held += (u32)g.settlements.size();
        w.settlement(town).siege_progress = FX_ONE - 1;
        apply_command(w, cmd(army, OP_SIEGE, town, 2, FX_ONE), nullptr);
        const fx share = FXR((i64)w.faction(v).settlements.size(), held);
        const fx lift = fx_mul(rebel ? FXR(2, 100) * 2 : FXR(2, 100), fx_max(0, FX_ONE - fx_div(share, FXR(40, 100))));
        const fxl take = fxl_mul(tl0, FXR(tp, lp));
        const Faction& V = w.faction(v);
        bool claim = std::binary_search(V.claims.begin(), V.claims.end(), l);
        check(w.settlement(town).owner == v && V.legitimacy == FXR(30, 100) + lift && V.cohesion == FXR(30, 100) &&
                  V.treasury == tv0 + take && w.faction(l).treasury == tl0 - take && claim == (rebel == 1) && lift > 0,
              rebel ? "3 breakaway momentum" : "3 momentum",
              std::string(kMomentumNote) + "; legitimacy 0.30 -> " + std::to_string(V.legitimacy / 65536.0) + ", treasury +" +
                  std::to_string((double)take / 65536.0) + (claim ? ", claim on the old lord" : ""));
        if (rebel) {
            apply_command(w, cmd(v, OP_MAKE_PEACE, l), nullptr);
            const auto& cl = w.faction(v).claims;
            check(!std::binary_search(cl.begin(), cl.end(), l), "3b claim spent at peace");
        }
    }
    // [4] claims by marriage and a union.
    for (int union_ = 0; union_ < 2; ++union_) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "daggerfall_classic", 4, kLiving)) return 1;
        ch.run_until(2 * TICKS_PER_YEAR, nullptr);
        World& w = ch.world_mut();
        std::vector<EntityId> rs = realms(w);
        EntityId A = 0, B = 0;
        for (EntityId x : rs) for (EntityId y : rs) if (!A && x != y && !w.at_war(x, y) && !w.pacted(x, y) && w.faction(x).heir) { A = x; B = y; }
        if (!A) { check(false, "4 setup"); continue; }
        // A marriage pact (as OP_MARRY makes it) and B's ruler a child of A's ruler.
        const EntityId oldr = w.faction(A).leader;
        const EventId pact = w.emit(EK_MARRIAGE_PACT, w.faction(A).capital, {{A, AR_AGENT}, {B, AR_AGENT}}, 0, 0, FX_ONE, FXR(6, 10));
        w.faction(A).treaties.push_back(War{B, TK_MARRIAGE_PACT, w.tick, pact});
        w.faction(B).treaties.push_back(War{A, TK_MARRIAGE_PACT, w.tick, pact});
        w.person(w.faction(B).leader).parent = oldr;
        const EventId death = w.emit(EK_DEATH, w.faction(A).capital, {{oldr, AR_VICTIM}}, 0, 0, FX_ONE, FXR(7, 10), 61, ROLE_RULER);
        const size_t lands = w.faction(A).settlements.size();
        const size_t b0 = w.faction(B).settlements.size();
        // a0: the named heir (an heir of the blood at home: a claim), or nobody (none: the union).
        apply_command(w, cmd(A, OP_SUCCEED, A, union_ ? 0 : (i64)w.faction(A).heir, 0, 0, death), nullptr);
        EventId ie = 0;
        for (auto& e : w.events) if (e.kind == EK_INHERITANCE) ie = e.id;
        if (!ie) { check(false, union_ ? "4 union" : "4 claim", "no EK_INHERITANCE"); continue; }
        const Event& e = w.event(ie);
        if (union_)
            check(e.subkind == IK_UNION && !(w.faction(A).flags & FF_ALIVE) && w.faction(B).settlements.size() == b0 + lands &&
                      e.causes[0] == death && e.causes[1] == pact, "4 union",
                  theme::describe(w, e) + chain(w, ie));
        else {
            const auto& cl = w.faction(B).claims;
            check(e.subkind == IK_CLAIM && std::binary_search(cl.begin(), cl.end(), A) && (w.faction(A).flags & FF_ALIVE) &&
                      w.event(e.causes[0]).kind == EK_SUCCESSION && e.causes[1] == pact && in_chain(w, ie, death), "4 claim",
                  theme::describe(w, e) + chain(w, ie));
        }
    }
    // [5] an able ruler's wider court, [6] rich towns' hired swords: twin worlds.
    {
        fx cap[2] = {}; u32 host[2] = {};
        for (int t = 0; t < 2; ++t) {
            Chronicle ch(nullptr, 64);
            if (!make_world(ch, "free_cities", 5, kLiving)) return 1;
            ch.run_until(2 * TICKS_PER_YEAR, nullptr);
            World& w = ch.world_mut();
            EntityId f = largest(w);
            if (t) { w.person(w.faction(f).leader).attributes[2] = 80; w.person(w.faction(f).leader).attributes[3] = 80; }
            ch.run_until(w.tick + TICKS_PER_MONTH + 1, nullptr);
            cap[t] = ch.world().faction(f).admin_capacity;
        }
        check(cap[1] > fx_mul(cap[0], FXR(11, 10)), "5 able ruler", "admin capacity " + std::to_string(cap[0] / 65536.0) + " -> " +
              std::to_string(cap[1] / 65536.0) + " with wits and presence 80");
        // The first seed from 6 on in which the smallest realm raises more than the 40 townsfolk any realm of 800
        // souls calls out: below that floor hired swords do not show.
        for (u64 seed = 6; seed < 36 && host[0] <= 40; ++seed)
        for (int t = 0; t < 2; ++t) {
            Chronicle ch(nullptr, 64);
            if (!make_world(ch, "free_cities", seed, kLiving)) return 1;
            ch.run_until(2 * TICKS_PER_YEAR, nullptr);
            World& w = ch.world_mut();
            // A realm not yet feared (hired swords stop at Params::fear_share): the smallest.
            EntityId f = 0, o = 0;
            for (EntityId x : realms(w)) if (!f || w.faction(x).settlements.size() < w.faction(f).settlements.size()) f = x;
            for (EntityId x : realms(w)) if (x != f && !o && !w.pacted(f, x)) o = x;
            if (!o) { check(false, "6 setup"); break; }
            if (w.faction(f).army) { w.party_died(w.party(w.faction(f).army)); w.faction(f).army = 0; }
            if (!w.at_war(f, o)) apply_command(w, cmd(f, OP_DECLARE_WAR, o), nullptr);
            w.faction(f).treasury = fxl_from_int(100000);
            for (EntityId s : w.faction(f).settlements)
                if (t) { Settlement& st = w.settlement(s); st.tier = std::max<u8>(st.tier, 2); st.caravans = std::max<u8>(st.caravans, 1); st.prosperity = FX_ONE; }
                else w.settlement(s).caravans = 0;       // the twin: the same towns without a trade (they may prosper by themselves)
            ch.run_until(w.tick + TICKS_PER_MONTH + 1, nullptr);
            const World& w2 = ch.world();
            host[t] = w2.faction(f).army ? w2.party(w2.faction(f).army).troops : 0;
        }
        check(host[0] > 0 && host[1] > host[0] + host[0] / 20, "6 rich towns", "host " + std::to_string(host[0]) + " -> " +
              std::to_string(host[1]) + " when the realm's towns are prosperous and trading");
    }
    // [7] a living world: leagues form and fight with their cause in why().
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, "daggerfall_classic", 1, kLiving)) return 1;
        ch.run_until(300 * TICKS_PER_YEAR, nullptr);
        const World& w = ch.world();
        size_t formed = count_kind(w, EK_ALLIANCE_CALL, AC_LEAGUE_FORMED), called = 0;
        EventId example = 0;
        for (auto& e : w.events)
            if (e.kind == EK_WAR_DECLARED && e.causes[0] && w.event(e.causes[0]).kind == EK_ALLIANCE_CALL &&
                w.event(e.causes[0]).actors[1].id == e.actors[1].id) { ++called;   // a league's own war: the threat's on its members is a grievance (cloud U)
                if (!example) example = e.id; }
        check(formed > 0 && called > 0 && example && w.event(w.event(example).causes[0]).actors[1].id == w.event(example).actors[1].id,
              "7 leagues in a living world", std::to_string(formed) + " leagues formed, " + std::to_string(called) +
                  " wars declared for a league; e.g." + (example ? chain(w, example) : std::string(" none")));
        std::printf("      (300 years, daggerfall_classic seed 1: claims %zu, unions %zu)\n", count_kind(w, EK_INHERITANCE, IK_CLAIM),
                    count_kind(w, EK_INHERITANCE, IK_UNION));
    }
    std::printf("rise: %s (%d failure(s))\n", g_fails ? "FAILED" : "ok", g_fails);
    return g_fails ? 1 : 0;
}
