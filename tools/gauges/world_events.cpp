// Gauge: world events, followed day by day (tools/gauges/world_events.py builds and runs it).
// The event log tells that a war was declared; whether a siege is an event depends on the Chronicle (none before cloud U's history),
// how long a famine lasted, or whether anybody still speaks of a sack ten years on. This program steps one world a day
// at a time and writes one row per spell: kind, start, end, what began it, how it ended, and what was left of it.
//   world_events <schema> <preset.json> <seed> <years> [--plant KIND] [--player YEAR]
//   --player YEAR: from that year on a player lives in the greatest town that has an owner. The Chronicle gives votes (and what
//   else goes by days in the player's own town) only while one is joined; a history without a player has none of them.
// Row: kind \t start_day \t end_day(-1 = still on) \t began_by \t ended_by \t known_30d \t known_1y \t known_10y \t ruins_1y
//   known_*: living people who hold the event in memory 30 to 60 days, one year and ten years after it began (-1: the run ended first);
//   ruins_1y: houses of that place still in ashes a year later (-1: no place, or the run ended first).
// --plant KIND: the program goes blind to that kind of spell (the planted fault the gauge must catch).
#include <cstdio>
#include <cstring>
#include <map>
#include <string>
#include <unordered_map>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include "situations.h"

using namespace chr;

namespace {
struct Spell {
    std::string kind, began, ended;
    long start = 0, end = -1;
    EventId event = 0;
    EntityId place = 0;
    int known30d = -1, known1 = -1, known10 = -1, ruins1 = -1;
};
std::vector<Spell> g_spells;
std::string g_plant;

const char* kind_word(u16 k) {
    switch (k) {
    case EK_NONE: return "nothing named";
    case EK_WAR_DECLARED: return "a war";
    case EK_PEACE: return "a peace";
    case EK_BATTLE: return "a battle";
    case EK_SUCCESSION: return "a succession";
    case EK_SUCCESSION_CRISIS: return "a disputed crown";
    case EK_DEATH: case EK_FELL_IN_BATTLE: case EK_EXECUTION: return "a death";
    case EK_REVOLT: return "a revolt";
    case EK_SETTLEMENT_CAPTURED: return "a captured town";
    case EK_SACKED: return "a sack";
    case EK_FAMINE: return "a famine";
    case EK_PLAGUE: return "a plague";
    case EK_DROUGHT: return "a drought";
    case EK_FIRE_STARTED: case EK_BUILDING_BURNED: return "a fire";
    case EK_ALLIANCE_CALL: return "a league";
    case EK_INHERITANCE: return "a claim of blood";
    case EK_MARRIAGE_PACT: return "a marriage pact";
    case EK_CARAVAN_LOST: case EK_CARAVAN_DELAYED: return "a lost caravan";
    case EK_PLOT_FORMED: case EK_PLOT_JOINED: case EK_PLOT_REVEALED: return "a plot";
    case EK_SITUATION_OPENED: case EK_THREAT_ESCALATED: case EK_FEUD_ESCALATED: return "a quarrel or threat";
    case EK_POLICY_ENACTED: return "a decree";
    case EK_PRICE_SHOCK: return "a price jump";
    case EK_FOUNDED: return "a new realm";
    case EK_EXILE: return "an exile";
    default: return "another event";
    }
}
std::string began_by(const World& w, EventId ev) {
    if (!ev) return "nothing named";
    const Event& e = w.event(ev);
    return kind_word(e.causes[0] ? w.event(e.causes[0]).kind : (u16)EK_NONE);
}
size_t open_spell(const std::string& kind, long day, EventId ev, EntityId place, const std::string& began) {
    Spell s;
    s.kind = kind; s.start = day; s.event = ev; s.place = place; s.began = began;
    g_spells.push_back(s);
    return g_spells.size() - 1;
}
// Things that are on or off: a map key -> open spell.
struct Track {
    std::string kind;
    std::map<std::pair<u64, u64>, size_t> open;
    std::map<std::pair<u64, u64>, char> seen;
    void begin_day() { seen.clear(); }
    void on(std::pair<u64, u64> key, long day, EventId ev, EntityId place, const std::string& began) {
        if (g_plant == kind) return;
        seen[key] = 1;
        if (!open.count(key)) open[key] = open_spell(kind, day, ev, place, began);
    }
    template <class F> void end_day(long day, F how) {
        for (auto it = open.begin(); it != open.end();) {
            if (seen.count(it->first)) { ++it; continue; }
            g_spells[it->second].end = day;
            g_spells[it->second].ended = how(it->first);
            it = open.erase(it);
        }
    }
};
// Things that happen in a moment: event kind -> the word for them ("" = not followed here).
std::string point_word(const Event& e) {
    switch (e.kind) {
    case EK_BATTLE: return "battle";
    case EK_SETTLEMENT_CAPTURED: return "town captured";
    case EK_SACKED: return "sack";
    case EK_SUCCESSION: return e.subkind == SH_COUP ? "coup" : "succession";
    case EK_SUCCESSION_CRISIS: return "succession disputed";
    case EK_REVOLT: return "revolt";
    case EK_REALM_FELL: return "realm falls";
    case EK_EXECUTION: return "execution";
    case EK_EXILE: return "exile";
    case EK_CARAVAN_LOST: return "caravan raid";
    case EK_THREAT_ESCALATED: return "raiders strike";
    case EK_MONSTER_RAID: return "monster raid";
    case EK_MARRIED: return "wedding";
    case EK_FEAST: case EK_RITE: return "festival";
    case EK_ELECTION: return "election";
    case EK_TRIAL: case EK_JUDGEMENT: return "trial";
    case EK_RIOT: return "riot";
    case EK_FLOOD: return "flood";
    case EK_COLONY_FOUNDED: return "colony founded";
    case EK_ALLIANCE_CALL: return e.subkind == AC_LEAGUE_DISBANDED ? "" : "league";
    case EK_POLICY_ENACTED: return "decree";
    default: return "";
    }
}
}  // namespace

int main(int argc, char** argv) {
    if (argc < 5) { std::fprintf(stderr, "world_events <schema> <preset.json> <seed> <years> [--plant KIND] [--player YEAR]\n"); return 2; }
    long player_year = -1;
    for (int i = 5; i + 1 < argc; i += 2) {
        if (!std::strcmp(argv[i], "--plant")) g_plant = argv[i + 1];
        else if (!std::strcmp(argv[i], "--player")) player_year = std::atol(argv[i + 1]);
        else { std::fprintf(stderr, "unknown option %s\n", argv[i]); return 2; }
    }
    Knobs k; std::string err;
    std::vector<std::pair<std::string, std::string>> living = {{"politics.model", "living"}, {"economy.model", "living"}};
    if (!k.load(argv[1], argv[2], living, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return 1; }
    Chronicle ch(nullptr, 1u << 30);
    if (!ch.create(k, std::strtoull(argv[3], nullptr, 0))) { std::fprintf(stderr, "create failed\n"); return 1; }
    const long days = std::atol(argv[4]) * (long)(TICKS_PER_YEAR / TICKS_PER_DAY), Y = (long)(TICKS_PER_YEAR / TICKS_PER_DAY);
    Track war{"war", {}, {}}, siege{"siege", {}, {}}, famine{"famine", {}, {}}, plague{"plague", {}, {}}, drought{"drought", {}, {}}, fire{"fire", {}, {}};
    std::map<std::string, Track> sit;                         // situations by kind (feud, threat, plot, ...)
    std::unordered_map<u64, u64> famine_ev;                   // settlement -> its last famine event
    std::unordered_map<u64, u64> siege_ev;                    // settlement -> its last siege event; stays empty in a Chronicle that writes none
    size_t sit_cur = 0; std::vector<size_t> sit_open;
    size_t cur = 0, watch30 = 0, watch1 = 0, watch10 = 0;     // spells are in order of start, so a cursor each is enough
    for (long day = 0; day < days; ++day) {
        if (player_year >= 0 && day == player_year * Y) {
            const World& w = ch.world();
            EntityId home = 0; long most = 0;
            for (auto& x : w.settlements) if (x.owner && (long)x.population > most) { most = (long)x.population; home = x.id; }
            if (home) ch.player_join(0, home, 0, day * TICKS_PER_DAY);
            else std::fprintf(stderr, "no town for a player\n");
        }
        ch.run_until((day + 1) * TICKS_PER_DAY - 1, nullptr);
        const World& w = ch.world();
        for (; cur < w.events.size(); ++cur) {
            const Event& e = w.events[cur];
            if (e.kind == EK_FAMINE) famine_ev[e.place] = e.id;
#ifdef HAS_SIEGE_LAID                                         // set by world_events.py when core_tokens.h has the kind
            if (e.kind == EK_SIEGE_LAID) siege_ev[e.place] = e.id;
#endif
            const std::string p = point_word(e);
            if (p.empty() || p == g_plant) continue;
            const size_t i = open_spell(p, day, e.id, e.place && id_type(e.place) == T_SETTLEMENT ? e.place : 0, began_by(w, e.id));
            g_spells[i].end = day; g_spells[i].ended = "at once";
        }
        war.begin_day(); siege.begin_day(); famine.begin_day(); plague.begin_day(); drought.begin_day(); fire.begin_day();
        for (auto& t : sit) t.second.begin_day();
        for (auto& f : w.factions) {
            if (!(f.flags & FF_ALIVE)) continue;
            for (auto& x : f.wars) if (f.id < x.other) war.on({f.id, x.other}, day, x.cause, 0, x.cause && w.event(x.cause).kind != EK_WAR_DECLARED ? kind_word(w.event(x.cause).kind) : began_by(w, x.cause));
        }
        for (auto& s : w.settlements) {
            if (s.besieger && id_index(s.besieger) < w.parties.size()) {
                const Party& a = w.party(s.besieger);
                if ((a.flags & PTF_ALIVE) && a.goal == s.id && w.at_war(a.owner, s.owner)) siege.on({s.id, a.owner}, day, siege_ev[s.id], s.id, "a war");
            }
            if (s.flags & SF_FAMINE) famine.on({s.id, 0}, day, famine_ev[s.id], s.id, began_by(w, famine_ev[s.id]));
            if (s.fire_active) fire.on({s.id, s.fire_event}, day, s.fire_event, s.id, began_by(w, s.fire_event));
        }
        for (auto& p : w.provinces) {
            if (p.plague_until > w.tick) plague.on({p.id, p.plague_event}, day, p.plague_event, 0, began_by(w, p.plague_event));
            if (p.drought_until > w.tick) drought.on({p.id, p.drought_event}, day, p.drought_event, 0, began_by(w, p.drought_event));
        }
        for (; sit_cur < w.situations.size(); ++sit_cur) sit_open.push_back(sit_cur);   // rows are only ever appended
        size_t kept = 0;
        for (size_t i : sit_open) {
            const Situation& x = w.situations[i];
            if (x.state != SS_OPEN) continue;
            sit_open[kept++] = i;
            const std::string kind = std::string("situation: ") + situation_kind_token(x.kind);
            Track& t = sit[kind]; t.kind = kind;
            t.on({x.id, i}, day, x.event, x.place, began_by(w, x.event));
        }
        sit_open.resize(kept);
        war.end_day(day, [&](std::pair<u64, u64> q) {
            const bool a = w.faction(q.first).flags & FF_ALIVE, b = w.faction(q.second).flags & FF_ALIVE;
            return std::string(a && b ? "peace" : "a realm fell"); });
        siege.end_day(day, [&](std::pair<u64, u64> q) { return std::string(w.settlement(q.first).owner == q.second ? "town taken" : "lifted"); });
        famine.end_day(day, [&](std::pair<u64, u64> q) { return std::string(w.settlement(q.first).population ? "fed again" : "nobody left"); });
        plague.end_day(day, [](std::pair<u64, u64>) { return std::string("ran its course"); });
        drought.end_day(day, [](std::pair<u64, u64>) { return std::string("rain"); });
        fire.end_day(day, [](std::pair<u64, u64>) { return std::string("put out"); });
        for (auto& t : sit) t.second.end_day(day, [&](std::pair<u64, u64> q) {
            const Situation& x = w.situations[q.second];
            return std::string(x.state == SS_RESOLVED ? "resolved" : x.state == SS_MOOT ? "moot" : x.state == SS_FAILED ? "failed" : "closed"); });
        // What is left of it: once a month, who still knows the events of a year and of ten years ago.
        if (day % 30 != 29) continue;
        size_t m = watch30, a = watch1, b = watch10;
        while (watch30 < g_spells.size() && g_spells[watch30].start + 30 <= day) ++watch30;
        while (watch1 < g_spells.size() && g_spells[watch1].start + Y <= day) ++watch1;
        while (watch10 < g_spells.size() && g_spells[watch10].start + 10 * Y <= day) ++watch10;
        if (m == watch30 && a == watch1 && b == watch10) continue;
        std::unordered_map<u64, int> known;
        w.each_person([&](const Person& p) { if (p.flags & PF_ALIVE) for (auto& f : p.facts) ++known[f.event]; });
        auto count = [&](const Spell& s) { auto it = known.find(s.event); return s.event ? (it == known.end() ? 0 : it->second) : 0; };
        for (; m < watch30; ++m) g_spells[m].known30d = count(g_spells[m]);
        for (; a < watch1; ++a) { g_spells[a].known1 = count(g_spells[a]); if (g_spells[a].place) g_spells[a].ruins1 = w.settlement(g_spells[a].place).ruined; }
        for (; b < watch10; ++b) g_spells[b].known10 = count(g_spells[b]);
    }
    for (auto& s : g_spells)
        std::printf("%s\t%ld\t%ld\t%s\t%s\t%d\t%d\t%d\t%d\n", s.kind.c_str(), s.start, s.end, s.began.c_str(), s.end < 0 ? "still on" : s.ended.c_str(), s.known30d, s.known1, s.known10, s.ruins1);
    return 0;
}
