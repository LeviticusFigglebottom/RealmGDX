// A player's place (SIM_CONTRACT §20.19, OP_P_PLACE): houses and a hearth a player raised become an ordinary settlement.
//
// FOUND appends one Settlement (tier 0, empty, sworn to the realm of the nearest town), its Site and a Place row
// (PLCE). From then on every system treats it as any other town: the economy feeds and prices it, the realm taxes it
// (sys_politics.cpp, monthly), wars take it, fires burn it, situations open in it, demography ages it. What only this
// file does is small and runs only while a Place row exists, so a world without one is bit for bit what it was:
//   - people come and go one household at a time, a week apart, out of the towns its roads lead to, each with a
//     reason that is true of the town it leaves (hunger, a burnt house, a war, a hard levy, fear, sickness, no land of
//     its own, a good word about the founder);
//   - its safety drifts to what the country around it is worth. keep_watch is the one rule that owns it (the healing of
//     towns' roads in caravan_hazards leaves a place out);
//   - a raid frightens, but people leave for fear only where it does not pass (two raids a year, or a bad country) and where
//     the next town is safer for good; nobody new trusts a place robbed twice within the year;
//   - the outlaws of the next town's roads (sys_economy.cpp outlaw_danger) or a host marching against its realm rob it.
//     Beasts come only by their den's own month (lairs.cpp): one raid, one victim, the town or the place on its ground;
//   - empty, it is no prize: hosts pass it by, and it is held by whoever holds the town next to it;
//   - towns whose notables think well of the founder send food when it goes hungry or has been robbed.
// All serial. Draws: DEM_Migration and TRV_Encounter with entity = the place and the tick ^ "PLCE" as the key.
#include <algorithm>
#include "lairs.h"
#include "pipeline.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
constexpr u64 kPlaceKey = 0x504C4345ull << 32;      // "PLCE": no other draw of these streams uses it
constexpr i32 kMinGap = 960;                        // voxels: 60 m from another settlement's green
constexpr u32 kRoadMax = 250;                       // metres a cart will be led over grass
constexpr i64 kFoodDays = 20;                       // days of food in store before a household trusts the place
constexpr i64 kLeanHousehold = 4;                   // mouths counted for the household that is thinking of coming
constexpr u32 kMaxHomes = 24;
constexpr size_t kNameWords = 5, kNameBytes = kNameWords * 8;

bool settlement_ok(const World& w, EntityId id) {
    return id && id_type(id) == T_SETTLEMENT && id_serial(id) > 0 && id_index(id) < w.settlements.size();
}
i64 dist2(i32 ax, i32 az, i32 bx, i32 bz) { const i64 dx = (i64)ax - bx, dz = (i64)az - bz; return dx * dx + dz * dz; }
i64 word(const std::vector<i64>& a, size_t i) { return i < a.size() ? a[i] : 0; }

std::string unpack_name(const std::vector<i64>& a, size_t at) {
    std::string s;
    for (size_t k = 0; k < kNameWords; ++k)
        for (int b = 0; b < 8; ++b) {
            const char ch = (char)(u8)((u64)word(a, at + k) >> (8 * b));
            if (!ch) return s;
            s += ch;
        }
    return s;
}
bool name_ok(const std::string& s) {
    if (s.empty() || s.size() > kNameBytes || s.front() == ' ' || s.back() == ' ') return false;
    for (char c : s) if ((u8)c < 0x20 || c == '"' || c == '\\' || c == 0x7F) return false;
    return true;
}
// The generated settlement nearest to a spot (a founded place never lends its realm or its people's ways).
u32 nearest_old_town(const World& w, i32 x, i32 z) {
    u32 best = 0; i64 bd = -1;
    for (u32 i = 0; i < (u32)w.settlements.size(); ++i) {
        if (w.place_of(w.settlements[i].id)) continue;
        const i64 d = dist2(x, z, w.settlements[i].x, w.settlements[i].z);
        if (bd < 0 || d < bd) { bd = d; best = i; }
    }
    return best;
}
void refresh_touched(World& w) {                    // as Chronicle::apply_sinks after a pass
    std::sort(w.touched.begin(), w.touched.end());
    w.touched.erase(std::unique(w.touched.begin(), w.touched.end()), w.touched.end());
    for (EntityId sid : w.touched) {
        Settlement& s = w.settlement(sid);
        w.rebuild_settlement_cache(s);
        if (s.buildings_dirty) { w.settle_buildings(sid); s.buildings_dirty = false; }
    }
    w.touched.clear();
}
void touch_town(World& w, EntityId sid) {
    Settlement& s = w.settlement(sid);
    s.eldest_ok = false; s.next_worker_tick = 0; s.buildings_dirty = true;
    w.touched.push_back(sid);
}
void set_standing(Place& p, i64 packed, i64 road_m) {
    p.homes = (u8)std::min<u32>((u32)(packed & 0xFF), kMaxHomes);
    p.hearth = (packed >> 8) & 1; p.fenced = (packed >> 16) & 1;
    p.road_m = (u32)std::clamp<i64>(road_m, 0, 1000000);
}

// What the notables of a town who know the founder think of him, on average (-1000..1000); 0 when nobody does.
i32 regard_of(const World& w, EntityId town, EntityId founder) {
    i64 sum = 0, n = 0;
    w.each_settlement_living(town, [&](const Person& q) {
        if (!(q.flags & PF_ALIVE) || q.id == founder || q.role == ROLE_CHILD) return;
        if (const Rel* r = w.rel(q, founder)) { sum += r->opinion; ++n; }
    });
    return n ? (i32)(sum / n) : 0;
}
bool besieged(const World& w, const Settlement& s) {
    return s.besieger && (w.party(s.besieger).flags & PTF_ALIVE) && w.party(s.besieger).goal == s.id;
}
EventId last_event_at(const World& w, const Settlement& s, u16 kind, Tick since) {
    if (!s.site || id_index(s.site) >= w.sites.size()) return 0;
    const std::vector<EventId>& h = w.site(s.site).history;
    for (size_t i = h.size(); i-- > 0;) {
        const Event& e = w.event(h[i]);
        if (e.tick < since) return 0;
        if (e.kind == kind) return e.id;
    }
    return 0;
}
// Robbed again and again: twice or more within the year, a raid the founder beat off (he kept half of the loot or more) not
// counted. One raid is a misfortune people sit out; a place like that is left by those it frightens, and nobody new trusts it.
bool often_robbed(const World& w, const Place& p) {
    const std::vector<EventId>& h = w.site(w.settlement(p.settlement).site).history;
    int raids = 0;
    for (size_t i = h.size(); i-- > 0;) {
        const Event& e = w.event(h[i]);
        if (w.tick - e.tick >= TICKS_PER_YEAR) break;
        if (e.kind == EK_PLACE_RAIDED) ++raids;
        if (e.kind == EK_PLACE_HELD && e.payload[1] >= 500) --raids;
    }
    return raids >= 2;
}

// Why people would leave a town just now: the heaviest thing that is true of it, and what brought it about.
struct Push { u8 why = PWHY_NONE; EventId cause = 0; i64 weight = 0; };
Push push_of(const World& w, const Settlement& s, EntityId founder) {
    Push best;
    auto weigh = [&](u8 why, i64 weight, EventId cause) { if (weight > best.weight) best = Push{why, cause, weight}; };
    const Province& pv = w.province(s.province);
    const Faction* f = s.owner && (w.faction(s.owner).flags & FF_ALIVE) ? &w.faction(s.owner) : nullptr;
    const EventId sacked = last_event_at(w, s, EK_SACKED, w.tick - TICKS_PER_YEAR / 2);
    if (besieged(w, s) || sacked) weigh(PWHY_WAR, 10, sacked ? sacked : (f && !f->wars.empty() ? f->wars[0].cause : 0));
    if (s.ruined > 0 && (u64)s.ruined * 20 >= s.households.size()) weigh(PWHY_FIRE, 9, s.fire_event);
    if (s.food_security < F(35, 100)) weigh(PWHY_HUNGER, 8, pv.drought_until > w.tick ? pv.drought_event : 0);
    if (pv.plague_until > w.tick) weigh(PWHY_SICKNESS, 7, pv.plague_event);
    if (f && hostile_host_near(w, s.owner, s.x, s.z, 64000)) weigh(PWHY_WAR, 6, f->wars.empty() ? 0 : f->wars[0].cause);
    if (s.safety < F(4, 10)) weigh(PWHY_FEAR, 5, 0);
    if (s.unrest > F(35, 100) && f) {
        const Directive* d = w.directive_of(f->id, DIR_RAISE_TAXES);
        weigh(PWHY_LEVY, d ? 5 : 4, d ? d->event : 0);
    }
    if (regard_of(w, s.id, founder) >= 100) weigh(PWHY_REGARD, 3, 0);
    if (s.households.size() >= 12) weigh(PWHY_LAND, 1, 0);
    return best;
}
bool may_send(const World& w, const Settlement& s, EntityId founder) {
    return !w.place_of(s.id) && s.households.size() >= 8 && regard_of(w, s.id, founder) > -150;
}
// Houses that were lived in and have stood empty for a year: whoever comes now brings their own food and begins again.
bool deserted(const World& w, const Place& p) {
    return w.settlement(p.settlement).population == 0 && p.came > 0 && w.tick - std::max(p.last_came, p.last_left) >= TICKS_PER_YEAR;
}
// The town next to `s` where people would be safer than `here`, 0 when they would gain nothing by going.
EntityId safer_town(const World& w, const Settlement& s, fx here) {
    EntityId best = 0; fx bs = fx_add(here, F(5, 100));
    for (u32 j : w.routes[id_index(s.id)]) {
        const Settlement& o = w.settlements[j];
        if (!w.place_of(o.id) && !besieged(w, o) && o.safety > bs) { bs = o.safety; best = o.id; }
    }
    return best;
}
// A household free to go: at least one grown member, nobody promoted (people with a name of their own have ties).
bool free_to_go(const World& w, const Household& h) {
    if (!(h.flags & HF_ALIVE) || h.members.empty()) return false;
    bool grown = false;
    for (const Member& m : h.members) {
        if (m.promoted_id) return false;
        if (w.age_years(m.birth_tick) >= 16) grown = true;
    }
    return grown;
}
// The place's table is short of hands on the land: a newcomer takes to the fields or the flock first.
void take_up_work(World& w, EntityId hid, const Settlement& s) {
    if (s.workers[GOOD_STAPLE] * 4 + s.workers[GOOD_FARE] * 3 >= s.population + 6) return;
    Household& h = w.household(hid);
    const u8 good = s.yield[GOOD_FARE] > fx_mul(s.yield[GOOD_STAPLE], F(3, 2)) ? GOOD_FARE : GOOD_STAPLE;
    if (h.good == good) return;
    h.good = good; h.role = role_of_good(good);
    for (Member& m : h.members) m.role = h.role;
}
void bring_household(World& w, size_t pi, Tick t) {
    const EntityId pid = w.places[pi].settlement, founder = w.places[pi].founder;
    RngCursor r(w.R, pid, Stream::DEM_Migration, (u64)t ^ kPlaceKey);
    std::vector<EntityId> from; std::vector<fxl> weight; std::vector<Push> push;
    for (u32 j : w.routes[id_index(pid)]) {
        const Settlement& s = w.settlements[j];
        if (!may_send(w, s, founder)) continue;
        const Push p = push_of(w, s, founder);
        if (!p.weight) continue;
        from.push_back(s.id); push.push_back(p); weight.push_back(fxl_from_int(p.weight));
    }
    if (from.empty()) return;
    const u32 k = r.pick_weighted(weight.data(), (u32)weight.size());
    // People leave a hungry or a burning town readily, a quiet one now and then.
    if (!r.chance(fx_min(F(85, 100), fx_add(F(30, 100), FXR(push[k].weight, 14))))) return;
    const bool cold_start = deserted(w, w.places[pi]);
    std::vector<EntityId> free;
    for (EntityId hid : w.settlement(from[k]).households) if (free_to_go(w, w.household(hid))) free.push_back(hid);
    if (free.empty()) return;
    const EntityId hid = free[r.below((u32)free.size())];
    Command c{from[k], 0, OP_MIGRATE, 0, hid, {(i64)pid, 0, 0, 0}, push[k].cause, 0, 0, 0};
    apply_command(w, c, nullptr);
    if (w.household(hid).settlement != pid) return;
    const i64 heads = (i64)w.household(hid).members.size();
    Settlement& home = w.settlement(from[k]);
    // What a cart holds; to a deserted place, whose fields nobody works yet, they take enough for the first weeks.
    const fxl carried = fxl_min(home.stock[GOOD_STAPLE] / 8, fxl_from_int(heads * (cold_start ? kFoodDays : 5)));
    home.stock[GOOD_STAPLE] -= carried; w.settlement(pid).stock[GOOD_STAPLE] += carried;
    take_up_work(w, hid, w.settlement(pid));
    const EventId ev = w.emit(EK_HOUSEHOLD_CAME, pid, {{hid, AR_AGENT}, {from[k], AR_TARGET}, {founder, AR_BENEFICIARY}}, push[k].cause, 0,
                              fx_from_int((i32)heads), F(25, 100), heads, (i64)w.settlement(pid).population);
    w.events.back().subkind = push[k].why;
    Place& p = w.places[pi];
    p.settlers.push_back(Settler{hid, from[k], push[k].why, t, ev});
    ++p.came; p.last_came = t;
    w.witness(ev);
}
EntityId refuge(const World& w, const Place& p);
void lose_household(World& w, size_t pi, Tick t, u8 why, EventId cause) {
    const EntityId pid = w.places[pi].settlement;
    const std::vector<EntityId>& hh = w.settlement(pid).households;
    EntityId hid = 0;                                                   // the last to come is the first to go
    for (EntityId h : hh) if (free_to_go(w, w.household(h)) && (!hid || w.household(h).household_slot > w.household(hid).household_slot)) hid = h;
    if (!hid) return;
    EntityId dest = why == PWHY_FEAR ? refuge(w, w.places[pi]) : 0; fx bf = -1;
    if (!dest) for (u32 j : w.routes[id_index(pid)]) {
        const Settlement& s = w.settlements[j];
        if (w.place_of(s.id) || besieged(w, s)) continue;
        if (s.food_security > bf) { bf = s.food_security; dest = s.id; }
    }
    if (!dest) return;
    const i64 heads = (i64)w.household(hid).members.size();
    Command c{pid, 0, OP_MIGRATE, 0, hid, {(i64)dest, 0, 0, 0}, cause, 0, 0, 0};
    apply_command(w, c, nullptr);
    if (w.household(hid).settlement != dest) return;
    Place& p = w.places[pi];
    ++p.left; p.last_left = t;
    const EventId ev = w.emit(EK_HOUSEHOLD_LEFT, pid, {{hid, AR_AGENT}, {dest, AR_TARGET}, {p.founder, AR_WITNESS}}, cause, 0, fx_from_int((i32)heads),
                              F(25, 100), heads, (i64)w.settlement(pid).population);
    w.events.back().subkind = why;
    w.witness(ev);
}
// What the country leaves of a place's safety. The place's own is what is being worked out, so the danger is read at the
// town next to it: its outlaws, and the den that hunts round it.
fx safety_there(const World& w, const Place& p, bool fresh = true) {   // `fresh`: with the fright of a raid of this month
    const Settlement& s = w.settlement(p.settlement);
    const Settlement& town = w.settlements[nearest_old_town(w, s.x, s.z)];
    fx target = fx_sub(F(75, 100), outlaw_danger(w, town));
    if (const EntityId den = lair_of_town(w, town.id)) target = fx_sub(target, fx_mul(w.site(den).threat, F(15, 100)));
    if (p.fenced) target = fx_add(target, F(10, 100));
    if (fresh && p.last_raid >= 0 && w.tick - p.last_raid < TICKS_PER_MONTH) target = fx_sub(target, F(15, 100));
    if (hostile_host_near(w, s.owner, s.x, s.z, 64000)) target = fx_sub(target, F(35, 100));
    return fx_clamp(target, F(10, 100), FX_ONE);
}
// Where the frightened go: a town that is safer than the place is once the fright of its last raid has passed. People do not
// run from the robbers of a month into a town that has them all year.
EntityId refuge(const World& w, const Place& p) {
    const Settlement& s = w.settlement(p.settlement);
    return safer_town(w, s, std::max(s.safety, safety_there(w, p, false)));
}
// Do people run from here? They are afraid today, there is somewhere to go, and it is no fright that passes: the country is
// like that, or the robbers come again and again.
bool drives_out(const World& w, const Place& p) {
    return w.settlement(p.settlement).safety < F(25, 100) && refuge(w, p) && (often_robbed(w, p) || safety_there(w, p, false) < F(25, 100));
}
// The one owner of a place's safety: a tenth of the way there each day.
void keep_watch(World& w, const Place& p) {
    Settlement& s = w.settlement(p.settlement);
    s.safety = fx_smooth(s.safety, safety_there(w, p), F(1, 10));
}
// Is there anything to rob, and is the last raid a month past?
bool worth_robbing(const World& w, const Place& p, Tick t) {
    const Settlement& s = w.settlement(p.settlement);
    return s.population > 0 && s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE] >= fxl_from_int(10) && w.P.car_raid > 0 &&
           (p.last_raid < 0 || t - p.last_raid >= TICKS_PER_MONTH);
}
// They fall on it: 30 to 60 % of the store (beasts want only the food) and, one time in four, a life.
EventId sack_place(World& w, size_t pi, Tick t, u8 why, EntityId who, RngCursor& r) {
    const EntityId pid = w.places[pi].settlement;
    Settlement& h = w.settlement(pid);
    const fx share = fx_add(F(3, 10), fx_mul(F(3, 10), r.unit()));
    fxl lost = 0;
    for (u8 g = 0; g < NUM_GOODS; ++g) {
        if (g > GOOD_FARE && why == CH_BEASTS) break;
        const fxl d = fxl_mul(h.stock[g], share); h.stock[g] -= d; if (g <= GOOD_FARE) lost += d;
    }
    i64 dead = 0;
    if (r.chance(F(1, 4))) {                                            // someone stood in the door
        for (EntityId hid : h.households) {
            Household& hs = w.household(hid);
            if (!free_to_go(w, hs) || hs.members.size() < 2) continue;
            for (size_t m = 0; m < hs.members.size() && !dead; ++m)
                if (w.age_years(hs.members[m].birth_tick) >= 16) { hs.members.erase(hs.members.begin() + (long)m); ++dead; }
            if (dead) break;
        }
        if (dead) touch_town(w, pid);
    }
    h.safety = fx_max(F(15, 100), fx_sub(h.safety, F(20, 100)));
    h.unrest = fx_min(FX_ONE, fx_add(h.unrest, F(10, 100)));
    w.places[pi].last_raid = t;
    const EventId cause = why == CH_WAR && !w.faction(h.owner).wars.empty() ? w.faction(h.owner).wars[0].cause : 0;
    const EventId ev = w.emit(EK_PLACE_RAIDED, pid, {{pid, AR_VICTIM}, {who, AR_AGENT}, {w.places[pi].founder, AR_VICTIM}}, cause, 0, share, F(45, 100),
                              fxl_floor(lost), dead, dead ? EF_GORE : 0);
    w.events.back().subkind = why;
    w.witness(ev);
    return ev;
}
// Robbers or a hostile host come for the store. Half as often where the place has a fence.
void maybe_raided(World& w, size_t pi, Tick t) {
    if (!worth_robbing(w, w.places[pi], t)) return;
    const Settlement& s = w.settlement(w.places[pi].settlement);
    u8 why = CH_BANDITS; EntityId who = 0;
    fx p = fx_mul(outlaw_danger(w, w.settlements[nearest_old_town(w, s.x, s.z)]), F(4, 100));
    if (const EntityId foe = hostile_host_near(w, s.owner, s.x, s.z, 32000)) { why = CH_WAR; who = w.party(foe).owner; p = F(15, 100); }
    if (w.places[pi].fenced) p = p / 2;
    RngCursor r(w.R, s.id, Stream::TRV_Encounter, (u64)t ^ kPlaceKey);
    if (r.chance(fx_mul(p, w.P.car_raid))) sack_place(w, pi, t, why, who, r);
}
void maybe_helped(World& w, size_t pi, Tick t) {
    const EntityId pid = w.places[pi].settlement, founder = w.places[pi].founder;
    const Settlement& s = w.settlement(pid);
    if (s.population == 0 || (w.places[pi].last_help >= 0 && t - w.places[pi].last_help < TICKS_PER_MONTH)) return;
    const bool robbed = w.places[pi].last_raid >= 0 && t - w.places[pi].last_raid <= TICKS_PER_WEEK && t > w.places[pi].last_raid;
    if (s.food_security >= F(4, 10) && !robbed) return;
    EntityId from = 0; i32 best = 99;
    for (u32 j : w.routes[id_index(pid)]) {
        const Settlement& o = w.settlements[j];
        if (w.place_of(o.id) || o.food_security < F(6, 10) || besieged(w, o)) continue;
        const i32 re = regard_of(w, o.id, founder);
        if (re > best) { best = re; from = o.id; }
    }
    if (!from) return;
    const fxl gift = fxl_min(w.settlement(from).stock[GOOD_STAPLE] / 10, fxl_from_int((i64)s.population * 15));
    if (gift <= 0) return;
    w.settlement(from).stock[GOOD_STAPLE] -= gift; w.settlement(pid).stock[GOOD_STAPLE] += gift;
    w.places[pi].last_help = t;
    const EventId cause = robbed ? last_event_at(w, w.settlement(pid), EK_PLACE_RAIDED, w.places[pi].last_raid) : 0;
    const EventId ev = w.emit(EK_PLACE_HELPED, pid, {{from, AR_AGENT}, {pid, AR_BENEFICIARY}, {founder, AR_WITNESS}}, cause, 0, FX_ONE, F(30, 100),
                              fxl_floor(gift), best);
    w.witness(ev);
}
// The raid of this place that a founder may still answer: the event `id`, of the last day, not answered yet. Null for none.
const Event* open_raid(const World& w, const Place& p, i64 id) {
    if (id_type((EntityId)id) != T_EVENT || !id_serial((EntityId)id) || id_index((EntityId)id) >= w.events.size()) return nullptr;
    const Event& e = w.event((EventId)id);
    if (e.kind != EK_PLACE_RAIDED || e.place != p.settlement || w.tick - e.tick > TICKS_PER_DAY) return nullptr;
    if (last_event_at(w, w.settlement(p.settlement), EK_PLACE_HELD, e.tick)) return nullptr;
    return &e;
}
// The robbers were met: what they dropped goes back into the store, and the place is the less afraid for it. The dead stay dead.
void answer_raid(World& w, Place& p, i64 id, i64 permille) {
    const Event raid = *open_raid(w, p, id);
    Settlement& s = w.settlement(p.settlement);
    const i64 back = raid.payload[0] * permille / 1000;
    const fxl staple = s.stock[GOOD_STAPLE], fare = s.stock[GOOD_FARE];
    const fxl got = fxl_from_int(back);
    const fxl part = staple + fare > 0 ? fxl_mul(got, fx_ratio(staple, staple + fare)) : got;   // as the two stood, so they were taken
    s.stock[GOOD_STAPLE] += part; s.stock[GOOD_FARE] += got - part;
    s.food_security = fx_clamp(fx_ratio(s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE], fxl_from_int((i64)s.population * 30) + FX_ONE), 0, FX_ONE);
    s.safety = fx_min(FX_ONE, fx_add(s.safety, FXR(permille * 25, 100000)));     // a raid beaten off leaves it surer than before
    s.unrest = fx_max(0, fx_sub(s.unrest, FXR(permille * 10, 100000)));
    const EventId ev = w.emit(EK_PLACE_HELD, p.settlement, {{p.founder, AR_AGENT}, {p.settlement, AR_BENEFICIARY}}, (EventId)id, 0, FXR(permille, 1000), F(40, 100),
                              back, permille, EF_PLAYER, EO_PLAYER);
    w.witness(ev);
}
// Empty houses are nobody's prize: they are held by whoever holds the town next to them. So no realm lives on in one.
void follow_the_town(World& w, EntityId pid) {
    const Settlement& s = w.settlement(pid);
    if (s.population > 0) return;
    const EntityId lord = w.settlements[nearest_old_town(w, s.x, s.z)].owner;
    if (lord != s.owner) w.set_settlement_owner(pid, lord, 0);
}
void forget_the_gone(World& w, Place& p) {
    p.settlers.erase(std::remove_if(p.settlers.begin(), p.settlers.end(), [&](const Settler& s) {
        const Household& h = w.household(s.household);
        return !(h.flags & HF_ALIVE) || h.settlement != p.settlement;
    }), p.settlers.end());
}
} // namespace

const char* place_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_action", "has_place", "too_close", "off_map", "water", "no_houses", "no_hearth",
                              "name", "not_yours", "bad_goods", "no_raid"};
    return r < PX_COUNT ? n[r] : "unknown";
}
const char* place_reason_token(u8 r) {
    static const char* n[] = {"none", "hunger", "fire", "war", "levy", "fear", "land", "regard", "no_roof", "sickness"};
    return r < PWHY_COUNT ? n[r] : "unknown";
}
std::vector<i64> pack_place_name(const std::string& name) {
    std::vector<i64> out(kNameWords, 0);
    for (size_t i = 0; i < name.size() && i < kNameBytes; ++i) out[i / 8] = (i64)((u64)out[i / 8] | (u64)(u8)name[i] << (8 * (i % 8)));
    return out;
}

// The roads of settlements beyond the generated ones: the three nearest older settlements of its province. Positions and
// provinces never change, so the same table gives the same roads after any load, and no realm gains a new neighbour.
void attach_place_roads(World& w) {
    for (u32 i = (u32)w.routes.size(); i < (u32)w.settlements.size(); ++i) {
        const Settlement& s = w.settlements[i];
        std::vector<std::pair<i64, u32>> d;
        for (u32 j = 0; j < i; ++j) if (w.settlements[j].province == s.province) d.push_back({dist2(s.x, s.z, w.settlements[j].x, w.settlements[j].z), j});
        std::sort(d.begin(), d.end());
        if (d.size() > 3) d.resize(3);
        std::sort(d.begin(), d.end(), [](const auto& a, const auto& b) { return a.second < b.second; });
        w.routes.push_back({}); w.route_dist.push_back({});
        for (auto& [d2, j] : d) {
            const i64 len = (i64)isqrt_u64((u64)d2);
            w.routes[i].push_back(j); w.route_dist[i].push_back(len);
            w.routes[j].push_back(i); w.route_dist[j].push_back(len);   // i is the largest index: stays sorted
        }
    }
}

PlaceReject place_check(const World& w, EntityId actor, EntityId place, u8 action, const std::vector<i64>& a) {
    if (!w.is_player(actor) || !(w.person(actor).flags & PF_ALIVE)) return PX_NO_ACTOR;
    if (action == PLA_NONE || action >= PLA_COUNT) return PX_BAD_ACTION;
    if (action == PLA_FOUND) {
        for (const Place& p : w.places)                                 // one place a founder, until it stands cold and empty
            if (p.founder == actor && (p.hearth || w.settlement(p.settlement).population > 0)) return PX_HAS_PLACE;
        const i64 x = word(a, 0), z = word(a, 1);
        if (x < 0 || z < 0 || x >= w.P.world_edge_vox || z >= w.P.world_edge_vox) return PX_OFF_MAP;
        if ((word(a, 2) & 0xFF) < 1) return PX_NO_HOUSES;
        if (!((word(a, 2) >> 8) & 1)) return PX_NO_HEARTH;
        for (const Settlement& s : w.settlements)
            if (dist2((i32)x, (i32)z, s.x, s.z) < (i64)kMinGap * kMinGap) return PX_TOO_CLOSE;
        return name_ok(unpack_name(a, 4)) ? PX_OK : PX_NAME;
    }
    const Place* p = settlement_ok(w, place) ? w.place_of(place) : nullptr;
    if (!p || p->founder != actor) return PX_NOT_YOURS;
    if (action == PLA_RENAME) return name_ok(unpack_name(a, 0)) ? PX_OK : PX_NAME;
    if (action == PLA_GIVE && (word(a, 0) < 0 || word(a, 0) >= NUM_GOODS || word(a, 1) <= 0 || word(a, 1) > 100000)) return PX_BAD_GOODS;
    if (action == PLA_ANSWER && (!open_raid(w, *p, word(a, 0)) || word(a, 1) < 0 || word(a, 1) > 1000)) return PX_NO_RAID;
    return PX_OK;
}

static void found_place(World& w, EntityId actor, u8 slot, const std::vector<i64>& a) {
    const i32 x = (i32)word(a, 0), z = (i32)word(a, 1);
    const Settlement near = w.settlements[nearest_old_town(w, x, z)];    // a copy: the table grows below
    bool first = true;
    for (const Place& p : w.places) if (p.founder == actor) first = false;
    Settlement s;
    s.id = make_id(T_SETTLEMENT, w.settlements.size() + 1);
    s.created = w.tick; s.founded = w.tick; s.x = x; s.z = z;
    s.name_seed = (u32)(rng(w.R, s.id, Stream::GEN_Name, (u64)w.tick, 0) >> 32);
    s.province = near.province; s.culture = near.culture; s.faith = near.faith; s.owner = near.owner;
    fx res[NUM_RES]; site_resources(w, x, z, res);
    // The land yields as it does in a generated town (worldgen.cpp step 3), and holds a few hands of each trade.
    s.yield[GOOD_STAPLE] = fx_add(F(4, 10), fx_mul(F(9, 10), res[RES_FERTILITY]));
    s.yield[GOOD_FARE] = fx_add(fx_add(F(3, 10), fx_mul(F(8, 10), res[RES_PASTURE])), fx_mul(F(4, 10), res[RES_WATER]));
    s.yield[GOOD_FUEL] = fx_add(F(3, 10), fx_mul(F(9, 10), res[RES_FOREST]));
    s.yield[GOOD_BUILD] = fx_add(F(3, 10), fx_mul(F(9, 10), res[RES_STONE]));
    s.yield[GOOD_METAL] = fx_add(F(15, 100), fx_mul(F(15, 10), res[RES_ORE]));
    s.yield[GOOD_TOOL] = FX_ONE; s.yield[GOOD_LUXURY] = FX_ONE;
    s.yield[GOOD_CLOTH] = fx_add(F(6, 10), fx_mul(F(5, 10), res[RES_PASTURE]));
    static const u32 hands[NUM_GOODS] = {30, 16, 10, 8, 6, 4, 6, 3};
    for (int g = 0; g < NUM_GOODS; ++g) { s.land[g] = hands[g]; s.price[g] = near.price[g]; s.price_smoothed[g] = near.price_smoothed[g]; }
    static const TagId reason_of[NUM_RES] = {FR_FIELDS, FR_PASTURE, FR_WOODS, FR_QUARRY, FR_MINE, FR_HARBOUR};
    fx best = -1;
    for (int k = 0; k < NUM_RES; ++k) if (res[k] > best) { best = res[k]; s.founding_reason = reason_of[k]; }
    s.food_security = FX_ONE; s.prosperity = F(5, 10); s.safety = near.safety; s.unrest = F(5, 100);

    Site st;
    st.id = make_id(T_SITE, w.sites.size() + 1);
    st.created = w.tick; st.kind = SR_SETTLEMENT; st.cell_x = x; st.cell_z = z; st.occupant = s.owner;
    st.biome = w.map.biome.empty() ? 0 : w.map.biome[(size_t)w.map.cell_of(x, z)];
    for (int k = 0; k < 4; ++k) st.footprint[k] = k % 2 ? z : x;
    st.plan_seed = (u32)(rng(w.R, st.id, Stream::CNT_SettlementPlan, st.plan_rev, 0) >> 32);
    s.site = st.id;
    w.sites.push_back(st);
    w.settlements.push_back(s);
    attach_place_roads(w);
    w.province(s.province).settlements.push_back(s.id);                  // the largest id: stays sorted
    if (s.owner) w.faction(s.owner).settlements.push_back(s.id);
    ++w.faction_gen;
    w.settlement_living.resize(w.settlements.size()); w.settlement_animals.resize(w.settlements.size());
    w.settlement_open_sits.resize(w.settlements.size()); w.settlement_buildings.resize(w.settlements.size());
    w.lot_index_ok = false;                                              // rebuilt with a cursor for the new town

    Place p;
    p.settlement = s.id; p.founder = actor; p.slot = slot; p.since = w.tick; p.name = unpack_name(a, 4);
    set_standing(p, word(a, 2), word(a, 3));
    w.places.push_back(p);
    if (first) w.person(actor).fame = fx_add(w.person(actor).fame, F(10, 100));
    const EventId ev = w.emit(EK_PLACE_FOUNDED, s.id, {{actor, AR_AGENT}, {s.owner, AR_WITNESS}, {near.id, AR_WITNESS}}, 0, 0, FX_ONE, F(50, 100),
                              p.homes, 0, EF_PLAYER, EO_PLAYER);
    w.witness(ev);
    // The town next door talks of it: its notables know the founder's name from now on.
    w.each_settlement_living(near.id, [&](Person& q) { if ((q.flags & PF_NOTABLE) && q.role != ROLE_CHILD) w.learn(q, w.event(ev), 1, 200); });
}

void apply_player_place(World& w, EntityId actor, u8 slot, u32 seq, const std::vector<i64>& ext) {
    const EntityId target = (EntityId)word(ext, 0);
    const u8 action = word(ext, 1) > 0 && word(ext, 1) < PLA_COUNT ? (u8)word(ext, 1) : (u8)PLA_NONE;
    const std::vector<i64> a(ext.size() > 2 ? ext.begin() + 2 : ext.end(), ext.end());
    PlaceReject why = place_check(w, actor, target, action, a);
    if (why == PX_OK && action == PLA_FOUND && !w.map.water.empty() && w.map.water[(size_t)w.map.cell_of((i32)a[0], (i32)a[1])] == 1) why = PX_WATER;
    if (why != PX_OK) {
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(slot); w.diagnostics.push_back(seq); w.diagnostics.push_back(600 + (i64)why);
        return;
    }
    switch (action) {
    case PLA_FOUND: found_place(w, actor, slot, a); return;
    case PLA_STATE: set_standing(*w.place_of(target), word(a, 0), word(a, 1)); return;
    case PLA_RENAME: w.place_of(target)->name = unpack_name(a, 0); return;
    case PLA_ANSWER: answer_raid(w, *w.place_of(target), word(a, 0), word(a, 1)); return;
    case PLA_GIVE: {
        Settlement& s = w.settlement(target);
        s.stock[a[0]] += fxl_from_int(a[1]);
        s.food_security = s.population == 0 ? FX_ONE
            : fx_clamp(fx_ratio(s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE], fxl_from_int((i64)s.population * 30) + FX_ONE), 0, FX_ONE);
        return;
    }
    default: return;
    }
}

u8 place_needs(const World& w, const Place& p) {
    const Settlement& s = w.settlement(p.settlement);
    const Province& pv = w.province(s.province);
    u8 n = 0;
    if (!p.hearth) n |= PN_HEARTH;
    if (s.households.size() >= p.homes) n |= PN_HOMES;
    if (!deserted(w, p) && s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE] < fxl_from_int(((i64)s.population + kLeanHousehold) * kFoodDays)) n |= PN_FOOD;
    if (((fx_min(s.safety, safety_there(w, p)) < F(4, 10) || often_robbed(w, p)) && safer_town(w, s, s.safety)) || besieged(w, s) || s.fire_active || pv.plague_until > w.tick) n |= PN_SAFETY;
    if (p.road_m > kRoadMax) n |= PN_ROAD;
    if (!n) {
        bool any = false;
        for (u32 j : w.routes[id_index(s.id)]) if (may_send(w, w.settlements[j], p.founder) && push_of(w, w.settlements[j], p.founder).weight) any = true;
        if (!any) n |= PN_NOBODY;
    }
    return n;
}

EventId place_takes_raid(World& w, EntityId lair, EntityId town, Tick t) {
    for (size_t pi = 0; pi < w.places.size(); ++pi) {
        const Settlement& s = w.settlement(w.places[pi].settlement);
        if (!worth_robbing(w, w.places[pi], t) || w.settlements[nearest_old_town(w, s.x, s.z)].id != town) continue;
        RngCursor r(w.R, s.id, Stream::TRV_Encounter, (u64)t ^ kPlaceKey ^ 2);
        if (!r.chance(fx_min(FX_ONE, fx_mul(w.places[pi].fenced ? F(1, 4) : F(1, 2), w.P.car_raid)))) continue;
        w.touched.clear();
        const EventId ev = sack_place(w, pi, t, CH_BEASTS, lair, r);
        refresh_touched(w);
        return ev;
    }
    return 0;
}
bool empty_place(const World& w, const Settlement& s) { return !w.places.empty() && s.population == 0 && w.place_of(s.id); }

void place_day(World& w, Tick t) {
    w.touched.clear();
    for (size_t pi = 0; pi < w.places.size(); ++pi) {
        forget_the_gone(w, w.places[pi]);
        keep_watch(w, w.places[pi]);
        maybe_raided(w, pi, t);
        maybe_helped(w, pi, t);
        follow_the_town(w, w.places[pi].settlement);
        if ((i64)(mix64(w.places[pi].settlement) % 6) != dow(t)) continue;   // once a week somebody makes up their mind
        const Settlement& s = w.settlement(w.places[pi].settlement);
        const Place& p = w.places[pi];
        RngCursor r(w.R, s.id, Stream::DEM_Migration, (u64)t ^ kPlaceKey ^ 1);
        u8 why = PWHY_NONE; EventId cause = 0;
        if (s.population > 0) {
            if (!p.hearth || s.households.size() > p.homes) why = PWHY_NO_ROOF;
            else if (s.food_security < F(15, 100)) why = PWHY_HUNGER;
            else if (besieged(w, s) || drives_out(w, p)) { why = PWHY_FEAR; cause = last_event_at(w, s, EK_PLACE_RAIDED, t - TICKS_PER_MONTH); }
        }
        if (why != PWHY_NONE) { if (why == PWHY_NO_ROOF || r.chance(F(6, 10))) lose_household(w, pi, t, why, cause); }
        else if (!place_needs(w, p)) bring_household(w, pi, t);
        refresh_touched(w);
    }
    if (!w.touched.empty()) refresh_touched(w);
}
} // namespace chr
