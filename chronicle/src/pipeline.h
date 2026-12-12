// Intent context and system entry points (SIM_CONTRACT §8).
// An intent function READS the world and EMITS commands. It must be pure: no statics, no
// mutation, all randomness through ctx.rng(stream) (one cursor per stream per call).
#pragma once
#include <vector>
#include "world.h"

namespace chr {
// One sink per intent task: commands plus their variable-length payload (M1: an 8-good settlement
// day is ONE command with ~30 words instead of nine commands; rebased when sinks are merged).
struct Sink {
    std::vector<Command> cmds;
    std::vector<i64> ext;
    void clear() { cmds.clear(); ext.clear(); ext.push_back(0); }   // offset 0 = "no payload"
};

struct Ctx {
    const World& w;
    Tick tick;
    EntityId issuer;
    Sink& out;
    u64 order_key;
    const Reaction* reaction = nullptr;
    u32 seq = 0;

    // Lazy prefix and sort key (perf, S11 round 3). The scheduler leaves both unset: the issuer's entity prefix
    // rng_entity(w.R, issuer) is computed on the first cursor, and order_key = rng(seed, issuer, SYS_ApplyOrder,
    // tick, key_pass) on the first emit. Most issuers of some passes never draw or never emit (a resting
    // caravan, a town with no fire), and a draw that is never made changes nothing: same bits.
    mutable u64 issuer_h = 0;            // rng_entity(w.R, issuer) once computed (0 = not yet)
    u32 key_pass = 0;                    // pass index of the lazy order_key
    bool key_lazy = false;               // order_key is not computed yet
    u64 entity_h() const { if (!issuer_h) issuer_h = rng_entity(w.R, issuer); return issuer_h; }
    RngCursor rng(Stream s) const { return RngCursor(w.R, issuer, entity_h(), s, (u64)tick); }
    RngCursor rng(Stream s, EntityId entity) const {
        return entity == issuer ? RngCursor(w.R, entity, entity_h(), s, (u64)tick) : RngCursor(w.R, entity, s, (u64)tick);
    }
    u64 key() {
        if (key_lazy) { order_key = RngCursor(w.R, issuer, entity_h(), Stream::SYS_ApplyOrder, (u64)tick).at(key_pass); key_lazy = false; }
        return order_key;
    }
    void emit(u16 op, EntityId target, i64 a0 = 0, i64 a1 = 0, i64 a2 = 0, i64 a3 = 0, EventId cause = 0, u16 flags = 0) {
        out.cmds.push_back(Command{issuer, seq++, op, flags, target, {a0, a1, a2, a3}, cause, key(), 0, 0});
    }
    // Command with a variable payload (values copied into the sink's ext buffer).
    void emit_ext(u16 op, EntityId target, const i64* v, u32 n, i64 a0 = 0, i64 a1 = 0, EventId cause = 0) {
        u32 off = (u32)out.ext.size();
        out.ext.insert(out.ext.end(), v, v + n);
        out.cmds.push_back(Command{issuer, seq++, op, 0, target, {a0, a1, 0, 0}, cause, key(), off, n});
    }
};
using IntentFn = void (*)(Ctx&);
// Optional per-system warm-up, run before a run of intents (perf only: it reads, never draws for real).
using WarmFn = void (*)(const World&, const EntityId* ids, size_t n, Tick tick);
void warm_notable(const World&, const EntityId*, size_t, Tick);    // sys_people.cpp

// Systems. Each is one pass in the scheduler (chronicle.cpp).
void intent_army(Ctx&);         // P4 hourly   : armies move, besiege, fight           (sys_politics.cpp)
void intent_fire_hour(Ctx&);    // P4 hourly   : burning settlements (abstract fire)    (sys_economy.cpp)
void intent_economy(Ctx&);      // P5 daily    : production, consumption, prices, indices
void intent_caravan(Ctx&);      // P5 daily    : caravan parties load, travel, sell, return
void intent_fire_day(Ctx&);     // P5 daily    : accidental ignition, rebuilding
void intent_notable(Ctx&);      // P6 weekly   : opinions, rumours, plots, marriage, births (sys_people.cpp)
void intent_faction(Ctx&);      // P7 monthly  : admin, cohesion, legitimacy, war, peace, annexation
void intent_injector(Ctx&);     // P7 monthly  : plague, drought, ore strike
void intent_demography(Ctx&);   // P8 yearly   : births, deaths, splits, migration
void intent_reaction(Ctx&);     // P1          : succession, response to revolt
void intent_animal_season(Ctx&);     // P7 seasonal : livestock grazing/growth + wild biome packs/predation (animals.cpp)
void intent_situation_detect(Ctx&);  // P5 daily-sl : detect M4 6-kind Situations from world conditions (situations.cpp)
void intent_situation_tick(Ctx&);    // P5 daily    : advance visible clocks, strikes, organic moot transitions (situations.cpp)

// Applier (apply*.cpp): validate against the current state, then mutate. Serial only.
// `ext` points at the command's payload (n_ext words) or is null.
void apply_command(World& w, const Command& c, const i64* ext);
void apply_journal_entry(World& w, const JournalEntry& e);
// Lair passes (§19.1): hooks only; lair rows and their MON_* draws land with the monster tables.
inline void intent_lair_month(Ctx&) {}
inline void intent_lair_stir(Ctx&) {}   // P6 weekly stir
bool apply_player(World& w, const Command& c, const i64* ext);   // player ops and deeds (players.cpp)
bool apply_economy(World& w, const Command& c, const i64* ext);    // ops of sys_economy.cpp
bool apply_people(World& w, const Command& c, const i64* ext);     // ops of sys_people.cpp
bool apply_m4(World& w, const Command& c, const i64* ext);         // M4 ops: animals + situations (situations.cpp / animals.cpp)
bool apply_animal_season(World& w, const Command& c);              // animals.cpp
u32 settlement_tier_for_pop(u32 pop);
TagId role_of_good(u8 good);                                       // sys_people.cpp
void spawn_caravan(World& w, EntityId settlement);                 // worldgen.cpp (also on tier growth)

// Shared numbers (sys_economy.cpp) used by worldgen and views.
extern const fx kGoodBase[NUM_GOODS];
} // namespace chr
