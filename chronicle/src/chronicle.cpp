#include "chronicle.h"
#include <algorithm>
#include "knobs.h"

namespace chr {
const char* const kSystemNames[SYS_COUNT] = {"reaction", "army", "fire_hour", "economy", "caravan", "fire_day",
                                             "notable", "faction", "injector", "demography"};

bool Chronicle::create(const Knobs& knobs, u64 seed) {
    w_ = World();
    resolve_params(w_, knobs, seed);
    generate_world(w_);
    w_.next_tick = 0;
    return true;
}

void Chronicle::submit(const JournalEntry& e) {
    JournalEntry x = e;
    x.seq = (u32)w_.journal.size();
    auto it = std::upper_bound(w_.journal.begin() + (long)w_.journal_cursor, w_.journal.end(), x,
                               [](const JournalEntry& a, const JournalEntry& b) { return a.arrival < b.arrival; });
    w_.journal.insert(it, x);
}

// Sort key (§8.1): (order_key, issuer, seq), a total order independent of thread count.
// An issuer's commands are contiguous and already in seq order, so sorting the per-issuer spans
// gives exactly that order at a fraction of the cost.
void Chronicle::apply_sorted(Sink& all) {
    std::vector<Command>& cmds = all.cmds;
    spans_.clear();
    for (u32 i = 0; i < cmds.size(); ++i) {
        if (spans_.empty() || cmds[i].issuer != spans_.back().issuer) spans_.push_back({cmds[i].order_key, cmds[i].issuer, i, i + 1});
        else spans_.back().end = i + 1;
    }
    std::sort(spans_.begin(), spans_.end(), [&](const SpanT& a, const SpanT& b) {
        if (a.key != b.key) return a.key < b.key;
        if (a.issuer != b.issuer) return a.issuer < b.issuer;
        return cmds[a.begin].seq < cmds[b.begin].seq;
    });
    w_.touched.clear();
    for (const SpanT& sp : spans_)
        for (u32 i = sp.begin; i < sp.end; ++i) apply_command(w_, cmds[i], cmds[i].n_ext ? &all.ext[cmds[i].ext] : nullptr);
    stats.commands += cmds.size();
    // [derived] caches of settlements touched by this pass (deterministic: sorted ids).
    std::sort(w_.touched.begin(), w_.touched.end());
    w_.touched.erase(std::unique(w_.touched.begin(), w_.touched.end()), w_.touched.end());
    for (EntityId s : w_.touched) w_.rebuild_settlement_cache(w_.settlement(s));
    w_.touched.clear();
}

void Chronicle::run_pass(const std::vector<EntityId>& issuers, IntentFn fn, int system) {
    if (issuers.empty()) return;
    if (prof_) prof_->begin(system);
    const u32 pass = w_.pass_index++;
    ++stats.passes;
    auto intents = [&](const std::vector<EntityId>& list, Sink& out) {
        for (EntityId id : list) {
            Ctx c{w_, w_.tick, id, out, rng(w_.R, id, Stream::SYS_ApplyOrder, (u64)w_.tick, pass)};
            fn(c);
        }
    };
    Sink& all = all_;
    all.clear();
    if (!runner_ || runner_->workers() <= 1 || issuers.size() < par_min_) {
        intents(issuers, all);
    } else {
        // INTENT in parallel: one task per home province (partition 0 = homeless).
        size_t np = w_.provinces.size() + 1;
        parts_.resize(np); sinks_.resize(np);
        for (auto& p : parts_) p.clear();
        for (EntityId id : issuers) parts_[(size_t)(w_.province_index_of(id) + 1)].push_back(id);
        nonempty_.clear();
        for (size_t i = 0; i < np; ++i) if (!parts_[i].empty()) nonempty_.push_back((int)i);
        int tasks = std::min((int)nonempty_.size(), runner_->workers() * 2);
        int ne = (int)nonempty_.size();
        runner_->run(tasks, [&](int k) {
            for (int j = k * ne / tasks; j < (k + 1) * ne / tasks; ++j) {
                size_t i = (size_t)nonempty_[(size_t)j];
                sinks_[i].clear();
                intents(parts_[i], sinks_[i]);
            }
        });
        for (int i : nonempty_) {                // merge, rebasing payload offsets
            Sink& s = sinks_[(size_t)i];
            u32 base = (u32)all.ext.size() - 1;
            all.ext.insert(all.ext.end(), s.ext.begin() + 1, s.ext.end());
            for (Command c : s.cmds) { if (c.n_ext) c.ext += base; all.cmds.push_back(c); }
        }
        ++stats.parallel_passes;
    }
    size_t ncmd = all.cmds.size();
    apply_sorted(all);
    if (prof_) prof_->end(system, issuers.size(), ncmd);
}

void Chronicle::step(Tick t, const std::function<void(const Chronicle&)>& on_decade) {
    World& w = w_;
    w.tick = t; w.pass_index = 0;
    ++stats.ticks;
    // P0 Inbox: journaled external input, in (arrival, seq) order, serial, no intent step.
    while (w.journal_cursor < w.journal.size() && w.journal[w.journal_cursor].arrival <= t) {
        const JournalEntry& e = w.journal[w.journal_cursor++];
        if (e.kind == JK_COMMAND) {
            // payload: {op, target id (<= 0: alias "ruler of realm #-v", 0 = #1), a0, a1}
            EntityId target = e.payload[1] > 0 ? (EntityId)e.payload[1] : 0;
            i64 realm = e.payload[1] < 0 ? -e.payload[1] : 1;
            Command c{0, e.seq, (u16)e.payload[0], 0, target, {e.payload[2], e.payload[3], 0, realm}, 0, 0, 0, 0};
            apply_command(w, c, nullptr);
        } else if (e.kind == JK_PROMOTE) {
            // payload: {household id, member index, role, 0}
            EntityId hid = (EntityId)e.payload[0];
            if (id_type(hid) == T_HOUSEHOLD && id_index(hid) < w.households.size()) {
                Command c{0, e.seq, OP_PROMOTE, 0, hid, {e.payload[1], e.payload[2], 0, 0}, 0, 0, 0, 0};
                apply_command(w, c, nullptr);
            }
        }
        std::sort(w.touched.begin(), w.touched.end());
        w.touched.erase(std::unique(w.touched.begin(), w.touched.end()), w.touched.end());
        for (EntityId s : w.touched) w.rebuild_settlement_cache(w.settlement(s));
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
            apply_sorted(cmds);
        }
    }
    if (t % TICKS_PER_HOUR != 0) return;
    std::vector<EntityId> ids;
    // P4 World.Hourly: armies, then burning settlements.
    for (auto& p : w.parties) if ((p.flags & PTF_ALIVE) && p.kind == PK_ARMY) ids.push_back(p.id);
    run_pass(ids, intent_army, SYS_ARMY);
    ids.clear();
    for (auto& s : w.settlements) if (s.fire_active) ids.push_back(s.id);
    run_pass(ids, intent_fire_hour, SYS_FIRE_HOUR);
    const bool day = minute_of_day(t) == 0;
    // P5 World.Daily: economy, caravans, fire risk and rebuilding.
    if (day) {
        ids.clear();
        for (auto& s : w.settlements) ids.push_back(s.id);
        run_pass(ids, intent_economy, SYS_ECONOMY);
        std::vector<EntityId> cv;
        for (auto& p : w.parties) if ((p.flags & PTF_ALIVE) && p.kind == PK_CARAVAN) cv.push_back(p.id);
        run_pass(cv, intent_caravan, SYS_CARAVAN);
        run_pass(ids, intent_fire_day, SYS_FIRE_DAY);
    }
    // P6 World.WeeklySliced: notables whose slot is this hour of the week.
    if (!w.notable_slots.empty()) {
        std::vector<EntityId> slot = w.notable_slots[(size_t)(dow(t) * 24 + hour_of_day(t))];
        run_pass(slot, intent_notable, SYS_NOTABLE);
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
