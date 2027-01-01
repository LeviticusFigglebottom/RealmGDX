#include "theme.h"
#include <cstdio>
#include "m4_views.h"
#include "situations.h"

using namespace chr;

namespace theme {
namespace {
const char* kOn[] = {"Al", "Bel", "Cor", "Dun", "El", "Fen", "Gal", "Hal", "Ith", "Kel", "Lor", "Mor", "Nor", "Os", "Pell",
                     "Quen", "Ros", "Sel", "Tor", "Ul", "Var", "Wil", "Yr", "Zan", "Ash", "Bram", "Cael", "Dra", "Ev", "Gwyn"};
const char* kMid[] = {"a", "e", "i", "o", "u", "ae", "ia", "or", "en", "ar", "il", "un"};
const char* kEnd[] = {"dor", "mere", "wick", "ford", "holt", "gard", "stead", "ven", "mar", "ric", "wyn", "thas", "brook", "fell", "mund", "ias"};
const char* kGiven[] = {"Aldric", "Brana", "Cedric", "Dagna", "Edda", "Fulk", "Gisla", "Hamon", "Isolde", "Jory", "Katla", "Leofric",
                        "Maud", "Njal", "Odo", "Petra", "Ragna", "Sigurd", "Thora", "Ulf", "Wynn", "Yvain", "Ansel", "Bertha",
                        "Corwin", "Delia", "Emeric", "Frey", "Godric", "Hilde", "Ivo", "Juta"};
const char* kTrait[] = {"bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"};
const char* kGood[] = {"grain", "meat and fish", "timber", "stone", "iron", "tools and arms", "cloth", "luxuries"};
const char* kGoodThemeId[] = {"grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"};
const char* kBeastName[] = {"Bramble", "Copper", "Oatcake", "Marrow", "Pippin", "Thistle", "Cinder", "Barley",
                            "Sorrel", "Clover", "Pebble", "Rowan", "Tansy", "Bram", "Fennel", "Soot"};
} // namespace

std::string place_name(u32 seed) {
    u64 h = mix64(seed);
    return std::string(kOn[h % 30]) + kMid[(h >> 8) % 12] + kEnd[(h >> 16) % 16];
}
static std::string seeded_name(u64 seed) {
    u64 h = mix64(seed);
    return std::string(kGiven[h % 32]) + " of " + place_name((u32)(h >> 20));
}
std::string given_name(u32 name_seed) { return seeded_name(name_seed); }
std::string person_name_at(const World& w, EntityId id, Tick t) {
    if (!id || !w.person_exists(id)) return "nobody";
    const Heir* now = nullptr;                              // the last heir who had the id by then
    for (auto& h : w.heirs) {
        if (h.person != id) continue;
        if (h.since <= t) now = &h;
        else if (!now) return seeded_name(h.was);           // before the first of them: the one the id was made for
    }
    if (!now) return seeded_name(w.person(id).name_seed);
    char b[25] = {};
    for (int i = 0; i < 24; ++i) b[i] = (char)(now->name[i / 8] >> (i % 8 * 8) & 0xFF);
    return b;
}
std::string person_name(const World& w, EntityId id) { return person_name_at(w, id, w.tick); }
std::string realm_name(const World& w, EntityId id) {
    if (!id || id_type(id) != T_FACTION || id_index(id) >= w.factions.size()) return "the free folk";
    const Faction& f = w.faction(id);
    static const char* kind[] = {"Empire", "Kingdom", "Principality", "Free League", "Duchy", "Colony",
                                 "Republic", "Holy See", "Free City", "Chiefdom"};
    auto kind_of = [&](const Faction& g) -> u32 {
        if (g.government == 3) return 5;                                   // colony charter (S10)
        // v2 governments (world_data.h GovV2): monarchy keeps the classic styles; the others are named for what they are.
        if (g.government == 12) return 6;
        if (g.government == 13) return 7;
        if (g.government == 14) return 8;
        if (g.government == 15) return 9;
        if (g.government == 11 && g.origin) return (mix64(g.name_seed) & 1) ? 2 : 4;   // a new house: principality or duchy
        if (id_serial(g.id) == 1 && (g.flags & FF_KINGDOM)) return 1;      // a first realm that is no empire
        return id_serial(g.id) == 1 ? 0 : (g.origin ? 2 + (u32)(mix64(g.name_seed) % 3) : 1);
    };
    u32 k = kind_of(f);
    std::string place = place_name(f.name_seed);
    // Display only: a later realm whose style and name repeat an earlier one's is numbered.
    u32 dup = 0;
    for (size_t i = 0; i < id_index(id); ++i)
        if (kind_of(w.factions[i]) == k && place_name(w.factions[i].name_seed) == place) ++dup;
    static const char* ord[] = {"", " the Second", " the Third", " the Fourth", " the Fifth"};
    return "the " + std::string(kind[k]) + " of " + place + (dup ? (dup < 5 ? ord[dup] : " the Younger") : "");
}
std::string town(const World& w, EntityId id) {
    if (!id || id_type(id) != T_SETTLEMENT) return "the field";
    if (const Place* p = w.place_of(id)) if (!p->name.empty()) return p->name;   // its founder named it (places.cpp)
    return place_name(w.settlement(id).name_seed);
}
const char* trait_name(int t) { return t >= 0 && t < 8 ? kTrait[t] : "?"; }
const char* good_name(int g) { return g >= 0 && g < 8 ? kGood[g] : "?"; }
const char* good_theme_id(int g) { return g >= 0 && g < 8 ? kGoodThemeId[g] : "unknown"; }
std::string animal_name(u32 seed) {
    if (!seed) return "";
    return kBeastName[mix64(seed) % 16];
}
const char* role_name(TagId r) {
    static const char* n[] = {"-", "ruler", "heir", "noble", "official", "priest", "guard", "soldier", "merchant", "artisan", "laborer",
                              "farmer", "herder", "fisher", "miner", "scholar", "healer", "entertainer", "criminal", "beggar", "child",
                              "executioner", "gravedigger"};
    return r < 23 ? n[r] : "?";
}
const char* biome_name(int b) {
    static const char* n[] = {"water", "temperate_meadow", "mixed_forest", "pine_upland", "alpine", "lakeland"};
    return b >= 0 && b < 6 ? n[b] : "?";
}

std::string date(Tick t) {
    char b[32];
    std::snprintf(b, sizeof b, "y%3lld m%02lld", (long long)year_of(t), (long long)month_of(t) + 1);
    return b;
}

std::string describe(const World& w, const Event& e) {
    auto A = [&](int i) { return e.actors[i].id; };
    auto person_name = [&](const World& x, EntityId id) { return person_name_at(x, id, e.tick); };   // as they were called then
    char b[512];
    switch (e.kind) {
    case EK_WAR_DECLARED: std::snprintf(b, sizeof b, "WAR       %s declares war on %s", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_PEACE: std::snprintf(b, sizeof b, "PEACE     %s and %s make peace", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_REVOLT: std::snprintf(b, sizeof b, e.payload[0] == 1 ? "MUTINY    %s rises against %s: %lld settlement breaks away as %s" : "MUTINY    %s rises against %s: %lld settlements break away as %s",
                                  person_name(w, A(2)).c_str(), realm_name(w, A(1)).c_str(), (long long)e.payload[0], realm_name(w, A(0)).c_str()); break;
    case EK_REVOLT_RECOGNISED: std::snprintf(b, sizeof b, "RECOGNISE %s accepts the independence of %s", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_REALM_FELL: std::snprintf(b, sizeof b, "FALL      %s is no more (taken by %s)", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_ANNEXED: std::snprintf(b, sizeof b, "ANNEX     %s absorbs %s peacefully", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_SETTLEMENT_CAPTURED: std::snprintf(b, sizeof b, "CAPTURE   %s takes %s (pop %lld) from %s", realm_name(w, A(0)).c_str(), town(w, e.place).c_str(),
                                               (long long)e.payload[1], realm_name(w, A(1)).c_str()); break;
    case EK_BATTLE:
        if (e.place && (e.flags & EF_PLAYER))   // an instanced battle (OP_P_BATTLE): fought near a player, decided or not
            std::snprintf(b, sizeof b, e.payload[1] ? "BATTLE    %s defeats %s near %s (%lld fall)" : "BATTLE    %s and %s clash near %s; neither breaks (%lld fall)",
                          realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str(), town(w, e.place).c_str(), (long long)e.payload[0]);
        else std::snprintf(b, sizeof b, "BATTLE    %s defeats %s (%lld fall)", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str(), (long long)e.payload[0]);
        break;
    case EK_SUCCESSION:
        if (e.subkind == SH_COUP)   // a plot seated a new ruler by force (players.cpp, §20.12)
            std::snprintf(b, sizeof b, "COUP      %s seizes the rule of %s from %s", person_name(w, A(1)).c_str(), realm_name(w, A(0)).c_str(),
                          person_name(w, A(2)).c_str());
        else if (e.subkind == SH_CLAIM)   // a player seated a chosen claimant (players.cpp OP_P_SEAT, §20.13)
            std::snprintf(b, sizeof b, "CLAIM     %s takes the rule of %s from %s, raised by %s", person_name(w, A(1)).c_str(),
                          realm_name(w, A(0)).c_str(), person_name(w, A(2)).c_str(), person_name(w, A(3)).c_str());
        else if (e.subkind == SH_VOTE)    // the council chose another head (sys_politics.cpp elections_day, §20.24)
            std::snprintf(b, sizeof b, "VOTE      %s takes the seat of %s in %s", person_name(w, A(1)).c_str(), person_name(w, A(2)).c_str(), realm_name(w, A(0)).c_str());
        else std::snprintf(b, sizeof b, "CROWN     %s succeeds %s in %s%s", person_name(w, A(1)).c_str(), person_name(w, A(2)).c_str(),
                           realm_name(w, A(0)).c_str(), e.payload[0] ? " (elected)" : "");
        break;
    case EK_ELECTION: std::snprintf(b, sizeof b, "ELECTION  %s is chosen %sto head %s, %lld voices of a hundred; %s stood against", person_name(w, A(1)).c_str(), e.subkind ? "" : "again ",
                                    realm_name(w, A(0)).c_str(), (long long)e.payload[0], person_name(w, A(2)).c_str()); break;
    case EK_SUCCESSION_CRISIS: std::snprintf(b, sizeof b, "CRISIS    %s disputes the succession in %s", person_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_PLOT_REVEALED:
        switch (e.subkind) {    // PlotReveal: how it came to light (§20.12)
        case PRV_INFORMER: std::snprintf(b, sizeof b, "PLOT      %s betrays the conspiracy of %s to %s", person_name(w, A(2)).c_str(),
                                         person_name(w, A(1)).c_str(), realm_name(w, A(0)).c_str()); break;
        case PRV_BETRAYED: std::snprintf(b, sizeof b, "PLOT      %s, sounded out by the plotters, tells %s of the conspiracy of %s",
                                         person_name(w, A(2)).c_str(), realm_name(w, A(0)).c_str(), person_name(w, A(1)).c_str()); break;
        case PRV_CRUSHED: std::snprintf(b, sizeof b, "PLOT      the blow struck by %s against %s fails; the conspiracy of %s is crushed",
                                        person_name(w, A(2)).c_str(), realm_name(w, A(0)).c_str(), person_name(w, A(1)).c_str()); break;
        case PRV_RULER: std::snprintf(b, sizeof b, "PLOT      %s, warned in time, has %s and the other plotters of %s taken",
                                      person_name(w, A(2)).c_str(), person_name(w, A(1)).c_str(), realm_name(w, A(0)).c_str()); break;
        default: std::snprintf(b, sizeof b, "PLOT      %s uncovers the conspiracy of %s", realm_name(w, A(0)).c_str(), person_name(w, A(1)).c_str()); break;
        }
        break;
    case EK_VERDICT: std::snprintf(b, sizeof b, "PRISON    %s is held in %s at the pleasure of %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str(),
                                   person_name(w, A(1)).c_str()); break;
    case EK_PARDON: std::snprintf(b, sizeof b, "RELEASED  %s walks free from the prison of %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str()); break;
    case EK_BOUNTY_POSTED: std::snprintf(b, sizeof b, "BOUNTY    %s sets a price of %lld on the head of %s", realm_name(w, A(1)).c_str(),
                                         (long long)e.payload[0], person_name(w, A(0)).c_str()); break;
    case EK_EXECUTION: std::snprintf(b, sizeof b, "GALLOWS   %s is hanged at %s by order of %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str(), person_name(w, A(1)).c_str()); break;
    case EK_EXILE: std::snprintf(b, sizeof b, "EXILE     %s is exiled", person_name(w, A(0)).c_str()); break;
    case EK_PLAGUE: std::snprintf(b, sizeof b, "PLAGUE    pestilence in the province of %s", place_name(w.province(A(0)).name_seed).c_str()); break;
    case EK_DROUGHT: std::snprintf(b, sizeof b, "DROUGHT   the fields of %s wither", place_name(w.province(A(0)).name_seed).c_str()); break;
    case EK_FAMINE: std::snprintf(b, sizeof b, "FAMINE    hunger in %s%s", town(w, e.place).c_str(), e.causes[0] ? " (after the drought/plague)" : ""); break;
    case EK_FEAST: std::snprintf(b, sizeof b, e.subkind == FEAST_RICH ? "FEAST     %s keeps the harvest feast with full tables" : "FEAST     %s keeps the harvest feast", town(w, e.place).c_str()); break;
    case EK_DEATH: std::snprintf(b, sizeof b, "DEATH     %s (%s) dies aged %lld at %s", person_name(w, A(0)).c_str(), role_name((TagId)e.payload[1]),
                                 (long long)e.payload[0], town(w, e.place).c_str()); break;
    case EK_FELL_IN_BATTLE: std::snprintf(b, sizeof b, "FALLEN    %s (%s) falls leading the host of %s", person_name(w, A(0)).c_str(),
                                          role_name((TagId)e.payload[1]), realm_name(w, A(1)).c_str()); break;
    case EK_CAPITAL_MOVED: std::snprintf(b, sizeof b, "COURT     %s moves its court to %s", realm_name(w, A(0)).c_str(), town(w, e.place).c_str()); break;
    // Events that once fell through to "EVENT     kind N" (why() chains quote them; presentation only, no digest reads it).
    case EK_FOUNDED: std::snprintf(b, sizeof b, "FOUNDED   %s is founded at %s under %s", realm_name(w, A(0)).c_str(), town(w, e.place).c_str(),
                                   person_name(w, A(1)).c_str()); break;
    case EK_OFFICE_GRANTED: {
        EntityId seat = (e.place && id_type(e.place) == T_PROVINCE && id_index(e.place) < w.provinces.size()) ? w.province(e.place).capital : e.place;
        std::snprintf(b, sizeof b, "OFFICE    %s is given the lands of %s by %s", person_name(w, A(0)).c_str(), town(w, seat).c_str(),
                      realm_name(w, A(1)).c_str());
        break;
    }
    case EK_ARMY_RAISED: std::snprintf(b, sizeof b, "ARMY      %s raises a host of %lld at %s", realm_name(w, A(0)).c_str(), (long long)e.payload[0],
                                       town(w, e.place).c_str()); break;
    case EK_ARMY_DISBANDED: std::snprintf(b, sizeof b, "ARMY      the host of %s breaks up", realm_name(w, A(0)).c_str()); break;
    case EK_PLOT_FORMED:
        if (A(2)) std::snprintf(b, sizeof b, "PLOT      %s begins to plot against %s for %s", person_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str(),
                                person_name(w, A(2)).c_str());
        else {
            static const char* why[] = {"", ", passed over for the seat", ", whose house was put out of its lands", " over the levy", ", whose kin was hanged", ", whose town was left to its fate"};
            std::snprintf(b, sizeof b, "PLOT      %s%s begins to plot against %s", person_name(w, A(0)).c_str(), e.payload[0] > 0 && e.payload[0] < GR_COUNT ? why[e.payload[0]] : "",
                          realm_name(w, A(1)).c_str());
        }
        break;
    case EK_PLOT_JOINED:
        if (A(2)) std::snprintf(b, sizeof b, "PLOT      %s is won to the plot of %s by %s", person_name(w, A(0)).c_str(), person_name(w, A(1)).c_str(),
                                person_name(w, A(2)).c_str());
        else std::snprintf(b, sizeof b, "PLOT      %s joins a plot in %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
        break;
    case EK_PLOT_ABANDONED: std::snprintf(b, sizeof b, "PLOT      %s gives up a plot in %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str()); break;
    case EK_DEBUG_NUDGE: std::snprintf(b, sizeof b, "NUDGE     %s: %s %+lld", person_name(w, A(0)).c_str(), kTrait[e.payload[0] & 7], (long long)e.payload[1]); break;
    case EK_TOWN_BIRTH: std::snprintf(b, sizeof b, "CRADLE    %s born at %s, %s", ((e.payload[1] >> 16) & 0xFF) > 1 ? "twins are" : "a child is", town(w, e.place).c_str(), given_name((u64)e.payload[0]).c_str()); break;
    case EK_TOWN_DEATH: std::snprintf(b, sizeof b, "BURIAL    %s is buried at %s, aged %lld", given_name((u64)e.payload[0]).c_str(), town(w, e.place).c_str(), (long long)(e.payload[1] & 0xFF)); break;
    case EK_TOWN_HOUSE: std::snprintf(b, sizeof b, "HEARTH    %s%s%s into a new house at %s", given_name((u32)(u64)e.payload[0]).c_str(),
                                    (u64)e.payload[0] >> 32 ? (" and " + given_name((u32)((u64)e.payload[0] >> 32))).c_str() : "", (u64)e.payload[0] >> 32 ? " move" : " moves", town(w, e.place).c_str()); break;
    case EK_TOWN_WORKS: {
        static const char* kWork[] = {"the town", "the roofs", "the granary", "the well", "the road", "the bridge"};
        std::snprintf(b, sizeof b, "WORKS     work on %s at %s, and %s pays", kWork[e.subkind <= WK_BRIDGE ? e.subkind : 0], town(w, e.place).c_str(), person_name(w, A(1)).c_str()); break;
    }
    case EK_MARRIED: std::snprintf(b, sizeof b, "MARRIAGE  %s weds %s at %s", person_name(w, A(0)).c_str(), person_name(w, A(1)).c_str(), town(w, e.place).c_str()); break;
    case EK_MARRIAGE_PACT: std::snprintf(b, sizeof b, "PACT      %s and %s are bound by marriage", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str()); break;
    case EK_BIRTH: std::snprintf(b, sizeof b, "BIRTH     a child, %s, is born to %s", person_name(w, A(0)).c_str(), person_name(w, A(1)).c_str()); break;
    case EK_FIRE_STARTED: std::snprintf(b, sizeof b, "FIRE      fire breaks out in %s", town(w, e.place).c_str()); break;
    case EK_FIRE_FOUGHT: std::snprintf(b, sizeof b, "BUCKETS   the folk of %s form bucket chains from the wells", town(w, e.place).c_str()); break;
    case EK_FIREBREAK_CUT: std::snprintf(b, sizeof b, "FIREBREAK %s pulls down a house to stop the flames", town(w, e.place).c_str()); break;
    case EK_FIRE_CONTAINED: std::snprintf(b, sizeof b, "FIRE OUT  the fire in %s is out: %lld%% burned, %lld homes lost", town(w, e.place).c_str(),
                                          (long long)(e.magnitude * 100 / 65536), (long long)e.payload[0]); break;
    case EK_BUILDING_BURNED: std::snprintf(b, sizeof b, "BURNED    the great fire of %s: %lld homes in ashes", town(w, e.place).c_str(), (long long)e.payload[0]); break;
    case EK_REBUILT: std::snprintf(b, sizeof b, "REBUILT   %s rises again from the ashes", town(w, e.place).c_str()); break;
    case EK_COLONY_FOUNDED: std::snprintf(b, sizeof b, "CHARTER   %s founds %s at %s (%lld holds)", person_name(w, A(1)).c_str(),
                                          realm_name(w, A(0)).c_str(), town(w, e.place).c_str(), (long long)e.payload[0]); break;
    case EK_COLONY_JOINED: std::snprintf(b, sizeof b, "FEALTY    %s swears fealty to %s", town(w, e.place).c_str(), realm_name(w, A(0)).c_str()); break;
    case EK_ALLIANCE_CALL:      // politics.model=living: leagues against the strongest realm (sys_politics.cpp "Roads up")
        if (e.subkind == AC_LEAGUE_DISBANDED)
            std::snprintf(b, sizeof b, "LEAGUE    the league against %s disbands (%lld realms)", realm_name(w, A(1)).c_str(), (long long)e.payload[0]);
        else if (e.subkind == AC_PACT_OFFERED)
            std::snprintf(b, sizeof b, "ENVOY     %s offers %s a pact", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str());
        else if (e.subkind == AC_TRIBUTE_ASKED)
            std::snprintf(b, sizeof b, "ENVOY     %s asks a tribute of %lld coin of %s", realm_name(w, A(0)).c_str(), (long long)e.payload[0], realm_name(w, A(1)).c_str());
        else if (e.subkind == AC_WAR_ANSWERED)
            std::snprintf(b, sizeof b, "WAR       %s answers beside %s against %s with %lld men", realm_name(w, A(2)).c_str(),
                          realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str(), (long long)e.payload[0]);
        else
            std::snprintf(b, sizeof b, "LEAGUE    %s and %s league against %s, who holds %lld%% of the towns (%lld realms)", realm_name(w, A(0)).c_str(),
                          realm_name(w, A(2)).c_str(), realm_name(w, A(1)).c_str(), (long long)(e.payload[0] * 100 / 65536), (long long)e.payload[1]);
        break;
    case EK_INHERITANCE:
        if (e.subkind == IK_UNION)
            std::snprintf(b, sizeof b, "UNION     %s inherits %s (%lld settlements) through %s, child of %s", realm_name(w, A(0)).c_str(),
                          realm_name(w, A(1)).c_str(), (long long)e.payload[0], person_name(w, A(2)).c_str(), person_name(w, A(3)).c_str());
        else
            std::snprintf(b, sizeof b, "CLAIM     %s claims %s by the blood of %s, child of %s", realm_name(w, A(0)).c_str(), realm_name(w, A(1)).c_str(),
                          person_name(w, A(2)).c_str(), person_name(w, A(3)).c_str());
        break;
    case EK_SACKED: std::snprintf(b, sizeof b, "SACK      %s puts %s to the torch", realm_name(w, A(0)).c_str(), town(w, e.place).c_str()); break;
    case EK_CARAVAN_LOST:
        if (e.subkind == CH_BANDITS || e.subkind == CH_BEASTS)   // a road raid while a player is joined (§20.11)
            std::snprintf(b, sizeof b, "RAID      a caravan of %s is plundered by %s on the road near %s", town(w, e.place).c_str(),
                          e.subkind == CH_BEASTS ? "beasts" : "brigands", town(w, A(1)).c_str());
        else std::snprintf(b, sizeof b, "RAID      a caravan of %s is plundered by %s", town(w, e.place).c_str(), realm_name(w, A(1)).c_str());
        break;
    case EK_PROMOTED: std::snprintf(b, sizeof b, "RISE      %s of %s rises to %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str(), role_name((TagId)e.payload[0])); break;
    case EK_TIER_CHANGE: std::snprintf(b, sizeof b, "GROWTH    %s is now tier %lld", town(w, e.place).c_str(), (long long)e.payload[1]); break;
    case EK_ORE_STRIKE: std::snprintf(b, sizeof b, "ORE       a rich lode is struck at %s", town(w, e.place).c_str()); break;
    case EK_PRICE_SHOCK: std::snprintf(b, sizeof b, "PRICES    the price of %s jumps in %s", good_name((int)e.payload[0]), town(w, e.place).c_str()); break;
    case EK_DEED:
        switch (e.subkind) {
        case DS_DELIVER_GOODS:
            std::snprintf(b, sizeof b, "DEED      %s delivers %lld %s to %s", person_name(w, A(0)).c_str(),
                          (long long)e.payload[1], good_name((int)e.payload[0]), town(w, e.place).c_str());
            break;
        case DS_ESCORT_CARAVAN:
            std::snprintf(b, sizeof b, "DEED      %s escorts caravan #%llu to %s", person_name(w, A(0)).c_str(),
                          (unsigned long long)id_serial(A(1)), town(w, e.place).c_str());
            break;
        case DS_RAID_CARAVAN:
            std::snprintf(b, sizeof b, "DEED      %s raids caravan #%llu bound for %s", person_name(w, A(0)).c_str(),
                          (unsigned long long)id_serial(A(1)), town(w, e.place).c_str());
            break;
        case DS_BURN_BUILDING:
            std::snprintf(b, sizeof b, "DEED      %s sets fire to the granary in %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
            break;
        case DS_KILL_BANDIT_CAPTAIN:
            std::snprintf(b, sizeof b, "DEED      %s slays the raiders threatening %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
            break;
        case DS_MEDIATE_FEUD:
            std::snprintf(b, sizeof b, "DEED      %s mediates the feud in %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
            break;
        case DS_SETTLE_DEBT:
            std::snprintf(b, sizeof b, "DEED      %s settles the debt in %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
            break;
        case DS_RESCUE_MISSING:
            std::snprintf(b, sizeof b, "DEED      %s brings home the missing folk of %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
            break;
        default:
            if (e.origin == EO_PLAYER && (e.deed_kind == DK_RECRUIT || e.deed_kind == DK_BRIBE))   // a plotter's approach (§20.12)
                std::snprintf(b, sizeof b, "PLOT      %s %s %s to the plot: %s", person_name(w, A(0)).c_str(),
                              e.deed_kind == DK_BRIBE ? "offers a gift to win" : "tries to win", person_name(w, A(1)).c_str(),
                              e.payload[0] == 1 ? "won" : (e.payload[0] == 2 ? "refused, and told" : "refused"));
            else std::snprintf(b, sizeof b, "DEED      %s commits %s at %s", person_name(w, A(0)).c_str(),
                               deed_kind_token(e.deed_kind), town(w, e.place).c_str());
            break;
        }
        break;
    case EK_SITUATION_OPENED:
        std::snprintf(b, sizeof b, "SITUATION %s opens in %s", situation_kind_token((u8)e.payload[0]), town(w, e.place).c_str());
        break;
    case EK_SITUATION_CLOSED:
        std::snprintf(b, sizeof b, "SITUATION %s %s in %s", situation_kind_token((u8)e.payload[1]),
                      situation_outcome_token((u8)e.payload[0]), town(w, e.place).c_str());
        break;
    case EK_SITE_CLEARED:
        std::snprintf(b, sizeof b, "CLEARED   the threat to %s is ended", town(w, e.place).c_str());
        break;
    case EK_THREAT_ESCALATED:
        std::snprintf(b, sizeof b, "THREAT    raiders strike %s (strike %lld)", town(w, e.place).c_str(), (long long)e.payload[0]);
        break;
    case EK_INJECTOR_STARTED:
        if (e.subkind == INK_PROPHET) std::snprintf(b, sizeof b, "RISE      %s preaches in %s, and many follow", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
        else std::snprintf(b, sizeof b, "RAID      beasts driven from their ground come down on %s", town(w, e.place).c_str());
        break;
    case EK_MONSTER_RAID:
        std::snprintf(b, sizeof b, "RAID      beasts out of the wild fall on %s", town(w, e.place).c_str());
        break;
    case EK_CARAVAN_RECOVERED:
        std::snprintf(b, sizeof b, "CARAVAN   a missing caravan reaches %s", town(w, e.place).c_str());
        break;
    case EK_RECONCILED:
        std::snprintf(b, sizeof b, "RECONCILE %s and %s make peace in %s", person_name(w, A(0)).c_str(),
                      person_name(w, A(1)).c_str(), town(w, e.place).c_str());
        break;
    case EK_FEUD_ESCALATED:
        std::snprintf(b, sizeof b, "FEUD      the feud in %s escalates (strike %lld)", town(w, e.place).c_str(), (long long)e.payload[0]);
        break;
    case EK_DEBT_FORGIVEN:
        std::snprintf(b, sizeof b, "DEBT      a debt is forgiven in %s", town(w, e.place).c_str());
        break;
    case EK_DEBT_COLLECTED:
        std::snprintf(b, sizeof b, "DEBT      a debt is collected in %s", town(w, e.place).c_str());
        break;
    case EK_MISSING_PRESUMED_DEAD:
        std::snprintf(b, sizeof b, "MISSING   %s is presumed lost near %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str());
        break;
    case EK_POLICY_ENACTED: {                    // a leader's directive (players.cpp apply_directive)
        const std::string who = person_name(w, A(0)), realm = realm_name(w, A(1));
        switch (e.subkind) {
        case DIR_RAISE_TAXES: std::snprintf(b, sizeof b, "DECREE    %s raises the taxes of %s", who.c_str(), realm.c_str()); break;
        case DIR_LOWER_TAXES: std::snprintf(b, sizeof b, "DECREE    %s lowers the taxes of %s", who.c_str(), realm.c_str()); break;
        case DIR_MAKE_PEACE: std::snprintf(b, sizeof b, "DECREE    %s bids %s seek peace with its enemies", who.c_str(), realm.c_str()); break;
        case DIR_MUSTER: std::snprintf(b, sizeof b, "DECREE    %s calls the levies of %s to arms", who.c_str(), realm.c_str()); break;
        case DIR_BUILD_WALL: std::snprintf(b, sizeof b, "DECREE    %s orders the walls of %s raised at the cost of %s", who.c_str(),
                                           town(w, e.place).c_str(), realm.c_str()); break;
        case DIR_DECLARE_WAR: std::snprintf(b, sizeof b, "DECREE    %s takes %s to war against %s", who.c_str(), realm.c_str(),
                                            realm_name(w, A(2)).c_str()); break;
        case DIR_TERMS_WHITE: std::snprintf(b, sizeof b, "PEACE     %s makes peace for %s with %s; nothing changes hands", who.c_str(),
                                            realm.c_str(), realm_name(w, A(2)).c_str()); break;
        case DIR_TERMS_TAKE_TRIBUTE: std::snprintf(b, sizeof b, "PEACE     %s makes peace for %s: %s pays a tribute of %lld coin", who.c_str(),
                                                   realm.c_str(), realm_name(w, A(2)).c_str(), (long long)e.payload[1]); break;
        case DIR_TERMS_PAY_TRIBUTE: std::snprintf(b, sizeof b, "PEACE     %s buys peace for %s from %s with a tribute of %lld coin", who.c_str(),
                                                  realm.c_str(), realm_name(w, A(2)).c_str(), (long long)e.payload[1]); break;
        case DIR_TERMS_TAKE_TOWN: std::snprintf(b, sizeof b, "PEACE     %s makes peace for %s: %s gives up %s", who.c_str(),
                                                realm.c_str(), realm_name(w, A(2)).c_str(), town(w, e.place).c_str()); break;
        case DIR_TERMS_CEDE_TOWN: std::snprintf(b, sizeof b, "PEACE     %s buys peace for %s from %s with the town of %s", who.c_str(),
                                                realm.c_str(), realm_name(w, A(2)).c_str(), town(w, e.place).c_str()); break;
        case DIR_ENVOY_GIFT: std::snprintf(b, sizeof b, "ENVOY     %s sends gifts worth %lld coin to the court of %s", who.c_str(), (long long)e.payload[1], realm_name(w, A(2)).c_str()); break;
        case DIR_ENVOY_PACT: std::snprintf(b, sizeof b, "PACT      %s and %s are sworn to peace, and to each other's defence", realm.c_str(), realm_name(w, A(2)).c_str()); break;
        case DIR_PAY_DEMAND: std::snprintf(b, sizeof b, e.payload[0] == DIR_BEAR_PAID ? "ENVOY     %s pays %s out of an own purse the %lld coin it asked of the crown" : e.payload[0] >= DIR_BEAR_AS_IS ? "ENVOY     %s brings the envoy of %s the %lld coin it asked" : "ENVOY     %s pays %s the %lld coin it asked", who.c_str(), realm_name(w, A(2)).c_str(), (long long)e.payload[1]); break;
        case DIR_SEND_HOME: std::snprintf(b, sizeof b, e.payload[1] >= DIR_BEAR_AS_IS ? "ENVOY     %s brings the embassy of %s the crown's no" : e.payload[0] ? "ENVOY     %s sends the embassy of %s home without its tribute" : "ENVOY     %s lets the embassy of %s go home without a pact", who.c_str(), realm_name(w, A(2)).c_str()); break;
        case DIR_BREAK_PACT: std::snprintf(b, sizeof b, "PACT      %s breaks the pact of %s with %s", who.c_str(), realm.c_str(), realm_name(w, A(2)).c_str()); break;
        case DIR_LEAVE_LEAGUE: std::snprintf(b, sizeof b, e.payload[1] >= 2 ? "PACT      %s does not come to a friend's defence against %s; the pact is dead" : e.payload[1] ? "LEAGUE    %s leaves the league against %s" : "LEAGUE    %s does not answer the call to arms, and stands no longer in the league against %s", who.c_str(), realm_name(w, A(2)).c_str()); break;
        case DIR_CALL_LEAGUE: std::snprintf(b, sizeof b, "LEAGUE    %s calls a league of %lld realms against %s", who.c_str(), (long long)e.payload[0], realm_name(w, A(2)).c_str()); break;
        case DIR_RECALL_WAR: std::snprintf(b, sizeof b, "PEACE     %s calls the heralds of %s back from %s before a blow is struck", who.c_str(),
                                           realm.c_str(), realm_name(w, A(2)).c_str()); break;
        case DIR_TERMS_DICTATED:                 // payload 1: coin; actor 3: the town given up (0: none)
            if (A(3))
                std::snprintf(b, sizeof b, "PEACE     under the walls of %s, %s dictates peace to %s: the town of %s and %lld coin", town(w, e.place).c_str(),
                              realm_name(w, A(2)).c_str(), realm.c_str(), town(w, A(3)).c_str(), (long long)e.payload[1]);
            else
                std::snprintf(b, sizeof b, "PEACE     under the walls of %s, %s dictates peace to %s for %lld coin", town(w, e.place).c_str(),
                              realm_name(w, A(2)).c_str(), realm.c_str(), (long long)e.payload[1]);
            break;
        default: std::snprintf(b, sizeof b, "DECREE    %s issues a decree for %s", who.c_str(), realm.c_str()); break;
        }
        break;
    }
    case EK_POLICY_REPEALED: {
        static const char* what[] = {"decree", "higher taxes", "lower taxes", "call for peace", "muster", "wall-building", "war"};
        std::snprintf(b, sizeof b, "REPEAL    the decree of %s for %s (%s) comes to an end", person_name(w, A(0)).c_str(),
                      realm_name(w, A(1)).c_str(), e.subkind <= DIR_DECLARE_WAR ? what[e.subkind] : "decree");
        break;
    }
    case EK_PLAYER_JOINED:
        std::snprintf(b, sizeof b, "PLAYER    %s arrives at %s (slot %lld)", person_name(w, A(0)).c_str(),
                      town(w, e.place).c_str(), (long long)e.payload[0]);
        break;
    case EK_PLACE_FOUNDED: std::snprintf(b, sizeof b, "HEARTH    %s lights a hearth and calls the place %s", person_name(w, A(0)).c_str(), town(w, e.place).c_str()); break;
    case EK_HOUSEHOLD_CAME: {
        static const char* why[] = {"for reasons of their own", "from hunger", "from a burnt house", "from the war", "from the levy",
                                    "from fear of the roads", "to have land of their own", "on a good word about its founder", "without a roof", "from the sickness"};
        std::snprintf(b, sizeof b, "SETTLERS  a household of %lld leaves %s for %s, %s", (long long)e.payload[0], town(w, A(1)).c_str(),
                      town(w, e.place).c_str(), e.subkind < PWHY_COUNT ? why[e.subkind] : why[0]);
        break;
    }
    case EK_HOUSEHOLD_LEFT: {
        static const char* why[] = {"for reasons of their own", "hungry", "burnt out", "ahead of the war", "bled by the levy", "afraid", "for better land",
                                    "on a good word from there", "for want of a roof", "from the sickness"};
        std::snprintf(b, sizeof b, "SETTLERS  a household of %lld gives up %s and goes to %s, %s", (long long)e.payload[0], town(w, e.place).c_str(),
                      town(w, A(1)).c_str(), e.subkind < PWHY_COUNT ? why[e.subkind] : why[0]);
        break;
    }
    case EK_PLACE_RAIDED: {
        static const char* who[] = {"strangers", "a storm", "soldiers", "brigands", "beasts"};
        std::snprintf(b, sizeof b, e.payload[1] ? "RAID      %s fall on %s and take its store; somebody is buried there after" : "RAID      %s fall on %s and take what they can carry",
                      e.subkind < CH_COUNT ? who[e.subkind] : who[0], town(w, e.place).c_str());
        break;
    }
    case EK_PLACE_HELD:
        std::snprintf(b, sizeof b, e.payload[1] >= 1000 ? "RAID      the robbers of %s are met at its doors and leave everything" : e.payload[1] > 0
                      ? "RAID      the robbers of %s are met at its doors and leave a part of it" : "RAID      the robbers of %s get away with what they took",
                      town(w, e.place).c_str());
        break;
    case EK_PLACE_HELPED: std::snprintf(b, sizeof b, "HELP      %s sends carts of food to %s", town(w, A(0)).c_str(), town(w, e.place).c_str()); break;
    case EK_CARAVAN_DELAYED: {
        static const char* why[] = {"the road", "the weather", "a host at war on the road", "brigands", "beasts", "mud", "snow", "a storm", "a shut pass"};
        static_assert(sizeof why / sizeof *why == CH_COUNT, "a word for every CaravanHazard: one short reads past the table");
        std::snprintf(b, sizeof b, "DELAY     a caravan of %s bound for %s is held up near %s by %s: %lld day%s late", town(w, A(0)).c_str(),
                      town(w, A(2)).c_str(), town(w, e.place).c_str(), e.subkind < CH_COUNT ? why[e.subkind] : "the road",
                      (long long)e.payload[0], e.payload[0] == 1 ? "" : "s");
        break;
    }
    case EK_TRIAL: {
        static const char* kHow[] = {"stands before the bench", "is called before the bench", "is let go", "is fined", "is sent away"};
        std::snprintf(b, sizeof b, "TRIAL     %s, who spoke for %s, %s%s%s", person_name(w, A(0)).c_str(), town(w, e.place).c_str(), kHow[e.subkind <= TRIAL_SENT_AWAY ? e.subkind : 0],
                      e.subkind == TRIAL_SENT_AWAY && e.payload[0] ? " to " : "", e.subkind == TRIAL_SENT_AWAY && e.payload[0] ? town(w, (EntityId)e.payload[0]).c_str() : ""); break;
    }
    case EK_RIOT: {
        static const char* kHow[] = {"is out in the street", "stands before its granary, and bread is at %lld in 100 of its price", "is heard, and goes home", "is not heard, and goes home", "has bread again, and goes home", "is given bread by one who came by", "has broken open its granary", "is driven from its square by the watch"};
        char how[96]; std::snprintf(how, sizeof how, kHow[e.subkind <= RIOT_CLEARED ? e.subkind : 0], (long long)e.payload[0]);
        std::snprintf(b, sizeof b, "RIOT      %s %s", town(w, e.place).c_str(), how); break;
    }
    case EK_RELIEF:
        if (e.subkind == RELIEF_CAME) std::snprintf(b, sizeof b, "RELIEF    wagons from %s bring %lld measures of grain to %s", town(w, A(1)).c_str(), (long long)e.payload[0], town(w, e.place).c_str());
        else std::snprintf(b, sizeof b, "RELIEF    %s sends grain from %s to hungry %s: %lld measures, %lld day%s on the road", person_name(w, A(2)).c_str(), town(w, A(1)).c_str(),
                           town(w, e.place).c_str(), (long long)e.payload[0], (long long)e.payload[1], e.payload[1] == 1 ? "" : "s");
        break;
    case EK_HEAVY_TAXES:
        std::snprintf(b, sizeof b, "TAXES     %s asks more of %s than it bears, and %s answers for it", person_name(w, A(1)).c_str(), town(w, e.place).c_str(), person_name(w, A(0)).c_str());
        break;
    case EK_SIEGE_LAID:
        std::snprintf(b, sizeof b, "SIEGE     %s lays siege to %s of %s with %lld men", realm_name(w, A(0)).c_str(), town(w, e.place).c_str(), realm_name(w, A(1)).c_str(), (long long)e.payload[0]);
        break;
    case EK_SIEGE_LIFTED: {
        static const char* how[] = {"the host marches off", "nothing is left of the host", "there is peace", "the defenders drive the host off"};
        std::snprintf(b, sizeof b, "SIEGE     the siege of %s by %s is lifted after %lld day%s: %s", town(w, e.place).c_str(), realm_name(w, A(1)).c_str(), (long long)e.payload[0],
                      e.payload[0] == 1 ? "" : "s", e.subkind < 4 ? how[e.subkind] : how[0]);
        break;
    }
    case EK_PLAYER_LEFT:
        std::snprintf(b, sizeof b, "PLAYER    %s departs from %s (slot %lld)", person_name(w, A(0)).c_str(),
                      town(w, e.place).c_str(), (long long)e.payload[0]);
        break;
    default: std::snprintf(b, sizeof b, "EVENT     kind %u", e.kind); break;
    }
    return b;
}

bool is_major(const Event& e, fx min_imp) {
    if (e.flags & EF_SECRET) return false;
    switch (e.kind) {
    case EK_FOUNDED: case EK_TIER_CHANGE: case EK_OFFICE_GRANTED: case EK_ARMY_RAISED: case EK_PROMOTED: case EK_BIRTH:
    case EK_PRICE_SHOCK: case EK_CARAVAN_DELAYED: case EK_TOWN_BIRTH: case EK_TOWN_DEATH: case EK_TOWN_HOUSE: case EK_TOWN_WORKS: return false;
    default: return e.base_importance >= min_imp;
    }
}

u32 realm_color(const World& w, EntityId f) {
    if (!f) return 0x808080;
    static const u32 pal[] = {0xC0392B, 0x2E86C1, 0xD4AC0D, 0x8E44AD, 0x16A085, 0xD35400, 0x7F8C8D, 0x27AE60,
                              0xE84393, 0x34495E, 0xA04000, 0x1ABC9C, 0x5B2C6F, 0xB7950B, 0x2874A6, 0x922B21};
    u64 h = mix64(w.faction(f).name_seed ^ 0x5EEDu);
    if (id_serial(f) <= 16) return pal[(id_serial(f) - 1) % 16];
    return pal[h % 16];
}
u32 biome_color(int b, int height) {
    static const u32 base[] = {0x3A6EA5, 0x9DBF5A, 0x4E7A3A, 0x7D8A5A, 0xA7A39A, 0x6C9A8B};
    u32 c = base[b >= 0 && b < 6 ? b : 1];
    int shade = b == 0 ? (height - 30) / 2 : (height - 128) / 4;
    auto ch = [&](int sh) { int v = (int)((c >> sh) & 255) + shade; return (u32)(v < 0 ? 0 : (v > 255 ? 255 : v)); };
    return ch(16) << 16 | ch(8) << 8 | ch(0);
}

const char* poi_id(u16 poi_code) {
    switch (poi_code) {
    case POI_RUIN_SEAT: return "haunted_manor";
    case POI_RUIN_SANCTUM: return "crypt";
    case POI_BATTLEFIELD: return "battlefield";
    case POI_BURIAL_MOUND: return "barrow";
    case POI_PLAGUE_PIT: return "plague_pit";
    case POI_STANDING_STONES: return "standing_stones";
    case POI_WILD_LAIR: return "wolf_den";
    case POI_ABANDONED_MINE: return "abandoned_mine";
    case POI_CAVE_MOUTH: return "cave_mouth";
    case POI_RUINED_TOWER: return "ruined_tower";
    case POI_WAYSHRINE: return "wayshrine";
    case POI_OUTPOST_CAMP: return "bandit_camp";
    case POI_SHIPWRECK: return "shipwreck";
    default: return "ruined_tower";
    }
}

const char* dungeon_origin_id(u8 origin) {
    switch (origin) {
    case DO_RUIN_KEEP: return "ruin_keep";
    case DO_MINE: return "mine";
    case DO_CAVE: return "cave";
    case DO_SANCTUM: return "crypt";
    default: return "";
    }
}

const char* occupant_id(u8 occ) {
    switch (occ) {
    case OCC_RAIDER_HOLD: return "bandit_hold";
    case OCC_SECT_SANCTUM: return "cult_sanctum";
    case OCC_BURROW_PACK: return "goblin_warren";
    case OCC_NEST: return "spider_nest";
    case OCC_FLOODED_RUIN: return "flooded_ruin";
    default: return "";
    }
}

std::string site_history_detail(const World& w, const PoiSiteHistory& h) {
    char b[160];
    if (h.occupant_code != OCC_NONE) return occupant_id(h.occupant_code);
    if (h.event_kind == EK_BATTLE && h.count_val > 0) {
        std::snprintf(b, sizeof b, "%d dead", h.count_val);
        return b;
    }
    if (h.event_kind == EK_PLAGUE) return "fever outbreak";
    if (h.event_kind == EK_SACKED) return "town sacked";
    if (h.event_kind == EK_ORE_STRIKE) return "old vein";
    if (h.event_kind == EK_MONSTER_RAID) return "wild beasts";
    if (h.event_kind == EK_SHIPWRECK) return "wrecked hull";
    if (h.actor && id_type(h.actor) == T_FACTION && id_index(h.actor) < w.factions.size())
        return realm_name(w, h.actor);
    return "";
}

std::string site_story(const World& w, const PoiSiteRow& r) {
    char b[320];
    const std::string near_name = (r.near && id_type(r.near) == T_SETTLEMENT && id_index(r.near) < w.settlements.size())
                                ? town(w, r.near) : std::string("the borderlands");
    switch (r.kind) {
    case SR_RUIN:
        std::snprintf(b, sizeof b, "Ruined outer works near %s, burned in year %lld and left to the weeds.",
                      near_name.c_str(), (long long)r.since);
        return b;
    case SR_DUNGEON:
        if (r.origin == DO_MINE) {
            std::snprintf(b, sizeof b, "Abandoned shafts beyond %s, dug in year %lld and long since flooded.",
                          near_name.c_str(), (long long)r.since);
        } else if (r.origin == DO_SANCTUM) {
            std::snprintf(b, sizeof b, "Sealed stone vaults near %s, silent since year %lld.",
                          near_name.c_str(), (long long)r.since);
        } else if (r.origin == DO_RUIN_KEEP) {
            std::snprintf(b, sizeof b, "Cellars beneath a fallen hold near %s, scarred since year %lld.",
                          near_name.c_str(), (long long)r.since);
        } else {
            std::snprintf(b, sizeof b, "Deep limestone caverns in the wilds beyond %s.", near_name.c_str());
        }
        return b;
    case SR_LAIR:
        std::snprintf(b, sizeof b, "A hidden den beyond %s; herders lose stock near it every winter.", near_name.c_str());
        return b;
    case SR_BATTLEFIELD:
        std::snprintf(b, sizeof b, "Field of the year %lld clash near %s: %d fallen.",
                      (long long)r.since, near_name.c_str(), r.src_dead);
        return b;
    case SR_MASS_GRAVE:
    case SR_BURIAL:
        std::snprintf(b, sizeof b, "Long burial mound raised after the fighting of year %lld near %s.",
                      (long long)r.since, near_name.c_str());
        return b;
    case SR_PLAGUE_PIT:
        std::snprintf(b, sizeof b, "Lime and turf mound outside %s from the sickness of year %lld.",
                      near_name.c_str(), (long long)r.since);
        return b;
    case SR_SHRINE:
        std::snprintf(b, sizeof b, "Weathered stones standing above %s, older than the realms.", near_name.c_str());
        return b;
    case SR_LANDMARK:
        std::snprintf(b, sizeof b, "Broken timbers on the shoals off %s from year %lld.",
                      near_name.c_str(), (long long)r.since);
        return b;
    default:
        std::snprintf(b, sizeof b, "Weathered site in the country beyond %s.", near_name.c_str());
        return b;
    }
}
} // namespace theme
