// The host's own sky on the roads (cloud WE, SIM_CONTRACT §20.18, OP_ROAD_WEATHER): where the players are, caravans and
// hosts meet the weather the player sees, not the season's dice.
//   [1] untold = as before; told in a world without a player: no town, caravan or event differs;
//   [2] a shut pass: no caravan sets out over it or lands from over it, the ones on the road wait and say why, and a
//       town that lives behind it runs dear by the economy's own price rule; the same weeks with the way open do not;
//   [3] mud: caravans in the region are late by mud and never by the season's dice; a dry road delays none;
//   [4] a host in deep snow marches slower;
//   [5] save/load and delta with the weather known, one worker = six, forgetting it is the old world's shape again;
//   [6] nonsense is refused, and so is a player's own command;
//   [7] every cause a caravan can be late by has its own words, and so has every late caravan of a told world.
#include <algorithm>
#include <cstdio>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include "theme.h"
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
// War and brigands off: only the weather holds a caravan here.
const Sets kOnlyWeather = {{"economy.caravan_war_delay", "0"}, {"economy.caravan_raid_rate", "0"}};
bool make_world(Chronicle& ch, u64 seed, const Sets& sets = kOnlyWeather, const std::string& preset = kPreset) {
    Knobs k; std::string err;
    if (!k.load(kSchema, preset, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
void join(Chronicle& ch, EntityId sid) {
    ch.player_join(0, sid, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 3, nullptr);
}
void tell(Chronicle& ch, i64 known, i64 pass, i64 why, i64 cart, i64 host, u8 slot = SLOT_HOST_SYSTEM) {
    JournalEntry e;
    e.arrival = ch.world().tick + 1; e.kind = JK_COMMAND; e.slot = slot;
    e.payload[0] = OP_ROAD_WEATHER; e.payload[2] = known; e.payload[3] = pass | why << 8 | cart << 16 | host << 32;
    ch.submit(e);
    ch.run_until(ch.world().tick + 3, nullptr);
}
u64 chunk(const Chronicle& ch, const char* tag) {
    std::vector<ChunkHash> v; ch.state_hash(&v);
    for (auto& c : v) if (std::string(c.tag) == tag) return c.hash;
    return 0;
}
i64 caravan_far(i32 x0, i32 z0, i32 x1, i32 z1) {
    const i64 dx = (i64)x1 - x0, dz = (i64)z1 - z0;
    return (i64)isqrt_u64((u64)(dx * dx + dz * dz));
}
std::string num(double v) { char b[32]; std::snprintf(b, sizeof b, "%.3f", v); return b; }
bool crosses(const World& w, const Party& p) {
    const Settlement &h = w.settlement(p.home), &g = w.settlement(p.goal);
    return w.over_mountain(h.x, h.z, g.x, g.z);
}
// The town whose ways lie most over mountains (at least half of them) and a good start for a player: itself.
EntityId behind(const World& w, double& share) {
    EntityId best = 0; share = 0;
    for (auto& s : w.settlements) {
        const auto& rt = w.routes[id_index(s.id)];
        if (rt.size() < 2 || !s.population) continue;
        size_t n = 0;
        for (u32 j : rt) if (w.over_mountain(s.x, s.z, w.settlements[j].x, w.settlements[j].z)) ++n;
        const double sh = (double)n / (double)rt.size();
        if (sh > share) { share = sh; best = s.id; }
    }
    return best;
}
} // namespace

int main() {
    const Tick T0 = 2 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR;
    // The seed whose map has the town most cut off by mountains.
    u64 seed = 0; double share = 0; EntityId town = 0;
    for (u64 s = 1; s <= 12; ++s) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, s)) return 2;
        double sh = 0; const EntityId t = behind(ch.world(), sh);
        size_t edges = 0, high = 0;
        for (auto& a : ch.world().settlements) for (u32 j : ch.world().routes[id_index(a.id)]) {
            ++edges; if (ch.world().over_mountain(a.x, a.z, ch.world().settlements[j].x, ch.world().settlements[j].z)) ++high;
        }
        std::printf("seed %llu: %zu of %zu ways over a mountain; the most cut-off town %.2f\n", (unsigned long long)s, high, edges, sh);
        if (sh > share) { share = sh; seed = s; town = t; }
    }
    check(town != 0 && share >= 0.5, "map.a_town_behind_mountains", "seed " + std::to_string(seed) + ", " + num(share) + " of its ways");
    if (!town) return 1;
    // ---------------------------------------------------------------- [1]
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        make_world(a, seed); make_world(b, seed);
        a.run_until(T0 + 3, nullptr); b.run_until(T0, nullptr);
        tell(b, 1, RP_SHUT, CH_SNOW, 4000, 4000);
        check(b.world().road_weather.known && chunk(b, "RWTH") && !chunk(a, "RWTH"), "untold.no_chunk");
        a.run_until(T0 + 90 * TICKS_PER_DAY, nullptr); b.run_until(T0 + 90 * TICKS_PER_DAY, nullptr);
        bool same = true;
        for (const char* t : {"SETL", "PRTY", "EVNT", "PERS", "FCTN", "SITU"}) same = same && chunk(a, t) == chunk(b, t);
        check(same, "no_player.nothing_changes");
    }
    // ---------------------------------------------------------------- [2]
    {
        Chronicle open(nullptr, 64), shut(nullptr, 64);
        make_world(open, seed); make_world(shut, seed);
        open.run_until(T0, nullptr); shut.run_until(T0, nullptr);
        join(open, town); join(shut, town);
        tell(open, 1, RP_OPEN, CH_SNOW, 0, 0); tell(shut, 1, RP_SHUT, CH_SNOW, 0, 0);
        const World &w = shut.world(), &o = open.world();
        const Tick t0 = w.tick;
        size_t ev0 = w.events.size(), waits = 0, dice = 0, set_out = 0, set_out_open = 0;
        double dear_open = 0, dear_shut = 0; int days = 0;
        auto need = [&](const World& x) {       // the town's price over a fair one, over the goods it has to buy
            double v = 0;
            for (int g = 0; g < NUM_GOODS; ++g) v += (double)x.settlement(town).price[g] / (double)kGoodBase[g];
            return v / (double)NUM_GOODS;
        };
        for (int d = 0; d < 90; ++d) {
            std::vector<u8> before(w.parties.size()), before_o(o.parties.size());
            for (size_t i = 0; i < w.parties.size(); ++i) before[i] = w.parties[i].order;
            for (size_t i = 0; i < o.parties.size(); ++i) before_o[i] = o.parties[i].order;
            shut.run_until(w.tick + TICKS_PER_DAY, nullptr); open.run_until(o.tick + TICKS_PER_DAY, nullptr);
            auto news = [&](const World& x, const std::vector<u8>& b, size_t& out) {
                for (size_t i = 0; i < b.size(); ++i) {
                    const Party& p = x.parties[i];
                    if (p.kind != PK_CARAVAN || !(p.flags & PTF_ALIVE)) continue;
                    const Settlement& h = x.settlement(p.home);
                    if (!x.road_weather_at(h.x, h.z)) continue;
                    if (b[i] == PO_IDLE && p.order == PO_TRADE && crosses(x, p)) ++out;
                }
            };
            news(w, before, set_out); news(o, before_o, set_out_open);
            if (d >= 45) { dear_open += need(o); dear_shut += need(w); ++days; }
        }
        for (size_t i = ev0; i < w.events.size(); ++i) {
            const Event& e = w.events[i];
            if (e.kind != EK_CARAVAN_DELAYED) continue;
            if (e.subkind == CH_PASS_SHUT) ++waits;
            const Settlement& n = w.settlement(e.place);
            if (e.subkind == CH_WEATHER && w.road_weather_at(n.x, n.z)) ++dice;
        }
        dear_open /= days; dear_shut /= days;
        check(set_out == 0 && set_out_open > 0, "shut.no_caravan_sets_out_over_it", std::to_string(set_out) + " against " + std::to_string(set_out_open) + " with it open");
        check(dice <= 2, "shut.no_dice_under_the_players_sky", std::to_string(dice) + " by the season's dice near by");
        check(dear_shut > dear_open * 1.03, "shut.the_town_behind_it_runs_dear", num(dear_shut) + " times a fair price against " + num(dear_open));
        std::printf("      %zu waits at the pass in %lld days\n", waits, (long long)((w.tick - t0) / TICKS_PER_DAY));
        // A caravan that was on the way when the snow shut it: it waits, and lands after the pass opens.
        Chronicle late(nullptr, 64);
        make_world(late, seed); late.run_until(T0, nullptr); join(late, town);
        const World& l = late.world();
        tell(late, 1, RP_OPEN, CH_SNOW, 0, 0);
        EntityId car = 0;
        for (int d = 0; d < 120 && !car; ++d) {
            late.run_until((l.tick / TICKS_PER_DAY + 1) * TICKS_PER_DAY + 60, nullptr);
            for (EntityId pid : l.live_caravans) {
                const Party& p = l.party(pid);
                if (p.order == PO_TRADE && p.depart / TICKS_PER_DAY == l.tick / TICKS_PER_DAY && l.road_weather_at(p.x, p.z) && crosses(l, p)) { car = pid; break; }
            }
        }
        check(car != 0, "late.a_caravan_sets_out");
        if (car) {
            tell(late, 1, RP_SHUT, CH_SNOW, 0, 0);
            const u8 ord = l.party(car).order;
            const size_t e0 = l.events.size();
            const Tick shut_at = l.tick;
            late.run_until(shut_at + 20 * TICKS_PER_DAY, nullptr);
            size_t told = 0; i64 told_days = 0;
            for (size_t i = e0; i < l.events.size(); ++i)
                if (l.events[i].kind == EK_CARAVAN_DELAYED && l.events[i].actors[3].id == car && l.events[i].subkind == CH_PASS_SHUT) { ++told; told_days += l.events[i].payload[0]; }
            check(l.party(car).order == ord && l.party(car).arrive > l.tick, "late.it_waits_while_shut");
            check(told >= 5 && told <= 8 && told_days >= 18, "late.it_says_why_and_not_every_day", std::to_string(told) + " words, " + std::to_string(told_days) + " days");
            tell(late, 1, RP_OPEN, CH_SNOW, 0, 0);
            late.run_until(l.tick + 7 * TICKS_PER_DAY, nullptr);
            check(l.party(car).order != ord, "late.it_lands_when_the_pass_opens");
        }
    }
    // ---------------------------------------------------------------- [3]
    {
        size_t by_mud = 0, by_dice = 0, dry = 0;
        for (int wet = 0; wet < 2; ++wet) {
            Chronicle ch(nullptr, 64);
            make_world(ch, seed); ch.run_until(T0, nullptr); join(ch, town);
            tell(ch, 1, RP_OPEN, CH_MUD, wet ? 3000 : 0, 0);
            const World& w = ch.world();
            const size_t e0 = w.events.size();
            ch.run_until(w.tick + 120 * TICKS_PER_DAY, nullptr);
            for (size_t i = e0; i < w.events.size(); ++i) {
                const Event& e = w.events[i];
                if (e.kind != EK_CARAVAN_DELAYED) continue;
                if (e.subkind == CH_MUD) ++(wet ? by_mud : dry);
                const Settlement& n = w.settlement(e.place);
                if (e.subkind == CH_WEATHER && w.road_weather_at(n.x, n.z)) ++by_dice;
            }
        }
        check(by_mud > 0 && dry == 0, "mud.holds_them_and_a_dry_road_does_not", std::to_string(by_mud) + " by mud, " + std::to_string(dry) + " on a dry road");
        // (a caravan's nearest town may lie over the region's edge from it: a few of those are the dice's by right)
        check(by_dice <= by_mud / 4 + 2, "mud.the_dice_are_out", std::to_string(by_dice));
    }
    // ---------------------------------------------------------------- [4] a host marches
    {
        i64 way[2] = {0, 0};
        for (int deep = 0; deep < 2; ++deep) {
            Chronicle ch(nullptr, 64);
            if (!make_world(ch, 3, {}, "../data/config/presets/dark_age.json")) return 2;
            const World& w = ch.world();
            ch.run_until(T0, nullptr);
            // The player joins at the goal of the first host on the march.
            EntityId army = 0;
            for (int h = 0; h < 24 * 1500 && !army; ++h) {
                ch.run_until((w.tick / 60 + 1) * 60 + 1, nullptr);
                for (EntityId a : w.live_armies) {
                    const Party& p = w.party(a);
                    if (!p.goal) continue;
                    const Settlement& g = w.settlement(p.goal);
                    if (caravan_far(p.x, p.z, g.x, g.z) > 24000 && p.x != w.settlement(p.home).x) { army = a; break; }
                }
            }
            if (!army) { std::printf("      (no host marched)\n"); break; }
            join(ch, w.settlement(w.party(army).home).id);
            tell(ch, 1, RP_OPEN, CH_SNOW, 0, deep ? 5000 : 0);
            const i32 x = w.party(army).x, z = w.party(army).z;
            check(w.road_weather_at(x, z), "host.in_the_players_country", std::to_string(w.slots.size()) + " slots, known " + std::to_string(w.road_weather.known) + ", province " + std::to_string(w.map.province_at(x, z)));
            ch.run_until(w.tick + 2 * 60, nullptr);
            way[deep] = caravan_far(x, z, w.party(army).x, w.party(army).z);
        }
        check(way[0] > 0 && way[1] > way[0] * 4 / 10 && way[1] < way[0] * 6 / 10, "host.half_the_way_in_deep_snow", std::to_string(way[1]) + " voxels against " + std::to_string(way[0]));
    }
    // ---------------------------------------------------------------- [5]
    {
        ThreadPool p6(6);
        Chronicle a(nullptr, 64), b(&p6, 4);
        make_world(a, seed); make_world(b, seed);
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        join(a, town); join(b, town);
        std::vector<u8> base = a.save_bytes();
        tell(a, 1, RP_SHUT, CH_SNOW, 3000, 2000); tell(b, 1, RP_SHUT, CH_SNOW, 3000, 2000);
        a.run_until(T0 + 25 * TICKS_PER_DAY, nullptr); b.run_until(T0 + 25 * TICKS_PER_DAY, nullptr);
        check(a.state_hash(nullptr) == b.state_hash(nullptr), "threads.one_equals_six");
        std::vector<u8> snap = a.save_bytes();
        Chronicle re(nullptr, 64), old(nullptr, 64); std::string err;
        check(re.load_bytes(snap, kSchema, err) && re.state_hash(nullptr) == a.state_hash(nullptr) && re.world().road_weather.pass == RP_SHUT &&
              re.world().road_weather.haul_loss == 3000, "save.kept", err);
        a.run_until(T0 + 60 * TICKS_PER_DAY, nullptr); re.run_until(T0 + 60 * TICKS_PER_DAY, nullptr);
        check(a.state_hash(nullptr) == re.state_hash(nullptr), "save.goes_on_alike");
        check(old.load_bytes(base, kSchema, err) && !old.world().road_weather.known, "save.an_old_save_knows_none", err);
        std::vector<u8> d = a.encode_delta(old);
        check(old.apply_delta(d, err) && old.state_hash(nullptr) == a.state_hash(nullptr) && old.world().road_weather.known, "delta.carries_it", err);
        {   // a save whose bytes no host ever told is refused: `why` indexes an array of hazards
            const RoadWeather good = a.world().road_weather;
            Chronicle bad(nullptr, 64);
            for (int k = 0; k < 4; ++k) {
                RoadWeather r = good;
                if (k == 0) r.why = 200; else if (k == 1) r.pass = RP_COUNT; else if (k == 2) r.haul_loss = 10001; else r.host_loss = 60000;
                a.world_mut().road_weather = r;
                check(!bad.load_bytes(a.save_bytes(), kSchema, err), "save.crafted_refused", std::to_string(k));
            }
            a.world_mut().road_weather = good;
        }
        tell(a, 0, 0, 0, 0, 0);
        check(!a.world().road_weather.known && !chunk(a, "RWTH"), "forgotten.no_chunk");
        d = a.encode_delta(re);
        re.run_until(re.world().tick, nullptr);
        check(re.apply_delta(d, err) && !re.world().road_weather.known, "delta.carries_the_forgetting", err);
    }
    // ---------------------------------------------------------------- [6]
    {
        Chronicle ch(nullptr, 64);
        make_world(ch, seed); ch.run_until(T0, nullptr); join(ch, town);
        tell(ch, 1, RP_COUNT, CH_SNOW, 0, 0); check(!ch.world().road_weather.known, "refused.no_such_pass");
        tell(ch, 1, RP_SHUT, CH_BANDITS, 0, 0); check(!ch.world().road_weather.known, "refused.brigands_are_no_weather");
        tell(ch, 1, RP_SHUT, CH_SNOW, 20000, 0); check(!ch.world().road_weather.known, "refused.more_than_all");
        JournalEntry e;
        e.arrival = ch.world().tick + 1; e.kind = JK_COMMAND; e.slot = 0; e.seq = 1;
        e.payload[0] = OP_ROAD_WEATHER; e.payload[1] = (i64)ch.world().slots[0].person;
        e.ext = {0, 1, (i64)RP_SHUT | (i64)CH_SNOW << 8, 0};
        ch.submit(e); ch.run_until(ch.world().tick + 3, nullptr);
        check(!ch.world().road_weather.known, "refused.from_a_player");
        tell(ch, 1, RP_SHUT, CH_SNOW, 10000, 0); check(ch.world().road_weather.known && ch.world().road_weather.pass == RP_SHUT, "taken.the_same_from_the_host");
    }
    // ---------------------------------------------------------------- [7]
    {
        // The words of every CaravanHazard, in its order. The table once had five of the nine: mud read past its end.
        const std::vector<std::string> words = {"the road", "the weather", "a host at war on the road", "brigands", "beasts",
                                                "mud", "snow", "a storm", "a shut pass"};
        check(words.size() == CH_COUNT, "words.the_test_knows_every_cause");
        auto ends_in = [&](const std::string& text, const Event& e) {
            const std::string want = " by " + (e.subkind < words.size() ? words[e.subkind] : "?") + ": " + std::to_string((long long)e.payload[0]) +
                                     (e.payload[0] == 1 ? " day late" : " days late");
            return text.size() > want.size() && text.compare(text.size() - want.size(), want.size(), want) == 0;
        };
        Chronicle ch(nullptr, 64); make_world(ch, 11); ch.run_until(T0, nullptr);
        for (u16 c = 0; c < CH_COUNT; ++c) {
            Event e; e.kind = EK_CARAVAN_DELAYED; e.subkind = c; e.tick = ch.world().tick; e.payload[0] = 2;
            const std::string text = theme::describe(ch.world(), e);
            check(ends_in(text, e), "words.cause", text);
        }
        // As the game does it: a player in town, the sky told, half days on, every new event put into words.
        join(ch, ch.world().settlements[0].id);
        size_t cursor = ch.world().events.size(), late = 0, wrong = 0, told = 0;
        for (int h = 0; h < 60; ++h) {
            if (h % 6 == 0) {
                const i64 sky[] = {CH_MUD, CH_SNOW, CH_STORM};
                tell(ch, 1, h % 18 == 6 ? RP_SHUT : RP_OPEN, sky[h / 6 % 3], 4000, 3000);
            }
            ch.run_until(ch.world().tick + TICKS_PER_DAY / 2, nullptr);
            for (; cursor < ch.world().events.size(); ++cursor) {
                const Event& e = ch.world().events[cursor];
                const std::string text = theme::describe(ch.world(), e);
                if (e.kind != EK_CARAVAN_DELAYED) continue;
                ++late; if (e.subkind > CH_BEASTS) ++told;
                if (!ends_in(text, e)) ++wrong;
            }
        }
        check(told > 0 && wrong == 0, "words.a_told_month", std::to_string(late) + " late, " + std::to_string(told) + " by the told sky, " +
              std::to_string(wrong) + " in the wrong words");
    }
    std::printf("road_weather: %s (%d failure%s)\n", g_fails ? "FAIL" : "ok", g_fails, g_fails == 1 ? "" : "s");
    return g_fails ? 1 : 0;
}
