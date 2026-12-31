// World helpers. Query helpers are pure; mutation helpers run only in APPLY/REDUCE (serial).
#include <algorithm>
#include "lairs.h"
#include "pipeline.h"
#include "world.h"

namespace chr {

template <class V, class T> static void sorted_insert(V& v, const T& x) {
    auto it = std::lower_bound(v.begin(), v.end(), x);
    if (it == v.end() || *it != x) v.insert(it, x);
}
template <class V, class T> static void sorted_erase(V& v, const T& x) {
    auto it = std::lower_bound(v.begin(), v.end(), x);
    if (it != v.end() && *it == x) v.erase(it);
}
static constexpr fx F(i64 n, i64 d) { return FXR(n, d); }

// Hashed persons: hpersons stays sorted by id (canonical order); lookups go through an open-addressing
// index (perf, M1 S11) instead of a binary search over the wide rows. The index is never iterated.
void World::rebuild_hp_index() {
    size_t n = 64;
    while (n < hpersons.size() * 2) n <<= 1;
    hp_index.assign(n, HpSlot{0, 0});
    for (u32 k = 0; k < (u32)hpersons.size(); ++k) {
        size_t i = hp_bucket(hpersons[k].id) & (n - 1);
        while (hp_index[i].id) i = (i + 1) & (n - 1);
        hp_index[i] = HpSlot{hpersons[k].id, k};
    }
    horder.resize(hpersons.size());
    for (u32 k = 0; k < (u32)horder.size(); ++k) horder[k] = k;
    std::sort(horder.begin(), horder.end(), [&](u32 a, u32 b) { return hpersons[a].id < hpersons[b].id; });
}
void World::hp_index_insert(u32 k) {
    if (hp_index.size() < 64 || (hpersons.size() * 2 > hp_index.size())) { rebuild_hp_index(); return; }
    const size_t mask = hp_index.size() - 1;
    size_t i = hp_bucket(hpersons[k].id) & mask;
    while (hp_index[i].id) i = (i + 1) & mask;
    hp_index[i] = HpSlot{hpersons[k].id, k};
    auto it = std::lower_bound(horder.begin(), horder.end(), hpersons[k].id, [&](u32 a, EntityId v) { return hpersons[a].id < v; });
    horder.insert(it, k);
}
void World::party_added(const Party& p) {
    if (!(p.flags & PTF_ALIVE)) return;
    if (p.kind == PK_ARMY) sorted_insert(live_armies, p.id);
    else if (p.kind == PK_CARAVAN) sorted_insert(live_caravans, p.id);
}
void World::party_died(Party& p) {
    if (!(p.flags & PTF_ALIVE)) return;
    p.flags &= ~PTF_ALIVE;
    if (p.kind == PK_ARMY) sorted_erase(live_armies, p.id);
    else if (p.kind == PK_CARAVAN) sorted_erase(live_caravans, p.id);
}
void World::index_animal_settlements(const Animal& a, bool add) {
    EntityId sids[4] = {};
    int ns = 0;
    auto push_sid = [&](EntityId sid) {
        if (!sid || id_type(sid) != T_SETTLEMENT || id_index(sid) >= settlements.size()) return;
        for (int i = 0; i < ns; ++i) if (sids[i] == sid) return;
        sids[ns++] = sid;
    };
    push_sid(a.location);
    push_sid(a.home);
    push_sid(a.owner);
    if (id_type(a.home) == T_BUILDING && id_index(a.home) < buildings.size()) push_sid(building(a.home).settlement);
    if (id_type(a.owner) == T_HOUSEHOLD && id_index(a.owner) < households.size()) push_sid(household(a.owner).settlement);
    if (add && settlement_animals.size() < settlements.size()) settlement_animals.resize(settlements.size());
    for (int i = 0; i < ns; ++i) {
        const size_t si = id_index(sids[i]);
        if (si >= settlement_animals.size()) continue;
        if (add) sorted_insert(settlement_animals[si], a.id);
        else sorted_erase(settlement_animals[si], a.id);
    }
}
void World::on_household_migrated(EntityId hid, EntityId old_sid, EntityId new_sid) {
    if (!old_sid || !new_sid || old_sid == new_sid) return;
    const size_t osi = id_index(old_sid), nsi = id_index(new_sid);
    if (osi >= settlement_animals.size()) return;
    if (nsi >= settlement_animals.size()) settlement_animals.resize(settlements.size());
    auto& ov = settlement_animals[osi];
    for (size_t i = 0; i < ov.size();) {
        const EntityId aid = ov[i];
        const Animal& a = animal(aid);
        if (a.owner != hid) { ++i; continue; }
        sorted_insert(settlement_animals[nsi], aid);
        bool keep_old = (a.location == old_sid || a.home == old_sid);
        if (!keep_old && id_type(a.home) == T_BUILDING && id_index(a.home) < buildings.size())
            keep_old = (building(a.home).settlement == old_sid);
        if (!keep_old) ov.erase(ov.begin() + (long)i);
        else ++i;
    }
}
void World::animal_added(const Animal& a) {
    if (!(a.flags & AF_ALIVE)) return;
    sorted_insert(live_animals, a.id);
    index_animal_settlements(a, true);
    if (a.species == AS_WOLF && id_type(a.location) == T_PROVINCE && id_index(a.location) < provinces.size()) {
        if (province_wolves.size() < provinces.size()) province_wolves.resize(provinces.size());
        sorted_insert(province_wolves[id_index(a.location)], a.id);
    }
}
void World::animal_died(Animal& a) {
    if (!(a.flags & AF_ALIVE)) return;
    a.flags &= ~AF_ALIVE;
    a.death_tick = tick;
    sorted_erase(live_animals, a.id);
    index_animal_settlements(a, false);
    if (a.species == AS_WOLF && id_type(a.location) == T_PROVINCE && id_index(a.location) < province_wolves.size())
        sorted_erase(province_wolves[id_index(a.location)], a.id);
}
void World::situation_opened(const Situation& s) {
    if (s.state == SS_OPEN && s.kind != SK_PLOT) {
        sorted_insert(open_situations, s.id);
        if (s.place && id_type(s.place) == T_SETTLEMENT && id_index(s.place) < settlements.size()) {
            if (settlement_open_sits.size() < settlements.size()) settlement_open_sits.resize(settlements.size());
            sorted_insert(settlement_open_sits[id_index(s.place)], s.id);
        }
    }
}
void World::situation_closed(const Situation& s) {
    sorted_erase(open_situations, s.id);
    if (s.place && id_type(s.place) == T_SETTLEMENT && id_index(s.place) < settlement_open_sits.size())
        sorted_erase(settlement_open_sits[id_index(s.place)], s.id);
}
static void row_sorted_insert(const World& w, std::vector<u32>& v, EntityId id, u32 r) {
    auto it = std::lower_bound(v.begin(), v.end(), id, [&](u32 a, EntityId x) { return w.row(a).id < x; });
    if (it == v.end() || w.row(*it).id != id) v.insert(it, r);
}
static void row_sorted_erase(const World& w, std::vector<u32>& v, EntityId id) {
    auto it = std::lower_bound(v.begin(), v.end(), id, [&](u32 a, EntityId x) { return w.row(a).id < x; });
    if (it != v.end() && w.row(*it).id == id) v.erase(it);
}
void World::living_insert(EntityId id) {
    auto it = std::lower_bound(living.begin(), living.end(), id);
    if (it != living.end() && *it == id) return;
    u32 r = row_ref_of(id);
    living_row.insert(living_row.begin() + (it - living.begin()), r);
    living.insert(it, id);
    const Person& p = row(r);
    if (p.residence && id_type(p.residence) == T_SETTLEMENT && id_index(p.residence) < settlements.size()) {
        if (settlement_living.size() < settlements.size()) settlement_living.resize(settlements.size());
        row_sorted_insert(*this, settlement_living[id_index(p.residence)], id, r);
    }
    const size_t fi = p.liege ? (size_t)id_serial(p.liege) : 0;
    if (fi >= faction_living.size()) faction_living.resize(std::max(fi + 1, factions.size() + 1));
    row_sorted_insert(*this, faction_living[fi], id, r);
}
void World::living_erase(EntityId id) {
    auto it = std::lower_bound(living.begin(), living.end(), id);
    if (it == living.end() || *it != id) return;
    const u32 r = living_row[(size_t)(it - living.begin())];
    const Person& p = row(r);
    if (p.residence && id_type(p.residence) == T_SETTLEMENT && id_index(p.residence) < settlement_living.size())
        row_sorted_erase(*this, settlement_living[id_index(p.residence)], id);
    const size_t fi = p.liege ? (size_t)id_serial(p.liege) : 0;
    if (fi < faction_living.size()) row_sorted_erase(*this, faction_living[fi], id);
    living_row.erase(living_row.begin() + (it - living.begin()));
    living.erase(it);
}
void World::set_person_residence(Person& p, EntityId new_res) {
    if (p.residence == new_res) return;
    if (p.flags & PF_ALIVE) {
        if (p.residence && id_type(p.residence) == T_SETTLEMENT && id_index(p.residence) < settlement_living.size())
            row_sorted_erase(*this, settlement_living[id_index(p.residence)], p.id);
        p.residence = new_res;
        if (new_res && id_type(new_res) == T_SETTLEMENT && id_index(new_res) < settlements.size()) {
            if (settlement_living.size() < settlements.size()) settlement_living.resize(settlements.size());
            row_sorted_insert(*this, settlement_living[id_index(new_res)], p.id, row_ref_of(p.id));
        }
    } else {
        p.residence = new_res;
    }
}
void World::set_person_liege(Person& p, EntityId new_liege) {
    if (p.liege == new_liege) return;
    if (p.flags & PF_ALIVE) {
        const size_t ofi = p.liege ? (size_t)id_serial(p.liege) : 0;
        if (ofi < faction_living.size()) row_sorted_erase(*this, faction_living[ofi], p.id);
        p.liege = new_liege;
        const size_t nfi = new_liege ? (size_t)id_serial(new_liege) : 0;
        if (nfi >= faction_living.size()) faction_living.resize(std::max(nfi + 1, factions.size() + 1));
        row_sorted_insert(*this, faction_living[nfi], p.id, row_ref_of(p.id));
    } else {
        p.liege = new_liege;
    }
}

i32 World::towns_allowed() const {
    if (!P.bounded) return INT32_MAX;
    i32 n = 0;
    for (auto& s : settlements) if (s.population > 0) ++n;
    return std::max<i32>(1, fx_floor(fx_add(fx_mul(fx_from_int(n), P.max_realm_share), FXR(1, 100))));
}
u32 World::realm_population(EntityId f) const {
    u32 n = 0;
    for (EntityId s : faction(f).settlements) n += settlement(s).population;
    return n;
}
u32 World::province_population(EntityId prov, EntityId owner) const {
    u32 n = 0;
    for (EntityId s : province(prov).settlements) if (settlement(s).owner == owner) n += settlement(s).population;
    return n;
}
const Rel* World::rel(const Person& from, EntityId to) const {
    auto it = std::lower_bound(from.rels.begin(), from.rels.end(), to, [](const Rel& r, EntityId v) { return r.to < v; });
    return (it != from.rels.end() && it->to == to) ? &*it : nullptr;
}
i16 World::opinion(const Person& from, EntityId to) const {
    const Rel* r = rel(from, to);
    return r ? r->opinion : 0;
}

void World::party_pos(const Party& p, Tick t, i32& x, i32& z) const {
    x = p.x; z = p.z;
    if (p.kind != PK_CARAVAN || p.order == PO_IDLE || !p.goal || p.arrive <= p.depart) return;
    const Settlement& g = settlement(p.goal);
    Tick span = p.arrive - p.depart, el = t - p.depart;
    if (el <= 0) return;
    if (el >= span) { x = g.x; z = g.z; return; }
    x = p.x + (i32)((i64)(g.x - p.x) * el / span);
    z = p.z + (i32)((i64)(g.z - p.z) * el / span);
}

bool World::road_weather_at(i32 x, i32 z) const {
    if (!road_weather.known || map.empty()) return false;
    const size_t pi = map.province_at(x, z);
    if (pi >= provinces.size()) return false;
    for (auto& s : slots) {
        if (!(s.flags & PSF_ACTIVE) || !s.focus_province) continue;
        if (id_index(s.focus_province) == pi) return true;
        for (EntityId n : province(s.focus_province).neighbours) if (id_index(n) == pi) return true;
    }
    return false;
}

bool World::over_mountain(i32 ax, i32 az, i32 bx, i32 bz) const {
    if (map.empty()) return false;
    const i64 dx = (i64)bx - ax, dz = (i64)bz - az;
    const i64 len = (i64)isqrt_u64((u64)(dx * dx + dz * dz)), step = map.cell_vox, end = 2 * step;
    i64 high = 0;
    for (i64 d = end; d <= len - end; d += step) {
        const u8 b = map.biome[(size_t)map.cell_of((i32)(ax + dx * d / len), (i32)(az + dz * d / len))];
        if (b == BC_MOUNTAIN) return true;
        high = b == BC_UPLAND ? high + step : 0;
        if (high >= 4096) return true;
    }
    return false;
}

// Home province of an issuer (§8.1). Partition index; -1 = homeless partition.
i32 World::province_index_of(EntityId e) const {
    switch (id_type(e)) {
    case T_SETTLEMENT: return (i32)id_index(settlement(e).province);
    case T_HOUSEHOLD: return (i32)id_index(settlement(household(e).settlement).province);
    case T_PROVINCE: return (i32)id_index(e);
    case T_PERSON: { const Person& p = person(e); return p.residence ? (i32)id_index(settlement(p.residence).province) : -1; }
    case T_FACTION: { const Faction& f = faction(e); return f.capital ? (i32)id_index(settlement(f.capital).province) : -1; }
    case T_PARTY: {                       // Map lookup under the party's position (M1: replaces the scan)
        i32 x, z; party_pos(party(e), tick, x, z);
        return (i32)map.province_at(x, z);
    }
    case T_ANIMAL: {
        const Animal& a = animal(e);
        if (id_type(a.location) == T_SETTLEMENT && id_index(a.location) < settlements.size())
            return (i32)id_index(settlement(a.location).province);
        if (id_type(a.location) == T_PROVINCE && id_index(a.location) < provinces.size())
            return (i32)id_index(a.location);
        if (id_type(a.home) == T_BUILDING && id_index(a.home) < buildings.size())
            return (i32)id_index(settlement(building(a.home).settlement).province);
        return -1;
    }
    case T_SITUATION: {
        const Situation& s = situation(e);
        if (id_type(s.place) == T_SETTLEMENT && id_index(s.place) < settlements.size())
            return (i32)id_index(settlement(s.place).province);
        if (id_type(s.place) == T_PROVINCE && id_index(s.place) < provinces.size())
            return (i32)id_index(s.place);
        return -1;
    }
    default: return -1;
    }
}

EventId World::emit(u16 kind, EntityId place, std::initializer_list<Actor> actors, EventId c0, EventId c1,
                    fx magnitude, fx importance, i64 p0, i64 p1, u16 flags, u8 origin) {
    Event e;
    e.id = make_id(T_EVENT, events.size() + 1);
    e.tick = tick; e.kind = kind; e.place = place;
    int k = 0;
    for (auto& a : actors) if (k < 4) e.actors[k++] = a;
    e.causes[0] = c0; e.causes[1] = c1;
    e.magnitude = magnitude; e.base_importance = importance;
    e.payload[0] = p0; e.payload[1] = p1; e.flags = flags; e.origin = origin;
    events.push_back(e);
    if (moves_a_border(kind)) border_moved = tick;
    if (!sites.empty()) site_event(events.back());   // M3: settlement events that change the place (sites.cpp)
    return e.id;
}

void World::add_notable_slot(EntityId pid) {
    if (notable_slots.size() != 144) notable_slots.assign(144, {});
    if (notable_slot_meta.size() != 144) notable_slot_meta.assign(144, {});
    const u64 mh = mix64(pid);
    const size_t sl = (size_t)(mh % 144);
    auto& v = notable_slots[sl];
    auto it = std::lower_bound(v.begin(), v.end(), pid);
    if (it != v.end() && *it == pid) return;
    const size_t pos = (size_t)(it - v.begin());
    v.insert(it, pid);
    const u64 eh = rng_entity(R, pid);
    NotableSlotEntry meta{
        pid,
        row_ref_of(pid),
        (u8)((mh >> 8) % 60),
        eh,
        rng_stream_h_eh(R, eh, Stream::PPL_Rumour),
        rng_stream_h_eh(R, eh, Stream::PPL_Opinion),
        rng_stream_h_eh(R, eh, Stream::SYS_ApplyOrder),
    };
    notable_slot_meta[sl].insert(notable_slot_meta[sl].begin() + (long)pos, meta);
}
void World::remove_notable_slot(EntityId pid) {
    if (notable_slots.size() != 144) return;
    const size_t sl = (size_t)(mix64(pid) % 144);
    auto& v = notable_slots[sl];
    auto it = std::lower_bound(v.begin(), v.end(), pid);
    if (it == v.end() || *it != pid) return;
    const size_t pos = (size_t)(it - v.begin());
    v.erase(it);
    if (sl < notable_slot_meta.size() && pos < notable_slot_meta[sl].size())
        notable_slot_meta[sl].erase(notable_slot_meta[sl].begin() + (long)pos);
}

void World::compact_hpersons() {
    if (hpersons.size() < 256) return;
    // Pack alive hpersons at the front grouped by (notable_slot, id) so every hourly notable slice
    // is a small contiguous block in memory (L2/L3 & TLB locality; canonical horder/save unchanged).
    std::vector<u32> perm(hpersons.size());
    for (u32 i = 0; i < (u32)hpersons.size(); ++i) perm[i] = i;
    std::vector<u32> key(hpersons.size());
    for (u32 i = 0; i < (u32)hpersons.size(); ++i) {
        const Person& p = hpersons[i];
        key[i] = (p.flags & PF_ALIVE) ? (u32)(mix64(p.id) % 144) : 256u;
    }
    std::sort(perm.begin(), perm.end(), [&](u32 a, u32 b) {
        if (key[a] != key[b]) return key[a] < key[b];
        return hpersons[a].id < hpersons[b].id;
    });
    std::vector<Person> next;
    next.reserve(hpersons.size() + 512);
    for (u32 i : perm) next.push_back(std::move(hpersons[i]));
    hpersons.swap(next);
    rebuild_hp_index();
    ++faction_gen;
    // Refresh row_ref caches in living_row, settlement_living, faction_living, notable_slot_meta.
    living.clear(); living_row.clear();
    settlement_living.assign(settlements.size(), {});
    faction_living.assign(factions.size() + 1, {});
    auto add_living_idx = [&](const Person& p, u32 r) {
        living.push_back(p.id); living_row.push_back(r);
        if (p.residence && id_type(p.residence) == T_SETTLEMENT && id_index(p.residence) < settlement_living.size())
            settlement_living[id_index(p.residence)].push_back(r);
        const size_t fi = p.liege ? (size_t)id_serial(p.liege) : 0;
        if (fi < faction_living.size()) faction_living[fi].push_back(r);
    };
    for (u32 i = 0; i < (u32)persons.size(); ++i) if (persons[i].flags & PF_ALIVE) add_living_idx(persons[i], i);
    for (u32 k : horder) if (hpersons[k].flags & PF_ALIVE) add_living_idx(hpersons[k], ROW_HASHED | k);
    for (size_t sl = 0; sl < notable_slot_meta.size(); ++sl) {
        for (auto& m : notable_slot_meta[sl]) m.row_ref = row_ref_of(m.id);
    }
    for (auto& pt : parties) {
        pt.leader_row = 0xFFFFFFFFu;
        if (pt.leader) { u32 lr = 0; if (find_person_row(pt.leader, lr)) pt.leader_row = lr; }
    }
}

void World::set_opinion(Person& p, EntityId to, i16 v, u16 add_bonds) {
    auto it = std::lower_bound(p.rels.begin(), p.rels.end(), to, [](const Rel& r, EntityId x) { return r.to < x; });
    if (it != p.rels.end() && it->to == to) {
        it->opinion = v; it->bonds |= add_bonds;
        if (it->familiarity < 250) it->familiarity += 2;
        return;
    }
    if (p.rels.size() >= REL_CAP) {       // evict lowest |opinion|*familiarity, never kin/spouse/oath/liege/life_debt (§6.11 v0.3)
        i32 worst = -1; i64 ws = 0;
        for (size_t i = 0; i < p.rels.size(); ++i) {
            const Rel& r = p.rels[i];
            if (r.bonds & (BOND_KIN | BOND_SPOUSE | BOND_OATH | BOND_LIEGE | BOND_LIFE_DEBT)) continue;
            i64 s = (i64)(r.opinion < 0 ? -r.opinion : r.opinion) * r.familiarity;
            if (worst < 0 || s < ws || (s == ws && r.to > p.rels[(size_t)worst].to)) { worst = (i32)i; ws = s; }
        }
        if (worst < 0) return;
        p.rels.erase(p.rels.begin() + worst);
    }
    Rel r{to, v, 128, add_bonds};
    it = std::lower_bound(p.rels.begin(), p.rels.end(), to, [](const Rel& a, EntityId x) { return a.to < x; });
    p.rels.insert(it, r);
}

// Continuous trait compatibility (§7.1 opinion drift, M1: every trait point counts).
static i32 compat_cont(const Person& a, const Person& b) {
    static const i32 wt[NUM_TRAITS] = {1, 3, 3, 1, 1, 1, 1, 1};
    i32 c = 0;
    for (int t = 0; t < NUM_TRAITS; ++t) c += wt[t] * a.traits[t] * b.traits[t];
    return c / 400;
}

void World::meet_locals(EntityId pid) {
    std::vector<EntityId> locals;
    {
        const Person& p = person(pid);
        each_settlement_living(p.residence, [&](const Person& q) {
            if ((q.flags & PF_ALIVE) && q.id != pid && (q.flags & PF_NOTABLE)) locals.push_back(q.id);
        });
    }
    u32 made = 0;
    for (EntityId q : locals) {
        if (made >= REL_CAP / 2) break;
        Person& a = person(pid); Person& b = person(q);
        if (b.rels.size() >= REL_CAP - 2) continue;
        i16 v = (i16)std::clamp(compat_cont(a, b), -300, 300);
        set_opinion(a, q, v); set_opinion(b, pid, v);
        ++made;
    }
}

// Genesis (§4.4, §7.1): name, traits and attributes are a pure function of the new ID, its culture
// and (for children of individuals) the parents' traits. parent2 = the other parent (0 = unknown).
static void genesis(const World& w, Person& p, const Person* par1, const Person* par2) {
    RngCursor gn(w.R, p.id, Stream::GEN_Name, 0);
    p.name_seed = gn.next_u32();
    p.sex = (u8)gn.below(2);
    // NameRef v0.3 (§6.1), no new draws: the lineage passes down the first parent's line.
    p.lineage_seed = par1 ? par1->lineage_seed : p.name_seed;
    p.parent_seed = par1 ? par1->name_seed : 0;
    RngCursor gt(w.R, p.id, Stream::GEN_Traits, 0);
    for (int t = 0; t < NUM_TRAITS; ++t) {
        i32 mean = w.culture_mean[(size_t)p.culture * NUM_TRAITS + t];
        i32 v = mean + fx_round(gt.bell(fx_from_int(25)));     // spread scaled by people.trait_spread
        v = v < -100 ? -100 : (v > 100 ? 100 : v);
        if (par1) {
            i32 pm = par2 ? (par1->traits[t] + par2->traits[t]) / 2 : par1->traits[t];
            v = (pm + v) / 2;                                    // integer, toward zero
        }
        p.traits[t] = (i8)v;
    }
    RngCursor ga(w.R, p.id, Stream::GEN_Attributes, 0);
    for (int a = 0; a < 5; ++a) p.attributes[a] = (u8)ga.range(20, 80);
}

EntityId World::spawn_person(EntityId residence, EntityId liege, TagId role, EntityId parent, Tick birth, EntityId parent2) {
    Person p;
    p.id = make_id(T_PERSON, persons.size() + 1);
    p.flags = PF_ALIVE | PF_NOTABLE | PF_PERMANENT; p.created = tick;
    p.origin_settlement = residence; p.birth_tick = birth;
    p.residence = residence; p.location = residence; p.liege = liege; p.role = role; p.parent = parent;
    p.culture = settlement(residence).culture;
    genesis(*this, p, parent ? &person(parent) : nullptr, parent2 ? &person(parent2) : nullptr);
    persons.push_back(p);
    EntityId id = persons.back().id;
    living_insert(id);
    add_notable_slot(id);
    if (parent) { person(parent).has_child = 1; set_opinion(person(id), parent, 400, BOND_KIN); set_opinion(person(parent), id, 500, BOND_KIN); }
    if (parent2) { set_opinion(person(id), parent2, 400, BOND_KIN); set_opinion(person(parent2), id, 500, BOND_KIN); }
    if (liege && (faction(liege).flags & FF_ALIVE) && faction(liege).leader && faction(liege).leader != id)
        set_opinion(person(id), faction(liege).leader, (i16)std::clamp(150 + compat_cont(person(id), person(faction(liege).leader)), -1000, 1000), BOND_LIEGE);
    meet_locals(id);
    return id;
}

// The same ID and the same genesis as promote_member below, without the row: hosts name and show a household's people
// before one of them is promoted (§5.3 "anyone can compute the ID before promotion").
Person World::member_person(EntityId hid, u32 mi) const {
    Person p;
    if (id_type(hid) != T_HOUSEHOLD || !id_serial(hid) || id_index(hid) >= households.size()) return p;
    const Household& h = household(hid);
    if (!(h.flags & HF_ALIVE) || mi >= h.members.size() || h.members[mi].promoted_id) return p;
    const Member& m = h.members[mi];
    for (u32 retry = 0;; ++retry) {
        p.id = promoted_id(h.settlement, h.household_slot, m.birth_tick, m.twin_index, retry);
        const Person* o = hperson(p.id);
        if (!o) break;
        if (o->origin_settlement == h.settlement && o->origin_household_slot == h.household_slot && o->birth_tick == m.birth_tick
            && o->twin_index == m.twin_index) return Person();   // two of one birth with one twin index: the first was promoted
    }
    p.birth_tick = m.birth_tick; p.household = hid; p.residence = h.settlement; p.culture = h.culture; p.role = h.role;
    genesis(*this, p, nullptr, nullptr);
    p.sex = m.sex;
    return p;
}

// Promotion (§5.3, §11.2 "Systems: a commoner chosen for an office ... -> Permanent").
EntityId World::promote_member(EntityId hid, u32 mi, TagId role, EntityId liege, EventId cause) {
    Household& h = household(hid);
    if (mi >= h.members.size() || h.members[mi].promoted_id) return 0;
    Member m = h.members[mi];
    EntityId sid = h.settlement;
    EntityId pid = 0;
    for (u32 retry = 0;; ++retry) {                  // collision retry, deterministic (serial apply)
        pid = promoted_id(sid, h.household_slot, m.birth_tick, m.twin_index, retry);
        const Person* o = hperson(pid);
        if (!o) break;
        if (o->origin_settlement == sid && o->origin_household_slot == h.household_slot && o->birth_tick == m.birth_tick
            && o->twin_index == m.twin_index) return 0;   // already promoted
    }
    Person p;
    p.id = pid;
    p.flags = PF_ALIVE | PF_NOTABLE | PF_HASHED | PF_PERMANENT; p.created = tick;
    p.origin_settlement = sid; p.origin_household_slot = h.household_slot; p.birth_tick = m.birth_tick; p.twin_index = m.twin_index;
    p.household = hid; p.residence = sid; p.location = sid; p.liege = liege; p.role = role;
    p.culture = h.culture;
    genesis(*this, p, nullptr, nullptr);
    p.sex = m.sex;                                   // the member record already fixed the sex
    h.members[mi].promoted_id = pid;
    hpersons.push_back(p);
    hp_index_insert((u32)hpersons.size() - 1);
    living_insert(pid);
    add_notable_slot(pid);
    if (liege && (faction(liege).flags & FF_ALIVE) && faction(liege).leader)
        set_opinion(person(pid), faction(liege).leader, (i16)std::clamp(100 + compat_cont(person(pid), person(faction(liege).leader)), -1000, 1000), BOND_LIEGE);
    meet_locals(pid);
    emit(EK_PROMOTED, sid, {{pid, AR_BENEFICIARY}}, cause, 0, FX_ONE, F(5, 100), (i64)role, 0);
    return pid;
}
EntityId World::promote_from(EntityId sid, TagId role, EntityId liege, EventId cause) {
    // politics.model living (§20.25): somebody in the middle of life, 22 to 45, whoever it falls to (by a hash of their birth and house, no
    // draw). By the eldest, as the classic model has it, nine in ten of the named were over fifty: nobody wed, hardly a ruler had a child.
    if (P.politics_living && !elders_only) {
        const Settlement& s = settlement(sid);
        EntityId bh = 0; u32 bm = 0; u64 bk = ~0ull;
        for (size_t hi = 0; hi < s.households.size(); ++hi) {
            prefetch_household_ahead(s.households, hi);
            const Household& h = household(s.households[hi]);
            for (u32 i = 0; i < h.members.size(); ++i) {
                const Member& m = h.members[i];
                const Tick d = tick - m.birth_tick;
                if (m.promoted_id || d < 22 * TICKS_PER_YEAR || d >= 46 * TICKS_PER_YEAR) continue;
                const u64 k = mix64(mix64(h.id ^ (u64)m.birth_tick) + m.twin_index);
                if (k < bk) { bk = k; bh = h.id; bm = i; }
            }
        }
        if (bh) return promote_member(bh, bm, role, liege, cause);
    }                                                    // nobody of that age: the eldest, as ever
    // The eldest unpromoted adult (18-55) of the town; ties: lowest household id, then member index.
    const Settlement& s = settlement(sid);
    if (s.eldest_ok) {
        const Tick lo = 18 * TICKS_PER_YEAR, hi = 56 * TICKS_PER_YEAR;
        for (u8 k = 0; k < s.eldest_n; ++k) {
            const auto& e = s.eldest[k];
            if (!e.hid) continue;
            const Household& h = household(e.hid);
            if (!(h.flags & HF_ALIVE) || h.settlement != sid || e.mi >= h.members.size()) continue;
            const Member& m = h.members[e.mi];
            if (m.promoted_id) continue;
            const Tick d = tick - m.birth_tick;
            if (d >= hi) continue;
            if (d < lo) return 0;     // remaining cached & uncached members are younger
            return promote_member(e.hid, e.mi, role, liege, cause);
        }
        if (s.eldest_n < 8) return 0; // no other unpromoted members < 56 existed at rebuild
    }
    EntityId bh = 0; u32 bm = 0; Tick bt = 0; bool found = false;
    for (size_t hi = 0; hi < s.households.size(); ++hi) {
        prefetch_household_ahead(s.households, hi);
        const EntityId hid = s.households[hi];
        const Household& h = household(hid);
        for (u32 i = 0; i < h.members.size(); ++i) {
            const Member& m = h.members[i];
            if (m.promoted_id) continue;
            const Tick d = tick - m.birth_tick;                // age 18..55  <=>  18 years <= d < 56 years
            if (d < 18 * TICKS_PER_YEAR || d >= 56 * TICKS_PER_YEAR) continue;
            if (!found || m.birth_tick < bt) { found = true; bt = m.birth_tick; bh = hid; bm = i; }
        }
    }
    return found ? promote_member(bh, bm, role, liege, cause) : 0;
}

EntityId World::spawn_household(EntityId sid, TagId role, u8 good) {
    Settlement& s = settlement(sid);
    Household h;
    h.id = make_id(T_HOUSEHOLD, households.size() + 1);
    h.flags = HF_ALIVE; h.created = tick; h.settlement = sid; h.household_slot = s.next_household_slot++;
    h.culture = s.culture; h.role = role; h.good = good;
    households.push_back(h);
    s.households.push_back(h.id);           // new ids are the largest: stays sorted
    return h.id;
}

void World::rebuild_settlement_cache(Settlement& s, bool with_workers) {
    s.population = 0;
    s.eldest_n = 0;
    s.eldest_ok = false;
    s.next_worker_tick = 0;
    if (!with_workers) {                    // after load: workers[] came from the snapshot
        for (EntityId hid : s.households) s.population += (u32)household(hid).members.size();
        return;
    }
    for (auto& w : s.workers) w = 0;
    // 15 <= age < 60 with age = (tick - birth) / year  <=>  tick - 60y < birth <= tick - 15y.
    const Tick lo_bt = tick - 60 * TICKS_PER_YEAR, hi_bt = tick - 15 * TICKS_PER_YEAR;
    const Tick prom_min_bt = tick - 56 * TICKS_PER_YEAR;
    Tick next_chg = (Tick)0x7FFFFFFFFFFFFFFFll;
    u8 en = 0;
    Tick eldest_cut = 0;
    const std::vector<EntityId>& hs = s.households;
    for (size_t i = 0; i < hs.size(); ++i) {
        prefetch_household_ahead(hs, i);
        const EntityId hid = hs[i];
        const Household& h = household(hid);
        const u32 nm = (u32)h.members.size();
        s.population += nm;
        const u32 g = h.good <= (u32)NUM_GOODS ? (u32)h.good : (u32)NUM_GOODS;
        u32 wg = 0;
        const Member* ms = h.members.data();
        for (u32 mi = 0; mi < nm; ++mi) {
            const Member& m = ms[mi];
            const Tick bt = m.birth_tick;
            if (bt > hi_bt) {
                const Tick tc = bt + 15 * TICKS_PER_YEAR;
                if (tc < next_chg) next_chg = tc;
            } else if (bt > lo_bt) {
                ++wg;
                const Tick tc = bt + 60 * TICKS_PER_YEAR;
                if (tc < next_chg) next_chg = tc;
            }
            if (!m.promoted_id && bt > prom_min_bt) {
                if (en < 8 || bt < eldest_cut) {
                    u8 pos = en < 8 ? en++ : 7;
                    while (pos > 0 && bt < s.eldest[pos - 1].birth_tick) {
                        s.eldest[pos] = s.eldest[pos - 1];
                        --pos;
                    }
                    s.eldest[pos] = Settlement::EldestCand{hid, mi, bt};
                    if (en == 8) eldest_cut = s.eldest[7].birth_tick;
                }
            }
        }
        s.workers[g] += wg;
    }
    s.eldest_n = en;
    s.eldest_ok = true;
    s.next_worker_tick = next_chg;
}

void World::ensure_sett_rng() {
    if (sett_rng.size() == settlements.size()) return;
    sett_rng.resize(settlements.size());
    for (size_t i = 0; i < settlements.size(); ++i) {
        const EntityId sid = settlements[i].id;
        const u64 eh = rng_entity(R, sid);
        sett_rng[i] = SettRng{
            eh,
            rng_stream_h_eh(R, eh, Stream::ECO_Production),
            rng_stream_h_eh(R, eh, Stream::ECO_Price),
            rng_stream_h_eh(R, eh, Stream::FIRE_Ignite),
            rng_stream_h_eh(R, eh, Stream::FIRE_Rebuild),
            rng_stream_h_eh(R, eh, Stream::QST_Detect),
        };
    }
}

void World::ensure_party_rng() {
    const size_t old_n = party_rng.size(), new_n = parties.size();
    if (old_n >= new_n) return;
    party_rng.resize(new_n);
    for (size_t i = old_n; i < new_n; ++i) {
        const EntityId pid = parties[i].id;
        const u64 eh = rng_entity(R, pid);
        party_rng[i] = PartyRng{
            eh,
            rng_stream_h_eh(R, eh, Stream::ECO_Caravan),
            rng_stream_h_eh(R, eh, Stream::SYS_ApplyOrder),
        };
    }
}

void World::rebuild_derived() {
    border_moved = 0;
    for (size_t i = events.size(); i-- > 0;) if (moves_a_border(events[i].kind)) { border_moved = events[i].tick; break; }
    sett_rng.clear();
    party_rng.clear();
    if (routes.size() < settlements.size()) attach_place_roads(*this);   // places.cpp: a founded place's roads are not saved
    for (auto& s : settlements) s.households.clear();
    for (auto& h : households) if (h.flags & HF_ALIVE) settlement(h.settlement).households.push_back(h.id);
    for (auto& s : settlements) { rebuild_settlement_cache(s, false); s.buildings_dirty = true; }
    notable_slots.assign(144, {});
    notable_slot_meta.assign(144, {});
    rebuild_hp_index();
    living.clear(); living_row.clear();
    settlement_living.assign(settlements.size(), {});
    faction_living.assign(factions.size() + 1, {});
    auto add_living_idx = [&](const Person& p, u32 r) {
        living.push_back(p.id); living_row.push_back(r);
        if (p.residence && id_type(p.residence) == T_SETTLEMENT && id_index(p.residence) < settlement_living.size())
            settlement_living[id_index(p.residence)].push_back(r);
        const size_t fi = p.liege ? (size_t)id_serial(p.liege) : 0;
        if (fi < faction_living.size()) faction_living[fi].push_back(r);
    };
    for (auto& p : persons) p.has_child = 0;
    for (auto& p : hpersons) p.has_child = 0;
    for (const auto& p : persons) if (p.parent && person_exists(p.parent)) person(p.parent).has_child = 1;
    for (const auto& p : hpersons) if (p.parent && person_exists(p.parent)) person(p.parent).has_child = 1;
    for (u32 i = 0; i < (u32)persons.size(); ++i) if (persons[i].flags & PF_ALIVE) add_living_idx(persons[i], i);
    for (u32 k : horder) if (hpersons[k].flags & PF_ALIVE) add_living_idx(hpersons[k], ROW_HASHED | k);   // ascending already
    each_person([&](const Person& p) { if ((p.flags & PF_ALIVE) && (p.flags & PF_NOTABLE)) add_notable_slot(p.id); });
    live_armies.clear(); live_caravans.clear();
    for (auto& p : parties) {
        party_added(p);
        p.leader_row = 0xFFFFFFFFu;
        if (p.leader) { u32 lr = 0; if (find_person_row(p.leader, lr)) p.leader_row = lr; }
    }
    live_animals.clear();
    settlement_animals.assign(settlements.size(), {});
    province_wolves.assign(provinces.size(), {});
    for (auto& a : animals) animal_added(a);
    open_situations.clear();
    settlement_open_sits.assign(settlements.size(), {});
    for (auto& s : situations) situation_opened(s);
    fires_burning = 0;
    for (auto& s : settlements) if (s.fire_active) ++fires_burning;
    settlement_buildings.assign(settlements.size(), {});      // M3: Settlement.buildings, ascending slot
    for (u32 i = 0; i < (u32)buildings.size(); ++i) {
        const Building& b = buildings[i];
        if (id_index(b.settlement) < settlement_buildings.size()) settlement_buildings[id_index(b.settlement)].push_back(i);
    }
    lot_buckets.clear(); lot_bucket_used = 0; lot_next.clear(); plot_cursor.clear(); lot_index_ok = false;   // M3 plot index: rebuilt on first use (sites.cpp)
    ++faction_gen;
    touched.clear();
}

void World::refresh_province_owner(EntityId prov, EventId cause) {
    Province& pv = province(prov);
    EntityId owner = settlement(pv.capital).owner;
    if (owner == pv.owner) return;
    pv.owner = owner;
    each_person([&](Person& p) { if (p.office == prov && p.liege != owner) p.office = 0; });
    appoint_governor(prov, cause);
}

void World::appoint_governor(EntityId prov, EventId cause) {
    EntityId owner = province(prov).owner;
    if (!owner) return;
    bool governed = false;
    each_living([&](const Person& p) { if ((p.flags & PF_ALIVE) && p.office == prov) governed = true; });
    if (governed) return;
    EntityId best = 0; u8 bp = 0;
    each_faction_living(owner, [&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.liege != owner || p.office || p.role == ROLE_RULER || p.role == ROLE_HEIR || p.role == ROLE_CHILD) return;
        if (settlement(p.residence).province != prov) return;
        if (!best || p.attributes[3] > bp) { best = p.id; bp = p.attributes[3]; }      // Presence, then lowest id
    });
    if (!best) best = promote_from(province(prov).capital, ROLE_NOBLE, owner, cause);   // raise a commoner
    if (best) {
        Person& b = person(best);
        b.office = prov; b.role = ROLE_NOBLE;
        const EventId ev = emit(EK_OFFICE_GRANTED, prov, {{best, AR_BENEFICIARY}, {owner, AR_AGENT}}, cause, 0, FX_ONE, F(1, 10));
        remember_wrong(ev, owner);
    }
}

void World::set_settlement_owner(EntityId sid, EntityId nf, EventId cause) {
    Settlement& s = settlement(sid);
    EntityId of = s.owner;
    if (of == nf) return;
    if (of) sorted_erase(faction(of).settlements, sid);
    if (nf) sorted_insert(faction(nf).settlements, sid);
    s.owner = nf; s.besieger = 0; s.siege_progress = 0;
    ++faction_gen;                                           // whose realm is vast is read from the towns (NotablePassCache)
    if (s.site && id_index(s.site) < sites.size()) site(s.site).occupant = nf;   // M3 Site row
    EntityId of_leader = of ? faction(of).leader : 0;
    each_settlement_living(sid, [&](Person& p) {
        if (!(p.flags & PF_ALIVE) || p.residence != sid || p.liege != of) return;
        if (of && of_leader == p.id) return;                 // a ruler flees with the realm (handled below)
        set_person_liege(p, nf);
        if (p.plot) p.plot = 0;
        if (of && faction(of).heir == p.id) { faction(of).heir = 0; p.role = ROLE_NOBLE; }
        else if (p.role == ROLE_HEIR) p.role = ROLE_NOBLE;
    });
    refresh_province_owner(s.province, cause);
    if (of && faction(of).flags & FF_ALIVE) {
        Faction& f = faction(of);
        if (f.settlements.empty()) { destroy_realm(of, nf, cause); return; }
        if (f.capital == sid) {                                // move the court to the largest holding
            EntityId best = f.settlements[0];
            for (EntityId x : f.settlements) if (settlement(x).population > settlement(best).population) best = x;
            f.capital = best;
            f.legitimacy = fx_max(0, fx_sub(f.legitimacy, F(15, 100)));
            ++faction_gen;
            EntityId lead = f.leader, heir = f.heir;
            for (EntityId q : {lead, heir}) if (q && person_exists(q)) { Person& r = person(q); set_person_residence(r, best); r.location = best; }
            emit(EK_CAPITAL_MOVED, best, {{of, AR_VICTIM}, {nf, AR_AGENT}}, cause, 0, FX_ONE, F(45, 100), (i64)sid);
        }
    }
}

void World::end_war(EntityId a, EntityId b) {
    auto drop = [](std::vector<War>& v, EntityId o) {
        v.erase(std::remove_if(v.begin(), v.end(), [o](const War& w) { return w.other == o; }), v.end());
    };
    drop(faction(a).wars, b); drop(faction(b).wars, a);
}

void World::destroy_realm(EntityId fid, EntityId conqueror, EventId cause) {
    Faction& f0 = faction(fid);
    if (!(f0.flags & FF_ALIVE)) return;
    f0.flags &= ~FF_ALIVE;
    ++faction_gen;
    std::vector<EntityId> others;
    for (auto& w : f0.wars) others.push_back(w.other);
    for (EntityId o : others) end_war(fid, o);
    for (auto& t : faction(fid).treaties) {
        auto& v = faction(t.other).treaties;
        v.erase(std::remove_if(v.begin(), v.end(), [fid](const War& x) { return x.other == fid; }), v.end());
    }
    faction(fid).treaties.clear();
    Faction& f = faction(fid);
    if (f.army) { party_died(party(f.army)); f.army = 0; }
    if (f.plot) { situation(f.plot).state = SS_CLOSED; f.plot = 0; }
    {
        const size_t fi = (size_t)id_serial(fid);
        std::vector<u32> rows;
        if (fi < faction_living.size()) rows = faction_living[fi];
        for (u32 r : rows) {
            Person& p = row(r);
            if (!(p.flags & PF_ALIVE)) continue;
            if (p.plot && situation(p.plot).subjects[0] == fid) p.plot = 0;
            if (p.liege != fid) continue;
            set_person_liege(p, conqueror); p.plot = 0;
            if (p.role == ROLE_RULER || p.role == ROLE_HEIR) p.role = ROLE_NOBLE;
        }
    }
    std::vector<EntityId> rest = faction(fid).settlements;            // normally empty
    for (EntityId s : rest) set_settlement_owner(s, conqueror, cause);
    EventId ev = emit(EK_REALM_FELL, faction(fid).capital, {{fid, AR_VICTIM}, {conqueror, AR_AGENT}, {faction(fid).leader, AR_VICTIM}}, cause, 0,
                      FX_ONE, FX_ONE);
    witness(ev);
}

void World::queue_reaction(EntityId target, EventId cause, u16 kind) {
    reactions.push_back(Reaction{target, cause, reaction_seq++, kind, tick + 1});
}

// The eldest living child of `pid` who is an adult (>= min_age) of the same allegiance; 0 = none.
static EntityId eldest_child(const World& w, EntityId pid, EntityId liege, i64 min_age) {
    if (!w.person(pid).has_child) return 0;
    EntityId best = 0; Tick bt = 0;
    w.each_faction_living(liege, [&](const Person& c) {
        if (!(c.flags & PF_ALIVE) || c.parent != pid || c.liege != liege) return;
        if (w.age_years(c.birth_tick) < min_age || c.role == ROLE_RULER) return;
        if (!best || c.birth_tick < bt) { best = c.id; bt = c.birth_tick; }
    });
    return best;
}

void World::kill_person(EntityId pid, EventId cause) {
    Person& p0 = person(pid);
    if (!(p0.flags & PF_ALIVE)) return;
    p0.flags &= ~PF_ALIVE; p0.death_tick = tick;
    living_erase(pid);
    remove_notable_slot(pid);
    if (p0.spouse && person_exists(p0.spouse)) person(p0.spouse).spouse = 0;      // widowed
    if (p0.household && (p0.flags & PF_HASHED)) {             // the member record leaves the household
        Household& h = household(p0.household);
        size_t removed_mi = h.members.size();
        Tick removed_bt = 0;
        bool erased = false;
        for (size_t i = 0; i < h.members.size(); ++i)
            if (h.members[i].promoted_id == pid) {
                removed_bt = h.members[i].birth_tick;
                h.members.erase(h.members.begin() + (long)i);
                removed_mi = i;
                erased = true;
                break;
            }
        Settlement& hs = settlement(h.settlement);
        if (hs.eldest_ok && erased) {
            // Removing an already-promoted member invalidates any cached slot pointing to it and shifts higher indices by -1.
            for (u8 k = 0; k < hs.eldest_n; ++k) {
                if (hs.eldest[k].hid != h.id) continue;
                if (hs.eldest[k].mi == removed_mi) hs.eldest[k].hid = 0;
                else if (hs.eldest[k].mi > removed_mi) --hs.eldest[k].mi;
            }
        }
        if (h.members.empty() && (h.flags & HF_ALIVE)) {
            h.flags &= ~HF_ALIVE;
            sorted_erase(hs.households, h.id);
            hs.buildings_dirty = true;
            hs.next_worker_tick = 0;
            touched.push_back(h.settlement);
        } else if (erased && tick < hs.next_worker_tick && !hs.buildings_dirty) {
            // No member in hs crossed age 15 or 60 since the last rebuild: update population/workers in O(1).
            --hs.population;
            if (removed_bt <= tick - 15 * TICKS_PER_YEAR && removed_bt > tick - 60 * TICKS_PER_YEAR) {
                const u32 g = h.good <= (u32)NUM_GOODS ? (u32)h.good : (u32)NUM_GOODS;
                --hs.workers[g];
            }
        } else {
            hs.next_worker_tick = 0;
            touched.push_back(h.settlement);
        }
    }
    Person& p = person(pid);
    EntityId fid = p.liege;
    if (p.plot) {
        Situation& s = situation(p.plot);
        if (s.wanting[0] == pid && s.state == SS_OPEN) {   // leaderless plots dissolve
            s.state = SS_CLOSED;
            EntityId sid = s.id;
            EntityId sfid = s.subjects[0];
            each_faction_living(sfid, [&](Person& q) { if (q.plot == sid) q.plot = 0; });   // the dead hold no plot
            if (fid && faction(fid).plot == sid) { faction(fid).plot = 0; ++faction_gen; }
        }
        person(pid).plot = 0;
    }
    if (!fid) {
        // Free folk (no realm): the town keeps its headmen. An adult child takes up the role, else the
        // eldest free adult of the town is raised (§5.3). Outlaws and children are not replaced.
        const Person& d = person(pid);
        if ((d.flags & PF_OUTLAW) || d.role == ROLE_CHILD || !d.residence || settlement(d.residence).owner) return;
        EntityId residence = d.residence; TagId role = d.role;
        EntityId c = eldest_child(*this, pid, 0, 16);
        if (c) { Person& ch = person(c); if (ch.role == ROLE_CHILD) ch.role = role; return; }
        promote_from(residence, role, 0, cause);
        return;
    }
    if (!(faction(fid).flags & FF_ALIVE)) return;
    if (faction(fid).leader == pid) { queue_reaction(fid, cause, RK_SUCCESSION); return; }
    // Keep the notable roster: dynasties pass offices to adult children, the heir is the ruler's
    // eldest child, and other roles are filled by promoting a commoner of the same town (§5.3).
    EntityId residence = person(pid).residence, office = person(pid).office; TagId role = person(pid).role;
    bool was_heir = faction(fid).heir == pid || role == ROLE_HEIR;
    person(pid).office = 0;
    if (was_heir) {
        Faction& f = faction(fid);
        f.heir = 0;
        EntityId ruler = f.leader;
        if (!ruler) return;
        EntityId c = eldest_child(*this, ruler, fid, 0);
        if (c) { faction(fid).heir = c; if (person(c).role != ROLE_CHILD || age_years(person(c).birth_tick) >= 16) person(c).role = ROLE_HEIR; return; }
        EntityId sp = person(ruler).spouse;
        EntityId nid = spawn_person(person(ruler).residence, fid, ROLE_HEIR, ruler, tick - 10 * TICKS_PER_YEAR, sp);
        faction(fid).heir = nid;
        return;
    }
    if (role == ROLE_CHILD) return;
    EntityId c = eldest_child(*this, pid, fid, 16);
    if (c) {
        Person& ch = person(c);
        if (ch.role == ROLE_CHILD || ch.role == ROLE_NOBLE) ch.role = role;
        if (office && !ch.office) { ch.office = office; office = 0; }
    }
    if (office) { appoint_governor(office, cause); return; }
    if (c) return;
    if (!promote_from(residence, role, fid, cause))
        spawn_person(residence, fid, role, pid, tick - 22 * TICKS_PER_YEAR);
}

// ---------------------------------------------------------------- information (§9.4, §6.11 INFO)
static EntityId leader_of(const World& w, EntityId f) { return f && id_type(f) == T_FACTION ? w.faction(f).leader : 0; }
static i32 cl(i32 v) { return v < -100 ? -100 : (v > 100 ? 100 : v); }

bool vast_realm(const World& w, EntityId realm) {
    if (!w.P.politics_living || w.P.bounded || !realm || id_type(realm) != T_FACTION || !(w.faction(realm).flags & FF_ALIVE)) return false;
    size_t held = 0;
    for (auto& g : w.factions) if (g.flags & FF_ALIVE) held += g.settlements.size();
    return w.faction(realm).settlements.size() * 2 >= held;
}
// The late ruler's blood whom a succession set aside, his children, his brothers and sisters: where a stranger took the seat, or a child
// born after them; and where one born before them took it, if they have the better head and bearing for it, and he birth alone.
static bool passed_over(const World& w, const Person& p, const Event& e) {
    const EntityId heir = e.actors[1].id, old = e.actors[2].id;
    if (e.actors[3].id == p.id && e.actors[3].role == AR_VICTIM) return true;      // the lord whose name came second
    if (!heir || !old || p.id == heir || p.id == old || !w.person_exists(heir) || !w.person_exists(old)) return false;
    const Person& h = w.person(heir); const Person& o = w.person(old);
    if (h.parent == p.id) return false;                      // his own child sits there
    const bool abler = p.attributes[2] + p.attributes[3] > h.attributes[2] + h.attributes[3];
    if (p.parent == old) return h.parent != old || p.birth_tick < h.birth_tick || abler;
    return p.parent && p.parent == o.parent && (h.parent != old || abler);
}
// His parent held the office that went to a stranger: the parent is in the event the grant came of (a death, a sentence).
static bool house_put_out(const World& w, const Person& p, const Event& e) {
    if (!p.parent || p.id == e.actors[0].id || !e.causes[0] || id_index(e.causes[0]) >= w.events.size()) return false;
    const Event& c = w.event(e.causes[0]);
    if (c.kind == EK_SETTLEMENT_CAPTURED || w.person(e.actors[0].id).parent == p.parent) return false;
    for (const Actor& a : c.actors) if (a.id == p.parent) return true;
    return false;
}
static bool kin_of(const Person& p, const World& w, EntityId other) {
    if (!other || !w.person_exists(other)) return false;
    const Person& o = w.person(other);
    return p.parent == other || o.parent == p.id || p.spouse == other || (p.parent && p.parent == o.parent);
}

// Who an event is "about" for the opinion model: the ruler whose realm acted or failed.
static EntityId fact_subject(const World& w, const Person& p, const Event& e) {
    switch (e.kind) {
    case EK_WAR_DECLARED: case EK_PEACE: case EK_ANNEXED: case EK_MARRIAGE_PACT:
        return leader_of(w, p.liege == e.actors[1].id ? e.actors[1].id : e.actors[0].id);
    case EK_BATTLE: case EK_SETTLEMENT_CAPTURED: case EK_SACKED:
        return leader_of(w, p.liege == e.actors[0].id ? e.actors[0].id : e.actors[1].id);
    case EK_EXECUTION: return e.actors[1].id;
    // §20.22: in one vast realm a wrong done to one's own house has a name.
    case EK_SUCCESSION: return e.actors[0].id == p.liege && vast_realm(w, p.liege) && passed_over(w, p, e) ? e.actors[1].id : 0;
    case EK_OFFICE_GRANTED: return leader_of(w, e.actors[1].id);
    case EK_HEAVY_TAXES: return e.actors[1].id;
    case EK_PLOT_REVEALED: return leader_of(w, e.actors[0].id);
    case EK_FAMINE: case EK_FIRE_CONTAINED: case EK_CARAVAN_LOST: case EK_REBUILT: case EK_RELIEF: case EK_RIOT: case EK_TRIAL:
        return e.place && id_type(e.place) == T_SETTLEMENT ? leader_of(w, w.settlement(e.place).owner) : 0;
    case EK_FELL_IN_BATTLE: return e.actors[0].id;
    case EK_INJECTOR_STARTED: return e.subkind == INK_PROPHET ? e.actors[0].id : 0;
    case EK_DEED: return e.actors[0].id;
    case EK_SITUATION_OPENED: case EK_SITUATION_CLOSED:
    case EK_SITE_CLEARED: case EK_THREAT_ESCALATED: case EK_MONSTER_RAID: case EK_CARAVAN_RECOVERED:
    case EK_RECONCILED: case EK_FEUD_ESCALATED: case EK_DEBT_FORGIVEN:
    case EK_DEBT_COLLECTED: case EK_MISSING_PRESUMED_DEAD:
        if (e.actors[0].id && id_type(e.actors[0].id) == T_PERSON) return e.actors[0].id;
        return e.place && id_type(e.place) == T_SETTLEMENT ? leader_of(w, w.settlement(e.place).owner) : 0;
    default: return 0;
    }
}

// The fates of realms and lands a notable keeps in mind (living politics, SIM_CONTRACT §20.15): who took a throne,
// which realm is no more, the plague. They weigh on no opinion (fact_subject is 0) and at most kFateFacts of a
// person's FACT_CAP rows are of them, so the wars and what a person lived through keep their place.
constexpr size_t kFateFacts = 2;
constexpr u8 kFateSalience = 230;     // who sees one happen holds it as he holds a war declared (0.9)
static bool is_fate(u16 kind) { return kind == EK_SUCCESSION || kind == EK_REALM_FELL || kind == EK_PLAGUE; }

i8 fact_valence(const World& w, const Person& p, const Event& e) {
    const i8* t = p.traits;
    const bool home = e.place && e.place == p.residence;
    switch (e.kind) {
    case EK_WAR_DECLARED:
        if (p.liege == e.actors[0].id) return (i8)cl(t[T_BOLD] / 2 + t[T_AMBITIOUS] / 4 - t[T_KIND] / 4);
        if (p.liege == e.actors[1].id) return (i8)cl(-20 + t[T_BOLD] / 5);     // rallying: Bold rise to it
        return 0;
    case EK_PEACE:
        if (p.liege == e.actors[0].id || p.liege == e.actors[1].id) return (i8)cl(t[T_KIND] / 3 - t[T_BOLD] / 5 - t[T_AMBITIOUS] / 5 + 5);
        return 0;
    case EK_BATTLE:
        if (p.liege == e.actors[0].id) return (i8)cl(25 + t[T_BOLD] / 5);
        if (p.liege == e.actors[1].id) return (i8)cl(-25 + t[T_LOYAL] / 5);
        return 0;
    case EK_SETTLEMENT_CAPTURED:
        if (p.liege == e.actors[1].id) return (i8)(home ? -60 : -25);
        if (p.liege == e.actors[0].id) return (i8)cl(15 + t[T_AMBITIOUS] / 5);
        return 0;
    case EK_SACKED: return p.liege == e.actors[1].id ? (i8)(home ? -70 : -30) : (i8)cl(t[T_KIND] < 0 ? 10 : -10);
    case EK_SIEGE_LAID:
        if (p.liege == e.actors[1].id) return (i8)(home ? -55 : -20);
        return p.liege == e.actors[0].id ? (i8)cl(10 + t[T_BOLD] / 5) : 0;
    case EK_SIEGE_LIFTED:
        if (p.liege == e.actors[0].id) return (i8)(home ? 50 : 20);
        return p.liege == e.actors[1].id ? (i8)-10 : 0;
    case EK_RIOT:                                // before the granary, and then what came of it
        if (!home) return 0;
        return e.subkind == RIOT_UNHEARD ? (i8)-cl(45 - t[T_LOYAL] / 5) : e.subkind == RIOT_HEARD ? (i8)10 : e.subkind == RIOT_ROSE ? (i8)-15 : e.subkind >= RIOT_GIVEN ? (i8)-cl(30 - t[T_LOYAL] / 5) : (i8)0;
    case EK_TRIAL:                               // one of ours before his bench
        if (!home) return 0;
        return e.subkind == TRIAL_SENT_AWAY ? (i8)-cl(35 - t[T_LOYAL] / 5) : e.subkind == TRIAL_FINED ? (i8)-cl(20 - t[T_LOYAL] / 5) : e.subkind == TRIAL_LET_GO ? (i8)10 : (i8)-15;
    case EK_RELIEF: return home ? (i8)cl(25 + t[T_LOYAL] / 5) : 0;   // bread in the worst week
    case EK_EXECUTION:
        if (p.liege && kin_of(p, w, e.actors[0].id) && vast_realm(w, p.liege)) return (i8)-90;
        return (i8)cl(-t[T_KIND] / 2 - t[T_HONEST] / 5 + (t[T_LOYAL] > 0 ? t[T_LOYAL] / 5 : 0));
    case EK_PLOT_REVEALED: return p.liege == e.actors[0].id ? (i8)cl(t[T_LOYAL] / 3) : 0;
    case EK_FAMINE: return home ? (i8)-35 : 0;
    case EK_INJECTOR_STARTED:                    // a prophet moves the pious and annoys the rest; beasts on the move frighten
        if (!home) return 0;
        return e.subkind == INK_PROPHET ? (i8)(t[T_PIOUS] >= 0 ? 25 : -15) : (i8)-25;
    case EK_FIRE_CONTAINED: return home ? (i8)cl(15 - (i32)(e.magnitude * 50 / 65536)) : 0;
    case EK_REBUILT: return home ? (i8)20 : 0;
    case EK_CARAVAN_LOST: return home ? (i8)-12 : 0;
    case EK_MARRIAGE_PACT: return (p.liege == e.actors[0].id || p.liege == e.actors[1].id) ? (i8)cl(10 + t[T_KIND] / 5) : 0;
    case EK_FELL_IN_BATTLE: return (i8)cl(t[T_BOLD] / 3 + t[T_LOYAL] / 4);
    case EK_DEED: {
        const bool direct = (p.id == e.actors[1].id || p.id == e.actors[2].id);
        switch (e.deed_kind) {
        case DK_GIFT: case DK_TRADE: case DK_ESCORT: case DK_RESCUE: case DK_HEAL: case DK_EXTINGUISH: case DK_MEDIATE:
            return (i8)cl((home || direct ? 35 : 15) + t[T_KIND] / 5);
        case DK_KILL:
            if (e.subkind == DS_KILL_BANDIT_CAPTAIN) return (i8)cl((home ? 45 : 20) + t[T_BOLD] / 5);
            if (e.subkind == DS_CLEAR_LAIR) return (i8)cl((home ? 35 : 15) + t[T_BOLD] / 5);
            return (i8)cl(-(home || direct ? 55 : 25) - t[T_KIND] / 4);
        case DK_ARSON: case DK_THEFT: case DK_ASSAULT: case DK_VANDALISM: case DK_POISON: case DK_DESECRATE:
            return (i8)cl(-(home || direct ? 60 : 25) - t[T_HONEST] / 5);
        default:
            return (i8)(home || direct ? 10 : 5);
        }
    }
    case EK_SITUATION_OPENED: return home ? (i8)-15 : 0;
    case EK_SITUATION_CLOSED:
        if (!home) return 0;
        if (e.payload[0] == SO_RESOLVED || e.payload[0] == SO_MOOT) return (i8)20;
        return (i8)-20;
    case EK_PLACE_FOUNDED: case EK_PLACE_HELPED: case EK_PLACE_HELD: return home ? (i8)30 : (i8)cl(8 + t[T_KIND] / 8);
    case EK_HOUSEHOLD_CAME: return home ? (i8)15 : 0;
    case EK_HOUSEHOLD_LEFT: return home ? (i8)-12 : 0;
    case EK_PLACE_RAIDED: return home ? (i8)-45 : (i8)cl(-10 - t[T_KIND] / 8);
    case EK_SITE_CLEARED: case EK_CARAVAN_RECOVERED: case EK_RECONCILED: case EK_DEBT_FORGIVEN:
        return home ? (i8)25 : 0;
    case EK_THREAT_ESCALATED: case EK_MONSTER_RAID: case EK_FEUD_ESCALATED: case EK_MISSING_PRESUMED_DEAD:
        return home ? (i8)-25 : 0;
    case EK_DEBT_COLLECTED:
        return home ? (i8)(t[T_KIND] > 0 ? -10 : 10) : 0;
    case EK_SUCCESSION:                          // the realm's own people; the loyal grieve, the rest look forward
        if (!w.P.politics_living || !(home || p.liege == e.actors[0].id)) return 0;
        if (p.liege == e.actors[0].id && passed_over(w, p, e) && vast_realm(w, p.liege)) return (i8)-90;
        return t[T_LOYAL] >= 0 ? (i8)-10 : (i8)10;
    case EK_REALM_FELL:                          // its people are sworn to the conqueror by now (fold_faction)
        if (!w.P.politics_living || !(home || (p.liege && p.liege == e.actors[1].id))) return 0;
        return home ? (i8)-50 : (i8)15;
    case EK_PLAGUE: return w.P.politics_living && home ? (i8)-40 : 0;
    case EK_OFFICE_GRANTED: return p.liege == e.actors[1].id && house_put_out(w, p, e) && vast_realm(w, p.liege) ? (i8)-75 : 0;
    case EK_HEAVY_TAXES:                         // he answers for it to his towns: the more the levy is over what they bear, the worse
        if (p.id != e.actors[0].id || e.payload[1] <= 0) return 0;
        return (i8)-std::min<i64>(90, 50 + (e.payload[0] - e.payload[1]) * 100 / e.payload[1]);
    default: return 0;
    }
}

bool World::learn(Person& p, const Event& e, u8 hops, u8 salience) {
    if (!(p.flags & PF_ALIVE) || salience == 0) return false;
    auto it = std::lower_bound(p.facts.begin(), p.facts.end(), e.id, [](const Fact& f, EventId v) { return f.event < v; });
    if (it != p.facts.end() && it->event == e.id) {
        if (salience > it->salience) { it->salience = salience; return true; }
        return false;
    }
    i8 v = fact_valence(*this, p, e);
    if (v == 0) return false;
    Fact f{e.id, fact_subject(*this, p, e), v, salience, hops, tick};
    size_t drop = p.facts.size(), fates = 0;       // drop: the row to let go (none yet)
    if (is_fate(e.kind) && !f.subject) {           // (one's own wrong is no news of the realm) an old fate makes way for a new one before anything else does
        size_t oldest = drop;
        for (size_t i = 0; i < p.facts.size(); ++i) {
            if (p.facts[i].subject || !is_fate(event(p.facts[i].event).kind)) continue;
            ++fates;
            if (oldest == p.facts.size() || p.facts[i].learned < p.facts[oldest].learned) oldest = i;
        }
        if (fates >= kFateFacts) drop = oldest;
    }
    if (p.facts.size() >= FACT_CAP) {     // evict: lowest salience, then oldest, then lowest event id
        size_t worst = 0;
        for (size_t i = 1; i < p.facts.size(); ++i) {
            const Fact& a = p.facts[i]; const Fact& b = p.facts[worst];
            if (a.salience < b.salience || (a.salience == b.salience && a.learned < b.learned)) worst = i;
        }
        if (p.facts[worst].salience > salience) return false;
        if (drop == p.facts.size()) drop = worst;
    }
    if (drop < p.facts.size()) p.facts.erase(p.facts.begin() + (long)drop);
    it = std::lower_bound(p.facts.begin(), p.facts.end(), e.id, [](const Fact& a, EventId x) { return a.event < x; });
    p.facts.insert(it, f);
    return true;
}

// Those an event wronged in their own house learn it wherever they live, children too (§20.22). Only in one vast realm: elsewhere a
// wronged lord has another crown to ride to, and his grudge is told in risings, leagues and wars.
void World::remember_wrong(EventId ev, EntityId realm) {
    if (!vast_realm(*this, realm)) return;
    const Event e = event(ev);
    each_faction_living(realm, [&](Person& p) {
        if (!(p.flags & PF_ALIVE) || (p.flags & PF_PLAYER) || p.liege != realm) return;
        const bool his = e.kind == EK_SUCCESSION ? passed_over(*this, p, e) : e.kind == EK_OFFICE_GRANTED ? house_put_out(*this, p, e)
                       : e.kind == EK_HEAVY_TAXES ? p.id == e.actors[0].id : e.kind == EK_EXECUTION && kin_of(p, *this, e.actors[0].id);
        if (his) learn(p, e, 0, kFateSalience);
    });
}

void World::witness(EventId ev) {
    const Event& e = event(ev);
    u8 sal = (u8)std::clamp((i32)(e.base_importance >> 8), 32, 255);
    if (P.politics_living && is_fate(e.kind)) sal = std::max(sal, kFateSalience);
    EntityId fids[5] = {};
    int nf = 0;
    auto push_fid = [&](EntityId f) {
        if (!f) return;
        for (int i = 0; i < nf; ++i) if (fids[i] == f) return;
        fids[nf++] = f;
    };
    for (int k = 0; k < 4; ++k) if (e.actors[k].id && id_type(e.actors[k].id) == T_FACTION) push_fid(e.actors[k].id);
    EntityId place_owner = e.place && id_type(e.place) == T_SETTLEMENT ? settlement(e.place).owner : 0;
    if (place_owner) push_fid(place_owner);
    if (e.place && id_type(e.place) == T_SETTLEMENT) {
        each_settlement_living(e.place, [&](Person& p) {
            if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.role == ROLE_CHILD) return;
            learn(p, e, 0, sal);
        });
    }
    for (int i = 0; i < nf; ++i) {
        each_faction_living(fids[i], [&](Person& p) {
            if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.role == ROLE_CHILD) return;
            if (e.place && p.residence == e.place) return;        // already learned in the place loop above
            if (p.office || p.role == ROLE_RULER || p.role == ROLE_HEIR) learn(p, e, 0, sal);
        });
    }
}
} // namespace chr
