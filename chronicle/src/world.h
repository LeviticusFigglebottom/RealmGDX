// Canonical entity tables and the World container (SIM_CONTRACT §6).
// Field order in each struct == serialisation and hash order (save.cpp). Fields after the
// "extension" marker are appended to the contract table (reported in docs/M1_TRACK_S.md).
// [derived] fields are rebuilt from the others and are neither saved nor hashed.
#pragma once
#include <string>
#include <vector>
#include "core_tokens.h"
#include "fixed.h"
#include "ids.h"
#include "map.h"
#include "rng.h"
#include "sim_time.h"

namespace chr {

struct Rel { EntityId to; i16 opinion; u8 familiarity; u16 bonds; };   // RELN side table row
// INFO side table row (§6.11): one model for memories (hops 0) and rumours (hops > 0).
struct Fact { EventId event; EntityId subject; i8 valence; u8 salience; u8 hops; Tick learned; };
constexpr u32 REL_CAP = 16;
constexpr u32 FACT_CAP = 8;

struct Person {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    EntityId origin_settlement = 0; u32 origin_household_slot = 0; Tick birth_tick = 0; u8 twin_index = 0;
    Tick death_tick = -1;
    u8 sex = 0, body = 0;
    CultureId culture = 0; u32 name_seed = 0;
    u32 lineage_seed = 0, parent_seed = 0;   // NameRef v0.3 (§6.1): lineage (paternal in M1) and the father's name_seed
    EntityId household = 0, residence = 0, location = 0, party = 0;
    TagId role = 0;
    EntityId employer = 0, liege = 0;
    i8 traits[NUM_TRAITS] = {};
    u8 attributes[5] = {};               // Might, Grace, Wits, Presence, Vigor
    u8 health = 255;
    fx fame = 0, infamy = 0;
    fxl wealth = 0;
    // --- extension (appended to §6.2) ---
    EntityId office = 0;                 // province governed (0 = none)
    EntityId plot = 0;                   // Situation (plot) this person belongs to
    EntityId spouse = 0;                 // mirrors the BOND_SPOUSE edge
    EntityId parent = 0;                 // dynastic parent (the one who raises the child)
    std::vector<Rel> rels;               // sorted by `to`; RELN chunk
    std::vector<Fact> facts;             // sorted by event; INFO chunk
};
// §6.2 (bit values fixed in v0.3). PLAYER is set exactly when a PlayerSlot row points at the person.
enum PersonFlag : u32 { PF_ALIVE = 1, PF_NOTABLE = 2, PF_HASHED = 4, PF_PLAYER = 8, PF_PERMANENT = 16, PF_IN_BUBBLE = 32,
                        PF_CAPTIVE = 64, PF_OUTLAW = 128, PF_COMPANION = 256, PF_HIDDEN_IDENTITY = 512 };

struct Member { Tick birth_tick; u8 twin_index; u8 sex; u8 age_band; TagId role; u8 flags; EntityId promoted_id; };
constexpr u32 MAX_MEMBERS = 12;

struct Household {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    EntityId settlement = 0; u32 household_slot = 0;
    CultureId culture = 0; TagId faith = 0;
    EntityId head = 0;
    std::vector<Member> members;         // <= MAX_MEMBERS
    EntityId dwelling = 0;
    fxl wealth = 0; fx food = 0; i8 mood = 0; TagId role = 0;
    // --- extension ---
    u8 good = GOOD_NONE;                 // what the household produces (keys the economy)
};
enum HouseholdFlag : u32 { HF_ALIVE = 1, HF_HOMELESS = 2 };

struct Settlement {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u32 name_seed = 0;
    EntityId province = 0, site = 0;
    Tick founded = 0; TagId founding_reason = 0;
    u8 tier = 0;
    CultureId culture = 0; TagId faith = 0; EntityId owner = 0;
    fxl stock[NUM_GOODS] = {}, demand[NUM_GOODS] = {};
    fx price[NUM_GOODS] = {}, price_smoothed[NUM_GOODS] = {};
    fx safety = 0, prosperity = 0, food_security = 0, unrest = 0;
    u16 garrison = 0; u8 walls = 0;
    // --- extension ---
    i32 x = 0, z = 0;                    // VPos (voxels)
    u32 land[NUM_GOODS] = {};            // worker capacity of fields / pasture / woods / quarry / mines / workshops
    fx yield[NUM_GOODS] = {};            // local resource multiplier (from the Map, §1.2)
    u32 next_household_slot = 1;
    EntityId besieger = 0; fx siege_progress = 0;
    // FireState (§12, abstract World tier) + district damage.
    u8 fire_active = 0, fire_intensity = 0, fire_response = 0, fire_flags = 0;
    fx fire_burned = 0;                  // share of the town burned by the current fire
    Tick fire_started = -1;
    EventId fire_event = 0;              // FireStarted of the current (or last) fire
    u16 ruined = 0;                      // dwellings burned and not yet rebuilt
    u8 caravans = 0;                     // caravan parties homed here
    u8 fire_delay = 0;                   // hours before the bucket chains form (alarm; held off during a sack)
    // [derived]
    std::vector<EntityId> households;    // alive, ascending
    u32 population = 0;
    u32 workers[NUM_GOODS + 1] = {};     // adults by produced good; [NUM_GOODS] = non-producers
};
enum SettlementFlag : u32 { SF_FAMINE = 1 };
enum FireFlag : u8 { FIRE_FOUGHT = 1, FIRE_BREAK = 2 };

struct Province {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u32 name_seed = 0;
    EntityId owner = 0, capital = 0;
    std::vector<EntityId> settlements;   // sorted; the Map holds the cells (map.province)
    std::vector<EntityId> neighbours;    // sorted
    fx resources[5] = {};                // fertility, ore, fish, timber, stone
    fx danger = 0;
    // --- extension ---
    Tick plague_until = -1, drought_until = -1;
    EventId plague_event = 0, drought_event = 0;
    u8 biome = 0;                        // dominant biome class
};

struct War { EntityId other; u8 kind; Tick since; EventId cause; };
struct Faction {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u8 kind = FK_REALM; u32 name_seed = 0; CultureId culture = 0;
    u32 lineage_seed = 0, parent_seed = 0;   // NameRef v0.3: founder's lineage; parent = the realm it seceded from
    EntityId parent = 0, leader = 0, heir = 0;
    TagId government = 0; u8 succession_law = 0;
    fxl treasury = 0;
    fx legitimacy = 0, cohesion = 0, admin_capacity = 0, admin_load = 0;
    std::vector<EntityId> settlements;   // holdings, sorted
    std::vector<War> wars;               // sorted by other
    std::vector<EntityId> claims;        // sorted (factions this one claims land from)
    // --- extension ---
    EntityId capital = 0, army = 0, plot = 0;
    fx war_weariness = 0;
    EventId last_succession = 0;
    EntityId origin = 0;                 // realm it seceded from
    std::vector<War> treaties;           // sorted by other (marriage pacts)
};
enum FactionFlag : u32 { FF_ALIVE = 1 };

struct Party {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u8 kind = PK_ARMY; EntityId owner = 0, leader = 0;
    u32 troops = 0;                      // (contract: {type,u16}[6]; one troop type here)
    i32 x = 0, z = 0;                    // armies: position; caravans: start of the current leg
    EntityId goal = 0; u8 order = 0; i32 speed = 0;
    fx morale = 0, supplies = 0;
    EntityId home = 0;
    EventId cause = 0;
    // --- extension ---
    fxl cargo[NUM_GOODS] = {};
    Tick depart = 0, arrive = 0;         // caravans: current leg (position is interpolated)
};
enum PartyFlag : u32 { PTF_ALIVE = 1 };

struct Situation {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u8 kind = 0; EntityId wanting[3] = {}; EntityId subjects[3] = {};
    EntityId place = 0; fx urgency = 0; Tick due = -1; fx stakes = 0; EventId causes[2] = {}; u8 state = 0;
    // --- extension ---
    EventId event = 0;                   // the event that opened it (e.g. PlotFormed)
    // v0.3 (§6.11): predicate is staged [M4]; subkind, strikes, ladder are written (SITU v2).
    TagId subkind = 0; u8 strikes = 0, ladder = 0;
};
enum SituationState : u8 { SS_OPEN = 0, SS_CLOSED = 1 };

struct Actor { EntityId id; u8 role; };
struct Event {
    EventId id = 0; Tick tick = 0; u16 kind = 0; TagId subkind = 0; EntityId place = 0;
    Actor actors[4] = {};
    EventId causes[2] = {};
    fx magnitude = 0, base_importance = 0;
    i64 payload[2] = {};
    u16 flags = 0; u8 origin = 0;
    u16 deed_kind = 0;                   // v0.3: DeedKind when kind == EK_DEED, else 0 (EVNT v2)
};

struct Command {
    EntityId issuer; u32 seq; u16 op; u16 flags; EntityId target; i64 a[4]; EventId cause;
    u64 order_key;                       // rng(seed, issuer, SYS_ApplyOrder, tick, pass_index)
    u32 ext, n_ext;                      // variable payload in the pass's ext buffer (0 = none)
};
struct Reaction { EntityId target; EventId cause; u32 seq; u16 kind; Tick due; };
// Journal entry (§15.3, v0.3): applied in P0 sorted by (arrival, slot, seq). slot 255 = host/system input;
// seq is that slot's monotonic counter (client_seq for player commands). `ext` carries variable args.
struct JournalEntry {
    Tick arrival = 0; u8 slot = SLOT_HOST_SYSTEM; u32 seq = 0; u8 kind = 0; i64 payload[4] = {};
    std::vector<i64> ext;
};
inline bool journal_before(const JournalEntry& a, const JournalEntry& b) {
    if (a.arrival != b.arrival) return a.arrival < b.arrival;
    if (a.slot != b.slot) return a.slot < b.slot;
    return a.seq < b.seq;
}
// PlayerSlot (§6.11, §20.1): one row per player slot, sorted by slot; PSLT chunk.
// `compression` (ext, proposed): the slot's open RequestCompression factor (0 = none, §20.6).
struct PlayerSlot {
    u8 slot = 0; EntityId person = 0; Tick joined = 0; EntityId focus_province = 0; u32 last_client_seq = 0; u8 flags = 0;
    u16 compression = 0;
};
enum PlayerSlotFlag : u8 { PSF_HOST = 1, PSF_ACTIVE = 2 };
// PlayerCommand (§20.2): what a client submits. Becomes a JK_COMMAND journal entry of its slot.
struct PlayerCommand { EntityId actor_id = 0; u8 slot = 0; u32 client_seq = 0; u16 op = 0; i64 args[4] = {}; };
// Deed (§10.1): the Bubble -> sim boundary, already in fixed point. Journaled as JK_DEED.
struct Deed {
    u16 kind = DK_NONE; TagId subkind = 0; EntityId agent = 0; EntityId targets[3] = {}; EntityId place = 0;
    fx magnitude = 0; i64 payload[2] = {}; EntityId witnesses[8] = {}; u8 witness_count = 0;
    u8 trace = 0; u8 attribution = 0; u8 slot = 0; u32 bubble_seq = 0;
};

// Resolved knob values the systems read (frozen at world creation, §13.1).
struct Params {
    u64 seed = 0;
    i32 world_edge_vox = 0;              // map edge in voxels (1/16 m)
    i32 n_settlements = 0;
    std::string size_distribution, war_curve, landmass;
    fx growth_rate, notable_density, trait_spread, demography_rate, volatility, starting_wealth,
       price_band, max_realm_share, admin_mult, plot_rate, war_frequency, dynamism, injector_rate,
       caravan_density, max_tier, sea_level, mountainousness, rainfall, resource_richness, wilderness,
       fire_brigade_share, fire_spread_rate, fire_lethality, rebuild_rate;
    i32 realm_lo, realm_hi, minor_lo, minor_hi;
    bool succ_primo = true, succ_elective = true;
    bool inj_plague = true, inj_drought = true, inj_ore = true;
    bool fire_in_towns = true, firebreaks = true;
    u8 fire_response = FRS_ORGANISED;
    i32 culture_count = 5;
    i32 notable_budget = 4000;
};

class Knobs;
struct World {
    Params P;
    RngCtx R;
    Tick tick = 0;
    Tick next_tick = 0;                  // scheduler: first tick not yet run (SCHD)
    u32 pass_index = 0;                  // passes run so far in the current tick

    std::vector<Person> persons;         // serial persons, index = serial - 1
    std::vector<Person> hpersons;        // hashed (promoted) persons: a pool, rows appended, never moved
    std::vector<u32> horder;             // [derived] hpersons indices sorted by id: the canonical order (§6.1)
    std::vector<Household> households;
    std::vector<Settlement> settlements;
    std::vector<Province> provinces;
    std::vector<Faction> factions;
    std::vector<Party> parties;
    std::vector<Situation> situations;
    std::vector<Event> events;
    std::vector<Reaction> reactions;     // queued for P1 of a later tick
    u32 reaction_seq = 0;
    std::vector<JournalEntry> journal;   // external input (sorted by arrival, slot, seq)
    size_t journal_cursor = 0;
    std::vector<PlayerSlot> slots;       // PSLT (§20.1), sorted by slot
    std::vector<EntityId> lairs;         // lair Sites (MONSTERS); empty until the monster tables land
    std::vector<i64> diagnostics;        // rejected inputs {tick, slot, seq, reason} (not saved, not hashed, §8.1)
    std::string knob_text;               // canonical resolved knob table
    std::vector<EntityId> touched;       // settlements whose [derived] cache needs a rebuild after the pass

    // Map (regenerated from seed + knobs; immutable in M1, so not saved and not hashed).
    Map map;
    std::vector<std::vector<u32>> routes;          // settlement index -> neighbour indices (sorted)
    std::vector<std::vector<i64>> route_dist;      // parallel to routes: distance in voxels (settlements never move)
    std::vector<std::vector<u32>> province_hops;   // province index -> hop distance to every province
    std::vector<i8> culture_mean;                  // culture * 8 + trait

    // [derived] caches, rebuilt deterministically (never saved, never hashed; rebuild_derived() after load).
    std::vector<std::vector<EntityId>> notable_slots;   // 144 weekly slots -> notable ids (sorted)
    std::vector<EntityId> living;                       // alive persons, ascending id (= canonical order, §6.1)
    std::vector<EntityId> live_armies;                  // alive army parties, ascending id
    std::vector<EntityId> live_caravans;                // alive caravan parties, ascending id
    struct HpSlot { EntityId id; u32 index; };
    std::vector<HpSlot> hp_index;                       // open-addressing id -> hpersons index (lookups only, never iterated)

    // --- accessors (id -> row) ---
    Person& person(EntityId id) { return id_hashed(id) ? *hperson(id) : persons[id_index(id)]; }
    const Person& person(EntityId id) const { return id_hashed(id) ? *hperson(id) : persons[id_index(id)]; }
    Person* hperson(EntityId id);
    const Person* hperson(EntityId id) const;
    bool person_exists(EntityId id) const;
    Household& household(EntityId id) { return households[id_index(id)]; }
    const Household& household(EntityId id) const { return households[id_index(id)]; }
    Settlement& settlement(EntityId id) { return settlements[id_index(id)]; }
    const Settlement& settlement(EntityId id) const { return settlements[id_index(id)]; }
    Province& province(EntityId id) { return provinces[id_index(id)]; }
    const Province& province(EntityId id) const { return provinces[id_index(id)]; }
    Faction& faction(EntityId id) { return factions[id_index(id)]; }
    const Faction& faction(EntityId id) const { return factions[id_index(id)]; }
    Party& party(EntityId id) { return parties[id_index(id)]; }
    const Party& party(EntityId id) const { return parties[id_index(id)]; }
    Situation& situation(EntityId id) { return situations[id_index(id)]; }
    const Situation& situation(EntityId id) const { return situations[id_index(id)]; }
    const Event& event(EventId id) const { return events[id_index(id)]; }

    // All persons in ascending ID order (serial first; hashed IDs are larger).
    template <class F> void each_person(F&& f) { for (auto& p : persons) f(p); for (u32 k : horder) f(hpersons[k]); }
    template <class F> void each_person(F&& f) const { for (auto& p : persons) f(p); for (u32 k : horder) f(hpersons[k]); }
    // Alive persons only, in the same ascending-ID order as each_person (perf, M1 S11): a scan whose
    // body ignores dead persons gives identical results through either.
    template <class F> void each_living(F&& f) { for (size_t i = 0; i < living.size(); ++i) f(person(living[i])); }
    template <class F> void each_living(F&& f) const { for (EntityId id : living) f(person(id)); }

    // --- helpers shared by systems ---
    bool alive(const Person& p) const { return p.flags & PF_ALIVE; }
    bool at_war(EntityId a, EntityId b) const;
    bool pacted(EntityId a, EntityId b) const;
    u32 realm_population(EntityId f) const;
    u32 province_population(EntityId prov, EntityId owner) const;
    i64 age_years(Tick birth) const { return (tick - birth) / TICKS_PER_YEAR; }
    i32 province_index_of(EntityId e) const;       // intent partition (§8.1 home province); -1 = none
    i16 opinion(const Person& from, EntityId to) const;
    const Rel* rel(const Person& from, EntityId to) const;
    void party_pos(const Party& p, Tick t, i32& x, i32& z) const;   // caravans interpolate their leg

    // --- mutation helpers (APPLY phase only) ---
    EventId emit(u16 kind, EntityId place, std::initializer_list<Actor> actors, EventId cause0, EventId cause1,
                 fx magnitude, fx importance, i64 p0 = 0, i64 p1 = 0, u16 flags = 0, u8 origin = EO_CHRONICLE);
    EntityId spawn_person(EntityId residence, EntityId liege, TagId role, EntityId parent, Tick birth, EntityId parent2 = 0);
    EntityId promote_member(EntityId household, u32 member_index, TagId role, EntityId liege, EventId cause);
    EntityId promote_from(EntityId settlement, TagId role, EntityId liege, EventId cause);   // eldest free adult
    EntityId spawn_household(EntityId settlement, TagId role, u8 good);
    void rebuild_settlement_cache(Settlement& s, bool workers = true);
    void rebuild_derived();                          // after load: households lists, caches, slots, indexes
    void rebuild_hp_index();                         // after loading hpersons (rebuilds horder too)
    void hp_index_insert(u32 index);
    void party_died(Party& p);                       // clears PTF_ALIVE and the live_* index
    void party_added(const Party& p);                // after parties.push_back
    void set_settlement_owner(EntityId sid, EntityId new_owner, EventId cause);
    void refresh_province_owner(EntityId prov, EventId cause);
    void appoint_governor(EntityId prov, EventId cause);
    void kill_person(EntityId pid, EventId cause);
    void end_war(EntityId a, EntityId b);
    void destroy_realm(EntityId f, EntityId conqueror, EventId cause);
    void queue_reaction(EntityId target, EventId cause, u16 kind);
    void add_notable_slot(EntityId pid);
    void remove_notable_slot(EntityId pid);
    void set_opinion(Person& p, EntityId to, i16 v, u16 add_bonds = 0);
    void meet_locals(EntityId pid);                  // new notable: edges to the notables of its town
    void learn(Person& p, const Event& e, u8 hops, u8 salience);   // INFO row (valence from p's traits)
    void witness(EventId ev);                        // notables who see or hear of a major event at once

    // --- players (§20): no singleton; everything goes through the slot table ---
    PlayerSlot* slot_row(u8 slot);
    const PlayerSlot* slot_row(u8 slot) const;
    u8 slot_of(EntityId person) const;               // 255 = not a player
    bool is_player(EntityId person) const { return person && person_exists(person) && (this->person(person).flags & PF_PLAYER); }
    // Region scope (§1.1, §20.4): the union over active slots of the focus province and its neighbours.
    std::vector<EntityId> region_provinces() const;
    u16 compression_factor() const;                  // §20.6: smallest open request if every active slot has one, else 1
};

// Worldgen (worldgen.cpp): builds year-0 state from P and R.
void generate_world(World& w);
// Resolve knobs into P and R (worldgen.cpp).
void resolve_params(World& w, const Knobs& k, u64 seed);
// Valence of an event for one person, from that person's traits and allegiance (world.cpp).
i8 fact_valence(const World& w, const Person& p, const Event& e);
} // namespace chr
