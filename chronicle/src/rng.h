// Counter-based RNG (SIM_CONTRACT §4). There is no stateful generator: every draw is
// rng(world_seed, entity, stream, key, n). RngCursor only remembers n.
#pragma once
#include "types.h"
#include "fixed.h"
#include "streams.h"

namespace chr {
constexpr u64 mix64(u64 z) {                       // SplitMix64 finaliser (Steele/Vigna)
    z += 0x9E3779B97F4A7C15ull;
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
    return z ^ (z >> 31);
}

// Per-world RNG parameters: seed, per-domain salt (§13.2.2) and the per-stream intensity knobs
// (§13.2.1) that chance() and bell() apply automatically.
struct RngCtx {
    u64 seed = 0;
    u64 seed_h = 0;                     // mix64(seed ^ "RELM_RNG"), cached by set_seed (a pure function of seed)
    void set_seed(u64 s);
    u32 salt[16] = {};
    fx chance_scale[kStreamSlots];
    fx spread_scale[kStreamSlots];
    RngCtx() { set_seed(0); for (u32 i = 0; i < kStreamSlots; ++i) { chance_scale[i] = FX_ONE; spread_scale[i] = FX_ONE; } }
};

inline void RngCtx::set_seed(u64 s) { seed = s; seed_h = mix64(s ^ 0x52454C4D5F524E47ull); }   // "RELM_RNG"
// Entity part of the prefix: mix64(seed_h ^ entity). Ctx caches it for its issuer (perf; same bits).
inline u64 rng_entity(const RngCtx& c, EntityId entity) { return mix64(c.seed_h ^ entity); }
// Stream-bound prefix for n < 65536 (bit-identical to RngCursor's first two mix64 steps).
inline u64 rng_stream_h(const RngCtx& c, EntityId entity, Stream s) {
    const u64 salt = c.salt[stream_domain(s) & 15];
    return mix64(rng_entity(c, entity) ^ (((u64)(u16)s << 48) | ((salt & 0xFFFFFFFFull) << 16)));
}
inline u64 rng_stream_h_eh(const RngCtx& c, u64 eh, Stream s) {
    const u64 salt = c.salt[stream_domain(s) & 15];
    return mix64(eh ^ (((u64)(u16)s << 48) | ((salt & 0xFFFFFFFFull) << 16)));
}
inline fx bell_scaled_pre4(u64 pre, u32 b, fx spread) {
    const u64 u0 = mix64(pre ^ (u64)b) >> 48;
    const u64 u1 = mix64(pre ^ (u64)(b + 1)) >> 48;
    const u64 u2 = mix64(pre ^ (u64)(b + 2)) >> 48;
    const u64 u3 = mix64(pre ^ (u64)(b + 3)) >> 48;
    const i64 sum = (i64)(u0 + u1 + u2 + u3) - 2 * (i64)FX_ONE;
    return sat32((sum * spread + 0x8000) >> 16);
}

inline u64 rng(const RngCtx& c, EntityId entity, Stream stream, u64 key, u32 n) {
    u64 salt = c.salt[stream_domain(stream) & 15];
    u64 h = rng_entity(c, entity);
    h = mix64(h ^ (((u64)(u16)stream << 48) | ((salt & 0xFFFFFFFFull) << 16) | (n >> 16)));
    h = mix64(h ^ key);
    return mix64(h ^ (u64)(n & 0xFFFF));
}

// One (entity, stream, key) sequence. Create ONE cursor per stream per intent call.
class RngCursor {
public:
    RngCursor(const RngCtx& c, EntityId e, Stream s, u64 key) : c_(&c), e_(e), s_(s), key_(key) {}
    // With the entity prefix rng_entity(c, e) already computed (bit-identical).
    RngCursor(const RngCtx& c, EntityId e, u64 eh, Stream s, u64 key) : c_(&c), e_(e), s_(s), key_(key), eh_(eh), eh_ok_(true) {}
    // Bit-identical to rng(c, e, s, key, n): the prefix (seed, entity, stream, salt, n>>16, key) is
    // cached per 65536 draws, so a draw costs one mix64 instead of five.
    void ensure_pre() {
        const u32 hi = n_ >> 16;
        if (!pre_ok_ || hi != pre_hi_) {
            u64 salt = c_->salt[stream_domain(s_) & 15];
            if (!eh_ok_) { eh_ = rng_entity(*c_, e_); eh_ok_ = true; }
            u64 h = eh_;
            h = mix64(h ^ (((u64)(u16)s_ << 48) | ((salt & 0xFFFFFFFFull) << 16) | hi));
            pre_ = mix64(h ^ key_); pre_hi_ = hi; pre_ok_ = true;
        }
    }
    u64 next_u64() {
        u32 n = n_++;
        if (!pre_ok_ || (n >> 16) != pre_hi_) {
            u64 salt = c_->salt[stream_domain(s_) & 15];
            if (!eh_ok_) { eh_ = rng_entity(*c_, e_); eh_ok_ = true; }
            u64 h = eh_;
            h = mix64(h ^ (((u64)(u16)s_ << 48) | ((salt & 0xFFFFFFFFull) << 16) | (n >> 16)));
            pre_ = mix64(h ^ key_); pre_hi_ = n >> 16; pre_ok_ = true;
        }
        return mix64(pre_ ^ (u64)(n & 0xFFFF));
    }
    u32 next_u32() { return (u32)(next_u64() >> 32); }
    u32 below(u32 bound) { return (u32)(((u64)next_u32() * bound) >> 32); }
    i32 range(i32 lo, i32 hi) { return lo + (i32)below((u32)(hi - lo + 1)); }
    fx unit() { return (fx)(next_u64() >> 48); }
    // p is multiplied by the stream's bound scale knob, then clamped to [0,1]. Always one draw.
    bool chance(fx p) {
        fx q = fx_clamp(fx_mul(p, c_->chance_scale[stream_slot(s_)]), 0, FX_ONE);
        return unit() < q;
    }
    // Irwin-Hall: (u1+u2+u3+u4 - 2) * spread, spread multiplied by the stream's spread knob.
    fx bell(fx spread) { return bell_scaled(scaled_spread(spread)); }
    // The two halves of bell(), for a caller that draws many bells of one spread (perf, S11 round 3):
    // scale the spread once, then draw. bell_scaled(scaled_spread(x)) == bell(x).
    fx scaled_spread(fx spread) const { return fx_mul(spread, c_->spread_scale[stream_slot(s_)]); }
    fx bell_scaled(fx spread) {
        i64 sum = (i64)unit() + unit() + unit() + unit() - 2 * (i64)FX_ONE;
        return sat32((sum * spread + 0x8000) >> 16);
    }
    u32 pick_weighted(const fxl* w, u32 count) {
        fxl total = 0;
        for (u32 i = 0; i < count; ++i) total += w[i] > 0 ? w[i] : 0;
        fx u = unit();
        if (total <= 0) return 0;
        fxl target = fxl_mul(total, (fxl)u), cum = 0;
        for (u32 i = 0; i < count; ++i) { cum += w[i] > 0 ? w[i] : 0; if (cum > target) return i; }
        return count - 1;
    }
    u32 draws() const { return n_; }
    u64 at(u32 n) { n_ = n; return next_u64(); }   // == rng(c, e, s, key, n)
private:
    const RngCtx* c_; EntityId e_; Stream s_; u64 key_; u32 n_ = 0;
    u64 pre_ = 0; u32 pre_hi_ = 0; bool pre_ok_ = false;
    u64 eh_ = 0; bool eh_ok_ = false;
};
} // namespace chr
