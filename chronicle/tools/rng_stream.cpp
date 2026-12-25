// Raw output of the counter RNG (SIM_CONTRACT §4.1) for PractRand (M1 task S13):
//   rng_stream <mode> [seed] | RNG_test stdin64 -tlmax 1GB
// Modes model how the sim actually draws:
//   cursor     one RngCursor, n = 0,1,2,...           (a long draw sequence inside one intent call)
//   keys       first draw of each key 0,1,2,...       (one draw per tick for a fixed entity/stream)
//   entities   first draw of each entity id 1,2,...   (the same stream/tick across many issuers)
//   streams    first draw, cycling the 0x01xx..0x08xx stream ids with key = tick (cross-stream)
//   seeds      first draw of world seed 0,1,2,...     (adjacent world seeds)
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include "ids.h"
#include "rng.h"

using namespace chr;

int main(int argc, char** argv) {
    if (argc < 2) { std::fprintf(stderr, "usage: rng_stream cursor|keys|entities|streams|seeds [seed]\n"); return 2; }
    const char* mode = argv[1];
    RngCtx c;
    c.set_seed(argc > 2 ? std::strtoull(argv[2], nullptr, 0) : 1);
    static const Stream ss[] = {Stream::WG_Height, Stream::GEN_Traits, Stream::DEM_Birth, Stream::ECO_Production,
                                Stream::PPL_Opinion, Stream::POL_War, Stream::INJ_Roll, Stream::FIRE_Ignite};
    constexpr size_t N = 4096;
    static u64 buf[N];
    RngCursor cur(c, make_id(T_SETTLEMENT, 7), Stream::ECO_Production, 1234);
    u64 i = 0;
    for (;;) {
        for (size_t k = 0; k < N; ++k, ++i) {
            if (!std::strcmp(mode, "cursor")) buf[k] = cur.next_u64();
            else if (!std::strcmp(mode, "keys")) buf[k] = rng(c, make_id(T_SETTLEMENT, 7), Stream::ECO_Production, i, 0);
            else if (!std::strcmp(mode, "entities")) buf[k] = rng(c, make_id(T_PERSON, i + 1), Stream::PPL_Decision, 518400, 0);
            else if (!std::strcmp(mode, "streams")) buf[k] = rng(c, make_id(T_FACTION, 1), ss[i & 7], i >> 3, 0);
            else if (!std::strcmp(mode, "seeds")) { RngCtx d; d.set_seed(i); buf[k] = rng(d, make_id(T_FACTION, 1), Stream::POL_War, 0, 0); }
            else { std::fprintf(stderr, "unknown mode %s\n", mode); return 2; }
        }
        if (std::fwrite(buf, sizeof(u64), N, stdout) != N) return 0;     // the tester closed the pipe
    }
}
