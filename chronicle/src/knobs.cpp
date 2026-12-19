#include "knobs.h"
#include <algorithm>

namespace chr {
namespace {
// Normalized exact decimal value: (-1)^neg * int(digits) * 10^exp.
// `digits` has no leading or trailing '0's and is empty iff value == 0.
struct Dec {
    bool neg = false;
    std::string digits;
    i64 exp = 0;
    bool has_exp = false;
};

bool parse_dec(const std::string& text, bool strict_json, Dec& out) {
    out = Dec();
    if (text.empty()) return false;
    size_t i = 0;
    bool neg = false;
    if (text[i] == '-') { neg = true; ++i; }
    else if (text[i] == '+') { if (strict_json) return false; ++i; }

    size_t int_start = i;
    while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
    size_t int_len = i - int_start;
    if (strict_json) {
        if (int_len == 0) return false;
        if (int_len > 1 && text[int_start] == '0') return false;
    }

    size_t frac_start = 0, frac_len = 0;
    if (i < text.size() && text[i] == '.') {
        ++i;
        frac_start = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        frac_len = i - frac_start;
        if (strict_json && frac_len == 0) return false;
    }
    if (int_len == 0 && frac_len == 0) return false;

    i64 exp_val = 0;
    bool has_exp = false;
    if (i < text.size() && (text[i] == 'e' || text[i] == 'E')) {
        has_exp = true;
        ++i;
        bool exp_neg = false;
        if (i < text.size() && (text[i] == '-' || text[i] == '+')) { exp_neg = (text[i] == '-'); ++i; }
        size_t exp_start = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') {
            if (exp_val < 1000000000ll) exp_val = exp_val * 10 + (text[i] - '0');
            ++i;
        }
        if (i == exp_start) return false;
        if (exp_neg) exp_val = -exp_val;
    }
    if (i != text.size()) return false;

    std::string raw;
    raw.reserve(int_len + frac_len);
    raw.append(text, int_start, int_len);
    raw.append(text, frac_start, frac_len);

    size_t first = 0;
    while (first < raw.size() && raw[first] == '0') ++first;
    out.has_exp = has_exp;
    if (first == raw.size()) return true;   // exact zero

    size_t last = raw.size();
    while (last > first && raw[last - 1] == '0') --last;
    size_t tz = raw.size() - last;

    out.neg = neg;
    out.digits.assign(raw, first, last - first);
    out.exp = exp_val - (i64)frac_len + (i64)tz;
    return true;
}

Dec dec_from_bound(i64 m, i8 e) {
    Dec d;
    if (m == 0) return d;
    u64 u = 0;
    if (m < 0) { d.neg = true; u = (u64)(-(m + 1)) + 1ull; }
    else u = (u64)m;
    i64 exp = (i64)e;
    while (u % 10ull == 0ull) { u /= 10ull; ++exp; }
    std::string rev;
    while (u > 0ull) { rev.push_back((char)('0' + (u % 10ull))); u /= 10ull; }
    d.digits.assign(rev.rbegin(), rev.rend());
    d.exp = exp;
    return d;
}

int cmp_dec(const Dec& a, const Dec& b) {
    bool az = a.digits.empty(), bz = b.digits.empty();
    if (az && bz) return 0;
    if (az) return b.neg ? 1 : -1;
    if (bz) return a.neg ? -1 : 1;
    if (a.neg != b.neg) return a.neg ? -1 : 1;
    i64 ma = (i64)a.digits.size() - 1 + a.exp;
    i64 mb = (i64)b.digits.size() - 1 + b.exp;
    int c = 0;
    if (ma != mb) c = (ma < mb) ? -1 : 1;
    else {
        int sc = a.digits.compare(b.digits);
        c = (sc < 0) ? -1 : (sc > 0 ? 1 : 0);
    }
    return a.neg ? -c : c;
}

std::string dec_fp(const Dec& d) {
    if (d.digits.empty()) return "0e0";
    return (d.neg ? std::string("-") : std::string()) + d.digits + "e" + std::to_string(d.exp);
}

// Exact Q47.16 conversion with round-half-to-even and saturation; 17 fractional digits + sticky bit
// is mathematically exact for all decimals because 1/(2*65536) = 5^17 / 10^17 terminates at 17 digits.
fxl dec_to_fxl(const Dec& d) {
    if (d.digits.empty()) return 0;
    i64 L = (i64)d.digits.size();
    i64 mag = L - 1 + d.exp;
    if (mag >= 15) return d.neg ? FXL_MIN : FXL_MAX;
    if (mag <= -7) return 0;
    if (d.exp >= 0) {
        i128 val = 0;
        for (char c : d.digits) val = val * 10 + (c - '0');
        for (i64 k = 0; k < d.exp; ++k) val *= 10;
        i128 q = val * 65536;
        return sat64(d.neg ? -q : q);
    }
    i64 keep = std::min<i64>(L, mag + 18);
    bool sticky = keep < L;
    i64 kept_frac = keep - 1 - mag;   // 1..17
    i128 num = 0;
    for (i64 j = 0; j < keep; ++j) num = num * 10 + (d.digits[(size_t)j] - '0');
    num *= 65536;
    i128 den = 1;
    for (i64 k = 0; k < kept_frac; ++k) den *= 10;
    i128 q = num / den, r = num % den;
    if (r * 2 > den || (r * 2 == den && (sticky || (q & 1)))) ++q;
    return sat64(d.neg ? -q : q);
}

fx dec_to_fx(const Dec& d) {
    return fx_narrow(dec_to_fxl(d));
}

// True iff rules.cpp::parse_fxl accepts `text` directly without rejecting or overflowing `r * 2`.
bool fits_parse_fxl(const std::string& text) {
    i128 digits = 0;
    int frac = 0;
    bool dot = false;
    size_t i = 0;
    if (i < text.size() && (text[i] == '-' || text[i] == '+')) ++i;
    for (; i < text.size(); ++i) {
        char c = text[i];
        if (c == '.') { dot = true; continue; }
        if (c < '0' || c > '9') return false;
        if (digits > (i128)1000000000000000000ll) return false;
        digits = digits * 10 + (c - '0');
        if (dot) ++frac;
    }
    return frac <= 37;
}

std::string format_plain(bool neg, const std::string& digits, i64 int_digits) {
    if (int_digits > 0) {
        std::string ip = digits.substr(0, (size_t)int_digits);
        std::string fp = digits.substr((size_t)int_digits);
        while (!fp.empty() && fp.back() == '0') fp.pop_back();
        std::string s = neg ? "-" : "";
        s += ip;
        if (!fp.empty()) { s += '.'; s += fp; }
        return s;
    }
    std::string fp = digits;
    while (!fp.empty() && fp.back() == '0') fp.pop_back();
    if (fp.empty()) return "0";
    return (neg ? std::string("-0.") : std::string("0.")) + fp;
}

// Convert a validated in-range decimal to plain decimal text accepted by rules.cpp::parse_fxl
// while preserving exact Q47.16 / Q16.16 round-half-even value (and schema range bounds).
std::string dec_to_plain_text(const Dec& d) {
    if (d.digits.empty()) return "0";
    i64 L = (i64)d.digits.size();
    i64 mag = L - 1 + d.exp;
    if (d.exp >= 0) {
        std::string s = d.neg ? "-" : "";
        s += d.digits;
        if (d.exp > 0) s.append((size_t)d.exp, '0');
        return s;
    }
    // rules.cpp::parse_fxl checks `digits > 10^18` before appending each digit, so any decimal
    // with <= 19 total digits (and <= 19 fractional digits for |d| < 1) parses directly.
    constexpr i64 kMaxDigits = 19;
    if (mag < -kMaxDigits) return "0";
    if (mag >= 0) {
        i64 int_digits = mag + 1;
        if (L <= kMaxDigits) return format_plain(d.neg, d.digits, int_digits);
        i64 max_frac = kMaxDigits - int_digits;
        if (max_frac < 0) max_frac = 0;
        std::string floor_digits = d.digits.substr(0, (size_t)(int_digits + max_frac));
        std::string s_floor = format_plain(d.neg, floor_digits, int_digits);
        Dec df;
        if (parse_dec(s_floor, true, df) && dec_to_fxl(df) == dec_to_fxl(d)) return s_floor;
        // Truncating crossed a Q47.16 half-ULP boundary: step 1 ULP in the last emitted decimal place
        // away from zero. For every int_digits <= 14 (10^-max_frac <= 1e-5 < 1/65536), this lands
        // strictly inside the target Q47.16 bucket while remaining within any schema bound.
        std::string ceil_digits = floor_digits;
        i64 ceil_int_digits = int_digits;
        size_t p = ceil_digits.size();
        while (p > 0 && ceil_digits[p - 1] == '9') { ceil_digits[p - 1] = '0'; --p; }
        if (p > 0) ++ceil_digits[p - 1];
        else { ceil_digits.insert(ceil_digits.begin(), '1'); ++ceil_int_digits; }
        return format_plain(d.neg, ceil_digits, ceil_int_digits);
    }
    i64 lz = -mag - 1;
    if (lz + L <= kMaxDigits) {
        std::string fp((size_t)lz, '0');
        fp += d.digits;
        return format_plain(d.neg, fp, 0);
    }
    std::string floor_fp((size_t)lz, '0');
    floor_fp.append(d.digits, 0, (size_t)(kMaxDigits - lz));
    std::string s_floor = format_plain(d.neg, floor_fp, 0);
    Dec df;
    if (parse_dec(s_floor, true, df) && dec_to_fxl(df) == dec_to_fxl(d)) return s_floor;
    std::string ceil_fp = floor_fp;
    size_t p = ceil_fp.size();
    while (p > 0 && ceil_fp[p - 1] == '9') { ceil_fp[p - 1] = '0'; --p; }
    if (p > 0) {
        ++ceil_fp[p - 1];
        return format_plain(d.neg, ceil_fp, 0);
    }
    return d.neg ? "-1" : "1";
}

bool parse_json_int(const std::string& text, i64& out) {
    if (text.empty()) return false;
    size_t i = 0;
    bool neg = false;
    if (text[i] == '-') { neg = true; ++i; }
    if (i >= text.size()) return false;
    if (text[i] == '0') {
        if (i + 1 != text.size()) return false;
        out = 0;
        return true;
    }
    u64 acc = 0;
    constexpr u64 kMaxPos = 0x7FFFFFFFFFFFFFFFull;
    constexpr u64 kMaxNeg = 0x8000000000000000ull;
    u64 limit = neg ? kMaxNeg : kMaxPos;
    for (; i < text.size(); ++i) {
        char c = text[i];
        if (c < '0' || c > '9') return false;
        u64 d = (u64)(c - '0');
        if (acc > (limit - d) / 10ull) return false;
        acc = acc * 10ull + d;
    }
    out = neg ? ((acc == kMaxNeg) ? (-0x7FFFFFFFFFFFFFFFll - 1ll) : -(i64)acc) : (i64)acc;
    return true;
}

bool is_valid_seed_str(const std::string& s) {
    if (s == "random") return true;
    if (s.size() >= 3 && s[0] == '0' && s[1] == 'x') {
        size_t n = s.size() - 2;
        if (n < 1 || n > 16) return false;
        for (size_t i = 2; i < s.size(); ++i) {
            char c = s[i];
            if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F'))) return false;
        }
        return true;
    }
    if (s.empty() || s.size() > 20) return false;
    for (char c : s) if (c < '0' || c > '9') return false;
    return true;
}

bool has_allowed_option(const KnobValidation& spec, const std::string& s) {
    for (u16 i = 0; i < spec.opt_count; ++i)
        if (s == kKnobAllowedOptions[spec.opt_offset + i]) return true;
    return false;
}

std::string dir_of(const std::string& p) {
    size_t k = p.find_last_of("/\\");
    return k == std::string::npos ? std::string(".") : p.substr(0, k);
}
bool load_json(const std::string& path, json::Value& v, std::string& err) {
    std::string text;
    if (!json::read_file(path, text)) { err = "cannot read " + path; return false; }
    if (!json::parse(text, v, err)) { err = path + ": " + err; return false; }
    return true;
}
u64 fnv1a64(const std::string& t) {
    u64 h = 0xCBF29CE484222325ull;
    for (unsigned char c : t) { h ^= c; h *= 0x100000001B3ull; }
    return h;
}
} // namespace

fx parse_decimal_fx(const std::string& text, bool& ok) {
    ok = false;
    Dec d;
    if (!parse_dec(text, false, d)) return 0;
    ok = true;
    return dec_to_fx(d);
}

bool Knobs::find(const std::string& key, KnobId& out) {
    u32 lo = 0, hi = kKnobCount;
    while (lo < hi) {
        u32 mid = (lo + hi) / 2;
        int c = key.compare(kKnobKey[kKnobByKey[mid]]);
        if (c == 0) { out = (KnobId)kKnobByKey[mid]; return true; }
        if (c < 0) hi = mid; else lo = mid + 1;
    }
    return false;
}

bool Knobs::assign(const std::string& key0, const json::Value& v0, std::string& err, bool from_preset, bool from_save) {
    KnobId id;
    if (!find(key0, id)) {
        for (auto& a : aliases_) {
            if (a.first == key0) {
                err = "unknown knob '" + key0 + "' (alias for '" + a.second + "', not a declared schema knob)";
                return false;
            }
        }
        err = "unknown knob '" + key0 + "' (not in the schema)";
        return false;
    }
    const u16 idx = (u16)id;
    const KnobType type = kKnobType[idx];
    const KnobValidation& spec = kKnobValidation[idx];
    json::Value v = v0;

    auto has_biome = [&](const std::string& b) {
        return biome_ids_.empty() || std::binary_search(biome_ids_.begin(), biome_ids_.end(), b);
    };

    switch (type) {
    case KnobType::Bool:
        if (v.type != json::Value::Bool) { err = "invalid value for '" + key0 + "' (expected bool)"; return false; }
        break;
    case KnobType::Int: {
        if (v.type != json::Value::Num) { err = "invalid value for '" + key0 + "' (expected int)"; return false; }
        i64 iv = 0;
        if (!parse_json_int(v.s, iv)) { err = "invalid value for '" + key0 + "' (expected int, got '" + v.s + "')"; return false; }
        if ((spec.flags & kKnobHasRange) && (iv < spec.min_m || iv > spec.max_m)) {
            err = "value " + v.s + " out of range for '" + key0 + "' [" + std::to_string(spec.min_m) + ", " + std::to_string(spec.max_m) + "]";
            return false;
        }
        if (spec.divides > 0 && (iv <= 0 || (spec.divides % iv) != 0)) {
            err = "invalid value " + v.s + " for '" + key0 + "' (must divide " + std::to_string(spec.divides) + ")";
            return false;
        }
        if (spec.multiple_of > 0 && (iv % spec.multiple_of) != 0) {
            err = "invalid value " + v.s + " for '" + key0 + "' (must be a multiple of " + std::to_string(spec.multiple_of) + ")";
            return false;
        }
        break;
    }
    case KnobType::Macro:
        if (from_preset) { err = "preset cannot set macro knob '" + key0 + "'"; return false; }
        [[fallthrough]];
    case KnobType::Float: {
        if (v.type != json::Value::Num) { err = "invalid value for '" + key0 + "' (expected number)"; return false; }
        Dec d;
        if (!parse_dec(v.s, true, d)) { err = "invalid number '" + v.s + "' for '" + key0 + "'"; return false; }
        if (spec.flags & kKnobHasRange) {
            // R05_massive_settlements (rules.cpp) may auto-clamp settlement.density below its schema floor (0.1)
            // down to >= 0 before writing the KNOB save header, so a resolved save table may carry [0, max].
            Dec lo = (from_save && id == KnobId::settlement_density) ? Dec() : dec_from_bound(spec.min_m, spec.min_e);
            Dec hi = dec_from_bound(spec.max_m, spec.max_e);
            if (cmp_dec(d, lo) < 0 || cmp_dec(d, hi) > 0) {
                err = "value " + v.s + " out of range for '" + key0 + "'";
                return false;
            }
        }
        if (d.has_exp || !fits_parse_fxl(v.s)) v.s = dec_to_plain_text(d);
        break;
    }
    case KnobType::Enum:
        if (v.type != json::Value::Str || !has_allowed_option(spec, v.s)) {
            err = "invalid option '" + (v.type == json::Value::Str ? v.s : json::canonical(v)) + "' for '" + key0 + "'";
            return false;
        }
        break;
    case KnobType::Set:
        if (v.type != json::Value::Arr) { err = "invalid value for '" + key0 + "' (expected option list)"; return false; }
        for (size_t i = 0; i < v.a.size(); ++i) {
            if (v.a[i].type != json::Value::Str || !has_allowed_option(spec, v.a[i].s)) {
                err = "invalid option '" + (v.a[i].type == json::Value::Str ? v.a[i].s : json::canonical(v.a[i])) + "' for '" + key0 + "'";
                return false;
            }
            for (size_t j = 0; j < i; ++j)
                if (v.a[j].s == v.a[i].s) { err = "duplicate option '" + v.a[i].s + "' for '" + key0 + "'"; return false; }
        }
        break;
    case KnobType::IntRange: {
        if (v.type != json::Value::Arr || v.a.size() != 2 ||
            v.a[0].type != json::Value::Num || v.a[1].type != json::Value::Num) {
            err = "invalid int_range for '" + key0 + "' (expected [min, max] integers)";
            return false;
        }
        i64 a = 0, b = 0;
        if (!parse_json_int(v.a[0].s, a) || !parse_json_int(v.a[1].s, b)) {
            err = "invalid int_range for '" + key0 + "' (non-integer endpoint)";
            return false;
        }
        if (a > b) { err = "invalid int_range for '" + key0 + "' (min > max)"; return false; }
        if ((spec.flags & kKnobHasRange) && (a < spec.min_m || b > spec.max_m)) {
            err = "int_range out of range for '" + key0 + "'";
            return false;
        }
        break;
    }
    case KnobType::Weights: {
        if (v.type != json::Value::Obj) { err = "invalid value for '" + key0 + "' (expected weights object)"; return false; }
        Dec lo = dec_from_bound(spec.min_m, spec.min_e);
        Dec hi = dec_from_bound(spec.max_m, spec.max_e);
        for (auto& kv : v.o) {
            bool ok_key = (spec.flags & kKnobDomainBiomes) ? has_biome(kv.first) : has_allowed_option(spec, kv.first);
            if (!ok_key) { err = "invalid weight key '" + kv.first + "' for '" + key0 + "'"; return false; }
            if (kv.second.type != json::Value::Num) { err = "invalid weight value for '" + key0 + "." + kv.first + "'"; return false; }
            Dec d;
            if (!parse_dec(kv.second.s, true, d)) { err = "invalid weight number '" + kv.second.s + "' for '" + key0 + "." + kv.first + "'"; return false; }
            if ((spec.flags & kKnobHasRange) && (cmp_dec(d, lo) < 0 || cmp_dec(d, hi) > 0)) {
                err = "weight " + kv.second.s + " out of range for '" + key0 + "." + kv.first + "'";
                return false;
            }
            if (d.has_exp || !fits_parse_fxl(kv.second.s)) kv.second.s = dec_to_plain_text(d);
        }
        break;
    }
    case KnobType::BiomeSet:
        if (v.type == json::Value::Str && v.s == "all") break;
        if (v.type != json::Value::Arr) { err = "invalid biome_set for '" + key0 + "'"; return false; }
        for (auto& x : v.a) {
            if (x.type != json::Value::Str || !has_biome(x.s)) {
                err = "invalid biome '" + (x.type == json::Value::Str ? x.s : json::canonical(x)) + "' for '" + key0 + "'";
                return false;
            }
        }
        break;
    case KnobType::Seed:
        if (v.type != json::Value::Str || !is_valid_seed_str(v.s)) {
            err = "invalid seed value for '" + key0 + "'";
            return false;
        }
        break;
    }

    values_[idx] = std::move(v);
    return true;
}

bool Knobs::load_resolved(const std::string& schema_path, const std::string& text, std::string& err) {
    if (!load_schema(schema_path, err)) return false;
    preset_id = "save";
    size_t pos = 0;
    while (pos < text.size()) {
        size_t nl = text.find((char)10, pos);
        if (nl == std::string::npos) nl = text.size();
        std::string line = text.substr(pos, nl - pos);
        pos = nl + 1;
        size_t eq = line.find('=');
        if (eq == std::string::npos) continue;
        json::Value v; std::string e2;
        if (!json::parse(line.substr(eq + 1), v, e2)) { err = "bad knob line: " + line; return false; }
        if (!assign(line.substr(0, eq), v, err, false, true)) return false;
    }
    return true;
}

bool Knobs::load_schema(const std::string& schema_path, std::string& err) {
    json::Value schema;
    if (!load_json(schema_path, schema, err)) return false;
    data_dir_ = dir_of(schema_path) + "/..";
    const json::Value* knobs = schema.get("knobs");
    if (!knobs || knobs->type != json::Value::Arr) { err = "schema has no knobs[]"; return false; }
    values_.assign(kKnobCount, json::Value());
    enum_values_.assign(kKnobCount, json::Value());
    staged_default_.assign(kKnobCount, std::string());
    // The generated ids & validation tables must describe this schema exactly.
    std::string lines;
    u32 n = 0;
    for (auto& k : knobs->a) {
        const json::Value* key = k.get("key");
        const json::Value* type = k.get("type");
        const json::Value* scope = k.get("scope");
        if (!key || !type) { err = "schema knob without key/type"; return false; }
        std::string line = key->s + ":" + type->s + ":" + (scope ? scope->s : std::string("world"));
        if (const json::Value* rng = k.get("range")) {
            if (rng->type != json::Value::Arr || rng->a.size() != 2) { err = "schema knob bad range: " + key->s; return false; }
            Dec d0, d1;
            if (!parse_dec(rng->a[0].s, true, d0) || !parse_dec(rng->a[1].s, true, d1)) { err = "schema knob bad range number: " + key->s; return false; }
            line += "|r=" + dec_fp(d0) + "," + dec_fp(d1);
        }
        if (type->s == "biome_set") {
            line += "|o=*";
        } else if (type->s == "weights") {
            if (const json::Value* dom = k.get("domain")) {
                if (dom->type == json::Value::Str && dom->s == "biome_registry") line += "|o=*";
                else if (dom->type == json::Value::Arr && !dom->a.empty()) {
                    line += "|o=";
                    for (size_t j = 0; j < dom->a.size(); ++j) { if (j) line += ','; line += dom->a[j].s; }
                }
            }
        } else if (type->s == "enum" || type->s == "set") {
            std::vector<std::string> unavail;
            if (const json::Value* ua = k.get("unavailable"))
                if (ua->type == json::Value::Arr)
                    for (auto& x : ua->a) if (x.type == json::Value::Str) unavail.push_back(x.s);
            if (const json::Value* op = k.get("options")) {
                if (op->type == json::Value::Arr) {
                    std::string ol;
                    for (auto& x : op->a) {
                        if (x.type != json::Value::Str) continue;
                        if (std::find(unavail.begin(), unavail.end(), x.s) != unavail.end()) continue;
                        if (!ol.empty()) ol += ',';
                        ol += x.s;
                    }
                    if (!ol.empty()) line += "|o=" + ol;
                }
            }
        }
        if (const json::Value* dv = k.get("divides")) {
            i64 v = 0; if (dv->type == json::Value::Num && parse_json_int(dv->s, v)) line += "|d=" + std::to_string(v);
        }
        if (const json::Value* mu = k.get("multiple_of")) {
            i64 v = 0; if (mu->type == json::Value::Num && parse_json_int(mu->s, v)) line += "|m=" + std::to_string(v);
        }
        if (n) lines += (char)10;
        lines += line;
        KnobId id;
        if (!find(key->s, id) || (u32)id != n) { err = "knob_ids.h is stale for schema knob '" + key->s + "' (run chronicle/tools/gen_knob_ids.py)"; return false; }
        if (const json::Value* def = k.get("default")) values_[n] = *def;
        if (const json::Value* st = k.get("staged"))
            if (st->type == json::Value::Bool && st->b) staged_default_[n] = json::canonical(values_[n]);
        if (const json::Value* vals = k.get("values")) if (vals->type == json::Value::Obj) enum_values_[n] = *vals;
        ++n;
    }
    if (n != kKnobCount || fnv1a64(lines) != kKnobSchemaFingerprint) { err = "knob_ids.h fingerprint differs from the schema (run chronicle/tools/gen_knob_ids.py)"; return false; }
    aliases_.clear();
    if (const json::Value* al = schema.get("requested_aliases"))
        for (auto& kv : al->o) if (kv.second.type == json::Value::Str) aliases_.push_back({kv.first, kv.second.s});
    biome_ids_.clear();
    json::Value bidx; std::string berr;
    if (load_json(dir_of(schema_path) + "/../biomes/_index.json", bidx, berr)) {
        if (const json::Value* list = bidx.get("biomes"))
            for (auto& e : list->a)
                if (const json::Value* bid = e.get("id")) if (bid->type == json::Value::Str) biome_ids_.push_back(bid->s);
        std::sort(biome_ids_.begin(), biome_ids_.end());
    }
    return true;
}

bool Knobs::load(const std::string& schema_path, const std::string& preset_path,
                 const std::vector<std::pair<std::string, std::string>>& sets, std::string& err) {
    if (!load_schema(schema_path, err)) return false;
    // Preset chain: follow `inherits` (preset id, same folder), then apply root first.
    std::vector<json::Value> chain;
    std::string path = preset_path;
    for (int depth = 0; !path.empty(); ++depth) {
        if (depth > 4) { err = "preset chain deeper than 4"; return false; }
        json::Value p;
        if (!load_json(path, p, err)) return false;
        const json::Value* inh = p.get("inherits");
        const json::Value* pre = p.get("preset");          // a saved Custom record (format realm-config)
        chain.push_back(p);
        if (inh && inh->type == json::Value::Str) path = dir_of(path) + "/" + inh->s + ".json";
        else if (pre && pre->type == json::Value::Str) path = dir_of(path) + "/../presets/" + pre->s + ".json";
        else path = "";
    }
    if (const json::Value* id = chain.front().get("id")) preset_id = id->s;
    else if (const json::Value* pre = chain.front().get("preset")) preset_id = "custom(" + pre->s + ")";
    for (auto it = chain.rbegin(); it != chain.rend(); ++it) {
        bool is_preset = it->get("id") != nullptr && it->get("preset") == nullptr;
        if (const json::Value* ov = it->get("overrides")) {
            if (ov->type != json::Value::Obj) { err = "overrides must be an object"; return false; }
            for (auto& kv : ov->o) if (!assign(kv.first, kv.second, err, is_preset)) return false;
        }
    }
    for (auto& s : sets) {
        json::Value arr, v; std::string e2;
        if (json::parse("[" + s.second + "]", arr, e2) && arr.type == json::Value::Arr && arr.a.size() == 1) {
            v = std::move(arr.a[0]);
        } else {
            v = json::Value(); v.type = json::Value::Str; v.s = s.second;
        }
        if (!assign(s.first, v, err)) return false;
    }
    return true;
}

void Knobs::note_missing(const std::string& k) const {
    if (std::find(missing_.begin(), missing_.end(), k) == missing_.end()) missing_.push_back(k);
}

fx Knobs::fixed(KnobId id, fx fallback) const {
    const json::Value& v = values_[(u16)id];
    bool ok = false;
    if (v.type == json::Value::Num) { fx r = parse_decimal_fx(v.s, ok); if (ok) return r; note_missing(std::string(knob_key(id)) + " (unparsable, default used)"); return fallback; }
    if (v.type == json::Value::Bool) return v.b ? FX_ONE : 0;
    if (v.type == json::Value::Str)
        if (const json::Value* ev = enum_values(id))
            if (const json::Value* x = ev->get(v.s)) { fx r = parse_decimal_fx(x->s, ok); if (ok) return r; }
    return fallback;
}
std::string Knobs::option(KnobId id, const std::string& fallback) const {
    const json::Value& v = values_[(u16)id];
    return v.type == json::Value::Str ? v.s : fallback;
}
void Knobs::int_range(KnobId id, i32& lo, i32& hi, i32 dlo, i32 dhi) const {
    lo = dlo; hi = dhi;
    const json::Value& v = values_[(u16)id];
    bool ok0 = false, ok1 = false;
    i32 a = dlo, b = dhi;
    if (v.type == json::Value::Arr && v.a.size() == 2) {
        a = fx_floor(parse_decimal_fx(v.a[0].s, ok0)); b = fx_floor(parse_decimal_fx(v.a[1].s, ok1));
    } else if (v.type == json::Value::Num) { a = b = fx_floor(parse_decimal_fx(v.s, ok0)); ok1 = ok0; }
    if (!ok0 || !ok1) { note_missing(std::string(knob_key(id)) + " (unparsable, default used)"); return; }   // never silently 0
    lo = a; hi = b < a ? a : b;
}
bool Knobs::set_contains(KnobId id, const std::string& item, bool fallback) const {
    const json::Value& v = values_[(u16)id];
    if (v.type != json::Value::Arr) return fallback;
    for (auto& x : v.a) if (x.s == item) return true;
    return false;
}
std::string Knobs::canonical_text() const {
    std::string out;
    for (u32 i = 0; i < kKnobCount; ++i) {
        u16 id = kKnobByKey[i];
        if (kKnobScope[id] != KnobScope::World) continue;          // player/machine knobs never enter KNOB (§13.1)
        std::string v = json::canonical(values_[id]);
        if (!staged_default_[id].empty() && v == staged_default_[id]) continue;   // staged knob at its default
        out += kKnobKey[id]; out += '='; out += v; out += '\n';
    }
    return out;
}
} // namespace chr
