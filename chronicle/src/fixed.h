// Fixed-point numbers (SIM_CONTRACT §3). fx = Q16.16 in i32, fxl = Q47.16 in i64.
// Rounding and saturation rules are part of the contract: changing them moves the goldens.
#pragma once
#include "types.h"

namespace chr {
using fx = i32;
using fxl = i64;

constexpr fx FX_ONE = 1 << 16;
constexpr fx FX_MAX = 0x7FFFFFFF;
constexpr fx FX_MIN = -0x7FFFFFFF - 1;
constexpr fxl FXL_MAX = 0x7FFFFFFFFFFFFFFFll;
constexpr fxl FXL_MIN = -0x7FFFFFFFFFFFFFFFll - 1;

constexpr fx sat32(i64 v) { return v > FX_MAX ? FX_MAX : (v < FX_MIN ? FX_MIN : (fx)v); }
constexpr fxl sat64(i128 v) { return v > (i128)FXL_MAX ? FXL_MAX : (v < (i128)FXL_MIN ? FXL_MIN : (fxl)v); }

// Rational constant n/d rounded half away from zero. Used for every literal in formulas:
// FXR(3, 10) == 0.3. constexpr, so literals are integers in the binary.
constexpr fx FXR(i64 n, i64 d) {
    i64 num = n * 65536, h = (d > 0 ? d : -d) / 2;
    return sat32((num >= 0 ? num + h : num - h) / d);
}
constexpr fx fx_from_int(i64 v) { return sat32(v * 65536); }
constexpr fxl fxl_from_int(i64 v) { return v * 65536; }
constexpr fxl fxl_from_fx(fx v) { return (fxl)v; }            // same scale: sign extension
constexpr fx fx_narrow(fxl v) { return sat32(v); }             // saturating narrow

constexpr fx fx_add(fx a, fx b) { return sat32((i64)a + b); }
constexpr fx fx_sub(fx a, fx b) { return sat32((i64)a - b); }
constexpr fx fx_mul(fx a, fx b) { return sat32(((i64)a * b + 0x8000) >> 16); }   // round half up
constexpr fx fx_div(fx a, fx b) {                                                  // half away from zero
    if (b == 0) return a == 0 ? 0 : (a > 0 ? FX_MAX : FX_MIN);
    i64 n = (i64)a * 65536, h = (b > 0 ? (i64)b : -(i64)b) / 2;
    return sat32((n >= 0 ? n + h : n - h) / b);
}
constexpr fxl fxl_add(fxl a, fxl b) { return sat64((i128)a + b); }
// fxl_mul and fxl_div are defined in 128 bits; when the operands are small enough that every
// intermediate fits in 64 bits (almost always), the 64-bit path computes the same value (perf, S11).
constexpr fxl fxl_mul(fxl a, fxl b) {
    i64 p = 0;
    if (!__builtin_mul_overflow(a, b, &p) && p <= FXL_MAX - 0x8000) return (p + 0x8000) >> 16;
    return sat64(((i128)a * b + 0x8000) >> 16);
}
constexpr fxl fxl_div(fxl a, fxl b) {
    if (b == 0) return a == 0 ? 0 : (a > 0 ? FXL_MAX : FXL_MIN);
    constexpr i64 A = 1ll << 46, B = 1ll << 62;      // |a * 65536| < 2^62 and |b| / 2 < 2^61: no overflow
    if (a > -A && a < A && b > -B && b < B) {
        i64 n = a * 65536, h = (b > 0 ? b : -b) / 2;
        return (n >= 0 ? n + h : n - h) / b;
    }
    i128 n = (i128)a * 65536, h = (b > 0 ? (i128)b : -(i128)b) / 2;
    return sat64((n >= 0 ? n + h : n - h) / b);
}
constexpr i32 fx_floor(fx a) { return a >> 16; }
constexpr i32 fx_round(fx a) { return (i32)(((i64)a + 0x8000) >> 16); }
constexpr i64 fxl_floor(fxl a) { return a >> 16; }
constexpr i64 fxl_round(fxl a) { return (a + 0x8000) >> 16; }
constexpr fx fx_min(fx a, fx b) { return a < b ? a : b; }
constexpr fx fx_max(fx a, fx b) { return a > b ? a : b; }
constexpr fx fx_clamp(fx v, fx lo, fx hi) { return v < lo ? lo : (v > hi ? hi : v); }
constexpr fxl fxl_min(fxl a, fxl b) { return a < b ? a : b; }
constexpr fxl fxl_max(fxl a, fxl b) { return a > b ? a : b; }
constexpr fxl fxl_clamp(fxl v, fxl lo, fxl hi) { return v < lo ? lo : (v > hi ? hi : v); }
// Lerp and exponential smoothing exactly as written in §3.2.
constexpr fx fx_lerp(fx a, fx b, fx t) { return fx_add(a, fx_mul(t, fx_sub(b, a))); }
constexpr fx fx_smooth(fx s, fx x, fx alpha) { return fx_add(s, fx_mul(alpha, fx_sub(x, s))); }
// fx ratio of two integer-ish fxl quantities, saturating (e.g. stock/demand).
constexpr fx fx_ratio(fxl num, fxl den) { return fx_narrow(fxl_div(num, den)); }

constexpr u64 isqrt_u64(u64 v) {                 // integer bitwise square root, floor
    if (v == 0) return 0;
    // The digit-by-digit method, starting at the largest power of 4 <= v (found with clz instead of a
    // loop) and with a branch-free step: the same arithmetic, so the same result (perf, S11).
    u64 r = 0, bit = 1ull << ((63 - __builtin_clzll(v)) & ~1);
    while (bit) {
        const u64 t = r + bit;
        const u64 ge = v >= t ? ~0ull : 0;
        v -= t & ge;
        r = (r >> 1) + (bit & ge);
        bit >>= 2;
    }
    return r;
}
constexpr fx fx_sqrt(fx a) { return (fx)isqrt_u64((u64)(a > 0 ? a : 0) << 16); }

// Lvl (u8 fraction v/256) helpers.
constexpr u8 lvl_from_fx(fx v) { i32 x = v >> 8; return (u8)(x < 0 ? 0 : (x > 255 ? 255 : x)); }
constexpr fx fx_from_lvl(u8 v) { return (fx)v << 8; }
} // namespace chr
