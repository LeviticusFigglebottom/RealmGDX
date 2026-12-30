// Who would wed whom, if the named of his realm also looked about in their own town (YEAR_TO_DAYS.md, part 2). A trial, read only: the
// world runs as it does today, nobody is wed by this. Prints the pairs and why the others are left out.
//   would_wed <preset> <seed> <history years> <years>
#include "chronicle.h"
#include "world.h"
#include "knobs.h"
#include "pipeline.h"
#include "sim_time.h"
#include "../theme/theme.h"
#include <cstdio>
#include <cstdlib>
#include <map>
#include <set>
#include <string>
using namespace chr;
static EntityId parent_of(const World& w, EntityId p) { return w.person_exists(p) ? w.person(p).parent : 0; }
static bool near_kin(const World& w, const Person& a, const Person& b) {
    if (a.parent && a.parent == b.parent) return true;
    if (a.parent == b.id || b.parent == a.id || (a.household && a.household == b.household)) return true;
    const EntityId ga = parent_of(w, a.parent), gb = parent_of(w, b.parent);
    return (ga && ga == gb) || (ga && ga == b.id) || (gb && gb == a.id) || (ga && ga == b.parent) || (gb && gb == a.parent);
}
int main(int argc, char** argv) {
    std::string err; Knobs k;
    if (argc < 5 || !k.load("../data/config/schema.json", std::string("../data/config/presets/") + argv[1] + ".json", {{"politics.model", "living"}, {"economy.model", "living"}}, err)) return 1;
    Chronicle ch(nullptr, 1u << 30); ch.create(k, std::strtoull(argv[2], nullptr, 10));
    ch.run_until((Tick)std::atoi(argv[3]) * TICKS_PER_YEAR, nullptr);
    const World& w = ch.world();
    EntityId town = 0; u32 most = 0; for (auto& s : w.settlements) if (s.population > most) { most = s.population; town = s.id; }
    ch.player_join(0, town, 0, w.tick + 1);
    const EntityId realm = w.settlement(town).owner;
    {   // who they are: the named of his realm, by whether they could wed at all
        int all = 0, wed = 0, young = 0, old = 0, kid = 0, priest = 0, open = 0;
        w.each_faction_living(realm, [&](const Person& p) { if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE)) return; ++all; const i64 a = w.age_years(p.birth_tick);
            if (p.role == ROLE_CHILD || a < 18) ++kid; else if (p.spouse) ++wed; else if (a > 50) ++old; else if (p.role == ROLE_PRIEST) ++priest; else { ++open; young += a < 35; } });
        std::printf("the realm's named people: %d; children %d, wed %d, over fifty %d, priests %d, free %d (%d under 35)\n", all, kid, wed, old, priest, open, young);
    }
    std::set<EntityId> taken; std::map<std::string, int> no; int pairs = 0, in_town = 0, free_ones = 0;
    std::printf("%s seed %s: %s, his town %s\n", argv[1], argv[2], theme::realm_name(w, realm).c_str(), theme::town(w, town).c_str());
    for (int m = 0; m < std::atoi(argv[4]) * 12; ++m) {
        ch.run_until(w.tick + TICKS_PER_MONTH, nullptr);
        std::vector<EntityId> look;
        w.each_faction_living(realm, [&](const Person& p) {
            if ((p.flags & PF_ALIVE) && (p.flags & PF_NOTABLE) && !p.spouse && p.role != ROLE_CHILD && !taken.count(p.id) && (int)(mix64(p.id ^ 0x5745ull) % 12) == m % 12) look.push_back(p.id); });
        for (EntityId id : look) {
            const Person& p = w.person(id); const i64 age = w.age_years(p.birth_tick);
            if (age < 18 || age > 50 || taken.count(id)) continue;
            ++free_ones;
            if (p.role == ROLE_PRIEST) { ++no["a priest"]; continue; }
            EntityId best = 0; i32 bs = 60; std::string why = "nobody free of the right age in the town";
            w.each_faction_living(realm, [&](const Person& o) {
                if (o.id == id || !(o.flags & PF_ALIVE) || !(o.flags & PF_NOTABLE) || o.residence != p.residence || o.spouse || o.sex == p.sex || o.role == ROLE_CHILD || taken.count(o.id)) return;
                const i64 oa = w.age_years(o.birth_tick);
                if (oa < 18 || oa > 50 || (oa > age ? oa - age : age - oa) > 15) return;
                if (o.role == ROLE_PRIEST) { why = "a priest"; return; }
                if (near_kin(w, p, o)) { why = "kin"; return; }
                if ((p.flags | o.flags) & (PF_PLAYER | PF_COMPANION | PF_OUTLAW | PF_CAPTIVE)) { why = "his own people, an outlaw or a captive"; return; }
                const i32 a = w.opinion(p, o.id), b = w.opinion(o, p.id);
                if (a < 0 || b < 0) { why = "one of them can't bear the other"; return; }
                bool rivals = false;
                for (auto& r : p.rels) if (r.to == o.id && (r.bonds & BOND_RIVAL)) rivals = true;
                for (auto& r : o.rels) if (r.to == p.id && (r.bonds & BOND_RIVAL)) rivals = true;
                for (auto& s : w.situations) if (s.state == 0 && s.kind == SK_FEUD) { bool x = false, y = false; for (EntityId q : s.wanting) { x |= q == p.id; y |= q == o.id; } for (EntityId q : s.subjects) { x |= q == p.id; y |= q == o.id; } if (x && y) rivals = true; }
                if (rivals) { why = "a feud between them"; return; }
                i32 like = 0; for (int i = 0; i < NUM_TRAITS; ++i) like += 40 - std::abs((i32)p.traits[i] - o.traits[i]);
                const i32 sc = (a + b) / 2 + like / 2;
                if (sc > bs) { bs = sc; best = o.id; } else if (!best) why = "nothing in common";
            });
            if (!best) { ++no[why]; continue; }
            taken.insert(id); taken.insert(best); ++pairs;
            const Person& o = w.person(best); in_town += p.residence == town;
            if (pairs <= 10) std::printf("  year %d, month %2d: %s (%s, %lld) and %s (%s, %lld), at %s; they think %d and %d of each other\n", m / 12 + 1, m % 12 + 1, theme::person_name(w, id).c_str(), theme::role_name(p.role), (long long)age,
                                         theme::person_name(w, best).c_str(), theme::role_name(o.role), (long long)w.age_years(o.birth_tick), theme::town(w, p.residence).c_str(), (int)w.opinion(p, best), (int)w.opinion(o, id));
        }
    }
    std::printf("  %d pairs in %s years, %d of them in his town; looked %d times; none for:", pairs, argv[4], in_town, free_ones);
    for (auto& [a, n] : no) std::printf(" %s %d;", a.c_str(), n);
    std::printf("\n");
}
