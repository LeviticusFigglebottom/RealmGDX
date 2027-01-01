#include <algorithm>
#include <map>
#include "chronicle_gd.h"
#include <cstdio>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include "knobs.h"
#include "rules.h"
#include "theme.h"
#include "sites.h"
#include "world_sites.h"
#include "animals.h"
#include "situations.h"
#include "m4_views.h"
#include "lairs.h"
#include "pipeline.h"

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
// Realm-aware routing (lane M, REACH §3.1): bounds-checked lookups for the event actors a binding exposes.
bool has_faction(const chr::World& w, chr::EntityId id) {
    return id && chr::id_type(id) == chr::T_FACTION && chr::id_serial(id) >= 1 && chr::id_index(id) < w.factions.size();
}
bool has_party(const chr::World& w, chr::EntityId id) {
    return id && chr::id_type(id) == chr::T_PARTY && chr::id_serial(id) >= 1 && chr::id_index(id) < w.parties.size();
}
bool has_settlement(const chr::World& w, chr::EntityId id) {
    return id && chr::id_type(id) == chr::T_SETTLEMENT && chr::id_serial(id) >= 1 && chr::id_index(id) < w.settlements.size();
}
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
    if (!ch_->create(k, (chr::u64)seed)) { err_ = S("world data: " + ch_->world().wd_error); ch_.reset(); return false; }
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
        // Lane M (REACH §2), read-only: whom the realm fights and since when, its army, its last succession.
        PackedInt64Array enemies, since;
        for (const chr::War& wr : f.wars) { enemies.push_back((int64_t)wr.other); since.push_back((int64_t)wr.since); }
        d["enemies"] = enemies; d["war_since"] = since;
        d["army"] = (int64_t)f.army;
        const chr::Event* ls = f.last_succession ? find_event(w, f.last_succession) : nullptr;
        d["last_succession_tick"] = (int64_t)(ls ? ls->tick : -1);
        // Who ruled before (cloud PR): the last succession's AR_VICTIM, "" when nobody did or the history has forgotten it.
        chr::EntityId before = 0;
        if (ls && ls->kind == chr::EK_SUCCESSION) for (const auto& ac : ls->actors) if (ac.role == chr::AR_VICTIM) before = ac.id;
        d["ruler_before_name"] = before && w.person_exists(before) ? S(theme::person_name(w, before)) : String();
        // A succession crisis is public (a rival claimant's plot opened by EK_SUCCESSION_CRISIS); an ordinary plot is
        // secret and is never exposed here.
        chr::EntityId claimant = 0; int64_t crisis_since = -1;
        if (f.plot && chr::id_type(f.plot) == chr::T_SITUATION && chr::id_index(f.plot) < w.situations.size()) {
            const chr::Situation& ps = w.situation(f.plot);
            const chr::Event* pe = ps.event ? find_event(w, ps.event) : nullptr;
            if (pe && pe->kind == chr::EK_SUCCESSION_CRISIS && !(pe->flags & chr::EF_SECRET)) { claimant = ps.wanting[0]; crisis_since = (int64_t)pe->tick; }
        }
        d["crisis_claimant"] = (int64_t)claimant; d["crisis_since"] = crisis_since;
        d["crisis_claimant_name"] = claimant ? S(theme::person_name(w, claimant)) : String();
        // Worldgen lane (RECORDS.md section 3): government, founding, relations, heraldry seed, founding story.
        static const char* kGov[] = {"monarchy", "council", "theocracy", "free_city", "chiefdom"};
        String gov = f.government == 3 ? String("colony") : (f.government >= 11 && f.government <= 15 ? String(kGov[f.government - 11])
                                                            : String("monarchy"));
        d["government"] = gov;
        const int64_t founded = (int64_t)chr::year_of(f.created) - (f.created < 0 && f.created % chr::TICKS_PER_YEAR ? 1 : 0);
        d["founded_year"] = founded;
        d["culture_index"] = (int64_t)f.culture;
        d["heraldry_seed"] = (int64_t)f.name_seed;     // feed HeraldryGenerator with this, not the world seed
        PackedInt64Array claims, pacts, at_war;
        for (chr::EntityId x : f.claims) claims.push_back((int64_t)x);
        for (auto& t : f.treaties) pacts.push_back((int64_t)t.other);
        for (auto& x : f.wars) at_war.push_back((int64_t)x.other);
        d["claims"] = claims; d["pacts"] = pacts; d["at_war_with"] = at_war;
        std::string story = theme::realm_name(w, f.id);
        if (f.origin) story += " rose against " + theme::realm_name(w, f.origin) + " in year " + std::to_string((long long)chr::year_of(f.created));
        else if (f.created < 0) story += " was founded " + std::to_string((long long)-founded) + " years before the chronicle opens";
        else story += " stood at the opening of the chronicle";
        if (f.capital) story += ", its seat at " + theme::town(w, f.capital);
        story += ".";
        if (!f.claims.empty()) {
            story += " It claims the lands of";
            for (size_t i = 0; i < f.claims.size(); ++i) story += (i ? (i + 1 == f.claims.size() ? " and " : ", ") : " ") + theme::realm_name(w, f.claims[i]);
            story += ".";
        }
        // Treaties: marriage pacts, and (politics.model=living) leagues against the strongest realm (TK_LEAGUE).
        for (chr::u8 kind : {(chr::u8)chr::TK_MARRIAGE_PACT, (chr::u8)chr::TK_LEAGUE}) {
            std::vector<chr::EntityId> with;
            for (auto& t : f.treaties) if (t.kind == kind) with.push_back(t.other);
            if (with.empty()) continue;
            story += kind == chr::TK_LEAGUE ? " It stands in a league with" : " Its house is bound by marriage to";
            for (size_t i = 0; i < with.size(); ++i) story += (i ? (i + 1 == with.size() ? " and " : ", ") : " ") + theme::realm_name(w, with[i]);
            story += ".";
        }
        d["story"] = S(story);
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
        d["id"] = (int64_t)s.id; d["name"] = S(theme::town(w, s.id));
        d["x"] = (int64_t)s.x; d["z"] = (int64_t)s.z;
        d["population"] = (int64_t)s.population; d["tier"] = (int64_t)s.tier;
        d["owner"] = (int64_t)s.owner; d["province"] = (int64_t)s.province;
        d["fire"] = s.fire_active != 0; d["ruined"] = (int64_t)s.ruined; d["famine"] = (s.flags & chr::SF_FAMINE) != 0;
        d["besieged"] = s.besieger != 0 && (w.party(s.besieger).flags & chr::PTF_ALIVE) && w.party(s.besieger).goal == s.id;
        d["food_security"] = fxd(s.food_security); d["prosperity"] = fxd(s.prosperity); d["unrest"] = fxd(s.unrest);
        d["food_days"] = s.population ? (double)(s.stock[chr::GOOD_STAPLE] + s.stock[chr::GOOD_FARE]) / 65536.0 / (double)s.population : 0.0;
        d["founding_reason"] = (int64_t)s.founding_reason; d["caravans"] = (int64_t)s.caravans;
        d["besieger"] = bool(d["besieged"]) ? (int64_t)s.besieger : (int64_t)0;     // cloud U: the host before it, and how far its siege is
        d["siege_progress"] = bool(d["besieged"]) ? (double)s.siege_progress / (double)chr::FX_ONE : 0.0;
        d["walls"] = (int64_t)s.walls; d["garrison"] = (int64_t)s.garrison;
        d["plague"] = chr::id_index(s.province) < w.provinces.size() && w.province(s.province).plague_until > w.tick;
        d["road_danger"] = fxd(chr::outlaw_danger(w, s));      // 0..1, what the carters reckon with (§20.11)
        const bool dry = chr::id_index(s.province) < w.provinces.size() && w.province(s.province).drought_until > w.tick;
        d["drought"] = dry; d["drought_days"] = dry ? (int64_t)((w.province(s.province).drought_until - w.tick) / 1440 + 1) : (int64_t)0;
        if (w.place_of(s.id)) d["founded_by_player"] = true;             // only on such a row (places.cpp, §20.19)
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

// Everyone of a town who has no Person row of their own yet: the grown members of its households (16 and older), by
// household, then member. Reads only; `id` is the id they keep if promote() raises them. sex: 1 = woman (§6.2).
Array Chronicle::commoners(int64_t settlement_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::EntityId sid = (chr::EntityId)settlement_id;
    if (chr::id_type(sid) != chr::T_SETTLEMENT || chr::id_hashed(sid) || !chr::id_serial(sid) || chr::id_index(sid) >= w.settlements.size()) return out;
    for (chr::EntityId hid : w.settlement(sid).households) {
        const chr::Household& h = w.household(hid);
        for (chr::u32 i = 0; i < h.members.size(); ++i) {
            if (h.members[i].promoted_id || w.age_years(h.members[i].birth_tick) < 16) continue;
            const chr::Person p = w.member_person(hid, i);
            if (!p.id) continue;
            Dictionary d;
            d["id"] = (int64_t)p.id; d["name"] = S(theme::given_name(p.name_seed)); d["role"] = String(theme::role_name(p.role));
            d["age"] = (int64_t)w.age_years(p.birth_tick); d["sex"] = (int64_t)p.sex; d["residence"] = settlement_id;
            d["household"] = (int64_t)hid; d["member"] = (int64_t)i; d["household_size"] = (int64_t)h.members.size();
            PackedInt32Array t;
            for (int k = 0; k < chr::NUM_TRAITS; ++k) t.push_back(p.traits[k]);
            d["traits"] = t;
            out.push_back(d);
        }
    }
    return out;
}

// Who lives in a household, by name and age, in member order: [{id, name, age, sex}].
Array Chronicle::household_people(int64_t household_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::EntityId hid = (chr::EntityId)household_id;
    if (chr::id_type(hid) != chr::T_HOUSEHOLD || !chr::id_serial(hid) || chr::id_index(hid) >= w.households.size()) return out;
    const chr::Household& h = w.household(hid);
    if (!(h.flags & chr::HF_ALIVE)) return out;
    for (chr::u32 i = 0; i < h.members.size(); ++i) {
        const chr::Member& m = h.members[i];
        const chr::Person p = m.promoted_id && w.person_exists(m.promoted_id) ? w.person(m.promoted_id) : w.member_person(hid, i);
        if (!p.id) continue;
        Dictionary d;
        d["id"] = (int64_t)p.id; d["name"] = S(theme::given_name(p.name_seed));
        d["age"] = (int64_t)w.age_years(m.birth_tick); d["sex"] = (int64_t)m.sex;
        out.push_back(d);
    }
    return out;
}

// A household's member becomes a Person of their own (JK_PROMOTE, §11.2), with `role` (a role_name word), at the next
// tick. Journaled: a save replays it. False, and nothing journaled, when nobody can be promoted there.
bool Chronicle::promote(int64_t household_id, int64_t member, const String& role) {
    if (!ok() || member < 0 || !ch_->world().member_person((chr::EntityId)household_id, (chr::u32)member).id) return false;
    chr::TagId r = chr::ROLE_NONE;
    for (chr::TagId k = chr::ROLE_OFFICIAL; k <= chr::ROLE_GRAVEDIGGER; ++k)      // nobody is promoted into a crown
        if (k != chr::ROLE_CHILD && role == String(theme::role_name(k))) r = k;
    if (r == chr::ROLE_NONE) return false;
    chr::JournalEntry e;
    e.arrival = next_arrival(); e.kind = chr::JK_PROMOTE;
    e.payload[0] = household_id; e.payload[1] = member; e.payload[2] = r;
    ch_->submit(e);
    return true;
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
        d["goal"] = (int64_t)p.goal; d["home"] = (int64_t)p.home; d["created"] = (int64_t)p.created;
        d["leader_name"] = p.leader && w.person_exists(p.leader) ? S(theme::person_name(w, p.leader)) : String();
        d["morale"] = fxd(p.morale); d["strength"] = fxd(p.strength); d["in_bubble"] = (p.flags & chr::PTF_IN_BUBBLE) != 0;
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
        // Lane M (REACH §3.1), read-only: who acted, the realms involved and, for an event with no place (a battle,
        // a fall in battle, a disbanding), the settlement it belongs to (the first party's home, else the first realm's
        // capital, else a person's residence). `secret` (EF_SECRET: a plot formed or joined) is for the caller to hide.
        d["secret"] = (e.flags & chr::EF_SECRET) != 0;
        Array actors;
        PackedInt64Array realms;
        auto add_realm = [&](chr::EntityId f) {
            if (!has_faction(w, f)) return;
            for (int64_t k = 0; k < realms.size(); ++k) if (realms[k] == (int64_t)f) return;
            realms.push_back((int64_t)f);
        };
        chr::EntityId home = 0;
        for (const chr::Actor& a : e.actors) {
            if (!a.id) continue;
            Dictionary ad;
            ad["id"] = (int64_t)a.id; ad["role"] = (int64_t)a.role; ad["type"] = (int64_t)chr::id_type(a.id);
            actors.push_back(ad);
            switch (chr::id_type(a.id)) {
            case chr::T_FACTION:
                add_realm(a.id);
                break;
            case chr::T_PARTY:
                if (has_party(w, a.id)) {
                    add_realm(w.party(a.id).owner);
                    if (!home && has_settlement(w, w.party(a.id).home)) home = w.party(a.id).home;
                }
                break;
            case chr::T_PERSON:
                if (w.person_exists(a.id)) add_realm(w.person(a.id).liege);
                break;
            default: break;
            }
        }
        if (!home) for (int64_t k = 0; k < realms.size() && !home; ++k) {
            chr::EntityId cap = w.faction((chr::EntityId)realms[k]).capital;
            if (has_settlement(w, cap)) home = cap;
        }
        if (!home) for (const chr::Actor& a : e.actors)
            if (a.id && chr::id_type(a.id) == chr::T_PERSON && w.person_exists(a.id) && has_settlement(w, w.person(a.id).residence)) {
                home = w.person(a.id).residence; break;
            }
        d["actors"] = actors;
        d["realms"] = realms;
        d["home"] = (int64_t)home;
        d["payload0"] = (int64_t)e.payload[0];
        d["payload1"] = (int64_t)e.payload[1]; d["subkind"] = (int64_t)e.subkind;
        // A player's town, day by day: who it was (they have no row, and the dead no household any more), how old, how many.
        if (e.kind == chr::EK_TOWN_BIRTH || e.kind == chr::EK_TOWN_DEATH || e.kind == chr::EK_TOWN_HOUSE) {
            d["who"] = S(theme::given_name((chr::u32)(chr::u64)e.payload[0]));
            const chr::u32 with = (chr::u32)((chr::u64)e.payload[0] >> 32);
            d["with"] = with ? S(theme::given_name(with)) : String();
            d["age"] = (int64_t)(e.payload[1] & 0xFF);
            d["sex"] = (int64_t)((e.payload[1] >> 8) & 0xFF); d["many"] = (int64_t)((e.payload[1] >> 16) & 0xFF);
        }
        if (e.kind == chr::EK_TOWN_WORKS) d["who"] = S(theme::person_name(w, e.actors[1].id));      // who pays for the works
        out.push_back(d);
    }
    return out;
}

Array Chronicle::why(int64_t event_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (chr::EventId eid : chr::event_why_ids(w, (chr::EventId)event_id, 12)) {
        const chr::Event& e = w.event(eid);
        out.push_back(S(theme::date(e.tick) + "  " + theme::describe(w, e)));
    }
    return out;
}

Array Chronicle::why_events(int64_t event_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (chr::EventId eid : chr::event_why_ids(w, (chr::EventId)event_id, 12)) {
        const chr::Event& e = w.event(eid);
        Dictionary d;
        d["id"] = (int64_t)e.id;
        d["tick"] = (int64_t)e.tick;
        d["date"] = S(theme::date(e.tick));
        d["kind"] = (int64_t)e.kind;
        d["kind_token"] = StringName(chr::event_kind_token(e.kind));
        d["deed_kind"] = (int64_t)e.deed_kind;
        d["subkind"] = (int64_t)e.subkind;
        d["place"] = (int64_t)e.place;
        d["player_involved"] = (e.flags & chr::EF_PLAYER) != 0;
        PackedInt64Array cs;
        cs.push_back((int64_t)e.causes[0]);
        cs.push_back((int64_t)e.causes[1]);
        d["causes"] = cs;
        d["text"] = S(theme::describe(w, e));
        out.push_back(d);
    }
    return out;
}

bool Chronicle::worldline(int64_t event_id) const {
    if (!ok()) return false;
    return chr::event_worldline(ch_->world(), (chr::EventId)event_id, 12);
}

// ---- M4 Living Valley Views (SIM_CONTRACT v0.4 §6.4, §6.8, §6.11, §6.13, §11.4, §17.2) ----
namespace {
Dictionary party_to_dict(const chr::PartySnapshot& p) {
    Dictionary d;
    d["id"] = (int64_t)p.id;
    d["kind"] = StringName(chr::party_kind_token(p.kind));
    d["owner"] = (int64_t)p.owner;
    d["leader"] = (int64_t)p.leader;
    PackedInt64Array nots;
    for (chr::EntityId n : p.notables) nots.push_back((int64_t)n);
    d["notables"] = nots;
    d["home"] = (int64_t)p.home;
    d["origin"] = (int64_t)p.origin;
    d["destination"] = (int64_t)p.goal;
    d["goal"] = (int64_t)p.goal;
    d["order"] = (int64_t)p.order;
    d["order_token"] = StringName(chr::party_order_token(p.order));
    d["status"] = StringName(chr::party_order_token(p.order));
    d["progress"] = (int64_t)p.progress;
    d["relief"] = p.relief;
    d["x"] = (int64_t)p.x;
    d["z"] = (int64_t)p.z;
    d["origin_x"] = (int64_t)p.origin_x;
    d["origin_z"] = (int64_t)p.origin_z;
    d["speed"] = (int64_t)p.speed;
    d["troops"] = (int64_t)p.troops;
    d["guard_strength"] = fxd(p.strength);
    d["strength"] = fxd(p.strength);
    d["morale"] = fxd(p.morale);
    d["supplies"] = fxd(p.supplies);
    d["depart"] = (int64_t)p.depart;
    d["arrive"] = (int64_t)p.arrive;
    PackedFloat32Array cargo;
    Dictionary manifest;
    for (int g = 0; g < chr::NUM_GOODS; ++g) {
        double v = (double)p.cargo[g] / 65536.0;
        cargo.push_back((float)v);
        manifest[StringName(theme::good_theme_id(g))] = v;
    }
    d["cargo"] = cargo;
    d["cargo_manifest"] = manifest;
    return d;
}

Dictionary situation_to_dict(const chr::World& w, const chr::Situation& s) {
    chr::SituationClockInfo ci = chr::situation_clock(w, s, w.tick);
    Dictionary d;
    d["id"] = (int64_t)s.id;
    d["kind"] = (int64_t)s.kind;
    d["kind_token"] = StringName(chr::situation_kind_token(s.kind));
    d["state"] = (int64_t)s.state;
    d["state_token"] = StringName(chr::situation_state_token(s.state));
    d["place"] = (int64_t)s.place;
    d["created"] = (int64_t)s.created;
    d["clock_start"] = (int64_t)s.clock_start;
    d["due"] = (int64_t)s.due;
    d["ladder"] = (int64_t)s.ladder;
    d["ladder_token"] = StringName(chr::clock_ladder_token(s.ladder));
    d["clock_stage"] = (int64_t)ci.stage;
    d["clock_stage_token"] = StringName(chr::clock_stage_token(ci.stage));
    d["days_remaining"] = (int64_t)ci.days_remaining;
    d["ticks_remaining"] = (int64_t)ci.ticks_remaining;
    d["strikes"] = (int64_t)s.strikes;
    d["stakes"] = fxd(s.stakes);
    d["urgency"] = fxd(ci.urgency);
    d["subkind"] = (int64_t)s.subkind;
    PackedInt64Array want, subj;
    for (int k = 0; k < 3; ++k) {
        if (s.wanting[k]) want.push_back((int64_t)s.wanting[k]);
        if (s.subjects[k]) subj.push_back((int64_t)s.subjects[k]);
    }
    d["wanting"] = want;
    d["subjects"] = subj;
    d["event"] = (int64_t)s.event;
    d["close_event"] = (int64_t)s.close_event;
    PackedInt64Array causes;
    causes.push_back((int64_t)s.causes[0]);
    causes.push_back((int64_t)s.causes[1]);
    d["causes"] = causes;
    chr::EventId head_ev = s.close_event ? s.close_event : s.event;
    PackedInt64Array why_ids;
    Array why_txt;
    for (chr::EventId eid : chr::event_why_ids(w, head_ev, 12)) {
        why_ids.push_back((int64_t)eid);
        const chr::Event& e = w.event(eid);
        why_txt.push_back(S(theme::date(e.tick) + "  " + theme::describe(w, e)));
    }
    d["why_ids"] = why_ids;
    d["why"] = why_txt;
    d["player_linked"] = chr::event_worldline(w, head_ev, 12);
    return d;
}
} // namespace

Ref<ChronicleView> Chronicle::view() {
    Ref<ChronicleView> v;
    v.instantiate();
    v->bind_owner(Ref<Chronicle>(this));
    return v;
}

Dictionary Chronicle::animal(int64_t animal_id) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    chr::EntityId aid = (chr::EntityId)animal_id;
    if (!w.animal_exists(aid)) return d;
    const chr::Animal& a = w.animal(aid);
    d["id"] = (int64_t)a.id;
    d["species"] = StringName(chr::animal_species_token(a.species));
    d["kind"] = (int64_t)a.kind;
    d["kind_token"] = StringName(chr::animal_kind_token(a.kind));
    d["owner"] = (int64_t)a.owner;
    d["home"] = (int64_t)a.home;
    d["location"] = (int64_t)a.location;
    d["name_seed"] = (int64_t)a.name_seed;
    std::string nm = theme::animal_name(a.name_seed);
    d["name"] = S(nm);
    d["birth_tick"] = (int64_t)a.birth_tick;
    d["death_tick"] = (int64_t)a.death_tick;
    d["bold"] = (int64_t)a.bold;
    d["hot"] = (int64_t)a.hot;
    d["health"] = (int64_t)a.health;
    d["value"] = fxd(a.value);
    d["count"] = (int64_t)a.count;
    static const char* fl[6] = {"alive", "stolen", "in_bubble", "companion", "herd", "penned"};
    Array flags;
    for (int k = 0; k < 6; ++k) if (a.flags & (1u << k)) flags.push_back(StringName(fl[k]));
    d["flags"] = flags;
    d["plan_seed"] = (int64_t)chr::animal_plan_seed(w, a);
    return d;
}

PackedInt64Array Chronicle::animals_at(int64_t place_id) const {
    PackedInt64Array out;
    if (!ok()) return out;
    for (chr::EntityId aid : chr::animals_at(ch_->world(), (chr::EntityId)place_id)) out.push_back((int64_t)aid);
    return out;
}

PackedInt64Array Chronicle::animals_in_settlement(int64_t settlement_id) const {
    PackedInt64Array out;
    if (!ok()) return out;
    for (chr::EntityId aid : chr::animals_in_settlement(ch_->world(), (chr::EntityId)settlement_id)) out.push_back((int64_t)aid);
    return out;
}

int64_t Chronicle::animal_head_seed(int64_t animal_id, int64_t head_index) const {
    if (!ok() || head_index < 0 || head_index > 0xFFFFFFFFLL) return 0;
    return (int64_t)chr::animal_head_seed(ch_->world(), (chr::EntityId)animal_id, (chr::u32)head_index);
}

Dictionary Chronicle::get_settlement_prices(int64_t settlement_id) const {
    Dictionary out;
    if (!ok()) return out;
    chr::PriceBoard pb;
    if (!chr::settlement_prices(ch_->world(), (chr::EntityId)settlement_id, pb)) return out;
    out["settlement"] = (int64_t)pb.settlement;
    out["tick"] = (int64_t)pb.tick;
    out["goods_set"] = StringName("basic8");
    out["price_band"] = fxd(pb.price_band);
    Array goods;
    for (chr::u8 g = 0; g < chr::NUM_GOODS; ++g) {
        const chr::PriceGoodRow& r = pb.goods[g];
        Dictionary gd;
        gd["index"] = (int64_t)r.index;
        gd["core_token"] = StringName(chr::good_core_token(r.index));
        gd["theme_id"] = StringName(theme::good_theme_id(r.index));
        Array tags;
        for (const char* t : chr::good_tag_tokens(r.index)) tags.push_back(StringName(t));
        gd["tags"] = tags;
        gd["base"] = fxd(r.base);
        gd["price"] = fxd(r.price);
        gd["price_smoothed"] = fxd(r.price_smoothed);
        gd["index_ratio"] = fxd(r.index_ratio);
        gd["trend"] = fxd(r.trend);
        gd["band"] = StringName(chr::price_band_token(r.band));
        gd["stock"] = (double)r.stock / 65536.0;
        gd["demand"] = (double)r.demand / 65536.0;
        gd["last_shock_event"] = (int64_t)r.last_shock_event;
        goods.push_back(gd);
    }
    out["goods"] = goods;
    Array nbs;
    for (const auto& np : pb.neighbours) {
        Dictionary nd;
        nd["settlement"] = (int64_t)np.settlement;
        PackedFloat32Array ps;
        for (chr::u8 g = 0; g < chr::NUM_GOODS; ++g) ps.push_back((float)fxd(np.prices_smoothed[g]));
        nd["prices_smoothed"] = ps;
        nbs.push_back(nd);
    }
    out["neighbours"] = nbs;
    return out;
}

Dictionary Chronicle::prices(int64_t settlement_id) const { return get_settlement_prices(settlement_id); }

Array Chronicle::get_active_caravans() const {
    Array out;
    if (!ok()) return out;
    for (const auto& c : chr::active_caravans(ch_->world())) out.push_back(party_to_dict(c));
    return out;
}

Dictionary Chronicle::party(int64_t party_id) const {
    Dictionary out;
    if (!ok()) return out;
    chr::PartySnapshot ps;
    if (!chr::party_snapshot(ch_->world(), (chr::EntityId)party_id, ps)) return out;
    return party_to_dict(ps);
}

Array Chronicle::parties_near(Vector2i vpos, int64_t radius_vox) const {
    Array out;
    if (!ok()) return out;
    for (const auto& c : chr::parties_near(ch_->world(), (chr::i32)vpos.x, (chr::i32)vpos.y, (chr::i64)radius_vox))
        out.push_back(party_to_dict(c));
    return out;
}

Array Chronicle::get_active_situations(int64_t settlement_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (chr::EntityId sid : chr::active_situations(w, (chr::EntityId)settlement_id, false))
        out.push_back(situation_to_dict(w, w.situation(sid)));
    return out;
}

Array Chronicle::get_all_situations(int64_t settlement_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (chr::EntityId sid : chr::active_situations(w, (chr::EntityId)settlement_id, true))
        out.push_back(situation_to_dict(w, w.situation(sid)));
    return out;
}

Dictionary Chronicle::situation(int64_t situation_id) const {
    Dictionary out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    chr::EntityId sid = (chr::EntityId)situation_id;
    if (!sid || chr::id_type(sid) != chr::T_SITUATION || chr::id_index(sid) >= w.situations.size()) return out;
    return situation_to_dict(w, w.situation(sid));
}

Dictionary Chronicle::schedule_of(int64_t person_id, int64_t tick) const {
    Dictionary out;
    if (!ok()) return out;
    chr::ScheduleAnchor sa;
    if (!chr::schedule_of(ch_->world(), (chr::EntityId)person_id, (chr::Tick)tick, sa)) return out;
    out["person"] = (int64_t)sa.person;
    out["tick"] = (int64_t)sa.tick;
    out["phase"] = (int64_t)sa.phase;
    out["phase_token"] = StringName(chr::schedule_phase_token(sa.phase));
    out["building"] = (int64_t)sa.building;
    out["place"] = (int64_t)sa.place;
    out["room_kind"] = StringName(sa.room_kind);
    out["slot_kind"] = StringName(sa.slot_kind);
    out["slot_index"] = (int64_t)sa.slot_index;
    out["owner_scope"] = StringName(sa.owner_scope);
    out["hours_template"] = StringName(sa.hours_template);
    out["phase_start"] = (int64_t)sa.phase_start;
    out["phase_end"] = (int64_t)sa.phase_end;
    out["override"] = StringName(sa.override_token);
    out["jitter_vox"] = Vector2i(sa.jitter_x, sa.jitter_z);
    return out;
}

bool Chronicle::submit_deed(const Dictionary& deed) {
    if (!ok()) return false;
    chr::Deed d;
    int64_t slot = deed.get("slot", 0);
    if (slot < 0 || slot > 255) return false;
    d.slot = (chr::u8)slot;
    d.bubble_seq = (chr::u32)(int64_t)deed.get("bubble_seq", deed.get("seq", deed.get("client_seq", 0)));
    d.agent = (chr::EntityId)(int64_t)deed.get("agent", deed.get("actor_id", 0));
    d.place = (chr::EntityId)(int64_t)deed.get("place", 0);
    double mag = deed.get("magnitude", 1.0);
    d.magnitude = chr::sat32((chr::i64)(mag * 65536.0 + (mag >= 0 ? 0.5 : -0.5)));

    // Resolve action string (DEED_DELIVER_GOODS, ...) or numeric kind + subkind.
    Variant act = deed.get("action", Variant());
    if (act.get_type() == Variant::STRING || act.get_type() == Variant::STRING_NAME) {
        std::string nm = to_std(String(act));
        if (nm == "DEED_DELIVER_GOODS" || nm == "deliver_goods") { d.kind = chr::DK_TRADE; d.subkind = chr::DS_DELIVER_GOODS; }
        else if (nm == "DEED_ESCORT_CARAVAN" || nm == "escort_caravan") { d.kind = chr::DK_ESCORT; d.subkind = chr::DS_ESCORT_CARAVAN; }
        else if (nm == "DEED_RAID_CARAVAN" || nm == "raid_caravan") { d.kind = chr::DK_THEFT; d.subkind = chr::DS_RAID_CARAVAN; }
        else if (nm == "DEED_BURN_BUILDING" || nm == "burn_building") { d.kind = chr::DK_ARSON; d.subkind = chr::DS_BURN_BUILDING; }
        else if (nm == "DEED_KILL_BANDIT_CAPTAIN" || nm == "kill_bandit_captain") { d.kind = chr::DK_KILL; d.subkind = chr::DS_KILL_BANDIT_CAPTAIN; }
        else if (nm == "DEED_MEDIATE_FEUD" || nm == "mediate_feud") { d.kind = chr::DK_MEDIATE; d.subkind = chr::DS_MEDIATE_FEUD; }
        else if (nm == "DEED_SETTLE_DEBT" || nm == "settle_debt") { d.kind = chr::DK_GIFT; d.subkind = chr::DS_SETTLE_DEBT; }
        else if (nm == "DEED_CLEAR_LAIR" || nm == "clear_lair") { d.kind = chr::DK_KILL; d.subkind = chr::DS_CLEAR_LAIR; }
        else if (nm == "DEED_RESCUE_MISSING" || nm == "rescue_missing") { d.kind = chr::DK_RESCUE; d.subkind = chr::DS_RESCUE_MISSING; }
        else return false;
    } else {
        d.kind = (chr::u16)(int64_t)deed.get("kind", 0);
        d.subkind = (chr::TagId)(int64_t)deed.get("subkind", 0);
    }
    if (d.kind == chr::DK_NONE || d.kind >= chr::DK_COUNT) return false;
    Variant tgts = deed.get("targets", Variant());
    if (tgts.get_type() == Variant::ARRAY) {
        Array a = tgts;
        for (int i = 0; i < 3 && i < a.size(); ++i) d.targets[i] = (chr::EntityId)(int64_t)a[i];
    } else if (tgts.get_type() == Variant::PACKED_INT64_ARRAY) {
        PackedInt64Array a = tgts;
        for (int i = 0; i < 3 && i < a.size(); ++i) d.targets[i] = (chr::EntityId)a[i];
    } else if (deed.has("target")) {
        d.targets[0] = (chr::EntityId)(int64_t)deed["target"];
    }
    Variant pl = deed.get("payload", Variant());
    if (pl.get_type() == Variant::ARRAY) {
        Array a = pl;
        for (int i = 0; i < 2 && i < a.size(); ++i) d.payload[i] = (chr::i64)(int64_t)a[i];
    } else if (pl.get_type() == Variant::PACKED_INT64_ARRAY) {
        PackedInt64Array a = pl;
        for (int i = 0; i < 2 && i < a.size(); ++i) d.payload[i] = (chr::i64)a[i];
    } else {
        if (deed.has("good")) {
            Variant gv = deed["good"];
            if (gv.get_type() == Variant::STRING || gv.get_type() == Variant::STRING_NAME) {
                std::string gs = to_std(String(gv));
                int gi = 0;
                for (int i = 0; i < chr::NUM_GOODS; ++i) {
                    if (gs == theme::good_theme_id(i) || gs == chr::good_core_token(i)) { gi = i; break; }
                }
                d.payload[0] = gi;
            } else {
                d.payload[0] = (chr::i64)(int64_t)gv;
            }
        }
        if (deed.has("amount")) d.payload[1] = (chr::i64)(int64_t)deed["amount"];
    }
    d.trace = (chr::u8)std::clamp<int64_t>((int64_t)deed.get("trace", 0), 0, 2);
    d.attribution = (chr::u8)std::clamp<int64_t>((int64_t)deed.get("attribution", 0), 0, 255);
    Variant wits = deed.get("witnesses", Variant());
    if (wits.get_type() == Variant::ARRAY) {
        Array a = wits;
        d.witness_count = (chr::u8)std::min<int>(8, a.size());
        for (chr::u8 i = 0; i < d.witness_count; ++i) d.witnesses[i] = (chr::EntityId)(int64_t)a[i];
    } else if (wits.get_type() == Variant::PACKED_INT64_ARRAY) {
        PackedInt64Array a = wits;
        d.witness_count = (chr::u8)std::min<int>(8, a.size());
        for (chr::u8 i = 0; i < d.witness_count; ++i) d.witnesses[i] = (chr::EntityId)a[i];
    }
    ch_->submit_deed(d, next_arrival());
    return true;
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

// Worldgen lane: the Map for partners (region cut, world map, biomes, dungeons). v2 layers are empty on a classic world
// ("generator" says which); height_m then comes from the classic height byte. Floats here are presentation only.
static int64_t realm_serial_of_cell(const chr::World& w, size_t i) {
    const chr::Map& m = w.map;
    if (i >= m.province.size()) return 0;
    const size_t p = m.province[i];
    if (p >= w.provinces.size()) return 0;
    const chr::EntityId o = w.provinces[p].owner;
    return o ? (int64_t)chr::id_serial(o) : 0;
}
Dictionary Chronicle::map_layers() const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    const chr::Map& m = w.map;
    const size_t N = (size_t)m.w * m.h;
    const bool v2 = !m.water.empty();
    d["size"] = (int64_t)m.w;
    d["cell_m"] = (double)m.cell_vox / 16.0;
    d["generator"] = String(v2 ? "v2" : "classic");
    PackedFloat32Array hm, tc, rf, fl;
    PackedByteArray wa, bi, cls;
    PackedInt32Array pr, re;
    hm.resize((int64_t)N); wa.resize((int64_t)N); bi.resize((int64_t)N); cls.resize((int64_t)N); pr.resize((int64_t)N); re.resize((int64_t)N);
    if (v2) { tc.resize((int64_t)N); rf.resize((int64_t)N); fl.resize((int64_t)N); }
    for (size_t i = 0; i < N; ++i) {
        cls.set((int64_t)i, m.biome[i]);
        pr.set((int64_t)i, (int32_t)m.province[i]);
        re.set((int64_t)i, (int32_t)realm_serial_of_cell(w, i));
        if (v2) {
            hm.set((int64_t)i, (float)m.elev[i] / 65536.0f);
            tc.set((int64_t)i, (float)m.temp[i] / 65536.0f);
            rf.set((int64_t)i, (float)m.rain[i] / 65536.0f);
            fl.set((int64_t)i, m.water[i] == 3 ? (float)m.flow[i] : 0.0f);
            wa.set((int64_t)i, m.water[i]);
            bi.set((int64_t)i, m.rbiome[i]);
        } else {
            hm.set((int64_t)i, ((float)m.height[i] / 255.0f - (float)w.P.sea_level / 65536.0f) * 1000.0f);   // nominal: classic has no metres
            wa.set((int64_t)i, m.biome[i] == chr::BC_WATER ? 1 : 0);
            bi.set((int64_t)i, 255);
        }
    }
    PackedStringArray ids;
    for (auto& b : w.wd.biomes) ids.push_back(String(b.id.c_str()));
    d["height_m"] = hm; d["water"] = wa; d["biome"] = bi; d["biome_ids"] = ids; d["biome_class"] = cls;
    d["province"] = pr; d["realm"] = re;
    if (v2) { d["temperature_c"] = tc; d["rainfall"] = rf; d["river_flow"] = fl; }
    if (v2 && m.road.size() == N) {                     // roads by caravan use: 0 none, 1 track, 2 road, 3 highway
        PackedByteArray rd;
        rd.resize((int64_t)N);
        for (size_t i = 0; i < N; ++i) rd.set((int64_t)i, m.road[i]);
        d["road"] = rd;
    }
    return d;
}
Dictionary Chronicle::cell_at(int64_t x_vox, int64_t z_vox) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    const chr::Map& m = w.map;
    if (x_vox < 0 || z_vox < 0 || x_vox >= w.P.world_edge_vox || z_vox >= w.P.world_edge_vox) return d;
    const size_t i = (size_t)m.cell_of((chr::i32)x_vox, (chr::i32)z_vox);
    d["biome_class"] = (int64_t)m.biome[i];
    d["province"] = (int64_t)m.province[i];
    d["realm"] = realm_serial_of_cell(w, i);
    if (!m.water.empty()) {
        d["height_m"] = (double)m.elev[i] / 65536.0;
        d["temperature_c"] = (double)m.temp[i] / 65536.0;
        d["rainfall"] = (double)m.rain[i] / 65536.0;
        d["water"] = (int64_t)m.water[i];
        d["river_flow"] = m.water[i] == 3 ? (int64_t)m.flow[i] : (int64_t)0;
        d["biome"] = m.rbiome[i] < w.wd.biomes.size() ? String(w.wd.biomes[m.rbiome[i]].id.c_str()) : String();
        d["road"] = (int64_t)(m.road.size() > i ? m.road[i] : 0);
    } else {
        d["height_m"] = ((double)m.height[i] / 255.0 - (double)w.P.sea_level / 65536.0) * 1000.0;
        d["water"] = (int64_t)(m.biome[i] == chr::BC_WATER ? 1 : 0);
        d["biome"] = String();
    }
    return d;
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

// Cloud U, test setup only: a host's troops set through the journal (host/system slot), so a save replays it.
bool Chronicle::debug_set_host_troops(int64_t army_id, int64_t troops) {
    const chr::EntityId aid = (chr::EntityId)army_id;
    if (!ok() || chr::id_type(aid) != chr::T_PARTY || chr::id_serial(aid) == 0 || chr::id_index(aid) >= ch_->world().parties.size())
        return false;
    chr::JournalEntry e;
    e.arrival = next_arrival(); e.kind = chr::JK_COMMAND;
    e.payload[0] = chr::OP_DEBUG_HOST; e.payload[1] = army_id; e.payload[2] = troops;
    ch_->submit(e);
    return true;
}

// Cloud U, test setup only: one realm declares war on another through the journal, as its own ruler would.
bool Chronicle::debug_declare_war(int64_t realm_id, int64_t on_realm_id) {
    const chr::EntityId a = (chr::EntityId)realm_id, b = (chr::EntityId)on_realm_id;
    if (!ok() || chr::id_type(a) != chr::T_FACTION || chr::id_type(b) != chr::T_FACTION || a == b) return false;
    chr::JournalEntry e;
    e.arrival = next_arrival(); e.kind = chr::JK_COMMAND;
    e.payload[0] = chr::OP_DEBUG_HOST; e.payload[1] = realm_id; e.payload[2] = on_realm_id;
    ch_->submit(e);
    return true;
}

// Cloud WE (SIM_CONTRACT §20.18): the weather on the roads round the players, through the journal (host/system slot).
bool Chronicle::set_road_weather(bool known, int64_t pass, const String &why, double haul_loss, double host_loss) {
    if (!ok()) return false;
    chr::i64 hz = -1;
    for (chr::u8 h : {chr::CH_WEATHER, chr::CH_MUD, chr::CH_SNOW, chr::CH_STORM})
        if (why == String(chr::caravan_hazard_token(h))) hz = h;
    if (known && (hz < 0 || pass < 0 || pass >= chr::RP_COUNT)) return false;
    auto bp = [](double v) { return (chr::i64)(v <= 0.0 ? 0.0 : v >= 1.0 ? 10000.0 : v * 10000.0 + 0.5); };
    chr::JournalEntry e;
    e.arrival = next_arrival(); e.kind = chr::JK_COMMAND;
    e.payload[0] = chr::OP_ROAD_WEATHER; e.payload[2] = known ? 1 : 0;
    if (known) e.payload[3] = pass | hz << 8 | bp(haul_loss) << 16 | bp(host_loss) << 32;
    ch_->submit(e);
    return true;
}

Dictionary Chronicle::get_road_weather() const {
    Dictionary d;
    if (!ok()) return d;
    const chr::RoadWeather& r = ch_->world().road_weather;
    d["known"] = r.known != 0; d["pass"] = (int64_t)r.pass; d["why"] = String(chr::caravan_hazard_token(r.why));
    d["haul_loss"] = r.haul_loss / 10000.0; d["host_loss"] = r.host_loss / 10000.0; d["since"] = (int64_t)r.since;
    return d;
}

bool Chronicle::road_over_mountain(int64_t from_id, int64_t to_id) const {
    if (!ok()) return false;
    const chr::World& w = ch_->world();
    for (int64_t id : {from_id, to_id})
        if (chr::id_type((chr::EntityId)id) != chr::T_SETTLEMENT || chr::id_serial((chr::EntityId)id) == 0 ||
            chr::id_index((chr::EntityId)id) >= w.settlements.size()) return false;
    const chr::Settlement &a = w.settlement((chr::EntityId)from_id), &b = w.settlement((chr::EntityId)to_id);
    return w.over_mountain(a.x, a.z, b.x, b.z);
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
    chr::SiteText tx{theme::town(w, d.settlement), theme::biome_name(d.biome)};
    return S(chr::site_descriptor_json(w, d, tx));
}
// Worldgen lane v2: the settlement's site plan alone (realm-site-plan/1, RECORDS.md section 2), "null" on classic worlds.
String Chronicle::get_site_plan_json(int64_t settlement_id) const {
    if (!ok()) return String("null");
    const chr::World& w = ch_->world();
    chr::SiteDescriptor d;
    if (!chr::site_descriptor(w, (chr::EntityId)settlement_id, d)) return String("null");
    return S(chr::site_plan_json(w, d));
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
    out["name"] = S(theme::town(w, d.settlement)); out["name_seed"] = (int64_t)d.name_seed;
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

Array Chronicle::get_sites(const String& kind) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const std::string filt = kind.is_empty() ? std::string() : std::string(kind.utf8().get_data());
    for (const chr::PoiSiteRow& r : chr::build_world_sites(w, filt)) {
        Dictionary d;
        d["schema"] = "realm-poi-site/1";
        d["id"] = (int64_t)r.id;
        d["kind"] = String(chr::site_role_token(r.kind));
        d["poi"] = String(theme::poi_id(r.poi_code));
        d["x"] = (int64_t)r.x;
        d["z"] = (int64_t)r.z;
        const std::string bname = (r.rbiome < w.wd.biomes.size()) ? w.wd.biomes[r.rbiome].id : std::string(theme::biome_name(r.biome_class));
        d["biome"] = S(bname);
        d["biome_class"] = (int64_t)r.biome_class;
        d["realm"] = (int64_t)r.realm;
        d["near"] = (int64_t)r.near;
        d["near_m"] = (double)r.near_dm / 10.0;
        d["year"] = (int64_t)r.year;
        d["since"] = (int64_t)r.since;
        d["threat"] = fxd(r.threat);
        d["dark"] = r.dark != 0;
        d["occupant"] = String(theme::occupant_id(r.occupant_code));
        d["hoard_value"] = (int64_t)r.hoard_value;
        d["sanctity"] = fxd(r.sanctity);
        d["story"] = S(theme::site_story(w, r));
        d["plan_seed"] = (int64_t)r.plan_seed;
        if (r.kind == chr::SR_DUNGEON) {
            d["origin"] = String(theme::dungeon_origin_id(r.origin));
            d["depth_tier"] = (int64_t)r.depth_tier;
        } else if (r.kind == chr::SR_LAIR) {
            d["depth_tier"] = (int64_t)r.depth_tier;
            if (chr::lair_alive(w, r.id)) d["beasts"] = (int64_t)w.site(r.id).population;   // a den that lives (lairs.cpp)
        }
        Array hist;
        for (const chr::PoiSiteHistory& h : r.history) {
            Dictionary hd;
            const char* tok = chr::event_kind_token(h.event_kind);
            hd["year"] = (int64_t)h.year;
            hd["change"] = String(chr::site_history_change_token(h.change));
            hd["event_kind"] = String(tok);
            hd["kind_token"] = String(tok);
            hd["detail"] = S(theme::site_history_detail(w, h));
            hist.push_back(hd);
        }
        d["history"] = hist;
        Dictionary src;
        if (r.src_event && r.src_dead > 0) {
            src["battle"] = (int64_t)r.src_event;
            Array sides;
            if (r.src_sides[0]) sides.push_back((int64_t)r.src_sides[0]);
            if (r.src_sides[1]) sides.push_back((int64_t)r.src_sides[1]);
            src["sides"] = sides;
            src["dead"] = (int64_t)r.src_dead;
        } else if (r.src_settlement) {
            src["settlement"] = (int64_t)r.src_settlement;
            src["tier"] = String(chr::tier_token(r.src_tier));
        }
        d["source"] = src;
        out.push_back(d);
    }
    return out;
}

Array Chronicle::get_poi_events() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (const chr::PoiEventRow& r : chr::build_poi_events(w)) {
        Dictionary d;
        const char* tok = chr::event_kind_token(r.event_kind);
        d["event_id"] = (int64_t)r.event_id;
        d["tick"] = (int64_t)r.tick;
        d["year"] = (int64_t)r.year;
        d["kind"] = (int64_t)r.event_kind;
        d["event_kind"] = String(tok);
        d["kind_token"] = String(tok);
        d["place"] = (int64_t)r.place;
        d["x"] = (int64_t)r.x;
        d["z"] = (int64_t)r.z;
        d["realm"] = (int64_t)r.realm;
        const std::string bname = (r.rbiome < w.wd.biomes.size()) ? w.wd.biomes[r.rbiome].id : std::string(theme::biome_name(r.biome_class));
        d["biome"] = S(bname);
        d["biome_class"] = (int64_t)r.biome_class;
        d["p0"] = (int64_t)r.p0;
        d["p1"] = (int64_t)r.p1;
        out.push_back(d);
    }
    return out;
}

// Whether this world's politics or its economy live (politics.model, economy.model): the save's own word, whoever asks.
bool Chronicle::is_living() const {
    return ok() && (ch_->world().P.politics_living || ch_->world().P.economy_living);
}

Array Chronicle::get_fates(int64_t settlement_id, int64_t max_days) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (const chr::FateRow& r : chr::fates_remembered(w, (chr::EntityId)settlement_id, (chr::Tick)max_days * chr::TICKS_PER_DAY)) {
        Dictionary d;
        d["event"] = (int64_t)r.event; d["tick"] = (int64_t)r.tick; d["days"] = (int64_t)((w.tick - r.tick) / chr::TICKS_PER_DAY);
        d["what"] = String(r.what); d["how"] = String(r.how); d["place"] = (int64_t)r.place; d["here"] = r.place == (chr::EntityId)settlement_id;
        d["realm"] = (int64_t)r.realm; d["realm_name"] = r.realm ? S(theme::realm_name(w, r.realm)) : String();
        d["ruler"] = (int64_t)r.ruler; d["ruler_name"] = r.ruler ? S(theme::person_name(w, r.ruler)) : String();
        d["ruler_is_player"] = w.is_player(r.ruler);
        d["old_ruler"] = (int64_t)r.old_ruler; d["old_ruler_name"] = r.old_ruler ? S(theme::person_name(w, r.old_ruler)) : String();
        d["conqueror"] = (int64_t)r.conqueror; d["conqueror_name"] = r.conqueror ? S(theme::realm_name(w, r.conqueror)) : String();
        d["holders"] = (int64_t)r.holders; d["holders_here"] = (int64_t)r.holders_here;
        out.push_back(d);
    }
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

// ---- player directives (P5): submit journals an OP_P_DIRECTIVE PlayerCommand; the reads are views ----
bool Chronicle::submit_directive(int64_t actor_id, int64_t slot, int64_t kind, int64_t settlement_id, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254 || kind <= chr::DIR_NONE || kind >= chr::DIR_COUNT) return false;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_DIRECTIVE;
    pc.args[0] = p ? (int64_t)p->liege : 0;                // the realm the actor is sworn to
    pc.args[1] = kind; pc.args[2] = settlement_id;
    ch_->submit_command(pc, next_arrival());
    return true;
}
Dictionary Chronicle::directive_check(int64_t actor_id, int64_t kind, int64_t settlement_id) const {
    Dictionary d;
    if (!ok()) { d["ok"] = false; d["reason"] = "no_world"; d["reason_code"] = -1; return d; }
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    const chr::u8 k = kind > 0 && kind < chr::DIR_COUNT ? (chr::u8)kind : (chr::u8)chr::DIR_NONE;
    chr::DirectiveReject r = chr::directive_check(w, (chr::EntityId)actor_id, fid, k, (chr::EntityId)settlement_id);
    d["ok"] = r == chr::DR_OK; d["reason"] = String(chr::directive_reject_token(r)); d["reason_code"] = (int64_t)r;
    d["faction"] = (int64_t)fid; d["kind"] = (int64_t)k; d["kind_token"] = String(chr::directive_kind_token(k));
    d["officer"] = fid && chr::directive_officer(w, (chr::EntityId)actor_id, fid);
    d["station"] = fid && chr::directive_officer(w, (chr::EntityId)actor_id, fid, false);   // officer without fame
    d["fame"] = p ? fxd(p->fame) : 0.0; d["min_fame"] = fxd(w.P.dir_min_fame);
    chr::i64 host = 0;                                       // the price in the treasury's coin, and the men it calls up
    d["cost"] = (int64_t)chr::fxl_floor(chr::directive_cost(w, fid, k, &host)); d["host"] = (int64_t)host;
    if (k >= chr::DIR_WORKS_ROOFS && k <= chr::DIR_WORKS_BRIDGE && chr::id_type((chr::EntityId)settlement_id) == chr::T_SETTLEMENT && has_settlement(w, (chr::EntityId)settlement_id)) {   // §20.29
        d["cost"] = (int64_t)chr::fxl_floor(chr::works_cost(w, (chr::EntityId)settlement_id)); d["wanted"] = (int64_t)chr::works_wanted(w, (chr::EntityId)settlement_id);
    }
    if (const chr::Directive* a = fid ? w.directive_of(fid, k) : nullptr) { d["active_kind"] = String(chr::directive_kind_token(a->kind)); d["active_until"] = (int64_t)a->until; }
    return d;
}
// The realms bordering the actor's realm (a declare-war directive's targets): one row per realm, ascending id, with
// the lowest-id town of theirs on the border. {realm, realm_name, settlement, town, at_war, pacted, check}
Array Chronicle::war_targets(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size()) return out;
    const chr::Faction& f = w.faction(fid);
    if (!(f.flags & chr::FF_ALIVE)) return out;
    std::map<chr::EntityId, chr::EntityId> border;          // realm -> lowest-id border town
    for (chr::EntityId s : f.settlements)
        for (chr::u32 j : w.routes[chr::id_index(s)]) {
            const chr::EntityId o = w.settlements[j].owner;
            if (!o || o == fid || !(w.faction(o).flags & chr::FF_ALIVE) || w.faction(o).kind != chr::FK_REALM) continue;
            const chr::EntityId town = w.settlements[j].id;
            auto it = border.find(o);
            if (it == border.end() || town < it->second) border[o] = town;
        }
    for (const auto& kv : border) {
        Dictionary d;
        d["realm"] = (int64_t)kv.first; d["realm_name"] = S(theme::realm_name(w, kv.first));
        d["settlement"] = (int64_t)kv.second; d["town"] = S(theme::town(w, kv.second));
        d["at_war"] = w.at_war(fid, kv.first); d["pacted"] = w.pacted(fid, kv.first);
        const chr::DirectiveReject r = chr::directive_check(w, (chr::EntityId)actor_id, fid, chr::DIR_DECLARE_WAR, kv.second);
        d["ok"] = r == chr::DR_OK; d["reason"] = String(chr::directive_reject_token(r));
        chr::i64 host = 0;
        d["cost"] = (int64_t)chr::fxl_floor(chr::directive_cost(w, fid, chr::DIR_DECLARE_WAR, &host)); d["host"] = (int64_t)host;
        // cloud U: the price in numbers, before the click (the host raised now at 2 coin a man; its upkeep a week;
        // the treasury a second war needs; the enemy's own levy, which answers in arms).
        const int64_t levy = chr::war_levy_estimate(w, fid);
        const int64_t men = levy + (f.army && chr::id_index(f.army) < w.parties.size() && (w.party(f.army).flags & chr::PTF_ALIVE) ? (int64_t)w.party(f.army).troops : 0);
        d["levy"] = levy; d["cost_now"] = levy * 2; d["upkeep_week"] = (int64_t)(chr::fxl_floor(chr::fxl_mul(chr::fxl_from_int(men * 7), w.P.war_upkeep))); d["feed_need"] = chr::war_feed_need(w, fid);
        d["treasury"] = (int64_t)(f.treasury >> 16); d["wars"] = (int64_t)f.wars.size();
        d["enemy_levy"] = chr::war_levy_estimate(w, kv.first, true);
        // The neighbours who would answer beside it: [{realm, realm_name, men}] (the same rule the march applies).
        Array answer;
        for (chr::EntityId x : chr::war_answerers(w, fid, kv.first)) {
            Dictionary a;
            a["realm"] = (int64_t)x; a["realm_name"] = S(theme::realm_name(w, x)); a["men"] = (int64_t)chr::war_answer_men(w, x);
            answer.push_back(a);
        }
        // A small crown's league against it: who would come if called (or is bound already), at what price.
        const chr::LeagueCall lc = chr::league_check(w, fid, kv.first);
        Array would, bound;
        const std::vector<chr::EntityId> in = chr::league_with(w, fid, kv.first);
        for (int pass = 0; pass < 2; ++pass)                 // only those who would march are named; the rest man walls
            for (chr::EntityId x : chr::league_marchers(w, pass ? in : lc.partners)) {
                Dictionary a;
                a["realm"] = (int64_t)x; a["realm_name"] = S(theme::realm_name(w, x)); a["men"] = (int64_t)chr::war_answer_men(w, x);
                (pass ? bound : would).push_back(a);
            }
        d["league_realms"] = (int64_t)(in.empty() ? lc.partners.size() : in.size());
        const bool crown = f.leader == p->id;
        d["league_ok"] = crown && lc.why == chr::DR_OK; d["league_reason"] = String(chr::directive_reject_token(crown ? lc.why : chr::DR_NOT_RULER));
        d["league_would"] = would; d["league"] = bound; d["league_cost"] = (int64_t)chr::fxl_floor(lc.cost);
        d["answer"] = answer; d["own_men"] = men;
        out.push_back(d);
    }
    return out;
}
// cloud U: one row per war of the actor's realm: {realm, realm_name, town, town_name, score, won, lost, took, gave,
// days, decree (a decree began it), upkeep_day, enemy_army, terms: [{kind, token, ok, reason, amount, town, town_name}]}.
Array Chronicle::war_terms(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size()) return out;
    const chr::Faction& f = w.faction(fid);
    if (!(f.flags & chr::FF_ALIVE)) return out;
    for (const chr::War& war : f.wars) {
        const chr::EntityId e = war.other;
        if (!e || chr::id_index(e) >= w.factions.size() || !(w.faction(e).flags & chr::FF_ALIVE)) continue;
        chr::EntityId town = 0;                                 // the enemy town the terms name: its nearest to our capital
        int64_t bd = -1;
        const chr::Settlement* cap = chr::id_index(f.capital) < w.settlements.size() ? &w.settlement(f.capital) : nullptr;
        for (chr::EntityId s : w.faction(e).settlements) {
            if (s == w.faction(e).capital && w.faction(e).settlements.size() > 1) continue;
            const chr::Settlement& st = w.settlement(s);
            const int64_t dx = cap ? (int64_t)st.x - cap->x : 0, dz = cap ? (int64_t)st.z - cap->z : 0, d2 = dx * dx + dz * dz;
            if (bd < 0 || d2 < bd) { bd = d2; town = s; }
        }
        if (!town) continue;
        Dictionary d;
        chr::i32 won = 0, lost = 0, took = 0, gave = 0;
        d["score"] = (int64_t)chr::war_score(w, fid, e, &won, &lost, &took, &gave);
        d["won"] = (int64_t)won; d["lost"] = (int64_t)lost; d["took"] = (int64_t)took; d["gave"] = (int64_t)gave;
        d["realm"] = (int64_t)e; d["realm_name"] = S(theme::realm_name(w, e));
        d["town"] = (int64_t)town; d["town_name"] = S(theme::town(w, town));
        d["days"] = (int64_t)((w.tick - war.since) / chr::TICKS_PER_DAY); d["since"] = (int64_t)war.since;
        // Why (SPEC_LEDGER V155): the grievance the war names, as its event kind, place and year, whether it was theirs, and the temper
        // of the ruler who declared it, the strongest of his that makes for war.
        if (war.cause && chr::id_index(war.cause) < w.events.size()) {
            const chr::Event& we = w.event(war.cause);
            const chr::EntityId by = we.kind == chr::EK_WAR_DECLARED ? we.actors[0].id : 0;
            d["declared_by"] = (int64_t)by;
            if (we.causes[0] && chr::id_index(we.causes[0]) < w.events.size()) {
                const chr::Event& g = w.event(we.causes[0]);
                d["why_kind"] = (int64_t)g.kind; d["why_subkind"] = (int64_t)g.subkind; d["why_year"] = (int64_t)chr::year_of(g.tick);
                d["why_town"] = g.place && chr::id_type(g.place) == chr::T_SETTLEMENT ? S(theme::town(w, g.place)) : String();
                if (g.kind == chr::EK_POLICY_ENACTED && g.subkind == chr::DIR_SEND_HOME && g.payload[1] >= chr::DIR_BEAR_AS_IS) {     // a man carried that answer (cloud W)
                    d["why_bearer"] = (int64_t)g.actors[0].id; d["why_way"] = String(chr::directive_kind_token((chr::u8)g.payload[1]));
                    d["why_mine"] = g.actors[0].id == (chr::EntityId)actor_id;
                }
                d["why_ours"] = g.actors[0].id == by;                 // the grievance is a deed of the declaring realm's own (an old victory)
            }
            const chr::EntityId rl = we.actors[2].id;
            if (rl && w.person_exists(rl)) {
                const chr::Person& r = w.person(rl);
                static const std::pair<int, const char*> kT[] = {{chr::T_GREEDY, "greedy"}, {chr::T_AMBITIOUS, "ambitious"}, {chr::T_BOLD, "bold"}, {chr::T_HOT, "hot"}, {chr::T_PIOUS, "pious"}, {chr::T_LOYAL, "loyal"}};
                int best = 15; const char* t = "plain";
                for (auto& k : kT) if (r.traits[k.first] > best) { best = r.traits[k.first]; t = k.second; }
                d["why_temper"] = String(t); d["why_ruler"] = S(theme::person_name(w, rl));
            }
        }
        d["decree"] = chr::directive_war(w, fid, e); d["upkeep_day"] = chr::war_upkeep_day(w, fid);
        d["enemy_army"] = (int64_t)w.faction(e).army;
        d["levy_cost"] = (int64_t)chr::war_levy_cost(w, fid, war.since);
        // Until the march of a decree war: when it is, and who would answer beside the enemy.
        Array answer;
        for (const chr::Directive& dv : w.directives)
            if (dv.faction == fid && dv.kind == chr::DIR_DECLARE_WAR && chr::directive_war(w, fid, e) && w.settlement(dv.target).owner == e) {
                d["march_tick"] = (int64_t)chr::war_march_tick(w, dv.since);
                if (w.tick < chr::war_march_tick(w, dv.since))
                    for (chr::EntityId x : chr::war_answerers(w, fid, e)) {
                        Dictionary a;
                        a["realm"] = (int64_t)x; a["realm_name"] = S(theme::realm_name(w, x)); a["men"] = (int64_t)chr::war_answer_men(w, x);
                        answer.push_back(a);
                    }
            }
        d["answer"] = answer;
        // A war their ruler brought to a player's realm: the morning it marches, and who would stand beside us.
        Array beside;
        for (const chr::Directive& dv : w.directives)
            if (dv.faction == e && dv.kind == chr::DIR_DECLARE_WAR && chr::directive_war(w, e, fid) && w.settlement(dv.target).owner == fid) {
                d["brought"] = true;
                d["march_tick"] = (int64_t)chr::war_march_tick(w, dv.since);
                if (w.tick >= chr::war_march_tick(w, dv.since)) continue;
                std::vector<chr::EntityId> come = chr::war_answerers(w, e, fid);
                for (chr::EntityId x : chr::defenders_of(w, fid, e))
                    if (std::find(come.begin(), come.end(), x) == come.end()) come.push_back(x);
                for (chr::EntityId x : come) {
                    Dictionary a;
                    a["realm"] = (int64_t)x; a["realm_name"] = S(theme::realm_name(w, x)); a["men"] = (int64_t)chr::war_answer_men(w, x);
                    beside.push_back(a);
                }
            }
        d["beside"] = beside;
        Array terms;
        for (int k = chr::DIR_TERMS_WHITE; k < chr::DIR_CALL_LEAGUE; ++k) {
            const chr::WarTerms t = chr::terms_check(w, fid, (chr::u8)k, town);
            chr::DirectiveReject r = t.why;
            if (r == chr::DR_OK && f.leader != (chr::EntityId)actor_id) r = chr::DR_NOT_RULER;
            Dictionary row;
            row["kind"] = (int64_t)k; row["token"] = String(chr::directive_kind_token((chr::u8)k));
            row["ok"] = r == chr::DR_OK; row["reason"] = String(chr::directive_reject_token(r));
            row["amount"] = t.amount; row["town"] = (int64_t)t.town; row["town_name"] = t.town ? S(theme::town(w, t.town)) : String();
            terms.push_back(row);
        }
        d["terms"] = terms;
        out.push_back(d);
    }
    return out;
}

// cloud U: the courts the actor's realm may send envoys to (its neighbours and its friends): {realm, realm_name, town, ruler_name, opinion,
// wants (what a pact asks), pact (sworn), at_war, men, gift_ok, gift_reason, gift_cost, gift_again (tick), pact_ok, pact_reason}.
Array Chronicle::envoys(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || w.faction(fid).leader != (chr::EntityId)actor_id) return out;
    std::vector<chr::EntityId> courts = chr::pact_friends(w, fid);
    const std::vector<chr::EntityId> friends = courts;
    for (chr::EntityId s : w.faction(fid).settlements)
        for (chr::u32 j : w.routes[chr::id_index(s)]) {
            const chr::EntityId o = w.settlements[j].owner;
            if (o && o != fid && (w.faction(o).flags & chr::FF_ALIVE) && w.faction(o).kind == chr::FK_REALM) courts.push_back(o);
        }
    std::sort(courts.begin(), courts.end()); courts.erase(std::unique(courts.begin(), courts.end()), courts.end());
    for (chr::EntityId o : courts) {
        const chr::Faction& of = w.faction(o);
        if (of.settlements.empty()) continue;
        const chr::Envoy g = chr::envoy_check(w, fid, o, chr::DIR_ENVOY_GIFT), q = chr::envoy_check(w, fid, o, chr::DIR_ENVOY_PACT);
        Dictionary d;
        d["realm"] = (int64_t)o; d["realm_name"] = S(theme::realm_name(w, o)); d["town"] = (int64_t)of.settlements[0];
        d["ruler_name"] = of.leader ? S(theme::person_name(w, of.leader)) : String();
        d["opinion"] = (int64_t)q.opinion; d["wants"] = (int64_t)q.wants; d["men"] = (int64_t)chr::war_power(w, o); d["at_war"] = w.at_war(fid, o);
        d["pact"] = std::find(friends.begin(), friends.end(), o) != friends.end();
        d["gift_ok"] = g.why == chr::DR_OK; d["gift_reason"] = String(chr::directive_reject_token(g.why)); d["gift_cost"] = (int64_t)chr::fxl_floor(g.cost); d["gift_again"] = (int64_t)g.again;
        d["pact_ok"] = q.why == chr::DR_OK; d["pact_reason"] = String(chr::directive_reject_token(q.why));
        out.push_back(d);
    }
    return out;
}

// cloud U: the embassies that wait for the actor's answer (only a ruler has any): {realm, realm_name, ruler_name, town, demand, coin,
// treasury, men, our_men, since, until}.
Array Chronicle::embassies(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || w.faction(fid).leader != (chr::EntityId)actor_id) return out;
    for (const chr::Embassy& e : chr::embassies(w, fid)) {
        const chr::Faction& of = w.faction(e.from);
        if (of.settlements.empty()) continue;
        Dictionary d;
        d["realm"] = (int64_t)e.from; d["realm_name"] = S(theme::realm_name(w, e.from)); d["ruler_name"] = of.leader ? S(theme::person_name(w, of.leader)) : String();
        d["town"] = (int64_t)of.settlements[0]; d["demand"] = e.demand; d["coin"] = (int64_t)e.coin; d["treasury"] = (int64_t)chr::fxl_floor(w.faction(fid).treasury);  // theme-lint: ok (field token)
        d["men"] = (int64_t)chr::war_power(w, e.from); d["our_men"] = (int64_t)chr::war_power(w, fid);
        d["since"] = (int64_t)e.since; d["until"] = (int64_t)e.until;
        out.push_back(d);
    }
    return out;
}

// cloud W: the tributes asked of the ruler the actor serves (who is no player), for the man who carries the answer: as embassies, and
// {pays (that ruler's answer, fixed), our_ruler, our_ruler_name, capital}. Answered by submit_directive with the kinds bear_*.
Array Chronicle::court_embassies(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || !w.faction(fid).leader || w.is_player(w.faction(fid).leader) || w.P.court_subjects <= 0) return out;
    for (const chr::Embassy& e : chr::embassies(w, fid)) {
        const chr::Faction& of = w.faction(e.from);
        if (of.settlements.empty() || !e.demand) continue;
        Dictionary d;
        d["realm"] = (int64_t)e.from; d["realm_name"] = S(theme::realm_name(w, e.from)); d["ruler_name"] = of.leader ? S(theme::person_name(w, of.leader)) : String();
        d["town"] = (int64_t)of.settlements[0]; d["demand"] = e.demand; d["coin"] = (int64_t)e.coin; d["treasury"] = (int64_t)chr::fxl_floor(w.faction(fid).treasury);  // theme-lint: ok (field token)
        d["men"] = (int64_t)chr::war_power(w, e.from); d["our_men"] = (int64_t)chr::war_power(w, fid);
        d["since"] = (int64_t)e.since; d["until"] = (int64_t)e.until;
        d["pays"] = chr::court_pays(w, fid, e); d["our_ruler"] = (int64_t)w.faction(fid).leader; d["our_ruler_name"] = S(theme::person_name(w, w.faction(fid).leader));
        d["capital"] = (int64_t)w.faction(fid).capital; d["cp_per_coin"] = (int64_t)w.P.tax_cp_per_coin;  // theme-lint: ok (field token)
        out.push_back(d);
    }
    return out;
}

// cloud U: the calls to arms the actor's realm has not answered (only a ruler is called): {partner, partner_name, threat, threat_name,
// town (of the threat; what a declare_war or leave_league decree names), men (the partner's), threat_men, our_men, until}.
Array Chronicle::war_calls(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || w.faction(fid).leader != (chr::EntityId)actor_id) return out;
    for (const chr::WarCall& k : chr::war_calls(w, fid)) {
        if (w.faction(k.threat).settlements.empty()) continue;
        Dictionary d;
        d["partner"] = (int64_t)k.partner; d["partner_name"] = S(theme::realm_name(w, k.partner));
        d["threat"] = (int64_t)k.threat; d["threat_name"] = S(theme::realm_name(w, k.threat));
        d["town"] = (int64_t)w.faction(k.threat).settlements[0];
        d["men"] = (int64_t)chr::war_power(w, k.partner); d["threat_men"] = (int64_t)chr::war_power(w, k.threat); d["our_men"] = (int64_t)chr::war_power(w, fid);
        d["since"] = (int64_t)k.since; d["until"] = (int64_t)k.until; d["pact"] = k.pact;
        d["bound"] = (int64_t)chr::league_with(w, fid, k.threat).size();
        const chr::DirectiveReject r = chr::directive_check(w, (chr::EntityId)actor_id, fid, chr::DIR_DECLARE_WAR, w.faction(k.threat).settlements[0]);
        d["ok"] = r == chr::DR_OK; d["reason"] = String(chr::directive_reject_token(r));
        d["feed_need"] = (int64_t)chr::war_feed_need(w, fid);
        out.push_back(d);
    }
    return out;
}

Array Chronicle::get_directives() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (const chr::Directive& x : w.directives) {
        Dictionary d;
        d["faction"] = (int64_t)x.faction; d["realm_name"] = S(theme::realm_name(w, x.faction));
        d["kind"] = (int64_t)x.kind; d["kind_token"] = String(chr::directive_kind_token(x.kind));
        d["issuer"] = (int64_t)x.issuer; d["issuer_name"] = S(theme::person_name(w, x.issuer));
        d["since"] = (int64_t)x.since; d["until"] = (int64_t)x.until; d["event"] = (int64_t)x.event;
        d["days_left"] = (int64_t)std::max<chr::Tick>(0, (x.until - w.tick + chr::TICKS_PER_DAY - 1) / chr::TICKS_PER_DAY);
        d["target"] = (int64_t)x.target; d["target_name"] = x.target ? S(theme::town(w, x.target)) : String();
        out.push_back(d);
    }
    return out;
}
Dictionary Chronicle::get_realm_policy(int64_t faction_id) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    const chr::EntityId fid = (chr::EntityId)faction_id;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size()) return d;
    const chr::Faction& f = w.faction(fid);
    d["faction"] = (int64_t)fid; d["name"] = S(theme::realm_name(w, fid)); d["alive"] = (f.flags & chr::FF_ALIVE) != 0;
    d["treasury"] = (double)f.treasury / 65536.0;
    d["tax_rate"] = fxd(chr::realm_tax_rate(w, f));
    const bool army = f.army && chr::id_index(f.army) < w.parties.size() && (w.party(f.army).flags & chr::PTF_ALIVE);
    d["army"] = army ? (int64_t)f.army : (int64_t)0; d["army_troops"] = army ? (int64_t)w.party(f.army).troops : (int64_t)0;
    d["wars"] = (int64_t)f.wars.size(); d["cohesion"] = fxd(f.cohesion); d["legitimacy"] = fxd(f.legitimacy);
    d["capital"] = (int64_t)f.capital;
    if (f.capital && chr::id_index(f.capital) < w.settlements.size()) d["capital_walls"] = (int64_t)w.settlement(f.capital).walls;
    // "directives": every decree the realm holds (one per kind, per town for walls and wars); "directive": the first.
    Array all;
    for (const chr::Directive& x : w.directives) {
        if (x.faction != fid) continue;
        Dictionary a;
        a["kind"] = (int64_t)x.kind; a["kind_token"] = String(chr::directive_kind_token(x.kind));
        a["issuer"] = (int64_t)x.issuer; a["issuer_name"] = S(theme::person_name(w, x.issuer));
        a["since"] = (int64_t)x.since; a["until"] = (int64_t)x.until; a["target"] = (int64_t)x.target;
        a["days_left"] = (int64_t)std::max<chr::Tick>(0, (x.until - w.tick + chr::TICKS_PER_DAY - 1) / chr::TICKS_PER_DAY);
        if (all.is_empty()) d["directive"] = a;
        all.push_back(a);
    }
    d["directives"] = all;
    return d;
}
Array Chronicle::directive_rejections(int64_t since_index) const {
    Array out;
    if (!ok()) return out;
    const std::vector<chr::i64>& g = ch_->world().diagnostics;
    for (size_t i = since_index < 0 ? 0 : (size_t)since_index * 4; i + 3 < g.size(); i += 4) {
        if (g[i + 3] < 100 || g[i + 3] >= 200) continue;   // directive rejections carry 100 + DirectiveReject
        Dictionary d;
        d["index"] = (int64_t)(i / 4); d["tick"] = (int64_t)g[i]; d["slot"] = (int64_t)g[i + 1]; d["seq"] = (int64_t)g[i + 2];
        d["reason_code"] = (int64_t)(g[i + 3] - 100); d["reason"] = String(chr::directive_reject_token((chr::u8)(g[i + 3] - 100)));
        out.push_back(d);
    }
    return out;
}
PackedStringArray Chronicle::directive_kinds() const {
    PackedStringArray out;
    for (int k = 0; k < chr::DIR_COUNT; ++k) out.push_back(String(chr::directive_kind_token((chr::u8)k)));
    return out;
}

// ---- the instanced battle (GAME_PLAN §4.5): submit journals an OP_P_BATTLE PlayerCommand (open / close) ----
bool Chronicle::submit_battle(int64_t actor_id, int64_t slot, int64_t our_army, int64_t enemy_army, int64_t phase_outcome,
                              int64_t counts, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_BATTLE;
    pc.args[0] = our_army; pc.args[1] = enemy_army; pc.args[2] = phase_outcome; pc.args[3] = counts;
    ch_->submit_command(pc, next_arrival());
    return true;
}
Array Chronicle::battle_rejections(int64_t since_index) const {
    Array out;
    if (!ok()) return out;
    static const char* why[] = {"ok", "not_player", "bad_army", "not_at_war", "in_battle", "not_open", "no_siege", "refused"};
    const std::vector<chr::i64>& g = ch_->world().diagnostics;
    for (size_t i = since_index < 0 ? 0 : (size_t)since_index * 4; i + 3 < g.size(); i += 4) {
        if (g[i + 3] < 200 || g[i + 3] > 207) continue;     // battle rejections carry 200 + code
        Dictionary d;
        d["index"] = (int64_t)(i / 4); d["tick"] = (int64_t)g[i]; d["slot"] = (int64_t)g[i + 1]; d["seq"] = (int64_t)g[i + 2];
        d["reason_code"] = (int64_t)(g[i + 3] - 200); d["reason"] = String(why[g[i + 3] - 200]);
        out.push_back(d);
    }
    return out;
}

// ---- tax at the collector (SIM_CONTRACT §20.10): submit journals an OP_P_TAX PlayerCommand ----
bool Chronicle::submit_tax(int64_t actor_id, int64_t slot, int64_t realm_id, int64_t paid_cp, int64_t outcome, int64_t settlement_id,
                           int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_TAX;
    pc.args[0] = realm_id; pc.args[1] = paid_cp; pc.args[2] = outcome; pc.args[3] = settlement_id;
    ch_->submit_command(pc, next_arrival());
    return true;
}
Array Chronicle::tax_rejections(int64_t since_index) const {
    Array out;
    if (!ok()) return out;
    const std::vector<chr::i64>& g = ch_->world().diagnostics;
    for (size_t i = since_index < 0 ? 0 : (size_t)since_index * 4; i + 3 < g.size(); i += 4) {
        if (g[i + 3] <= 300 || g[i + 3] >= 300 + chr::TR_COUNT) continue;   // tax rejections carry 300 + TaxReject
        Dictionary d;
        d["index"] = (int64_t)(i / 4); d["tick"] = (int64_t)g[i]; d["slot"] = (int64_t)g[i + 1]; d["seq"] = (int64_t)g[i + 2];
        d["reason_code"] = (int64_t)(g[i + 3] - 300); d["reason"] = String(chr::tax_reject_token((chr::u8)(g[i + 3] - 300)));
        out.push_back(d);
    }
    return out;
}
int64_t Chronicle::opinion_of(int64_t who, int64_t whom) const {
    if (!ok()) return 0;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)who);
    return p && (p->flags & chr::PF_ALIVE) ? (int64_t)w.opinion(*p, (chr::EntityId)whom) : 0;
}
Dictionary Chronicle::realm_standing(int64_t realm_id, int64_t person_id) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    const chr::TaxStanding st = chr::tax_standing(w, (chr::EntityId)realm_id, (chr::EntityId)person_id);
    d["ruler"] = (int64_t)st.ruler; d["officers_mean"] = (int64_t)st.mean; d["officers"] = (int64_t)st.officers;
    d["cp_per_coin"] = (int64_t)w.P.tax_cp_per_coin; d["refuse_unrest"] = fxd(w.P.tax_refuse_unrest);  // theme-lint: ok (field token)
    d["refuse_opinion"] = (int64_t)w.P.tax_refuse_opinion;
    return d;
}

// ---- a town that has risen for bread (OP_P_RIOT, SIM_CONTRACT §20.28) ----
bool Chronicle::submit_riot(int64_t actor_id, int64_t slot, int64_t settlement_id, int64_t way, int64_t amount, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_RIOT;
    pc.args[0] = settlement_id; pc.args[1] = way; pc.args[2] = amount; pc.args[3] = 0;
    ch_->submit_command(pc, next_arrival());
    return true;
}
String Chronicle::riot_check(int64_t actor_id, int64_t settlement_id, int64_t way, int64_t amount) const {
    if (!ok()) return "no_world";
    return String(chr::riot_reject_token(chr::riot_check(ch_->world(), (chr::EntityId)actor_id, (chr::EntityId)settlement_id, way, amount)));
}
Dictionary Chronicle::riot_state(int64_t settlement_id, int64_t pledge_cp) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::RiotState st = chr::riot_state(ch_->world(), (chr::EntityId)settlement_id, pledge_cp);
    if (!st.rose) return d;
    d["rose"] = (int64_t)st.rose; d["since"] = (int64_t)st.since; d["until"] = (int64_t)st.until; d["ruler"] = (int64_t)st.ruler;
    d["from"] = (int64_t)st.from; d["load"] = (int64_t)st.load; d["days"] = (int64_t)st.days;
    const chr::World& w = ch_->world();                              // whoever speaks for them (§20.30): a commoner, who is not raised by asking
    const auto [hid, mi] = chr::riot_voice(w, (chr::EntityId)settlement_id, st.rose, w.event(st.rose).tick);
    if (hid) {
        const chr::Person p = w.member_person(hid, mi);
        if (p.id) { Dictionary v; v["id"] = (int64_t)p.id; v["name"] = S(theme::given_name(p.name_seed)); v["age"] = (int64_t)w.age_years(p.birth_tick); v["sex"] = (int64_t)p.sex; d["voice"] = v; }
    }
    return d;
}

// ---- whoever spoke for a risen town before the bench (OP_P_TRIAL, SIM_CONTRACT §20.30) ----
bool Chronicle::submit_trial(int64_t actor_id, int64_t slot, int64_t settlement_id, int64_t verdict, int64_t side, int64_t amount, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_TRIAL;
    pc.args[0] = settlement_id; pc.args[1] = verdict; pc.args[2] = side; pc.args[3] = amount;
    ch_->submit_command(pc, next_arrival());
    return true;
}
String Chronicle::trial_check(int64_t actor_id, int64_t settlement_id, int64_t verdict, int64_t side, int64_t amount) const {
    if (!ok()) return "no_world";
    return String(chr::trial_reject_token(chr::trial_check(ch_->world(), (chr::EntityId)actor_id, (chr::EntityId)settlement_id, verdict, side, amount)));
}
Dictionary Chronicle::trial_state(int64_t settlement_id) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    const chr::TrialState st = chr::trial_state(w, (chr::EntityId)settlement_id);
    if (!st.called) return d;
    d["called"] = (int64_t)st.called; d["who"] = (int64_t)st.who; d["who_name"] = S(theme::person_name(w, st.who)); d["ruler"] = (int64_t)st.ruler; d["ruler_name"] = S(theme::person_name(w, st.ruler));
    d["day"] = (int64_t)st.day; d["how"] = (int64_t)st.how; d["weight"] = (int64_t)st.weight;
    if (const chr::Person* p = w.find_person(st.who)) { d["age"] = (int64_t)w.age_years(p->birth_tick); d["sex"] = (int64_t)p->sex; d["alive"] = (p->flags & chr::PF_ALIVE) != 0; }
    return d;
}

// ---- a player's place (OP_P_PLACE, SIM_CONTRACT §20.19, chronicle/src/places.cpp) ----
static std::vector<chr::i64> place_words(int64_t action, const PackedInt64Array& args, const String& name) {
    std::vector<chr::i64> v;
    for (int64_t i = 0; i < args.size(); ++i) v.push_back(args[i]);
    if (action == chr::PLA_FOUND) v.resize(4, 0);
    if (action == chr::PLA_FOUND || action == chr::PLA_RENAME) {
        const CharString u = name.utf8();
        for (chr::i64 x : chr::pack_place_name(std::string(u.get_data()))) v.push_back(x);
        if (u.length() > 40) v.back() = 1;                          // too long: a control byte, so the check refuses the name
    }
    return v;
}
bool Chronicle::submit_place(int64_t actor_id, int64_t slot, int64_t place_id, int64_t action, const PackedInt64Array& args, const String& name,
                             int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254 || action <= 0 || action >= chr::PLA_COUNT) return false;
    ch_->submit_place((chr::u8)slot, (chr::EntityId)actor_id, (chr::u32)client_seq, (chr::EntityId)place_id, (chr::u8)action,
                      place_words(action, args, name), next_arrival());
    return true;
}
String Chronicle::place_check(int64_t actor_id, int64_t place_id, int64_t action, const PackedInt64Array& args, const String& name) const {
    if (!ok()) return String("no_actor");
    const chr::u8 act = action > 0 && action < chr::PLA_COUNT ? (chr::u8)action : (chr::u8)chr::PLA_NONE;
    return String(chr::place_reject_token(chr::place_check(ch_->world(), (chr::EntityId)actor_id, (chr::EntityId)place_id, act, place_words(action, args, name))));
}
Array Chronicle::place_rejections(int64_t since_index) const {
    Array out;
    if (!ok()) return out;
    const std::vector<chr::i64>& g = ch_->world().diagnostics;
    for (size_t i = since_index < 0 ? 0 : (size_t)since_index * 4; i + 3 < g.size(); i += 4) {
        if (g[i + 3] <= 600 || g[i + 3] >= 600 + chr::PX_COUNT) continue;
        Dictionary d;
        d["index"] = (int64_t)(i / 4); d["tick"] = (int64_t)g[i]; d["slot"] = (int64_t)g[i + 1]; d["seq"] = (int64_t)g[i + 2];
        d["reason"] = String(chr::place_reject_token((chr::u8)(g[i + 3] - 600)));
        out.push_back(d);
    }
    return out;
}
Array Chronicle::get_places() const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    for (const chr::Place& p : w.places) {
        const chr::Settlement& s = w.settlement(p.settlement);
        Dictionary d;
        d["id"] = (int64_t)p.settlement; d["name"] = S(theme::town(w, p.settlement)); d["slot"] = (int64_t)p.slot; d["founder"] = (int64_t)p.founder;
        d["since"] = (int64_t)p.since; d["x"] = (int64_t)s.x; d["z"] = (int64_t)s.z;
        d["homes"] = (int64_t)p.homes; d["hearth"] = p.hearth != 0; d["fenced"] = p.fenced != 0; d["road_m"] = (int64_t)p.road_m;
        d["population"] = (int64_t)s.population; d["households"] = (int64_t)s.households.size();
        d["came"] = (int64_t)p.came; d["left"] = (int64_t)p.left;
        d["last_came"] = (int64_t)p.last_came; d["last_left"] = (int64_t)p.last_left; d["last_raid"] = (int64_t)p.last_raid; d["last_help"] = (int64_t)p.last_help;
        d["safety"] = fxd(s.safety); d["unrest"] = fxd(s.unrest); d["prosperity"] = fxd(s.prosperity);
        const double food = (double)(s.stock[chr::GOOD_STAPLE] + s.stock[chr::GOOD_FARE]) / 65536.0;
        d["food"] = food; d["food_days"] = s.population ? food / (double)s.population : food / 4.0;   // an empty place: for the next four mouths
        const chr::u8 n = chr::place_needs(w, p);
        static const char* kNeed[] = {"hearth", "homes", "food", "safety", "road", "nobody"};
        PackedStringArray needs;
        for (int k = 0; k < 6; ++k) if (n & (1u << k)) needs.push_back(String(kNeed[k]));
        d["needs"] = needs;
        d["owner"] = (int64_t)s.owner; d["owner_name"] = s.owner ? S(theme::realm_name(w, s.owner)) : String();
        d["levy_month"] = s.owner ? fxd(chr::realm_tax_rate(w, w.faction(s.owner))) * fxd(s.prosperity) * (double)s.population : 0.0;   // coin
        d["levy_cp"] = (double)d["levy_month"] * (double)w.P.tax_cp_per_coin;
        d["culture"] = (int64_t)s.culture;
        Array hh;
        for (chr::EntityId hid : s.households) {
            const chr::Household& h = w.household(hid);
            Dictionary e;
            e["id"] = (int64_t)hid; e["good"] = String(theme::good_theme_id(h.good)); e["role"] = String(theme::role_name(h.role));
            e["culture"] = (int64_t)h.culture;
            Array ms;
            for (const chr::Member& m : h.members) {
                Dictionary md;
                md["age"] = (int64_t)w.age_years(m.birth_tick); md["sex"] = (int64_t)m.sex; md["role"] = String(theme::role_name(m.role));
                ms.push_back(md);
            }
            e["members"] = ms; e["reason"] = String("none"); e["from"] = (int64_t)0; e["from_name"] = String(); e["since"] = (int64_t)h.created;
            for (const chr::Settler& st : p.settlers) if (st.household == hid) {
                e["reason"] = String(chr::place_reason_token(st.reason)); e["from"] = (int64_t)st.from; e["from_name"] = S(theme::town(w, st.from));
                e["since"] = (int64_t)st.tick; e["event"] = (int64_t)st.event;
            }
            hh.push_back(e);
        }
        d["people"] = hh;
        out.push_back(d);
    }
    return out;
}

// ---- plots against a ruler (OP_P_PLOT, §20.12): submit journals the PlayerCommand; the reads are views ----
bool Chronicle::submit_plot(int64_t actor_id, int64_t slot, int64_t action, int64_t target_id, int64_t amount_cp, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254 || action <= chr::PA_NONE || action >= chr::PA_COUNT) return false;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_PLOT;
    pc.args[0] = p ? (int64_t)p->liege : 0;                // the realm the actor is sworn to
    pc.args[1] = action; pc.args[2] = target_id; pc.args[3] = amount_cp;
    ch_->submit_command(pc, next_arrival());
    return true;
}
Dictionary Chronicle::plot_check(int64_t actor_id, int64_t action, int64_t target_id, int64_t amount_cp) const {
    Dictionary d;
    if (!ok()) { d["ok"] = false; d["reason"] = "no_world"; d["reason_code"] = -1; return d; }
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    const chr::u8 a = (action > 0 && action < chr::PA_COUNT) ? (chr::u8)action : (chr::u8)chr::PA_NONE;
    const chr::PlotReject r = chr::plot_check(w, (chr::EntityId)actor_id, fid, a, (chr::EntityId)target_id, amount_cp);
    d["ok"] = r == chr::PR_OK; d["reason"] = String(chr::plot_reject_token(r)); d["reason_code"] = (int64_t)r;
    d["faction"] = (int64_t)fid; d["action"] = (int64_t)a; d["action_token"] = String(chr::plot_action_token(a));
    return d;
}
// The slot person's plot as the war-council table reads it: the realm, its ruler, the plot (in it or the realm's),
// who leads and who would sit, its people and the odds of a strike or a rising (0..1), the standing (1..4), the
// court's regard (-1..1), and the person's own state (captive until, outlaw).
Dictionary Chronicle::plot_state(int64_t actor_id) const {
    Dictionary d;
    if (!ok()) return d;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    if (!p) return d;
    const chr::EntityId fid = p->liege;
    d["alive"] = (p->flags & chr::PF_ALIVE) != 0;
    d["captive"] = (p->flags & chr::PF_CAPTIVE) != 0;
    d["outlaw"] = (p->flags & chr::PF_OUTLAW) != 0;
    d["standing"] = fxd(chr::player_standing(w, (chr::EntityId)actor_id));
    d["realm"] = (int64_t)fid;
    d["release_tick"] = (int64_t)-1;
    {   // the sentence of a plotter found out, its end and its ways out (players.cpp plot_doom)
        static const char* kDoom[] = {"", "prison", "gallows", "exile"};
        const chr::PlotDoom q = chr::plot_doom(w, (chr::EntityId)actor_id);
        d["sentence"] = String(kDoom[q.kind & 3]);
        if (q.kind) {
            d["sentence_since"] = (int64_t)q.since; d["sentence_due"] = (int64_t)q.due;
            d["sentence_realm"] = (int64_t)q.realm; d["sentence_realm_name"] = S(theme::realm_name(w, q.realm));
            d["sentence_ruler_name"] = q.by && w.person_exists(q.by) ? S(theme::person_name(w, q.by)) : String();
            d["ransom_cp"] = (int64_t)q.ransom; d["pardon_cp"] = (int64_t)q.pardon; d["escape"] = fxd(q.escape); d["plea"] = fxd(q.plea);
            d["tried_escape"] = q.tried_escape; d["tried_plea"] = q.tried_plea; d["friends_asked"] = (int64_t)q.friends;
        }
    }
    for (size_t i = w.situations.size(); i-- > 0;) {
        const chr::Situation& s = w.situations[i];
        if (s.kind == chr::SK_PLOT && s.state != chr::SS_OPEN && (s.subjects[1] == (chr::EntityId)actor_id || s.subjects[2] == (chr::EntityId)actor_id)) {
            d["release_tick"] = (int64_t)s.due; break;
        }
    }
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || !(w.faction(fid).flags & chr::FF_ALIVE)) return d;
    const chr::Faction& f = w.faction(fid);
    d["realm_name"] = S(theme::realm_name(w, fid));
    d["ruler"] = (int64_t)f.leader; d["ruler_name"] = f.leader ? S(theme::person_name(w, f.leader)) : String();
    d["is_ruler"] = f.leader == (chr::EntityId)actor_id;
    d["legitimacy"] = fxd(f.legitimacy); d["cohesion"] = fxd(f.cohesion);
    const chr::PlotOdds o = chr::plot_odds(w, (chr::EntityId)actor_id, fid);
    d["plot"] = (int64_t)o.plot; d["in_plot"] = o.plot && p->plot == o.plot;
    d["leader"] = (int64_t)o.leader; d["leader_name"] = o.leader ? S(theme::person_name(w, o.leader)) : String();
    d["claimant"] = (int64_t)o.claimant; d["claimant_name"] = o.claimant ? S(theme::person_name(w, o.claimant)) : String();
    d["organizer"] = (int64_t)o.organizer; d["seat"] = (int64_t)o.seat;
    d["seat_name"] = o.seat ? S(theme::person_name(w, o.seat)) : String();
    d["members"] = (int64_t)o.members; d["officers"] = (int64_t)o.officers; d["officers_in"] = (int64_t)o.officers_in;
    d["share"] = fxd(o.share); d["court"] = fxd(o.court); d["might"] = fxd(o.might); d["guard"] = fxd(o.guard);
    d["strike"] = fxd(o.strike); d["revolt"] = fxd(o.revolt); d["lands"] = o.lands;
    // What a word in the ear tells (cloud U plot): how old it is, what the actor would suffer and be paid, whether its leader dares.
    static const char* kFate[] = {"gallows", "prison", "exile"};
    d["fate"] = String(kFate[chr::plot_fate(w, (chr::EntityId)actor_id, fid, o.leader == (chr::EntityId)actor_id)]);
    d["reward"] = (int64_t)chr::plot_reward(w, (chr::EntityId)actor_id, fid); d["cp_per_unit"] = (int64_t)w.P.tax_cp_per_coin;
    if (o.plot) {
        const chr::Situation& s = w.situation(o.plot);
        d["formed_tick"] = (int64_t)s.created; d["formed_event"] = (int64_t)s.event;
        d["leak"] = fxd(chr::plot_leak(w, s));
        // The wrong it began with (§20.22): none | passed_over | office_lost | taxes | kin_hanged | town_lost, and the event that did it.
        const bool wronged = s.event && w.event(s.event).kind == chr::EK_PLOT_FORMED && w.event(s.event).payload[0] > 0;
        d["grudge"] = String(chr::grudge_token(wronged ? (chr::u8)w.event(s.event).payload[0] : (chr::u8)0));
        d["grudge_event"] = (int64_t)(wronged ? w.event(s.event).causes[0] : 0);
        // To the ruler it plots against the odds are its leader's (his own standing is no help to them).
        if (f.leader == (chr::EntityId)actor_id && w.person_exists(o.leader)) d["strike"] = fxd(chr::plot_odds(w, o.leader, fid).strike);
        d["dares"] = chr::leader_dares(w, (chr::EntityId)actor_id, fid, s);
    }
    return d;
}
// The people of the plot in the actor's realm, its leader first: {person, name, role, office, residence, age, leader, player, family,
// ruler_opinion, my_opinion, traits, why}. `why`: what each holds against the ruler, heaviest first, from their own memory (the Facts
// their opinion is made of): {event, tick, kind, place, text, weight}.
Array Chronicle::plot_people(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* me = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = me ? me->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || !(w.faction(fid).flags & chr::FF_ALIVE)) return out;
    const chr::Faction& f = w.faction(fid);
    if (!f.plot) return out;
    const chr::EntityId lead = w.situation(f.plot).wanting[0];
    auto row = [&](const chr::Person& p) {
        Dictionary d;
        d["person"] = (int64_t)p.id; d["name"] = S(theme::person_name(w, p.id)); d["role"] = String(theme::role_name(p.role));
        d["office"] = (int64_t)p.office; d["residence"] = (int64_t)p.residence; d["age"] = (int64_t)w.age_years(p.birth_tick);
        d["leader"] = p.id == lead; d["player"] = (p.flags & chr::PF_PLAYER) != 0;
        d["family"] = f.leader && (p.spouse == f.leader || p.parent == f.leader || w.person(f.leader).parent == p.id);
        d["ruler_opinion"] = (int64_t)w.opinion(p, f.leader); d["my_opinion"] = (int64_t)w.opinion(p, (chr::EntityId)actor_id);
        PackedInt32Array t;
        for (int i = 0; i < chr::NUM_TRAITS; ++i) t.push_back(p.traits[i]);
        d["traits"] = t;
        d["grudge"] = String(chr::grudge_token(chr::grudge_of(w, p, w.tick).kind));      // a wrong of their own house (§20.22)
        std::vector<const chr::Fact*> bad;
        for (const auto& x : p.facts) if (x.subject == f.leader && x.valence < 0) bad.push_back(&x);
        auto weight = [](const chr::Fact& x) { return (int64_t)-x.valence * x.salience / 255; };
        std::sort(bad.begin(), bad.end(), [&](const chr::Fact* a, const chr::Fact* b) { return weight(*a) != weight(*b) ? weight(*a) > weight(*b) : a->event < b->event; });
        Array why;
        for (const chr::Fact* x : bad) {
            const chr::Event& e = w.event(x->event);
            Dictionary q;
            q["event"] = (int64_t)e.id; q["tick"] = (int64_t)e.tick; q["kind"] = (int64_t)e.kind; q["place"] = (int64_t)e.place;
            q["place_name"] = e.place && chr::id_type(e.place) == chr::T_SETTLEMENT ? S(theme::town(w, e.place)) : String();
            q["text"] = S(theme::describe(w, e)); q["weight"] = weight(*x);
            why.push_back(q);
        }
        d["why"] = why;
        out.push_back(d);
    };
    if (w.person_exists(lead)) row(w.person(lead));
    w.each_faction_living(fid, [&](const chr::Person& p) { if ((p.flags & chr::PF_ALIVE) && p.plot == f.plot && p.id != lead) row(p); });
    return out;
}
// Who would speak for a sentenced actor, the likeliest to be heard first, at most 8: {person, name, role, heard (0..1)}.
Array Chronicle::plot_friends(int64_t actor_id) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::PlotDoom q = chr::plot_doom(w, (chr::EntityId)actor_id);
    if (!q.kind) return out;
    std::vector<std::pair<chr::fx, chr::EntityId>> v;
    w.each_faction_living(q.realm, [&](const chr::Person& n) {
        const chr::fx a = chr::friend_heard(w, (chr::EntityId)actor_id, n.id);
        if (a > 0) v.push_back({a, n.id});
    });
    std::sort(v.begin(), v.end(), [](const auto& x, const auto& y) { return x.first != y.first ? x.first > y.first : x.second < y.second; });
    for (size_t i = 0; i < v.size() && i < 8; ++i) {
        Dictionary d;
        d["person"] = (int64_t)v[i].second; d["name"] = S(theme::person_name(w, v[i].second)); d["role"] = String(theme::role_name(w.person(v[i].second).role));
        d["heard"] = fxd(v[i].first);
        out.push_back(d);
    }
    return out;
}
// Who an act can name, with the odds a player reads before acting: action 3 (back) lists the claimants, 4/5 (win) the
// officers and notables of the realm in no plot. One row each, most willing first (ties by id), at most 64:
// {person, name, role, office, accept, tell, kin, ok, reason}.
Array Chronicle::plot_targets(int64_t actor_id, int64_t action, int64_t amount_cp) const {
    Array out;
    if (!ok()) return out;
    const chr::World& w = ch_->world();
    const chr::Person* p = w.find_person((chr::EntityId)actor_id);
    const chr::EntityId fid = p ? p->liege : 0;
    if (!fid || chr::id_type(fid) != chr::T_FACTION || chr::id_index(fid) >= w.factions.size() || !(w.faction(fid).flags & chr::FF_ALIVE)) return out;
    const chr::u8 a = (chr::u8)action;
    if (a != chr::PA_BACK && a != chr::PA_WIN_PERSUADE && a != chr::PA_WIN_PAY) return out;
    std::vector<std::pair<chr::fx, chr::EntityId>> rows;
    w.each_faction_living(fid, [&](const chr::Person& n) {
        if (a == chr::PA_BACK ? !chr::plot_claimant_ok(w, fid, n.id) : !chr::plot_win_target_ok(w, fid, (chr::EntityId)actor_id, n.id)) return;
        if (a != chr::PA_BACK && !(n.flags & chr::PF_NOTABLE) && !n.office) return;
        const chr::PlotApproach o = chr::plot_approach_odds(w, (chr::EntityId)actor_id, fid, n.id, a, amount_cp);
        rows.push_back({w.faction(fid).leader == (chr::EntityId)actor_id ? o.tell : o.accept, n.id});      // a ruler asks who would tell him
    });
    std::sort(rows.begin(), rows.end(), [](const auto& x, const auto& y) { return x.first != y.first ? x.first > y.first : x.second < y.second; });
    for (size_t i = 0; i < rows.size() && i < 64; ++i) {
        const chr::EntityId id = rows[i].second;
        const chr::Person& n = w.person(id);
        const chr::PlotApproach q = chr::plot_approach_odds(w, (chr::EntityId)actor_id, fid, id, a, amount_cp);
        const chr::PlotReject r = chr::plot_check(w, (chr::EntityId)actor_id, fid, a, id, a == chr::PA_WIN_PAY ? std::max<int64_t>(1, amount_cp) : 0);
        Dictionary d;
        d["person"] = (int64_t)id; d["name"] = S(theme::person_name(w, id)); d["role"] = String(theme::role_name(n.role));
        d["office"] = (int64_t)n.office; d["heir"] = w.faction(fid).heir == id;
        d["accept"] = fxd(q.accept); d["tell"] = fxd(q.tell); d["kin"] = q.kin;
        d["ok"] = r == chr::PR_OK; d["reason"] = String(chr::plot_reject_token(r));
        out.push_back(d);
    }
    return out;
}
Array Chronicle::plot_rejections(int64_t since_index) const {
    Array out;
    if (!ok()) return out;
    const std::vector<chr::i64>& g = ch_->world().diagnostics;
    for (size_t i = since_index < 0 ? 0 : (size_t)since_index * 4; i + 3 < g.size(); i += 4) {
        if (g[i + 3] <= 400 || g[i + 3] >= 400 + chr::PR_COUNT) continue;   // plot rejections carry 400 + PlotReject
        Dictionary d;
        d["index"] = (int64_t)(i / 4); d["tick"] = (int64_t)g[i]; d["slot"] = (int64_t)g[i + 1]; d["seq"] = (int64_t)g[i + 2];
        d["reason_code"] = (int64_t)(g[i + 3] - 400); d["reason"] = String(chr::plot_reject_token((chr::u8)(g[i + 3] - 400)));
        out.push_back(d);
    }
    return out;
}
// ---- succession by claim (OP_P_SEAT, §20.13): submit journals the PlayerCommand; the check is the applier's rule ----
bool Chronicle::submit_seat(int64_t actor_id, int64_t slot, int64_t realm_id, int64_t claimant_id, int64_t cause_event, int64_t client_seq) {
    if (!ok() || slot < 0 || slot > 254 || realm_id <= 0 || claimant_id <= 0) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_SEAT;
    pc.args[0] = realm_id; pc.args[1] = claimant_id; pc.args[2] = cause_event > 0 ? cause_event : 0;
    ch_->submit_command(pc, next_arrival());
    return true;
}
// ---- the heir takes up the road (OP_P_SUCCEED, 20.17): `name` at most 24 bytes of UTF-8, cut at a letter ----
bool Chronicle::submit_succeed(int64_t actor_id, int64_t slot, const String& name, bool died, int64_t client_seq) {
    String n = name.strip_edges();
    while (n.utf8().length() > 24) n = n.substr(0, n.length() - 1);
    n = n.strip_edges();
    if (!ok() || slot < 0 || slot > 254 || n.is_empty()) return false;
    chr::PlayerCommand pc;
    pc.actor_id = (chr::EntityId)actor_id; pc.slot = (chr::u8)slot; pc.client_seq = (chr::u32)client_seq;
    pc.op = chr::OP_P_SUCCEED;
    pc.args[0] = died ? 1 : 0;
    const CharString b = n.utf8();
    for (int i = 0; i < b.length(); ++i) pc.args[1 + i / 8] = (chr::i64)((chr::u64)pc.args[1 + i / 8] | (chr::u64)(uint8_t)b[i] << (i % 8 * 8));
    ch_->submit_command(pc, next_arrival());
    return true;
}
Dictionary Chronicle::seat_check(int64_t actor_id, int64_t realm_id, int64_t claimant_id) const {
    Dictionary d;
    if (!ok()) { d["ok"] = false; d["reason"] = "no_world"; d["reason_code"] = -1; return d; }
    const chr::SeatReject r = chr::seat_check(ch_->world(), (chr::EntityId)actor_id, (chr::EntityId)realm_id, (chr::EntityId)claimant_id);
    d["ok"] = r == chr::SEATR_OK; d["reason"] = String(chr::seat_reject_token(r)); d["reason_code"] = (int64_t)r;
    return d;
}
Array Chronicle::seat_rejections(int64_t since_index) const {
    Array out;
    if (!ok()) return out;
    const std::vector<chr::i64>& g = ch_->world().diagnostics;
    for (size_t i = since_index < 0 ? 0 : (size_t)since_index * 4; i + 3 < g.size(); i += 4) {
        if (g[i + 3] <= 500 || g[i + 3] >= 500 + chr::SEATR_COUNT) continue;   // crown rejections carry 500 + SeatReject
        Dictionary d;
        d["index"] = (int64_t)(i / 4); d["tick"] = (int64_t)g[i]; d["slot"] = (int64_t)g[i + 1]; d["seq"] = (int64_t)g[i + 2];
        d["reason_code"] = (int64_t)(g[i + 3] - 500); d["reason"] = String(chr::seat_reject_token((chr::u8)(g[i + 3] - 500)));
        out.push_back(d);
    }
    return out;
}
PackedStringArray Chronicle::plot_actions() const {
    PackedStringArray out;
    for (int a = 0; a < chr::PA_COUNT; ++a) out.push_back(String(chr::plot_action_token((chr::u8)a)));
    return out;
}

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
    ClassDB::bind_method(D_METHOD("why_events", "event_id"), &Chronicle::why_events);
    ClassDB::bind_method(D_METHOD("worldline", "event_id"), &Chronicle::worldline);
    ClassDB::bind_method(D_METHOD("get_summary"), &Chronicle::get_summary);
    ClassDB::bind_method(D_METHOD("view"), &Chronicle::view);
    ClassDB::bind_method(D_METHOD("animal", "animal_id"), &Chronicle::animal);
    ClassDB::bind_method(D_METHOD("animals_at", "place_id"), &Chronicle::animals_at);
    ClassDB::bind_method(D_METHOD("animals_in_settlement", "settlement_id"), &Chronicle::animals_in_settlement);
    ClassDB::bind_method(D_METHOD("animal_head_seed", "animal_id", "head_index"), &Chronicle::animal_head_seed);
    ClassDB::bind_method(D_METHOD("get_settlement_prices", "settlement_id"), &Chronicle::get_settlement_prices);
    ClassDB::bind_method(D_METHOD("prices", "settlement_id"), &Chronicle::prices);
    ClassDB::bind_method(D_METHOD("get_active_caravans"), &Chronicle::get_active_caravans);
    ClassDB::bind_method(D_METHOD("party", "party_id"), &Chronicle::party);
    ClassDB::bind_method(D_METHOD("parties_near", "vpos", "radius_vox"), &Chronicle::parties_near);
    ClassDB::bind_method(D_METHOD("get_active_situations", "settlement_id"), &Chronicle::get_active_situations);
    ClassDB::bind_method(D_METHOD("get_all_situations", "settlement_id"), &Chronicle::get_all_situations);
    ClassDB::bind_method(D_METHOD("situation", "situation_id"), &Chronicle::situation);
    ClassDB::bind_method(D_METHOD("schedule_of", "person_id", "tick"), &Chronicle::schedule_of);
    ClassDB::bind_method(D_METHOD("submit_deed", "deed"), &Chronicle::submit_deed);
    ClassDB::bind_method(D_METHOD("map_size"), &Chronicle::map_size);
    ClassDB::bind_method(D_METHOD("world_size_vox"), &Chronicle::world_size_vox);
    ClassDB::bind_method(D_METHOD("cell_vox"), &Chronicle::cell_vox);
    ClassDB::bind_method(D_METHOD("render_map", "mode"), &Chronicle::render_map);
    ClassDB::bind_method(D_METHOD("biome_raster"), &Chronicle::biome_raster);
    ClassDB::bind_method(D_METHOD("province_raster"), &Chronicle::province_raster);
    ClassDB::bind_method(D_METHOD("map_layers"), &Chronicle::map_layers);
    ClassDB::bind_method(D_METHOD("cell_at", "x_vox", "z_vox"), &Chronicle::cell_at);
    ClassDB::bind_method(D_METHOD("nudge", "target", "trait", "delta"), &Chronicle::nudge);
    ClassDB::bind_method(D_METHOD("debug_ignite", "settlement_id", "intensity", "delay_hours"), &Chronicle::debug_ignite);
    ClassDB::bind_method(D_METHOD("debug_declare_war", "realm_id", "on_realm_id"), &Chronicle::debug_declare_war);
    ClassDB::bind_method(D_METHOD("envoys", "actor_id"), &Chronicle::envoys);
    ClassDB::bind_method(D_METHOD("embassies", "actor_id"), &Chronicle::embassies);
    ClassDB::bind_method(D_METHOD("court_embassies", "actor_id"), &Chronicle::court_embassies);
    ClassDB::bind_method(D_METHOD("war_calls", "actor_id"), &Chronicle::war_calls);
    ClassDB::bind_method(D_METHOD("set_road_weather", "known", "pass", "why", "haul_loss", "host_loss"), &Chronicle::set_road_weather);
    ClassDB::bind_method(D_METHOD("get_road_weather"), &Chronicle::get_road_weather);
    ClassDB::bind_method(D_METHOD("road_over_mountain", "from_id", "to_id"), &Chronicle::road_over_mountain);
    ClassDB::bind_method(D_METHOD("debug_set_host_troops", "army_id", "troops"), &Chronicle::debug_set_host_troops);
    ClassDB::bind_method(D_METHOD("get_site_descriptor", "settlement_id"), &Chronicle::get_site_descriptor);
    ClassDB::bind_method(D_METHOD("get_site_descriptor_json", "settlement_id"), &Chronicle::get_site_descriptor_json);
    ClassDB::bind_method(D_METHOD("get_site_plan_json", "settlement_id"), &Chronicle::get_site_plan_json);
    ClassDB::bind_method(D_METHOD("player_join", "slot", "settlement_id", "adopt_person"), &Chronicle::player_join);
    ClassDB::bind_method(D_METHOD("player_leave", "slot", "client_seq"), &Chronicle::player_leave);
    ClassDB::bind_method(D_METHOD("submit", "actor_id", "slot", "op", "args", "client_seq"), &Chronicle::submit_command);
    ClassDB::bind_method(D_METHOD("set_focus_province", "slot", "province_id", "client_seq"), &Chronicle::set_focus_province);
    ClassDB::bind_method(D_METHOD("request_compression", "slot", "factor", "client_seq"), &Chronicle::request_compression);
    ClassDB::bind_method(D_METHOD("players"), &Chronicle::get_players);
    ClassDB::bind_method(D_METHOD("region_provinces"), &Chronicle::region_provinces);
    ClassDB::bind_method(D_METHOD("compression_factor"), &Chronicle::compression_factor);
    // Player directives (P5) — appended at the end of the bind list.
    ClassDB::bind_method(D_METHOD("submit_directive", "actor_id", "slot", "kind", "settlement_id", "client_seq"), &Chronicle::submit_directive);
    ClassDB::bind_method(D_METHOD("directive_check", "actor_id", "kind", "settlement_id"), &Chronicle::directive_check);
    ClassDB::bind_method(D_METHOD("get_directives"), &Chronicle::get_directives);
    ClassDB::bind_method(D_METHOD("get_realm_policy", "faction_id"), &Chronicle::get_realm_policy);
    ClassDB::bind_method(D_METHOD("directive_rejections", "since_index"), &Chronicle::directive_rejections);
    ClassDB::bind_method(D_METHOD("directive_kinds"), &Chronicle::directive_kinds);
    // The instanced battle (GAME_PLAN §4.5) — appended at the end of the bind list.
    ClassDB::bind_method(D_METHOD("submit_battle", "actor_id", "slot", "our_army", "enemy_army", "phase_outcome", "counts", "client_seq"), &Chronicle::submit_battle);
    ClassDB::bind_method(D_METHOD("battle_rejections", "since_index"), &Chronicle::battle_rejections);
    // Worldgen / Cloud K & L pure read-only site & positioned-event views (RECORDS.md §4).
    ClassDB::bind_method(D_METHOD("get_sites", "kind"), &Chronicle::get_sites, DEFVAL(String()));
    ClassDB::bind_method(D_METHOD("get_poi_events"), &Chronicle::get_poi_events);
    ClassDB::bind_method(D_METHOD("get_fates", "settlement_id", "max_days"), &Chronicle::get_fates);
    ClassDB::bind_method(D_METHOD("is_living"), &Chronicle::is_living);
    // A ruler's war (DIR_DECLARE_WAR, Stage 3 cloud): the realms a declare-war directive can name.
    ClassDB::bind_method(D_METHOD("war_targets", "actor_id"), &Chronicle::war_targets);
    ClassDB::bind_method(D_METHOD("war_terms", "actor_id"), &Chronicle::war_terms);
    // Tax at the collector (OP_P_TAX; cloud-m-treasury).
    ClassDB::bind_method(D_METHOD("submit_tax", "actor_id", "slot", "realm_id", "paid_cp", "outcome", "settlement_id", "client_seq"), &Chronicle::submit_tax);
    ClassDB::bind_method(D_METHOD("tax_rejections", "since_index"), &Chronicle::tax_rejections);
    ClassDB::bind_method(D_METHOD("opinion_of", "who", "whom"), &Chronicle::opinion_of);
    ClassDB::bind_method(D_METHOD("realm_standing", "realm_id", "person_id"), &Chronicle::realm_standing);
    // A town that has risen for bread (OP_P_RIOT, §20.28; cloud-pr-riot).
    ClassDB::bind_method(D_METHOD("submit_riot", "actor_id", "slot", "settlement_id", "way", "amount", "client_seq"), &Chronicle::submit_riot);
    ClassDB::bind_method(D_METHOD("riot_check", "actor_id", "settlement_id", "way", "amount"), &Chronicle::riot_check);
    ClassDB::bind_method(D_METHOD("riot_state", "settlement_id", "pledge_cp"), &Chronicle::riot_state);
    // Whoever spoke for a risen town before the bench (OP_P_TRIAL, §20.30; cloud-pr-trial).
    ClassDB::bind_method(D_METHOD("submit_trial", "actor_id", "slot", "settlement_id", "verdict", "side", "amount", "client_seq"), &Chronicle::submit_trial);
    ClassDB::bind_method(D_METHOD("trial_check", "actor_id", "settlement_id", "verdict", "side", "amount"), &Chronicle::trial_check);
    ClassDB::bind_method(D_METHOD("trial_state", "settlement_id"), &Chronicle::trial_state);
    // A player's place (OP_P_PLACE, §20.19; cloud-dg-hamlet).
    ClassDB::bind_method(D_METHOD("submit_place", "actor_id", "slot", "place_id", "action", "args", "name", "client_seq"), &Chronicle::submit_place);
    ClassDB::bind_method(D_METHOD("place_check", "actor_id", "place_id", "action", "args", "name"), &Chronicle::place_check);
    ClassDB::bind_method(D_METHOD("place_rejections", "since_index"), &Chronicle::place_rejections);
    ClassDB::bind_method(D_METHOD("get_places"), &Chronicle::get_places);
    // Plots against a ruler (OP_P_PLOT, §20.12; cloud-r-plot).
    ClassDB::bind_method(D_METHOD("submit_plot", "actor_id", "slot", "action", "target_id", "amount_cp", "client_seq"), &Chronicle::submit_plot);
    ClassDB::bind_method(D_METHOD("plot_check", "actor_id", "action", "target_id", "amount_cp"), &Chronicle::plot_check);
    ClassDB::bind_method(D_METHOD("plot_state", "actor_id"), &Chronicle::plot_state);
    ClassDB::bind_method(D_METHOD("plot_targets", "actor_id", "action", "amount_cp"), &Chronicle::plot_targets);
    ClassDB::bind_method(D_METHOD("plot_rejections", "since_index"), &Chronicle::plot_rejections);
    ClassDB::bind_method(D_METHOD("plot_actions"), &Chronicle::plot_actions);
    // Succession by claim (OP_P_SEAT, §20.13; cloud-mq-next).
    ClassDB::bind_method(D_METHOD("submit_succeed", "actor_id", "slot", "name", "died", "client_seq"), &Chronicle::submit_succeed);
    ClassDB::bind_method(D_METHOD("submit_seat", "actor_id", "slot", "realm_id", "claimant_id", "cause_event", "client_seq"), &Chronicle::submit_seat);
    ClassDB::bind_method(D_METHOD("seat_check", "actor_id", "realm_id", "claimant_id"), &Chronicle::seat_check);
    ClassDB::bind_method(D_METHOD("seat_rejections", "since_index"), &Chronicle::seat_rejections);
    // A town's common people and their promotion (JK_PROMOTE, §11.2; cloud-pr-anyone).
    ClassDB::bind_method(D_METHOD("commoners", "settlement_id"), &Chronicle::commoners);
    ClassDB::bind_method(D_METHOD("household_people", "household_id"), &Chronicle::household_people);
    ClassDB::bind_method(D_METHOD("promote", "household_id", "member", "role"), &Chronicle::promote);
    ClassDB::bind_method(D_METHOD("plot_people", "actor_id"), &Chronicle::plot_people);      // cloud U plot (appended)
    ClassDB::bind_method(D_METHOD("plot_friends", "actor_id"), &Chronicle::plot_friends);
}

// ---- ChronicleView read-only facade (SIM_CONTRACT v0.4 §17.2) ----
Dictionary ChronicleView::animal(int64_t animal_id) const { return owner_.is_valid() ? owner_->animal(animal_id) : Dictionary(); }
PackedInt64Array ChronicleView::animals_at(int64_t place_id) const { return owner_.is_valid() ? owner_->animals_at(place_id) : PackedInt64Array(); }
PackedInt64Array ChronicleView::animals_in_settlement(int64_t settlement_id) const { return owner_.is_valid() ? owner_->animals_in_settlement(settlement_id) : PackedInt64Array(); }
int64_t ChronicleView::animal_head_seed(int64_t animal_id, int64_t head_index) const { return owner_.is_valid() ? owner_->animal_head_seed(animal_id, head_index) : 0; }
Dictionary ChronicleView::prices(int64_t settlement_id) const { return owner_.is_valid() ? owner_->prices(settlement_id) : Dictionary(); }
Dictionary ChronicleView::get_settlement_prices(int64_t settlement_id) const { return owner_.is_valid() ? owner_->get_settlement_prices(settlement_id) : Dictionary(); }
Array ChronicleView::get_active_caravans() const { return owner_.is_valid() ? owner_->get_active_caravans() : Array(); }
Dictionary ChronicleView::party(int64_t party_id) const { return owner_.is_valid() ? owner_->party(party_id) : Dictionary(); }
Array ChronicleView::parties_near(Vector2i vpos, int64_t radius_vox) const { return owner_.is_valid() ? owner_->parties_near(vpos, radius_vox) : Array(); }
Array ChronicleView::get_active_situations(int64_t settlement_id) const { return owner_.is_valid() ? owner_->get_active_situations(settlement_id) : Array(); }
Array ChronicleView::get_all_situations(int64_t settlement_id) const { return owner_.is_valid() ? owner_->get_all_situations(settlement_id) : Array(); }
Dictionary ChronicleView::situation(int64_t situation_id) const { return owner_.is_valid() ? owner_->situation(situation_id) : Dictionary(); }
Dictionary ChronicleView::schedule_of(int64_t person_id, int64_t tick) const { return owner_.is_valid() ? owner_->schedule_of(person_id, tick) : Dictionary(); }
Array ChronicleView::why(int64_t event_id) const { return owner_.is_valid() ? owner_->why(event_id) : Array(); }
Array ChronicleView::why_events(int64_t event_id) const { return owner_.is_valid() ? owner_->why_events(event_id) : Array(); }
bool ChronicleView::worldline(int64_t event_id) const { return owner_.is_valid() ? owner_->worldline(event_id) : false; }
Dictionary ChronicleView::site_descriptor(int64_t settlement_id) const { return owner_.is_valid() ? owner_->get_site_descriptor(settlement_id) : Dictionary(); }
Dictionary ChronicleView::get_site_descriptor(int64_t settlement_id) const { return owner_.is_valid() ? owner_->get_site_descriptor(settlement_id) : Dictionary(); }
String ChronicleView::get_site_descriptor_json(int64_t settlement_id) const { return owner_.is_valid() ? owner_->get_site_descriptor_json(settlement_id) : String(); }
Array ChronicleView::get_sites(const String& kind) const { return owner_.is_valid() ? owner_->get_sites(kind) : Array(); }
Array ChronicleView::get_poi_events() const { return owner_.is_valid() ? owner_->get_poi_events() : Array(); }
Array ChronicleView::get_fates(int64_t settlement_id, int64_t max_days) const { return owner_.is_valid() ? owner_->get_fates(settlement_id, max_days) : Array(); }

void ChronicleView::_bind_methods() {
    ClassDB::bind_method(D_METHOD("animal", "animal_id"), &ChronicleView::animal);
    ClassDB::bind_method(D_METHOD("animals_at", "place_id"), &ChronicleView::animals_at);
    ClassDB::bind_method(D_METHOD("animals_in_settlement", "settlement_id"), &ChronicleView::animals_in_settlement);
    ClassDB::bind_method(D_METHOD("animal_head_seed", "animal_id", "head_index"), &ChronicleView::animal_head_seed);
    ClassDB::bind_method(D_METHOD("prices", "settlement_id"), &ChronicleView::prices);
    ClassDB::bind_method(D_METHOD("get_settlement_prices", "settlement_id"), &ChronicleView::get_settlement_prices);
    ClassDB::bind_method(D_METHOD("get_active_caravans"), &ChronicleView::get_active_caravans);
    ClassDB::bind_method(D_METHOD("party", "party_id"), &ChronicleView::party);
    ClassDB::bind_method(D_METHOD("parties_near", "vpos", "radius_vox"), &ChronicleView::parties_near);
    ClassDB::bind_method(D_METHOD("get_active_situations", "settlement_id"), &ChronicleView::get_active_situations);
    ClassDB::bind_method(D_METHOD("get_all_situations", "settlement_id"), &ChronicleView::get_all_situations);
    ClassDB::bind_method(D_METHOD("situation", "situation_id"), &ChronicleView::situation);
    ClassDB::bind_method(D_METHOD("schedule_of", "person_id", "tick"), &ChronicleView::schedule_of);
    ClassDB::bind_method(D_METHOD("why", "event_id"), &ChronicleView::why);
    ClassDB::bind_method(D_METHOD("why_events", "event_id"), &ChronicleView::why_events);
    ClassDB::bind_method(D_METHOD("worldline", "event_id"), &ChronicleView::worldline);
    ClassDB::bind_method(D_METHOD("site_descriptor", "settlement_id"), &ChronicleView::site_descriptor);
    ClassDB::bind_method(D_METHOD("get_site_descriptor", "settlement_id"), &ChronicleView::get_site_descriptor);
    ClassDB::bind_method(D_METHOD("get_site_descriptor_json", "settlement_id"), &ChronicleView::get_site_descriptor_json);
    ClassDB::bind_method(D_METHOD("get_sites", "kind"), &ChronicleView::get_sites, DEFVAL(String()));
    ClassDB::bind_method(D_METHOD("get_poi_events"), &ChronicleView::get_poi_events);
    ClassDB::bind_method(D_METHOD("get_fates", "settlement_id", "max_days"), &ChronicleView::get_fates);
}
