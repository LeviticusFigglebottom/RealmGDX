// Canonical entity tables and the World container (SIM_CONTRACT §6).
// Field order in each struct == serialisation and hash order (save.cpp). Fields after the
// "extension" marker are appended to the contract table (reported in docs/M1_TRACK_S.md).
// [derived] fields are rebuilt from the others and are neither saved nor hashed.
#pragma once
#include <cstddef>
#include <map>
#include <string>
#include <vector>
#include "core_tokens.h"
#include "fixed.h"
#include "ids.h"
#include "map.h"
#include "world_data.h"
#include "rng.h"
#include "sim_time.h"

namespace chr {

struct Rel { EntityId to; i16 opinion; u8 familiarity; u16 bonds; };   // RELN side table row
// INFO side table row (§6.11): one model for memories (hops 0) and rumours (hops > 0).
struct Fact { EventId event; EntityId subject; i8 valence; u8 salience; u8 hops; Tick learned; };
constexpr u32 REL_CAP = 16;
constexpr u32 FACT_CAP = 8;

// A sorted side-table row list stored inside its Person row (perf, S11 round 2): RELN and INFO rows are
// capped (set_opinion and learn evict before they insert), so they live next to the row instead of behind
// a heap pointer, and a notable's opinions and memories come with its row: no dependent miss and no
// separate page. The subset of the std::vector interface the library uses, with the same semantics
// (insert/erase shift the tail; resize value-initialises). Capacity is never exceeded: the two inserting
// call sites evict first, and save.cpp rejects a stored count above N.
template <class T, u32 N> struct InlineVec {
    u32 n = 0;
    T v[N] = {};
    static constexpr u32 capacity() { return N; }
    size_t size() const { return n; }
    bool empty() const { return n == 0; }
    T* data() { return v; }
    const T* data() const { return v; }
    T* begin() { return v; }
    T* end() { return v + n; }
    const T* begin() const { return v; }
    const T* end() const { return v + n; }
    T& operator[](size_t i) { return v[i]; }
    const T& operator[](size_t i) const { return v[i]; }
    void clear() { n = 0; }
    void push_back(const T& x) { insert(end(), x); }
    void assign(const T* b, const T* e) {
        if (e - b > (long)N) __builtin_trap();
        n = 0;
        for (const T* q = b; q != e; ++q) v[n++] = *q;
    }
    void resize(size_t c) {
        if (c > N) __builtin_trap();
        for (size_t i = n; i < c; ++i) v[i] = T{};
        n = (u32)c;
    }
    T* insert(T* pos, const T& x) {
        if (n >= N) __builtin_trap();
        const size_t i = (size_t)(pos - v);
        for (size_t k = n; k > i; --k) v[k] = v[k - 1];
        v[i] = x; ++n;
        return v + i;
    }
    T* erase(T* pos) {
        const size_t i = (size_t)(pos - v);
        for (size_t k = i + 1; k < n; ++k) v[k - 1] = v[k];
        --n;
        return v + i;
    }
};

// Field order here is memory layout only: save.cpp (io_person, io_rels, io_facts) writes the contract
// order field by field. Hot/cold split (perf, S11 round 2): the fields the person scans read sit in the
// first two cache lines of a 64-byte-aligned row, followed by the inline relation and fact lists the weekly
// notable intents read, then the cold tail.
struct alignas(64) Person {
    // --- hot line 0 ---
    EntityId id = 0; u32 flags = 0;
    TagId role = 0;
    u8 sex = 0, health = 255;
    Tick birth_tick = 0;
    EntityId residence = 0, liege = 0;
    EntityId office = 0;                 // ext: province governed (0 = none)
    EntityId plot = 0;                   // ext: Situation (plot) this person belongs to
    EntityId parent = 0;                 // ext: dynastic parent (the one who raises the child)
    // --- hot line 1 ---
    i8 traits[NUM_TRAITS] = {};
    EntityId spouse = 0;                 // ext: mirrors the BOND_SPOUSE edge
    InlineVec<Rel, REL_CAP> rels;        // ext: sorted by `to`; RELN chunk
    InlineVec<Fact, FACT_CAP> facts;     // ext: sorted by event; INFO chunk
    // --- cold ---
    Tick created = 0;
    EntityId origin_settlement = 0; u32 origin_household_slot = 0; u8 twin_index = 0;
    Tick death_tick = -1;
    u8 body = 0;
    CultureId culture = 0; u32 name_seed = 0;
    u32 lineage_seed = 0, parent_seed = 0;   // NameRef v0.3 (§6.1): lineage (paternal in M1) and the father's name_seed
    EntityId household = 0, location = 0, party = 0;
    EntityId employer = 0;
    u8 attributes[5] = {};               // Might, Grace, Wits, Presence, Vigor
    fx fame = 0, infamy = 0;
    fxl wealth = 0;
    u8 has_child = 0;                    // [derived] 1 if any person has parent == id (skips eldest_child scans)
};
static_assert(offsetof(Person, traits) == 64 && offsetof(Person, rels) <= 128 - 8,
              "Person hot fields must fill the first two cache lines");
// §6.2 (bit values fixed in v0.3). PLAYER is set exactly when a PlayerSlot row points at the person.
enum PersonFlag : u32 { PF_ALIVE = 1, PF_NOTABLE = 2, PF_HASHED = 4, PF_PLAYER = 8, PF_PERMANENT = 16, PF_IN_BUBBLE = 32,
                        PF_CAPTIVE = 64, PF_OUTLAW = 128, PF_COMPANION = 256, PF_HIDDEN_IDENTITY = 512 };

struct Member { Tick birth_tick; u8 twin_index; u8 sex; u8 age_band; TagId role; u8 flags; EntityId promoted_id; };
constexpr u32 MAX_MEMBERS = 12;

// Memory layout only (save.cpp writes the contract order): the fields the settlement rebuild, the building
// pass and demography read share the first cache line of a 64-byte-aligned row (perf, S11 round 2).
// (Members stay on the heap: inline members measured +1 % speed for +40 % peak memory.)
struct alignas(64) Household {
    // --- hot line ---
    EntityId id = 0; u32 flags = 0;
    TagId role = 0;
    u8 good = GOOD_NONE;                 // ext: what the household produces (keys the economy)
    i8 mood = 0;
    EntityId settlement = 0;
    std::vector<Member> members;         // <= MAX_MEMBERS
    EntityId dwelling = 0;
    EntityId head = 0;
    // --- cold ---
    Tick created = 0;
    u32 household_slot = 0;
    CultureId culture = 0; TagId faith = 0;
    fxl wealth = 0; fx food = 0;
};
static_assert(offsetof(Household, head) + sizeof(EntityId) <= 64, "Household hot fields must fit one cache line");
enum HouseholdFlag : u32 { HF_ALIVE = 1, HF_HOMELESS = 2,
    HF_WED = 4 };                       // can have children only for a wedding in a player's town (§20.23): no more are born in the town for it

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
    struct EldestCand { EntityId hid; u32 mi; Tick birth_tick; };
    EldestCand eldest[8] = {};           // [derived] top 8 eldest unpromoted (<56y at rebuild), ascending (birth_tick, hid, mi)
    u8 eldest_n = 0;
    bool eldest_ok = false;
    bool buildings_dirty = true;         // [derived] true when settle_buildings needs to run for this touched settlement
    Tick next_worker_tick = 0;           // [derived] earliest tick any member crosses age 15 or 60 (0 = unknown)
};
// SF_FAMINE_YEAR, _LONG (economy.model=living): the famine has seen one turn of the year, two (Chronicle::step). APPEND-ONLY.
enum SettlementFlag : u32 { SF_FAMINE = 1, SF_FAMINE_YEAR = 2, SF_FAMINE_LONG = 4,
                           SF_RELIEF = 8 };   // its ruler has been asked for grain, and it has not four weeks' bread yet (relief_day)
enum FireFlag : u8 { FIRE_FOUGHT = 1, FIRE_BREAK = 2 };

// §6.5 Building history row. The contract field is `history: EventId list`; M3 proposes typed rows
// (BuildingPlan.history[] of GAME_PLAN §4.11) because several changes have no Event of their own in the
// M1 log (a household moving in or out, a partial rebuild): `event` is the Event recorded for the change,
// or the event it answers when there is none (0 = none); `detail` is change-specific (CONVERTED: the old
// type; EXPANDED: the new storeys; ABANDONED/REOCCUPIED: the household serial).
struct BuildingMark { EventId event = 0; Tick tick = 0; u8 change = 0; u32 detail = 0; };
// §6.5 Building (BLDG chunk, M3). Rows are append-only (a ruin keeps its row and its plot).
// Memory layout only (save.cpp writes the contract order): what the building pass reads per row sits in the
// first cache line of a 64-byte-aligned row (perf, S11 round 2).
struct alignas(64) Building {
    // --- hot line ---
    EntityId id = 0; u32 flags = 0;
    TagId type = BT_NONE;                // `bt.<id>`
    u16 slot = 0;                        // per-settlement serial (0 = the well on the green); picks the plot
    EntityId owner = 0;                  // Household (dwellings, barns), Person (player-built), 0 = the community / vacant
    EntityId settlement = 0;
    u8 storeys = 1;
    u8 condition = 255;                  // Lvl
    u8 burn = 0;                         // Lvl
    u8 district = 0;
    u16 plan_rev = 0;                    // bumped on every history change (plan cache key, §4.4, §15.4)
    u16 archetype_version = 1;
    Tick built = 0;                      // when the current fabric went up (rebuilds reset it)
    CultureId style_culture = 0;         // the builder's culture at build time
    // --- cold ---
    Tick created = 0;
    EntityId site = 0;
    i32 lot[4] = {};                     // VPos x0, z0, x1, z1 (voxels, world space)
    std::vector<BuildingMark> history;   // append-only
};
static_assert(offsetof(Building, style_culture) + sizeof(CultureId) <= 64, "Building hot fields must fit one cache line");
// §6.9 Site (SITE chunk, M3). M3 creates one per settlement (kind SR_SETTLEMENT).
struct Site {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    TagId kind = SR_SETTLEMENT;
    u16 biome = 0;                       // BiomeId: the core biome class (BiomeClass); the theme maps it to a registry biome
    i32 cell_x = 0, cell_z = 0;          // VPos (x, z) of the site's anchor (the green)
    i32 footprint[4] = {};               // VPos x0, z0, x1, z1: bounding box of every lot
    u32 plan_seed = 0;                   // (u32)(rng(seed, site, CNT_SettlementPlan, plan_rev, 0) >> 32)
    u16 plan_rev = 0;
    u16 archetype_version = 1;
    u8 condition = 255;                  // Lvl: 255 = whole, falls with the share of ruined dwellings
    EntityId occupant = 0;               // faction
    fx threat = 0;
    u16 population = 0;
    u8 dark = 0;
    std::vector<EventId> history;        // settlement-level events that change the place (tier, fire, sack, capture)
    fxl hoard_value = 0;
    fx sanctity = 0;
    Tick last_entered_tick = -1;
    // [derived] stage (lairs only)
};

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
enum FactionFlag : u32 {
    FF_ALIVE = 1,
    FF_KINGDOM = 2,   // the opening map's first realm holds under half the towns (living politics): styled a kingdom, not
                      // the Empire a first realm always was. Set at worldgen only, so a world from before keeps its names.
    FF_MANDATE = 4,   // a world made of one vast realm (politics.max_realm_share 0.75 or more, living politics): the first realm's
                      // court holds it for its first century, in which the player arrives. Set at worldgen only, as above.
};

struct Party {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u8 kind = PK_ARMY; EntityId owner = 0, leader = 0;
    std::vector<EntityId> notables;      // M4 (§6.8, PRTY v2): escorts / passengers, sorted ascending
    u32 troops = 0;                      // (contract: {type,u16}[6]; one troop type here)
    i32 x = 0, z = 0;                    // armies: position; caravans: start of the current leg
    EntityId goal = 0; u8 order = 0; i32 speed = 0;
    fx strength = 0;                     // M4 (§6.8, PRTY v2): guard / combat strength
    fx morale = 0, supplies = 0;
    EntityId home = 0;
    EventId cause = 0;
    // --- extension ---
    fxl cargo[NUM_GOODS] = {};
    Tick depart = 0, arrive = 0;         // caravans: current leg (position is interpolated)
    u32 leader_row = 0xFFFFFFFFu;        // [derived] cached row_ref for leader (validated against leader id)
};
// PTF_IN_BUBBLE (OP_P_BATTLE open..close): the army is fighting an instanced battle around a player; the hourly army
// intent holds it (no move, no siege, no auto-battle) until the slice's result comes back.
// PTF_RELIEF: a caravan under its ruler's orders, with grain for a hungry town (relief_day); cleared when it comes, or is lost.
enum PartyFlag : u32 { PTF_ALIVE = 1, PTF_IN_BUBBLE = 2, PTF_RELIEF = 4 };

// §6.11 Situation goal predicate (M4, SITU v3).
struct SituationPredicate {
    u16 op = 0;
    EntityId target = 0;
    u16 field = PF_NONE;
    u8 cmp = CMP_GE;
    fx value = 0;
};

struct Situation {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    u8 kind = 0; EntityId wanting[3] = {}; EntityId subjects[3] = {};
    EntityId place = 0; fx urgency = 0; Tick due = -1; fx stakes = 0; EventId causes[2] = {}; u8 state = 0;
    // --- extension ---
    EventId event = 0;                   // the event that opened it (e.g. PlotFormed, SituationOpened)
    // v0.3/v0.4 (§6.11): predicate, clock_start, close_event landed in M4 (SITU v3).
    SituationPredicate predicate;
    TagId subkind = 0; u8 strikes = 0, ladder = 0;
    Tick clock_start = 0;                // start tick of current clock cycle (reset on recurring strikes)
    EventId close_event = 0;             // SituationClosed event id (0 while open)
};
enum SituationState : u8 { SS_OPEN = 0, SS_CLOSED = 1, SS_RESOLVED = 2, SS_MOOT = 3, SS_FAILED = 4 };
enum SituationFlag : u32 { SITF_BOIL_APPLIED = 1, SITF_CRISIS_APPLIED = 2,
                           SITF_TRIED = 16 };   // a closed plot's prisoners: << (subject slot - 1) * 8: escape, << 1 plea, << 2.. friends asked (3 bits)

// §6.13 Animal (ANML v1, M4): 76 bytes fixed width (16 little-endian scalars, bare u32 name_seed).
struct Animal {
    EntityId id = 0; u32 flags = 0; Tick created = 0;
    TagId species = AS_NONE;
    u8 kind = AK_LIVESTOCK;
    EntityId owner = 0;
    EntityId home = 0, location = 0;
    u32 name_seed = 0;
    Tick birth_tick = 0, death_tick = -1;
    i8 bold = 0, hot = 0;
    u8 health = 255;
    fx value = 0;
    u16 count = 1;
};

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

// News on the road (NEWS, optional table; cloud U, SPEC_LEDGER G052): a player's deed told beyond the town where it was done. The province's
// notables (from standing 2) and the realm's court (from 3) hear of it when word has come as far as they live, not at once. In order of
// the telling; gone when it has reached everybody it goes to. Absent from a world without one.
struct News { EventId event = 0; EntityId agent = 0, place = 0; Tick since = 0; i32 change = 0; u8 salience = 0, reach = 0; };
// An heir who plays on (HEIR, optional table; cloud U, SPEC_LEDGER V95): the slot's person keeps its id and is somebody else from
// `since` on. `name`: what the family calls him (0-padded UTF-8); `was`: the name seed of whoever the id meant before, for events
// older than `since`; `parent`: the parent's own record. In the order they happened; absent from a world without one.
// A town whose yearly reckoning is spread over the days, since a player lives there (TDAY, optional table): from the town's next own day
// after `since`. Absent from a world without a player, and from a save made before it was thought of (which gets it at its next midnight).
struct TownDays { EntityId town = 0; Tick since = 0; };
struct Heir { EntityId person = 0, parent = 0; Tick since = 0; u64 was = 0; u64 name[3] = {}; };
// Directive (DIRV, staged optional contract table; P5 leader verbs): one active row per faction, sorted by
// faction. A row lives from `since` (the tick the directive was taken) until `until` (it lapses at the first
// daily pass at or after it). `target` is the settlement of a build_wall (0 otherwise); `event` is the
// PolicyEnacted event, the cause of everything the directive brings about. The table is empty in every world
// where no directive was ever issued, and an empty DIRV is neither hashed nor saved (save.cpp).
struct Directive {
    EntityId faction = 0; u8 kind = DIR_NONE; EntityId issuer = 0; Tick since = 0, until = 0; EntityId target = 0;
    EventId event = 0;
};

// A player's place (PLCE, staged optional contract table; places.cpp, §20.19): one row per settlement a player
// founded, in founding order. The settlement itself is an ordinary row at the end of SETL; this row holds what only a
// founded place has: who founded it, the name they chose, what stands there, and who came and why. The table is empty
// in every world where no player founded a place, and an empty PLCE is neither hashed nor saved (save.cpp).
struct Settler { EntityId household = 0, from = 0; u8 reason = 0; Tick tick = 0; EventId event = 0; };
struct Place {
    EntityId settlement = 0, founder = 0; u8 slot = 0; Tick since = 0;
    u8 homes = 0, hearth = 0, fenced = 0;  // houses let to settlers (the founder's own is not among them)
    u32 road_m = 0;                        // metres to the nearest road, as walked
    Tick last_came = -1, last_left = -1, last_raid = -1, last_help = -1;
    u16 came = 0, left = 0;
    std::vector<Settler> settlers;         // who lives there of those who came, in order of coming
    std::string name;                      // chosen by the founder (UTF-8, at most 40 bytes)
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
    bool inj_migration = true, inj_prophet = true;
    bool fire_in_towns = true, firebreaks = true;
    u8 fire_response = FRS_ORGANISED;
    i32 culture_count = 5;
    i32 notable_budget = 4000;
    // M4 knobs (§13.1 world scope).
    fx quests_density = FX_ONE, quests_clock_speed = FX_ONE, fauna_density = FX_ONE;
    bool quests_moot_enabled = true;
    i32 days_per_season = 90;
    // Directive knobs (politics.directive_*, staged world knobs: chronicle.cpp resolve_directive_params). They are
    // read at every use (monthly faction pass, daily economy, apply), never copied into a Directive row.
    i32 dir_days = 180, dir_wall_max = 3;
    fx dir_tax_raise = FX_ONE, dir_tax_lower = FX_ONE, dir_unrest_raise = 0, dir_unrest_lower = 0,
       dir_peace_bonus = 0, dir_muster_levy = FX_ONE, dir_min_fame = FX_ONE;
    fxl dir_wall_cost = 0;
    // A ruler's war (politics.war_*, staged like the directive knobs; players.cpp "a ruler's war").
    fx fear_share = FXR(40, 100);        // a realm holding this share of the world's towns is feared (sys_politics.cpp); under politics.model=living never
                                         // over max_realm_share
    bool bounded = false;                // no realm may keep more than max_realm_share of the towns (living politics; not where one vast realm is the premise)
    fx war_upkeep = FX_ONE, war_tribute = FXR(1, 10), war_fear = FXR(3, 2), war_floor = 0;
    i32 war_feed_days = 90, war_white_days = 7, war_march_hour = 8, war_answer_max = 2, war_siege_days = 6, war_league_max = 3;
    fx court_initiative = FX_ONE;                                 // how often a neighbour's court turns to a player's by itself
    fx court_subjects = FX_ONE;                                    // and to the ruler a player serves, as a share of that (cloud W)
    // world.generator = v2 (worldgen lane): the map v2 climate and hydrology knobs.
    bool gen_v2 = false;
    fx gov_mix[5] = {FX_ONE, 0, 0, 0, 0};   // politics.government_mix (monarchy, council, theocracy, free_city, chiefdom), living politics
    fx hearth = FX_ONE;           // economy.model=living, classic map: firewood a head by world.climate (cold 1.5, hot 0.5)
    fx wild = 0;                  // monsters.pressure over its ordinary 0.5 (0..2), living economy: what the wild takes
    fx guilds = FX_ONE;           // factions.guilds as a share of the ordinary (off 0, few 0.5, many 1.8), living economy
    // Lairs (lairs.h; living economy only): monsters.pressure and monsters.lair_growth as they stand, and how long an
    // emptied den stays empty (monsters.recolonize_years). sim.stagnation_guard: shocks rise when no border moves.
    fx lair_pressure = 0, lair_growth = FX_ONE; Tick lair_empty_ticks = 0;
    bool stagnation_guard = true;
    bool economy_living = false;  // economy.model=living: surplus wears down and glutted trades move (sys_economy, sys_people)
    bool politics_v2 = false;   // living politics (uprisings, wars for a few towns, share cap in play): v2 or politics.model=living
    // politics.model=living only (not the v2 map alone, so the v2 goldens keep their meaning): the roads up for a
    // small realm and their loops back (leagues against the strongest, a conquest's momentum, an able or beloved
    // ruler, claims by marriage, rich towns hiring swords, a breakaway that keeps going; sys_politics.cpp "Roads up").
    bool politics_living = false;
    fx climate_c = 0, climate_spread = FX_ONE, river_density = FX_ONE, lake_density = FX_ONE;
    fx patch_km = FX_ONE, climate_fidelity = FX_ONE;
    std::string climate_axis;
    i32 biome_target = 0;
    // Live cadence knobs (time.live_politics_days, politics.live_war_boost/live_peace_boost, politics.army_speed,
    // politics.siege_rate: staged world knobs, players.cpp resolve_live_params). They act only while a player
    // slot is active (World::live_player), so history before the first join and worlds without a player are the
    // same at any value. live_pol_days 30 = the monthly pass only (the pre-knob scheduler).
    i32 live_pol_days = 30;
    fx live_war_boost = FX_ONE, live_peace_boost = FX_ONE, army_speed = FX_ONE, siege_rate = FX_ONE;
    // Tax at the collector (OP_P_TAX, §20.10; staged politics.tax_* knobs, players.cpp resolve_live_params):
    // copper pennies per treasury coin, the unrest a refusal adds to the town, the opinion it costs with the
    // realm's ruler and officers (of +-1000).
    i32 tax_cp_per_coin = 10, tax_refuse_opinion = 80;
    fx tax_refuse_unrest = 0;
    // Live caravan hazards (§20.11; staged economy.caravan_* knobs): multipliers on the per-day chances of a
    // weather hold-up, a war detour and a road raid (banditry / beasts) of a caravan on the road while a player is
    // joined. 0 switches that hazard off.
    fx car_weather = FX_ONE, car_war = FX_ONE, car_raid = FX_ONE;
};

// The weather that lies on the roads round the players, as the host's own sky has it (OP_ROAD_WEATHER, §20.18).
struct RoadWeather {
    u8 known = 0;                        // 0: nobody has told it: caravans take the season's dice, hosts march as ever
    u8 pass = RP_OPEN, why = CH_WEATHER; // RoadPass; the CaravanHazard a hold-up is put down to
    u16 haul_loss = 0, host_loss = 0;    // basis points of a day's way lost on it
    Tick since = 0;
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
    std::vector<Animal> animals;         // ANML v1 (M4, §6.13)
    std::vector<Building> buildings;     // BLDG (M3)
    std::vector<Site> sites;             // SITE (M3)
    std::vector<Event> events;
    std::vector<Reaction> reactions;     // queued for P1 of a later tick
    u32 reaction_seq = 0;
    std::vector<JournalEntry> journal;   // external input (sorted by arrival, slot, seq)
    size_t journal_cursor = 0;
    std::vector<PlayerSlot> slots;       // PSLT (§20.1), sorted by slot
    std::vector<Directive> directives;   // DIRV (staged, optional): active directives, sorted by faction, kind, target
    std::vector<Heir> heirs;                                      // HEIR: players whose child has taken up the road
    std::vector<News> news;                                       // NEWS: deeds on their way to other towns
    RoadWeather road_weather;            // RWTH (staged, optional): absent until a host tells it
    std::vector<Place> places;           // PLCE (staged, optional): settlements founded by players, in founding order
    std::vector<EntityId> lairs;         // lair Sites (MONSTERS); empty until the monster tables land
    std::vector<TownDays> town_days;     // by town; empty where no player lives (TDAY)
    bool elders_only = false;            // tests: politics.model living raises the eldest again, as before 2026-12-30 (not saved, not hashed)
    bool town_days_off = false;          // tests: the old way for every town (not saved, not hashed)
    std::vector<std::pair<EntityId, Tick>>* reckoned = nullptr;   // tests, single thread: every household demography looked at, and when
    std::vector<i64> diagnostics;        // rejected inputs {tick, slot, seq, reason} (not saved, not hashed, §8.1)
    std::string knob_text;               // canonical resolved knob table
    std::vector<EntityId> touched;       // settlements whose [derived] cache needs a rebuild after the pass

    Tick border_moved = 0;               // [derived] tick of the last event that moved a border (lairs.h moves_a_border)

    // Map (regenerated from seed + knobs; immutable in M1, so not saved and not hashed).
    Map map;
    WorldData wd;                                  // v2 host data (biome envelopes); loaded with the knobs, not saved
    std::string wd_error;                          // why v2 host data failed to load (create refuses the world)
    std::vector<std::vector<u32>> routes;          // settlement index -> neighbour indices (sorted)
    std::vector<std::vector<i64>> route_dist;      // parallel to routes: distance in voxels (settlements never move)
    std::vector<std::vector<u32>> province_hops;   // province index -> hop distance to every province
    std::vector<i8> culture_mean;                  // culture * 8 + trait

    // [derived] caches, rebuilt deterministically (never saved, never hashed; rebuild_derived() after load).
    std::vector<std::vector<EntityId>> notable_slots;   // 144 weekly slots -> notable ids (sorted)
    struct NotableSlotEntry {
        EntityId id;
        u32 row_ref;
        u8 yearly_week;
        u64 eh;
        u64 h_rumour;
        u64 h_opinion;
        u64 h_apply;
    };
    std::vector<std::vector<NotableSlotEntry>> notable_slot_meta; // 144 weekly slots, parallel to notable_slots
    std::vector<EntityId> living;                       // alive persons, ascending id (= canonical order, §6.1)
    std::vector<u32> living_row;                        // parallel to living: row ref (bit 31 = hpersons), so scans skip the id lookup
    std::vector<std::vector<u32>> settlement_living;    // settlement index -> living person row_refs, ascending person id
    std::vector<std::vector<u32>> faction_living;       // 0 = free (liege 0), id_serial(fid) = faction -> living row_refs, ascending id
    std::vector<EntityId> live_armies;                  // alive army parties, ascending id
    std::vector<EntityId> live_caravans;                // alive caravan parties, ascending id
    std::vector<EntityId> live_animals;                 // alive animals, ascending id (M4)
    std::vector<std::vector<EntityId>> settlement_animals; // settlement index -> alive animals matching animals_in_settlement, ascending id
    std::vector<std::vector<EntityId>> province_wolves; // province index -> alive wolf packs in province, ascending id
    std::vector<u8> prov_has_wolves;                    // transient per-pass cache for intent_animal_season (count >= 3)
    std::vector<EntityId> open_situations;              // open M4 situations (non-plot), ascending id (M4)
    std::vector<std::vector<EntityId>> settlement_open_sits; // settlement index -> open M4 situations at settlement, ascending id
    std::vector<EntityId> transit_caravan_for_sett;     // transient daily cache for intent_situation_detect (first in-transit caravan)
    std::vector<u8> faction_has_hostile_army;           // transient daily cache for intent_caravan (indexed by id_serial)
    struct SettRng { u64 eh, h_prod, h_price, h_fire_ign, h_fire_reb, h_qst_det; };
    std::vector<SettRng> sett_rng;                      // [derived] per-settlement RNG stream prefixes (n < 65536)
    struct PartyRng { u64 eh, h_caravan, h_apply; };
    std::vector<PartyRng> party_rng;                    // [derived] per-party RNG stream prefixes (n < 65536)
    u32 fires_burning = 0;                              // settlements with fire_active (the hourly fire scan is skipped at 0)
    std::vector<std::vector<u32>> settlement_buildings; // settlement index -> building indices, ascending slot (= Settlement.buildings)
    // M3 plot index (sites.cpp): building indices by the 256-voxel bucket of their lot centre (every settlement), and
    // per settlement the spiral cursor before which every plot is taken, a road or covered by a lot. Lots are never
    // removed, so the cursor only advances and "the first free plot" is a pure function of the Building table:
    // after load the index is rebuilt lazily (lot_index_ok = false) and the cursor restarts at the green.
    struct PlotCursor { i32 r = 0, t = 0; };
    // Flat open-addressing spatial bucket index for lots (replaces std::map; lookup-only, never iterated).
    struct LotBucket { u64 key; u32 head; };
    std::vector<LotBucket> lot_buckets;                 // power-of-2 table; head == 0xFFFFFFFFu means empty
    u32 lot_bucket_used = 0;
    std::vector<u32> lot_next;                          // parallel to buildings: next building index in same bucket (0xFFFFFFFFu = end)
    std::vector<PlotCursor> plot_cursor;
    bool lot_index_ok = false;
    u64 faction_gen = 1;                                // bumped when faction leader/stats/plot change (caches notable fac table)
    std::vector<Member> scratch_keep, scratch_moved;    // APPLY scratch (OP_HOUSEHOLD_YEAR), reused to avoid allocations
    std::vector<u32> scratch_vac[2], scratch_clr;       // APPLY scratch (settle_buildings), reused to avoid allocations
    struct HpSlot { EntityId id; u32 index; };
    std::vector<HpSlot> hp_index;                       // open-addressing id -> hpersons index (lookups only, never iterated)

    // --- accessors (id -> row) ---
    Person& person(EntityId id) { return id_hashed(id) ? *hperson(id) : persons[id_index(id)]; }
    const Person& person(EntityId id) const { return id_hashed(id) ? *hperson(id) : persons[id_index(id)]; }
    // Hashed persons: lookups go through an open-addressing index (perf, M1 S11), inline (perf, S11 round 2).
    static size_t hp_bucket(EntityId id) { return (size_t)((id ^ (id >> 29)) * 0x9E3779B97F4A7C15ull >> 20); }
    const Person* hperson(EntityId id) const {
        if (hp_index.empty()) return nullptr;
        const size_t mask = hp_index.size() - 1;
        for (size_t i = hp_bucket(id) & mask;; i = (i + 1) & mask) {
            const HpSlot& e = hp_index[i];
            if (e.id == id) return &hpersons[e.index];
            if (!e.id) return nullptr;
        }
    }
    Person* hperson(EntityId id) { return const_cast<Person*>(static_cast<const World*>(this)->hperson(id)); }
    bool person_exists(EntityId id) const { return find_person(id) != nullptr; }
    // One lookup: the row of a person id, or null if there is none (any id type).
    const Person* find_person(EntityId id) const {
        if (!id || id_type(id) != T_PERSON) return nullptr;
        if (id_hashed(id)) return hperson(id);
        return id_index(id) < persons.size() ? &persons[id_index(id)] : nullptr;
    }
    const Person* find_person_row(EntityId id, u32& out_row) const {
        if (!id || id_type(id) != T_PERSON) return nullptr;
        if (id_hashed(id)) {
            if (hp_index.empty()) return nullptr;
            const size_t mask = hp_index.size() - 1;
            for (size_t i = hp_bucket(id) & mask;; i = (i + 1) & mask) {
                const HpSlot& e = hp_index[i];
                if (e.id == id) { out_row = ROW_HASHED | e.index; return &hpersons[e.index]; }
                if (!e.id) return nullptr;
            }
        }
        const size_t idx = id_index(id);
        if (idx < persons.size()) { out_row = (u32)idx; return &persons[idx]; }
        return nullptr;
    }
    Person* find_person(EntityId id) { return const_cast<Person*>(static_cast<const World*>(this)->find_person(id)); }
    bool person_alive(EntityId id) const { const Person* p = find_person(id); return p && (p->flags & PF_ALIVE); }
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
    Animal& animal(EntityId id) { return animals[id_index(id)]; }
    const Animal& animal(EntityId id) const { return animals[id_index(id)]; }
    bool animal_exists(EntityId id) const { return id && id_type(id) == T_ANIMAL && id_serial(id) > 0 && id_index(id) < animals.size(); }
    const Event& event(EventId id) const { return events[id_index(id)]; }
    Building& building(EntityId id) { return buildings[id_index(id)]; }
    const Building& building(EntityId id) const { return buildings[id_index(id)]; }
    Site& site(EntityId id) { return sites[id_index(id)]; }
    const Site& site(EntityId id) const { return sites[id_index(id)]; }

    // All persons in ascending ID order (serial first; hashed IDs are larger).
    template <class F> void each_person(F&& f) { for (auto& p : persons) f(p); for (u32 k : horder) f(hpersons[k]); }
    template <class F> void each_person(F&& f) const { for (auto& p : persons) f(p); for (u32 k : horder) f(hpersons[k]); }
    // Alive persons only, in the same ascending-ID order as each_person (perf, M1 S11): a scan whose
    // body ignores dead persons gives identical results through either.
    // Rows of hashed persons are scattered (random ids), so scans prefetch a few rows ahead (perf only).
    template <class F> void each_living(F&& f) {
        for (size_t i = 0; i < living_row.size(); ++i) {
            if (i + kScanAhead < living_row.size()) prefetch_row(living_row[i + kScanAhead]);
            f(row(living_row[i]));
        }
    }
    template <class F> void each_living(F&& f) const {
        const size_t n = living_row.size();
        for (size_t i = 0; i < n; ++i) {
            if (i + kScanAhead < n) prefetch_row(living_row[i + kScanAhead]);
            f(row(living_row[i]));
        }
    }
    static constexpr size_t kScanAhead = 8;
    void prefetch_row(u32 r) const { prefetch_person(&row(r)); }
    // The two hot lines of a row (see Person); the cold tail is fetched on demand.
    static void prefetch_person(const Person* p) {
        const char* b = reinterpret_cast<const char*>(p);
        __builtin_prefetch(b); __builtin_prefetch(b + 64);
    }
    // Perf only (S11 round 2): start the fetch of what a lookup of `id` reads first (the hashed index slot,
    // or the row of a serial person), and of a byte range. Prefetches never change a result.
    void prefetch_id(EntityId id) const {
        if (!id || id_type(id) != T_PERSON) return;
        if (id_hashed(id)) { if (!hp_index.empty()) __builtin_prefetch(&hp_index[hp_bucket(id) & (hp_index.size() - 1)]); }
        else if (id_index(id) < persons.size()) prefetch_person(&persons[id_index(id)]);
    }
    static void prefetch_range(const void* p, size_t bytes) {
        const char* b = static_cast<const char*>(p);
        for (size_t o = 0; o < bytes; o += 64) __builtin_prefetch(b + o);
        if (bytes) __builtin_prefetch(b + bytes - 1);
    }
    // A walk over household ids (a settlement's list) calls this at each step i: it starts the fetch of
    // the row kRowAhead steps ahead and of the members of the row kMemAhead steps ahead, whose row was
    // requested earlier (perf only, S11 round 2).
    static constexpr size_t kRowAhead = 12, kMemAhead = 6;
    void prefetch_household_ahead(const std::vector<EntityId>& hs, size_t i) const {
        if (i + kRowAhead < hs.size()) __builtin_prefetch(&households[id_index(hs[i + kRowAhead])]);
        if (i + kMemAhead < hs.size()) __builtin_prefetch(households[id_index(hs[i + kMemAhead])].members.data());
    }
    static constexpr u32 ROW_HASHED = 0x80000000u;
    Person& row(u32 r) { return (r & ROW_HASHED) ? hpersons[r & ~ROW_HASHED] : persons[r]; }
    const Person& row(u32 r) const { return (r & ROW_HASHED) ? hpersons[r & ~ROW_HASHED] : persons[r]; }
    u32 row_ref_of(EntityId id) const { return id_hashed(id) ? (ROW_HASHED | (u32)(hperson(id) - hpersons.data())) : (u32)id_index(id); }
    template <class F> void each_settlement_living(EntityId sid, F&& f) {
        if (!sid || id_type(sid) != T_SETTLEMENT) return;
        const size_t si = id_index(sid);
        if (si >= settlement_living.size()) return;
        const auto& v = settlement_living[si];
        for (size_t i = 0; i < v.size(); ++i) f(row(v[i]));
    }
    template <class F> void each_settlement_living(EntityId sid, F&& f) const {
        if (!sid || id_type(sid) != T_SETTLEMENT) return;
        const size_t si = id_index(sid);
        if (si >= settlement_living.size()) return;
        const auto& v = settlement_living[si];
        for (size_t i = 0; i < v.size(); ++i) f(row(v[i]));
    }
    template <class F> void each_faction_living(EntityId fid, F&& f) {
        const size_t fi = fid ? (size_t)id_serial(fid) : 0;
        if (fi >= faction_living.size()) return;
        const auto& v = faction_living[fi];
        for (size_t i = 0; i < v.size(); ++i) f(row(v[i]));
    }
    template <class F> void each_faction_living(EntityId fid, F&& f) const {
        const size_t fi = fid ? (size_t)id_serial(fid) : 0;
        if (fi >= faction_living.size()) return;
        const auto& v = faction_living[fi];
        for (size_t i = 0; i < v.size(); ++i) f(row(v[i]));
    }
    void living_insert(EntityId id);                 // keeps living, living_row, settlement_living, faction_living sorted
    void living_erase(EntityId id);
    void set_person_residence(Person& p, EntityId new_res);
    void set_person_liege(Person& p, EntityId new_liege);
    void index_animal_settlements(const Animal& a, bool add);
    void on_household_migrated(EntityId hid, EntityId old_sid, EntityId new_sid);
    void ensure_sett_rng();
    void ensure_party_rng();

    // --- helpers shared by systems ---
    bool alive(const Person& p) const { return p.flags & PF_ALIVE; }
    bool at_war(EntityId a, EntityId b) const {      // inline (perf, S11 round 2)
        if (!a || !b) return false;
        for (auto& x : faction(a).wars) if (x.other == b) return true;
        return false;
    }
    bool pacted(EntityId a, EntityId b) const {
        if (!a || !b) return false;
        for (auto& t : faction(a).treaties) if (t.other == b) return true;
        return false;
    }
    u32 realm_population(EntityId f) const;
    i32 towns_allowed() const;           // the most towns one realm may keep (Params::bounded: politics.max_realm_share of the peopled towns, at least one)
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
    // The person a household member would be if promoted now (id 0: none, or promoted already). Reads only.
    Person member_person(EntityId household, u32 member_index) const;
    EntityId promote_from(EntityId settlement, TagId role, EntityId liege, EventId cause);   // eldest free adult
    EntityId spawn_household(EntityId settlement, TagId role, u8 good);
    void rebuild_settlement_cache(Settlement& s, bool workers = true);
    void rebuild_derived();                          // after load: households lists, caches, slots, indexes
    void rebuild_hp_index();                         // after loading hpersons (rebuilds horder too)
    void compact_hpersons();                         // perf only: pack alive hpersons at front grouped by notable_slot
    void hp_index_insert(u32 index);
    void party_died(Party& p);                       // clears PTF_ALIVE and the live_* index
    void party_added(const Party& p);                // after parties.push_back
    void animal_added(const Animal& a);              // after animals.push_back (M4)
    void animal_died(Animal& a);                     // clears AF_ALIVE and live_animals (M4)
    void situation_opened(const Situation& s);       // after situations.push_back (M4)
    void situation_closed(const Situation& s);       // removes from open_situations (M4)
    void set_settlement_owner(EntityId sid, EntityId new_owner, EventId cause);
    void refresh_province_owner(EntityId prov, EventId cause);
    void appoint_governor(EntityId prov, EventId cause);
    void remember_wrong(EventId ev, EntityId realm);       // §20.22
    void kill_person(EntityId pid, EventId cause);
    void end_war(EntityId a, EntityId b);
    void destroy_realm(EntityId f, EntityId conqueror, EventId cause);
    void queue_reaction(EntityId target, EventId cause, u16 kind);
    void add_notable_slot(EntityId pid);
    void remove_notable_slot(EntityId pid);
    void set_opinion(Person& p, EntityId to, i16 v, u16 add_bonds = 0);
    inline void set_opinion_hint(Person& p, EntityId to, i16 v, u16 add_bonds, u8 hint) {
        if (hint < p.rels.size() && p.rels[hint].to == to) {
            Rel& r = p.rels[hint];
            if (r.opinion != v) r.opinion = v;
            if ((r.bonds & add_bonds) != add_bonds) r.bonds |= add_bonds;
            if (r.familiarity < 250) r.familiarity += 2;
            return;
        }
        set_opinion(p, to, v, add_bonds);
    }
    void meet_locals(EntityId pid);                  // new notable: edges to the notables of its town
    bool learn(Person& p, const Event& e, u8 hops, u8 salience);   // INFO row (returns true if p.facts changed)
    void witness(EventId ev);                        // notables who see or hear of a major event at once

    // --- M3 Sites and Buildings (sites.cpp). APPLY phase / worldgen only; no draw on any existing stream ---
    void settle_buildings(EntityId sid);             // after a settlement's households changed (the `touched` loop)
    struct BuildingLocalOut {
        std::vector<EntityId> need_build;
        u32 farms = 0;
        bool grew = false;
        bool has_ruined_dwelling = false;
    };
    void settle_buildings_local(EntityId sid, std::vector<u32>& vac0, std::vector<u32>& vac1, std::vector<u32>& clr, BuildingLocalOut& out);
    void settle_buildings_finish(EntityId sid, BuildingLocalOut& out);
    void buildings_firebreak(EntityId sid, EventId ev);
    void buildings_burned(EntityId sid, u32 n, EventId ev);
    void buildings_rebuilt(EntityId sid, u32 n, EventId ev);
    void buildings_cleared(EntityId sid, u32 n, EventId ev);  // the counter dropped without a rebuild (OP_FIRE_END clamp)
    void site_event(const Event& e);                 // emit() hook: settlement events that change the place

    // --- players (§20): no singleton; everything goes through the slot table ---
    PlayerSlot* slot_row(u8 slot);
    const PlayerSlot* slot_row(u8 slot) const;
    u8 slot_of(EntityId person) const;               // 255 = not a player
    // The faction's active directive of `kind` (DIRV), or null; kind 0: its first. The table holds at most one row
    // per faction and kind (per town for build_wall and declare_war); raise and lower taxes never hold together.
    const Directive* directive_of(EntityId faction, u8 kind = 0) const {
        for (const Directive& d : directives) if (d.faction == faction && (!kind || d.kind == kind)) return &d;
        return nullptr;
    }
    // The founded place of a settlement, or null (places.cpp). Empty in a world no player founded a place in.
    const Place* place_of(EntityId sid) const {
        for (const Place& p : places) if (p.settlement == sid) return &p;
        return nullptr;
    }
    Place* place_of(EntityId sid) { return const_cast<Place*>(static_cast<const World*>(this)->place_of(sid)); }
    // A player slot is active (joined and not left): the live cadence knobs apply (§20.9).
    bool live_player() const {
        for (auto& s : slots) if (s.flags & PSF_ACTIVE) return true;
        return false;
    }
    // Live politics (§20.9): extra faction/injector decision passes every P.live_pol_days days while a player is
    // joined; every per-pass chance is then scaled by 1 / passes per month so the rate per month is kept.
    bool live_politics() const { return P.live_pol_days < 30 && live_player(); }
    i32 live_passes_per_month() const { return (30 + P.live_pol_days - 1) / P.live_pol_days; }
    bool is_player(EntityId person) const { return person && person_exists(person) && (this->person(person).flags & PF_PLAYER); }
    // Region scope (§1.1, §20.4): the union over active slots of the focus province and its neighbours.
    std::vector<EntityId> region_provinces() const;
    // The host's road weather (OP_ROAD_WEATHER) holds at (x, z): it is known, a player is joined and the place lies in
    // the players' region. Elsewhere nobody's sky is known, and the old rules stand.
    bool road_weather_at(i32 x, i32 z) const;
    // The way from a to b (voxels) goes over a mountain: the line meets a map cell of BC_MOUNTAIN, or a quarter of a
    // kilometre and more of high ground on end (upland or mountain, 4096 voxels); two cells at either end are the towns'
    // own ground and left out. False without a map.
    bool over_mountain(i32 ax, i32 az, i32 bx, i32 bz) const;
    u16 compression_factor() const;                  // §20.6: smallest open request if every active slot has one, else 1
};

// Worldgen (worldgen.cpp): builds year-0 state from P and R.
void generate_world(World& w);
// M3 (sites.cpp): one Site per settlement and the founding-to-year-0 building history; run at the end of worldgen.
void generate_sites(World& w);
// M4 (animals.cpp): settlement livestock herds/flocks + wild biome packs; run at the end of worldgen (and on pre-M4 migration).
void generate_animals(World& w);
// Resolve knobs into P and R (worldgen.cpp).
void resolve_params(World& w, const Knobs& k, u64 seed);
// Valence of an event for one person, from that person's traits and allegiance (world.cpp).
i8 fact_valence(const World& w, const Person& p, const Event& e);
// One vast realm (§20.22): it holds half the towns that are anybody's, or more, politics.model is living, and the
// world's own rule lets a realm grow so great (not Params::bounded: there the greatest comes apart by risings, §20.20).
bool vast_realm(const World& w, EntityId realm);
} // namespace chr
