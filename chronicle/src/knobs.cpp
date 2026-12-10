#include "knobs.h"
#include <algorithm>

namespace chr {
fx parse_decimal_fx(const std::string& text, bool& ok) {
    ok = false;
    size_t i = 0; bool neg = false;
    if (i < text.size() && (text[i] == '-' || text[i] == '+')) { neg = text[i] == '-'; ++i; }
    u64 digits = 0; int frac = 0; bool dot = false, any = false;
    for (; i < text.size(); ++i) {
        char c = text[i];
        if (c == '.') { if (dot) return 0; dot = true; continue; }
        if (c < '0' || c > '9') return 0;                  // exponents are not used in config files
        any = true;
        if (digits > 100000000000000ull) return 0;         // too many digits for this parser
        digits = digits * 10 + (u64)(c - '0');
        if (dot) ++frac;
    }
    if (!any) return 0;
    i128 num = (i128)digits * 65536, den = 1;
    for (int k = 0; k < frac; ++k) den *= 10;
    i128 q = num / den, r = num % den;                     // round half to even
    if (r * 2 > den || (r * 2 == den && (q & 1))) ++q;
    if (neg) q = -q;
    ok = true;
    return q > (i128)FX_MAX ? FX_MAX : (q < (i128)FX_MIN ? FX_MIN : (fx)q);
}

namespace {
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
} // namespace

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
        values_[line.substr(0, eq)] = v;
    }
    return true;
}

bool Knobs::load_schema(const std::string& schema_path, std::string& err) {
    json::Value schema;
    if (!load_json(schema_path, schema, err)) return false;
    const json::Value* knobs = schema.get("knobs");
    if (!knobs || knobs->type != json::Value::Arr) { err = "schema has no knobs[]"; return false; }
    for (auto& k : knobs->a) {
        const json::Value* key = k.get("key");
        const json::Value* def = k.get("default");
        if (!key || !def) continue;
        values_[key->s] = *def;
        if (const json::Value* vals = k.get("values")) if (vals->type == json::Value::Obj) enum_values_[key->s] = *vals;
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
    for (auto it = chain.rbegin(); it != chain.rend(); ++it)
        if (const json::Value* ov = it->get("overrides"))
            for (auto& kv : ov->o) values_[kv.first] = kv.second;
    for (auto& s : sets) {
        json::Value v; std::string e2;
        if (!json::parse(s.second, v, e2)) { v = json::Value(); v.type = json::Value::Str; v.s = s.second; }
        values_[s.first] = v;
    }
    return true;
}

void Knobs::note_missing(const std::string& k) const {
    if (std::find(missing_.begin(), missing_.end(), k) == missing_.end()) missing_.push_back(k);
}

fx Knobs::fixed(const std::string& key, fx fallback) const {
    auto it = values_.find(key);
    if (it == values_.end()) { note_missing(key); return fallback; }
    const json::Value& v = it->second;
    bool ok = false;
    if (v.type == json::Value::Num) { fx r = parse_decimal_fx(v.s, ok); return ok ? r : fallback; }
    if (v.type == json::Value::Bool) return v.b ? FX_ONE : 0;
    if (v.type == json::Value::Str) {
        auto ev = enum_values_.find(key);
        if (ev != enum_values_.end())
            if (const json::Value* x = ev->second.get(v.s)) { fx r = parse_decimal_fx(x->s, ok); if (ok) return r; }
    }
    return fallback;
}
std::string Knobs::option(const std::string& key, const std::string& fallback) const {
    auto it = values_.find(key);
    if (it == values_.end()) { note_missing(key); return fallback; }
    return it->second.type == json::Value::Str ? it->second.s : fallback;
}
void Knobs::int_range(const std::string& key, i32& lo, i32& hi, i32 dlo, i32 dhi) const {
    lo = dlo; hi = dhi;
    auto it = values_.find(key);
    if (it == values_.end()) { note_missing(key); return; }
    const json::Value& v = it->second;
    bool ok0 = false, ok1 = false;
    i32 a = dlo, b = dhi;
    if (v.type == json::Value::Arr && v.a.size() == 2) {
        a = fx_floor(parse_decimal_fx(v.a[0].s, ok0)); b = fx_floor(parse_decimal_fx(v.a[1].s, ok1));
    } else if (v.type == json::Value::Num) { a = b = fx_floor(parse_decimal_fx(v.s, ok0)); ok1 = ok0; }
    if (!ok0 || !ok1) { note_missing(key + " (unparsable, default used)"); return; }   // never silently 0
    lo = a; hi = b < a ? a : b;
}
bool Knobs::set_contains(const std::string& key, const std::string& item, bool fallback) const {
    auto it = values_.find(key);
    if (it == values_.end()) { note_missing(key); return fallback; }
    for (auto& x : it->second.a) if (x.s == item) return true;
    return false;
}
std::string Knobs::canonical_text() const {
    std::string out;
    for (auto& kv : values_) { out += kv.first; out += '='; out += json::canonical(kv.second); out += '\n'; }
    return out;
}
} // namespace chr
