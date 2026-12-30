// Canonical serialisation, snapshot save/load and the golden state hash (SIM_CONTRACT §15, §16).
// ONE serialiser: every table is described once by a template over the archive direction, and the
// hash is computed over the same bytes a save contains (plan risk 7).
// Contract chunks, in this order: KNOB PERS HOUS SETL BLDG PROV FCTN PRTY SITE EVNT INFO RELN SITU ANML PSLT DIRV SCHD
// (BLDG and SITE since M3; ANML v1 since M4, SIM_CONTRACT v0.4 §6.13, §15.2). DIRV (player directives) is a
// staged OPTIONAL contract chunk: while the table is empty it is neither hashed nor written, so every world
// without a directive keeps its pre-directive hash and save bytes, and a save without DIRV loads as empty.
// Non-contract: JRNL (journal). MAP_ is omitted: the Map regenerates from seed + knobs and is
// immutable in M1 (no roads or depletion yet).
#include <cstdio>
#include <algorithm>
#include <cstring>
#include <utility>
#include "chronicle.h"
#include "contract.h"
#include "knobs.h"

namespace chr {
namespace {
constexpr u32 SAVE_FORMAT = 2;   // 2 = contract v0.3 (per-chunk versions, PSLT)
constexpr u16 CHUNK_CONTRACT = 1, CHUNK_OPTIONAL = 2;

struct Out {
    static constexpr bool reading = false;
    std::vector<u8> b;
    template <class T> void v(const T& x) {
        static_assert(sizeof(T) <= 8, "scalar");
        u64 u = (u64)x;
        for (size_t i = 0; i < sizeof(T); ++i) b.push_back((u8)(u >> (8 * i)));
    }
    void count(u32& n) { v(n); }
};
struct In {
    static constexpr bool reading = true;
    const u8* p = nullptr; size_t n = 0, pos = 0; bool ok = true;
    template <class T> void v(T& x) {
        if (pos + sizeof(T) > n) { ok = false; x = T(); return; }
        u64 u = 0;
        for (size_t i = 0; i < sizeof(T); ++i) u |= (u64)p[pos + i] << (8 * i);
        pos += sizeof(T);
        x = (T)u;
    }
    void count(u32& c) { v(c); if (c > (u32)(n - pos)) { ok = false; c = 0; } }   // a count can never exceed the bytes left
};
template <class A, class T> void vec_size(A& a, std::vector<T>& v) {
    u32 c = (u32)v.size(); a.count(c);
    if (A::reading) v.resize(c);
}
// RELN and INFO lists live inline (world.h InlineVec): a stored count above the cap is a corrupt row.
template <class A, class T, u32 N> void vec_size(A& a, InlineVec<T, N>& v) {
    u32 c = (u32)v.size(); a.count(c);
    if constexpr (A::reading) {
        if (c > N) { a.ok = false; c = 0; }
        v.resize(c);
    }
}
template <class A, class T, size_t N> void arr(A& a, T (&x)[N]) { for (size_t i = 0; i < N; ++i) a.v(x[i]); }

// Row I/O: one function per table row, shared by the chunk serialiser and the delta encoder.
template <class A> void ids(A& a, std::vector<EntityId>& v) { vec_size(a, v); for (auto& x : v) a.v(x); }
template <class A> void wars(A& a, std::vector<War>& v) { vec_size(a, v); for (auto& x : v) { a.v(x.other); a.v(x.kind); a.v(x.since); a.v(x.cause); } }
template <class A> void io_person(A& a, Person& p) {
    a.v(p.id); a.v(p.flags); a.v(p.created);
    a.v(p.origin_settlement); a.v(p.origin_household_slot); a.v(p.birth_tick); a.v(p.twin_index);
    a.v(p.death_tick); a.v(p.sex); a.v(p.body); a.v(p.culture); a.v(p.name_seed);
    a.v(p.lineage_seed); a.v(p.parent_seed);                                        // PERS v2 (NameRef v0.3)
    a.v(p.household); a.v(p.residence); a.v(p.location); a.v(p.party);
    a.v(p.role); a.v(p.employer); a.v(p.liege);
    arr(a, p.traits); arr(a, p.attributes);
    a.v(p.health); a.v(p.fame); a.v(p.infamy); a.v(p.wealth);
    a.v(p.office); a.v(p.plot); a.v(p.spouse); a.v(p.parent);
}
template <class A> void io_household(A& a, Household& h) {
    a.v(h.id); a.v(h.flags); a.v(h.created); a.v(h.settlement); a.v(h.household_slot);
    a.v(h.culture); a.v(h.faith); a.v(h.head);
    vec_size(a, h.members);
    for (auto& m : h.members) { a.v(m.birth_tick); a.v(m.twin_index); a.v(m.sex); a.v(m.age_band); a.v(m.role); a.v(m.flags); a.v(m.promoted_id); }
    a.v(h.dwelling); a.v(h.wealth); a.v(h.food); a.v(h.mood); a.v(h.role); a.v(h.good);
}
template <class A> void io_settlement(A& a, Settlement& s) {
    a.v(s.id); a.v(s.flags); a.v(s.created); a.v(s.name_seed); a.v(s.province); a.v(s.site);
    a.v(s.founded); a.v(s.founding_reason); a.v(s.tier); a.v(s.culture); a.v(s.faith); a.v(s.owner);
    arr(a, s.stock); arr(a, s.demand); arr(a, s.price); arr(a, s.price_smoothed);
    a.v(s.safety); a.v(s.prosperity); a.v(s.food_security); a.v(s.unrest);
    a.v(s.garrison); a.v(s.walls);
    a.v(s.x); a.v(s.z);
    arr(a, s.land); arr(a, s.yield);
    a.v(s.next_household_slot); a.v(s.besieger); a.v(s.siege_progress);
    a.v(s.fire_active); a.v(s.fire_intensity); a.v(s.fire_response); a.v(s.fire_flags);
    a.v(s.fire_burned); a.v(s.fire_started); a.v(s.fire_event); a.v(s.ruined); a.v(s.caravans); a.v(s.fire_delay);
    arr(a, s.workers);          // age-banded at the last rebuild: state, not derivable at load time
}
// BLDG v1 (M3, §6.5): contract field order; `history` rows are {event, tick, change, detail} (M3 proposal).
template <class A> void io_building(A& a, Building& b) {
    a.v(b.id); a.v(b.flags); a.v(b.created); a.v(b.settlement); a.v(b.site); a.v(b.slot); a.v(b.type);
    arr(a, b.lot); a.v(b.storeys); a.v(b.condition); a.v(b.burn); a.v(b.owner); a.v(b.built);
    a.v(b.plan_rev); a.v(b.archetype_version);
    vec_size(a, b.history);
    for (auto& m : b.history) { a.v(m.event); a.v(m.tick); a.v(m.change); a.v(m.detail); }
    a.v(b.style_culture); a.v(b.district);
}
// SITE v1 (M3, §6.9): contract field order; `stage` is [derived] (lairs) and not written.
template <class A> void io_site(A& a, Site& t) {
    a.v(t.id); a.v(t.flags); a.v(t.created); a.v(t.kind); a.v(t.biome); a.v(t.cell_x); a.v(t.cell_z);
    arr(a, t.footprint); a.v(t.plan_seed); a.v(t.plan_rev); a.v(t.archetype_version); a.v(t.condition);
    a.v(t.occupant); a.v(t.threat); a.v(t.population); a.v(t.dark);
    ids(a, t.history);
    a.v(t.hoard_value); a.v(t.sanctity); a.v(t.last_entered_tick);
}
template <class A> void io_province(A& a, Province& p) {
    a.v(p.id); a.v(p.flags); a.v(p.created); a.v(p.name_seed); a.v(p.owner); a.v(p.capital);
    ids(a, p.settlements); ids(a, p.neighbours);
    arr(a, p.resources);
    a.v(p.danger); a.v(p.plague_until); a.v(p.drought_until); a.v(p.plague_event); a.v(p.drought_event); a.v(p.biome);
}
template <class A> void io_faction(A& a, Faction& f) {
    a.v(f.id); a.v(f.flags); a.v(f.created); a.v(f.kind); a.v(f.name_seed); a.v(f.culture);
    a.v(f.lineage_seed); a.v(f.parent_seed);                                        // FCTN v2 (NameRef v0.3)
    a.v(f.parent); a.v(f.leader); a.v(f.heir); a.v(f.government); a.v(f.succession_law);
    a.v(f.treasury); a.v(f.legitimacy); a.v(f.cohesion); a.v(f.admin_capacity); a.v(f.admin_load);
    ids(a, f.settlements); wars(a, f.wars); ids(a, f.claims);
    a.v(f.capital); a.v(f.army); a.v(f.plot); a.v(f.war_weariness); a.v(f.last_succession); a.v(f.origin);
    wars(a, f.treaties);
}
template <class A> void io_party_v1(A& a, Party& p) {
    a.v(p.id); a.v(p.flags); a.v(p.created); a.v(p.kind); a.v(p.owner); a.v(p.leader);
    a.v(p.troops); a.v(p.x); a.v(p.z); a.v(p.goal); a.v(p.order); a.v(p.speed);
    a.v(p.morale); a.v(p.supplies); a.v(p.home); a.v(p.cause);
    arr(a, p.cargo); a.v(p.depart); a.v(p.arrive);
}
// PRTY v2 (M4, §6.8): adds notables list and guard/combat strength.
template <class A> void io_party(A& a, Party& p) {
    a.v(p.id); a.v(p.flags); a.v(p.created); a.v(p.kind); a.v(p.owner); a.v(p.leader);
    ids(a, p.notables);
    a.v(p.troops); a.v(p.x); a.v(p.z); a.v(p.goal); a.v(p.order); a.v(p.speed);
    a.v(p.strength);
    a.v(p.morale); a.v(p.supplies); a.v(p.home); a.v(p.cause);
    arr(a, p.cargo); a.v(p.depart); a.v(p.arrive);
}
template <class A> void io_event(A& a, Event& e) {
    a.v(e.id); a.v(e.tick); a.v(e.kind); a.v(e.subkind); a.v(e.place);
    for (auto& x : e.actors) { a.v(x.id); a.v(x.role); }
    a.v(e.causes[0]); a.v(e.causes[1]); a.v(e.magnitude); a.v(e.base_importance);
    a.v(e.payload[0]); a.v(e.payload[1]); a.v(e.flags); a.v(e.origin);
    a.v(e.deed_kind);                                                               // EVNT v2
}
template <class A> void io_facts(A& a, Person& p) {
    vec_size(a, p.facts);
    for (auto& f : p.facts) { a.v(f.event); a.v(f.subject); a.v(f.valence); a.v(f.salience); a.v(f.hops); a.v(f.learned); }
}
template <class A> void io_rels(A& a, Person& p) {
    vec_size(a, p.rels);
    for (auto& r : p.rels) { a.v(r.to); a.v(r.opinion); a.v(r.familiarity); a.v(r.bonds); }
}
template <class A> void io_situation_v2(A& a, Situation& s) {
    a.v(s.id); a.v(s.flags); a.v(s.created); a.v(s.kind);
    arr(a, s.wanting); arr(a, s.subjects);
    a.v(s.place); a.v(s.urgency); a.v(s.due); a.v(s.stakes); a.v(s.causes[0]); a.v(s.causes[1]);
    a.v(s.state); a.v(s.event);
    a.v(s.subkind); a.v(s.strikes); a.v(s.ladder);                                  // SITU v2
}
// SITU v3 (M4, §6.11): adds goal predicate, clock_start, and close_event.
template <class A> void io_situation(A& a, Situation& s) {
    a.v(s.id); a.v(s.flags); a.v(s.created); a.v(s.kind);
    arr(a, s.wanting); arr(a, s.subjects);
    a.v(s.place); a.v(s.urgency); a.v(s.due); a.v(s.stakes); a.v(s.causes[0]); a.v(s.causes[1]);
    a.v(s.state); a.v(s.event);
    a.v(s.predicate.op); a.v(s.predicate.target); a.v(s.predicate.field); a.v(s.predicate.cmp); a.v(s.predicate.value);
    a.v(s.subkind); a.v(s.strikes); a.v(s.ladder);
    a.v(s.clock_start); a.v(s.close_event);
}
// ANML v1 (M4, SIM_CONTRACT v0.4 §6.13): 76 bytes fixed width, 16 little-endian scalars, bare u32 name_seed.
template <class A> void io_animal(A& a, Animal& n) {
    a.v(n.id); a.v(n.flags); a.v(n.created);
    a.v(n.species); a.v(n.kind); a.v(n.owner); a.v(n.home); a.v(n.location);
    a.v(n.name_seed); a.v(n.birth_tick); a.v(n.death_tick);
    a.v(n.bold); a.v(n.hot); a.v(n.health); a.v(n.value); a.v(n.count);
}
template <class A> void io_slot(A& a, PlayerSlot& s) {
    a.v(s.slot); a.v(s.person); a.v(s.joined); a.v(s.focus_province); a.v(s.last_client_seq); a.v(s.flags);
    a.v(s.compression);
}

// DIRV v1 (player directives, staged optional chunk): one row per active directive, sorted by faction.
template <class A> void io_directive(A& a, Directive& d) {
    a.v(d.faction); a.v(d.kind); a.v(d.issuer); a.v(d.since); a.v(d.until); a.v(d.target); a.v(d.event);
}

template <class A> void pers(A& a, World& w) {
    vec_size(a, w.persons);
    for (auto& p : w.persons) io_person(a, p);
    vec_size(a, w.hpersons);                        // canonical order: ascending id (horder)
    if constexpr (A::reading) { for (auto& p : w.hpersons) io_person(a, p); w.rebuild_hp_index(); }
    else for (u32 k : w.horder) io_person(a, w.hpersons[k]);
}
template <class A> void hous(A& a, World& w) { vec_size(a, w.households); for (auto& h : w.households) io_household(a, h); }
template <class A> void setl(A& a, World& w) { vec_size(a, w.settlements); for (auto& s : w.settlements) io_settlement(a, s); }
template <class A> void bldg(A& a, World& w) { vec_size(a, w.buildings); for (auto& b : w.buildings) io_building(a, b); }
template <class A> void site(A& a, World& w) { vec_size(a, w.sites); for (auto& t : w.sites) io_site(a, t); }
template <class A> void prov(A& a, World& w) { vec_size(a, w.provinces); for (auto& p : w.provinces) io_province(a, p); }
template <class A> void fctn(A& a, World& w) { vec_size(a, w.factions); for (auto& f : w.factions) io_faction(a, f); }
template <class A> void prty(A& a, World& w) { vec_size(a, w.parties); for (auto& p : w.parties) io_party(a, p); }
template <class A> void evnt(A& a, World& w) { vec_size(a, w.events); for (auto& e : w.events) io_event(a, e); }
// Side tables keyed by person, in ascending person ID (serial persons first, then hashed).
template <class A> void info(A& a, World& w) { w.each_person([&](Person& p) { io_facts(a, p); }); }
template <class A> void reln(A& a, World& w) { w.each_person([&](Person& p) { io_rels(a, p); }); }
template <class A> void situ(A& a, World& w) { vec_size(a, w.situations); for (auto& s : w.situations) io_situation(a, s); }
template <class A> void anml(A& a, World& w) { vec_size(a, w.animals); for (auto& n : w.animals) io_animal(a, n); }
template <class A> void pslt(A& a, World& w) { vec_size(a, w.slots); for (auto& s : w.slots) io_slot(a, s); }
template <class A> void dirv(A& a, World& w) { vec_size(a, w.directives); for (auto& d : w.directives) io_directive(a, d); }
// TDAY v1 (a player's town, its year reckoned day by day): by town.
template <class A> void town_days(A& a, World& w) {
    vec_size(a, w.town_days);
    for (auto& r : w.town_days) { a.v(r.town); a.v(r.since); }
    if constexpr (A::reading) for (auto& r : w.town_days) if (id_type(r.town) != T_SETTLEMENT || id_index(r.town) >= w.settlements.size()) a.ok = false;
}
template <class A> void news(A& a, World& w) {
    vec_size(a, w.news);
    for (auto& n : w.news) { a.v(n.event); a.v(n.agent); a.v(n.place); a.v(n.since); a.v(n.change); a.v(n.salience); a.v(n.reach); }
}
template <class A> void heir(A& a, World& w) {
    vec_size(a, w.heirs);
    for (auto& h : w.heirs) { a.v(h.person); a.v(h.parent); a.v(h.since); a.v(h.was); for (auto& x : h.name) a.v(x); }
}
// RWTH v1 (cloud WE, staged optional chunk): the weather on the roads as the host last told it; one row.
template <class A> void rwth(A& a, World& w) {
    RoadWeather& r = w.road_weather;
    a.v(r.known); a.v(r.pass); a.v(r.why); a.v(r.haul_loss); a.v(r.host_loss); a.v(r.since);
    if constexpr (A::reading) {                                   // the same bounds as OP_ROAD_WEATHER's: `why` indexes an array
        const bool why = r.why == CH_WEATHER || r.why == CH_MUD || r.why == CH_SNOW || r.why == CH_STORM;
        if (r.known > 1 || r.pass >= RP_COUNT || !why || r.haul_loss > 10000 || r.host_loss > 10000) a.ok = false;
    }
}
// PLCE v1 (a player's place, staged optional chunk): founding order.
template <class A> void io_place(A& a, Place& p) {
    a.v(p.settlement); a.v(p.founder); a.v(p.slot); a.v(p.since); a.v(p.homes); a.v(p.hearth); a.v(p.fenced); a.v(p.road_m);
    a.v(p.last_came); a.v(p.last_left); a.v(p.last_raid); a.v(p.last_help); a.v(p.came); a.v(p.left);
    vec_size(a, p.settlers);
    for (auto& s : p.settlers) { a.v(s.household); a.v(s.from); a.v(s.reason); a.v(s.tick); a.v(s.event); }
    u32 n = (u32)p.name.size(); a.count(n);
    if (A::reading) p.name.resize(n);
    for (u32 i = 0; i < n; ++i) { u8 ch = (u8)p.name[i]; a.v(ch); p.name[i] = (char)ch; }
}
template <class A> void plce(A& a, World& w) { vec_size(a, w.places); for (auto& p : w.places) io_place(a, p); }
template <class A> void schd(A& a, World& w) {
    a.v(w.tick); a.v(w.next_tick);
    vec_size(a, w.reactions);
    for (auto& r : w.reactions) { a.v(r.target); a.v(r.cause); a.v(r.seq); a.v(r.kind); a.v(r.due); }
    a.v(w.reaction_seq);
    u64 jc = (u64)w.journal_cursor; a.v(jc); w.journal_cursor = (size_t)jc;
}
template <class A> void knob(A& a, World& w) {
    u32 n = (u32)w.knob_text.size(); a.count(n);
    if (A::reading) w.knob_text.resize(n);
    for (u32 i = 0; i < n; ++i) { u8 ch = (u8)w.knob_text[i]; a.v(ch); w.knob_text[i] = (char)ch; }
}
template <class A> void jrnl(A& a, World& w) {
    vec_size(a, w.journal);
    for (auto& j : w.journal) {
        a.v(j.arrival); a.v(j.slot); a.v(j.seq); a.v(j.kind); arr(a, j.payload);   // JRNL v2: slot, ext
        u32 n = (u32)j.ext.size(); a.count(n);
        if (A::reading) j.ext.resize(n);
        for (auto& x : j.ext) a.v(x);
    }
}

// Chunk table: contract order (§15.1; PSLT after SITU, before SCHD) and per-chunk format versions.
struct ChunkDef { const char* tag; u16 version; void (*out)(Out&, World&); void (*in)(In&, World&); bool contract; bool optional = false; };
const ChunkDef kChunks[] = {
    {"KNOB", 2, knob<Out>, knob<In>, true},   // v2: world-scope knobs only (§13.1)
    {"PERS", 2, pers<Out>, pers<In>, true},   // v2: lineage_seed, parent_seed
    {"HOUS", 1, hous<Out>, hous<In>, true},
    {"SETL", 1, setl<Out>, setl<In>, true},
    {"BLDG", 1, bldg<Out>, bldg<In>, true},   // M3 (staged until now, §6.1): Building table
    {"PROV", 1, prov<Out>, prov<In>, true},
    {"FCTN", 2, fctn<Out>, fctn<In>, true},   // v2: lineage_seed, parent_seed
    {"PRTY", 2, prty<Out>, prty<In>, true},   // v2 (M4): notables, strength
    {"SITE", 1, site<Out>, site<In>, true},   // M3 (staged until now, §6.1): Site table
    {"EVNT", 2, evnt<Out>, evnt<In>, true},   // v2: deed_kind
    {"INFO", 1, info<Out>, info<In>, true},
    {"RELN", 1, reln<Out>, reln<In>, true},
    {"SITU", 3, situ<Out>, situ<In>, true},   // v3 (M4): predicate, clock_start, close_event
    {"ANML", 1, anml<Out>, anml<In>, true},   // v1 (M4, §6.13): 76-byte fixed width, 16 scalars
    {"PSLT", 1, pslt<Out>, pslt<In>, true},   // v0.3
    {"DIRV", 1, dirv<Out>, dirv<In>, true, true},   // staged optional (player directives): absent while empty
    {"NEWS", 1, news<Out>, news<In>, true, true},   // optional (a player's deeds on the road): absent while empty
    {"TDAY", 1, town_days<Out>, town_days<In>, true, true},   // optional (a player's town day by day): absent while empty
    {"HEIR", 1, heir<Out>, heir<In>, true, true},   // optional (a player's heir plays on): absent while empty
    {"RWTH", 1, rwth<Out>, rwth<In>, true, true},   // staged optional (§20.18): absent until a host tells the weather
    {"PLCE", 1, plce<Out>, plce<In>, true, true},   // staged optional (a player's place, §20.19): absent while empty
    {"SCHD", 1, schd<Out>, schd<In>, true},
    {"JRNL", 2, jrnl<Out>, jrnl<In>, false},  // v2: slot, ext
};

// Field-recording archive for the delta encoder: every scalar written is one field.
struct Rec : Out {
    std::vector<u32> marks;
    template <class T> void v(const T& x) { marks.push_back((u32)b.size()); Out::v(x); }
    void count(u32& n) { v(n); }
};

// An optional chunk (DIRV, PLCE) that holds no rows is not part of the world: not hashed, not saved, not in a delta.
bool chunk_absent(const ChunkDef& d, const World& w) {
    if (!d.optional) return false;
    if (std::memcmp(d.tag, "DIRV", 4) == 0) return w.directives.empty();
    if (std::memcmp(d.tag, "NEWS", 4) == 0) return w.news.empty();
    if (std::memcmp(d.tag, "PLCE", 4) == 0) return w.places.empty();
    if (std::memcmp(d.tag, "TDAY", 4) == 0) return w.town_days.empty();
    if (std::memcmp(d.tag, "HEIR", 4) == 0) return w.heirs.empty();
    return !w.road_weather.known;                                // RWTH
}
u32 fourcc(const char* t) { return (u32)(u8)t[0] | (u32)(u8)t[1] << 8 | (u32)(u8)t[2] << 16 | (u32)(u8)t[3] << 24; }
u64 hash_chunk(const char* tag, const std::vector<u8>& b) {
    u64 h = mix64(fourcc(tag));
    for (size_t i = 0; i < b.size(); i += 8) {
        u64 word = 0;
        for (size_t k = 0; k < 8 && i + k < b.size(); ++k) word |= (u64)b[i + k] << (8 * k);
        h = mix64(h ^ word);
    }
    return h;
}
u32 crc32(const u8* p, size_t n) {
    u32 c = 0xFFFFFFFFu;
    for (size_t i = 0; i < n; ++i) {
        c ^= p[i];
        for (int k = 0; k < 8; ++k) c = (c >> 1) ^ (0xEDB88320u & (0u - (c & 1u)));
    }
    return ~c;
}
void put_str(Out& o, const std::string& s) { u32 n = (u32)s.size(); o.v(n); for (char ch : s) o.v((u8)ch); }
bool get_str(In& in, std::string& s) {
    u32 n = 0; in.count(n); if (!in.ok) return false;
    s.assign((const char*)in.p + in.pos, n); in.pos += n; return true;
}
const char kMagic[8] = {'R', 'L', 'M', 'S', 'A', 'V', 'E', 0};
u64 world_state_hash(const World& w_in, std::vector<ChunkHash>* chunks) {
    u64 H = mix64(((u64)CONTRACT_VERSION_MAJOR << 32 | CONTRACT_VERSION_MINOR) ^ w_in.R.seed);
    World& w = const_cast<World&>(w_in);                      // Out never mutates
    for (auto& d : kChunks) {
        if (!d.contract || chunk_absent(d, w)) continue;
        Out o;
        d.out(o, w);
        u64 h = hash_chunk(d.tag, o.b);
        H = mix64(H ^ h);
        if (chunks) { ChunkHash c; for (int i = 0; i < 4; ++i) c.tag[i] = d.tag[i]; c.tag[4] = 0; c.hash = h; chunks->push_back(c); }
    }
    return H;
}
} // namespace

u64 Chronicle::state_hash(std::vector<ChunkHash>* chunks) const {
    return world_state_hash(w_, chunks);
}

std::vector<u8> Chronicle::save_bytes() const {
    World& w = const_cast<World&>(w_);
    Out o;
    for (char ch : kMagic) o.v((u8)ch);
    o.v(SAVE_FORMAT); o.v((u16)CONTRACT_VERSION_MAJOR); o.v((u16)CONTRACT_VERSION_MINOR);
    // Header: seed, tick, theme, build, canonical knob table, journal cursor, state hash.
    o.v(w.R.seed); o.v(w.tick);
    put_str(o, "fantasy"); put_str(o, "chronicle m4+v0.4");
    put_str(o, w.knob_text);
    o.v((u64)w.journal_cursor); o.v(state_hash(nullptr));
    for (auto& d : kChunks) {
        if (chunk_absent(d, w)) continue;
        Out c;
        d.out(c, w);
        o.v(fourcc(d.tag)); o.v(d.version); o.v((u16)(d.contract ? CHUNK_CONTRACT : CHUNK_OPTIONAL));
        o.v((u64)c.b.size()); o.v(crc32(c.b.data(), c.b.size()));
        o.b.insert(o.b.end(), c.b.begin(), c.b.end());
    }
    return o.b;
}

bool Chronicle::save(const std::string& path) const {
    std::vector<u8> b = save_bytes();
    FILE* f = std::fopen(path.c_str(), "wb");
    if (!f) return false;
    bool ok = std::fwrite(b.data(), 1, b.size(), f) == b.size();
    return std::fclose(f) == 0 && ok;
}

bool Chronicle::peek(const std::vector<u8>& b, u64& seed, Tick& tick) {
    In in; in.p = b.data(); in.n = b.size();
    if (b.size() < 16 || std::memcmp(b.data(), kMagic, 8) != 0) return false;
    in.pos = 8;
    u32 fmt; u16 ma, mi; in.v(fmt); in.v(ma); in.v(mi); in.v(seed); in.v(tick);
    return in.ok;
}

bool Chronicle::load_bytes(const std::vector<u8>& b, const std::string& schema_path, std::string& err) {
    In in; in.p = b.data(); in.n = b.size();
    if (b.size() < 16 || std::memcmp(b.data(), kMagic, 8) != 0) { err = "not a RLMSAVE file"; return false; }
    in.pos = 8;
    u32 fmt = 0; u16 ma = 0, mi = 0; in.v(fmt); in.v(ma); in.v(mi);
    if (fmt != SAVE_FORMAT) { err = "unknown save format"; return false; }
    if (ma != CONTRACT_VERSION_MAJOR) { err = "contract major mismatch (save " + std::to_string(ma) + ", build " + std::to_string(CONTRACT_VERSION_MAJOR) + ")"; return false; }
    if (mi > CONTRACT_VERSION_MINOR) { err = "save is from a newer contract minor"; return false; }
    u64 seed = 0; Tick tick = 0; std::string theme, build, knobs_text;
    in.v(seed); in.v(tick);
    if (!get_str(in, theme) || !get_str(in, build) || !get_str(in, knobs_text)) { err = "truncated header"; return false; }
    u64 jc = 0, hash = 0; in.v(jc); in.v(hash);
    if (!in.ok) { err = "truncated header"; return false; }
    // The Map, routes and culture means regenerate from seed + the stored knob table (worldgen);
    // every contract table is then replaced by the snapshot.
    Knobs k;
    if (!k.load_resolved(schema_path, knobs_text, err)) return false;
    if (!create(k, seed)) { err = "world data: " + w_.wd_error; return false; }
    bool knobs_upgraded = false;   // the save's knob table is a strict subset of today's (knobs appended since)
    if (w_.knob_text != knobs_text) {
        bool legacy_subset_ok = false;
        {
            // Older saves predate later schema knobs (pre-0.4: world.generator, biomes.climate_fidelity; same-minor
            // saves from a released build such as m3-0.1 or the 2026-12-18 playtest: every knob appended since):
            // accept when every saved line round-trips identically inside the upgraded canonical knob table.
            legacy_subset_ok = true;
            size_t pos = 0;
            while (pos < knobs_text.size()) {
                size_t nl = knobs_text.find('\n', pos);
                if (nl == std::string::npos) nl = knobs_text.size();
                std::string line = knobs_text.substr(pos, nl - pos);
                pos = nl < knobs_text.size() ? nl + 1 : knobs_text.size();
                if (line.empty()) continue;
                std::string needle = line + '\n';
                size_t hit = w_.knob_text.find(needle);
                bool ok_line = (hit != std::string::npos) && (hit == 0 || w_.knob_text[hit - 1] == '\n');
                if (!ok_line) { legacy_subset_ok = false; break; }
            }
        }
        if (!legacy_subset_ok) { err = "knob table does not round-trip through the schema"; return false; }
        knobs_upgraded = true;
    }
    const std::string canonical_knobs = w_.knob_text;
    World& w = w_;
    w.persons.clear(); w.hpersons.clear(); w.households.clear(); w.settlements.clear(); w.provinces.clear();
    w.factions.clear(); w.parties.clear(); w.situations.clear(); w.events.clear(); w.reactions.clear(); w.journal.clear();
    w.slots.clear(); w.buildings.clear(); w.sites.clear(); w.animals.clear(); w.directives.clear();
    w.road_weather = RoadWeather{};
    w.places.clear();
    bool staged_missing = false, sites_missing = false, anml_missing = false;
    for (auto& d : kChunks) {
        u32 cc = 0; u16 ver = 0, flags = 0; u64 len = 0; u32 crc = 0;
        const size_t at = in.pos;
        in.v(cc); in.v(ver); in.v(flags); in.v(len); in.v(crc);
        // A save written before a staged table landed (§6.1) simply lacks its chunk: BLDG/SITE (M3)
        // and ANML (M4) are migrated deterministically from the loaded world below.
        if (cc != fourcc(d.tag) && (std::memcmp(d.tag, "BLDG", 4) == 0 || std::memcmp(d.tag, "SITE", 4) == 0)) {
            in.pos = at; in.ok = true; staged_missing = true; sites_missing = true; continue;
        }
        if (cc != fourcc(d.tag) && std::memcmp(d.tag, "ANML", 4) == 0) {
            in.pos = at; in.ok = true; staged_missing = true; anml_missing = true; continue;
        }
        // An optional chunk (DIRV) is written only when it has rows: absent = empty table, nothing to migrate,
        // and the hash check below still applies (an empty DIRV is not hashed either).
        if (d.optional && (!in.ok || cc != fourcc(d.tag))) { in.pos = at; in.ok = true; continue; }
        if (!in.ok || in.pos + len > in.n) { err = std::string("truncated chunk ") + d.tag; return false; }
        if (cc != fourcc(d.tag)) { err = std::string("expected chunk ") + d.tag; return false; }
        if (crc32(in.p + in.pos, (size_t)len) != crc) { err = std::string("crc mismatch in ") + d.tag; return false; }
        In c; c.p = in.p + in.pos; c.n = (size_t)len;
        if (ver == d.version) {
            d.in(c, w);
        } else if (std::memcmp(d.tag, "PRTY", 4) == 0 && ver == 1) {
            // Pre-M4 PRTY v1 -> v2 migration: populate default notables={} and strength=troops*morale.
            vec_size(c, w.parties);
            for (auto& p : w.parties) { io_party_v1(c, p); p.strength = fx_mul(fx_from_int(p.troops), p.morale); }
            staged_missing = true;
        } else if (std::memcmp(d.tag, "SITU", 4) == 0 && ver == 2) {
            // Pre-M4 SITU v2 -> v3 migration: zero-init predicate/close_event, clock_start=created.
            vec_size(c, w.situations);
            for (auto& s : w.situations) { io_situation_v2(c, s); s.clock_start = s.created; }
            staged_missing = true;
        } else {
            err = std::string("unsupported version of chunk ") + d.tag;
            return false;
        }
        if (!c.ok || c.pos != c.n) { err = std::string("malformed chunk ") + d.tag; return false; }
        in.pos += (size_t)len;
    }
    if (mi < CONTRACT_VERSION_MINOR) w.knob_text = canonical_knobs;
    if (sites_missing) {                                    // pre-M3 save: migrate (sites.cpp generate_sites)
        w.rebuild_derived();
        for (auto& s : w.settlements) s.site = 0;
        generate_sites(w);
        for (auto& s : w.settlements) if (s.ruined) w.buildings_burned(s.id, s.ruined, s.fire_event);
    }
    if (anml_missing) {                                     // pre-M4 save: migrate ANML (animals.cpp generate_animals)
        w.rebuild_derived();
        generate_animals(w);
    }
    w.rebuild_derived();
    if (staged_missing || mi < CONTRACT_VERSION_MINOR) return true;
    // A same-minor save with an older knob table is still checked against its own hash (the KNOB chunk holds the
    // saved table), then takes today's canonical table so its next save and hash carry every knob.
    if (state_hash(nullptr) != hash) { err = "state hash after load differs from the saved hash"; return false; }
    if (knobs_upgraded) w.knob_text = canonical_knobs;
    return true;
}

// ---- Delta encoders (MULTIPLAYER_READY §4, SIM_CONTRACT §20.5 and §19.1 item 17) ----
// A delta turns a base world into a newer one. Every contract chunk is a table of rows keyed by
// EntityId (person, household, ...; INFO/RELN rows are a person's facts/relations; PSLT by slot;
// KNOB, SCHD and JRNL are one row, key 0). A changed row is sent either as a field patch (bit mask over
// the row's scalars + the changed scalars) or, when its shape changed (a list grew) or it is new, whole.
// Tables are append-only (no row is ever deleted), so there is no removal record. Rows are written
// with the same row I/O as the save, so delta(base -> cur) applied to base is byte-identical to cur.
// Versioned per chunk (§15.3, §20.5): each table in a delta carries its chunk's version from kChunks, so
// bumping a chunk version bumps its encoder, and apply_delta refuses a table written by another version
// (format DLT2; DLT1 had no versions).
namespace {
struct RowTable {
    const char* tag;
    void (*keys)(World&, std::vector<u64>&);
    bool (*has)(World&, u64);
    void (*put)(Rec&, World&, u64);
    bool (*get)(In&, World&, u64, bool exists);
};
template <class T> bool dense_has(const std::vector<T>& v, u64 key) { return key && id_index((EntityId)key) < v.size(); }
template <class T> T& dense_row(std::vector<T>& v, u64 key, bool exists, bool& ok) {
    if (!exists) { ok = id_index((EntityId)key) == v.size(); v.emplace_back(); return v.back(); }   // append-only
    return v[id_index((EntityId)key)];
}
template <class T> void dense_keys(const std::vector<T>& v, std::vector<u64>& out) { for (auto& x : v) out.push_back((u64)x.id); }
#define CHR_DENSE(TAG, VEC, IO)                                                                                  \
    RowTable{TAG, [](World& w, std::vector<u64>& k) { dense_keys(w.VEC, k); },                                  \
             [](World& w, u64 key) { return dense_has(w.VEC, key); },                                           \
             [](Rec& r, World& w, u64 key) { IO(r, w.VEC[id_index((EntityId)key)]); },                          \
             [](In& in, World& w, u64 key, bool ex) { bool ok = true; auto& row = dense_row(w.VEC, key, ex, ok); IO(in, row); return ok && row.id == (decltype(row.id))key; }}
const RowTable kRowTables[] = {
    RowTable{"KNOB", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { knob(r, w); }, [](In& in, World& w, u64, bool) { knob(in, w); return true; }},
    RowTable{"PERS", [](World& w, std::vector<u64>& k) { w.each_person([&](Person& p) { k.push_back(p.id); }); },
             [](World& w, u64 key) { return w.person_exists((EntityId)key); },
             [](Rec& r, World& w, u64 key) { io_person(r, w.person((EntityId)key)); },
             [](In& in, World& w, u64 key, bool ex) {
                 if (ex) { io_person(in, w.person((EntityId)key)); return true; }
                 Person p; io_person(in, p);
                 if (p.id != (EntityId)key) return false;
                 if (p.flags & PF_HASHED) { w.hpersons.push_back(std::move(p)); w.hp_index_insert((u32)w.hpersons.size() - 1); return true; }
                 if (id_index(p.id) != w.persons.size()) return false;
                 w.persons.push_back(std::move(p));
                 return true;
             }},
    CHR_DENSE("HOUS", households, io_household),
    CHR_DENSE("SETL", settlements, io_settlement),
    CHR_DENSE("BLDG", buildings, io_building),
    CHR_DENSE("PROV", provinces, io_province),
    CHR_DENSE("FCTN", factions, io_faction),
    CHR_DENSE("PRTY", parties, io_party),
    CHR_DENSE("SITE", sites, io_site),
    CHR_DENSE("EVNT", events, io_event),
    RowTable{"INFO", [](World& w, std::vector<u64>& k) { w.each_person([&](Person& p) { k.push_back(p.id); }); },
             [](World& w, u64 key) { return w.person_exists((EntityId)key); },
             [](Rec& r, World& w, u64 key) { io_facts(r, w.person((EntityId)key)); },
             [](In& in, World& w, u64 key, bool) { if (!w.person_exists((EntityId)key)) return false; io_facts(in, w.person((EntityId)key)); return true; }},
    RowTable{"RELN", [](World& w, std::vector<u64>& k) { w.each_person([&](Person& p) { k.push_back(p.id); }); },
             [](World& w, u64 key) { return w.person_exists((EntityId)key); },
             [](Rec& r, World& w, u64 key) { io_rels(r, w.person((EntityId)key)); },
             [](In& in, World& w, u64 key, bool) { if (!w.person_exists((EntityId)key)) return false; io_rels(in, w.person((EntityId)key)); return true; }},
    CHR_DENSE("SITU", situations, io_situation),
    CHR_DENSE("ANML", animals, io_animal),
    RowTable{"PSLT", [](World& w, std::vector<u64>& k) { for (auto& s : w.slots) k.push_back(s.slot); },
             [](World& w, u64 key) { return w.slot_row((u8)key) != nullptr; },
             [](Rec& r, World& w, u64 key) { io_slot(r, *w.slot_row((u8)key)); },
             [](In& in, World& w, u64 key, bool ex) {
                 if (ex) { io_slot(in, *w.slot_row((u8)key)); return true; }
                 PlayerSlot s; io_slot(in, s);
                 auto it = std::lower_bound(w.slots.begin(), w.slots.end(), s.slot, [](const PlayerSlot& x, u8 v) { return x.slot < v; });
                 w.slots.insert(it, s);
                 return s.slot == (u8)key;
             }},
    // DIRV (optional): the whole table is one row (key 0), sent only when the base or the target has directives.
    RowTable{"DIRV", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { dirv(r, w); }, [](In& in, World& w, u64, bool) { dirv(in, w); return true; }},
    RowTable{"NEWS", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { news(r, w); }, [](In& in, World& w, u64, bool) { news(in, w); return true; }},
    RowTable{"TDAY", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { town_days(r, w); }, [](In& in, World& w, u64, bool) { town_days(in, w); return true; }},
    RowTable{"HEIR", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { heir(r, w); }, [](In& in, World& w, u64, bool) { heir(in, w); return true; }},
    // RWTH (optional): one row, sent only when the base or the target knows the weather on the roads.
    RowTable{"RWTH", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { rwth(r, w); }, [](In& in, World& w, u64, bool) { rwth(in, w); return true; }},
    RowTable{"PLCE", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { plce(r, w); }, [](In& in, World& w, u64, bool) { plce(in, w); return true; }},
    RowTable{"SCHD", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { schd(r, w); }, [](In& in, World& w, u64, bool) { schd(in, w); return true; }},
    RowTable{"JRNL", [](World&, std::vector<u64>& k) { k.push_back(0); }, [](World&, u64) { return true; },
             [](Rec& r, World& w, u64) { jrnl(r, w); }, [](In& in, World& w, u64, bool) { jrnl(in, w); return true; }},
};
#undef CHR_DENSE
enum : u8 { DM_PATCH = 0, DM_FULL = 1 };
constexpr u32 kDeltaMagic = 0x32544C44;   // "DLT2": per-table chunk versions
bool optional_table(const RowTable& t) {
    return std::memcmp(t.tag, "DIRV", 4) == 0 || std::memcmp(t.tag, "NEWS", 4) == 0 || std::memcmp(t.tag, "TDAY", 4) == 0 || std::memcmp(t.tag, "HEIR", 4) == 0 || std::memcmp(t.tag, "RWTH", 4) == 0 || std::memcmp(t.tag, "PLCE", 4) == 0;
}
bool table_empty(const RowTable& t, const World& w) {
    if (std::memcmp(t.tag, "DIRV", 4) == 0) return w.directives.empty();
    if (std::memcmp(t.tag, "NEWS", 4) == 0) return w.news.empty();
    if (std::memcmp(t.tag, "PLCE", 4) == 0) return w.places.empty();
    if (std::memcmp(t.tag, "TDAY", 4) == 0) return w.town_days.empty();
    if (std::memcmp(t.tag, "HEIR", 4) == 0) return w.heirs.empty();
    return !w.road_weather.known;                                // RWTH
}
// True when the next table header in `in` is not `t` (an optional table left out of the delta).
bool table_skipped(const RowTable& t, const In& in) {
    if (!optional_table(t)) return false;
    In peek = in; u32 cc = 0; peek.v(cc);
    return !peek.ok || cc != fourcc(t.tag);
}
u16 chunk_version(const char* tag) {
    for (auto& d : kChunks) if (std::memcmp(d.tag, tag, 4) == 0) return d.version;
    return 0;
}
void put_bytes(Out& o, const u8* p, size_t n) { o.v((u32)n); o.b.insert(o.b.end(), p, p + n); }
bool get_bytes(In& in, std::vector<u8>& out) {
    u32 n = 0; in.count(n); if (!in.ok) return false;
    out.assign(in.p + in.pos, in.p + in.pos + n); in.pos += n; return true;
}
// Field i of a recorded row = bytes [marks[i], marks[i+1]).
size_t field_end(const Rec& r, size_t i) { return i + 1 < r.marks.size() ? r.marks[i + 1] : r.b.size(); }
} // namespace

std::vector<u8> Chronicle::encode_delta(const Chronicle& base_c, DeltaStats* st) const {
    World& base = const_cast<World&>(base_c.w_);
    World& cur = const_cast<World&>(w_);
    Out o;
    o.v(kDeltaMagic); o.v(base.tick); o.v(cur.tick); o.v(base_c.state_hash(nullptr)); o.v(state_hash(nullptr));
    DeltaStats s;
    for (auto& t : kRowTables) {
        if (optional_table(t) && table_empty(t, base) && table_empty(t, cur)) continue;
        std::vector<u64> keys; t.keys(cur, keys);
        Out body; u32 nrows = 0;
        for (u64 key : keys) {
            Rec nr; t.put(nr, cur, key);
            bool had = t.has(base, key);
            if (had) {
                Rec br; t.put(br, base, key);
                if (br.b == nr.b) continue;
                if (br.marks.size() == nr.marks.size()) {
                    u32 F = (u32)nr.marks.size();
                    std::vector<u8> mask((F + 7) / 8, 0);
                    Out fields;
                    for (u32 i = 0; i < F; ++i) {
                        size_t b0 = br.marks[i], b1 = field_end(br, i), n0 = nr.marks[i], n1 = field_end(nr, i);
                        if (b1 - b0 == n1 - n0 && std::memcmp(br.b.data() + b0, nr.b.data() + n0, n1 - n0) == 0) continue;
                        mask[i / 8] |= (u8)(1u << (i % 8));
                        fields.v((u8)(n1 - n0));                  // a scalar is at most 8 bytes
                        fields.b.insert(fields.b.end(), nr.b.begin() + (long)n0, nr.b.begin() + (long)n1);
                    }
                    body.v(key); body.v(DM_PATCH); body.v(F);
                    body.b.insert(body.b.end(), mask.begin(), mask.end());
                    put_bytes(body, fields.b.data(), fields.b.size());
                    ++nrows; ++s.patched;
                    continue;
                }
            }
            body.v(key); body.v(DM_FULL); put_bytes(body, nr.b.data(), nr.b.size());
            ++nrows; ++(had ? s.reshaped : s.added);
        }
        o.v(fourcc(t.tag)); o.v(chunk_version(t.tag)); o.v(nrows); put_bytes(o, body.b.data(), body.b.size());
    }
    s.bytes = o.b.size();
    if (st) *st = s;
    return o.b;
}

bool Chronicle::apply_delta(const std::vector<u8>& d, std::string& err) {
    In in; in.p = d.data(); in.n = d.size();
    u32 magic = 0; Tick bt = 0, ct = 0; u64 bh = 0, ch = 0;
    in.v(magic); in.v(bt); in.v(ct); in.v(bh); in.v(ch);
    if (!in.ok || magic != kDeltaMagic) { err = "not a delta"; return false; }
    if (bt != w_.tick || bh != state_hash(nullptr)) { err = "delta base does not match this world"; return false; }
    // Pre-validate every table header, chunk version, and framing before copying or mutating World (§20.5).
    {
        In scan = in;
        for (auto& t : kRowTables) {
            if (table_skipped(t, scan)) continue;
            u32 cc = 0, nrows = 0, blen = 0; u16 ver = 0;
            scan.v(cc); scan.v(ver); scan.v(nrows); scan.count(blen);
            if (!scan.ok || cc != fourcc(t.tag)) { err = std::string("delta: bad table ") + t.tag; return false; }
            if (ver != chunk_version(t.tag)) {
                err = std::string("delta: table ") + t.tag + " is chunk version " + std::to_string(ver) + ", this build reads " + std::to_string(chunk_version(t.tag));
                return false;
            }
            scan.pos += (size_t)blen;
        }
        if (!scan.ok || scan.pos != scan.n) { err = "delta: trailing bytes"; return false; }
    }
    // Stage into a scratch World copy so any mid-apply row error or target-hash mismatch leaves w_ untouched (§20.5).
    World staged = w_;
    for (auto& t : kRowTables) {
        if (table_skipped(t, in)) continue;
        u32 cc = 0, nrows = 0; u16 ver = 0; in.v(cc); in.v(ver); in.v(nrows);
        std::vector<u8> body;
        if (!in.ok || cc != fourcc(t.tag) || !get_bytes(in, body)) { err = std::string("delta: bad table ") + t.tag; return false; }
        if (ver != chunk_version(t.tag)) {
            err = std::string("delta: table ") + t.tag + " is chunk version " + std::to_string(ver) + ", this build reads " + std::to_string(chunk_version(t.tag));
            return false;
        }
        In bi; bi.p = body.data(); bi.n = body.size();
        for (u32 r = 0; r < nrows; ++r) {
            u64 key = 0; u8 mode = 0; bi.v(key); bi.v(mode);
            if (!bi.ok) { err = std::string("delta: truncated row header in ") + t.tag; return false; }
            std::vector<u8> row;
            bool ex = t.has(staged, key);
            if (mode == DM_FULL) {
                if (!get_bytes(bi, row)) { err = std::string("delta: truncated full row in ") + t.tag; return false; }
            } else if (mode == DM_PATCH) {
                u32 F = 0; bi.v(F);
                if (!ex || !bi.ok || bi.pos + (F + 7) / 8 > bi.n) { err = std::string("delta: patch of a missing row in ") + t.tag; return false; }
                std::vector<u8> mask(bi.p + bi.pos, bi.p + bi.pos + (F + 7) / 8); bi.pos += (F + 7) / 8;
                std::vector<u8> fields; if (!get_bytes(bi, fields)) { err = std::string("delta: truncated patch fields in ") + t.tag; return false; }
                Rec br; t.put(br, staged, key);
                if (br.marks.size() != F) { err = std::string("delta: row shape differs in ") + t.tag; return false; }
                size_t fp = 0;
                for (u32 i = 0; i < F; ++i) {
                    if (mask[i / 8] & (1u << (i % 8))) {
                        if (fp >= fields.size()) { err = "delta: short patch"; return false; }
                        u8 n = fields[fp++];
                        if (fp + n > fields.size()) { err = "delta: short patch"; return false; }
                        row.insert(row.end(), fields.begin() + (long)fp, fields.begin() + (long)(fp + n)); fp += n;
                    } else row.insert(row.end(), br.b.begin() + br.marks[i], br.b.begin() + (long)field_end(br, i));
                }
            } else {
                err = std::string("delta: unknown row mode in ") + t.tag;
                return false;
            }
            In ri; ri.p = row.data(); ri.n = row.size();
            if (!t.get(ri, staged, key, ex) || !ri.ok || ri.pos != ri.n) { err = std::string("delta: malformed row in ") + t.tag; return false; }
        }
        if (!bi.ok || bi.pos != bi.n) { err = std::string("delta: malformed table ") + t.tag; return false; }
    }
    staged.rebuild_derived();
    if (world_state_hash(staged, nullptr) != ch) { err = "state hash after delta differs from the target hash"; return false; }
    w_ = std::move(staged);
    return true;
}

bool Chronicle::load(const std::string& path, const std::string& schema_path, std::string& err) {
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) { err = "cannot open " + path; return false; }
    std::vector<u8> b;
    u8 buf[65536];
    for (size_t n; (n = std::fread(buf, 1, sizeof buf, f)) > 0;) b.insert(b.end(), buf, buf + n);
    std::fclose(f);
    return load_bytes(b, schema_path, err);
}
} // namespace chr
