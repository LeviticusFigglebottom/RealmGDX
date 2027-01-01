// The seat of a council or a free city, voted on once a year while a player is joined (SIM_CONTRACT §20.24; sys_politics.cpp elections_day).
//   E1 without a player none, ever, and the same hash as ever (tests/goldens.sh has the numbers)
//   E2 with one: every such realm once a year on its own day, no crown ever; two names in each, both alive that day, neither a player
//   E3 mostly the same head again: another in 3 to 20 of 100; who lost lives on in the realm, and the new head rules (leader, role, one succession)
//   E4 a player on the seat is not voted out
//   E5 saved and loaded between two votes: the same world
//   --plant: judged as if crowns were elected too: E2 must fail
#include "chronicle.h"
#include "world.h"
#include "world_data.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include "../theme/theme.h"
#include <cstdio>
#include <cstring>
#include <map>
#include <set>
#include <string>
using namespace chr;
static const char* kSchema = "../data/config/schema.json";
static int g_fail = 0;
static void check(bool ok, const char* id, const std::string& what) { std::printf("%s %s %s\n", ok ? "PASS" : "FAIL", id, what.c_str()); if (!ok) ++g_fail; }
static bool make(Chronicle& ch, const std::string& preset, u64 seed) {
    std::string err; Knobs k;
    if (!k.load(kSchema, "../data/config/presets/" + preset + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::printf("knobs %s\n", err.c_str()); return false; }
    ch.create(k, seed); return true;
}
static bool votes(const Faction& f, bool plant) { return plant || f.government == GOV_COUNCIL || f.government == GOV_FREE_CITY; }

int main(int argc, char** argv) {
    const bool plant = argc > 1 && !std::strcmp(argv[1], "--plant");
    const Tick YEAR = TICKS_PER_YEAR, DAY = TICKS_PER_DAY;
    long none = 0, held = 0, wrong_day = 0, crown = 0, bad_names = 0, missed = 0, other = 0, broken = 0, player_out = 0, seated = 0; std::string line;
    bool same = true;
    for (const char* p : {"free_cities", "shattered_provinces", "daggerfall_classic", "old_empire"}) for (u64 seed = 1; seed <= 4; ++seed) {
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, p, seed)) return 1;
        ch.run_until(40 * YEAR, nullptr);
        for (auto& e : ch.world().events) none += e.kind == EK_ELECTION;
        const Tick t0 = ch.world().tick;
        const size_t n0 = ch.world().events.size();
        ch.player_join(0, ch.world().settlements[0].id, 0, t0 + 1);
        std::map<EntityId, std::set<i64>> due;                                    // realm -> years in which it should vote (alive the day before, with a head)
        for (i64 d = 1; d <= 6 * 360; ++d) {
            const Tick t = t0 + d * DAY;
            const World& w = ch.world();
            for (auto& f : w.factions) if (election_day_of(f.id) == day_of_year(t) && (f.flags & FF_ALIVE) && f.kind == FK_REALM && f.leader && !f.settlements.empty() && votes(f, plant)) {
                int c = 0; w.each_faction_living(f.id, [&](const Person& q) { const i64 a = w.age_years(q.birth_tick); c += (q.flags & PF_ALIVE) && !(q.flags & PF_OUTLAW) && q.liege == f.id && q.id != f.leader && !w.is_player(q.id) && a >= 26 && a < 75 &&
                    (q.office || q.role == ROLE_NOBLE || q.role == ROLE_OFFICIAL || q.role == ROLE_MERCHANT || q.role == ROLE_HEIR); });
                if (c > 1) due[f.id].insert(year_of(t));
            }
            const size_t cur = w.events.size();
            ch.run_until(t, nullptr);
            for (size_t i = cur; i < w.events.size(); ++i) {
                const Event& e = w.events[i];
                if (e.kind != EK_ELECTION) continue;
                ++held;
                const Faction& f = w.faction(e.actors[0].id);
                crown += !votes(f, false); wrong_day += election_day_of(f.id) != day_of_year(e.tick);
                due[f.id].erase(year_of(e.tick));
                const Person& a = w.person(e.actors[1].id); const Person& b = w.person(e.actors[2].id);
                bad_names += a.id == b.id || !(a.flags & PF_ALIVE) || !(b.flags & PF_ALIVE) || w.is_player(a.id) || w.is_player(b.id);
                if (e.subkind) { ++other; broken += f.leader != a.id || a.role != ROLE_RULER || b.role != ROLE_NOBLE || b.liege != f.id || w.event(f.last_succession).causes[0] != e.id || w.event(f.last_succession).subkind != SH_VOTE; if (line.empty()) line = theme::describe(w, e); }
            }
        }
        for (auto& [f, y] : due) missed += (long)y.size();
        (void)n0;
    }
    check(none == 0, "E1", "without a player nobody votes");
    check(held > 60 && crown == 0 && wrong_day == 0 && bad_names == 0 && missed == 0, "E2", std::to_string(held) + " votes in 16 worlds and 6 years: by a crown " + std::to_string(crown) + ", on a wrong day " + std::to_string(wrong_day) +
          ", without two living names " + std::to_string(bad_names) + ", missed " + std::to_string(missed));
    check(broken == 0 && other * 100 >= held * 3 && other * 100 <= held * 20, "E3", "another head in " + std::to_string(other) + " of " + std::to_string(held) + "; " + line);
    {   // E4, E5
        Chronicle ch(nullptr, 1u << 30);
        if (!make(ch, "free_cities", 2)) return 1;
        ch.run_until(40 * YEAR, nullptr);
        EntityId fid = 0; for (auto& f : ch.world().factions) if ((f.flags & FF_ALIVE) && votes(f, false) && f.leader && !fid) fid = f.id;
        ch.player_join(0, ch.world().faction(fid).capital, ch.world().faction(fid).leader, ch.world().tick + 1);      // he is the head himself
        ch.run_until(ch.world().tick + 2, nullptr);
        const EntityId me = ch.world().faction(fid).leader;
        const bool is = ch.world().is_player(me);
        Chronicle back(nullptr, 1u << 30); std::string err;
        ch.run_until(ch.world().tick + 200 * DAY, nullptr);
        same = back.load_bytes(ch.save_bytes(), kSchema, err);
        for (int y = 0; y < 3; ++y) { ch.run_until(ch.world().tick + YEAR, nullptr); back.run_until(ch.world().tick, nullptr); }
        for (auto& e : ch.world().events) if (e.kind == EK_ELECTION) { ++seated; player_out += e.actors[0].id == fid && ch.world().person(me).flags & PF_ALIVE; }
        check(is && player_out == 0 && seated > 0, "E4", "his own seat is not voted on, the others' are (" + std::to_string(seated) + ")");
        check(same && ch.state_hash(nullptr) == back.state_hash(nullptr), "E5", "the same through a save " + err);
    }
    std::printf("ELECTIONS: %d failed\n", g_fail);
    return g_fail ? 1 : 0;
}
