#include "rules.h"
#include <algorithm>
#include <cstdio>
#include <map>
#include "json.h"
#include "knobs.h"

namespace chr {
namespace {
using json::Value;

// Decimal text -> Q47.16, round half to even (the fx parser's rule, wider range).
bool parse_fxl(const std::string& text, fxl& out) {
    size_t i = 0; bool neg = false;
    if (i < text.size() && (text[i] == '-' || text[i] == '+')) { neg = text[i] == '-'; ++i; }
    i128 digits = 0; int frac = 0; bool dot = false, any = false;
    for (; i < text.size(); ++i) {
        char c = text[i];
        if (c == '.') { if (dot) return false; dot = true; continue; }
        if (c < '0' || c > '9') return false;
        any = true;
        if (digits > (i128)1000000000000000000ll) return false;
        digits = digits * 10 + (c - '0');
        if (dot) ++frac;
    }
    if (!any) return false;
    i128 num = digits * 65536, den = 1;
    for (int k = 0; k < frac; ++k) den *= 10;
    i128 q = num / den, r = num % den;
    if (r * 2 > den || (r * 2 == den && (q & 1))) ++q;
    out = sat64(neg ? -q : q);
    return true;
}
std::string fxl_text(fxl v) {                      // 4 decimals, truncated toward zero
    bool neg = v < 0; u64 a = (u64)(neg ? -v : v);
    u64 ip = a >> 16, fp = ((a & 0xFFFF) * 10000) >> 16;
    char b[48];
    std::snprintf(b, sizeof b, "%s%llu.%04llu", neg ? "-" : "", (unsigned long long)ip, (unsigned long long)fp);
    std::string s = b;
    while (s.back() == '0') s.pop_back();
    if (s.back() == '.') s += '0';
    return s;
}
fxl fxl_sqrt(fxl a) { return a <= 0 ? 0 : (fxl)isqrt_u64((u64)a << 16); }

struct V {
    enum T { None, Num, Bool, Str, List } t = None;
    fxl n = 0; bool b = false; std::string s; std::vector<std::string> l;
};
V from_json(const Value& j) {
    V v;
    switch (j.type) {
    case Value::Num: v.t = V::Num; if (!parse_fxl(j.s, v.n)) v.t = V::None; break;
    case Value::Bool: v.t = V::Bool; v.b = j.b; break;
    case Value::Str: v.t = V::Str; v.s = j.s; break;
    case Value::Arr: v.t = V::List; for (auto& x : j.a) v.l.push_back(x.s); break;
    default: break;
    }
    return v;
}

struct Biome { std::string id; bool overlay = false, surface = true; fxl hab = 0, weight = FX_ONE; fxl t0 = 0, t1 = 0, r0 = 0, r1 = 0; std::vector<std::string> hosts; };

std::string dir_of(const std::string& p) {
    size_t k = p.find_last_of("/\\");
    return k == std::string::npos ? std::string(".") : p.substr(0, k);
}
bool load_json(const std::string& path, Value& v, std::string& err) {
    std::string text;
    if (!json::read_file(path, text)) { err = "cannot read " + path; return false; }
    if (!json::parse(text, v, err)) { err = path + ": " + err; return false; }
    return true;
}
fxl num_of(const Value* v, fxl dflt) { fxl x; return v && v->type == Value::Num && parse_fxl(v->s, x) ? x : dflt; }

class Eval {
public:
    Eval(Knobs& k, const Value& schema, const std::vector<Biome>& biomes) : k_(k), biomes_(biomes) {
        if (const Value* ks = schema.get("knobs"))
            for (auto& kn : ks->a) {
                const Value* key = kn.get("key"); const Value* ty = kn.get("type");
                if (key && ty) types_[key->s] = ty->s;
                if (key) if (const Value* vals = kn.get("values")) values_[key->s] = *vals;
            }
    }
    std::vector<std::pair<std::string, fxl>> derived_log;

    // A key names a knob, an int_range end or a $derived value; anything else is a literal.
    bool is_key(const std::string& s) const {
        if (s.empty()) return false;
        if (s[0] == '$') return true;
        if (types_.count(s)) return true;
        size_t d = s.rfind('.');
        return d != std::string::npos && (s.substr(d) == ".min" || s.substr(d) == ".max") && types_.count(s.substr(0, d)) &&
               types_.at(s.substr(0, d)) == "int_range";
    }
    V lookup(const std::string& key) {
        if (key[0] == '$') { V v; v.t = V::Num; v.n = derived(key); return v; }
        size_t d = key.rfind('.');
        if (!types_.count(key) && d != std::string::npos) {           // int_range end
            const Value* r = k_.raw_by_key(key.substr(0, d));
            V v; v.t = V::Num;
            if (r && r->type == Value::Arr && r->a.size() == 2) v.n = num_of(&r->a[key.substr(d) == ".min" ? 0 : 1], 0);
            else if (r && r->type == Value::Num) v.n = num_of(r, 0);
            return v;
        }
        const Value* r = k_.raw_by_key(key);
        return r ? from_json(*r) : V();
    }
    // Numeric meaning of an enum/number knob (enum options map through the schema's values{}).
    fxl number(const std::string& key) {
        const Value* r = k_.raw_by_key(key);
        if (!r) return 0;
        if (r->type == Value::Num) return num_of(r, 0);
        if (r->type == Value::Bool) return r->b ? FX_ONE : 0;
        if (r->type == Value::Str) { auto it = values_.find(key); if (it != values_.end()) return num_of(it->second.get(r->s), 0); }
        return 0;
    }
    bool enabled(const std::string& id) const {
        const Value* e = k_.raw_by_key("biomes.enabled");
        if (!e || (e->type == Value::Str && e->s == "all")) return true;
        if (e->type != Value::Arr) return true;
        for (auto& x : e->a) if (x.s == id) return true;
        return false;
    }
    fxl weight(const std::string& id) const {
        const Value* w = k_.raw_by_key("biomes.weights");
        if (w && w->type == Value::Obj) if (const Value* x = w->get(id)) return num_of(x, FX_ONE);
        return FX_ONE;
    }
    fxl derived(const std::string& key) {
        auto it = cache_.find(key);
        if (it != cache_.end()) return it->second;
        fxl v = 0;
        if (key == "$world.edge_km") {
            const Value* s = k_.raw_by_key("world.size");
            v = s && s->type == Value::Str && s->s == "custom" ? number("world.size_km") : number("world.size");
        } else if (key == "$world.area_km2") {
            fxl e = derived("$world.edge_km");
            v = fxl_mul(fxl_mul(e, e), number("world.aspect"));
        } else if (key == "$settlements.expected") {
            v = fxl_mul(fxl_mul(derived("$world.area_km2"), FXR(5, 2)), number("settlement.density"));
            v = fxl_mul(v, fxl_add(fxl_from_int(1) - number("world.wilderness_share"), FXR(35, 100)));
        } else if (key == "$biomes.enabled_surface_count") {
            for (auto& b : biomes_) if (enabled(b.id) && b.surface && !b.overlay) v += FX_ONE;
        } else if (key == "$biomes.max_habitability") {
            for (auto& b : biomes_) if (enabled(b.id)) v = std::max(v, b.hab);
        } else if (key == "$biomes.weight_sum") {
            for (auto& b : biomes_) if (enabled(b.id) && !b.overlay) v += fxl_mul(b.weight, weight(b.id));
        } else if (key == "$biomes.overlays_without_host") {
            bool any_base = false;
            for (auto& b : biomes_) if (enabled(b.id) && !b.overlay) any_base = true;
            for (auto& b : biomes_) {
                if (!enabled(b.id) || !b.overlay) continue;
                bool host = false;
                for (auto& h : b.hosts) {
                    if (h == "*") { if (any_base) host = true; continue; }
                    for (auto& x : biomes_) if (x.id == h && enabled(x.id) && !x.overlay) host = true;
                }
                if (!host) v += FX_ONE;
            }
        } else if (key == "$biomes.area_cap") {
            fxl ps = number("biomes.patch_scale_km");
            fxl den = fxl_mul(fxl_mul(ps, ps), FXR(3, 2));
            v = den > 0 ? fxl_from_int(fxl_floor(fxl_div(derived("$world.area_km2"), den))) : 0;
        } else if (key == "$biomes.climate_coverage") {
            // Provisional definition (CONFIG_SCHEMA §7 states it in prose only): the world's climate box
            // is temperature = world.climate +- 12 C x climate_spread and rainfall = 0.5 x world.rainfall
            // +- 0.3 x climate_spread (floored at 0); coverage = share of a 32 x 32 grid of cell centres
            // inside >= 1 enabled, non-overlay surface envelope (temperature_c and rainfall, inclusive).
            fxl sp = number("world.climate_spread");
            fxl tm = number("world.climate"), rc = fxl_mul(FXR(1, 2), number("world.rainfall"));
            fxl t0 = tm - fxl_mul(fxl_from_int(12), sp), t1 = tm + fxl_mul(fxl_from_int(12), sp);
            fxl r0 = std::max<fxl>(0, rc - fxl_mul(FXR(3, 10), sp)), r1 = rc + fxl_mul(FXR(3, 10), sp);
            i64 inside = 0;
            for (i64 i = 0; i < 32; ++i)
                for (i64 j = 0; j < 32; ++j) {
                    fxl t = t0 + (t1 - t0) * (2 * i + 1) / 64, r = r0 + (r1 - r0) * (2 * j + 1) / 64;
                    for (auto& b : biomes_)
                        if (enabled(b.id) && b.surface && !b.overlay && t >= b.t0 && t <= b.t1 && r >= b.r0 && r <= b.r1) { ++inside; break; }
                }
            v = inside * FX_ONE / 1024;
        }
        cache_[key] = v;
        derived_log.push_back({key, v});
        return v;
    }
    // Leaf comparison.
    bool leaf(const Value& c) {
        const Value* kk = c.get("k"); const Value* op = c.get("op"); const Value* vv = c.get("v");
        if (!kk || !op || !vv) return false;
        V a = lookup(kk->s);
        V b = (vv->type == Value::Str && is_key(vv->s)) ? lookup(vv->s) : from_json(*vv);
        const std::string& o = op->s;
        if (o == "in") { if (b.t != V::List) return false; return std::find(b.l.begin(), b.l.end(), a.t == V::Str ? a.s : std::string()) != b.l.end(); }
        if (o == "contains") {
            if (a.t != V::List) return false;
            std::string x = b.t == V::Str ? b.s : std::string();
            return std::find(a.l.begin(), a.l.end(), x) != a.l.end();
        }
        if (a.t == V::Num && b.t == V::Num) {
            if (o == "==") return a.n == b.n;
            if (o == "!=") return a.n != b.n;
            if (o == "<") return a.n < b.n;
            if (o == "<=") return a.n <= b.n;
            if (o == ">") return a.n > b.n;
            if (o == ">=") return a.n >= b.n;
            return false;
        }
        bool eq = a.t == b.t && ((a.t == V::Bool && a.b == b.b) || (a.t == V::Str && a.s == b.s) || (a.t == V::List && a.l == b.l));
        if (o == "==") return eq;
        if (o == "!=") return !eq;
        return false;                                                  // ordering on non-numbers never holds
    }
    bool cond(const Value& c) {
        if (const Value* all = c.get("all")) { for (auto& x : all->a) if (!cond(x)) return false; return true; }
        if (const Value* any = c.get("any")) { for (auto& x : any->a) if (cond(x)) return true; return false; }
        if (const Value* no = c.get("not")) return !cond(*no);
        return leaf(c);
    }
    std::string value_text(const Value& v) {
        if (v.type == Value::Num) return v.s;
        if (v.type == Value::Bool) return v.b ? "true" : "false";
        if (v.type == Value::Str) return "\"" + v.s + "\"";
        return json::canonical(v);
    }
    Knobs& k_;
private:
    const std::vector<Biome>& biomes_;
    std::map<std::string, std::string> types_;
    std::map<std::string, Value> values_;
    std::map<std::string, fxl> cache_;
};
} // namespace

bool evaluate_rules(Knobs& k, const std::string& schema_path, bool apply_adjust, RuleReport& out, std::string& err) {
    Value schema;
    if (!load_json(schema_path, schema, err)) return false;
    std::string bdir = dir_of(schema_path) + "/../biomes";
    Value index;
    if (!load_json(bdir + "/_index.json", index, err)) return false;
    std::vector<Biome> biomes;
    if (const Value* list = index.get("biomes"))
        for (auto& e : list->a) {
            Biome b;
            const Value* id = e.get("id");
            if (!id) continue;
            b.id = id->s;
            if (const Value* o = e.get("overlay")) b.overlay = o->type == Value::Bool && o->b;
            if (const Value* l = e.get("layer")) b.surface = l->s == "surface";
            Value bj;
            if (!load_json(bdir + "/" + b.id + ".json", bj, err)) return false;
            b.hab = num_of(bj.get("habitability"), 0);
            b.weight = num_of(bj.get("default_weight"), FX_ONE);
            if (const Value* pl = bj.get("placement")) {
                if (const Value* t = pl->get("temperature_c")) if (t->a.size() == 2) { b.t0 = num_of(&t->a[0], 0); b.t1 = num_of(&t->a[1], 0); }
                if (const Value* r = pl->get("rainfall")) if (r->a.size() == 2) { b.r0 = num_of(&r->a[0], 0); b.r1 = num_of(&r->a[1], 0); }
                if (const Value* ov = pl->get("overlay")) if (ov->type == Value::Obj) {
                    b.overlay = true;
                    if (const Value* h = ov->get("hosts")) for (auto& x : h->a) b.hosts.push_back(x.s);
                }
            }
            biomes.push_back(b);
        }
    std::sort(biomes.begin(), biomes.end(), [](const Biome& a, const Biome& b) { return a.id < b.id; });
    Eval ev(k, schema, biomes);
    const Value* rules = schema.get("rules");
    if (!rules) { err = "schema has no rules[]"; return false; }
    for (auto& r : rules->a) {
        const Value* when = r.get("when");
        if (!when || !ev.cond(*when)) continue;
        RuleHit h;
        h.id = r.get("id") ? r.get("id")->s : "?";
        h.severity = r.get("severity") ? r.get("severity")->s : "info";
        h.message = r.get("message") ? r.get("message")->s : "";
        const Value* au = r.get("auto");
        if (h.severity == "adjust" && au && au->type == Value::Str && au->s == "clamp_settlement_density") {
            // Scale settlement.density so $settlements.expected == perf.max_settlements.
            fxl ex = ev.derived("$settlements.expected"), mx = ev.number("perf.max_settlements"), d = ev.number("settlement.density");
            fxl nd = ex > 0 ? fxl_div(fxl_mul(d, mx), ex) : d;
            nd = nd * 10000 / 65536 * 65536 / 10000;                     // whole 1e-4 steps, rounded down
            h.action = "auto clamp_settlement_density: settlement.density " + fxl_text(d) + " -> " + fxl_text(nd);
            if (apply_adjust) { Value nv; nv.type = Value::Num; nv.s = fxl_text(nd); k.set_raw(KnobId::settlement_density, nv); }
            else h.action += " (not applied)";
        } else if (au && au->type == Value::Str) {
            h.action = "auto " + au->s + " (advisory at severity " + h.severity + ")";
        } else if (const Value* sf = r.get("suggest_formula")) {
            if (h.id.rfind("R24", 0) == 0) {
                fxl tc = ev.number("biomes.target_count");
                fxl den = fxl_mul(tc, FXR(3, 2));
                h.action = "suggest " + sf->s + " = " + fxl_text(den > 0 ? fxl_sqrt(fxl_div(ev.derived("$world.area_km2"), den)) : 0);
            } else h.action = "suggest " + sf->s;
        } else if (const Value* sg = r.get("suggest")) {
            h.action = "suggest";
            bool first = true;
            for (auto& kv : sg->o) { h.action += (first ? " " : ", ") + kv.first + "=" + ev.value_text(kv.second); first = false; }
        }
        if (h.severity == "error") ++out.errors;
        else if (h.severity == "warn") ++out.warnings;
        else if (h.severity == "adjust") ++out.adjusts;
        else ++out.infos;
        out.hits.push_back(h);
    }
    for (const char* d : {"$world.edge_km", "$world.area_km2", "$settlements.expected", "$biomes.enabled_surface_count",
                          "$biomes.max_habitability", "$biomes.climate_coverage", "$biomes.weight_sum",
                          "$biomes.overlays_without_host", "$biomes.area_cap"})
        ev.derived(d);
    out.derived = ev.derived_log;
    std::sort(out.derived.begin(), out.derived.end());
    return true;
}

std::string format_rule_report(const RuleReport& r) {
    std::string s;
    for (auto& h : r.hits) s += "rule " + h.id + " [" + h.severity + "] " + h.message + (h.action.empty() ? "" : "  {" + h.action + "}") + "\n";
    for (auto& d : r.derived) s += "derived " + d.first + " = " + fxl_text(d.second) + "\n";
    char b[128];
    std::snprintf(b, sizeof b, "rules: %d error, %d warn, %d adjust, %d info\n", r.errors, r.warnings, r.adjusts, r.infos);
    return s + b;
}
} // namespace chr
