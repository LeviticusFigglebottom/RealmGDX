// A player's place (OP_P_PLACE, SIM_CONTRACT §20.19, src/places.cpp).
//   [1] neutral     no place: no PLCE chunk, not in the hash; the table appears with the first place
//   [2] validation  every rejection reaches diagnostics as 600 + PlaceReject and changes no settlement
//   [3] founding    an ordinary settlement: province, realm, roads, site, name; old towns keep their streets
//   [4] settlers    one household at a time, at least six days apart, never more than the houses, with a reason that is
//                   true of the town they left; without a hearth, food, safety or a road nobody comes
//   [5] leaving     a cold hearth or an empty store: they go, one a week, and it is told
//   [6] realm       the monthly levy counts the place; robbers of the road rob it; towns that like the founder send food
//   [7] save        snapshot, delta, 1 and 4 threads, 20 years on: the same world; no site invariant broken
// `places_test --plant NAME` breaks the thing one check looks at; tests/places.sh runs every plant and wants a FAIL.
#include <cstdio>
#include <cstring>
#include <set>
#include <string>
#include <vector>
#include "../cli/pool.h"
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include "sites.h"
#include "theme.h"

using namespace chr;

namespace {
const std::string kPreset = "../data/config/presets/old_empire.json";
const std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;
std::string g_plant;
bool plant(const char* n) { return g_plant == n; }
int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string num(i64 v) { return std::to_string((long long)v); }

struct Game {
    Chronicle ch;
    EntityId me = 0, home = 0; u32 seq = 1;
    explicit Game(TaskRunner* r = nullptr, u32 par_min = 64) : ch(r, par_min) {}
    const World& w() const { return ch.world(); }
    bool start(const Sets& sets = {{"politics.model", "living"}, {"economy.model", "living"}}, u64 seed = 3) {
        Knobs k; std::string err;
        if (!k.load(kSchema, kPreset, sets, err) || !ch.create(k, seed)) { std::fprintf(stderr, "world: %s\n", err.c_str()); return false; }
        ch.run_until(2 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR, nullptr);
        // A town with neighbours in its own province and nobody at the gates.
        for (auto& s : w().settlements) {
            u32 same = 0;
            for (u32 j : w().routes[id_index(s.id)]) if (w().settlements[j].province == s.province) ++same;
            if (same >= 2 && s.owner && !s.besieger && s.households.size() > 30) { home = s.id; break; }
        }
        if (!home) return false;
        ch.player_join(0, home, 0, w().tick + 1);
        ch.run_until(w().tick + 1, nullptr);
        me = w().slot_row(0)->person;
        return me != 0;
    }
    void act(EntityId place, u8 action, std::vector<i64> words) {
        ch.submit_place(0, me, seq++, place, action, words, w().tick + 1);
        ch.run_until(w().tick + 1, nullptr);
    }
    static i64 stands(i64 homes, i64 hearth, i64 fence) { return homes | hearth << 8 | fence << 16; }
    std::vector<i64> founding(i64 homes = 3, i64 hearth = 1, i64 road = 40, const std::string& name = "Larkrest", i32 off = 4000) const {
        std::vector<i64> v{(i64)w().settlement(home).x + off, (i64)w().settlement(home).z + 700, stands(homes, hearth, 0), road};
        for (i64 x : pack_place_name(name)) v.push_back(x);
        return v;
    }
    EntityId found(i64 homes = 3, i64 road = 40) {
        act(0, PLA_FOUND, founding(homes, 1, road));
        return w().places.empty() ? 0 : w().places.back().settlement;
    }
    i64 reject() const { return w().diagnostics.empty() ? 0 : w().diagnostics.back() - 600; }
    void days(i64 n) { ch.run_until(w().tick + n * TICKS_PER_DAY, nullptr); }
    std::vector<const Event*> events(u16 kind) const {
        std::vector<const Event*> out;
        for (auto& e : w().events) if (e.kind == kind) out.push_back(&e);
        return out;
    }
};
bool has_chunk(const Chronicle& c, const char* tag) {
    std::vector<ChunkHash> v; c.state_hash(&v);
    for (auto& h : v) if (!std::strcmp(h.tag, tag)) return true;
    return false;
}
std::string roads_of(const World& w, EntityId sid) {
    SiteDescriptor d; site_descriptor(w, sid, d);
    std::string s;
    for (auto& r : d.roads) s += num((i64)r.to) + ":" + num(r.end[0]) + "," + num(r.end[1]) + " ";
    return s;
}
// The reason written down must be true of the town they left, as it stands the same day.
bool reason_true(const World& w, const Settler& s, EntityId founder) {
    const Settlement& t = w.settlement(s.from);
    const Province& p = w.province(t.province);
    switch (s.reason) {
    case PWHY_HUNGER: return t.food_security < FXR(45, 100);
    case PWHY_FIRE: return t.ruined > 0;
    case PWHY_SICKNESS: return p.plague_until > w.tick - TICKS_PER_DAY;
    case PWHY_FEAR: return t.safety < FXR(1, 2);
    case PWHY_LEVY: return t.unrest > FXR(3, 10);
    case PWHY_LAND: return t.households.size() >= 11;
    case PWHY_WAR: return t.owner != 0;
    case PWHY_REGARD: { i32 best = -1000; w.each_settlement_living(t.id, [&](const Person& q) { best = std::max<i32>(best, w.opinion(q, founder)); }); return best >= 100; }
    default: return false;
    }
}
} // namespace

int main(int argc, char** argv) {
    for (int i = 1; i + 1 < argc; ++i) if (!std::strcmp(argv[i], "--plant")) g_plant = argv[i + 1];
    // ---------------------------------------------------------------- [1] neutral, [2] validation, [3] founding
    {
        Game g;
        if (!g.start()) return 2;
        const World& w = g.w();
        if (plant("chunk")) { Place p; p.settlement = g.home; g.ch.world_mut().places.push_back(p); }
        check(!has_chunk(g.ch, "PLCE") && g.ch.save_bytes().size() > 0, "neutral.no_chunk_without_a_place");
        if (plant("chunk")) return g_fails ? 1 : 0;
        const size_t n0 = w.settlements.size();
        auto refuse = [&](const char* tag, u8 want, EntityId place, u8 action, std::vector<i64> v) {
            if (plant("reject") && want != PX_NAME) { v = g.founding(); action = PLA_FOUND; place = 0; }
            g.act(place, action, v);
            check(g.reject() == want && w.settlements.size() == n0, tag, std::string("got ") + place_reject_token((u8)g.reject()));
        };
        auto v = g.founding();
        refuse("valid.name", PX_NAME, 0, PLA_FOUND, g.founding(3, 1, 40, " bad"));
        refuse("valid.no_houses", PX_NO_HOUSES, 0, PLA_FOUND, g.founding(0));
        if (plant("reject")) return g_fails ? 1 : 0;
        refuse("valid.no_hearth", PX_NO_HEARTH, 0, PLA_FOUND, g.founding(3, 0));
        refuse("valid.too_close", PX_TOO_CLOSE, 0, PLA_FOUND, g.founding(3, 1, 40, "Larkrest", 100));
        v[0] = -5; refuse("valid.off_map", PX_OFF_MAP, 0, PLA_FOUND, v);
        refuse("valid.not_yours", PX_NOT_YOURS, g.home, PLA_GIVE, {0, 10});
        refuse("valid.bad_action", PX_BAD_ACTION, 0, 77, {});
        const std::string old_roads = roads_of(w, g.home);
        const EntityId owner = w.settlement(g.home).owner;
        const EntityId pl = g.found();
        check(pl && w.settlements.size() == n0 + 1, "found.a_new_settlement");
        if (!pl) return 1;
        if (plant("orphan")) { auto& f = g.ch.world_mut().faction(owner).settlements; f.erase(std::find(f.begin(), f.end(), pl)); }
        const Settlement& s = w.settlement(pl);
        const auto& fs = w.faction(owner).settlements; const auto& ps = w.province(s.province).settlements;
        check(s.owner == owner && std::find(fs.begin(), fs.end(), pl) != fs.end() && std::find(ps.begin(), ps.end(), pl) != ps.end() && s.site &&
              w.site(s.site).occupant == owner, "found.sworn_to_its_realm");
        if (plant("lonely")) g.ch.world_mut().routes[id_index(pl)].clear();
        bool both = !w.routes[id_index(pl)].empty();
        for (u32 j : w.routes[id_index(pl)]) { const auto& r = w.routes[j]; both = both && std::find(r.begin(), r.end(), (u32)id_index(pl)) != r.end(); }
        check(both && w.route_dist[id_index(pl)].size() >= 1, "found.roads_both_ways", num((i64)w.routes[id_index(pl)].size()));
        if (plant("streets")) g.ch.world_mut().places.clear();
        check(roads_of(w, g.home) == old_roads, "found.old_streets_stay");
        if (plant("streets")) return g_fails ? 1 : 0;
        if (plant("nameless")) g.ch.world_mut().places[0].name.clear();
        const auto ev = g.events(EK_PLACE_FOUNDED);
        check(ev.size() == 1 && theme::town(w, pl) == "Larkrest" && theme::describe(w, *ev[0]).find("Larkrest") != std::string::npos,
              "found.named_and_written", ev.empty() ? "" : theme::describe(w, *ev[0]));
        i64 know = 0;
        w.each_settlement_living(g.home, [&](const Person& q) { for (auto& f : q.facts) if (!ev.empty() && f.event == ev[0]->id && !plant("unheard")) ++know; });
        check(know > 0, "found.the_next_town_heard", num(know));
        g.act(0, PLA_FOUND, g.founding(3, 1, 40, "Second", -6000));
        check(g.reject() == PX_HAS_PLACE, "found.one_place_a_founder");
        g.act(pl, PLA_RENAME, pack_place_name("Holl\xC3\xA5s"));
        check(theme::town(w, pl) == "Holl\xC3\xA5s", "found.renamed", theme::town(w, pl));
    }
    // ---------------------------------------------------------------- [4] settlers and [5] leaving
    {
        Game g;
        if (!g.start()) return 2;
        const World& w = g.w();
        const EntityId pl = g.found(3);
        const Place& p = w.places[0];
        check(place_needs(w, p) == PN_FOOD, "need.food_first", num(place_needs(w, p)));
        g.act(pl, PLA_GIVE, {GOOD_STAPLE, plant("greedy") ? 100000 : 600});
        if (plant("need")) g.ch.world_mut().settlement(pl).stock[GOOD_STAPLE] = 0;
        check(place_needs(w, p) == 0, "need.none_when_ready", num(place_needs(w, p)));
        if (plant("need")) return 1;
        bool never_over = true, one = true, truth = true; Tick last = -1; size_t seen = 0;
        for (int d = 0; d < (plant("crowd") ? 360 : 90); ++d) {
            g.days(1);
            if (plant("crowd") && d == 40) g.ch.world_mut().places[0].homes = 9;
            const auto& hh = w.settlement(pl).households;           // (a grown family may split in two later; nobody new comes then)
            const auto ev = g.events(EK_HOUSEHOLD_CAME);
            if (ev.size() > seen + 1) one = false;
            if (ev.size() > seen) {
                if (hh.size() > 3) never_over = false;
                if (last >= 0 && ev.back()->tick - last < TICKS_PER_WEEK + (plant("hasty") ? TICKS_PER_YEAR : 0)) one = false;
                last = ev.back()->tick;
                Settler st = p.settlers.back();
                if (plant("lie")) st.reason = PWHY_NONE;
                if (!reason_true(w, st, g.me)) truth = false;
                std::printf("     day %d: %s\n", d + 1, theme::describe(w, *ev.back()).c_str());
            }
            seen = ev.size();
        }
        check(seen >= 2, "come.within_a_season", num((i64)seen) + " households, " + num(w.settlement(pl).population) + " people");
        check(one, "come.one_at_a_time");
        check(never_over, "come.never_more_than_the_houses");
        check(truth, "come.reason_is_true");
        check(w.settlement(pl).population > 0 && w.settlement(pl).households.size() >= p.settlers.size() && p.settlers.size() >= 2, "come.known_by_household");
        u64 housed = 0;
        for (EntityId h : w.settlement(pl).households) if (w.household(h).dwelling && w.building(w.household(h).dwelling).settlement == pl) ++housed;
        check(housed == w.settlement(pl).households.size() && site_invariant_violations(w) == 0, "come.under_a_roof", num((i64)site_invariant_violations(w)));
        // The levy: the same realm, the same month, with and without the place in its rolls.
        {
            std::string err; Chronicle a(nullptr, 64), b(nullptr, 64);
            const std::vector<u8> snap = g.ch.save_bytes();
            a.load_bytes(snap, kSchema, err); b.load_bytes(snap, kSchema, err);
            const EntityId f = w.settlement(pl).owner;
            auto month_end = [&](Chronicle& c) { c.run_until((c.world().tick / TICKS_PER_MONTH + 1) * TICKS_PER_MONTH - 1, nullptr); };
            month_end(a); month_end(b);
            if (!plant("untaxed")) { auto& v = b.world_mut().faction(f).settlements; v.erase(std::find(v.begin(), v.end(), pl)); }
            const Tick T = (g.w().tick / TICKS_PER_MONTH + 1) * TICKS_PER_MONTH;
            a.run_until(T, nullptr); b.run_until(T, nullptr);
            const i64 d = a.world().faction(f).treasury - b.world().faction(f).treasury;
            check(d > 0, "realm.taxes_it", "the realm's monthly levy is higher by " + num(d) + "/65536 coin with the place in it");
        }
        // Cold hearth: they go, one a week, and each time it is written.
        const size_t left0 = w.settlement(pl).households.size(), gone0 = g.events(EK_HOUSEHOLD_LEFT).size();
        g.act(pl, PLA_STATE, {Game::stands(3, plant("warm") ? 1 : 0, 0), 40});
        size_t most = 0, before = left0;
        for (int d = 0; d < 6 * (int)(left0 + 2); ++d) { g.days(1); const size_t n = w.settlement(pl).households.size(); most = std::max(most, before > n ? before - n : 0); before = n; }
        const auto gone = g.events(EK_HOUSEHOLD_LEFT);
        check(w.settlement(pl).households.empty() && most == 1 && gone.size() - gone0 == left0 && !gone.empty() && gone.back()->subkind == PWHY_NO_ROOF, "leave.cold_hearth",
              gone.empty() ? "nobody left" : theme::describe(w, *gone.back()));
        g.act(0, PLA_FOUND, g.founding(3, 1, 40, "Second", -6000));
        check(w.places.size() == 2 || plant("warm"), "leave.a_dead_place_frees_the_founder", place_reject_token((u8)g.reject()));
    }
    // Without one of the four nobody comes in the same season.
    for (int k = 0; k < 4; ++k) {
        static const char* tag[4] = {"alone.no_hearth", "alone.no_food", "alone.no_safety", "alone.no_road"};
        Game g;
        if (!g.start()) return 2;
        const bool mend = plant(tag[k]);
        const EntityId pl = g.found(3, k == 3 && !mend ? 900 : 40);
        if (k != 1 || mend) g.act(pl, PLA_GIVE, {GOOD_STAPLE, 600});
        if (k == 0 && !mend) g.act(pl, PLA_STATE, {Game::stands(3, 0, 0), 40});
        if (k == 2 && !mend) g.ch.world_mut().province(g.w().settlement(pl).province).danger = FX_ONE;
        for (int d = 0; d < 90; ++d) { g.days(1); if (k == 2 && !mend) g.ch.world_mut().province(g.w().settlement(pl).province).danger = FX_ONE;
            if (k == 2 && !mend) g.ch.world_mut().settlement(pl).stock[GOOD_STAPLE] = fxl_from_int(600); }
        check(g.events(EK_HOUSEHOLD_CAME).size() <= (k == 2 ? 1u : 0u) && !(mend && g.events(EK_HOUSEHOLD_CAME).empty()), tag[k], num((i64)g.events(EK_HOUSEHOLD_CAME).size()) + " came");
    }
    // ---------------------------------------------------------------- [5] hunger, [6] raids and help
    {
        auto settled = [&](Game& g) -> EntityId {
            const EntityId pl = g.found(4);
            g.act(pl, PLA_GIVE, {GOOD_STAPLE, 900});
            for (int d = 0; d < 180 && g.w().settlement(pl).households.size() < 2; ++d) g.days(1);
            return pl;
        };
        Game g;
        if (!g.start()) return 2;
        EntityId pl = settled(g);
        for (int d = 0; d < 40; ++d) {
            Settlement& s = g.ch.world_mut().settlement(pl);
            if (!plant("fed")) { s.stock[GOOD_STAPLE] = 0; s.stock[GOOD_FARE] = 0; }
            g.days(1);
        }
        const auto gone = g.events(EK_HOUSEHOLD_LEFT);
        check(!gone.empty() && gone[0]->subkind == PWHY_HUNGER, "leave.hunger", gone.empty() ? "nobody left" : theme::describe(g.w(), *gone[0]));

        Game r;
        if (!r.start({{"politics.model", "living"}, {"economy.model", "living"}, {"economy.caravan_raid_rate", plant("peace") ? "0" : "10"}})) return 2;
        pl = settled(r);
        i64 stole = 0;
        for (int d = 0; d < 240 && r.events(EK_PLACE_RAIDED).empty(); ++d) {
            r.ch.world_mut().province(r.w().settlement(pl).province).danger = FX_ONE;
            r.ch.world_mut().settlement(pl).stock[GOOD_STAPLE] = fxl_from_int(500);
            r.days(1);
        }
        const auto raids = r.events(EK_PLACE_RAIDED);
        if (!raids.empty()) stole = raids[0]->payload[0];
        check(!raids.empty() && stole >= 100 && r.w().settlement(pl).stock[GOOD_STAPLE] < fxl_from_int(500), "raid.robbers_of_the_road_rob_it",
              raids.empty() ? "no raid" : theme::describe(r.w(), *raids[0]) + ", " + num(stole) + " of food");
        // The founder meets them (PLA_ANSWER): half of it comes back, once, and only of a raid of this last day.
        if (!raids.empty()) {
            const i64 id = (i64)raids[0]->id;
            const auto food = [&] { return r.w().settlement(pl).stock[GOOD_STAPLE] + r.w().settlement(pl).stock[GOOD_FARE]; };
            const fxl was = food(); const fx safe = r.w().settlement(pl).safety;
            r.act(pl, PLA_ANSWER, {id + 1, 500});
            check(r.reject() == PX_NO_RAID && food() == was, "answer.no_such_raid");
            if (plant("late")) r.days(3);
            r.act(pl, PLA_ANSWER, {id, 500});
            const auto held = r.events(EK_PLACE_HELD);
            const i64 back = fxl_floor(food() - was);
            check(held.size() == 1 && held[0]->causes[0] == (EventId)id && back >= stole / 2 - 1 && back <= stole / 2 + 1 && r.w().settlement(pl).safety > safe,
                  "answer.what_they_dropped_comes_back", num(back) + " of " + num(stole) + (held.empty() ? "" : "; " + theme::describe(r.w(), *held[0])));
            const fxl now = food();
            r.act(pl, PLA_ANSWER, {id, 1000});
            check(r.reject() == PX_NO_RAID && food() == now && r.events(EK_PLACE_HELD).size() == held.size(), "answer.once_a_raid");
        }

        for (int liked = 0; liked < 2; ++liked) {
            Game h;
            if (!h.start()) return 2;
            pl = settled(h);
            World& wm = h.ch.world_mut();
            for (int d = 0; d < 12; ++d) {
                for (u32 j : wm.routes[id_index(pl)]) {
                    wm.settlements[j].food_security = FX_ONE; wm.settlements[j].stock[GOOD_STAPLE] = fxl_from_int((i64)wm.settlements[j].population * 60);
                    wm.each_settlement_living(wm.settlements[j].id, [&](Person& q) { if ((q.flags & PF_NOTABLE) && q.id != h.me) wm.set_opinion(q, h.me, (i16)(liked && !plant("cold") ? 400 : 0)); });
                }
                wm.settlement(pl).stock[GOOD_STAPLE] = fxl_from_int(5); wm.settlement(pl).stock[GOOD_FARE] = 0; wm.settlement(pl).food_security = FXR(1, 10);
                h.days(1);
            }
            const auto aid = h.events(EK_PLACE_HELPED);
            if (liked) check(aid.size() == 1 && aid[0]->payload[0] > 0, "help.neighbours_he_stood_by", aid.empty() ? "no help" : theme::describe(h.w(), *aid[0]));
            else check(aid.empty() || plant("cold"), "help.strangers_send_nothing");
        }
    }
    // ---------------------------------------------------------------- [7] save, delta, threads, time
    {
        ThreadPool pool(4);
        Game a, b(&pool, 1);
        if (!a.start() || !b.start()) return 2;
        const std::vector<u8> before = a.ch.save_bytes();
        for (Game* g : {&a, &b}) { const EntityId pl = g->found(6); g->act(pl, PLA_GIVE, {GOOD_STAPLE, 2000}); g->days(100); }
        check(a.ch.state_hash(nullptr) == b.ch.state_hash(nullptr), "save.threads_1_equals_4");
        std::string err; Chronicle re(nullptr, 64);
        const std::vector<u8> snap = a.ch.save_bytes();
        check(re.load_bytes(snap, kSchema, err) && re.state_hash(nullptr) == a.ch.state_hash(nullptr) && re.world().places.size() == 1 &&
              re.world().routes == a.w().routes && re.world().route_dist == a.w().route_dist, "save.round_trip", err);
        if (plant("drift")) re.world_mut().places[0].homes = 2;
        const Tick end = a.w().tick + 20 * TICKS_PER_YEAR;
        a.ch.run_until(end, nullptr); re.run_until(end, nullptr);
        check(a.ch.state_hash(nullptr) == re.state_hash(nullptr), "save.twenty_years_the_same");
        const Settlement& s = a.w().settlement(a.w().places[0].settlement);
        check(site_invariant_violations(a.w()) == 0 && s.households.size() <= 6 + 2, "save.no_invariant_broken",
              num(s.population) + " people in " + num((i64)s.households.size()) + " houses after 20 years; came " + num(a.w().places[0].came) + ", left " + num(a.w().places[0].left));
        Chronicle d0(nullptr, 64), d1(nullptr, 64);
        check(d0.load_bytes(before, kSchema, err) && d1.load_bytes(snap, kSchema, err), "delta.load", err);
        std::vector<u8> d = d1.encode_delta(d0);
        if (plant("delta")) d[d.size() / 2] ^= 0x5A;
        check(d0.apply_delta(d, err) && d0.state_hash(nullptr) == d1.state_hash(nullptr) && d0.world().routes == d1.world().routes, "delta.round_trip", err);
    }
    std::printf("places: %s (%d failure%s)\n", g_fails ? "FAIL" : "ok", g_fails, g_fails == 1 ? "" : "s");
    return g_fails ? 1 : 0;
}
