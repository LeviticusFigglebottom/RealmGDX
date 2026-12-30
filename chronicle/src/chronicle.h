// Chronicle: owns the World, runs the scheduler (SIM_CONTRACT §8.2) and the two-phase passes, and
// saves/loads snapshots (§15). Threading is injected through TaskRunner: a std::thread pool in
// chronicle_cli and in the GDExtension. Results never depend on the runner (sorted apply).
#pragma once
#include <functional>
#include <string>
#include <vector>
#include "pipeline.h"

namespace chr {
class Knobs;

struct TaskRunner {
    virtual ~TaskRunner() = default;
    virtual int workers() const = 0;
    // Run fn(0..n-1), any order, any thread; return when all are done.
    virtual void run(int n, const std::function<void(int)>& fn) = 0;
};

struct ChunkHash { char tag[5]; u64 hash; };

// Optional profiler (wall clock lives in the host, never in the library: SIM_CONTRACT §3.3).
enum SystemId { SYS_REACTION = 0, SYS_ARMY, SYS_FIRE_HOUR, SYS_ECONOMY, SYS_CARAVAN, SYS_FIRE_DAY, SYS_NOTABLE,
                SYS_FACTION, SYS_INJECTOR, SYS_DEMOGRAPHY, SYS_LAIR_MONTH, SYS_LAIR_STIR,
                SYS_ANIMAL, SYS_SITUATION_DETECT, SYS_SITUATION_TICK, SYS_COUNT };
extern const char* const kSystemNames[SYS_COUNT];
struct Profiler {
    virtual ~Profiler() = default;
    virtual void begin(int system) = 0;
    virtual void end(int system, size_t issuers, size_t commands) = 0;
};

class Chronicle {
public:
    // par_min: passes with fewer issuers run their intents inline (cheaper than a dispatch).
    // It is a performance knob only: results are identical for every value.
    Chronicle(TaskRunner* runner, u32 par_min) : runner_(runner), par_min_(par_min) {}
    bool create(const Knobs& knobs, u64 seed);
    // Journal external input (§15.3). Entries apply in the Inbox phase of their arrival tick.
    void submit(const JournalEntry& e);
    // Players (§20). Every call journals an entry; nothing touches the world until P0 of `arrival`.
    void submit_command(const PlayerCommand& pc, Tick arrival);
    // A player's place (OP_P_PLACE, §20.19): `words` = the action's own words (core_tokens.h PlaceAction).
    void submit_place(u8 slot, EntityId actor, u32 client_seq, EntityId place, u8 action, const std::vector<i64>& words, Tick arrival);
    void player_join(u8 slot, EntityId settlement, EntityId adopt, Tick arrival);
    void player_leave(u8 slot, u32 client_seq, Tick arrival);
    void set_focus_province(u8 slot, EntityId province, u32 client_seq, Tick arrival);   // N focus points
    void request_compression(u8 slot, u16 factor, u32 client_seq, Tick arrival);
    void submit_deed(const Deed& d, Tick arrival);
    // Advance through tick `end` inclusive. on_decade fires in the Decade phase (P9).
    void run_until(Tick end, const std::function<void(const Chronicle&)>& on_decade);
    const World& world() const { return w_; }
    World& world_mut() { return w_; }
    void set_profiler(Profiler* p) { prof_ = p; }
    void set_runner(TaskRunner* r) { runner_ = r; }
    u64 state_hash(std::vector<ChunkHash>* chunks) const;    // §16.1, save.cpp

    // Snapshot save/load (§15.1, save.cpp). load() needs the schema to resolve the stored knob table.
    std::vector<u8> save_bytes() const;
    bool save(const std::string& path) const;
    bool load_bytes(const std::vector<u8>& b, const std::string& schema_path, std::string& err);
    bool load(const std::string& path, const std::string& schema_path, std::string& err);
    // Delta encoders (§19.1 item 17, §20.5; versioned per chunk): rows keyed by EntityId with per-row field masks, every chunk.
    struct DeltaStats { u64 bytes = 0; u32 patched = 0, reshaped = 0, added = 0; };
    std::vector<u8> encode_delta(const Chronicle& base, DeltaStats* st = nullptr) const;   // base -> this
    bool apply_delta(const std::vector<u8>& d, std::string& err);                         // this must be base
    // Header of a save without loading it (tick and seed), for tools.
    static bool peek(const std::vector<u8>& b, u64& seed, Tick& tick);

    struct Stats { u64 ticks = 0, passes = 0, parallel_passes = 0, commands = 0; } stats;
private:
    void step(Tick t, const std::function<void(const Chronicle&)>& on_decade,
              Tick batch_end = -1, Tick* out_last_t = nullptr);
    void run_pass(const EntityId* issuers, size_t n, IntentFn fn, int system);
    void run_pass(const std::vector<EntityId>& issuers, IntentFn fn, int system) { run_pass(issuers.data(), issuers.size(), fn, system); }
    void run_economy_pass();
    void run_caravan_pass();
    void run_fire_day_pass();
    void run_situ_tick_pass();
    void run_notable_pass(size_t slot_idx);
    Tick run_notable_hours_batch(Tick t0, Tick end, bool first_in_progress = false, u32 first_pass = 0);
    void commit_notable_hour(Sink& cmds, NotableSink& nout, Tick tick, u32 pass);
    void ensure_sett_slices();
    bool par_ok() const;                                   // may this world dispatch at all (perf only)
    void apply_sinks(Sink* const* sinks, size_t nsinks);   // sort the sinks' commands and apply them
    World w_;
    TaskRunner* runner_;
    Profiler* prof_ = nullptr;
    u32 par_min_;
    EcoPassCache eco_cache_;
    CaravanSink all_caravan_;
    std::vector<CaravanSink> caravan_sinks_;
    struct CarKey { u64 key; u32 sink; u32 idx; };
    std::vector<CarKey> car_order_;
    std::vector<u32> car_sett_stamp_, car_wave0_, car_tail_;
    u32 car_sett_gen_ = 0;
    NotablePassCache notable_cache_;
    std::vector<World::NotableSlotEntry> notable_buf_;
    NotableSink all_notable_;
    std::vector<NotableSink> notable_sinks_;
    // Speculative multi-hour notable batch buffers (23 hours max within a single day).
    struct alignas(64) HourBuf {
        Sink cmds;
        NotableSink nout;
        std::vector<World::NotableSlotEntry> entries;
    };
    HourBuf hour_bufs_[24];
    Sink refresh_sink_;
    NotableSink refresh_nout_;
    std::vector<Command> merged_notable_cmds_;
    std::vector<u32> dirty_p_, dirty_hp_;
    u32 dirty_gen_ = 0;
    std::vector<World::BuildingLocalOut> bld_outs_;
    struct alignas(64) BldScratch { std::vector<u32> vac0, vac1, clr; };
    std::vector<BldScratch> bld_scratch_;
    std::vector<Sink> sinks_;
    struct SpanT { u64 key; EntityId issuer; u32 seq0, sink, begin, end; };   // one issuer's commands in a pass
    std::vector<SpanT> spans_;
    struct KeyIdx { u64 key; u32 idx; };
    std::vector<KeyIdx> order_;
    std::vector<u32> bucket_;
    void sort_spans();
    std::vector<Sink*> sink_ptrs_;
    Sink all_;
    std::vector<EntityId> ids_, ids2_;           // issuer lists, reused between passes (no per-hour allocation)
    // Cached immutable settlement lists/slices (rebuilt lazily when settlement count changes; never saved).
    size_t cached_sett_n_ = 0;
    std::vector<EntityId> all_sett_ids_;
    std::vector<EntityId> sett_day_slice_[6];
    void town_days_pass(Tick t);
    std::vector<EntityId> sett_month_slice_[12];
};
} // namespace chr
