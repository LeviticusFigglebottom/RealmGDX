#include <algorithm>
#include "chronicle_gd.h"
#include <cstdio>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include "knobs.h"
#include "rules.h"
#include "theme.h"
#include "sites.h"

using namespace godot;

namespace {
std::string to_std(const String& s) {
    String g = s;
    if (g.begins_with("res://") || g.begins_with("user://")) g = ProjectSettings::get_singleton()->globalize_path(g);
    CharString u = g.utf8();
    return std::string(u.get_data());
}
String S(const std::string& s) { return String::utf8(s.c_str()); }
double fxd(chr::fx v) { return v / 65536.0; }
String hex64(chr::u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return String(b); }
Color rgb(chr::u32 c) { return Color(((c >> 16) & 255) / 255.0, ((c >> 8) & 255) / 255.0, (c & 255) / 255.0); }
const chr::Event* find_event(const chr::World& w, chr::EventId id) {
    chr::u64 s = chr::id_serial(id);
    if (s >= 1 && s <= w.events.size() && w.events[s - 1].id == id) return &w.events[s - 1];
    for (auto& e : w.events) if (e.id == id) return &e;
    return nullptr;
}
} // namespace

Chronicle::Chronicle() {}
Chronicle::~Chronicle() {}

void Chronicle::set_threads(int n) {
    threads_ = n < 1 ? 1 : n;
    pool_ = std::make_unique<ThreadPool>(threads_);
    if (ch_) ch_->set_runner(pool_.get());
}

bool Chronicle::create(const String& preset_path, int64_t seed, const String& schema_path) {
    return create_with(preset_path, seed, schema_path, Dictionary());
}

bool Chronicle::create_with(const String& preset_path, int64_t seed, const String& schema_path, const Dictionary& sets) {
    if (!pool_) pool_ = std::make_unique<ThreadPool>(threads_);
    std::vector<std::pair<std::string, std::string>> kv;
    Array keys = sets.keys();
    for (int i = 0; i < keys.size(); ++i) kv.push_back({to_std(String(keys[i])), to_std(String(sets[keys[i]]))});
    chr::Knobs k;
    std::string e;
    if (!k.load(to_std(schema_path), to_std(preset_path), kv, e)) { err_ = S(e); return false; }
    // Validation rules (CONFIG_SCHEMA §7): errors block creation, "adjust" rules apply their fix (as the CLI).
    chr::RuleReport rr;
    if (!chr::evaluate_rules(k, to_std(schema_path), true, rr, e)) { err_ = S(e); return false; }
    rule_report_ = S(chr::format_rule_report(rr));
    if (rr.errors) { err_ = S("config rejected by validation rules:\n" + chr::format_rule_report(rr)); return false; }
    ch_ = std::make_unique<chr::Chronicle>(pool_.get(), 64);
    ch_->create(k, (chr::u64)seed);
    err_ = "";
    return true;
}

bool Chronicle::save_snapshot(const String& path) const { return ch_ && ch_->save(to_std(path)); }
bool Chronicle::load_snapshot(const String& path, const String& schema_path) {
    if (!pool_) pool_ = std::make_unique<ThreadPool>(threads_);
    auto c = std::make_unique<chr::Chronicle>(pool_.get(), 64);
    std::string e;
    if (!c->load(to_std(path), to_std(schema_path), e)) { err_ = S(e); return false; }
    ch_ = std::move(c);
    return true;
}

void Chronicle::run_to_tick(int64_t tick) { if (ok() && tick > ch_->world().tick) ch_->run_until((chr::Tick)tick, nullptr); }
void Chronicle::advance_days(int64_t days) { if (ok()) run_to_tick(ch_->world().tick + days * chr::TICKS_PER_DAY); }
void Chronicle::run_years(int64_t years) { if (ok()) run_to_tick(ch_->world().tick + years * chr::TICKS_PER_YEAR); }
int64_t Chronicle::get_tick() const { return ok() ? ch_->world().tick : 0; }
int64_t Chronicle::get_year() const { return ok() ? chr::year_of(ch_->world().tick) : 0; }
String Chronicle::get_date() const { return ok() ? S(theme::date(ch_->world().tick)) : String(); }
int64_t Chronicle::get_seed() const { return ok() ? (int64_t)ch_->world().R.seed : 0; }

String Chronicle::state_hash() const { return ok() ? hex64(ch_->state_hash(nullptr)) : String(); }
String Chronicle::hash_line() const {
    if (!ok()) return String();
    char b[96];
    std::snprintf(b, sizeof b, "year=%-3lld tick=%-10lld H=0x%016llx", (long long)chr::year_of(ch_->world().tick),
                  (long long)ch_->world().tick, (unsigned long long)ch_->state_hash(nullptr));
    return String(b);
}

Array Chronicle::get_realms() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (auto& f : w.factions) {
        Dictionary d;
        d["id"] = (int64_t)f.id; d["serial"] = (int64_t)chr::id_serial(f.id);
        d["name"] = S(theme::realm_name(w, f.id)); d["color"] = rgb(theme::realm_color(w, f.id));
        d["alive"] = (f.flags & chr::FF_ALIVE) != 0;
        d["settlements"] = (int64_t)f.settlements.size(); d["population"] = (int64_t)w.realm_population(f.id);
        d["cohesion"] = fxd(f.cohesion); d["legitimacy"] = fxd(f.legitimacy);
        d["admin_capacity"] = fxd(f.admin_capacity); d["admin_load"] = fxd(f.admin_load);
        d["treasury"] = (double)f.treasury / 65536.0;
        d["leader"] = (int64_t)f.leader; d["leader_name"] = S(theme::person_name(w, f.leader));
        d["heir"] = (int64_t)f.heir; d["capital"] = (int64_t)f.capital;
        d["wars"] = (int64_t)f.wars.size(); d["origin"] = (int64_t)f.origin;
        out.push_back(d);
    }
    return out;
}

Array Chronicle::get_settlements() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (auto& s : w.settlements) {
        Dictionary d;
        d["id"] = (int64_t)s.id; d["name"] = S(theme::place_name(s.name_seed));
        d["x"] = (int64_t)s.x; d["z"] = (int64_t)s.z;
        d["population"] = (int64_t)s.population; d["tier"] = (int64_t)s.tier;
        d["owner"] = (int64_t)s.owner; d["province"] = (int64_t)s.province;
        d["fire"] = s.fire_active != 0; d["ruined"] = (int64_t)s.ruined; d["famine"] = (s.flags & chr::SF_FAMINE) != 0;
        d["besieged"] = s.besieger != 0 && (w.party(s.besieger).flags & chr::PTF_ALIVE) && w.party(s.besieger).goal == s.id;
        d["food_security"] = fxd(s.food_security); d["prosperity"] = fxd(s.prosperity); d["unrest"] = fxd(s.unrest);
        d["founding_reason"] = (int64_t)s.founding_reason; d["caravans"] = (int64_t)s.caravans;
        out.push_back(d);
    }
    return out;
}

Array Chronicle::get_provinces() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (auto& p : w.provinces) {
        Dictionary d;
        d["id"] = (int64_t)p.id; d["name"] = S(theme::place_name(p.name_seed)); d["owner"] = (int64_t)p.owner;
        d["capital"] = (int64_t)p.capital; d["biome"] = S(theme::biome_name(p.biome));
        d["settlements"] = (int64_t)p.settlements.size();
        out.push_back(d);
    }
    return out;
}

Array Chronicle::get_notables(int64_t limit) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    w.each_person([&](const chr::Person& p) {
        if (!(p.flags & chr::PF_ALIVE) || (limit > 0 && out.size() >= limit)) return;
        Dictionary d;
        d["id"] = (int64_t)p.id; d["name"] = S(theme::person_name(w, p.id)); d["role"] = String(theme::role_name(p.role));
        d["liege"] = (int64_t)p.liege; d["residence"] = (int64_t)p.residence; d["age"] = (int64_t)w.age_years(p.birth_tick);
        d["promoted"] = (p.flags & chr::PF_HASHED) != 0; d["office"] = (int64_t)p.office; d["spouse"] = (int64_t)p.spouse;
        PackedInt32Array t;
        for (int i = 0; i < chr::NUM_TRAITS; ++i) t.push_back(p.traits[i]);
        d["traits"] = t;
        out.push_back(d);
    });
    return out;
}

Array Chronicle::get_parties() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (auto& p : w.parties) {
        if (!(p.flags & chr::PTF_ALIVE)) continue;
        Dictionary d;
        d["id"] = (int64_t)p.id; d["kind"] = String(p.kind == chr::PK_ARMY ? "army" : (p.kind == chr::PK_CARAVAN ? "caravan" : "warband"));
        d["owner"] = (int64_t)p.owner; d["x"] = (int64_t)p.x; d["z"] = (int64_t)p.z; d["troops"] = (int64_t)p.troops;
        d["leader"] = (int64_t)p.leader; d["moving"] = p.kind != chr::PK_CARAVAN || p.order != chr::PO_IDLE;
        out.push_back(d);
    }
    return out;
}

int64_t Chronicle::event_count() const { return ok() ? (int64_t)ch_->world().events.size() : 0; }

Array Chronicle::events_since(int64_t index, double min_importance, bool major_only) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    chr::fx mi = (chr::fx)(min_importance * 65536.0);
    for (size_t i = index < 0 ? 0 : (size_t)index; i < w.events.size(); ++i) {
        const chr::Event& e = w.events[i];
        if (major_only ? !theme::is_major(e, mi) : e.base_importance < mi) continue;
        Dictionary d;
        d["index"] = (int64_t)i; d["id"] = (int64_t)e.id; d["tick"] = (int64_t)e.tick; d["date"] = S(theme::date(e.tick));
        d["kind"] = (int64_t)e.kind; d["text"] = S(theme::describe(w, e)); d["importance"] = fxd(e.base_importance);
        d["place"] = (int64_t)e.place;
        if (e.place && chr::id_type(e.place) == chr::T_SETTLEMENT) { d["x"] = (int64_t)w.settlement(e.place).x; d["z"] = (int64_t)w.settlement(e.place).z; }
        out.push_back(d);
    }
    return out;
}

Array Chronicle::why(int64_t event_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Event* e = find_event(w, (chr::EventId)event_id);
    for (int depth = 0; e && depth < 12; ++depth) {
        out.push_back(S(theme::date(e->tick) + "  " + theme::describe(w, *e)));
        e = e->causes[0] ? find_event(w, e->causes[0]) : nullptr;
    }
    return out;
}

Dictionary Chronicle::get_summary() const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    int64_t pop = 0, alive = 0, promoted = 0, realms = 0;
    for (auto& s : w.settlements) pop += s.population;
    w.each_person([&](const chr::Person& p) { if (p.flags & chr::PF_ALIVE) { ++alive; if (p.flags & chr::PF_HASHED) ++promoted; } });
    for (auto& f : w.factions) if (f.flags & chr::FF_ALIVE) ++realms;
    d["population"] = pop; d["notables"] = alive; d["promoted"] = promoted; d["realms"] = realms;
    d["settlements"] = (int64_t)w.settlements.size(); d["events"] = (int64_t)w.events.size();
    d["year"] = (int64_t)chr::year_of(w.tick); d["tick"] = (int64_t)w.tick;
    return d;
}

Vector2i Chronicle::map_size() const { return ok() ? Vector2i(ch_->world().map.w, ch_->world().map.h) : Vector2i(); }
int64_t Chronicle::world_size_vox() const { return ok() ? ch_->world().P.world_edge_vox : 0; }
int64_t Chronicle::cell_vox() const { return ok() ? ch_->world().map.cell_vox : 0; }

PackedByteArray Chronicle::biome_raster() const {
    PackedByteArray b;
    if (!ok()) return b;
    const chr::Map& m = ch_->world().map;
    b.resize((int64_t)m.biome.size());
    for (size_t i = 0; i < m.biome.size(); ++i) b.set((int64_t)i, m.biome[i]);
    return b;
}
PackedInt32Array Chronicle::province_raster() const {
    PackedInt32Array b;
    if (!ok()) return b;
    const chr::Map& m = ch_->world().map;
    b.resize((int64_t)m.province.size());
    for (size_t i = 0; i < m.province.size(); ++i) b.set((int64_t)i, m.province[i]);
    return b;
}

Ref<Image> Chronicle::render_map(int64_t mode) const {
    if (!ok()) return Ref<Image>();
    const chr::World& w = ch_->world();
    const chr::Map& m = w.map;
    PackedByteArray px;
    px.resize((int64_t)m.w * m.h * 4);
    uint8_t* p = px.ptrw();
    auto owner_at = [&](int i) -> chr::EntityId {
        if (m.biome[(size_t)i] == chr::BC_WATER) return 0;
        // Territory follows the owner of the cell's nearest settlement (not the province owner), so a
        // realm holding towns in a split province shows its tint and border around them.
        size_t si = m.nearest[(size_t)i];
        return si < w.settlements.size() ? w.settlements[si].owner : 0;
    };
    for (int z = 0; z < m.h; ++z)
        for (int x = 0; x < m.w; ++x) {
            int i = z * m.w + x;
            chr::u32 c = theme::biome_color(m.biome[(size_t)i], m.height[(size_t)i]);
            if (mode == 0 || mode == 2) {
                chr::u32 t;
                if (mode == 0) { chr::EntityId o = owner_at(i); t = o ? theme::realm_color(w, o) : c; }
                else t = (chr::u32)(chr::mix64(m.province[(size_t)i] + 77) & 0xFFFFFF);
                if (m.biome[(size_t)i] != chr::BC_WATER) {           // 30% realm tint over the terrain
                    auto mixc = [&](int sh) { return (((c >> sh) & 255) * 70 + ((t >> sh) & 255) * 30) / 100; };
                    c = (chr::u32)(mixc(16) << 16 | mixc(8) << 8 | mixc(0));
                }
                // Borders: realm borders dark and thick, province borders faint.
                bool rb = false, pb = false;
                const int dx[4] = {1, -1, 0, 0}, dz[4] = {0, 0, 1, -1};
                for (int k = 0; k < 4; ++k) {
                    int nx = x + dx[k], nz = z + dz[k];
                    if (nx < 0 || nz < 0 || nx >= m.w || nz >= m.h) continue;
                    int j = nz * m.w + nx;
                    if (m.biome[(size_t)i] == chr::BC_WATER || m.biome[(size_t)j] == chr::BC_WATER) continue;
                    if (owner_at(i) != owner_at(j)) rb = true;
                    else if (m.province[(size_t)i] != m.province[(size_t)j]) pb = true;
                }
                if (rb) c = mode == 0 ? (theme::realm_color(w, owner_at(i)) >> 1) & 0x7F7F7F : 0x202020;
                else if (pb) { auto d = [&](int sh) { return ((c >> sh) & 255) * 80 / 100; }; c = (chr::u32)(d(16) << 16 | d(8) << 8 | d(0)); }
            }
            p[i * 4 + 0] = (uint8_t)(c >> 16); p[i * 4 + 1] = (uint8_t)(c >> 8); p[i * 4 + 2] = (uint8_t)c; p[i * 4 + 3] = 255;
        }
    return Image::create_from_data(m.w, m.h, false, Image::FORMAT_RGBA8, px);
}

bool Chronicle::nudge(int64_t target, int64_t trait, int64_t delta) {
    if (!ok() || trait < 0 || trait >= chr::NUM_TRAITS) return false;
    chr::i64 tgt = target == 0 ? -1 : target;
    chr::JournalEntry e;
    e.arrival = ch_->world().tick + 1; e.kind = chr::JK_COMMAND;
    e.payload[0] = chr::OP_NUDGE_TRAIT; e.payload[1] = tgt; e.payload[2] = trait; e.payload[3] = delta;
    ch_->submit(e);
    return true;
}

bool Chronicle::debug_ignite(int64_t settlement_id, int64_t intensity, int64_t delay_hours) {
    const chr::EntityId sid = (chr::EntityId)settlement_id;
    if (!ok() || chr::id_type(sid) != chr::T_SETTLEMENT || chr::id_hashed(sid) || chr::id_serial(sid) == 0 ||
        chr::id_index(sid) >= ch_->world().settlements.size())
        return false;                                 // a stale id is refused here (and ignored by the applier)
    chr::JournalEntry e;
    e.arrival = next_arrival(); e.kind = chr::JK_COMMAND;
    e.payload[0] = chr::OP_FIRE_IGNITE; e.payload[1] = settlement_id;
    e.payload[2] = intensity < 1 ? 1 : (intensity > 255 ? 255 : intensity);
    e.payload[3] = delay_hours < 1 ? 1 : (delay_hours > 24 ? 24 : delay_hours);
    ch_->submit(e);
    return true;
}

// ---- M3 SiteDescriptor (chronicle/src/sites.h) ----
namespace {
PackedInt32Array ints(const chr::i32* v, int n) { PackedInt32Array a; for (int i = 0; i < n; ++i) a.push_back(v[i]); return a; }
}
String Chronicle::get_site_descriptor_json(int64_t settlement_id) const {
    if (!ok()) return String();
    const chr::World& w = ch_->world();
    chr::SiteDescriptor d;
    if (!chr::site_descriptor(w, (chr::EntityId)settlement_id, d)) return String();
    chr::SiteText tx{theme::place_name(d.name_seed), theme::biome_name(d.biome)};
    return S(chr::site_descriptor_json(w, d, tx));
}
Dictionary Chronicle::get_site_descriptor(int64_t settlement_id) const {
    Dictionary out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    chr::SiteDescriptor d;
    if (!chr::site_descriptor(w, (chr::EntityId)settlement_id, d)) return out;
    out["schema"] = "realm-site-descriptor/1";
    out["settlement"] = (int64_t)d.settlement; out["site"] = (int64_t)d.site; out["tick"] = (int64_t)d.tick;
    out["year"] = (int64_t)chr::year_of(d.tick);
    out["name"] = S(theme::place_name(d.name_seed)); out["name_seed"] = (int64_t)d.name_seed;
    out["kind"] = StringName(chr::site_role_token(d.row->kind)); out["settlement_kind"] = StringName(chr::tier_token(d.tier));
    out["tier"] = (int64_t)d.tier;
    out["founding_reason"] = StringName(chr::founding_reason_token(d.founding_reason)); out["founded"] = (int64_t)d.founded;
    out["culture"] = (int64_t)d.culture; out["faith"] = (int64_t)d.faith; out["owner"] = (int64_t)d.owner;
    out["biome_class"] = StringName(chr::biome_class_token(d.biome)); out["biome"] = StringName(theme::biome_name(d.biome));
    out["wealth_tier"] = (int64_t)d.wealth_tier; out["prosperity"] = fxd(d.prosperity);
    out["population"] = (int64_t)d.population; out["households"] = (int64_t)d.households;
    out["centre"] = Vector2i(d.row->cell_x, d.row->cell_z);
    out["footprint"] = ints(d.row->footprint, 4);
    out["plan_seed"] = (int64_t)d.row->plan_seed; out["plan_rev"] = (int64_t)d.row->plan_rev;
    out["archetype_version"] = (int64_t)d.row->archetype_version; out["condition"] = (int64_t)d.row->condition;
    out["ruined"] = (int64_t)d.ruined; out["fire_active"] = (int64_t)d.fire_active;
    Array roads;
    for (auto& r : d.roads) {
        Dictionary rd;
        rd["to"] = (int64_t)r.to; rd["from"] = Vector2i(r.from[0], r.from[1]); rd["end"] = Vector2i(r.end[0], r.end[1]);
        roads.push_back(rd);
    }
    out["roads"] = roads;
    static const char* fl[] = {"ruined", "burning", "under_construction", "abandoned", "firebreak", "well", "cleared"};
    Array blds;
    for (const chr::Building* b : d.buildings) {
        Dictionary bd;
        bd["id"] = (int64_t)b->id; bd["slot"] = (int64_t)b->slot;
        bd["type"] = StringName(chr::building_type_token(b->type));
        bd["role"] = StringName(chr::building_role_token(chr::building_role_of(b->type)));
        bd["lot"] = ints(b->lot, 4); bd["storeys"] = (int64_t)b->storeys; bd["condition"] = (int64_t)b->condition; bd["burn"] = (int64_t)b->burn;
        Array flags;
        for (int k = 0; k < 7; ++k) if (b->flags & (1u << k)) flags.push_back(StringName(fl[k]));
        bd["flags"] = flags;
        bd["owner"] = (int64_t)b->owner; bd["built"] = (int64_t)b->built; bd["plan_rev"] = (int64_t)b->plan_rev;
        bd["plan_seed"] = (int64_t)chr::building_plan_seed(w, *b); bd["archetype_version"] = (int64_t)b->archetype_version;
        bd["style_culture"] = (int64_t)b->style_culture; bd["district"] = (int64_t)b->district;
        Array hist;
        for (auto& m : b->history) {
            Dictionary hd;
            hd["tick"] = (int64_t)m.tick; hd["change"] = StringName(chr::building_change_token(m.change));
            hd["event"] = (int64_t)m.event;
            hd["event_kind"] = (int64_t)(m.event && chr::id_index(m.event) < w.events.size() ? w.event(m.event).kind : 0);
            hd["detail"] = (int64_t)m.detail;
            hist.push_back(hd);
        }
        bd["history"] = hist;
        blds.push_back(bd);
    }
    out["buildings"] = blds;
    Array sh;
    for (chr::EventId ev : d.row->history) {
        if (chr::id_index(ev) >= w.events.size()) continue;
        const chr::Event& e = w.event(ev);
        Dictionary hd;
        hd["event"] = (int64_t)ev; hd["tick"] = (int64_t)e.tick; hd["kind"] = (int64_t)e.kind;
        hd["kind_token"] = StringName(chr::event_kind_token(e.kind)); hd["p0"] = (int64_t)e.payload[0]; hd["p1"] = (int64_t)e.payload[1];
        sh.push_back(hd);
    }
    out["history"] = sh;
    return out;
}

// ---- players (SIM_CONTRACT §20): every call journals an entry that P0 applies at the next tick ----
chr::Tick Chronicle::next_arrival() const { return std::max<chr::Tick>(ch_->world().next_tick, ch_->world().tick + 1); }
bool Chronicle::player_join(int64_t slot, int64_t settlement_id, int64_t adopt_person) {
    if (!ok() || slot < 0 || slot > 254) return false;
    ch_->player_join((chr::u8)slot, (chr::EntityId)settlement_id, (chr::EntityId)adopt_person, next_arrival());
    return true;
}
bool Chronicle::player_leave(int64_t slot, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    ch_->player_leave((chr::u8)slot, (chr::u32)client_seq, next_arrival());
    return true;
}
bool Chronicle::submit_command(int64_t actor_id, int64_t slot, int64_t op, const PackedInt64Array& args, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = (chr::u16)(chr::OP_P_TRAVEL + op);          // op: 0 travel, 1 buy, 2 sell, 3 pay, 4 rest (chr::OP_P_* order)
    for (int i = 0; i < 4 && i < args.size(); ++i) pc.args[i] = args[i];
    ch_->submit_command(pc, next_arrival());
    return true;
}
bool Chronicle::set_focus_province(int64_t slot, int64_t province_id, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    ch_->set_focus_province((chr::u8)slot, (chr::EntityId)province_id, (chr::u32)client_seq, next_arrival());
    return true;
}
bool Chronicle::request_compression(int64_t slot, int64_t factor, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    ch_->request_compression((chr::u8)slot, (chr::u16)factor, (chr::u32)client_seq, next_arrival());
    return true;
}
Array Chronicle::get_players() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (auto& s : w.slots) {
        Dictionary d;
        d["slot"] = (int64_t)s.slot; d["person"] = (int64_t)s.person; d["joined"] = (int64_t)s.joined;
        d["focus_province"] = (int64_t)s.focus_province; d["last_client_seq"] = (int64_t)s.last_client_seq;
        d["active"] = (s.flags & chr::PSF_ACTIVE) != 0; d["host"] = (s.flags & chr::PSF_HOST) != 0;
        d["compression"] = (int64_t)s.compression;
        if (w.person_exists(s.person)) { d["location"] = (int64_t)w.person(s.person).location; d["wealth"] = (double)w.person(s.person).wealth / 65536.0; }
        out.push_back(d);
    }
    return out;
}
PackedInt64Array Chronicle::region_provinces() const {
    PackedInt64Array out;
    if (!ok()) return out;
    for (chr::EntityId p : ch_->world().region_provinces()) out.push_back((int64_t)p);
    return out;
}
int64_t Chronicle::compression_factor() const { return ok() ? (int64_t)ch_->world().compression_factor() : 1; }

void Chronicle::_bind_methods() {
    ClassDB::bind_method(D_METHOD("create", "preset_path", "seed", "schema_path"), &Chronicle::create);
    ClassDB::bind_method(D_METHOD("create_with", "preset_path", "seed", "schema_path", "sets"), &Chronicle::create_with);
    ClassDB::bind_method(D_METHOD("get_error"), &Chronicle::get_error);
    ClassDB::bind_method(D_METHOD("get_rule_report"), &Chronicle::get_rule_report);
    ClassDB::bind_method(D_METHOD("set_threads", "n"), &Chronicle::set_threads);
    ClassDB::bind_method(D_METHOD("save_snapshot", "path"), &Chronicle::save_snapshot);
    ClassDB::bind_method(D_METHOD("load_snapshot", "path", "schema_path"), &Chronicle::load_snapshot);
    ClassDB::bind_method(D_METHOD("advance_days", "days"), &Chronicle::advance_days);
    ClassDB::bind_method(D_METHOD("run_years", "years"), &Chronicle::run_years);
    ClassDB::bind_method(D_METHOD("run_to_tick", "tick"), &Chronicle::run_to_tick);
    ClassDB::bind_method(D_METHOD("get_tick"), &Chronicle::get_tick);
    ClassDB::bind_method(D_METHOD("get_year"), &Chronicle::get_year);
    ClassDB::bind_method(D_METHOD("get_date"), &Chronicle::get_date);
    ClassDB::bind_method(D_METHOD("get_seed"), &Chronicle::get_seed);
    ClassDB::bind_method(D_METHOD("state_hash"), &Chronicle::state_hash);
    ClassDB::bind_method(D_METHOD("hash_line"), &Chronicle::hash_line);
    ClassDB::bind_method(D_METHOD("get_realms"), &Chronicle::get_realms);
    ClassDB::bind_method(D_METHOD("get_settlements"), &Chronicle::get_settlements);
    ClassDB::bind_method(D_METHOD("get_provinces"), &Chronicle::get_provinces);
    ClassDB::bind_method(D_METHOD("get_notables", "limit"), &Chronicle::get_notables);
    ClassDB::bind_method(D_METHOD("get_parties"), &Chronicle::get_parties);
    ClassDB::bind_method(D_METHOD("event_count"), &Chronicle::event_count);
    ClassDB::bind_method(D_METHOD("events_since", "index", "min_importance", "major_only"), &Chronicle::events_since);
    ClassDB::bind_method(D_METHOD("why", "event_id"), &Chronicle::why);
    ClassDB::bind_method(D_METHOD("get_summary"), &Chronicle::get_summary);
    ClassDB::bind_method(D_METHOD("map_size"), &Chronicle::map_size);
    ClassDB::bind_method(D_METHOD("world_size_vox"), &Chronicle::world_size_vox);
    ClassDB::bind_method(D_METHOD("cell_vox"), &Chronicle::cell_vox);
    ClassDB::bind_method(D_METHOD("render_map", "mode"), &Chronicle::render_map);
    ClassDB::bind_method(D_METHOD("biome_raster"), &Chronicle::biome_raster);
    ClassDB::bind_method(D_METHOD("province_raster"), &Chronicle::province_raster);
    ClassDB::bind_method(D_METHOD("nudge", "target", "trait", "delta"), &Chronicle::nudge);
    ClassDB::bind_method(D_METHOD("debug_ignite", "settlement_id", "intensity", "delay_hours"), &Chronicle::debug_ignite);
    ClassDB::bind_method(D_METHOD("get_site_descriptor", "settlement_id"), &Chronicle::get_site_descriptor);
    ClassDB::bind_method(D_METHOD("get_site_descriptor_json", "settlement_id"), &Chronicle::get_site_descriptor_json);
    ClassDB::bind_method(D_METHOD("player_join", "slot", "settlement_id", "adopt_person"), &Chronicle::player_join);
    ClassDB::bind_method(D_METHOD("player_leave", "slot", "client_seq"), &Chronicle::player_leave);
    ClassDB::bind_method(D_METHOD("submit", "actor_id", "slot", "op", "args", "client_seq"), &Chronicle::submit_command);
    ClassDB::bind_method(D_METHOD("set_focus_province", "slot", "province_id", "client_seq"), &Chronicle::set_focus_province);
    ClassDB::bind_method(D_METHOD("request_compression", "slot", "factor", "client_seq"), &Chronicle::request_compression);
    ClassDB::bind_method(D_METHOD("players"), &Chronicle::get_players);
    ClassDB::bind_method(D_METHOD("region_provinces"), &Chronicle::region_provinces);
    ClassDB::bind_method(D_METHOD("compression_factor"), &Chronicle::compression_factor);
}
