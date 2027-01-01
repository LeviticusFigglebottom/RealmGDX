#include "lairs.h"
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
    cached_sett_n_ = 0;
    notable_cache_.fac_gen = 0;
    resolve_params(w_, knobs, seed);
    if (!w_.wd_error.empty()) return false;          // v2 host data missing: refuse rather than fall back
    resolve_directive_params(w_, knobs);              // players.cpp (staged politics.directive_* knobs)
    resolve_live_params(w_, knobs);                   // players.cpp (staged live cadence knobs)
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
void Chronicle::submit_place(u8 slot, EntityId actor, u32 seq, EntityId place, u8 action, const std::vector<i64>& words, Tick arrival) {
    JournalEntry e;
    e.arrival = arrival; e.slot = slot; e.seq = seq; e.kind = JK_COMMAND;
    e.payload[0] = OP_P_PLACE; e.payload[1] = (i64)actor;
    e.ext = {(i64)place, (i64)action};
    e.ext.insert(e.ext.end(), words.begin(), words.end());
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
    if (ncmd == 0) return;
    sort_spans();
    w_.touched.clear();
    for (const KeyIdx& o : order_) {
        const SpanT& sp = spans_[o.idx];
        const Sink& sk = *sinks[sp.sink];
        for (u32 i = sp.begin; i < sp.end; ++i) {
            if (i + 6 < sp.end && sk.cmds[i + 6].op == OP_HOUSEHOLD_YEAR)
                __builtin_prefetch(&w_.households[id_index(sk.cmds[i + 6].target)]);
            if (i + 3 < sp.end && sk.cmds[i + 3].op == OP_HOUSEHOLD_YEAR)
                __builtin_prefetch(w_.households[id_index(sk.cmds[i + 3].target)].members.data());
            const Command& c = sk.cmds[i];
            apply_command(w_, c, c.n_ext ? &sk.ext[c.ext] : nullptr);
        }
    }
    stats.commands += ncmd;
    if (w_.touched.empty()) return;
    // [derived] caches of settlements touched by this pass (deterministic: sorted ids).
    std::sort(w_.touched.begin(), w_.touched.end());
    w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
    const size_t nt = w_.touched.size();
    if (par_ok() && nt >= 8) {
        if (bld_outs_.size() < nt) bld_outs_.resize(nt);
        const int tasks = (int)nt;
        if (bld_scratch_.size() < (size_t)tasks) bld_scratch_.resize((size_t)tasks);
        runner_->run(tasks, [&](int k) {
            auto& sc = bld_scratch_[(size_t)k];
            const size_t i = (size_t)k;
            const EntityId sid = w_.touched[i];
            Settlement& s = w_.settlement(sid);
            w_.rebuild_settlement_cache(s);
            if (s.buildings_dirty) w_.settle_buildings_local(sid, sc.vac0, sc.vac1, sc.clr, bld_outs_[i]);
        });
        for (size_t i = 0; i < nt; ++i) {
            Settlement& s = w_.settlement(w_.touched[i]);
            if (s.buildings_dirty) { w_.settle_buildings_finish(w_.touched[i], bld_outs_[i]); s.buildings_dirty = false; }
        }
    } else {
        for (EntityId sid : w_.touched) {
            Settlement& s = w_.settlement(sid);
            w_.rebuild_settlement_cache(s);
            if (s.buildings_dirty) { w_.settle_buildings(sid); s.buildings_dirty = false; }
        }
    }
    w_.touched.clear();
}

void Chronicle::ensure_sett_slices() {
    const size_t n = w_.settlements.size();
    if (cached_sett_n_ == n && (n == 0 || all_sett_ids_[0] == w_.settlements[0].id)) return;
    cached_sett_n_ = n;
    all_sett_ids_.clear(); all_sett_ids_.reserve(n);
    for (int d = 0; d < 6; ++d) sett_day_slice_[d].clear();
    for (int m = 0; m < 12; ++m) sett_month_slice_[m].clear();
    for (const auto& s : w_.settlements) {
        all_sett_ids_.push_back(s.id);
        const u64 mh = mix64(s.id);
        sett_day_slice_[mh % 6].push_back(s.id);
        sett_month_slice_[mh % 12].push_back(s.id);
    }
}

// The towns players live in, day by day (pipeline.h, town_by_days). A town he has left has the rest of its year reckoned at once, today:
// whoever had no day yet has one, and nobody a second. On the first of a month it runs after the monthly pass, which leaves out the
// towns that go by days: a town given up on its own day is reckoned whole here, and not there too.
void Chronicle::town_days_pass(Tick t) {
    World& w = w_;
    std::vector<EntityId> home;
    if (!w.town_days_off)
        for (const PlayerSlot& s : w.slots) {
            if (!(s.flags & PSF_ACTIVE) || !w.person_exists(s.person)) continue;
            const EntityId r = w.person(s.person).residence;
            if (id_type(r) == T_SETTLEMENT && id_serial(r) && id_index(r) < w.settlements.size()) home.push_back(r);
        }
    std::sort(home.begin(), home.end()); home.erase(std::unique(home.begin(), home.end()), home.end());
    std::vector<EntityId> now, rest;
    for (const TownDays& r : w.town_days) {
        const bool his = std::binary_search(home.begin(), home.end(), r.town);
        if (!town_by_days(w, r.town, t)) continue;
        (his ? now : rest).push_back(r.town);
    }
    run_pass(now, intent_town_day, SYS_DEMOGRAPHY);
    run_pass(rest, intent_town_rest, SYS_DEMOGRAPHY);
    std::vector<TownDays> keep;
    for (EntityId h : home) {
        Tick since = t;
        for (const TownDays& r : w.town_days) if (r.town == h) since = r.since;
        keep.push_back({h, since});
    }
    w.town_days.swap(keep);
}

void Chronicle::run_economy_pass() {
    const size_t n = w_.settlements.size();
    if (n == 0) return;
    if (prof_) prof_->begin(SYS_ECONOMY);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    w_.ensure_sett_rng();
    prepare_economy_pass(w_, eco_cache_);
    eco_cache_.sett.resize(n);
    EcoPassCache::SettSnap* snaps = eco_cache_.sett.data();
    const Tick tick = w_.tick;
    size_t deferred = 0;
    if (!par_ok() || n * kParWeight[SYS_ECONOMY] < (size_t)par_min_ * kParDiv[SYS_ECONOMY]) {
        all_.clear();
        for (u32 si = 0; si < (u32)n; ++si) {
            if (si + 2 < (u32)n) __builtin_prefetch(&w_.settlements[si + 2]);
            economy_day_settlement(w_, si, tick, pass, all_, eco_cache_, &snaps[si]);
        }
        deferred = all_.cmds.size();
        if (deferred) {
            Sink* one = &all_;
            apply_sinks(&one, 1);
        }
    } else {
        const size_t nc = std::min(n, (size_t)runner_->workers() * 4);
        if (sinks_.size() < nc) sinks_.resize(nc);
        runner_->run((int)nc, [&](int k) {
            const size_t lo = (size_t)k * n / nc;
            const size_t hi = (size_t)(k + 1) * n / nc;
            Sink& sk = sinks_[(size_t)k];
            sk.clear();
            for (size_t si = lo; si < hi; ++si) {
                if (si + 2 < hi) __builtin_prefetch(&w_.settlements[si + 2]);
                economy_day_settlement(w_, (u32)si, tick, pass, sk, eco_cache_, &snaps[si]);
            }
        });
        sink_ptrs_.clear();
        for (size_t k = 0; k < nc; ++k) {
            if (!sinks_[k].cmds.empty()) {
                deferred += sinks_[k].cmds.size();
                sink_ptrs_.push_back(&sinks_[k]);
            }
        }
        if (!sink_ptrs_.empty()) apply_sinks(sink_ptrs_.data(), sink_ptrs_.size());
        ++stats.parallel_passes;
    }
    stats.commands += (n - deferred);
    if (prof_) prof_->end(SYS_ECONOMY, n, n);
}

void Chronicle::run_caravan_pass() {
    const size_t n = w_.live_caravans.size();
    if (n == 0) return;
    if (prof_) prof_->begin(SYS_CARAVAN);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    w_.ensure_party_rng();
    bool any_hostile = false;
    if (!w_.live_armies.empty()) {
        w_.faction_has_hostile_army.assign(w_.factions.size() + 1, 0);
        for (EntityId aid : w_.live_armies) {
            const EntityId ao = w_.party(aid).owner;
            if (ao && id_index(ao) < w_.factions.size()) {
                for (const auto& war : w_.faction(ao).wars) {
                    const size_t wi = (size_t)id_serial(war.other);
                    if (wi < w_.faction_has_hostile_army.size()) { w_.faction_has_hostile_army[wi] = 1; any_hostile = true; }
                }
            }
        }
    }
    const fx caravan_q = fx_clamp(fx_mul(FXR(1, 2), w_.R.chance_scale[stream_slot(Stream::ECO_Caravan)]), 0, FX_ONE);
    const EcoPassCache::SettSnap* snaps = eco_cache_.sett.data();
    const Tick tick = w_.tick;
    const EntityId* cids = w_.live_caravans.data();
    CaravanSink* active_sinks[64];
    std::vector<CaravanSink*> active_vec;
    CaravanSink** sk_ptrs = active_sinks;
    size_t n_sk = 0;
    if (!par_ok() || n * kParWeight[SYS_CARAVAN] < (size_t)par_min_ * kParDiv[SYS_CARAVAN]) {
        all_caravan_.clear();
        run_caravan_chunk(w_, snaps, cids, n, tick, pass, caravan_q, any_hostile, all_caravan_);
        active_sinks[0] = &all_caravan_;
        n_sk = 1;
    } else {
        const size_t nc = std::min(n, (size_t)runner_->workers() * 3);
        if (caravan_sinks_.size() < nc) caravan_sinks_.resize(nc);
        runner_->run((int)nc, [&](int k) {
            const size_t lo = (size_t)k * n / nc;
            const size_t hi = (size_t)(k + 1) * n / nc;
            CaravanSink& sk = caravan_sinks_[(size_t)k];
            sk.clear();
            run_caravan_chunk(w_, snaps, cids + lo, hi - lo, tick, pass, caravan_q, any_hostile, sk);
        });
        if (nc <= 64) {
            for (size_t k = 0; k < nc; ++k) active_sinks[k] = &caravan_sinks_[k];
        } else {
            active_vec.resize(nc);
            for (size_t k = 0; k < nc; ++k) active_vec[k] = &caravan_sinks_[k];
            sk_ptrs = active_vec.data();
        }
        n_sk = nc;
        ++stats.parallel_passes;
    }
    size_t total = 0, inline_tot = 0;
    for (size_t k = 0; k < n_sk; ++k) { total += sk_ptrs[k]->ops.size(); inline_tot += sk_ptrs[k]->inline_cmds; }
    stats.commands += inline_tot;
    if (total == 0) {
        if (prof_) prof_->end(SYS_CARAVAN, n, inline_tot);
        return;
    }
    // Radix bucket + insertion sort on (order_key, issuer): each caravan emits at most 1 command (seq == 0).
    car_order_.resize(total);
    if (total >= 32) {
        u32 bits = 1;
        while ((1u << bits) < total) ++bits;
        bucket_.assign((size_t)(1u << bits) + 1, 0);
        const u32 shift = 64 - bits;
        for (size_t k = 0; k < n_sk; ++k)
            for (const CaravanOp& op : sk_ptrs[k]->ops) ++bucket_[(op.order_key >> shift) + 1];
        for (size_t b = 1; b < bucket_.size(); ++b) bucket_[b] += bucket_[b - 1];
        for (u32 k = 0; k < (u32)n_sk; ++k) {
            const auto& ops = sk_ptrs[k]->ops;
            for (u32 i = 0; i < (u32)ops.size(); ++i)
                car_order_[bucket_[ops[i].order_key >> shift]++] = CarKey{ops[i].order_key, k, i};
        }
    } else {
        size_t pos = 0;
        for (u32 k = 0; k < (u32)n_sk; ++k) {
            const auto& ops = sk_ptrs[k]->ops;
            for (u32 i = 0; i < (u32)ops.size(); ++i)
                car_order_[pos++] = CarKey{ops[i].order_key, k, i};
        }
    }
    auto less = [&](const CarKey& a, const CarKey& b) {
        if (a.key != b.key) return a.key < b.key;
        return sk_ptrs[a.sink]->ops[a.idx].issuer < sk_ptrs[b.sink]->ops[b.idx].issuer;
    };
    for (size_t i = 1; i < total; ++i) {
        const CarKey x = car_order_[i];
        size_t j = i;
        for (; j > 0 && less(x, car_order_[j - 1]); --j) car_order_[j] = car_order_[j - 1];
        car_order_[j] = x;
    }
    w_.touched.clear();
    bool has_lost = false;
    for (size_t k = 0; k < n_sk && !has_lost; ++k)
        for (const CaravanOp& op : sk_ptrs[k]->ops) if (op.kind == 2) { has_lost = true; break; }
    auto apply_indexed = [&](const u32* idxs, size_t cnt) {
        for (size_t ii = 0; ii < cnt; ++ii) {
            if (ii + 6 < cnt) {
                const CarKey& pk = car_order_[idxs[ii + 6]];
                const CaravanOp& pop = sk_ptrs[pk.sink]->ops[pk.idx];
                const Party& pp = w_.parties[pop.party_idx];
                __builtin_prefetch(&pp);
                __builtin_prefetch(&pp.cargo[0]);
                __builtin_prefetch(&pp.cargo[4]);
                if (pop.home_idx < w_.settlements.size()) __builtin_prefetch(&w_.settlements[pop.home_idx].stock[0]);
                if (pop.kind == 0 && pop.target_idx < w_.settlements.size()) __builtin_prefetch(&w_.settlements[pop.target_idx].stock[0]);
                if (pop.has_leader_row) __builtin_prefetch(&w_.row(pop.leader_row).wealth);
            }
            const CarKey& ck = car_order_[idxs[ii]];
            const CaravanSink& sk = *sk_ptrs[ck.sink];
            const CaravanOp& op = sk.ops[ck.idx];
            apply_caravan_op(w_, snaps, op, op.kind == 1 ? &sk.cargos[op.cargo_idx] : nullptr);
        }
    };
    if (!has_lost && par_ok() && total >= 32) {
        // Conflict-serializable Wave 0 extraction: every op in Wave 0 touches pairwise-disjoint settlements & leaders
        // AND has zero earlier conflicting ops in sorted order, so running Wave 0 in parallel then Tail in sorted
        // order is 100% bit-identical to serial sorted apply.
        if (++car_sett_gen_ == 0) { car_sett_stamp_.assign(w_.settlements.size(), 0); car_sett_gen_ = 1; }
        else if (car_sett_stamp_.size() < w_.settlements.size()) car_sett_stamp_.resize(w_.settlements.size(), 0);
        if (++dirty_gen_ == 0) {
            dirty_p_.assign(w_.persons.size(), 0); dirty_hp_.assign(w_.hpersons.size(), 0); dirty_gen_ = 1;
        } else {
            if (dirty_p_.size() < w_.persons.size()) dirty_p_.resize(w_.persons.size(), 0);
            if (dirty_hp_.size() < w_.hpersons.size()) dirty_hp_.resize(w_.hpersons.size(), 0);
        }
        const u32 sg = car_sett_gen_, lg = dirty_gen_;
        car_wave0_.clear(); car_tail_.clear();
        for (u32 i = 0; i < (u32)total; ++i) {
            const CarKey& ck = car_order_[i];
            const CaravanOp& op = sk_ptrs[ck.sink]->ops[ck.idx];
            const u32 s1 = op.home_idx;
            const u32 s2 = (op.kind == 0) ? op.target_idx : op.home_idx;
            bool conflict = (car_sett_stamp_[s1] == sg) || (car_sett_stamp_[s2] == sg);
            bool has_l = false;
            u32 lr = 0;
            if (op.kind == 0) {
                if (op.has_leader_row) {
                    has_l = true; lr = op.leader_row;
                    const u32 idx = lr & ~World::ROW_HASHED;
                    if (lr & World::ROW_HASHED) { if (idx < dirty_hp_.size() && dirty_hp_[idx] == lg) conflict = true; }
                    else { if (idx < dirty_p_.size() && dirty_p_[idx] == lg) conflict = true; }
                } else if (w_.parties[op.party_idx].leader != 0) {
                    conflict = true;
                }
            }
            if (!conflict) car_wave0_.push_back(i);
            else car_tail_.push_back(i);
            car_sett_stamp_[s1] = sg;
            car_sett_stamp_[s2] = sg;
            if (has_l) {
                const u32 idx = lr & ~World::ROW_HASHED;
                if (lr & World::ROW_HASHED) { if (idx < dirty_hp_.size()) dirty_hp_[idx] = lg; }
                else { if (idx < dirty_p_.size()) dirty_p_[idx] = lg; }
            }
        }
        if (car_wave0_.size() >= 24) {
            const size_t nw = car_wave0_.size();
            const size_t nc = std::min(nw, (size_t)runner_->workers() * 2);
            runner_->run((int)nc, [&](int k) {
                const size_t lo = (size_t)k * nw / nc;
                const size_t hi = (size_t)(k + 1) * nw / nc;
                apply_indexed(car_wave0_.data() + lo, hi - lo);
            });
            if (!car_tail_.empty()) apply_indexed(car_tail_.data(), car_tail_.size());
        } else {
            for (size_t i = 0; i < total; ++i) {
                const CarKey& ck = car_order_[i];
                const CaravanSink& sk = *sk_ptrs[ck.sink];
                const CaravanOp& op = sk.ops[ck.idx];
                apply_caravan_op(w_, snaps, op, op.kind == 1 ? &sk.cargos[op.cargo_idx] : nullptr);
            }
        }
    } else {
        for (size_t i = 0; i < total; ++i) {
            if (i + 6 < total) {
                const CarKey& pk = car_order_[i + 6];
                const CaravanOp& pop = sk_ptrs[pk.sink]->ops[pk.idx];
                const Party& pp = w_.parties[pop.party_idx];
                __builtin_prefetch(&pp);
                __builtin_prefetch(&pp.cargo[0]);
                __builtin_prefetch(&pp.cargo[4]);
                if (pop.home_idx < w_.settlements.size()) __builtin_prefetch(&w_.settlements[pop.home_idx].stock[0]);
                if (pop.kind == 0 && pop.target_idx < w_.settlements.size()) __builtin_prefetch(&w_.settlements[pop.target_idx].stock[0]);
                if (pop.has_leader_row) __builtin_prefetch(&w_.row(pop.leader_row).wealth);
            }
            const CarKey& ck = car_order_[i];
            const CaravanSink& sk = *sk_ptrs[ck.sink];
            const CaravanOp& op = sk.ops[ck.idx];
            apply_caravan_op(w_, snaps, op, op.kind == 1 ? &sk.cargos[op.cargo_idx] : nullptr);
        }
    }
    stats.commands += total;
    if (!w_.touched.empty()) {
        std::sort(w_.touched.begin(), w_.touched.end());
        w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
        for (EntityId sid : w_.touched) {
            Settlement& s = w_.settlement(sid);
            w_.rebuild_settlement_cache(s);
            if (s.buildings_dirty) { w_.settle_buildings(sid); s.buildings_dirty = false; }
        }
        w_.touched.clear();
    }
    if (prof_) prof_->end(SYS_CARAVAN, n, total + inline_tot);
}

void Chronicle::run_fire_day_pass() {
    const size_t n = w_.settlements.size();
    if (n == 0) return;
    if (par_ok() && n * kParWeight[SYS_FIRE_DAY] >= (size_t)par_min_ * kParDiv[SYS_FIRE_DAY]) {
        run_pass(all_sett_ids_, intent_fire_day, SYS_FIRE_DAY);
        return;
    }
    if (prof_) prof_->begin(SYS_FIRE_DAY);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    const u64 before = stats.commands;
    all_.clear();
    fire_day_serial_pass(w_, w_.tick, pass, all_);
    if (!all_.cmds.empty()) {
        Sink* one = &all_;
        apply_sinks(&one, 1);
    }
    if (prof_) prof_->end(SYS_FIRE_DAY, n, (size_t)(stats.commands - before));
}

void Chronicle::run_situ_tick_pass() {
    const size_t n = w_.open_situations.size();
    if (n == 0) return;
    if (par_ok() && n * kParWeight[SYS_SITUATION_TICK] >= (size_t)par_min_ * kParDiv[SYS_SITUATION_TICK]) {
        std::vector<EntityId>& os = ids2_;
        os = w_.open_situations;
        run_pass(os, intent_situation_tick, SYS_SITUATION_TICK);
        return;
    }
    if (prof_) prof_->begin(SYS_SITUATION_TICK);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    const u64 before = stats.commands;
    all_.clear();
    u64 inline_cmds = 0;
    situation_tick_serial_pass(w_, w_.tick, pass, all_, inline_cmds);
    stats.commands += inline_cmds;
    if (!all_.cmds.empty()) {
        Sink* one = &all_;
        apply_sinks(&one, 1);
    }
    if (prof_) prof_->end(SYS_SITUATION_TICK, n, (size_t)(stats.commands - before));
}

void Chronicle::commit_notable_hour(Sink& cmds, NotableSink& nout, Tick tick, u32 pass) {
    if (!nout.has_complex) {
        for (const OpinionOp& op : nout.opinions)
            w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
        stats.commands += nout.opinions.size();
        if (!cmds.cmds.empty()) {
            Sink* one = &cmds;
            apply_sinks(&one, 1);
        }
        return;
    }
    merged_notable_cmds_.clear();
    merged_notable_cmds_.reserve(cmds.cmds.size() + nout.opinions.size());
    merged_notable_cmds_.insert(merged_notable_cmds_.end(), cmds.cmds.begin(), cmds.cmds.end());
    for (const OpinionOp& op : nout.opinions) {
        const u64 okey = mix64(mix64(op.h_apply ^ (u64)tick) ^ (u64)pass);
        merged_notable_cmds_.push_back(Command{op.issuer, op.seq, OP_SET_OPINION, 0, op.target, {op.value, 0, 0, 0}, 0, okey, 0, 0});
    }
    std::sort(merged_notable_cmds_.begin(), merged_notable_cmds_.end(), [](const Command& a, const Command& b) {
        if (a.order_key != b.order_key) return a.order_key < b.order_key;
        if (a.issuer != b.issuer) return a.issuer < b.issuer;
        return a.seq < b.seq;
    });
    w_.touched.clear();
    for (const Command& c : merged_notable_cmds_) apply_command(w_, c, nullptr);
    stats.commands += merged_notable_cmds_.size();
    if (!w_.touched.empty()) {
        std::sort(w_.touched.begin(), w_.touched.end());
        w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
        for (EntityId sid : w_.touched) {
            Settlement& s = w_.settlement(sid);
            w_.rebuild_settlement_cache(s);
            if (s.buildings_dirty) { w_.settle_buildings(sid); s.buildings_dirty = false; }
        }
        w_.touched.clear();
    }
}

Tick Chronicle::run_notable_hours_batch(Tick t0, Tick end, bool first_in_progress, u32 first_pass) {
    // Speculatively evaluate up to K consecutive hours of notables in ONE parallel dispatch.
    // All hours in the same day share disjoint notable slots (K <= 16 < 144) and the same weekly slice.
    // During chronological commit, any notable whose own or rumour-partner's facts were actually modified
    // by an earlier OP_SHARE_FACT in the batch is re-evaluated on live state; any complex notable op
    // (death/marry/birth/upbring/plot) or army event stops the batch right after committing that hour.
    Tick limit = std::min(end, t0 - minute_of_day(t0) + TICKS_PER_DAY - TICKS_PER_HOUR);
    if (w_.journal_cursor < w_.journal.size()) {
        const Tick ja = w_.journal[w_.journal_cursor].arrival;
        if (ja <= limit) limit = ja - 1;
    }
    if (limit < t0 + TICKS_PER_HOUR) {
        if (first_in_progress) run_notable_pass((size_t)(dow(t0) * 24 + hour_of_day(t0)));
        else step(t0, nullptr);
        return t0;
    }
    const size_t k_cap = std::min<size_t>(16, (size_t)runner_->workers() * 2);
    const size_t K = std::min<size_t>(k_cap, (size_t)((limit - t0) / TICKS_PER_HOUR) + 1);
    const bool armies_active = !w_.live_armies.empty();
    const bool allow_inplace = !armies_active;
    const u32 expected_pass = armies_active ? 1u : 0u;
    const size_t base_slot = (size_t)(dow(t0) * 24 + hour_of_day(t0));
    prepare_notable_pass(w_, t0, notable_cache_);

    if (prof_) prof_->begin(SYS_NOTABLE);
    runner_->run((int)K, [&](int h_i) {
        const size_t h = (size_t)h_i;
        const size_t sl = (base_slot + h) % 144;
        HourBuf& hb = hour_bufs_[h];
        hb.cmds.clear();
        hb.nout.clear();
        const u32 hp = (first_in_progress && h == 0) ? first_pass : expected_pass;
        const auto& src = w_.notable_slot_meta[sl];
        if (!src.empty())
            run_notable_chunk(w_, src.data(), src.size(), t0 + (Tick)h * TICKS_PER_HOUR, hp,
                              notable_cache_, hb.cmds, hb.nout, true, true, allow_inplace);
    });
    if (prof_) prof_->end(SYS_NOTABLE, 0, 0);

    auto undo_range = [&](const std::vector<NotableSink::RelUndo>& u, size_t b, size_t e) {
        for (size_t i = e; i-- > b;) {
            const auto& x = u[i];
            Rel& r = w_.row(x.row_ref).rels[x.hint];
            r.opinion = x.old_op; r.bonds = x.old_bonds; r.familiarity = x.old_fam;
        }
    };
    auto undo_from = [&](size_t h_start) {
        if (!allow_inplace) return;
        for (size_t u = K; u-- > h_start;) {
            const auto& uv = hour_bufs_[u].nout.undos;
            if (!uv.empty()) undo_range(uv, 0, uv.size());
        }
    };

    if (++dirty_gen_ == 0) {
        dirty_p_.assign(w_.persons.size(), 0);
        dirty_hp_.assign(w_.hpersons.size(), 0);
        dirty_gen_ = 1;
    } else {
        if (dirty_p_.size() < w_.persons.size()) dirty_p_.resize(w_.persons.size(), 0);
        if (dirty_hp_.size() < w_.hpersons.size()) dirty_hp_.resize(w_.hpersons.size(), 0);
    }
    auto is_dirty = [&](u32 r) -> bool {
        const u32 idx = r & ~World::ROW_HASHED;
        return (r & World::ROW_HASHED) ? (idx < dirty_hp_.size() && dirty_hp_[idx] == dirty_gen_)
                                       : (idx < dirty_p_.size() && dirty_p_[idx] == dirty_gen_);
    };
    auto mark_dirty = [&](u32 r) {
        const u32 idx = r & ~World::ROW_HASHED;
        if (r & World::ROW_HASHED) { if (idx < dirty_hp_.size()) dirty_hp_[idx] = dirty_gen_; }
        else { if (idx < dirty_p_.size()) dirty_p_[idx] = dirty_gen_; }
    };
    // Direct inline OP_SHARE_FACT apply with up-front event/person prefetching and exact dirty tracking.
    auto apply_share_facts_fast = [&](std::vector<Command>& cmds, bool track_dirty) {
        const size_t m = cmds.size();
        if (m == 0) return;
        for (size_t i = 0; i < m; ++i) {
            const Command& c = cmds[i];
            const EventId ev = (EventId)c.a[0];
            if (ev && id_index(ev) < w_.events.size()) World::prefetch_range(&w_.events[id_index(ev)], sizeof(Event));
            if (c.a[3] & (1ll << 32)) {
                const Person* op = &w_.row((u32)c.a[3]);
                World::prefetch_person(op);
                World::prefetch_range(op->facts.data(), op->facts.size() * sizeof(Fact));
            }
        }
        // Sort by (order_key, issuer, seq) — typically 1..8 elements.
        for (size_t i = 1; i < m; ++i) {
            const Command x = cmds[i];
            size_t j = i;
            while (j > 0) {
                const Command& y = cmds[j - 1];
                if (x.order_key > y.order_key) break;
                if (x.order_key == y.order_key && (x.issuer > y.issuer || (x.issuer == y.issuer && x.seq >= y.seq))) break;
                cmds[j] = y;
                --j;
            }
            cmds[j] = x;
        }
        for (size_t i = 0; i < m; ++i) {
            const Command& c = cmds[i];
            const EventId ev = (EventId)c.a[0];
            Person* op = (c.a[3] & (1ll << 32)) ? &w_.row((u32)c.a[3]) : w_.find_person(c.target);
            if (!op || !(op->flags & PF_ALIVE) || !ev || id_index(ev) >= w_.events.size()) continue;
            u8 hops = (u8)((c.a[2] >> 40) & 0xFF);
            if (hops == 0) {
                hops = 1;
                const Person* from = (c.a[2] & (1ll << 32)) ? &w_.row((u32)c.a[2]) : w_.find_person(c.issuer);
                if (from && (from->flags & PF_ALIVE))
                    for (auto& f : from->facts) if (f.event == ev) { hops = (u8)std::min(250, f.hops + 1); break; }
            }
            const bool changed = w_.learn(*op, w_.event(ev), hops, (u8)std::clamp<i64>(c.a[1], 0, 255));
            if (changed && track_dirty && (c.a[3] & (1ll << 32))) mark_dirty((u32)c.a[3]);
        }
        stats.commands += m;
    };

    Tick last_t = t0;
    for (size_t h = 0; h < K; ++h) {
        const Tick th = t0 + (Tick)h * TICKS_PER_HOUR;
        last_t = th;
        if (!first_in_progress || h > 0) {
            w_.tick = th;
            w_.pass_index = 0;
            ++stats.ticks;

            if (armies_active) {
                const size_t ev0 = w_.events.size();
                ids_ = w_.live_armies;
                run_pass(ids_, intent_army, SYS_ARMY);
                if (w_.events.size() != ev0 || w_.live_armies.empty() || w_.fires_burning > 0 || !w_.reactions.empty()) {
                    if (w_.fires_burning) {
                        ids_.clear();
                        for (auto& s : w_.settlements) if (s.fire_active) ids_.push_back(s.id);
                        run_pass(ids_, intent_fire_hour, SYS_FIRE_HOUR);
                    }
                    run_notable_pass((base_slot + h) % 144);
                    return th;
                }
            }
        }

        const size_t sl = (base_slot + h) % 144;
        const auto& src = w_.notable_slot_meta[sl];
        const size_t n = src.size();
        if (n == 0) continue;

        if (prof_) prof_->begin(SYS_NOTABLE);
        const u32 pass = w_.pass_index++;
        ++stats.passes;
        if (n * kParWeight[SYS_NOTABLE] >= (size_t)par_min_ * kParDiv[SYS_NOTABLE]) ++stats.parallel_passes;
        const u64 cmds_before = stats.commands;

        HourBuf& hb = hour_bufs_[h];
        u16 self_dirty_idx[64], other_dirty_idx[64];
        u32 n_self = 0, n_other = 0;
        u64 self_mask = 0, other_mask = 0;
        bool overflow_dirty = false;
        if (h > 0) {
            for (size_t i = 0; i < n; ++i) {
                const auto& im = hb.nout.meta[i];
                if (is_dirty(src[i].row_ref)) {
                    if (n <= 64) { self_dirty_idx[n_self++] = (u16)i; self_mask |= (1ull << i); }
                    else { overflow_dirty = true; break; }
                } else if (im.reads_other_facts && is_dirty(im.other_row)) {
                    if (n <= 64) { other_dirty_idx[n_other++] = (u16)i; other_mask |= (1ull << i); }
                    else { overflow_dirty = true; break; }
                }
            }
        }
        const bool track_dirty = (h + 1 < K);
        bool complex_now = false;
        auto rerun_slot_exact = [&](bool allow_vskip) {
            refresh_sink_.clear();
            refresh_nout_.clear();
            notable_buf_ = src;
            run_notable_chunk(w_, notable_buf_.data(), notable_buf_.size(), th, pass, notable_cache_,
                              refresh_sink_, refresh_nout_, false, allow_vskip, false);
            stats.commands += refresh_nout_.noop_cmds;
            commit_notable_hour(refresh_sink_, refresh_nout_, th, pass);
        };
        if (n_self == 0 && n_other == 0 && !overflow_dirty) {
            complex_now = hb.nout.has_complex;
            if (!complex_now) {
                for (const OpinionOp& op : hb.nout.opinions)
                    w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
                stats.commands += hb.nout.inplace_op_cmds + hb.nout.opinions.size() + hb.nout.noop_cmds;
                if (!hb.cmds.cmds.empty()) apply_share_facts_fast(hb.cmds.cmds, track_dirty);
            } else if (allow_inplace && !hb.nout.has_non_death_complex && hb.nout.opinions.empty()) {
                // Death-only complex hour (~85% of complex hours): in-place opinions on surviving notables commute
                // with OP_PERSON_DIES & OP_SHARE_FACT, so skip undoing & re-evaluating hour h.
                undo_from(h + 1);
                auto& cm = hb.cmds.cmds;
                std::sort(cm.begin(), cm.end(), [](const Command& a, const Command& b) {
                    if (a.order_key != b.order_key) return a.order_key < b.order_key;
                    if (a.issuer != b.issuer) return a.issuer < b.issuer;
                    return a.seq < b.seq;
                });
                w_.touched.clear();
                for (const Command& c : cm) apply_command(w_, c, nullptr);
                stats.commands += hb.nout.inplace_op_cmds + hb.nout.noop_cmds + cm.size();
                if (!w_.touched.empty()) {
                    std::sort(w_.touched.begin(), w_.touched.end());
                    w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
                    for (EntityId sid : w_.touched) {
                        Settlement& s = w_.settlement(sid);
                        w_.rebuild_settlement_cache(s);
                        if (s.buildings_dirty) { w_.settle_buildings(sid); s.buildings_dirty = false; }
                    }
                    w_.touched.clear();
                }
            } else {
                undo_from(h);
                if (allow_inplace || (hb.nout.has_trait_or_move && hb.nout.had_valence_skip)) {
                    rerun_slot_exact(!hb.nout.has_trait_or_move);
                } else {
                    stats.commands += hb.nout.noop_cmds;
                    commit_notable_hour(hb.cmds, hb.nout, th, pass);
                }
            }
        } else if (!overflow_dirty && n_self == 0 && !hb.nout.has_complex) {
            // Fast path: only rumour partner(s)' facts changed in a non-complex hour — opinions & plots are 100% untouched!
            for (const OpinionOp& op : hb.nout.opinions)
                w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
            u32 noop_tot = 0;
            merged_notable_cmds_.clear();
            for (size_t i = 0; i < n; ++i) {
                const auto& im = hb.nout.meta[i];
                if (other_mask & (1ull << i)) continue;
                noop_tot += im.noop_cnt;
                for (u16 ci = im.cmd_b; ci < im.cmd_e; ++ci) merged_notable_cmds_.push_back(hb.cmds.cmds[ci]);
            }
            for (u32 k = 0; k < n_other; ++k) {
                const u16 idx = other_dirty_idx[k];
                refresh_notable_rumour_only(w_, src[idx], hb.nout.meta[idx].other_row, th, pass, merged_notable_cmds_, noop_tot);
            }
            stats.commands += hb.nout.inplace_op_cmds + hb.nout.opinions.size() + noop_tot;
            if (!merged_notable_cmds_.empty()) apply_share_facts_fast(merged_notable_cmds_, track_dirty);
        } else if (!overflow_dirty) {
            // Zero-copy refresh: undo & re-evaluate self-dirty items; other-only-dirty items use rumour-only if non-complex.
            if (allow_inplace) {
                for (u32 k = n_self; k-- > 0;) {
                    const auto& im = hb.nout.meta[self_dirty_idx[k]];
                    undo_range(hb.nout.undos, im.undo_b, im.undo_e);
                }
            }
            refresh_sink_.clear();
            refresh_nout_.clear();
            for (u32 k = 0; k < n_self; ++k)
                run_notable_chunk(w_, &src[self_dirty_idx[k]], 1, th, pass, notable_cache_, refresh_sink_, refresh_nout_, false, true, false);
            complex_now = refresh_nout_.has_complex;
            if (!complex_now && hb.nout.has_complex) {
                for (size_t i = 0; i < n; ++i) {
                    if (self_mask & (1ull << i)) continue;
                    const auto& im = hb.nout.meta[i];
                    for (u16 ci = im.cmd_b; ci < im.cmd_e; ++ci)
                        if (hb.cmds.cmds[ci].op != OP_SHARE_FACT) { complex_now = true; break; }
                    if (complex_now) break;
                }
            }
            if (!complex_now) {
                size_t op_cnt = refresh_nout_.opinions.size();
                u32 noop_tot = refresh_nout_.noop_cmds;
                merged_notable_cmds_.clear();
                for (size_t i = 0; i < n; ++i) {
                    if (self_mask & (1ull << i)) continue;
                    const auto& im = hb.nout.meta[i];
                    for (u16 oi = im.op_b; oi < im.op_e; ++oi) {
                        const OpinionOp& op = hb.nout.opinions[oi];
                        w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
                    }
                    op_cnt += (size_t)im.inplace_cnt + (size_t)(im.op_e - im.op_b);
                    if (!(other_mask & (1ull << i))) {
                        noop_tot += im.noop_cnt;
                        for (u16 ci = im.cmd_b; ci < im.cmd_e; ++ci) merged_notable_cmds_.push_back(hb.cmds.cmds[ci]);
                    }
                }
                for (const OpinionOp& op : refresh_nout_.opinions)
                    w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
                for (const Command& c : refresh_sink_.cmds) merged_notable_cmds_.push_back(c);
                for (u32 k = 0; k < n_other; ++k) {
                    const u16 idx = other_dirty_idx[k];
                    refresh_notable_rumour_only(w_, src[idx], hb.nout.meta[idx].other_row, th, pass, merged_notable_cmds_, noop_tot);
                }
                stats.commands += op_cnt + noop_tot;
                if (!merged_notable_cmds_.empty()) apply_share_facts_fast(merged_notable_cmds_, track_dirty);
            } else {
                if (allow_inplace) {
                    for (size_t i = n; i-- > 0;) {
                        if (self_mask & (1ull << i)) continue;
                        const auto& im = hb.nout.meta[i];
                        undo_range(hb.nout.undos, im.undo_b, im.undo_e);
                    }
                    undo_from(h + 1);
                }
                rerun_slot_exact(false);
            }
        } else {
            if (allow_inplace) undo_range(hb.nout.undos, 0, hb.nout.undos.size());
            refresh_sink_.clear();
            refresh_nout_.clear();
            notable_buf_ = src;
            run_notable_chunk(w_, notable_buf_.data(), notable_buf_.size(), th, pass, notable_cache_,
                              refresh_sink_, refresh_nout_, false, false, false);
            complex_now = refresh_nout_.has_complex;
            if (!complex_now) {
                for (const OpinionOp& op : refresh_nout_.opinions)
                    w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
                stats.commands += refresh_nout_.opinions.size() + refresh_nout_.noop_cmds;
                if (!refresh_sink_.cmds.empty()) apply_share_facts_fast(refresh_sink_.cmds, track_dirty);
            } else {
                undo_from(h + 1);
                stats.commands += refresh_nout_.noop_cmds;
                commit_notable_hour(refresh_sink_, refresh_nout_, th, pass);
            }
        }
        if (prof_) prof_->end(SYS_NOTABLE, n, (size_t)(stats.commands - cmds_before));
        if (complex_now) return th;
    }
    return last_t;
}

void Chronicle::run_notable_pass(size_t slot_idx) {
    if (slot_idx >= w_.notable_slot_meta.size()) return;
    const auto& src = w_.notable_slot_meta[slot_idx];
    const size_t n = src.size();
    if (n == 0) return;
    if (prof_) prof_->begin(SYS_NOTABLE);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    notable_buf_ = src;                                  // copy: applier may edit notable_slots on death/birth
    const Tick tick = w_.tick;
    prepare_notable_pass(w_, tick, notable_cache_);
    const u64 before = stats.commands;
    auto finish_notable = [&](Sink* const* sks, NotableSink* const* nsks, size_t nc) {
        bool any_complex = false, any_non_death = false, any_trait_or_move = false;
        size_t n_opinions = 0, n_cmds = 0, n_noops = 0, n_inplace = 0;
        for (size_t k = 0; k < nc; ++k) {
            any_complex |= nsks[k]->has_complex;
            any_non_death |= nsks[k]->has_non_death_complex;
            any_trait_or_move |= nsks[k]->has_trait_or_move;
            n_opinions += nsks[k]->opinions.size();
            n_cmds += sks[k]->cmds.size();
            n_noops += nsks[k]->noop_cmds;
            n_inplace += nsks[k]->inplace_op_cmds;
        }
        if (!any_complex) {
            for (size_t k = 0; k < nc; ++k) {
                for (const OpinionOp& op : nsks[k]->opinions) {
                    w_.set_opinion_hint(w_.row(op.row_ref), op.target, op.value, op.add_bonds, op.hint);
                }
            }
            stats.commands += n_inplace + n_opinions + n_noops;
            if (n_cmds) {
                merged_notable_cmds_.clear();
                merged_notable_cmds_.reserve(n_cmds);
                for (size_t k = 0; k < nc; ++k) {
                    const auto& cm = sks[k]->cmds;
                    merged_notable_cmds_.insert(merged_notable_cmds_.end(), cm.begin(), cm.end());
                }
                const size_t m = merged_notable_cmds_.size();
                for (size_t i = 0; i < m; ++i) {
                    const Command& c = merged_notable_cmds_[i];
                    const EventId ev = (EventId)c.a[0];
                    if (ev && id_index(ev) < w_.events.size()) World::prefetch_range(&w_.events[id_index(ev)], sizeof(Event));
                    if (c.a[3] & (1ll << 32)) {
                        const Person* op = &w_.row((u32)c.a[3]);
                        World::prefetch_person(op);
                        World::prefetch_range(op->facts.data(), op->facts.size() * sizeof(Fact));
                    }
                }
                for (size_t i = 1; i < m; ++i) {
                    const Command x = merged_notable_cmds_[i];
                    size_t j = i;
                    while (j > 0) {
                        const Command& y = merged_notable_cmds_[j - 1];
                        if (x.order_key > y.order_key) break;
                        if (x.order_key == y.order_key && (x.issuer > y.issuer || (x.issuer == y.issuer && x.seq >= y.seq))) break;
                        merged_notable_cmds_[j] = y;
                        --j;
                    }
                    merged_notable_cmds_[j] = x;
                }
                for (size_t i = 0; i < m; ++i) {
                    const Command& c = merged_notable_cmds_[i];
                    const EventId ev = (EventId)c.a[0];
                    Person* op = (c.a[3] & (1ll << 32)) ? &w_.row((u32)c.a[3]) : w_.find_person(c.target);
                    if (!op || !(op->flags & PF_ALIVE) || !ev || id_index(ev) >= w_.events.size()) continue;
                    u8 hops = (u8)((c.a[2] >> 40) & 0xFF);
                    if (hops == 0) {
                        hops = 1;
                        const Person* from = (c.a[2] & (1ll << 32)) ? &w_.row((u32)c.a[2]) : w_.find_person(c.issuer);
                        if (from && (from->flags & PF_ALIVE))
                            for (auto& f : from->facts) if (f.event == ev) { hops = (u8)std::min(250, f.hops + 1); break; }
                    }
                    w_.learn(*op, w_.event(ev), hops, (u8)std::clamp<i64>(c.a[1], 0, 255));
                }
                stats.commands += m;
            }
            return;
        }
        if (!any_non_death && n_opinions == 0) {
            merged_notable_cmds_.clear();
            merged_notable_cmds_.reserve(n_cmds);
            for (size_t k = 0; k < nc; ++k) {
                const auto& cm = sks[k]->cmds;
                merged_notable_cmds_.insert(merged_notable_cmds_.end(), cm.begin(), cm.end());
            }
            std::sort(merged_notable_cmds_.begin(), merged_notable_cmds_.end(), [](const Command& a, const Command& b) {
                if (a.order_key != b.order_key) return a.order_key < b.order_key;
                if (a.issuer != b.issuer) return a.issuer < b.issuer;
                return a.seq < b.seq;
            });
            w_.touched.clear();
            for (const Command& c : merged_notable_cmds_) apply_command(w_, c, nullptr);
            stats.commands += n_inplace + n_noops + merged_notable_cmds_.size();
            if (!w_.touched.empty()) {
                std::sort(w_.touched.begin(), w_.touched.end());
                w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
                for (EntityId sid : w_.touched) {
                    Settlement& s = w_.settlement(sid);
                    w_.rebuild_settlement_cache(s);
                    if (s.buildings_dirty) { w_.settle_buildings(sid); s.buildings_dirty = false; }
                }
                w_.touched.clear();
            }
            return;
        }
        // Rare non-death complex hour: undo optimistic in-place opinions and re-evaluate in exact sorted apply order.
        for (size_t k = nc; k-- > 0;) {
            const auto& uv = nsks[k]->undos;
            for (size_t i = uv.size(); i-- > 0;) {
                const auto& x = uv[i];
                Rel& r = w_.row(x.row_ref).rels[x.hint];
                r.opinion = x.old_op; r.bonds = x.old_bonds; r.familiarity = x.old_fam;
            }
        }
        refresh_sink_.clear();
        refresh_nout_.clear();
        run_notable_chunk(w_, notable_buf_.data(), notable_buf_.size(), tick, pass, notable_cache_,
                          refresh_sink_, refresh_nout_, false, !any_trait_or_move, false);
        stats.commands += refresh_nout_.noop_cmds;
        commit_notable_hour(refresh_sink_, refresh_nout_, tick, pass);
    };
    if (!par_ok() || n * kParWeight[SYS_NOTABLE] < (size_t)par_min_ * kParDiv[SYS_NOTABLE]) {
        all_.clear();
        all_notable_.clear();
        run_notable_chunk(w_, notable_buf_.data(), n, tick, pass, notable_cache_, all_, all_notable_, false, true, true);
        Sink* s1 = &all_; NotableSink* n1 = &all_notable_;
        finish_notable(&s1, &n1, 1);
    } else {
        const size_t nc = std::min(n, (size_t)runner_->workers());
        if (sinks_.size() < nc) sinks_.resize(nc);
        if (notable_sinks_.size() < nc) notable_sinks_.resize(nc);
        runner_->run((int)nc, [&](int k) {
            const size_t lo = (size_t)k * n / nc;
            const size_t hi = (size_t)(k + 1) * n / nc;
            sinks_[(size_t)k].clear();
            notable_sinks_[(size_t)k].clear();
            run_notable_chunk(w_, notable_buf_.data() + lo, hi - lo, tick, pass, notable_cache_,
                              sinks_[(size_t)k], notable_sinks_[(size_t)k], false, true, true);
        });
        if (nc <= 64) {
            Sink* sptrs[64]; NotableSink* nptrs[64];
            for (size_t k = 0; k < nc; ++k) { sptrs[k] = &sinks_[k]; nptrs[k] = &notable_sinks_[k]; }
            finish_notable(sptrs, nptrs, nc);
        } else {
            sink_ptrs_.clear();
            std::vector<NotableSink*> nptrs(nc);
            for (size_t k = 0; k < nc; ++k) { sink_ptrs_.push_back(&sinks_[k]); nptrs[k] = &notable_sinks_[k]; }
            finish_notable(sink_ptrs_.data(), nptrs.data(), nc);
        }
        ++stats.parallel_passes;
    }
    if (prof_) prof_->end(SYS_NOTABLE, n, (size_t)(stats.commands - before));
}

void Chronicle::run_pass(const EntityId* issuers, size_t n, IntentFn fn, int system) {
    if (n == 0) return;
    if (prof_) prof_->begin(system);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    const WarmFn warm = kWarm[system];
    auto intents = [&](const EntityId* ptr, size_t cnt, Sink& out) {
        if (warm) warm(w_, ptr, cnt, w_.tick);
        for (size_t i = 0; i < cnt; ++i) {
            Ctx c{w_, w_.tick, ptr[i], out, 0};
            c.key_pass = pass; c.key_lazy = true;        // prefix and key on first use (pipeline.h, same bits)
            fn(c);
        }
    };
    const u64 before = stats.commands;
    if (!par_ok() || n * kParWeight[system] < (size_t)par_min_ * kParDiv[system]) {
        all_.clear();
        intents(issuers, n, all_);
        Sink* one = &all_;
        apply_sinks(&one, 1);
    } else {
        // Uniform systems use 1 contiguous chunk per worker; demography uses 1 settlement per task for work-stealing balance.
        const size_t nc = (system == SYS_DEMOGRAPHY) ? n
                        : std::min(n, (size_t)runner_->workers() * ((system == SYS_FACTION) ? 4 : 1));
        if (sinks_.size() < nc) sinks_.resize(nc);
        runner_->run((int)nc, [&](int k) {
            const size_t lo = (size_t)k * n / nc;
            const size_t hi = (size_t)(k + 1) * n / nc;
            sinks_[(size_t)k].clear();
            intents(issuers + lo, hi - lo, sinks_[(size_t)k]);
        });
        sink_ptrs_.clear();
        for (size_t k = 0; k < nc; ++k) sink_ptrs_.push_back(&sinks_[k]);
        apply_sinks(sink_ptrs_.data(), sink_ptrs_.size());
        ++stats.parallel_passes;
    }
    if (prof_) prof_->end(system, n, (size_t)(stats.commands - before));
}

void Chronicle::step(Tick t, const std::function<void(const Chronicle&)>& on_decade,
                     Tick batch_end, Tick* out_last_t) {
    World& w = w_;
    if (out_last_t) *out_last_t = t;
    w.tick = t; w.pass_index = 0;
    ++stats.ticks;
    // P0 Inbox: journaled external input, in (arrival, slot, seq) order, serial, no intent step.
    while (w.journal_cursor < w.journal.size() && w.journal[w.journal_cursor].arrival <= t) {
        const JournalEntry& e = w.journal[w.journal_cursor++];
        apply_journal_entry(w, e);                    // players.cpp
        if (!w.touched.empty()) {
            std::sort(w.touched.begin(), w.touched.end());
            w.touched.erase(std::unique(w.touched.begin(), w.touched.end()), w.touched.end());
            for (EntityId sid : w.touched) {
                Settlement& s = w.settlement(sid);
                w.rebuild_settlement_cache(s);
                if (s.buildings_dirty) { w.settle_buildings(sid); s.buildings_dirty = false; }
            }
            w.touched.clear();
        }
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
    if (!w.directives.empty()) war_answer(w, t);              // players.cpp: neighbours join a decree war's enemy (cloud U)
    if (!w.live_armies.empty()) {
        ids = w.live_armies;
        run_pass(ids, intent_army, SYS_ARMY);
    }
    if (w.fires_burning) {
        ids.clear();
        for (auto& s : w.settlements) if (s.fire_active) ids.push_back(s.id);
        run_pass(ids, intent_fire_hour, SYS_FIRE_HOUR);
    }
    const bool day = minute_of_day(t) == 0;
    // Live politics (§20.9): a player is joined and time.live_politics_days < 30: on every N-th day of the month
    // (not the 1st, which has the monthly pass) the faction and injector draws run again (P7 position).
    const bool live_day = day && day_of_month(t) != 0 && w.live_politics() && day_of_month(t) % w.P.live_pol_days == 0;
    // P5 World.Daily: economy, caravans, fire risk and rebuilding.
    if (day) {
        news_day(w, t);                                       // players.cpp: a player's fame travels (cloud U)
        sieges_day(w);                                        // players.cpp: sieges given up (cloud U)
        if (!w.directives.empty()) expire_directives(w, t);   // players.cpp: serial, no draw (DIRV)
        if (!w.slots.empty()) { embassies_lapse(w, t); if (day_of_month(t) == 0) court_initiative(w, t); }   // players.cpp: embassies at a player's court (cloud U)
        if (!w.slots.empty()) war_calls_lapse(w, t);          // players.cpp: a call to arms a player left unanswered (cloud U)
        if (!w.directives.empty()) war_upkeep(w, t);          // players.cpp: decree wars' hosts are paid (cloud U)
        if (!w.slots.empty()) release_plot_prisoners(w, t);   // players.cpp: a plotter's prison term ends (§20.12)
        if (!w.places.empty()) place_day(w, t);               // places.cpp: a player's place (§20.19)
        ensure_sett_slices();
        w.ensure_sett_rng();
        run_economy_pass();
        if (w.P.economy_living) { relief_day(w, t); riot_day(w, t); trial_day(w, t); works_month(w, t); }   // serial, no draw
        // Live caravan hazards (§20.11): weather, war detours and road raids, only while a player is joined.
        if (w.live_player()) caravan_hazards(w, t);
        run_caravan_pass();
        run_fire_day_pass();
        // M4 Situations (§8.2 P5): advance open clocks/moot daily; detect new Situations on a 6-day slice.
        run_situ_tick_pass();
        if (w.P.quests_density > 0) {
            const size_t ns = w.settlements.size();
            if (w.transit_caravan_for_sett.size() < ns) w.transit_caravan_for_sett.assign(ns, 0);
            const auto& slice = sett_day_slice_[dow(t)];
            for (EntityId sid : slice) w.transit_caravan_for_sett[id_index(sid)] = 0;
            const size_t nc = w.live_caravans.size();
            const EntityId* cp = w.live_caravans.data();
            for (size_t ci = 0; ci < nc; ++ci) {
                const EntityId pid = cp[ci];
                const Party& p = w.parties[id_index(pid)];
                if (p.order == PO_IDLE) continue;
                if (p.order == PO_TRADE || p.order == PO_RETURN) {
                    if (p.goal) {
                        const size_t gi = id_index(p.goal);
                        if (gi < ns && !w.transit_caravan_for_sett[gi]) w.transit_caravan_for_sett[gi] = pid;
                    }
                    if (p.home) {
                        const size_t hi = id_index(p.home);
                        if (hi < ns && !w.transit_caravan_for_sett[hi]) w.transit_caravan_for_sett[hi] = pid;
                    }
                }
            }
            run_pass(slice, intent_situation_detect, SYS_SITUATION_DETECT);
        }
        lairs_day(w, t);                                      // lairs.cpp: serial, over the SR_LAIR rows of w.sites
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
    if (day && day_of_month(t) != 0 && (!w.slots.empty() || !w.town_days.empty())) town_days_pass(t);     // P8: a player's town, the households of the day
    if (day && w.P.economy_living && day_of_year(t) == 0)                   // how many turns of the year a famine has seen
        for (auto& s : w.settlements) {
            if (!(s.flags & SF_FAMINE)) s.flags &= ~(u32)(SF_FAMINE_YEAR | SF_FAMINE_LONG);
            else s.flags |= (s.flags & SF_FAMINE_YEAR) ? SF_FAMINE_LONG : SF_FAMINE_YEAR;
        }
    if (day && w.P.politics_living && w.live_player()) elections_day(w, t);   // serial (§20.24)
    if (day && w.P.politics_living && day_of_year(t) == 0) tax_day(w, t);   // serial, no draw (§20.22)
    if (day && w.P.economy_living && day_of_year(t) == kFeastDay) {         // the harvest feast, town by town
        ids.clear();
        for (auto& s : w.settlements) if (s.households.size() >= kFeastHouses) ids.push_back(s.id);
        run_pass(ids, intent_feast, SYS_INJECTOR);
    }
    // P6 World.WeeklySliced: notables whose slot is this hour of the week.
    // On non-monthly, non-decade days with no fires/reactions/lairs, batch hour 0 together with hours 1..K-1.
    if (!w.notable_slot_meta.empty()) {
        const bool monthly_or_decade = (day && day_of_month(t) == 0) || live_day ||
                                       (t > 0 && t % TICKS_PER_YEAR == 0 && year_of(t) % 10 == 0);
        if (out_last_t && !monthly_or_decade && par_ok() &&
            w.reactions.empty() && w.fires_burning == 0 && w.lairs.empty() &&
            t + TICKS_PER_HOUR <= batch_end &&
            (w.journal_cursor >= w.journal.size() || w.journal[w.journal_cursor].arrival > t)) {
            *out_last_t = run_notable_hours_batch(t, batch_end, true, w.pass_index);
            return;
        }
        run_notable_pass((size_t)(dow(t) * 24 + hour_of_day(t)));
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
    if (live_day) {
        ids.clear();
        for (auto& f : w.factions) if (f.flags & FF_ALIVE) ids.push_back(f.id);
        run_pass(ids, intent_faction_live, SYS_FACTION);
        ids.clear();
        for (auto& p : w.provinces) ids.push_back(p.id);
        run_pass(ids, intent_injector, SYS_INJECTOR);
    }
    // P7 World.Monthly (unsliced) and P8 World.YearlySliced (settlement month = mix64(id) % 12).
    if (day && day_of_month(t) == 0) {
        if (month_of(t) == 0 && t > 0 && year_of(t) % 5 == 0) w.compact_hpersons();
        ids.clear();
        for (auto& f : w.factions) if (f.flags & FF_ALIVE) ids.push_back(f.id);
        run_pass(ids, intent_faction, SYS_FACTION);
        ids.clear();
        for (auto& p : w.provinces) ids.push_back(p.id);
        run_pass(ids, intent_injector, SYS_INJECTOR);
        if (w.town_days.empty()) run_pass(sett_month_slice_[month_of(t)], intent_demography, SYS_DEMOGRAPHY);
        else {                                                            // a player's town goes by days (town_days_pass)
            ids.clear();
            for (EntityId sid : sett_month_slice_[month_of(t)]) if (!town_by_days(w, sid, t)) ids.push_back(sid);
            run_pass(ids, intent_demography, SYS_DEMOGRAPHY);
        }
        // M4 Seasonal Animals (grazing, growth, predation): once per season.
        const i64 sm = std::max<i64>(1, w.P.days_per_season / 30);
        if (!w.live_animals.empty() && month_of(t) % sm == 0) {
            w.prov_has_wolves.assign(w.provinces.size(), 0);
            for (size_t pi = 0; pi < w.province_wolves.size(); ++pi) {
                for (EntityId aid : w.province_wolves[pi]) {
                    if (w.animal(aid).count >= 3) { w.prov_has_wolves[pi] = 1; break; }
                }
            }
            std::vector<EntityId>& an = ids2_;
            an = w.live_animals;
            run_pass(an, intent_animal_season, SYS_ANIMAL);
            w.prov_has_wolves.clear();
        }
    }
    if (day && day_of_month(t) == 0 && (!w.slots.empty() || !w.town_days.empty())) town_days_pass(t);     // P8, after the month's towns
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
        if (par_ok() && minute_of_day(t) != 0 && t % TICKS_PER_HOUR == 0 &&
            w_.reactions.empty() && w_.fires_burning == 0 && w_.lairs.empty() &&
            !w_.notable_slot_meta.empty() &&
            (w_.journal_cursor >= w_.journal.size() || w_.journal[w_.journal_cursor].arrival > t)) {
            Tick last_t = run_notable_hours_batch(t, end);
            w_.next_tick = last_t + 1;
            continue;
        }
        Tick last_t = t;
        step(t, on_decade, end, &last_t);
        w_.next_tick = last_t + 1;
    }
    // Snapshots taken after run_until(end) resume at end + 1 (nothing between is due).
    if (w_.next_tick <= end) w_.next_tick = end + 1;
}
} // namespace chr
