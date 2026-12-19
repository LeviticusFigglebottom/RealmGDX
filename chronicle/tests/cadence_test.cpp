// Live politics cadence (§20.9): staged world knobs time.live_politics_days, politics.live_war_boost,
// politics.live_peace_boost, politics.army_speed and politics.siege_rate act only while a player slot is joined.
//   [1] neutral: the knobs set to their defaults give the no-knob world bit for bit (KNOB omits them), before and
//       after a join; a world with the knobs set but no player is the no-knob world in every chunk but KNOB;
//   [2] history: with the knobs set, every chunk but KNOB at the join tick equals the no-knob world's;
//   [3] reach: a player joins a realm's capital; over the next 3 and 10 game days we count war declarations,
//       peace treaties, sieges and captures (all, and those of the player's realm or its route neighbours)
//       with the defaults and with the live set, over several seeds; the live set must bring at least one new
//       war or peace near the player within 10 days in some seed;
//   [4] army speed / siege rate: a host in the field marches farther per hour with politics.army_speed;
//   [5] save/load with the knobs set and a player joined: round trip and the run continues bit-identically.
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
using Sets = std::vector<std::pair<std::string, std::string>>;

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string hex(u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return b; }
bool make_world(Chronicle& ch, u64 seed, const Sets& sets = {}) {
    Knobs k; std::string err;
    if (!k.load(kSchema, kPreset, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
// Every chunk hash but KNOB (the knob table differs by design when a staged knob is set).
std::vector<u64> chunks_but_knob(const Chronicle& ch) {
    std::vector<ChunkHash> v;
    ch.state_hash(&v);
    std::vector<u64> out;
    for (auto& c : v) if (std::string(c.tag) != "KNOB") out.push_back(c.hash);
    return out;
}
// The living realm with the most route neighbours (ties: lowest id), or 0.
std::vector<EntityId> neighbours(const World& w, const Faction& f) {
    std::vector<EntityId> out;
    for (EntityId s : f.settlements)
        for (u32 j : w.routes[id_index(s)]) {
            EntityId o = w.settlements[j].owner;
            if (o && o != f.id && (w.faction(o).flags & FF_ALIVE)) out.push_back(o);
        }
    std::sort(out.begin(), out.end()); out.erase(std::unique(out.begin(), out.end()), out.end());
    return out;
}
EntityId pick_realm(const World& w) {
    EntityId best = 0; size_t bn = 0;
    for (auto& f : w.factions) {
        if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !f.capital || !f.leader) continue;
        size_t n = neighbours(w, f).size();
        if (!best || n > bn) { best = f.id; bn = n; }
    }
    return best;
}
EntityId join(Chronicle& ch, EntityId sid) {
    ch.player_join(0, sid, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
struct Tally { int war = 0, peace = 0, siege_won = 0, battle = 0, raised = 0; int war_near = 0, peace_near = 0, siege_near = 0; };
bool involves(const Event& e, const std::vector<EntityId>& near) {
    for (auto& a : e.actors) if (a.id && std::binary_search(near.begin(), near.end(), a.id)) return true;
    return false;
}
Tally tally(const World& w, Tick from, Tick to, const std::vector<EntityId>& near) {
    Tally t;
    for (auto& e : w.events) {
        if (e.tick <= from || e.tick > to) continue;
        bool n = involves(e, near);
        if (e.kind == EK_WAR_DECLARED) { ++t.war; if (n) ++t.war_near; }
        else if (e.kind == EK_PEACE) { ++t.peace; if (n) ++t.peace_near; }
        else if (e.kind == EK_SETTLEMENT_CAPTURED) { ++t.siege_won; if (n) ++t.siege_near; }
        else if (e.kind == EK_BATTLE) ++t.battle;
        else if (e.kind == EK_ARMY_RAISED) ++t.raised;
    }
    return t;
}
std::string show(const Tally& t) {
    char b[200];
    std::snprintf(b, sizeof b, "wars %d (near %d), peace %d (near %d), captures %d (near %d), battles %d, levies %d",
                  t.war, t.war_near, t.peace, t.peace_near, t.siege_won, t.siege_near, t.battle, t.raised);
    return b;
}
const Sets kDefaults = {{"time.live_politics_days", "30"}, {"politics.live_war_boost", "1.0"},
                        {"politics.army_speed", "1.0"}, {"politics.siege_rate", "1.0"}};
// The proposed live set (game/core/game_session.gd LIVE_CADENCE_KNOBS mirrors it).
// Hosts already march 600 m per game hour (160 voxels a tick), a town or two per real half hour, so the live set keeps
// politics.army_speed at 1 (faster hosts can step past the 1 km meeting radius); sieges (at least 10 days) are the
// slow part.
const Sets kLive = {{"time.live_politics_days", "1"}, {"politics.live_war_boost", "300.0"}, {"politics.live_peace_boost", "60.0"},
                    {"politics.siege_rate", "8.0"}};
const Sets kLive3 = {{"time.live_politics_days", "3"}, {"politics.live_war_boost", "6.0"},
                     {"politics.army_speed", "4.0"}, {"politics.siege_rate", "4.0"}};
} // namespace

int main() {
    const Tick T0 = 2 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR;   // mid-month, mid-morning
    const u64 kSeed = 3;
    // ---------------------------------------------------------------- [1] neutral at defaults
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        if (!make_world(a, kSeed) || !make_world(b, kSeed, kDefaults)) return 2;
        check(a.world().knob_text == b.world().knob_text, "neutral.knob_text_omits_defaults");
        check(a.world().knob_text.find("live_politics_days") == std::string::npos, "neutral.no_knob_line");
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        const EntityId sid = a.world().faction(pick_realm(a.world())).capital;
        join(a, sid); join(b, sid);
        a.run_until(T0 + 10 * TICKS_PER_DAY, nullptr); b.run_until(T0 + 10 * TICKS_PER_DAY, nullptr);
        check(a.state_hash(nullptr) == b.state_hash(nullptr), "neutral.defaults_equal_no_knob_joined", hex(a.state_hash(nullptr)));
        // No player: the live set changes nothing but the KNOB line.
        Chronicle c(nullptr, 64), d(nullptr, 64);
        make_world(c, kSeed); make_world(d, kSeed, kLive3);
        check(d.world().knob_text.find("time.live_politics_days=3") != std::string::npos && d.world().P.live_pol_days == 3,
              "neutral.set_knob_in_knob_text");
        c.run_until(T0 + 40 * TICKS_PER_DAY, nullptr); d.run_until(T0 + 40 * TICKS_PER_DAY, nullptr);
        check(chunks_but_knob(c) == chunks_but_knob(d) && c.state_hash(nullptr) != d.state_hash(nullptr), "neutral.no_player_same_world");
    }
    // ---------------------------------------------------------------- [2] history before join
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        make_world(a, kSeed); make_world(b, kSeed, kLive);
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        check(chunks_but_knob(a) == chunks_but_knob(b), "history.same_at_join_tick");
        const EntityId sid = a.world().faction(pick_realm(a.world())).capital;
        join(a, sid); join(b, sid);
        check(chunks_but_knob(a) == chunks_but_knob(b), "history.same_right_after_join");
    }
    // ---------------------------------------------------------------- [3] reach
    {
        struct Row { const char* label; Sets sets; Tally d3, d10; int seeds3 = 0, seeds10 = 0; std::string list; };
        std::vector<Row> rows = {{"defaults", {}, {}, {}}, {"N3_war6", kLive3, {}, {}}, {"live_N1", kLive, {}, {}}};
        const u64 kSeeds = 16;
        for (u64 s = 1; s <= kSeeds; ++s) {
            for (Row& row : rows) {
                Chronicle a(nullptr, 64);
                make_world(a, s, row.sets);
                a.run_until(T0, nullptr);
                const EntityId fid = pick_realm(a.world());
                if (!fid) continue;
                std::vector<EntityId> near = neighbours(a.world(), a.world().faction(fid));
                near.push_back(fid); std::sort(near.begin(), near.end());
                join(a, a.world().faction(fid).capital);
                auto add = [](Tally& x, const Tally& y) {
                    x.war += y.war; x.peace += y.peace; x.siege_won += y.siege_won; x.battle += y.battle; x.raised += y.raised;
                    x.war_near += y.war_near; x.peace_near += y.peace_near; x.siege_near += y.siege_near;
                };
                a.run_until(T0 + 3 * TICKS_PER_DAY, nullptr);
                const Tally t3 = tally(a.world(), T0, T0 + 3 * TICKS_PER_DAY, near);
                a.run_until(T0 + 10 * TICKS_PER_DAY, nullptr);
                const Tally t10 = tally(a.world(), T0, T0 + 10 * TICKS_PER_DAY, near);
                add(row.d3, t3); add(row.d10, t10);
                if (t3.war_near + t3.peace_near) ++row.seeds3;
                if (t10.war_near + t10.peace_near) ++row.seeds10;
                for (auto& ev : a.world().events)
                    if (ev.tick > T0 && (ev.kind == EK_WAR_DECLARED || ev.kind == EK_PEACE) && involves(ev, near)) {
                        char buf[96];
                        std::snprintf(buf, sizeof buf, " s%llu d%lld %s;", (unsigned long long)s,
                                      (long long)((ev.tick - T0) / TICKS_PER_DAY), ev.kind == EK_WAR_DECLARED ? "war" : "peace");
                        row.list += buf;
                    }
            }
        }
        for (Row& row : rows) {
            std::printf("INFO [reach.%s.3_days] %s; seeds with war/peace near the player: %d/%llu\n", row.label, show(row.d3).c_str(), row.seeds3, (unsigned long long)kSeeds);
            std::printf("INFO [reach.%s.10_days] %s; seeds with war/peace near the player: %d/%llu\n", row.label, show(row.d10).c_str(), row.seeds10, (unsigned long long)kSeeds);
            std::printf("INFO [reach.%s.near_events]%s\n", row.label, row.list.c_str());
        }
        check(rows[2].seeds3 > 0, "reach.live_war_or_peace_near_player_in_3_days", std::to_string(rows[2].seeds3) + " seeds");
        check(rows[1].seeds10 > 0, "reach.N3_war_or_peace_near_player_in_10_days", std::to_string(rows[1].seeds10) + " seeds");
        check(rows[2].seeds10 > rows[0].seeds10 && rows[2].d10.war + rows[2].d10.peace > rows[0].d10.war + rows[0].d10.peace, "reach.live_more_than_defaults",
              std::to_string(rows[0].seeds10) + " -> " + std::to_string(rows[2].seeds10) + " seeds in 10 days");
    }
    // ---------------------------------------------------------------- [4] army speed
    {
        // Twins with the live set, one also with politics.army_speed 4: identical until a host first marches; the
        // first hour a host moves, the fast twin's host covers up to 4x the ground (less when it reaches its goal).
        const Sets& slow = kLive;
        Sets fast = kLive;
        fast.push_back({"politics.army_speed", "4.0"});
        bool done = false;
        for (u64 s = 1; s <= 16 && !done; ++s) {
            Chronicle a(nullptr, 64), b(nullptr, 64);
            make_world(a, s, slow); make_world(b, s, fast);
            a.run_until(T0, nullptr); b.run_until(T0, nullptr);
            const EntityId sid = a.world().faction(pick_realm(a.world())).capital;
            join(a, sid); join(b, sid);
            const World& wa = a.world();
            const World& wb = b.world();
            for (Tick t = (wa.tick / TICKS_PER_HOUR + 1) * TICKS_PER_HOUR; t <= T0 + 30 * TICKS_PER_DAY && !done; t += TICKS_PER_HOUR) {
                const bool armed = !wa.live_armies.empty() && wa.live_armies == wb.live_armies;
                EntityId h = armed ? wa.live_armies[0] : 0;
                const i32 ax = h ? wa.party(h).x : 0, az = h ? wa.party(h).z : 0, bx = h ? wb.party(h).x : 0, bz = h ? wb.party(h).z : 0;
                a.run_until(t, nullptr); b.run_until(t, nullptr);
                if (!h || ax != bx || az != bz || !(wa.party(h).flags & PTF_ALIVE) || !(wb.party(h).flags & PTF_ALIVE)) continue;
                const i64 da = std::abs((i64)wa.party(h).x - ax) + std::abs((i64)wa.party(h).z - az);
                const i64 db = std::abs((i64)wb.party(h).x - bx) + std::abs((i64)wb.party(h).z - bz);
                if (da == 0) continue;
                check(db >= 2 * da, "army.speed_after_join", "seed " + std::to_string(s) + " day " + std::to_string((t - T0) / TICKS_PER_DAY) +
                      ": " + std::to_string(da) + " -> " + std::to_string(db) + " map units in one hour");
                done = true;
            }
        }
        if (!done) std::printf("INFO [army.speed_after_join] no marching host found (not checked)\n");
    }
    // ---------------------------------------------------------------- [5] save/load
    {
        Chronicle a(nullptr, 64);
        make_world(a, kSeed, kLive3);
        a.run_until(T0, nullptr);
        join(a, a.world().faction(pick_realm(a.world())).capital);
        a.run_until(T0 + 4 * TICKS_PER_DAY + 7 * TICKS_PER_HOUR, nullptr);
        std::vector<u8> snap = a.save_bytes();
        Chronicle r(nullptr, 64); std::string err;
        const bool ok = r.load_bytes(snap, kSchema, err);
        check(ok && r.state_hash(nullptr) == a.state_hash(nullptr) && r.world().P.live_pol_days == 3 &&
              r.world().P.live_war_boost == fx_from_int(6) && r.world().P.army_speed == fx_from_int(4), "save.round_trip_knobs", err);
        a.run_until(T0 + 15 * TICKS_PER_DAY, nullptr); r.run_until(T0 + 15 * TICKS_PER_DAY, nullptr);
        check(a.state_hash(nullptr) == r.state_hash(nullptr), "save.continues_identically", hex(a.state_hash(nullptr)));
    }
    std::printf("cadence: %d failure(s)\n", g_fails);
    return g_fails ? 1 : 0;
}
