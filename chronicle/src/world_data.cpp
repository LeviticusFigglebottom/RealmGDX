// Host data loader for the v2 world generator (see world_data.h). Decimal text -> fx through parse_decimal_fx
// only (SIM_CONTRACT 3.3 crossing point 1).
#include <algorithm>
#include "world_data.h"
#include "json.h"
#include "knobs.h"
#include "knob_ids.h"

namespace chr {
namespace {
bool read_json(const std::string& path, json::Value& v, std::string& err) {
    std::string text;
    if (!json::read_file(path, text)) { err = "cannot read " + path; return false; }
    if (!json::parse(text, v, err)) { err = path + ": " + err; return false; }
    return true;
}
fx num(const json::Value* v, fx fallback) {
    if (!v || v->type != json::Value::Num) return fallback;
    bool ok = true; fx r = parse_decimal_fx(v->s, ok);
    return ok ? r : fallback;
}
void range(const json::Value* v, fx& lo, fx& hi) {
    if (!v || v->type != json::Value::Arr || v->a.size() < 2) return;
    lo = num(&v->a[0], lo); hi = num(&v->a[1], hi);
}
u8 need(const json::Value* v) {
    if (!v || v->type != json::Value::Str) return BN_ANY;
    return v->s == "required" ? BN_REQUIRED : (v->s == "prefer" ? BN_PREFER : BN_ANY);
}
u8 tier_of(const json::Value* v) {
    if (!v || v->type != json::Value::Str) return 4;
    const std::string& s = v->s;
    return s == "hamlet" ? 0 : s == "village" ? 1 : s == "town" ? 2 : s == "city" ? 3 : 4;
}
// Trees per hectare from the flora table (ops that grow a tree).
fx tree_density(const json::Value* flora) {
    fx sum = 0;
    if (!flora || flora->type != json::Value::Arr) return 0;
    static const char* trees[] = {"oak", "pine", "birch", "planned:palm", "planned:willow", "planned:mangrove",
                                  "planned:rowan", "planned:yew", "planned:juniper", "planned:baobab", "planned:fruit_tree",
                                  "planned:hawthorn", "planned:flat_crown", "planned:giant_cap"};
    for (auto& f : flora->a) {
        const json::Value* op = f.get("op");
        if (!op || op->type != json::Value::Str) continue;
        for (const char* t : trees) if (op->s == t) { sum = fx_add(sum, num(f.get("density_per_ha"), 0)); break; }
    }
    return sum;
}
// The coarse class the World tier economy keys on, from the registry's family, envelope and trees.
u8 class_of(const BiomeDef& b, fx trees) {
    if (b.family == "wetland") return BC_WETLAND;
    if (b.e_lo >= 900 || (b.family == "cold" && b.t_hi <= fx_from_int(-4))) return BC_MOUNTAIN;
    if (trees >= fx_from_int(15) || b.family == "tropical") return BC_FOREST;
    if (b.family == "highland" || b.e_lo >= 300) return BC_UPLAND;
    return BC_MEADOW;
}
} // namespace

bool load_world_data(WorldData& d, const std::string& data_dir, const Knobs& k, std::string& err) {
    d = WorldData();
    json::Value idx;
    if (!read_json(data_dir + "/biomes/_index.json", idx, err)) return false;
    const json::Value* list = idx.get("biomes");
    if (!list || list->type != json::Value::Arr) { err = "biomes/_index.json has no biomes[]"; return false; }
    {
        static const char* kGov[5] = {"monarchy", "council", "theocracy", "free_city", "chiefdom"};
        const json::Value& gm = k.raw(KnobId::politics_government_mix);
        for (int g = 0; g < 5; ++g) {
            const json::Value* v = gm.type == json::Value::Obj ? gm.get(kGov[g]) : nullptr;
            d.gov_w[g] = fx_max(0, num(v, g == 0 ? FX_ONE : 0));
        }
    }
    {   // Settlement kinds and the structure type registry (v2 site plans; a missing file is an error under v2).
        json::Value sj;
        if (!read_json(data_dir + "/structures/settlements.json", sj, err)) return false;
        const json::Value* kinds = sj.get("kinds");
        if (!kinds || kinds->type != json::Value::Obj) { err = "structures/settlements.json has no kinds{}"; return false; }
        auto strs = [](const json::Value* v, std::vector<std::string>& out) {
            if (v && v->type == json::Value::Arr) for (auto& e : v->a) if (e.type == json::Value::Str) out.push_back(e.s);
        };
        for (auto& kv : kinds->o) {
            KindDef kd; kd.id = kv.first;
            const json::Value& v = kv.second;
            if (const json::Value* t = v.get("tier")) if (t->type == json::Value::Arr && t->a.size() >= 2) { kd.tier_lo = tier_of(&t->a[0]); kd.tier_hi = tier_of(&t->a[1]); }
            strs(v.get("required"), kd.required); strs(v.get("typical"), kd.typical); strs(v.get("optional"), kd.optional);
            strs(v.get("districts"), kd.districts);
            if (const json::Value* l = v.get("layout")) if (l->type == json::Value::Obj)
                for (auto& lw : l->o) kd.layout.push_back({lw.first, (u32)std::max<i64>(0, fx_floor(num(&lw.second, 0)))});
            if (const json::Value* wl = v.get("walls")) if (wl->type == json::Value::Str) kd.walls = wl->s;
            if (const json::Value* hh = v.get("households")) if (hh->type == json::Value::Arr && hh->a.size() >= 2) {
                kd.hh_lo = (u32)std::max<i64>(0, fx_floor(num(&hh->a[0], 0))); kd.hh_hi = (u32)std::max<i64>(0, fx_floor(num(&hh->a[1], 0)));
            }
            d.kinds.push_back(kd);
        }
        json::Value tj;
        if (!read_json(data_dir + "/themes/fantasy/structures/types.json", tj, err)) return false;
        if (const json::Value* ty = tj.get("types")) if (ty->type == json::Value::Obj) for (auto& kv : ty->o) d.structure_types.push_back(kv.first);
        std::sort(d.structure_types.begin(), d.structure_types.end());
    }
    const json::Value& weights = k.raw(KnobId::biomes_weights);
    for (auto& e : list->a) {
        const json::Value* id = e.get("id");
        if (!id || id->type != json::Value::Str) continue;
        const json::Value* ov = e.get("overlay");
        if (ov && ov->type == json::Value::Bool && ov->b) continue;
        const json::Value* layer = e.get("layer");
        if (layer && layer->type == json::Value::Str && layer->s != "surface") continue;
        if (!k.set_contains(KnobId::biomes_enabled, id->s, true)) continue;
        json::Value b;
        if (!read_json(data_dir + "/biomes/" + id->s + ".json", b, err)) return false;
        const json::Value* pl = b.get("placement");
        if (!pl) continue;
        BiomeDef def;
        def.id = id->s;
        if (const json::Value* f = b.get("family")) if (f->type == json::Value::Str) def.family = f->s;
        def.t_lo = fx_from_int(-50); def.t_hi = fx_from_int(50);
        range(pl->get("temperature_c"), def.t_lo, def.t_hi);
        range(pl->get("rainfall"), def.r_lo, def.r_hi);
        fx elo = fx_from_int(-1000), ehi = fx_from_int(9000);
        range(pl->get("elevation_m"), elo, ehi);
        def.e_lo = fx_floor(elo); def.e_hi = fx_floor(ehi);
        def.coast = need(pl->get("coast")); def.river = need(pl->get("river"));
        def.min_patch_km2 = num(pl->get("min_patch_km2"), FX_ONE / 2);
        def.slope_max = num(pl->get("slope_max"), fx_from_int(3));
        fx w = num(b.get("default_weight"), FX_ONE);
        if (weights.type == json::Value::Obj) if (const json::Value* kw = weights.get(def.id)) w = fx_mul(w, num(kw, FX_ONE));
        def.weight = w;
        def.hab = num(b.get("habitability"), FX_ONE / 2);
        if (const json::Value* st = b.get("settlement")) def.max_tier = tier_of(st->get("max_tier"));
        def.cls = class_of(def, tree_density(b.get("flora")));
        if (def.weight > 0) d.biomes.push_back(def);
    }
    std::sort(d.biomes.begin(), d.biomes.end(), [](const BiomeDef& a, const BiomeDef& b) { return a.id < b.id; });
    if (d.biomes.empty()) { err = "no enabled surface biome in " + data_dir + "/biomes"; return false; }
    {   // People cultures (optional: without data/cultures the v2 world seeds cultures the classic way).
        json::Value ci;
        std::string cerr;
        const json::Value* cl = read_json(data_dir + "/cultures/_index.json", ci, cerr) ? ci.get("cultures") : nullptr;
        if (cl && cl->type == json::Value::Arr) {
            std::vector<std::string> all;
            for (auto& e : cl->a) if (const json::Value* id = e.get("id")) if (id->type == json::Value::Str) all.push_back(id->s);
            std::sort(all.begin(), all.end());
            const json::Value& cw = k.raw(KnobId::culture_weights);
            for (auto& e : cl->a) {
                const json::Value* id = e.get("id");
                const json::Value* kind = e.get("kind");
                if (!id || id->type != json::Value::Str || !kind || kind->type != json::Value::Str || kind->s != "people") continue;
                if (!k.set_contains(KnobId::culture_enabled, id->s, true)) continue;
                json::Value c;
                if (!read_json(data_dir + "/cultures/" + id->s + ".json", c, cerr)) continue;
                CultureDef cd;
                cd.id = id->s;
                cd.index = (u16)(std::lower_bound(all.begin(), all.end(), cd.id) - all.begin());
                const json::Value* sd = c.get("seeding");
                fx wgt = num(sd ? sd->get("default_weight") : nullptr, num(e.get("default_weight"), FX_ONE));
                if (cw.type == json::Value::Obj) if (const json::Value* kw = cw.get(cd.id)) wgt = fx_mul(wgt, num(kw, FX_ONE));
                cd.weight = wgt;
                if (sd) {
                    if (const json::Value* h = sd->get("homeland_biomes")) if (h->type == json::Value::Obj)
                        for (auto& kv : h->o) cd.homeland.push_back({kv.first, num(&kv.second, 0)});
                    if (const json::Value* t = sd->get("tolerated_families")) if (t->type == json::Value::Obj)
                        for (auto& kv : t->o) cd.tolerated.push_back({kv.first, num(&kv.second, 0)});
                    if (const json::Value* a = sd->get("avoid_families")) if (a->type == json::Value::Arr)
                        for (auto& v : a->a) if (v.type == json::Value::Str) cd.avoid.push_back(v.s);
                }
                const json::Value* tm = c.get("trait_means");
                if (!tm) tm = e.get("trait_means");
                if (tm && tm->type == json::Value::Arr)
                    for (size_t t = 0; t < 8 && t < tm->a.size(); ++t) cd.means[t] = (i8)std::clamp<i32>(fx_round(num(&tm->a[t], 0)), -100, 100);
                if (cd.weight > 0) d.cultures.push_back(cd);
            }
            std::sort(d.cultures.begin(), d.cultures.end(), [](const CultureDef& a, const CultureDef& b) { return a.id < b.id; });
        }
    }
    d.loaded = true;
    return true;
}
} // namespace chr
