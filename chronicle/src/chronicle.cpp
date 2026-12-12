#include "chronicle.h"
#include <algorithm>
#include "knobs.h"

namespace chr {
// Parallel dispatch threshold weight per system: a pass runs its intents in parallel when
// issuers x weight >= par_min. Heavy issuers (a settlement-year of demography, a realm-month)
// are worth a dispatch even when there are few of them (perf only: results never depend on it).
// Notables weigh 8 (S11 round 2): an hourly slot of ~20 notables is a chain of cold cache misses, and
// spreading it over the workers overlaps them (slots of 8+ notables go parallel at the default par_min).
static const u32 kParWeight[SYS_COUNT] = {1, 1, 1, 1, 1, 1, 8, 16, 1, 16, 1, 1, 1, 1, 1};
// ... and some issuers are so cheap that a dispatch costs more than it saves: the daily fire check is a
// few loads per town (measured slower in parallel at 6 threads), so it needs 8x the issuers. --par-min 1
// still forces every pass parallel (the determinism gates).
static const u32 kParDiv[SYS_COUNT] = {1, 1, 1, 1, 1, 8, 1, 1, 1, 1, 1, 1, 4, 8, 4};
// Small worlds run serial (S11 round 2 fix pass). Below kParColdWorld settlements (the 40-settlement Old
// Empire) a whole day of sim is ~30 us, so the workers never go to sleep between dispatches (they spin for
// 2 ms) and their spinning slows the main thread more than the few dispatched passes (caravans of 64+, the
// demography slices, the daily cache rebuild of all 40 towns) gain: 6 threads ran 3-8 % slower than 1.
// --par-min 1 still forces every pass parallel at any size (the determinism gates). Perf only: the
// partition never changes a result.
static const size_t kParColdWorld = 100;
bool Chronicle::par_ok() const {
    return runner_ && runner_->workers() > 1 && (par_min_ <= 1 || w_.settlements.size() >= kParColdWorld);
}
// Warm-up per system (perf only, S11 round 2): starts the cache misses of a run of intents together.
static const WarmFn kWarm[SYS_COUNT] = {nullptr, nullptr, nullptr, nullptr, nullptr, nullptr,
                                        warm_notable, nullptr, nullptr, nullptr, nullptr, nullptr,
                                        nullptr, nullptr, nullptr};
const char* const kSystemNames[SYS_COUNT] = {"reaction", "army", "fire_hour", "economy", "caravan", "fire_day",
                                             "notable", "faction", "injector", "demography", "lair_month", "lair_stir",
                                             "animal", "situ_det", "situ_tick"};

bool Chronicle::create(const Knobs& knobs, u64 seed) {
    w_ = World();
    resolve_params(w_, knobs, seed);
    generate_world(w_);
    w_.next_tick = 0;
    return true;
}

void Chronicle::submit(const JournalEntry& e) {
    JournalEntry x = e;
    if (x.slot == SLOT_HOST_SYSTEM) x.seq = (u32)w_.journal.size();   // host input: arrival order; players bring client_seq
    auto it = std::upper_bound(w_.journal.begin() + (long)w_.journal_cursor, w_.journal.end(), x, journal_before);
    w_.journal.insert(it, x);
}

// PlayerCommand (§20.2): journaled under its slot with seq = client_seq; P0 checks that the slot owns
// the actor and that client_seq is the slot's next number. The applier sees issuer = actor_id.
void Chronicle::submit_command(const PlayerCommand& pc, Tick arrival) {
    JournalEntry e;
    e.arrival = arrival; e.slot = pc.slot; e.seq = pc.client_seq; e.kind = JK_COMMAND;
    e.payload[0] = pc.op; e.payload[1] = (i64)pc.actor_id;
    e.ext.assign(pc.args, pc.args + 4);
    submit(e);
}
void Chronicle::player_join(u8 slot, EntityId settlement, EntityId adopt, Tick arrival) {
    JournalEntry e; e.arrival = arrival; e.slot = slot; e.seq = 0; e.kind = JK_PLAYER_JOIN;
    e.payload[0] = (i64)settlement; e.payload[1] = (i64)adopt;
    submit(e);
}
void Chronicle::player_leave(u8 slot, u32 client_seq, Tick arrival) {
    JournalEntry e; e.arrival = arrival; e.slot = slot; e.seq = client_seq; e.kind = JK_PLAYER_LEAVE;
    submit(e);
}
void Chronicle::set_focus_province(u8 slot, EntityId province, u32 client_seq, Tick arrival) {
    JournalEntry e; e.arrival = arrival; e.slot = slot; e.seq = client_seq; e.kind = JK_SET_FOCUS;
    e.payload[0] = (i64)province;
    submit(e);
}
void Chronicle::request_compression(u8 slot, u16 factor, u32 client_seq, Tick arrival) {
    JournalEntry e; e.arrival = arrival; e.slot = slot; e.seq = client_seq; e.kind = JK_REQUEST_COMPRESSION;
    e.payload[0] = factor;
    submit(e);
}
void Chronicle::submit_deed(const Deed& d, Tick arrival) {
    JournalEntry e; e.arrival = arrival; e.slot = d.slot; e.seq = d.bubble_seq; e.kind = JK_DEED;
    e.payload[0] = (i64)d.kind | ((i64)d.subkind << 16); e.payload[1] = (i64)d.agent; e.payload[2] = (i64)d.place; e.payload[3] = d.magnitude;
    const u8 nw = d.witness_count < 8 ? d.witness_count : 8;
    e.ext = {(i64)d.targets[0], (i64)d.targets[1], (i64)d.targets[2], (i64)nw};
    for (u8 i = 0; i < nw; ++i) e.ext.push_back((i64)d.witnesses[i]);
    // M4: append Deed payload[0..1] and trace/attribution (backward-compatible with 4+nw readers).
    e.ext.push_back(d.payload[0]);
    e.ext.push_back(d.payload[1]);
    e.ext.push_back((i64)d.trace | ((i64)d.attribution << 8));
    submit(e);
}

// Sort key (§8.1): (order_key, issuer, seq), a total order independent of thread count.
// An issuer's commands are contiguous and already in seq order, so sorting the per-issuer spans
// gives exactly that order at a fraction of the cost. Commands are applied where the intents left
// them (one sink per task), so a parallel pass copies nothing (perf, S11).
// Orders spans_ by (key, issuer, seq0) into order_. Spans are distinct under that order (an issuer
// appears once per pass), so the sorted order is unique and any correct sort yields it. Keys are
// uniform hashes, so a counting pass on their top bits leaves the array almost sorted and an
// insertion sort finishes it in linear time (perf, S11). Should two spans ever compare equal, the
// result is redone with std::sort so the behaviour matches the plain sort exactly.
void Chronicle::sort_spans() {
    const u32 n = (u32)spans_.size();
    auto less = [&](const KeyIdx& x, const KeyIdx& y) {
        if (x.key != y.key) return x.key < y.key;
        const SpanT& a = spans_[x.idx]; const SpanT& b = spans_[y.idx];
        if (a.issuer != b.issuer) return a.issuer < b.issuer;
        return a.seq0 < b.seq0;
    };
    order_.resize(n);
    if (n >= 32) {
        u32 bits = 1;
        while ((1u << bits) < n) ++bits;
        bucket_.assign((size_t)(1u << bits) + 1, 0);
        for (const SpanT& sp : spans_) ++bucket_[(sp.key >> (64 - bits)) + 1];
        for (size_t b = 1; b < bucket_.size(); ++b) bucket_[b] += bucket_[b - 1];
        for (u32 i = 0; i < n; ++i) order_[bucket_[spans_[i].key >> (64 - bits)]++] = {spans_[i].key, i};
    } else {
        for (u32 i = 0; i < n; ++i) order_[i] = {spans_[i].key, i};
    }
    for (u32 i = 1; i < n; ++i) {
        const KeyIdx x = order_[i];
        u32 j = i;
        for (; j > 0 && less(x, order_[j - 1]); --j) order_[j] = order_[j - 1];
        order_[j] = x;
    }
    for (u32 i = 1; i < n; ++i)
        if (!less(order_[i - 1], order_[i])) {
            for (u32 k = 0; k < n; ++k) order_[k] = {spans_[k].key, k};
            std::sort(order_.begin(), order_.end(), less);
            return;
        }
}

void Chronicle::apply_sinks(Sink* const* sinks, size_t nsinks) {
    spans_.clear();
    size_t ncmd = 0;
    for (u32 k = 0; k < (u32)nsinks; ++k) {
        const std::vector<Command>& cmds = sinks[k]->cmds;
        ncmd += cmds.size();
        for (u32 i = 0; i < (u32)cmds.size(); ++i) {
            if (i > 0 && cmds[i].issuer == cmds[i - 1].issuer) { spans_.back().end = i + 1; continue; }
            spans_.push_back({cmds[i].order_key, cmds[i].issuer, cmds[i].seq, k, i, i + 1});
        }
    }
    sort_spans();
    w_.touched.clear();
    for (const KeyIdx& o : order_) {
        const SpanT& sp = spans_[o.idx];
        const Sink& sk = *sinks[sp.sink];
        for (u32 i = sp.begin; i < sp.end; ++i) {
            const Command& c = sk.cmds[i];
            apply_command(w_, c, c.n_ext ? &sk.ext[c.ext] : nullptr);
        }
    }
    stats.commands += ncmd;
    // [derived] caches of settlements touched by this pass (deterministic: sorted ids).
    std::sort(w_.touched.begin(), w_.touched.end());
    w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
    // A settlement's cache rebuild reads only its own households and writes only its own population and
    // workers, and settle_buildings never reads those or writes what a rebuild reads, so the rebuilds of a
    // big batch (a demography pass) run in parallel first (perf, S11 round 2); the buildings follow
    // serially in id order (they append to the shared Building table).
    const size_t nt = w_.touched.size();
    if (par_ok() && nt >= 8) {
        const int tasks = (int)std::min(nt, (size_t)runner_->workers() * 2);
        runner_->run(tasks, [&](int k) {
            for (size_t i = (size_t)k * nt / (size_t)tasks; i < (size_t)(k + 1) * nt / (size_t)tasks; ++i)
                w_.rebuild_settlement_cache(w_.settlement(w_.touched[i]));
        });
    } else {
        for (EntityId s : w_.touched) w_.rebuild_settlement_cache(w_.settlement(s));
    }
    for (EntityId s : w_.touched) w_.settle_buildings(s);   // M3 buildings follow the households
    w_.touched.clear();
}

void Chronicle::run_pass(const std::vector<EntityId>& issuers, IntentFn fn, int system) {
    if (issuers.empty()) return;
    if (prof_) prof_->begin(system);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    const WarmFn warm = kWarm[system];
    auto intents = [&](const std::vector<EntityId>& list, Sink& out) {
        if (warm) warm(w_, list.data(), list.size(), w_.tick);
        for (EntityId id : list) {
            Ctx c{w_, w_.tick, id, out, 0};
            c.key_pass = pass; c.key_lazy = true;        // prefix and key on first use (pipeline.h, same bits)
            fn(c);
        }
    };
    const u64 before = stats.commands;
    if (!par_ok() || issuers.size() * kParWeight[system] < (size_t)par_min_ * kParDiv[system]) {
        all_.clear();
        intents(issuers, all_);
        Sink* one = &all_;
        apply_sinks(&one, 1);
    } else {
        // INTENT in parallel (S11 round 2): the issuer list is cut into contiguous chunks, claimed by the
        // workers and the caller. Notables get one chunk per worker (a chunk of several lets their warm-up
        // overlap the misses); other systems four per worker, so uneven issuers balance out. Partitioning
        // by home province (round 1) read every issuer's row on this thread before the dispatch (a cold
        // notable row, a caravan's position on the map). The partition never changes a result: every
        // command is applied in (key, issuer, seq) order.
        const size_t n = issuers.size();
        const size_t nc = std::min(n, (size_t)runner_->workers() * (system == SYS_NOTABLE ? 1 : 4));
        if (parts_.size() < nc) parts_.resize(nc);
        if (sinks_.size() < nc) sinks_.resize(nc);
        for (size_t k = 0; k < nc; ++k) parts_[k].assign(issuers.begin() + (long)(k * n / nc), issuers.begin() + (long)((k + 1) * n / nc));
        runner_->run((int)nc, [&](int k) { sinks_[(size_t)k].clear(); intents(parts_[(size_t)k], sinks_[(size_t)k]); });
        sink_ptrs_.clear();
        for (size_t k = 0; k < nc; ++k) sink_ptrs_.push_back(&sinks_[k]);
        apply_sinks(sink_ptrs_.data(), sink_ptrs_.size());
        ++stats.parallel_passes;
    }
    if (prof_) prof_->end(system, issuers.size(), (size_t)(stats.commands - before));
}

void Chronicle::step(Tick t, const std::function<void(const Chronicle&)>& on_decade) {
    World& w = w_;
    w.tick = t; w.pass_index = 0;
    ++stats.ticks;
    // P0 Inbox: journaled external input, in (arrival, slot, seq) order, serial, no intent step.
    while (w.journal_cursor < w.journal.size() && w.journal[w.journal_cursor].arrival <= t) {
        const JournalEntry& e = w.journal[w.journal_cursor++];
        apply_journal_entry(w, e);                    // players.cpp
        std::sort(w.touched.begin(), w.touched.end());
        w.touched.erase(std::unique(w.touched.begin(), w.touched.end()), w.touched.end());
        for (EntityId s : w.touched) { w.rebuild_settlement_cache(w.settlement(s)); w.settle_buildings(s); }
        w.touched.clear();
    }
    // P1 Reactions due now, sorted by (target, cause, seq), run as intents for their target.
    if (!w.reactions.empty()) {
        std::vector<Reaction> due, later;
        for (auto& r : w.reactions) (r.due <= t ? due : later).push_back(r);
        if (!due.empty()) {
            w.reactions.swap(later);
            std::sort(due.begin(), due.end(), [](const Reaction& a, const Reaction& b) {
                if (a.target != b.target) return a.target < b.target;
                if (a.cause != b.cause) return a.cause < b.cause;
                return a.seq < b.seq;
            });
            const u32 pass = w.pass_index++;
            Sink& cmds = all_;
            cmds.clear();
            u32 seq = 0;
            for (size_t i = 0; i < due.size(); ++i) {               // seq runs on across one target's reactions
                const Reaction& r = due[i];
                if (i > 0 && due[i - 1].target != r.target) seq = 0;
                Ctx c{w, t, r.target, cmds, rng(w.R, r.target, Stream::SYS_ApplyOrder, (u64)t, pass), &r, seq};
                intent_reaction(c);
                seq = c.seq;
            }
            Sink* one = &cmds;
            apply_sinks(&one, 1);
        }
    }
    if (t % TICKS_PER_HOUR != 0) return;
    std::vector<EntityId>& ids = ids_;
    // P4 World.Hourly: armies, then burning settlements.
    ids = w.live_armies;
    run_pass(ids, intent_army, SYS_ARMY);
    ids.clear();
    if (w.fires_burning) for (auto& s : w.settlements) if (s.fire_active) ids.push_back(s.id);
    run_pass(ids, intent_fire_hour, SYS_FIRE_HOUR);
    const bool day = minute_of_day(t) == 0;
    // P5 World.Daily: economy, caravans, fire risk and rebuilding.
    if (day) {
        ids.clear();
        for (auto& s : w.settlements) ids.push_back(s.id);
        run_pass(ids, intent_economy, SYS_ECONOMY);
        std::vector<EntityId>& cv = ids2_;
        cv = w.live_caravans;
        run_pass(cv, intent_caravan, SYS_CARAVAN);
        run_pass(ids, intent_fire_day, SYS_FIRE_DAY);
        // M4 Situations (§8.2 P5): advance open clocks/moot daily; detect new Situations on a 6-day slice.
        if (!w.open_situations.empty()) {
            std::vector<EntityId>& os = ids2_;
            os = w.open_situations;
            run_pass(os, intent_situation_tick, SYS_SITUATION_TICK);
        }
        if (w.P.quests_density > 0) {
            std::vector<EntityId>& sd = ids2_;
            sd.clear();
            const i64 d_now = dow(t);
            for (auto& s : w.settlements) if ((i64)(mix64(s.id) % 6) == d_now) sd.push_back(s.id);
            run_pass(sd, intent_situation_detect, SYS_SITUATION_DETECT);
        }
        // Lairs (§19.1 item 20, §8.2 P5): monthly growth/raid pass, sliced so a lair runs on the day of
        // the month mix64(site_id) % 30. No lair rows exist until the monster tables land (WG_Lairs), so
        // the list is empty and the pass costs nothing (no pass index is used).
        if (!w.lairs.empty()) {
            std::vector<EntityId>& lm = ids2_;
            lm.clear();
            for (EntityId l : w.lairs) if ((i64)(mix64(l) % 30) == day_of_month(t)) lm.push_back(l);
            run_pass(lm, intent_lair_month, SYS_LAIR_MONTH);
        }
    }
    // P6 World.WeeklySliced: notables whose slot is this hour of the week.
    if (!w.notable_slots.empty()) {
        std::vector<EntityId>& slot = ids2_;      // a copy: the applier edits notable_slots
        slot = w.notable_slots[(size_t)(dow(t) * 24 + hour_of_day(t))];
        run_pass(slot, intent_notable, SYS_NOTABLE);
    }
    // Lair weekly stir in P6: lairs whose hour of the 6-day week (144 slots, as notables) is this hour
    // (empty until lairs exist).
    if (!w.lairs.empty()) {
        std::vector<EntityId>& st = ids2_;
        st.clear();
        const u64 week_slots = (u64)(TICKS_PER_WEEK / TICKS_PER_HOUR);
        for (EntityId l : w.lairs) if ((i64)(mix64(l) % week_slots) == dow(t) * 24 + hour_of_day(t)) st.push_back(l);
        run_pass(st, intent_lair_stir, SYS_LAIR_STIR);
    }
    // P7 World.Monthly (unsliced) and P8 World.YearlySliced (settlement month = mix64(id) % 12).
    if (day && day_of_month(t) == 0) {
        ids.clear();
        for (auto& f : w.factions) if (f.flags & FF_ALIVE) ids.push_back(f.id);
        run_pass(ids, intent_faction, SYS_FACTION);
        ids.clear();
        for (auto& p : w.provinces) ids.push_back(p.id);
        run_pass(ids, intent_injector, SYS_INJECTOR);
        ids.clear();
        for (auto& s : w.settlements) if ((i64)(mix64(s.id) % 12) == month_of(t)) ids.push_back(s.id);
        run_pass(ids, intent_demography, SYS_DEMOGRAPHY);
        // M4 Seasonal Animals (grazing, growth, predation): once per season.
        const i64 sm = std::max<i64>(1, w.P.days_per_season / 30);
        if (!w.live_animals.empty() && month_of(t) % sm == 0) {
            std::vector<EntityId>& an = ids2_;
            an = w.live_animals;
            run_pass(an, intent_animal_season, SYS_ANIMAL);
        }
    }
    // P9 Decade: golden hash point (event compaction is not implemented yet).
    if (t > 0 && t % TICKS_PER_YEAR == 0 && year_of(t) % 10 == 0) {
        w.next_tick = t + 1;                     // the state at P9 resumes at the next tick
        if (on_decade) on_decade(*this);
    }
}

void Chronicle::run_until(Tick end, const std::function<void(const Chronicle&)>& on_decade) {
    // §2.3: never iterate empty ticks; jump to the next hour, journal arrival or reaction.
    while (true) {
        Tick nx = w_.next_tick;
        Tick t = (nx + TICKS_PER_HOUR - 1) / TICKS_PER_HOUR * TICKS_PER_HOUR;
        if (w_.journal_cursor < w_.journal.size()) t = std::min(t, std::max(nx, w_.journal[w_.journal_cursor].arrival));
        for (auto& r : w_.reactions) t = std::min(t, std::max(nx, r.due));
        if (t > end) break;
        step(t, on_decade);
        w_.next_tick = t + 1;
    }
    // Snapshots taken after run_until(end) resume at end + 1 (nothing between is due).
    if (w_.next_tick <= end) w_.next_tick = end + 1;
}
} // namespace chr
