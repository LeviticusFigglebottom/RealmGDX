// Relief (§20.21; economy.model=living): a town whose granary burnt is fed from its ruler's other towns, by their own carts.
//   RL1 a burnt granary (nine tenths of the store gone): over the presets bread is back to fair (1.3 of its base) sooner than
//       without relief, in the middle within 45 days, over 180 worlds (thirteen had met it by luck, 2026-12-30). A world counts when its
//       town would be hungry without help; one that help kept from ever being dear counts as day 0, and is left out in the second count
//   RL2 nothing is made and nothing is free: what comes had left another barn, and the ruler paid
//   RL3 carts lost on the road bring nothing, and hunger goes on
//   RL4 a town of nobody's realm, or besieged, is sent nothing
//   RL6 where the realm has nothing it is bought abroad at the full price, never from an enemy
//   RL7 a realm of one town buys as well; and what lies over a crown's reserve is paid out: in a quiet land (Free Cities) no more coin a
//       head after 200 years than after 60, and under 6 (it was 28; PLANTED: without the payments it is)
//   RL5 the same world twice, and across a save with the carts on the road, is the same
//   --plant: the relief is held off by hand; RL1 must fail.
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include <algorithm>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
using namespace chr;
static int g_fail = 0;
static void check(bool ok, const std::string& what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what.c_str()); if (!ok) ++g_fail; }
static bool make(Chronicle& ch, const char* p, u64 seed) {
    std::string err; Knobs k;
    if (!k.load("../data/config/schema.json", std::string("../data/config/presets/") + p + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    ch.create(k, seed);
    return true;
}
static double ratio(const Settlement& s) { return (double)s.price_smoothed[GOOD_STAPLE] / (double)kGoodBase[GOOD_STAPLE]; }
// The largest town of a realm with two towns or more, in peace of siege and with bread at a fair price or under it.
static EntityId home_of(const World& w) {
    EntityId best = 0; u32 pop = 0;
    for (auto& s : w.settlements)
        if (s.owner && !s.besieger && s.population > pop && ratio(s) < 1.2 && w.faction(s.owner).settlements.size() >= 2) { best = s.id; pop = s.population; }
    return best;
}
struct Run { int fair = 999; double peak = 0; long long sent = 0, came = 0; int carts = 0; fxl paid = 0; double day30 = 0; };
static Run burn(const char* p, u64 seed, bool relief, bool rob) {
    Run r;
    Chronicle ch(nullptr, 1u << 30);
    if (!make(ch, p, seed)) return r;
    const Tick t0 = 20 * TICKS_PER_YEAR + 200 * TICKS_PER_DAY;           // autumn
    ch.run_until(t0, nullptr);
    World& w = ch.world_mut();
    const EntityId sid = home_of(w);
    if (!sid) return r;
    w.settlement(sid).stock[GOOD_STAPLE] /= 10; w.settlement(sid).stock[GOOD_FARE] /= 10;
    size_t cur = w.events.size();
    for (int d = 1; d <= 180; ++d) {
        if (!relief) for (auto& q : w.parties) if (q.kind == PK_CARAVAN && (q.flags & PTF_RELIEF)) { q.flags &= ~(u32)PTF_RELIEF; w.settlement(q.home).stock[GOOD_STAPLE] += q.cargo[GOOD_STAPLE]; q.cargo[GOOD_STAPLE] = 0; }
        if (rob) for (auto& q : w.parties) if (q.kind == PK_CARAVAN && (q.flags & PTF_RELIEF)) { for (auto& c : q.cargo) c = 0; q.goal = 0; q.order = PO_IDLE; q.arrive = w.tick; }
        ch.run_until(t0 + d * TICKS_PER_DAY, nullptr);
        for (; cur < w.events.size(); ++cur) {
            const Event& e = w.events[cur];
            if (e.kind != EK_RELIEF || e.place != sid) continue;
            if (e.subkind == RELIEF_SENT) { r.sent += e.payload[0]; ++r.carts; } else r.came += e.payload[0];
        }
        const double x = ratio(w.settlement(sid));
        r.peak = std::max(r.peak, x);
        if (d == 30) r.day30 = x;
        if (r.fair == 999 && r.peak > 1.5 && x <= 1.3) r.fair = d;
    }
    return r;
}
int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    const char* presets[] = {"old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"};
    std::vector<int> with, without, dear; int unsent = 0;
    for (const char* p : presets) for (u64 s = 1; s <= 30; ++s) {
        const Run a = burn(p, s, !plant, false), b = burn(p, s, false, false);
        if (a.peak > 1.5) dear.push_back(a.fair);
        if (b.peak <= 1.5) continue;
        with.push_back(a.peak > 1.5 ? a.fair : 0); without.push_back(b.fair); unsent += a.carts == 0;
        std::printf("  %-20s seed %d: fair again on day %d (without %d); day 30 at %.1f (%.1f); %d carts, %lld sent, %lld came\n", p, (int)s, a.fair, b.fair, a.day30, b.day30, a.carts, a.sent, a.came);
    }
    std::sort(with.begin(), with.end()); std::sort(dear.begin(), dear.end()); std::sort(without.begin(), without.end());
    const int m = with.empty() ? 999 : with[with.size() / 2], m0 = without.empty() ? 0 : without[without.size() / 2];
    const int md = dear.empty() ? 0 : dear[dear.size() / 2];
    check(!with.empty() && m <= 45 && md <= 45 && m < m0, "RL1 fair again on day " + std::to_string(m) + " in the middle (" + std::to_string(md) + " where it was dear at all), day " + std::to_string(m0) + " without; nothing sent in " + std::to_string(unsent) + " of " + std::to_string(with.size()));
    if (plant) { std::printf(g_fail ? "relief: FAILED\n" : "relief: ok\n"); return g_fail ? 1 : 0; }
    {   // RL2 to RL4, on one burnt town that is helped
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "old_empire", 4)) return 1;
        ch.run_until(20 * TICKS_PER_YEAR + 200 * TICKS_PER_DAY, nullptr);
        World& w = ch.world_mut();
        const EntityId sid = home_of(w), owner = w.settlement(sid).owner;
        auto all = [&] { fxl n = 0; for (auto& x : w.settlements) n += x.stock[GOOD_STAPLE]; for (auto& q : w.parties) if (q.flags & PTF_ALIVE) n += q.cargo[GOOD_STAPLE]; return n; };
        auto on_the_road = [&] { EntityId c = 0; for (auto& q : w.parties) if ((q.flags & PTF_RELIEF) && q.goal == sid && !c) c = q.id; return c; };
        w.settlement(sid).stock[GOOD_STAPLE] /= 10;
        const fxl grain0 = all(), purse0 = w.faction(owner).treasury;
        EntityId cart = 0;
        for (Tick k = 0; k < 8 && !cart; ++k) { relief_day(w, w.tick + k * TICKS_PER_DAY); cart = on_the_road(); }
        const fxl load = cart ? w.party(cart).cargo[GOOD_STAPLE] : 0;
        check(cart && load > 0 && all() == grain0 && w.faction(owner).treasury < purse0 && w.settlement(w.party(cart).home).owner == owner,
              "RL2 " + std::to_string(fxl_floor(load)) + " measures left a barn of the realm, none was made; the treasury paid " + std::to_string(fxl_floor(purse0 - w.faction(owner).treasury)));
        // RL4: the same day for a town of nobody's, and for one under siege
        for (auto& q : w.parties) if (q.flags & PTF_RELIEF) { q.flags &= ~(u32)PTF_RELIEF; q.order = PO_IDLE; q.goal = 0; q.arrive = 0; q.cargo[GOOD_STAPLE] = 0; }
        w.settlement(sid).besieger = cart;
        for (Tick k = 0; k < 8; ++k) relief_day(w, w.tick + k * TICKS_PER_DAY);
        const bool besieged_none = !on_the_road();
        w.settlement(sid).besieger = 0; w.settlement(sid).owner = 0;
        for (Tick k = 0; k < 8; ++k) relief_day(w, w.tick + k * TICKS_PER_DAY);
        const bool free_none = !on_the_road();
        w.settlement(sid).owner = owner;
        for (Tick k = 0; k < 8; ++k) relief_day(w, w.tick + k * TICKS_PER_DAY);
        check(besieged_none && free_none && on_the_road(), "RL4 nothing to a town besieged or without a lord; and again when both are over");
    }
    {   // RL6: no town of the realm has any to give: it is bought from a crown at peace, at the full price, and from none at war
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "shattered_provinces", 4)) return 1;
        ch.run_until(20 * TICKS_PER_YEAR + 200 * TICKS_PER_DAY, nullptr);
        World& w = ch.world_mut();
        const EntityId sid = home_of(w), owner = w.settlement(sid).owner;
        for (EntityId x : w.faction(owner).settlements) w.settlement(x).stock[GOOD_STAPLE] /= 10;
        w.faction(owner).treasury = fxl_from_int(100000);
        std::vector<fxl> purse; for (auto& f : w.factions) purse.push_back(f.treasury);
        const size_t e0 = w.events.size();
        relief_day(w, w.tick); relief_day(w, w.tick + TICKS_PER_DAY);
        EntityId cart = 0; for (auto& q : w.parties) if ((q.flags & PTF_RELIEF) && q.goal == sid && !cart) cart = q.id;
        const EntityId seller = cart ? w.settlement(w.party(cart).home).owner : 0;
        bool to_enemy = false; for (size_t e = e0; e < w.events.size(); ++e) if (w.events[e].kind == EK_RELIEF) to_enemy |= w.at_war(owner, w.settlement(w.events[e].actors[1].id).owner);
        const fxl gain = seller ? w.faction(seller).treasury - purse[(size_t)id_index(seller)] : 0;
        const fxl full = cart ? fxl_mul(w.party(cart).cargo[GOOD_STAPLE], fx_max(1, w.settlement(w.party(cart).home).price_smoothed[GOOD_STAPLE])) : 0;
        check(cart && seller != owner && !to_enemy && (!seller || gain >= full), "RL6 with nothing in the realm, " + std::to_string(cart ? fxl_floor(w.party(cart).cargo[GOOD_STAPLE]) : 0) + " measures are bought abroad, and their crown has " + std::to_string(fxl_floor(gain)) + " for them");
    }
    {   // RL7: the lone town, and the coin over two centuries
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "free_cities", 2)) return 1;
        ch.run_until(20 * TICKS_PER_YEAR + 200 * TICKS_PER_DAY, nullptr);
        World& w = ch.world_mut();
        EntityId lone = 0, fid = 0, cart = 0;
        for (auto& f : w.factions) if (!lone && (f.flags & FF_ALIVE) && f.leader && f.settlements.size() > 1 && !w.settlement(f.capital).besieger) { fid = f.id; lone = f.capital; }
        for (auto& f : w.factions) if ((f.flags & FF_ALIVE) && f.id != fid) { while (w.faction(fid).settlements.size() > 1) { const auto own = w.faction(fid).settlements; w.set_settlement_owner(own[0] == lone ? own[1] : own[0], f.id, 0); } break; }
        w.settlement(lone).stock[GOOD_STAPLE] = 0;
        w.faction(fid).treasury = fxl_from_int(100000);
        for (Tick k = 0; k < 4 && !cart; ++k) { relief_day(w, w.tick + k * TICKS_PER_DAY); for (auto& q : w.parties) if ((q.flags & PTF_RELIEF) && q.goal == lone) cart = q.id; }
        const bool bought = lone && w.faction(fid).settlements.size() == 1 && cart && w.settlement(w.party(cart).home).owner != fid;
        auto a_head = [](const World& x) { double c = 0, n = 0; for (auto& f : x.factions) if (f.flags & FF_ALIVE) c += (double)f.treasury / FX_ONE; for (auto& s : x.settlements) n += s.population; return c / n; };
        double at60 = 0, at200 = 0, kept = 0;
        for (u64 s = 1; s <= 4; ++s) {
            Chronicle c(nullptr, 1u << 30);
            if (!make(c, "free_cities", s)) return 1;
            c.run_until(60 * TICKS_PER_YEAR, nullptr); at60 += a_head(c.world()) / 4;
            c.run_until(200 * TICKS_PER_YEAR, nullptr); at200 += a_head(c.world()) / 4;
        }
        {   // planted: every month the wages lie in the chest again, as if nobody had been paid
            Chronicle c(nullptr, 1u << 30);
            if (!make(c, "free_cities", 1)) return 1;
            for (i64 d = 30; d <= 100 * 360; d += 30) {
                c.run_until(d * TICKS_PER_DAY - 1, nullptr);
                std::vector<fxl> wages; for (auto& f : c.world().factions) wages.push_back(std::max<fxl>(0, f.treasury - fxl_mul(fxl_from_int((i64)c.world().realm_population(f.id) * 4), c.world().P.starting_wealth)) / 12);
                c.run_until(d * TICKS_PER_DAY + 1, nullptr);
                for (size_t i = 0; i < wages.size(); ++i) if (c.world().factions[i].flags & FF_ALIVE) c.world_mut().factions[i].treasury += wages[i];
            }
            kept = a_head(c.world());
        }
        char b[200]; std::snprintf(b, sizeof b, "RL7 a realm of one town buys too; coin a head %.1f after 60 years, %.1f after 200 (planted, nobody paid: %.1f after 100)", at60, at200, kept);
        check(bought && at200 < 6 && at200 <= at60 * 1.25 && kept > 6, b);
    }
    {   // RL3: every cart is robbed on its way
        const Run a = burn("old_empire", 4, true, false), r = burn("old_empire", 4, true, true);
        check(r.carts > a.carts && r.came == 0 && r.fair > a.fair + 30, "RL3 robbed of " + std::to_string(r.carts) + " loads the town is hungry until day " + std::to_string(r.fair) + ", not " + std::to_string(a.fair));
    }
    {   // RL5: twice, and across a save with a cart on the road
        std::vector<u64> h;
        for (int k = 0; k < 3; ++k) {
            Chronicle ch(nullptr, 1u << 30);
            const Tick t0 = 20 * TICKS_PER_YEAR + 200 * TICKS_PER_DAY;
            if (!make(ch, "old_empire", 4)) return 1;
            ch.run_until(t0, nullptr);
            const EntityId sid = home_of(ch.world());
            ch.world_mut().settlement(sid).stock[GOOD_STAPLE] /= 10;
            int d = 1, on = 0;
            for (; d < 30 && !on; ++d) { ch.run_until(t0 + d * TICKS_PER_DAY, nullptr); for (auto& q : ch.world().parties) on += (q.flags & PTF_RELIEF) != 0; }
            if (k == 2) {
                const auto b = ch.save_bytes();
                Chronicle c2(nullptr, 1u << 30);
                std::string err;
                if (!on || !c2.load_bytes(b, "../data/config/schema.json", err)) { check(false, "RL5 load " + err); break; }
                c2.run_until(t0 + 300 * TICKS_PER_DAY, nullptr);
                h.push_back(c2.state_hash(nullptr));
            } else { ch.run_until(t0 + 300 * TICKS_PER_DAY, nullptr); h.push_back(ch.state_hash(nullptr)); }
        }
        check(h.size() == 3 && h[0] == h[1] && h[1] == h[2], "RL5 the same twice, and across a save with a cart on the road");
    }
    std::printf(g_fail ? "relief: FAILED\n" : "relief: ok\n");
    return g_fail ? 1 : 0;
}
