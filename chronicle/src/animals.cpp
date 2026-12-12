// M4 Animals: worldgen settlement herds + wild biome packs, seasonal grazing/growth/predation pass,
// GEN_AnimalTraits genesis and per-head Bubble seed derivation (SIM_CONTRACT v0.4 §6.13, §17.2).
#include "animals.h"
#include <algorithm>
#include <cstdio>
#include "pipeline.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }

struct SpeciesInfo {
    const char* token;
    i8 base_bold;
    i8 base_hot;
    i32 base_value;   // whole coin per head
    u16 init_min;
    u16 init_max;
    u16 herd_cap;
    bool predator;
};

constexpr SpeciesInfo kSpecies[AS_COUNT] = {
    {"none",    0,   0,  1, 1,  1,  1, false}, // AS_NONE
    {"sheep", -30, -25,  6, 6, 16, 40, false}, // AS_SHEEP
    {"cattle", -5, -15, 18, 4, 10, 24, false}, // AS_CATTLE
    {"pig",     5,  10,  8, 4, 12, 24, false}, // AS_PIG
    {"goat",   15,  20,  5, 5, 14, 30, false}, // AS_GOAT
    {"poultry",-20, 15,  1, 8, 22, 48, false}, // AS_POULTRY
    {"dog",    35,  25,  4, 1,  1,  1, false}, // AS_DOG
    {"ox",     10, -30, 24, 1,  1,  1, false}, // AS_OX
    {"horse",  20,  10, 35, 1,  1,  1, false}, // AS_HORSE
    {"deer",  -45, -10, 10, 5, 14, 32, false}, // AS_DEER
    {"boar",   40,  45,  9, 3,  9, 20, false}, // AS_BOAR
    {"wolf",   55,  40,  6, 3,  7, 14, true},  // AS_WOLF
    {"elk",    10,  -5, 14, 4, 10, 22, false}, // AS_ELK
};

const SpeciesInfo& info_of(TagId sp) { return sp < AS_COUNT ? kSpecies[sp] : kSpecies[AS_NONE]; }

TagId settlement_livestock_species(u8 biome, TagId found_reason, u32 slot_idx) {
    static const TagId meadow[4]   = {AS_CATTLE, AS_SHEEP, AS_POULTRY, AS_PIG};
    static const TagId forest[4]   = {AS_PIG, AS_POULTRY, AS_SHEEP, AS_GOAT};
    static const TagId upland[4]   = {AS_SHEEP, AS_GOAT, AS_CATTLE, AS_POULTRY};
    static const TagId mountain[4] = {AS_GOAT, AS_SHEEP, AS_POULTRY, AS_PIG};
    static const TagId wetland[4]  = {AS_POULTRY, AS_CATTLE, AS_PIG, AS_SHEEP};
    if (slot_idx == 0 && found_reason == FR_PASTURE) return biome == BC_MOUNTAIN ? AS_GOAT : AS_CATTLE;
    switch (biome) {
    case BC_MEADOW:   return meadow[slot_idx & 3];
    case BC_FOREST:   return forest[slot_idx & 3];
    case BC_UPLAND:   return upland[slot_idx & 3];
    case BC_MOUNTAIN: return mountain[slot_idx & 3];
    case BC_WETLAND:  return wetland[slot_idx & 3];
    default:          return meadow[slot_idx & 3];
    }
}

TagId wild_prey_species(u8 biome, u32 salt) {
    switch (biome) {
    case BC_MEADOW:   return (salt & 1) ? AS_DEER : AS_BOAR;
    case BC_FOREST:   return (salt & 1) ? AS_BOAR : AS_DEER;
    case BC_UPLAND:   return AS_ELK;
    case BC_MOUNTAIN: return AS_ELK;
    case BC_WETLAND:  return AS_BOAR;
    default:          return AS_DEER;
    }
}

EntityId find_household_barn(const World& w, EntityId sid, EntityId hid) {
    size_t si = id_index(sid);
    if (si >= w.settlement_buildings.size()) return 0;
    for (u32 bi : w.settlement_buildings[si]) {
        const Building& b = w.buildings[bi];
        if (b.type == BT_BARN && b.owner == hid && !(b.flags & (BF_RUINED | BF_CLEARED))) return b.id;
    }
    return 0;
}

EntityId spawn_animal_row(World& w, TagId species, u8 kind, EntityId owner, EntityId home, EntityId location,
                          u32 flags, bool named, fx count_scale) {
    const SpeciesInfo& sp = info_of(species);
    Animal a;
    a.id = make_id(T_ANIMAL, w.animals.size() + 1);
    a.flags = flags | AF_ALIVE;
    a.created = w.tick;
    a.species = species;
    a.kind = kind;
    a.owner = owner;
    a.home = home;
    a.location = location;
    a.birth_tick = w.tick - (Tick)(1 + (id_serial(a.id) % 3)) * TICKS_PER_YEAR;
    a.death_tick = -1;
    // Row genesis on GEN_AnimalTraits with key = 0 (SIM_CONTRACT v0.4 §4.3, §6.13).
    // key = head_index + 1 (1..count) stays strictly reserved for animal_head_seed().
    RngCursor gt(w.R, a.id, Stream::GEN_AnimalTraits, 0);
    i32 bv = (i32)sp.base_bold + fx_round(gt.bell(fx_from_int(25)));
    i32 hv = (i32)sp.base_hot + fx_round(gt.bell(fx_from_int(25)));
    a.bold = (i8)std::clamp(bv, -100, 100);
    a.hot = (i8)std::clamp(hv, -100, 100);
    a.name_seed = named ? (gt.next_u32() | 1u) : 0u;
    a.health = 255;
    a.value = fx_from_int(sp.base_value);
    if (flags & AF_HERD) {
        i32 raw = gt.range((i32)sp.init_min, (i32)sp.init_max);
        i32 scaled = fx_round(fx_mul(fx_from_int(raw), count_scale));
        a.count = (u16)std::clamp<i32>(scaled, 2, (i32)sp.herd_cap);
    } else {
        a.count = 1;
    }
    w.animals.push_back(a);
    w.animal_added(w.animals.back());
    return a.id;
}

bool province_has_wolves(const World& w, EntityId prov_id) {
    for (EntityId aid : w.live_animals) {
        const Animal& a = w.animal(aid);
        if (a.species == AS_WOLF && a.location == prov_id && a.count >= 3) return true;
    }
    return false;
}

void append_fx4(std::string& out, fx v) {
    i64 a = v < 0 ? -(i64)v : (i64)v;
    i64 q = (a * 10000 + 32768) >> 16;
    char b[48];
    std::snprintf(b, sizeof b, "%s%lld.%04lld", v < 0 ? "-" : "", (long long)(q / 10000), (long long)(q % 10000));
    out += b;
}

void append_escaped(std::string& out, const std::string& s) {
    out += '"';
    for (char c : s) {
        if (c == '"' || c == '\\') out += '\\';
        if ((unsigned char)c >= 0x20) out += c;
    }
    out += '"';
}
} // namespace

const char* animal_species_token(TagId species) { return info_of(species).token; }
const char* animal_kind_token(u8 kind) {
    static const char* kKind[AK_COUNT] = {"livestock", "working", "mount", "pet"};
    return kind < AK_COUNT ? kKind[kind] : "unknown";
}
fx animal_species_base_value(TagId species) { return fx_from_int(info_of(species).base_value); }
u16 animal_species_herd_cap(TagId species) { return info_of(species).herd_cap; }
bool animal_species_is_predator(TagId species) { return info_of(species).predator; }

u32 animal_head_seed(const World& w, const Animal& a, u32 head_index) {
    if (!(a.flags & AF_ALIVE) || head_index >= a.count) return 0;
    return (u32)(rng(w.R, a.id, Stream::GEN_AnimalTraits, (u64)head_index + 1, 0) >> 32);
}
u32 animal_head_seed(const World& w, EntityId animal_id, u32 head_index) {
    if (!w.animal_exists(animal_id)) return 0;
    return animal_head_seed(w, w.animal(animal_id), head_index);
}
u32 animal_plan_seed(const World& w, const Animal& a) {
    return animal_head_seed(w, a, 0);
}

std::vector<EntityId> animals_at(const World& w, EntityId place) {
    std::vector<EntityId> out;
    if (!place) return out;
    for (EntityId aid : w.live_animals) {
        const Animal& a = w.animal(aid);
        if (a.location == place || (id_type(place) == T_BUILDING && a.home == place)) out.push_back(aid);
    }
    return out;
}

std::vector<EntityId> animals_in_settlement(const World& w, EntityId sid) {
    std::vector<EntityId> out;
    if (!sid || id_type(sid) != T_SETTLEMENT || id_index(sid) >= w.settlements.size()) return out;
    for (EntityId aid : w.live_animals) {
        const Animal& a = w.animal(aid);
        bool match = (a.location == sid || a.home == sid || a.owner == sid);
        if (!match && id_type(a.home) == T_BUILDING && id_index(a.home) < w.buildings.size())
            match = w.building(a.home).settlement == sid;
        if (!match && id_type(a.owner) == T_HOUSEHOLD && id_index(a.owner) < w.households.size())
            match = w.household(a.owner).settlement == sid;
        if (match) out.push_back(aid);
    }
    return out;
}

void animal_reduce_count(World& w, EntityId animal_id, u16 lost) {
    if (!w.animal_exists(animal_id) || lost == 0) return;
    Animal& a = w.animal(animal_id);
    if (!(a.flags & AF_ALIVE)) return;
    if (lost >= a.count) {
        a.count = 0;
        w.animal_died(a);
    } else {
        a.count = (u16)(a.count - lost);
    }
}

void generate_animals(World& w) {
    w.animals.clear();
    w.live_animals.clear();
    // 1. Settlement livestock herds/flocks + working/mount animals (ascending settlement ID).
    for (size_t si = 0; si < w.settlements.size(); ++si) {
        const Settlement& s = w.settlements[si];
        u8 biome = s.site && id_index(s.site) < w.sites.size() ? (u8)w.site(s.site).biome : w.province(s.province).biome;
        const u32 target_herds = std::min<u32>(5, 2 + s.tier);
        std::vector<EntityId> candidates;
        // Prefer herder/fare households first, then farmer/staple households with barns or dwellings.
        for (EntityId hid : s.households) {
            const Household& h = w.household(hid);
            if ((h.flags & HF_ALIVE) && h.good == GOOD_FARE) candidates.push_back(hid);
        }
        for (EntityId hid : s.households) {
            if (candidates.size() >= target_herds) break;
            const Household& h = w.household(hid);
            if ((h.flags & HF_ALIVE) && h.good == GOOD_STAPLE) candidates.push_back(hid);
        }
        u32 made = 0;
        fx fare_scale = fx_clamp(s.yield[GOOD_FARE], F(6, 10), F(16, 10));
        for (u32 k = 0; k < target_herds; ++k) {
            EntityId owner = s.id;
            EntityId home = s.id;
            bool has_barn = false;
            if (k < candidates.size()) {
                EntityId hid = candidates[k];
                const Household& h = w.household(hid);
                owner = hid;
                EntityId barn = find_household_barn(w, s.id, hid);
                if (barn) { home = barn; has_barn = true; }
                else if (h.dwelling && id_index(h.dwelling) < w.buildings.size()) home = h.dwelling;
            }
            TagId sp = settlement_livestock_species(biome, s.founding_reason, k);
            u32 flags = AF_HERD | (has_barn ? AF_PENNED : 0u);
            spawn_animal_row(w, sp, AK_LIVESTOCK, owner, home, s.id, flags, false, fare_scale);
            ++made;
        }
        if (made == 0) {
            TagId sp = settlement_livestock_species(biome, s.founding_reason, 0);
            spawn_animal_row(w, sp, AK_LIVESTOCK, s.id, s.id, s.id, AF_HERD, false, fare_scale);
        }
        // One named working animal or mount per settlement (dog in hamlets/villages, ox/horse in towns+).
        TagId work_sp = s.tier >= 2 ? ((si & 1) ? AS_HORSE : AS_OX) : AS_DOG;
        u8 work_kind = work_sp == AS_HORSE ? AK_MOUNT : AK_WORKING;
        spawn_animal_row(w, work_sp, work_kind, s.id, s.id, s.id, AF_PENNED, true, FX_ONE);
    }
    // 2. Wild biome packs per province (scaled by monsters.fauna_density; skipped when 0).
    if (w.P.fauna_density > 0) {
        fx fd = fx_clamp(w.P.fauna_density, F(25, 100), F(25, 10));
        for (size_t pi = 0; pi < w.provinces.size(); ++pi) {
            const Province& pv = w.provinces[pi];
            TagId prey = wild_prey_species(pv.biome, (u32)pi);
            spawn_animal_row(w, prey, AK_LIVESTOCK, 0, pv.id, pv.id, AF_HERD, false, fd);
            spawn_animal_row(w, AS_WOLF, AK_LIVESTOCK, 0, pv.id, pv.id, AF_HERD, false, fd);
        }
    }
}

// ---------------------------------------------------------------- P7 seasonal: grazing, growth, predation
void intent_animal_season(Ctx& c) {
    const World& w = c.w;
    const Animal& a = w.animal(c.issuer);
    if (!(a.flags & AF_ALIVE) || a.count == 0) return;
    const i32 sm = std::max<i32>(1, w.P.days_per_season / 30);
    const i32 season = (i32)((month_of(c.tick) / sm) % 4);   // 0 spring, 1 summer, 2 autumn, 3 winter
    const bool is_herd = (a.flags & AF_HERD) != 0;
    const bool is_wild = (a.owner == 0);
    const Settlement* s = (id_type(a.location) == T_SETTLEMENT && id_index(a.location) < w.settlements.size())
                              ? &w.settlement(a.location)
                              : nullptr;
    EntityId prov_id = s ? s->province : (id_type(a.location) == T_PROVINCE ? a.location : 0);
    const Province* pv = (prov_id && id_index(prov_id) < w.provinces.size()) ? &w.province(prov_id) : nullptr;
    const bool drought = pv && pv->drought_until > c.tick;
    const bool famine = s && ((s->flags & SF_FAMINE) != 0 || s->food_security < F(2, 10));
    const bool has_shelter = !is_wild && (id_type(a.home) == T_BUILDING || (s && s->tier >= 1));

    RngCursor rg = c.rng(Stream::ECO_Growth);
    RngCursor rh = c.rng(Stream::MON_Hunt);

    u32 nf = a.flags;
    if (!is_wild) {
        if (season == 3 && has_shelter) nf |= AF_PENNED;
        else if (season == 0 || season == 1) nf &= ~AF_PENNED;
    } else {
        nf &= ~AF_PENNED;
    }

    i32 health = (i32)a.health;
    i32 delta = 0;
    const u16 cap = animal_species_herd_cap(a.species);

    if (season == 0) { // Spring: grazing resumes + birth pulse
        if (!drought && !famine) {
            health = std::min(255, health + 20);
            if (is_herd && a.count < cap && rg.chance(F(55, 100))) {
                i32 add = 1 + (i32)rg.below(a.count >= 10 ? 3u : 2u);
                if ((i32)a.count + add > (i32)cap) add = (i32)cap - (i32)a.count;
                delta += add;
            }
        } else {
            health = std::max(80, health - 25);
        }
    } else if (season == 1) { // Summer: pasture growth or drought strain
        if (drought) {
            health = std::max(60, health - 30);
            if (is_herd && a.count > 2 && rg.chance(F(35, 100))) delta -= 1;
        } else {
            health = std::min(255, health + 15);
            if (is_herd && a.count < cap && rg.chance(F(25, 100))) delta += 1;
        }
    } else if (season == 2) { // Autumn: cull near cap or steady grazing
        if (is_herd && !is_wild && a.count > (u16)(cap * 4 / 5) && rg.chance(F(40, 100))) delta -= 1;
    } else { // Winter: cold/famine attrition
        if (famine) {
            health = std::max(50, health - 35);
            if (is_herd && a.count > 1 && rg.chance(F(50, 100))) delta -= 1 + (a.count > 6 ? 1 : 0);
        } else if (is_herd && a.count > 2 && !(nf & AF_PENNED) && rg.chance(F(25, 100))) {
            delta -= 1;
        }
    }

    // Predation: unpenned non-predator herds in a province with an active wolf pack.
    if (is_herd && !animal_species_is_predator(a.species) && !(nf & AF_PENNED) && prov_id && province_has_wolves(w, prov_id)) {
        fx p_hunt = is_wild ? F(18, 100) : F(10, 100);
        if (rh.chance(p_hunt) && (i32)a.count + delta > 1) {
            delta -= 1;
            health = std::max(70, health - 15);
        }
    }

    // Replenish wild wolf packs slightly when prey exists and count is low.
    if (is_herd && animal_species_is_predator(a.species) && season == 0 && a.count < cap && rg.chance(F(30, 100))) {
        delta += 1;
    }

    u8 nh = (u8)std::clamp(health, 1, 255);
    if (nf != a.flags || nh != a.health || delta != 0)
        c.emit(OP_ANIMAL_SEASON, a.id, (i64)nf, (i64)nh, (i64)delta, 0);
}

bool apply_animal_season(World& w, const Command& c) {
    if (!w.animal_exists(c.target)) return true;
    Animal& a = w.animal(c.target);
    if (!(a.flags & AF_ALIVE)) return true;
    a.flags = (u32)c.a[0];
    a.health = (u8)std::clamp<i64>(c.a[1], 1, 255);
    i64 nc = (i64)a.count + c.a[2];
    u16 cap = animal_species_herd_cap(a.species);
    if (nc <= 0) {
        a.count = 0;
        w.animal_died(a);
    } else {
        a.count = (u16)std::min<i64>(nc, (i64)std::max<u16>(cap, 1));
    }
    return true;
}

std::string animal_json(const World& w, const Animal& a, const std::string& display_name) {
    std::string s;
    char buf[128];
    s += '{';
    std::snprintf(buf, sizeof buf, "\"id\":%llu,\"species\":", (unsigned long long)a.id);
    s += buf; append_escaped(s, animal_species_token(a.species));
    std::snprintf(buf, sizeof buf, ",\"kind\":%u,\"kind_token\":", (unsigned)a.kind);
    s += buf; append_escaped(s, animal_kind_token(a.kind));
    std::snprintf(buf, sizeof buf, ",\"owner\":%llu,\"home\":%llu,\"location\":%llu,\"name_seed\":%u",
                  (unsigned long long)a.owner, (unsigned long long)a.home, (unsigned long long)a.location, (unsigned)a.name_seed);
    s += buf;
    if (!display_name.empty()) { s += ",\"name\":"; append_escaped(s, display_name); }
    std::snprintf(buf, sizeof buf, ",\"birth_tick\":%lld,\"death_tick\":%lld,\"bold\":%d,\"hot\":%d,\"health\":%u,\"value\":",
                  (long long)a.birth_tick, (long long)a.death_tick, (int)a.bold, (int)a.hot, (unsigned)a.health);
    s += buf; append_fx4(s, a.value);
    std::snprintf(buf, sizeof buf, ",\"count\":%u,\"flags\":[", (unsigned)a.count);
    s += buf;
    static const char* fl[6] = {"alive", "stolen", "in_bubble", "companion", "herd", "penned"};
    bool first = true;
    for (int k = 0; k < 6; ++k) {
        if (a.flags & (1u << k)) {
            if (!first) s += ',';
            first = false;
            append_escaped(s, fl[k]);
        }
    }
    std::snprintf(buf, sizeof buf, "],\"plan_seed\":%u}", (unsigned)animal_plan_seed(w, a));
    s += buf;
    return s;
}

std::string animals_json(const World& w, const std::vector<EntityId>& ids) {
    std::string s = "[";
    for (size_t i = 0; i < ids.size(); ++i) {
        if (i) s += ',';
        if (w.animal_exists(ids[i])) s += animal_json(w, w.animal(ids[i]), "");
    }
    s += ']';
    return s;
}

} // namespace chr
