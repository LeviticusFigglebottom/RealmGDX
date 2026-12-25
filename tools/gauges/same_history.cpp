// Gauge: the same seed and the same deeds give the same history (tools/gauges/same_history.py builds and runs it).
//   same_history <schema> <preset.json> <seed> <days> <way> [--out FILE] [--save DAY:FILE] [--load FILE] [--plant]
// Steps one world to the end and writes one line a day: the day and a hash for every part of the state (the save's
// chunks: people, settlements, realms, events, ...). Two files that differ name the first day and the parts by
// themselves. Ways: day (a day at a time), hour (an hour at a time), odd (7, 61 and 1009 minutes by turns), threads8.
// Two people live in the world and act: a trader who brings grain and settles a feud, a lord who raises a town's peril.
// --plant: on day 40 one deed carries one sack more (the planted fault).
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "../cli/pool.h"

using namespace chr;

static void act(Chronicle& ch, u8 slot, u16 kind, TagId sub, EntityId town, i64 p0, i64 p1, Tick at) {
    for (auto& s : ch.world().slots) {
        if (s.slot != slot) continue;
        Deed d; d.kind = kind; d.subkind = sub; d.slot = slot; d.agent = s.person; d.place = town; d.targets[0] = town;
        d.payload[0] = p0; d.payload[1] = p1; d.magnitude = FX_ONE; d.witness_count = 1; d.witnesses[0] = s.person;
        d.bubble_seq = s.last_client_seq + 1;
        ch.submit_deed(d, at);
    }
}

int main(int argc, char** argv) {
    if (argc < 6) { std::fprintf(stderr, "same_history <schema> <preset.json> <seed> <days> <way> [...]\n"); return 2; }
    const std::string schema = argv[1], way = argv[5];
    const long days = std::atol(argv[4]);
    std::string out, load, save; long save_day = -1; bool plant = false;
    for (int i = 6; i < argc; ++i) {
        const std::string a = argv[i];
        if (a == "--plant") plant = true;
        else if (i + 1 < argc && a == "--out") out = argv[++i];
        else if (i + 1 < argc && a == "--load") load = argv[++i];
        else if (i + 1 < argc && a == "--save") { const std::string v = argv[++i]; const size_t c = v.find(':'); save_day = std::atol(v.c_str()); save = v.substr(c + 1); }
    }
    ThreadPool pool(way == "threads8" ? 8 : 1);
    Chronicle ch(way == "threads8" ? &pool : nullptr, way == "threads8" ? 8 : 1u << 30);
    std::string err;
    if (!load.empty()) {
        if (!ch.load(load, schema, err)) { std::fprintf(stderr, "load: %s\n", err.c_str()); return 1; }
    } else {
        Knobs k;
        if (!k.load(schema, argv[2], {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return 1; }
        if (!ch.create(k, std::strtoull(argv[3], nullptr, 0))) { std::fprintf(stderr, "create failed\n"); return 1; }
    }
    FILE* f = out.empty() ? stdout : std::fopen(out.c_str(), "w");
    if (!f) return 1;
    const long first = (long)(ch.world().next_tick / TICKS_PER_DAY);
    static const long kOdd[3] = {7, 61, 1009};
    size_t turn = 0;
    for (long day = first; day < days; ++day) {
        const Tick start = (Tick)day * TICKS_PER_DAY, end = start + TICKS_PER_DAY - 1;
        const std::vector<Settlement>& towns = ch.world().settlements;
        const EntityId a = towns[0].id, b = towns[1 % towns.size()].id;
        if (day == 2) { ch.player_join(0, a, 0, start); ch.player_join(1, b, 0, start); }
        // The trader brings grain every ten days, the hunter kills raiders and settles quarrels; both once burn a store.
        if (day > 2 && day % 10 == 0) act(ch, 0, DK_TRADE, DS_DELIVER_GOODS, a, GOOD_STAPLE, plant && day == 40 ? 21 : 20, start);
        if (day > 2 && day % 45 == 5) act(ch, 1, DK_KILL, DS_KILL_BANDIT_CAPTAIN, b, 0, 0, start);
        if (day > 2 && day % 60 == 25) act(ch, 1, DK_MEDIATE, DS_MEDIATE_FEUD, b, 0, 0, start);
        if (day == 95) act(ch, 0, DK_ARSON, DS_BURN_BUILDING, b, GOOD_STAPLE, 85, start);
        if (way == "hour") for (Tick t = start + TICKS_PER_HOUR - 1; t < end; t += TICKS_PER_HOUR) ch.run_until(t, nullptr);
        if (way == "odd") for (Tick t = start; t < end; t += kOdd[turn++ % 3]) ch.run_until(t, nullptr);
        ch.run_until(end, nullptr);
        std::vector<ChunkHash> chunks;
        ch.state_hash(&chunks);
        std::fprintf(f, "%ld", day);
        for (auto& c : chunks) std::fprintf(f, " %s=%016llx", c.tag, (unsigned long long)c.hash);
        std::fprintf(f, " deeds=%zu\n", ch.world().events.size());
        if (day == save_day && !ch.save(save)) { std::fprintf(stderr, "save failed\n"); return 1; }
    }
    if (f != stdout) std::fclose(f);
    // What was done in it, so that equal files mean something.
    size_t deeds = 0; for (auto& e : ch.world().events) if (e.kind == EK_DEED) ++deeds;
    std::printf("deeds %zu slots %zu rejected %zu\n", deeds, ch.world().slots.size(), ch.world().diagnostics.size() / 4);
    return 0;
}
