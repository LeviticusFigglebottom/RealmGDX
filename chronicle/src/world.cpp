// World helpers. Query helpers are pure; mutation helpers run only in APPLY/REDUCE (serial).
#include <algorithm>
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
void World::animal_added(const Animal& a) {
    if (a.flags & AF_ALIVE) sorted_insert(live_animals, a.id);
}
void World::animal_died(Animal& a) {
    if (!(a.flags & AF_ALIVE)) return;
    a.flags &= ~AF_ALIVE;
    a.death_tick = tick;
    sorted_erase(live_animals, a.id);
}
void World::situation_opened(const Situation& s) {
    if (s.state == SS_OPEN && s.kind != SK_PLOT) sorted_insert(open_situations, s.id);
}
void World::situation_closed(const Situation& s) {
    sorted_erase(open_situations, s.id);
}
void World::living_insert(EntityId id) {
    auto it = std::lower_bound(living.begin(), living.end(), id);
    if (it != living.end() && *it == id) return;
    u32 r = id_hashed(id) ? (ROW_HASHED | (u32)(hperson(id) - hpersons.data())) : (u32)id_index(id);
    living_row.insert(living_row.begin() + (it - living.begin()), r);
    living.insert(it, id);
}
void World::living_erase(EntityId id) {
    auto it = std::lower_bound(living.begin(), living.end(), id);
    if (it == living.end() || *it != id) return;
    living_row.erase(living_row.begin() + (it - living.begin()));
    living.erase(it);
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
    if (!sites.empty()) site_event(events.back());   // M3: settlement events that change the place (sites.cpp)
    return e.id;
}

void World::add_notable_slot(EntityId pid) {
    if (notable_slots.empty()) notable_slots.resize(144);
    sorted_insert(notable_slots[mix64(pid) % 144], pid);
}
void World::remove_notable_slot(EntityId pid) { if (!notable_slots.empty()) sorted_erase(notable_slots[mix64(pid) % 144], pid); }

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
        each_living([&](const Person& q) {
            if ((q.flags & PF_ALIVE) && q.id != pid && q.residence == p.residence && (q.flags & PF_NOTABLE)) locals.push_back(q.id);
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
static void genesis(World& w, Person& p, const Person* par1, const Person* par2) {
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
    if (parent) { set_opinion(person(id), parent, 400, BOND_KIN); set_opinion(person(parent), id, 500, BOND_KIN); }
    if (parent2) { set_opinion(person(id), parent2, 400, BOND_KIN); set_opinion(person(parent2), id, 500, BOND_KIN); }
    if (liege && (faction(liege).flags & FF_ALIVE) && faction(liege).leader && faction(liege).leader != id)
        set_opinion(person(id), faction(liege).leader, (i16)std::clamp(150 + compat_cont(person(id), person(faction(liege).leader)), -1000, 1000), BOND_LIEGE);
    meet_locals(id);
    return id;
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
    // The eldest unpromoted adult (18-55) of the town; ties: lowest household id, then member index.
    const Settlement& s = settlement(sid);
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
    if (!with_workers) {                    // after load: workers[] came from the snapshot
        for (EntityId hid : s.households) s.population += (u32)household(hid).members.size();
        return;
    }
    for (auto& w : s.workers) w = 0;
    // 15 <= age < 60 with age = (tick - birth) / year  <=>  15 years <= tick - birth < 60 years.
    const Tick lo = 15 * TICKS_PER_YEAR, hi = 60 * TICKS_PER_YEAR;
    const std::vector<EntityId>& hs = s.households;
    for (size_t i = 0; i < hs.size(); ++i) {
        prefetch_household_ahead(hs, i);
        const Household& h = household(hs[i]);
        s.population += (u32)h.members.size();
        u32 g = h.good <= (u32)NUM_GOODS ? (u32)h.good : (u32)NUM_GOODS;
        for (auto& m : h.members) {
            const Tick d = tick - m.birth_tick;
            s.workers[g] += (d >= lo && d < hi) ? 1u : 0u;
        }
    }
}

void World::rebuild_derived() {
    for (auto& s : settlements) s.households.clear();
    for (auto& h : households) if (h.flags & HF_ALIVE) settlement(h.settlement).households.push_back(h.id);
    for (auto& s : settlements) rebuild_settlement_cache(s, false);
    notable_slots.assign(144, {});
    rebuild_hp_index();
    living.clear(); living_row.clear();
    for (u32 i = 0; i < (u32)persons.size(); ++i) if (persons[i].flags & PF_ALIVE) { living.push_back(persons[i].id); living_row.push_back(i); }
    for (u32 k : horder) if (hpersons[k].flags & PF_ALIVE) { living.push_back(hpersons[k].id); living_row.push_back(ROW_HASHED | k); }   // ascending already
    each_person([&](const Person& p) { if ((p.flags & PF_ALIVE) && (p.flags & PF_NOTABLE)) add_notable_slot(p.id); });
    live_armies.clear(); live_caravans.clear();
    for (auto& p : parties) party_added(p);
    live_animals.clear();
    for (auto& a : animals) animal_added(a);
    open_situations.clear();
    for (auto& s : situations) situation_opened(s);
    fires_burning = 0;
    for (auto& s : settlements) if (s.fire_active) ++fires_burning;
    settlement_buildings.assign(settlements.size(), {});      // M3: Settlement.buildings, ascending slot
    for (u32 i = 0; i < (u32)buildings.size(); ++i) {
        const Building& b = buildings[i];
        if (id_index(b.settlement) < settlement_buildings.size()) settlement_buildings[id_index(b.settlement)].push_back(i);
    }
    lot_index.clear(); plot_cursor.clear(); lot_index_ok = false;   // M3 plot index: rebuilt on first use (sites.cpp)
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
    each_living([&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.liege != owner || p.office || p.role == ROLE_RULER || p.role == ROLE_HEIR || p.role == ROLE_CHILD) return;
        if (settlement(p.residence).province != prov) return;
        if (!best || p.attributes[3] > bp) { best = p.id; bp = p.attributes[3]; }      // Presence, then lowest id
    });
    if (!best) best = promote_from(province(prov).capital, ROLE_NOBLE, owner, cause);   // raise a commoner
    if (best) {
        Person& b = person(best);
        b.office = prov; b.role = ROLE_NOBLE;
        emit(EK_OFFICE_GRANTED, prov, {{best, AR_BENEFICIARY}, {owner, AR_AGENT}}, cause, 0, FX_ONE, F(1, 10));
    }
}

void World::set_settlement_owner(EntityId sid, EntityId nf, EventId cause) {
    Settlement& s = settlement(sid);
    EntityId of = s.owner;
    if (of == nf) return;
    if (of) sorted_erase(faction(of).settlements, sid);
    if (nf) sorted_insert(faction(nf).settlements, sid);
    s.owner = nf; s.besieger = 0; s.siege_progress = 0;
    if (s.site && id_index(s.site) < sites.size()) site(s.site).occupant = nf;   // M3 Site row
    EntityId of_leader = of ? faction(of).leader : 0;
    each_living([&](Person& p) {
        if (!(p.flags & PF_ALIVE) || p.residence != sid || p.liege != of) return;
        if (of && of_leader == p.id) return;                 // a ruler flees with the realm (handled below)
        p.liege = nf;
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
            EntityId lead = f.leader, heir = f.heir;
            for (EntityId q : {lead, heir}) if (q && person_exists(q)) { Person& r = person(q); r.residence = best; r.location = best; }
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
    each_living([&](Person& p) {
        if (!(p.flags & PF_ALIVE)) return;
        if (p.plot && situation(p.plot).subjects[0] == fid) p.plot = 0;
        if (p.liege != fid) return;
        p.liege = conqueror; p.plot = 0;
        if (p.role == ROLE_RULER || p.role == ROLE_HEIR) p.role = ROLE_NOBLE;
    });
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
    EntityId best = 0; Tick bt = 0;
    w.each_living([&](const Person& c) {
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
        for (size_t i = 0; i < h.members.size(); ++i)
            if (h.members[i].promoted_id == pid) { h.members.erase(h.members.begin() + (long)i); break; }
        if (h.members.empty() && (h.flags & HF_ALIVE)) {
            h.flags &= ~HF_ALIVE;
            sorted_erase(settlement(h.settlement).households, h.id);
        }
        touched.push_back(h.settlement);
    }
    Person& p = person(pid);
    EntityId fid = p.liege;
    if (p.plot) {
        Situation& s = situation(p.plot);
        if (s.wanting[0] == pid && s.state == SS_OPEN) {   // leaderless plots dissolve
            s.state = SS_CLOSED;
            EntityId sid = s.id;
            each_living([&](Person& q) { if (q.plot == sid) q.plot = 0; });   // the dead hold no plot
            if (fid && faction(fid).plot == sid) faction(fid).plot = 0;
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

// Who an event is "about" for the opinion model: the ruler whose realm acted or failed.
static EntityId fact_subject(const World& w, const Person& p, const Event& e) {
    switch (e.kind) {
    case EK_WAR_DECLARED: case EK_PEACE: case EK_ANNEXED: case EK_MARRIAGE_PACT:
        return leader_of(w, p.liege == e.actors[1].id ? e.actors[1].id : e.actors[0].id);
    case EK_BATTLE: case EK_SETTLEMENT_CAPTURED: case EK_SACKED:
        return leader_of(w, p.liege == e.actors[0].id ? e.actors[0].id : e.actors[1].id);
    case EK_EXECUTION: return e.actors[1].id;
    case EK_PLOT_REVEALED: return leader_of(w, e.actors[0].id);
    case EK_FAMINE: case EK_FIRE_CONTAINED: case EK_CARAVAN_LOST: case EK_REBUILT:
        return e.place && id_type(e.place) == T_SETTLEMENT ? leader_of(w, w.settlement(e.place).owner) : 0;
    case EK_FELL_IN_BATTLE: return e.actors[0].id;
    case EK_DEED: return e.actors[0].id;
    case EK_SITUATION_OPENED: case EK_SITUATION_CLOSED:
    case EK_SITE_CLEARED: case EK_THREAT_ESCALATED: case EK_CARAVAN_RECOVERED:
    case EK_RECONCILED: case EK_FEUD_ESCALATED: case EK_DEBT_FORGIVEN:
    case EK_DEBT_COLLECTED: case EK_MISSING_PRESUMED_DEAD:
        if (e.actors[0].id && id_type(e.actors[0].id) == T_PERSON) return e.actors[0].id;
        return e.place && id_type(e.place) == T_SETTLEMENT ? leader_of(w, w.settlement(e.place).owner) : 0;
    default: return 0;
    }
}

i8 fact_valence(const World&, const Person& p, const Event& e) {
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
    case EK_EXECUTION: return (i8)cl(-t[T_KIND] / 2 - t[T_HONEST] / 5 + (t[T_LOYAL] > 0 ? t[T_LOYAL] / 5 : 0));
    case EK_PLOT_REVEALED: return p.liege == e.actors[0].id ? (i8)cl(t[T_LOYAL] / 3) : 0;
    case EK_FAMINE: return home ? (i8)-35 : 0;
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
    case EK_SITE_CLEARED: case EK_CARAVAN_RECOVERED: case EK_RECONCILED: case EK_DEBT_FORGIVEN:
        return home ? (i8)25 : 0;
    case EK_THREAT_ESCALATED: case EK_FEUD_ESCALATED: case EK_MISSING_PRESUMED_DEAD:
        return home ? (i8)-25 : 0;
    case EK_DEBT_COLLECTED:
        return home ? (i8)(t[T_KIND] > 0 ? -10 : 10) : 0;
    default: return 0;
    }
}

void World::learn(Person& p, const Event& e, u8 hops, u8 salience) {
    if (!(p.flags & PF_ALIVE) || salience == 0) return;
    auto it = std::lower_bound(p.facts.begin(), p.facts.end(), e.id, [](const Fact& f, EventId v) { return f.event < v; });
    if (it != p.facts.end() && it->event == e.id) { if (salience > it->salience) it->salience = salience; return; }
    i8 v = fact_valence(*this, p, e);
    if (v == 0) return;
    Fact f{e.id, fact_subject(*this, p, e), v, salience, hops, tick};
    if (p.facts.size() >= FACT_CAP) {     // evict: lowest salience, then oldest, then lowest event id
        size_t worst = 0;
        for (size_t i = 1; i < p.facts.size(); ++i) {
            const Fact& a = p.facts[i]; const Fact& b = p.facts[worst];
            if (a.salience < b.salience || (a.salience == b.salience && a.learned < b.learned)) worst = i;
        }
        if (p.facts[worst].salience > salience) return;
        p.facts.erase(p.facts.begin() + (long)worst);
    }
    it = std::lower_bound(p.facts.begin(), p.facts.end(), e.id, [](const Fact& a, EventId x) { return a.event < x; });
    p.facts.insert(it, f);
}

void World::witness(EventId ev) {
    const Event& e = event(ev);
    u8 sal = (u8)std::clamp((i32)(e.base_importance >> 8), 32, 255);
    EntityId fa[4] = {};
    for (int k = 0; k < 4; ++k) if (e.actors[k].id && id_type(e.actors[k].id) == T_FACTION) fa[k] = e.actors[k].id;
    EntityId place_owner = e.place && id_type(e.place) == T_SETTLEMENT ? settlement(e.place).owner : 0;
    each_living([&](Person& p) {
        if (!(p.flags & PF_ALIVE) || !(p.flags & PF_NOTABLE) || p.role == ROLE_CHILD) return;
        bool here = e.place && p.residence == e.place;
        bool court = (p.office || p.role == ROLE_RULER || p.role == ROLE_HEIR) &&
                     (p.liege == fa[0] || p.liege == fa[1] || p.liege == fa[2] || p.liege == fa[3] || (place_owner && p.liege == place_owner));
        if (here || court) learn(p, e, 0, sal);
    });
}
} // namespace chr
