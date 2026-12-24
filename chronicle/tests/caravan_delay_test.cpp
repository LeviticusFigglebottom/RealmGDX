// Live caravan hazards (SIM_CONTRACT §20.11): while a player slot is joined, caravans on the road are held up by the
// season's weather, detour around hosts at war and are held up or plundered on dangerous roads.
//   [1] neutral: no player = no hazard. A world with the staged economy.caravan_* knobs set (x10) but no player is the
//       default world in every chunk but KNOB, and has no CaravanDelayed event; the knobs at their defaults are off
//       the KNOB line;
//   [2] with a player: over 60 days CaravanDelayed events appear (counts by hazard), each moved its caravan's arrival
//       by its days, and the caravan really arrives no earlier than the new arrival; road raids are CaravanLost with
//       a hazard subkind and a town near; with the knobs at 0 nothing is delayed; history before the join is the
//       no-player world's;
//   [3] threads: 1 worker and 6 workers give the same hash with hazards on;
//   [4] save/load in the middle of the hazards: round trip and the run continues bit-identically; a delta round trip;
//   [5] the player leaves: no hazard after the leave;
//   [6] outlaws hold one town's roads for a year (its safety kept at the floor): carts of the same homes go elsewhere, the
//       town is served less and its bought goods run shorter than in the twin year; with the raid knob at 0 (the planted
//       case: carters who fear nothing) nobody turns away.
#include <algorithm>
#include <cstdio>
#include <map>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include "../cli/pool.h"

using namespace chr;

namespace {
const std::string kPreset = "../data/config/presets/old_empire.json";
const std::string kSchema = "../data/config/schema.json";
using Sets = std::vector<std::pair<std::string, std::string>>;

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string hex(u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return b; }
bool make_world(Chronicle& ch, u64 seed, const Sets& sets = {}, const std::string& preset = kPreset) {
    Knobs k; std::string err;
    if (!k.load(kSchema, preset, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
std::vector<u64> chunks_but_knob(const Chronicle& ch) {
    std::vector<ChunkHash> v;
    ch.state_hash(&v);
    std::vector<u64> out;
    for (auto& c : v) if (std::string(c.tag) != "KNOB") out.push_back(c.hash);
    return out;
}
EntityId pick_town(const World& w) {
    for (auto& f : w.factions) if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && f.capital) return f.capital;
    return w.settlements[0].id;
}
EntityId join(Chronicle& ch, EntityId sid) {
    ch.player_join(0, sid, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
size_t count_kind(const World& w, u16 kind, Tick from = 0) {
    size_t n = 0;
    for (auto& e : w.events) if (e.kind == kind && e.tick >= from) ++n;
    return n;
}
} // namespace

int main() {
    const Tick T0 = 2 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR;
    const u64 kSeed = 3;
    const Sets kHigh = {{"economy.caravan_weather_delay", "10"}, {"economy.caravan_war_delay", "10"}, {"economy.caravan_raid_rate", "10"}};
    const Sets kOff = {{"economy.caravan_weather_delay", "0"}, {"economy.caravan_war_delay", "0"}, {"economy.caravan_raid_rate", "0"}};
    // ---------------------------------------------------------------- [1] no player, no hazard
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        if (!make_world(a, kSeed) || !make_world(b, kSeed, kHigh)) return 2;
        check(a.world().knob_text.find("economy.caravan_weather") == std::string::npos, "neutral.knob_text_omits_defaults");
        check(b.world().knob_text.find("economy.caravan_raid_rate=") != std::string::npos, "neutral.set_knob_in_knob_text");
        a.run_until(T0 + 60 * TICKS_PER_DAY, nullptr); b.run_until(T0 + 60 * TICKS_PER_DAY, nullptr);
        check(chunks_but_knob(a) == chunks_but_knob(b), "neutral.no_player_same_world", hex(a.state_hash(nullptr)));
        check(count_kind(a.world(), EK_CARAVAN_DELAYED) == 0 && count_kind(b.world(), EK_CARAVAN_DELAYED) == 0, "neutral.no_delay_event");
        size_t road = 0;
        for (auto& e : b.world().events) if (e.kind == EK_CARAVAN_LOST && e.subkind) ++road;
        check(road == 0, "neutral.no_road_raid");
    }
    // ---------------------------------------------------------------- [2] with a player
    {
        Chronicle none(nullptr, 64), on(nullptr, 64), off(nullptr, 64);
        if (!make_world(none, kSeed) || !make_world(on, kSeed) || !make_world(off, kSeed, kOff)) return 2;
        none.run_until(T0, nullptr); on.run_until(T0, nullptr); off.run_until(T0, nullptr);
        check(chunks_but_knob(none) == chunks_but_knob(on), "history.same_before_join");
        const EntityId sid = pick_town(on.world());
        join(on, sid); join(off, sid);
        // Watch every delay: the caravan's arrival must move by exactly its days, and it must not land before it.
        const World& w = on.world();
        std::map<EntityId, Tick> due;                                    // caravan -> arrival after its last delay
        size_t ev0 = w.events.size();
        size_t delays = 0, bad_shift = 0, early = 0, landed_late = 0, by[CH_COUNT] = {}, days_total = 0, raids = 0, raid_named = 0;
        std::map<EntityId, Tick> arrive_before;
        const Tick end = T0 + 60 * TICKS_PER_DAY;
        while (w.tick < end) {
            arrive_before.clear();
            for (EntityId pid : w.live_caravans) arrive_before[pid] = w.party(pid).arrive;
            std::map<EntityId, u8> order_before;
            for (EntityId pid : w.live_caravans) order_before[pid] = w.party(pid).order;
            on.run_until(w.tick + TICKS_PER_DAY, nullptr);
            for (size_t i = ev0; i < w.events.size(); ++i) {
                const Event& e = w.events[i];
                if (e.kind == EK_CARAVAN_DELAYED) {
                    ++delays; ++by[e.subkind < CH_COUNT ? e.subkind : 0]; days_total += (size_t)e.payload[0];
                    const EntityId pid = e.actors[3].id;
                    const auto it = arrive_before.find(pid);
                    if (it == arrive_before.end() || e.payload[1] != it->second + e.payload[0] * TICKS_PER_DAY ||
                        w.party(pid).arrive != e.payload[1] || e.payload[0] < 1 || e.payload[0] > 5)
                        ++bad_shift;
                    due[pid] = e.payload[1];
                } else if (e.kind == EK_CARAVAN_LOST && e.subkind) {
                    ++raids;
                    if (e.actors[1].id && id_type(e.actors[1].id) == T_SETTLEMENT && (e.subkind == CH_BANDITS || e.subkind == CH_BEASTS)) ++raid_named;
                    due.erase(e.actors[3].id);
                }
            }
            ev0 = w.events.size();
            // A delayed caravan that changed leg today (trade -> return, return -> idle) landed: not before its due.
            for (auto it = due.begin(); it != due.end();) {
                const Party& p = w.party(it->first);
                const auto ob = order_before.find(it->first);
                const bool landed = ob != order_before.end() && p.order != ob->second && p.depart == w.tick - (w.tick % TICKS_PER_DAY);
                if (landed) {
                    if (p.depart < it->second) ++early; else ++landed_late;
                    it = due.erase(it);
                } else ++it;
            }
        }
        char b[320];
        std::snprintf(b, sizeof b, "%zu delays (weather %zu, war %zu, bandits %zu, beasts %zu), %zu days in all; %zu road raids; "
                      "%zu delayed caravans landed, none early: %zu", delays, by[CH_WEATHER], by[CH_WAR], by[CH_BANDITS], by[CH_BEASTS],
                      days_total, raids, landed_late, early);
        check(delays > 0 && by[CH_WEATHER] > 0, "live.caravans_delayed", b);
        check(bad_shift == 0, "live.arrival_moves_by_the_days", std::to_string(bad_shift) + " bad");
        check(landed_late > 0 && early == 0, "live.delayed_caravans_land_late", b);
        check(raids == raid_named, "live.road_raids_name_a_town", std::to_string(raids) + " raids");
        // Text of one delay (the theme's line).
        off.run_until(end, nullptr);
        check(count_kind(off.world(), EK_CARAVAN_DELAYED) == 0, "live.knobs_zero_no_delay");
        none.run_until(end, nullptr);
        check(none.state_hash(nullptr) != on.state_hash(nullptr), "live.hazards_change_the_world");
    }
    // ---------------------------------------------------------------- [2b] war on the road (dark_age seed 3 is at war in year 2)
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, 3, {}, "../data/config/presets/dark_age.json")) return 2;
        ch.run_until(T0, nullptr);
        join(ch, pick_town(ch.world()));
        const size_t e0 = ch.world().events.size();
        ch.run_until(T0 + 90 * TICKS_PER_DAY, nullptr);
        const World& w = ch.world();
        size_t war = 0, foe_ok = 0;
        for (size_t i = e0; i < w.events.size(); ++i) {
            const Event& e = w.events[i];
            if (e.kind != EK_CARAVAN_DELAYED || e.subkind != CH_WAR) continue;
            ++war;
            const EntityId foe = e.actors[1].id, car = e.actors[3].id;
            if (foe && id_type(foe) == T_FACTION && w.party(car).owner && w.faction(foe).id == foe) ++foe_ok;
        }
        check(war > 0 && war == foe_ok, "war.detours_name_the_enemy", std::to_string(war) + " war detours");
    }
    // ---------------------------------------------------------------- [3] threads
    {
        ThreadPool p6(6);
        Chronicle a(nullptr, 64), b(&p6, 4);
        make_world(a, kSeed, kHigh); make_world(b, kSeed, kHigh);
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        const EntityId sid = pick_town(a.world());
        join(a, sid); join(b, sid);
        a.run_until(T0 + 40 * TICKS_PER_DAY, nullptr); b.run_until(T0 + 40 * TICKS_PER_DAY, nullptr);
        check(a.state_hash(nullptr) == b.state_hash(nullptr) && count_kind(a.world(), EK_CARAVAN_DELAYED) > 0, "threads.one_equals_six",
              hex(a.state_hash(nullptr)) + ", " + std::to_string(count_kind(a.world(), EK_CARAVAN_DELAYED)) + " delays");
    }
    // ---------------------------------------------------------------- [4] save/load and delta
    {
        Chronicle ch(nullptr, 64);
        make_world(ch, kSeed);
        ch.run_until(T0, nullptr);
        join(ch, pick_town(ch.world()));
        ch.run_until(T0 + 20 * TICKS_PER_DAY, nullptr);
        std::vector<u8> base = ch.save_bytes();
        ch.run_until(T0 + 35 * TICKS_PER_DAY + 7 * TICKS_PER_HOUR, nullptr);
        const u64 h = ch.state_hash(nullptr);
        std::vector<u8> snap = ch.save_bytes();
        Chronicle re(nullptr, 64); std::string err;
        check(re.load_bytes(snap, kSchema, err) && re.state_hash(nullptr) == h, "save.round_trip", err);
        const Tick end = T0 + 80 * TICKS_PER_DAY;
        const size_t d0 = count_kind(ch.world(), EK_CARAVAN_DELAYED);
        ch.run_until(end, nullptr); re.run_until(end, nullptr);
        check(ch.state_hash(nullptr) == re.state_hash(nullptr) && count_kind(ch.world(), EK_CARAVAN_DELAYED) > d0, "save.continues_identically",
              hex(ch.state_hash(nullptr)));
        Chronicle b0(nullptr, 64), cur(nullptr, 64);
        check(b0.load_bytes(base, kSchema, err) && cur.load_bytes(snap, kSchema, err), "delta.load", err);
        std::vector<u8> d = cur.encode_delta(b0);
        check(b0.apply_delta(d, err) && b0.state_hash(nullptr) == cur.state_hash(nullptr), "delta.round_trip", err);
    }
    // ---------------------------------------------------------------- [5] the player leaves
    {
        Chronicle ch(nullptr, 64);
        make_world(ch, kSeed, kHigh);
        ch.run_until(T0, nullptr);
        join(ch, pick_town(ch.world()));
        ch.run_until(T0 + 10 * TICKS_PER_DAY, nullptr);
        ch.player_leave(0, 1, ch.world().tick + 1);
        ch.run_until(ch.world().tick + 2, nullptr);
        const Tick left = ch.world().tick;
        check(!ch.world().live_player(), "leave.no_live_player");
        ch.run_until(left + 30 * TICKS_PER_DAY, nullptr);
        check(count_kind(ch.world(), EK_CARAVAN_DELAYED, left) == 0 && count_kind(ch.world(), EK_CARAVAN_DELAYED) > 0, "leave.no_delay_after_leave");
    }
    // ---------------------------------------------------------------- [6] a bandit road turns the carts away
    {
        struct Year { size_t to_town = 0, elsewhere = 0; double dear = 0, stock = 0; };
        auto year = [&](u64 seed, const Sets& sets, EntityId& town, bool outlaws) {
            Year y;
            Chronicle ch(nullptr, 64);
            Sets all = sets; all.push_back({"economy.model", "\"living\""}); all.push_back({"politics.model", "\"living\""});
            make_world(ch, seed, all);
            ch.run_until(T0, nullptr);
            join(ch, pick_town(ch.world()));
            World& w = const_cast<World&>(ch.world());
            if (!town) {                                               // the town most carts are bound for now
                std::map<EntityId, size_t> n;
                for (auto& p : w.parties) if (p.kind == PK_CARAVAN && p.order == PO_TRADE) ++n[p.goal];
                size_t best = 0;
                for (auto& [id, k] : n) if (k > best) { best = k; town = id; }
            }
            std::map<EntityId, Tick> seen;
            for (int d = 0; d < 360; ++d) {
                if (outlaws) w.settlement(town).safety = FX_ONE * 15 / 100;
                ch.run_until(w.tick + TICKS_PER_DAY, nullptr);
                for (auto& p : w.parties) {
                    if (p.kind != PK_CARAVAN || p.order != PO_TRADE || seen[p.id] == p.depart) continue;
                    seen[p.id] = p.depart;
                    const auto& r = w.routes[id_index(p.home)];
                    if (std::find(r.begin(), r.end(), (u32)id_index(town)) == r.end()) continue;
                    ++(p.goal == town ? y.to_town : y.elsewhere);
                }
                const Settlement& s = w.settlement(town);
                for (int g = 0; g < NUM_GOODS; ++g) y.dear += (double)s.price_smoothed[g] / (double)kGoodBase[g] / (NUM_GOODS * 360);
            }
            return y;
        };
        size_t turned = 0, fewer = 0, dearer = 0, worlds = 0, bold = 0;
        for (u64 seed : {3ull, 5ull, 11ull, 12ull}) {
            EntityId town = 0;
            const Year calm = year(seed, {}, town, false), held = year(seed, {}, town, true);
            const Sets fearless = {{"economy.caravan_raid_rate", "0"}};
            const Year f0 = year(seed, fearless, town, false), f1 = year(seed, fearless, town, true);
            std::printf("  seed %llu: carts to the town %zu -> %zu, elsewhere %zu -> %zu, its prices %.2f -> %.2f; without fear %zu -> %zu\n",
                        (unsigned long long)seed, calm.to_town, held.to_town, calm.elsewhere, held.elsewhere, calm.dear, held.dear, f0.to_town, f1.to_town);
            ++worlds;
            if (held.to_town * 2 < calm.to_town) ++fewer;
            if (held.elsewhere > calm.elsewhere) ++turned;
            if (held.dear > calm.dear) ++dearer;
            if (f1.to_town * 2 >= f0.to_town) ++bold;
        }
        check(fewer == worlds, "outlaws.town_served_less", std::to_string(fewer) + " of " + std::to_string(worlds));
        check(turned >= worlds - 1, "outlaws.carts_go_elsewhere", std::to_string(turned));
        check(dearer >= worlds - 1, "outlaws.town_pays_more", std::to_string(dearer));
        check(bold == worlds, "outlaws.planted_fearless_carters_do_not_turn", std::to_string(bold));
    }
    std::printf("caravan_delay: %s (%d failure%s)\n", g_fails ? "FAIL" : "ok", g_fails, g_fails == 1 ? "" : "s");
    return g_fails ? 1 : 0;
}
