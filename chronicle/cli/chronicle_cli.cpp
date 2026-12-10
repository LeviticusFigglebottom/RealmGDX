// chronicle_cli: headless Chronicle runner (SIM_CONTRACT §16.2).
//   chronicle_cli --preset <path> --seed S --years N [--hash] [--threads T] [--nudge "<entity>:<trait>:<delta>@<tick>"]
//                 [--set key=value]... [--schema <path>] [--par-min N] [--min-importance X] [--quiet] [--summary]
//                 [--save-at Y:path]... [--load path] [--verify-replay keyframe.sav snapshot.sav]
// The CLI is the "theme" side: theme/theme.cpp turns NameRef seeds and core tokens into words.
// Floats are fine here (display and timing only); the library itself is float-free.
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "rules.h"
#include "theme.h"
#include "pool.h"

using namespace chr;

namespace {
double fxd(fx v) { return v / 65536.0; }

struct WallProfiler : Profiler {
    std::chrono::steady_clock::time_point t0;
    double total[SYS_COUNT] = {}, worst[SYS_COUNT] = {};
    unsigned long long passes[SYS_COUNT] = {}, issuers[SYS_COUNT] = {}, cmds[SYS_COUNT] = {};
    void begin(int) override { t0 = std::chrono::steady_clock::now(); }
    void end(int s, size_t n, size_t c) override {
        double us = std::chrono::duration<double, std::micro>(std::chrono::steady_clock::now() - t0).count();
        total[s] += us; if (us > worst[s]) worst[s] = us; passes[s]++; issuers[s] += n; cmds[s] += c;
    }
    void print() const {
        for (int s = 0; s < SYS_COUNT; ++s) if (passes[s])
            std::printf("  profile %-10s passes %8llu  total %8.1f ms  mean %7.1f us  worst %8.1f us  issuers/pass %6.1f  cmds/pass %6.1f\n",
                        kSystemNames[s], passes[s], total[s] / 1000, total[s] / (double)passes[s], worst[s],
                        (double)issuers[s] / (double)passes[s], (double)cmds[s] / (double)passes[s]);
    }
};

void usage() {
    std::fprintf(stderr, "usage: chronicle_cli --preset <path> --seed S --years N [--hash] [--threads T] "
                         "[--nudge \"<entity>:<trait>:<delta>@<tick>\"] [--set key=value] [--schema path] [--par-min N] "
                         "[--min-importance X] [--quiet] [--summary] [--trace] [--profile] [--save-at Y:path] [--load path] "
                         "[--verify-replay keyframe snapshot] [--config record.json] [--rules] [--no-rules]\n"
                         "  entity: numeric id | 0x hex id | ruler | rulerN (ruler of realm #N)\n"
                         "  trait: bold kind honest greedy pious ambitious loyal hot | 0-7;  tick: minutes | y<years>\n");
}
bool parse_nudge(const std::string& s, JournalEntry& e) {
    size_t c1 = s.find(':'), c2 = s.find(':', c1 + 1), at = s.find('@');
    if (c1 == std::string::npos || c2 == std::string::npos || at == std::string::npos) return false;
    std::string ent = s.substr(0, c1), tr = s.substr(c1 + 1, c2 - c1 - 1), dl = s.substr(c2 + 1, at - c2 - 1), tk = s.substr(at + 1);
    i64 target;
    if (ent.rfind("ruler", 0) == 0) target = -(ent.size() > 5 ? std::atoll(ent.c_str() + 5) : 1);
    else target = (i64)std::strtoull(ent.c_str(), nullptr, 0);
    i64 trait = -1;
    for (int i = 0; i < 8; ++i) if (tr == theme::trait_name(i)) trait = i;
    if (trait < 0) trait = std::atoll(tr.c_str());
    Tick tick = (tk[0] == 'y') ? (Tick)std::atoll(tk.c_str() + 1) * TICKS_PER_YEAR : (Tick)std::atoll(tk.c_str());
    e = JournalEntry{tick, 0, JK_COMMAND, {OP_NUDGE_TRAIT, target, trait, std::atoll(dl.c_str())}};
    return true;
}
std::string hash_line(const Chronicle& c) {
    std::vector<ChunkHash> chunks;
    u64 H = c.state_hash(&chunks);
    char b[64];
    std::snprintf(b, sizeof b, "year=%-3lld tick=%-10lld H=0x%016llx", (long long)year_of(c.world().tick), (long long)c.world().tick, (unsigned long long)H);
    std::string s = b;
    for (auto& k : chunks) { std::snprintf(b, sizeof b, " %s=%08llx", k.tag, (unsigned long long)(k.hash >> 32)); s += b; }
    return s;
}
bool read_file(const std::string& p, std::vector<u8>& b) {
    FILE* f = std::fopen(p.c_str(), "rb");
    if (!f) return false;
    u8 buf[65536];
    for (size_t n; (n = std::fread(buf, 1, sizeof buf, f)) > 0;) b.insert(b.end(), buf, buf + n);
    std::fclose(f);
    return true;
}
} // namespace

int main(int argc, char** argv) {
    std::string preset, schema, load_path, vr_key, vr_snap;
    u64 seed = 1; i64 years = 100; int threads = 8; u32 par_min = 64;
    bool hash = false, quiet = false, summary = false, trace = false, profile = false, rules_only = false, no_rules = false;
    fx min_imp = FXR(5, 10);
    std::vector<std::pair<std::string, std::string>> sets;
    std::vector<JournalEntry> nudges;
    std::map<i64, std::string> save_at;
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        auto next = [&]() -> std::string { if (i + 1 >= argc) { usage(); std::exit(2); } return argv[++i]; };
        if (a == "--preset" || a == "--config") preset = next();
        else if (a == "--rules") rules_only = true;
        else if (a == "--no-rules") no_rules = true;
        else if (a == "--schema") schema = next();
        else if (a == "--seed") seed = std::strtoull(next().c_str(), nullptr, 0);
        else if (a == "--years") years = std::atoll(next().c_str());
        else if (a == "--threads") threads = std::atoi(next().c_str());
        else if (a == "--par-min") par_min = (u32)std::atoi(next().c_str());
        else if (a == "--hash") hash = true;
        else if (a == "--quiet") quiet = true;
        else if (a == "--summary") summary = true;
        else if (a == "--trace") trace = true;
        else if (a == "--profile") profile = true;
        else if (a == "--load") load_path = next();
        else if (a == "--verify-replay") { vr_key = next(); vr_snap = next(); }
        else if (a == "--save-at") { std::string v = next(); size_t c = v.find(':'); if (c == std::string::npos) { usage(); return 2; } save_at[std::atoll(v.c_str())] = v.substr(c + 1); }
        else if (a == "--min-importance") { bool ok; min_imp = parse_decimal_fx(next(), ok); }
        else if (a == "--set") { std::string kv = next(); size_t eq = kv.find('='); if (eq == std::string::npos) { usage(); return 2; } sets.push_back({kv.substr(0, eq), kv.substr(eq + 1)}); }
        else if (a == "--nudge") { JournalEntry e; if (!parse_nudge(next(), e)) { usage(); return 2; } nudges.push_back(e); }
        else { usage(); return 2; }
    }
    if (schema.empty()) {
        if (preset.empty()) schema = "../data/config/schema.json";
        else { size_t k = preset.find_last_of("/\\"); schema = (k == std::string::npos ? std::string(".") : preset.substr(0, k)) + "/../schema.json"; }
    }
    ThreadPool pool(threads);
    Chronicle ch(&pool, par_min);
    std::string err;

    if (!vr_key.empty()) {                                    // §15.3 --verify-replay
        std::vector<u8> sb;
        Chronicle snap(nullptr, par_min);
        if (!read_file(vr_snap, sb) || !snap.load_bytes(sb, schema, err)) { std::fprintf(stderr, "snapshot: %s\n", err.c_str()); return 1; }
        if (!ch.load(vr_key, schema, err)) { std::fprintf(stderr, "keyframe: %s\n", err.c_str()); return 1; }
        // The keyframe's journal is a prefix of the snapshot's: replay with the snapshot's journal.
        size_t cur = ch.world().journal_cursor;
        ch.world_mut().journal = snap.world().journal;
        if (cur > ch.world().journal.size()) { std::fprintf(stderr, "journal mismatch\n"); return 1; }
        Tick target = snap.world().tick;
        Tick from = ch.world().tick;
        ch.run_until(target, nullptr);
        u64 a = ch.state_hash(nullptr), b = snap.state_hash(nullptr);
        size_t replayed = 0;                                  // journal entries applied between keyframe and snapshot
        for (auto& e : snap.world().journal) if (e.arrival > from && e.arrival <= target) ++replayed;
        std::printf("verify-replay: keyframe tick %lld -> snapshot tick %lld (%zu journal entries, %zu replayed in between): replay H=0x%016llx snapshot H=0x%016llx %s\n",
                    (long long)from, (long long)target, snap.world().journal.size(), replayed, (unsigned long long)a, (unsigned long long)b,
                    a == b ? "MATCH" : "MISMATCH");
        return a == b ? 0 : 3;
    }

    Knobs knobs;
    auto t0 = std::chrono::steady_clock::now();
    if (!load_path.empty()) {
        if (!ch.load(load_path, schema, err)) { std::fprintf(stderr, "load error: %s\n", err.c_str()); return 1; }
        std::printf("loaded %s at tick %lld (year %lld)\n", load_path.c_str(), (long long)ch.world().tick, (long long)year_of(ch.world().tick));
    } else {
        if (preset.empty()) { usage(); return 2; }
        if (!knobs.load(schema, preset, sets, err)) { std::fprintf(stderr, "config error: %s\n", err.c_str()); return 1; }
        // Validation rules (CONFIG_SCHEMA §7, S14): errors block Generate, "adjust" rules apply their fix.
        if (!no_rules) {
            RuleReport rr;
            if (!evaluate_rules(knobs, schema, true, rr, err)) { std::fprintf(stderr, "rules: %s\n", err.c_str()); return 1; }
            if (rules_only) { std::printf("%s", format_rule_report(rr).c_str()); return rr.errors ? 1 : 0; }
            for (auto& h : rr.hits)
                if (h.severity == "error" || h.severity == "adjust" || (h.severity == "warn" && !quiet))
                    std::fprintf(stderr, "rule %s [%s] %s%s\n", h.id.c_str(), h.severity.c_str(), h.message.c_str(),
                                 h.action.empty() ? "" : ("  {" + h.action + "}").c_str());
            if (rr.errors) { std::fprintf(stderr, "config rejected by %d error rule(s) (--no-rules to override)\n", rr.errors); return 1; }
        }
        ch.create(knobs, seed);
    }
    WallProfiler prof;
    if (profile) ch.set_profiler(&prof);
    auto t1 = std::chrono::steady_clock::now();
    for (auto& n : nudges) ch.submit(n);
    const World& w = ch.world();
    u32 pop = 0; size_t notables = 0, caravans = 0;
    for (auto& s : w.settlements) pop += s.population;
    w.each_person([&](const Person& p) { if (p.flags & PF_ALIVE) ++notables; });
    for (auto& p : w.parties) if (p.kind == PK_CARAVAN) ++caravans;
    std::printf("chronicle_cli preset=%s seed=%llu years=%lld threads=%d settlements=%zu provinces=%zu realms=%zu notables=%zu households=%zu population=%u caravans=%zu map=%dx%d\n",
                load_path.empty() ? knobs.preset_id.c_str() : "(save)", (unsigned long long)w.R.seed, (long long)years, threads, w.settlements.size(),
                w.provinces.size(), w.factions.size(), notables, w.households.size(), pop, caravans, w.map.w, w.map.h);
    for (auto& m : knobs.missing()) std::printf("note: knob %s not in schema; using built-in default\n", m.c_str());

    size_t ev_cursor = load_path.empty() ? 0 : w.events.size();
    auto flush_events = [&](const Chronicle& c) {
        if (quiet) { ev_cursor = c.world().events.size(); return; }
        const World& ww = c.world();
        for (; ev_cursor < ww.events.size(); ++ev_cursor) {
            const Event& e = ww.events[ev_cursor];
            if (!theme::is_major(e, min_imp)) continue;
            std::printf("[%s] #%-6llu %s\n", theme::date(e.tick).c_str(), (unsigned long long)id_serial(e.id), theme::describe(ww, e).c_str());
        }
    };
    auto print_trace = [&](const Chronicle& c) {
        if (!trace) return;
        const World& ww = c.world();
        u32 tp = 0; double fs = 0, st[8] = {}, pr[8] = {}; size_t hh = 0;
        for (auto& s : ww.settlements) { tp += s.population; fs += fxd(s.food_security); hh += s.households.size();
            for (int g = 0; g < 8; ++g) { st[g] += s.stock[g] / 65536.0 / (s.population + 1); pr[g] += fxd(s.price[g]); } }
        double n = (double)ww.settlements.size();
        std::printf("  trace y%lld pop %u hh %zu fs %.2f stock/cap", (long long)year_of(ww.tick), tp, hh, fs / n);
        for (int g = 0; g < 8; ++g) std::printf(" %.1f", st[g] / n);
        std::printf(" price"); for (int g = 0; g < 8; ++g) std::printf(" %.2f", pr[g] / n);
        { unsigned wk[9] = {}, ld[8] = {}; double yl[8] = {};
          for (auto& s : ww.settlements) for (int g = 0; g < 8; ++g) { wk[g] += s.workers[g]; ld[g] += s.land[g]; yl[g] += fxd(s.yield[g]); }
          std::printf(" wk/land/yield"); for (int g = 0; g < 8; ++g) std::printf(" %u/%u/%.2f", wk[g], ld[g], yl[g] / n); }
        std::printf(":");
        for (auto& f : ww.factions) if (f.flags & FF_ALIVE)
            std::printf(" [#%llu s%zu coh %.2f leg %.2f adm %.1f/%.1f]", (unsigned long long)id_serial(f.id), f.settlements.size(),
                        fxd(f.cohesion), fxd(f.legitimacy), fxd(f.admin_capacity), fxd(f.admin_load));
        std::printf("\n");
    };
    auto on_decade = [&](const Chronicle& c) {
        flush_events(c);
        print_trace(c);
        if (hash) std::printf("%s\n", hash_line(c).c_str());
        auto it = save_at.find(year_of(c.world().tick));
        if (it != save_at.end()) {
            bool ok = c.save(it->second);
            std::printf("saved %s at year %lld: %s\n", it->second.c_str(), (long long)year_of(c.world().tick), ok ? "ok" : "FAILED");
        }
    };
    flush_events(ch);
    if (load_path.empty()) {
        if (hash) std::printf("%s\n", hash_line(ch).c_str());
        print_trace(ch);
    }
    // Non-decade save points run to that year, save, then continue.
    for (auto& sa : save_at) {
        if (sa.first % 10 == 0 || sa.first * TICKS_PER_YEAR <= w.tick || sa.first > years) continue;
        ch.run_until(sa.first * TICKS_PER_YEAR, on_decade);
        flush_events(ch);
        bool ok = ch.save(sa.second);
        std::printf("saved %s at year %lld: %s\n", sa.second.c_str(), (long long)sa.first, ok ? "ok" : "FAILED");
    }
    ch.run_until(years * TICKS_PER_YEAR, on_decade);
    flush_events(ch);
    auto t2 = std::chrono::steady_clock::now();

    if (summary) {
        std::printf("--- summary at year %lld ---\n", (long long)year_of(w.tick));
        std::map<u16, int> kinds;
        for (auto& e : w.events) kinds[e.kind]++;
        u32 total = 0;
        for (auto& s : w.settlements) total += s.population;
        size_t alive_n = 0, hashed = 0;
        w.each_person([&](const Person& p) { if (p.flags & PF_ALIVE) { ++alive_n; if (p.flags & PF_HASHED) ++hashed; } });
        std::printf("population %u, notables %zu (promoted %zu), events %zu: wars %d, mutinies %d (recognised %d), captures %d, battles %d, "
                    "realms fallen %d, annexations %d, successions %d, plots revealed %d, executions %d, plagues %d, droughts %d, famines %d, "
                    "fires %d (great %d, rebuilt %d, sacks %d), marriages %d (pacts %d), caravans lost %d, fallen commanders %d\n",
                    total, alive_n, hashed, w.events.size(), kinds[EK_WAR_DECLARED], kinds[EK_REVOLT], kinds[EK_REVOLT_RECOGNISED], kinds[EK_SETTLEMENT_CAPTURED],
                    kinds[EK_BATTLE], kinds[EK_REALM_FELL], kinds[EK_ANNEXED], kinds[EK_SUCCESSION], kinds[EK_PLOT_REVEALED], kinds[EK_EXECUTION],
                    kinds[EK_PLAGUE], kinds[EK_DROUGHT], kinds[EK_FAMINE], kinds[EK_FIRE_STARTED], kinds[EK_BUILDING_BURNED], kinds[EK_REBUILT],
                    kinds[EK_SACKED], kinds[EK_MARRIED], kinds[EK_MARRIAGE_PACT], kinds[EK_CARAVAN_LOST], kinds[EK_FELL_IN_BATTLE]);
        for (auto& f : w.factions) {
            if (!(f.flags & FF_ALIVE)) continue;
            std::printf("  %-44s settlements %3zu  pop %6u  cohesion %.2f  legitimacy %.2f  admin %.1f/%.1f  ruler %s\n",
                        theme::realm_name(w, f.id).c_str(), f.settlements.size(), w.realm_population(f.id), fxd(f.cohesion), fxd(f.legitimacy),
                        fxd(f.admin_capacity), fxd(f.admin_load), theme::person_name(w, f.leader).c_str());
        }
    }
    if (profile) prof.print();
    double gen_ms = std::chrono::duration<double, std::milli>(t1 - t0).count();
    double run_ms = std::chrono::duration<double, std::milli>(t2 - t1).count();
    std::fprintf(stderr, "perf: worldgen %.1f ms, sim %.1f ms (%lld years), steps %llu, passes %llu (parallel %llu), commands %llu\n",
                 gen_ms, run_ms, (long long)years, (unsigned long long)ch.stats.ticks, (unsigned long long)ch.stats.passes,
                 (unsigned long long)ch.stats.parallel_passes, (unsigned long long)ch.stats.commands);
    return 0;
}
