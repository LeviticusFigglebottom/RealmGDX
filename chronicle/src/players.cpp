// Players (SIM_CONTRACT §20, docs/MULTIPLAYER_READY.md): the PlayerSlot table, the P0 Inbox (journal
// entries sorted by (arrival, slot, seq)), PlayerCommands and Deeds. There is no player singleton: a
// player is an ordinary Person with flag PLAYER and a slot row; every player action arrives here as a
// journaled entry and is applied serially in P0, like every other command (§8.2, §8.4).
#include <algorithm>
#include "animals.h"
#include "knobs.h"
#include "pipeline.h"
#include "lairs.h"
#include "situations.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
void diag(World& w, const JournalEntry& e, i64 reason) {
    w.diagnostics.push_back(w.tick); w.diagnostics.push_back(e.slot); w.diagnostics.push_back(e.seq); w.diagnostics.push_back(reason);
}
enum DiagReason : i64 { DG_NO_SLOT = 1, DG_INACTIVE = 2, DG_SEQ = 3, DG_NOT_OWNER = 4, DG_SLOT_TAKEN = 5, DG_BAD_PLACE = 6, DG_OP = 7 };

// Accepts the entry only if it is the slot's next sequence number (duplicates and gaps are rejected and
// logged, never reordered, §20.2).
PlayerSlot* checked_slot(World& w, const JournalEntry& e, bool need_active) {
    PlayerSlot* s = w.slot_row(e.slot);
    if (!s) { diag(w, e, DG_NO_SLOT); return nullptr; }
    if (need_active && !(s->flags & PSF_ACTIVE)) { diag(w, e, DG_INACTIVE); return nullptr; }
    if (e.seq != s->last_client_seq + 1) { diag(w, e, DG_SEQ); return nullptr; }
    s->last_client_seq = e.seq;
    return s;
}
bool alive_person(const World& w, EntityId id) { return id && w.person_exists(id) && (w.person(id).flags & PF_ALIVE); }
bool faction_alive_u(const World& w, EntityId id) {
    return id && id_type(id) == T_FACTION && id_index(id) < w.factions.size() && (w.faction(id).flags & FF_ALIVE);
}
bool party_alive_u(const World& w, EntityId id) {
    return id && id_type(id) == T_PARTY && id_index(id) < w.parties.size() && (w.party(id).flags & PTF_ALIVE);
}
void apply_terms(World& w, const Command& c, u8 kind, EntityId fid, EntityId town);
bool valid_settlement_id(const World& w, EntityId id) {
    return id && id_type(id) == T_SETTLEMENT && id_serial(id) > 0 && id_index(id) < w.settlements.size();
}
bool valid_caravan_id(const World& w, EntityId id) {
    return id && id_type(id) == T_PARTY && id_serial(id) > 0 && id_index(id) < w.parties.size() &&
           w.party(id).kind == PK_CARAVAN && (w.party(id).flags & PTF_ALIVE);
}
bool in_transit_caravan(const World& w, EntityId id) {
    if (!valid_caravan_id(w, id)) return false;
    const Party& p = w.party(id);
    return (p.order == PO_TRADE || p.order == PO_RETURN) && valid_settlement_id(w, p.goal);
}
bool valid_open_m4_situation(const World& w, EntityId id, u8 expected_kind, EntityId place) {
    if (!id || id_type(id) != T_SITUATION || id_serial(id) == 0 || id_index(id) >= w.situations.size()) return false;
    const Situation& s = w.situation(id);
    return s.state == SS_OPEN && is_m4_situation_kind(s.kind) && s.kind == expected_kind && s.place == place;
}
i64 caravan_dist(i32 x0, i32 z0, i32 x1, i32 z1) {
    i64 dx = (i64)x1 - x0, dz = (i64)z1 - z0;
    return (i64)isqrt_u64((u64)(dx * dx + dz * dz));
}

// Recompute local price & food_security after a Deed/trade alters settlement stock; emits PriceShock if requested.
void refresh_good_price(World& w, Settlement& s, u8 g, EventId cause, bool emit_shock) {
    if (g >= NUM_GOODS) return;
    if (g == GOOD_STAPLE || g == GOOD_FARE) {
        fxl need = fxl_from_int(s.population);
        s.food_security = s.population == 0 ? FX_ONE : fx_clamp(fx_ratio(s.stock[GOOD_STAPLE] + s.stock[GOOD_FARE], need * 30 + FX_ONE), 0, FX_ONE);
    }
    fxl dem = s.demand[g];
    if (dem <= 0) {
        static const fx kFallbackUse[NUM_GOODS] = {F(75, 100), F(25, 100), F(6, 100), F(1, 100), F(2, 1000), F(4, 1000), F(15, 1000), F(1, 1000)};
        dem = fxl_mul(fxl_from_int(s.population), kFallbackUse[g]) * 30;
    }
    fx band = w.P.price_band > 0 ? w.P.price_band : fx_from_int(4);
    fx band_lo = fx_div(FX_ONE, band);
    fx ratio = fx_clamp(fx_ratio(dem + FX_ONE, s.stock[g] + FX_ONE), band_lo, band);
    fx old_p = s.price[g] > 0 ? s.price[g] : kGoodBase[g];
    fx new_p = fx_mul(kGoodBase[g], ratio);
    s.price[g] = new_p;
    fx old_s = s.price_smoothed[g] > 0 ? s.price_smoothed[g] : old_p;
    s.price_smoothed[g] = fx_smooth(old_s, new_p, F(35, 100));
    if (emit_shock && new_p > fx_mul(old_p, F(12, 10))) {
        u16 fl = (cause && event_worldline(w, cause, 4)) ? EF_PLAYER : 0;
        w.emit(EK_PRICE_SHOCK, s.id, {{s.id, AR_VICTIM}}, cause, 0, fx_div(new_p, old_p), F(25, 100), g, 0, fl);
    }
}

// A deed-doer's standing (docs/VISION.md section 2.1, owner direction 2026-12-21): how far a player's deeds carry
// scales with who they are. 1 (a stranger) .. 4: + fame (up to 1), + office (ruler of a realm 2; heir, noble,
// official or a governor 1), + wealth (1 per 2000 coin, up to 0.5), + standing with the notables (1 per 10 who
// think well of them, opinion >= 300, up to 0.5). Only player deeds are scaled; anyone else counts as 1.
fx deed_standing(const World& w, EntityId agent) {
    if (!alive_person(w, agent) || !w.is_player(agent)) return FX_ONE;
    const Person& a = w.person(agent);
    fx st = fx_add(FX_ONE, fx_clamp(a.fame, 0, FX_ONE));
    bool rules = false;
    if (a.liege && id_type(a.liege) == T_FACTION && (w.faction(a.liege).flags & FF_ALIVE) && w.faction(a.liege).leader == agent) rules = true;
    if (rules) st = fx_add(st, fx_from_int(2));
    else if (a.role == ROLE_RULER || a.role == ROLE_HEIR || a.role == ROLE_NOBLE || a.role == ROLE_OFFICIAL || a.office) st = fx_add(st, FX_ONE);
    if (a.wealth > 0) st = fx_add(st, fx_min(F(1, 2), fx_narrow(a.wealth / 2000)));
    u32 liked = 0;
    w.each_living([&](const Person& p) {
        if ((p.flags & PF_NOTABLE) && p.id != agent && w.opinion(p, agent) >= 300) ++liked;
    });
    st = fx_add(st, fx_min(F(1, 2), FXR((i64)liked, 20)));
    return fx_clamp(st, FX_ONE, fx_from_int(4));
}

// A material effect of a deed (safety, danger, unrest, prosperity) grown by standing: x (1 + (standing - 1) / 2).
fx by_standing(fx v, fx standing) { return fx_mul(v, fx_add(FX_ONE, (standing - FX_ONE) / 2)); }

void nudge_locals_for_deed(World& w, EntityId sid, EntityId agent, EventId ev, i32 op_delta, u8 salience) {
    if (!valid_settlement_id(w, sid) || !ev || id_index(ev) >= w.events.size()) return;
    const Event& e = w.event(ev);
    // Standing (deed_standing): the town's opinion moves by op_delta x standing; from 2 the province's notables hear
    // of it and move by half that; from 3 the realm's court (its ruler and the notables sworn to it) does too. They hear of it when
    // word has come to where they live (news_day), so a man can be a day ahead of his name.
    const fx st = deed_standing(w, agent);
    const i32 od = (i32)fx_round(fx_mul(fx_from_int(op_delta), st));
    if (st >= fx_from_int(2)) w.news.push_back(News{ev, agent, sid, w.tick, od / 2, salience, (u8)(st >= fx_from_int(3) ? 2 : 1)});
    w.each_living([&](Person& p) {
        if (!(p.flags & PF_ALIVE) || p.role == ROLE_CHILD || p.id == agent || p.residence != sid) return;
        const i32 d = od;
        w.learn(p, e, 0, salience);
        if (d != 0 && alive_person(w, agent)) {
            i32 cur = w.opinion(p, agent);
            w.set_opinion(p, agent, (i16)std::clamp(cur + d, -1000, 1000));
        }
    });
}

void refresh_site_condition(World& w, EntityId sid) {
    if (!valid_settlement_id(w, sid)) return;
    const Settlement& s = w.settlement(sid);
    if (!s.site || id_index(s.site) >= w.sites.size() || id_index(sid) >= w.settlement_buildings.size()) return;
    u32 total = 0, down = 0;
    for (u32 bi : w.settlement_buildings[id_index(sid)]) {
        const Building& b = w.buildings[bi];
        if ((b.type != BT_COTTAGE && b.type != BT_FARMSTEAD) || (b.flags & BF_CLEARED)) continue;
        ++total;
        if (b.flags & BF_RUINED) ++down;
    }
    w.site(s.site).condition = (u8)(total ? 255 - (255 * down) / total : 255);
}
} // namespace

// Word of a player's deed on the road: a day for every kNewsDay metres, never less than one, and no further than kNewsDays. Each
// notable it goes to hears it on the day it reaches his town, and thinks of the doer then. Daily, serial, no draw.
constexpr i64 kNewsDay = 15000, kNewsDays = 40;
i64 news_days(const World& w, EntityId from, EntityId to) {
    const Settlement &a = w.settlement(from), &b = w.settlement(to);
    const i64 dx = (i64)a.x - b.x, dz = (i64)a.z - b.z;
    return std::clamp<i64>((i64)isqrt_u64((u64)(dx * dx + dz * dz)) / kNewsDay + 1, 1, kNewsDays);
}
void news_day(World& w, Tick t) {
    if (w.news.empty()) return;
    for (const News& n : w.news) {
        const i64 day = t / TICKS_PER_DAY - n.since / TICKS_PER_DAY;
        if (day < 1 || day > kNewsDays || id_index(n.event) >= w.events.size() || !valid_settlement_id(w, n.place)) continue;
        const Event e = w.event(n.event);
        const EntityId prov = w.settlement(n.place).province, realm = w.settlement(n.place).owner;
        w.each_living([&](Person& p) {
            if (!(p.flags & PF_ALIVE) || p.role == ROLE_CHILD || p.id == n.agent || !(p.flags & PF_NOTABLE) || p.residence == n.place || !valid_settlement_id(w, p.residence)) return;
            if (w.settlement(p.residence).province != prov && !(n.reach >= 2 && realm && p.liege == realm)) return;
            if (news_days(w, n.place, p.residence) != day) return;
            w.learn(p, e, 1, n.salience);
            if (n.change != 0 && alive_person(w, n.agent)) w.set_opinion(p, n.agent, (i16)std::clamp<i32>(w.opinion(p, n.agent) + n.change, -1000, 1000));
        });
    }
    w.news.erase(std::remove_if(w.news.begin(), w.news.end(), [&](const News& n) { return t / TICKS_PER_DAY - n.since / TICKS_PER_DAY >= kNewsDays; }), w.news.end());
}

PlayerSlot* World::slot_row(u8 slot) {
    auto it = std::lower_bound(slots.begin(), slots.end(), slot, [](const PlayerSlot& r, u8 s) { return r.slot < s; });
    return it != slots.end() && it->slot == slot ? &*it : nullptr;
}
const PlayerSlot* World::slot_row(u8 slot) const { return const_cast<World*>(this)->slot_row(slot); }
u8 World::slot_of(EntityId pid) const {
    for (auto& s : slots) if (s.person == pid) return s.slot;
    return SLOT_HOST_SYSTEM;
}
std::vector<EntityId> World::region_provinces() const {
    std::vector<EntityId> out;
    for (auto& s : slots) {
        if (!(s.flags & PSF_ACTIVE) || !s.focus_province) continue;
        out.push_back(s.focus_province);
        for (EntityId n : province(s.focus_province).neighbours) out.push_back(n);
    }
    std::sort(out.begin(), out.end());
    out.erase(std::unique(out.begin(), out.end()), out.end());
    return out;
}
u16 World::compression_factor() const {
    u16 f = 0; bool any = false;
    for (auto& s : slots) {
        if (!(s.flags & PSF_ACTIVE)) continue;
        any = true;
        if (!s.compression) return 1;                  // every active slot must agree (§20.6)
        f = f ? std::min(f, s.compression) : s.compression;
    }
    return any && f ? f : 1;
}

// A player's Person: an ordinary row made by the same genesis as everyone (§4.4: a pure function of the
// new id and the town's culture), adult, then flagged PLAYER and taken out of the notable slices so no
// notable intent ever decides for it.
static EntityId spawn_player_person(World& w, EntityId sid) {
    EntityId pid = w.spawn_person(sid, w.settlement(sid).owner, ROLE_NONE, 0, w.tick - 20 * TICKS_PER_YEAR, 0);
    Person& p = w.person(pid);
    p.flags = (p.flags & ~PF_NOTABLE) | PF_PLAYER;
    w.remove_notable_slot(pid);
    p.wealth = fxl_from_int(100);
    return pid;
}

// P0 Inbox: one journal entry, serially, in (arrival, slot, seq) order (§8.2, §15.3).
void apply_journal_entry(World& w, const JournalEntry& e) {
    switch (e.kind) {
    case JK_COMMAND: {
        if (e.slot == SLOT_HOST_SYSTEM) {              // host/system input: payload {op, target (<= 0: ruler alias), a0, a1}
            EntityId target = e.payload[1] > 0 ? (EntityId)e.payload[1] : 0;
            i64 realm = e.payload[1] < 0 ? -e.payload[1] : 1;
            Command c{0, e.seq, (u16)e.payload[0], 0, target, {e.payload[2], e.payload[3], 0, realm}, 0, 0, 0, 0};
            apply_command(w, c, nullptr);
            return;
        }
        // PlayerCommand (§20.2): payload {op, actor_id}, ext = args[4]; issuer = actor, seq = client_seq.
        PlayerSlot* s = checked_slot(w, e, true);
        if (!s) return;
        if ((EntityId)e.payload[1] != s->person) { diag(w, e, DG_NOT_OWNER); return; }   // the slot must own the actor
        if ((u16)e.payload[0] == OP_P_PLACE) { apply_player_place(w, s->person, e.slot, e.seq, e.ext); return; }   // places.cpp
        i64 a[4] = {};
        for (size_t i = 0; i < 4 && i < e.ext.size(); ++i) a[i] = e.ext[i];
        Command c{s->person, e.seq, (u16)e.payload[0], CF_PLAYER, (EntityId)a[0], {a[1], a[2], a[3], 0}, 0, 0, 0, 0};
        apply_command(w, c, nullptr);
        return;
    }
    case JK_PROMOTE: {                                 // payload {household id, member index, role, 0}
        EntityId hid = (EntityId)e.payload[0];
        if (id_type(hid) == T_HOUSEHOLD && id_index(hid) < w.households.size()) {
            Command c{0, e.seq, OP_PROMOTE, 0, hid, {e.payload[1], e.payload[2], 0, 0}, 0, 0, 0, 0};
            apply_command(w, c, nullptr);
        }
        return;
    }
    case JK_PLAYER_JOIN: {                             // payload {spawn settlement, adopt person (0 = new)}
        PlayerSlot* old = w.slot_row(e.slot);
        if (old && (old->flags & PSF_ACTIVE)) { diag(w, e, DG_SLOT_TAKEN); return; }
        EntityId sid = (EntityId)e.payload[0], adopt = (EntityId)e.payload[1];
        if (id_type(sid) != T_SETTLEMENT || id_index(sid) >= w.settlements.size()) { diag(w, e, DG_BAD_PLACE); return; }
        EntityId pid;
        if (old && alive_person(w, old->person)) pid = old->person;                       // rejoin: same body
        else if (adopt && alive_person(w, adopt) && w.slot_of(adopt) == SLOT_HOST_SYSTEM) {
            pid = adopt;                                                                  // adopt an existing person
            Person& p = w.person(pid);
            if (p.flags & PF_NOTABLE) { p.flags &= ~PF_NOTABLE; w.remove_notable_slot(pid); }   // no AI decides for a player
        } else pid = spawn_player_person(w, sid);
        w.person(pid).flags |= PF_PLAYER;
        if (!old) {
            PlayerSlot r; r.slot = e.slot;
            auto it = std::lower_bound(w.slots.begin(), w.slots.end(), e.slot, [](const PlayerSlot& x, u8 s) { return x.slot < s; });
            old = &*w.slots.insert(it, r);
        }
        old->person = pid; old->joined = w.tick; old->compression = 0;
        old->flags = (u8)(PSF_ACTIVE | (e.slot == 0 ? PSF_HOST : 0));
        old->focus_province = w.settlement(w.person(pid).residence).province;
        w.emit(EK_PLAYER_JOINED, w.person(pid).location, {{pid, AR_AGENT}}, 0, 0, FX_ONE, F(1, 10), e.slot, 0, EF_PLAYER, EO_PLAYER);
        return;
    }
    case JK_PLAYER_LEAVE: {                            // the Person stays in the world (§20.1)
        PlayerSlot* s = checked_slot(w, e, true);
        if (!s) return;
        s->flags &= (u8)~PSF_ACTIVE; s->compression = 0;
        w.emit(EK_PLAYER_LEFT, w.person(s->person).location, {{s->person, AR_AGENT}}, 0, 0, FX_ONE, F(1, 10), e.slot, 0, EF_PLAYER, EO_PLAYER);
        return;
    }
    case JK_SET_FOCUS: {                               // SetFocusProvince(slot, province), §20.4
        PlayerSlot* s = checked_slot(w, e, true);
        if (!s) return;
        EntityId prov = (EntityId)e.payload[0];
        if (id_type(prov) != T_PROVINCE || id_index(prov) >= w.provinces.size()) { diag(w, e, DG_BAD_PLACE); return; }
        s->focus_province = prov;
        return;
    }
    case JK_REQUEST_COMPRESSION: {                     // payload {factor}; 0 withdraws the request (§20.6)
        PlayerSlot* s = checked_slot(w, e, true);
        if (!s) return;
        s->compression = (u16)std::clamp<i64>(e.payload[0], 0, 1000);
        return;
    }
    case JK_DEED: {                                    // §10.1; payload {kind | subkind << 16, agent, place, magnitude}
        if (e.slot != SLOT_HOST_SYSTEM && !checked_slot(w, e, false)) return;   // seq = the slot's bubble_seq
        Command c{(EntityId)e.payload[1], e.seq, OP_DEED, CF_FROM_DEED, (EntityId)e.payload[2],
                  {e.payload[0], e.payload[3], 0, 0}, 0, 0, 0, (u32)e.ext.size()};
        apply_command(w, c, e.ext.empty() ? nullptr : e.ext.data());
        return;
    }
    default:
        diag(w, e, DG_OP);                             // SetKnob / Demote: not in M1
        return;
    }
}

// Appliers of player ops (validated against the current state, like every applier).
bool apply_player(World& w, const Command& c, const i64* ext) {
    switch (c.op) {
    case OP_P_TRAVEL: {                                // target settlement; coarse location only
        if (!alive_person(w, c.issuer) || id_type(c.target) != T_SETTLEMENT || id_index(c.target) >= w.settlements.size()) return true;
        w.person(c.issuer).location = c.target;
        return true;
    }
    case OP_P_BUY: {                                   // target settlement, a0 good, a1 whole units; at the local price
        if (!alive_person(w, c.issuer) || id_type(c.target) != T_SETTLEMENT || id_index(c.target) >= w.settlements.size()) return true;
        Person& p = w.person(c.issuer);
        Settlement& s = w.settlement(c.target);
        if (p.location != s.id || c.a[0] < 0 || c.a[0] >= NUM_GOODS || c.a[1] <= 0 || c.a[1] > 1000) return true;
        u8 g = (u8)c.a[0];
        fxl amount = fxl_from_int(c.a[1]);
        fxl cost = fxl_mul(amount, (fxl)s.price[g]);
        if (s.stock[g] < amount || p.wealth < cost) return true;
        s.stock[g] -= amount; p.wealth -= cost;
        if (s.owner && (w.faction(s.owner).flags & FF_ALIVE)) w.faction(s.owner).treasury += cost / 10;   // market toll
        return true;
    }
    case OP_P_PAY: {                                   // target person, a0 coin (whole units): a gift moves opinion
        if (!alive_person(w, c.issuer) || !alive_person(w, c.target) || c.target == c.issuer || c.a[0] <= 0) return true;
        fxl amount = fxl_from_int(c.a[0]);
        Person& p = w.person(c.issuer);
        if (p.wealth < amount) return true;
        p.wealth -= amount;
        Person& t = w.person(c.target);
        t.wealth += amount;
        i32 op = w.opinion(t, c.issuer) + (i32)std::min<i64>(200, 20 + c.a[0] * 2);
        w.set_opinion(w.person(c.target), c.issuer, (i16)std::clamp(op, -1000, 1000));
        return true;
    }
    case OP_P_SELL: {                                  // target settlement, a0 good, a1 whole units; adds stock & moves price
        if (!alive_person(w, c.issuer) || !valid_settlement_id(w, c.target)) return true;
        Person& p = w.person(c.issuer);
        Settlement& s = w.settlement(c.target);
        if (p.location != s.id || c.a[0] < 0 || c.a[0] >= NUM_GOODS || c.a[1] <= 0 || c.a[1] > 10000) return true;
        u8 g = (u8)c.a[0];
        fxl amount = fxl_from_int(c.a[1]);
        fxl pay = fxl_mul(amount, (fxl)s.price[g]);
        s.stock[g] += amount;
        p.wealth += pay;
        refresh_good_price(w, s, g, 0, false);
        if ((g == GOOD_STAPLE || g == GOOD_FARE) && s.food_security > F(40, 100)) s.flags &= ~SF_FAMINE;
        return true;
    }
    case OP_P_REST: return true;                       // time passes; nothing to validate in M1
    case OP_P_CRAFT: case OP_P_EAT: case OP_P_DIG: case OP_P_BUILD_PIECE:
        return true;                                   // reserved: their systems land at M5+ (ledger, needs, building)
    case OP_DEED: {
        // a0 = kind | subkind << 16, a1 = magnitude (fx);
        // ext = {targets[3], witness_count, witnesses[0..nw-1], [payload0, payload1, trace|attr<<8]}
        u16 kind = (u16)(c.a[0] & 0xFFFF);
        TagId sub = (TagId)((c.a[0] >> 16) & 0xFFFF);
        if (kind == DK_NONE || kind >= DK_COUNT) return true;
        EntityId targets[3] = {};
        u32 nw = 0;
        i64 dp0 = 0, dp1 = 0;
        if (ext && c.n_ext >= 4) {
            for (int i = 0; i < 3; ++i) targets[i] = (EntityId)ext[i];
            nw = (u32)std::min<i64>(8, ext[3]);
        }
        if (ext && c.n_ext < 4 + nw) nw = 0;
        if (ext && c.n_ext >= 4 + nw + 2) { dp0 = ext[4 + nw]; dp1 = ext[4 + nw + 1]; }

        // Caravan raid/escort deeds require a live in-transit caravan (never an idle caravan parked at home, §6.8).
        if ((sub == DS_RAID_CARAVAN || sub == DS_ESCORT_CARAVAN) && !in_transit_caravan(w, targets[0])) return true;

        const bool is_plr = w.is_player(c.issuer);
        EntityId place = c.target;
        if (!place && alive_person(w, c.issuer)) place = w.person(c.issuer).location;
        if (!valid_settlement_id(w, place) && valid_settlement_id(w, targets[0])) place = targets[0];
        if (!valid_settlement_id(w, place) && targets[0] && id_type(targets[0]) == T_BUILDING && id_index(targets[0]) < w.buildings.size())
            place = w.building(targets[0]).settlement;
        if (!valid_settlement_id(w, place) && valid_caravan_id(w, targets[0])) {
            const Party& cp = w.party(targets[0]);
            place = valid_settlement_id(w, cp.goal) ? cp.goal : cp.home;
        }

        u16 ev_flags = (u16)(EF_DEED | (nw == 0 ? EF_SECRET : EF_WITNESSED) | (is_plr ? EF_PLAYER : 0));
        if (kind == DK_KILL || kind == DK_ARSON || sub == DS_RAID_CARAVAN) ev_flags |= EF_GORE;
        EventId ev = w.emit(EK_DEED, place, {{c.issuer, AR_AGENT}, {targets[0], AR_TARGET}, {targets[1], AR_TARGET}, {targets[2], AR_TARGET}},
                            0, 0, (fx)c.a[1], F(35, 100), dp0, dp1, ev_flags, EO_DEED);
        {
            Event& e = w.events.back();
            e.subkind = sub;
            e.deed_kind = kind;
        }
        u8 sal = 180;
        auto remember = [&](EntityId pid) { if (alive_person(w, pid)) w.learn(w.person(pid), w.event(ev), 0, sal); };
        remember(c.issuer);
        for (EntityId t : targets) remember(t);
        for (u32 i = 0; i < nw; ++i) remember((EntityId)ext[4 + i]);

        // ---- M4 systemic propagation hooks (prices, stockpiles, buildings, caravans, Situations, why()) ----
        if (sub == DS_DELIVER_GOODS && valid_settlement_id(w, place)) {
            Settlement& s = w.settlement(place);
            u8 g = (dp0 >= 0 && dp0 < NUM_GOODS) ? (u8)dp0 : (u8)GOOD_STAPLE;
            i64 units = dp1 > 0 ? std::min<i64>(dp1, 100000) : std::max<i64>(1, (i64)fx_round((fx)c.a[1]));
            s.stock[g] += fxl_from_int(units);
            refresh_good_price(w, s, g, ev, false);
            if ((g == GOOD_STAPLE || g == GOOD_FARE) && s.food_security > F(40, 100)) s.flags &= ~SF_FAMINE;
            if (alive_person(w, c.issuer)) w.person(c.issuer).fame = fx_add(w.person(c.issuer).fame, F(15, 100));
            nudge_locals_for_deed(w, place, c.issuer, ev, 45, 195);
            // Resolve any open shortage Situation at this settlement if stock/food security now satisfies predicate.
            EntityId sit_id = find_open_situation(w, place, SK_SHORTAGE);
            if (sit_id) {
                const Settlement& sr = w.settlement(place);
                bool ok_food = sr.food_security >= F(35, 100);
                bool ok_good = sr.demand[g] > 0 ? (sr.stock[g] * 30 >= sr.demand[g] * 8) : (units >= 20);
                if (ok_food || ok_good) close_m4_situation(w, sit_id, SS_RESOLVED, SO_RESOLVED, c.issuer, ev, is_plr);
            }
        } else if (sub == DS_BURN_BUILDING && valid_settlement_id(w, place)) {
            u8 g = (dp0 >= 0 && dp0 < NUM_GOODS) ? (u8)dp0 : (u8)GOOD_STAPLE;
            i64 pct = (dp1 >= 10 && dp1 <= 100) ? dp1 : 85;
            // Pick target building: explicit building in `place`, else first standing barn (storehouse), else farmstead.
            EntityId bid = 0;
            if (targets[0] && id_type(targets[0]) == T_BUILDING && id_index(targets[0]) < w.buildings.size()) {
                const Building& tb = w.building(targets[0]);
                if (tb.settlement == place && !(tb.flags & (BF_RUINED | BF_CLEARED))) bid = tb.id;
            }
            if (!bid && id_index(place) < w.settlement_buildings.size()) {
                for (u32 bi : w.settlement_buildings[id_index(place)]) {
                    const Building& b = w.buildings[bi];
                    if (b.type == BT_BARN && !(b.flags & (BF_RUINED | BF_CLEARED))) { bid = b.id; break; }
                }
                if (!bid) {
                    for (u32 bi : w.settlement_buildings[id_index(place)]) {
                        const Building& b = w.buildings[bi];
                        if (b.type == BT_FARMSTEAD && !(b.flags & (BF_RUINED | BF_CLEARED))) { bid = b.id; break; }
                    }
                }
            }
            EventId bb_ev = w.emit(EK_BUILDING_BURNED, place, {{place, AR_VICTIM}, {c.issuer, AR_AGENT}, {bid, AR_TARGET}},
                                   ev, 0, FXR(pct, 100), F(65, 100), 1, (i64)bid, (u16)(EF_GORE | (is_plr ? EF_PLAYER : 0)));
            if (bid) {
                Building& b = w.building(bid);
                b.flags |= BF_RUINED; b.flags &= ~BF_BURNING;
                b.condition = 0; b.burn = 255;
                b.history.push_back(BuildingMark{bb_ev, w.tick, BH_BURNED, 0});
                ++b.plan_rev;
                if (b.type == BT_COTTAGE || b.type == BT_FARMSTEAD) {
                    w.settlement(place).ruined = (u16)std::min<u32>(65535, (u32)w.settlement(place).ruined + 1);
                    refresh_site_condition(w, place);
                }
            }
            Settlement& s = w.settlement(place);
            fxl loss = fxl_mul(s.stock[g], FXR(pct, 100));
            s.stock[g] = fxl_max(0, s.stock[g] - loss);
            // A major storehouse arson (>= 75%) leaves at most 2 days of local staple demand so prices visibly spike.
            if (g == GOOD_STAPLE && pct >= 75) {
                fxl cap_stock = s.demand[GOOD_STAPLE] > 0 ? (s.demand[GOOD_STAPLE] * 2 / 30) : fxl_from_int((i64)s.population * 2);
                if (s.stock[GOOD_STAPLE] > cap_stock) s.stock[GOOD_STAPLE] = cap_stock;
                s.stock[GOOD_FARE] = fxl_max(0, s.stock[GOOD_FARE] - fxl_mul(s.stock[GOOD_FARE], F(6, 10)));
            }
            s.unrest = fx_min(FX_ONE, fx_add(s.unrest, by_standing(F(12, 100), deed_standing(w, c.issuer))));
            refresh_good_price(w, s, g, bb_ev, true);
            if (alive_person(w, c.issuer)) w.person(c.issuer).infamy = fx_add(w.person(c.issuer).infamy, F(35, 100));
            nudge_locals_for_deed(w, place, c.issuer, ev, -120, 220);
            nudge_locals_for_deed(w, place, c.issuer, bb_ev, 0, 210);
            if ((g == GOOD_STAPLE || g == GOOD_FARE) && !has_open_situation(w, place, SK_SHORTAGE)) {
                const Settlement& sr = w.settlement(place);
                EntityId ruler = sr.owner && (w.faction(sr.owner).flags & FF_ALIVE) ? w.faction(sr.owner).leader : 0;
                fx stakes = fx_clamp(fx_sub(FX_ONE, sr.food_security), F(45, 100), FX_ONE);
                SituationPredicate pred{0, place, PF_SETTLEMENT_STOCK, CMP_GE, F(35, 100)};
                open_m4_situation(w, SK_SHORTAGE, place, ruler, 0, 0, place, 0, c.issuer, bb_ev, ev, stakes, g, pred);
            }
        } else if (sub == DS_RAID_CARAVAN && in_transit_caravan(w, targets[0])) {
            EntityId pid = targets[0];
            Party& p = w.party(pid);
            EntityId home = p.home;
            EntityId dest = p.goal;
            EntityId leader = p.leader;
            fxl cargo_val = 0, best_amt = 0;
            u8 main_good = GOOD_STAPLE;
            for (u8 g = 0; g < NUM_GOODS; ++g) {
                if (p.cargo[g] > best_amt) { best_amt = p.cargo[g]; main_good = g; }
                cargo_val += fxl_mul(p.cargo[g], kGoodBase[g]);
                p.cargo[g] = 0;
            }
            if (dp0 >= 0 && dp0 < NUM_GOODS && best_amt == 0) main_good = (u8)dp0;
            if (cargo_val < fxl_from_int(25)) cargo_val = fxl_from_int(25);
            if (alive_person(w, c.issuer)) {
                w.person(c.issuer).wealth += cargo_val;
                w.person(c.issuer).infamy = fx_add(w.person(c.issuer).infamy, F(30, 100));
            }
            p.x = w.settlement(home).x; p.z = w.settlement(home).z;
            p.goal = 0; p.order = PO_IDLE; p.depart = w.tick; p.arrive = w.tick + 30 * TICKS_PER_DAY;
            EventId lost_ev = w.emit(EK_CARAVAN_LOST, dest,
                                     {{dest, AR_VICTIM}, {c.issuer, AR_AGENT}, {leader, AR_VICTIM}, {pid, AR_INSTRUMENT}},
                                     ev, 0, fx_narrow(cargo_val / 16), F(55, 100), fxl_floor(cargo_val), main_good,
                                     (u16)(EF_GORE | (is_plr ? EF_PLAYER : 0)));
            if (valid_settlement_id(w, dest)) {
                Settlement& ds = w.settlement(dest);
                // Plundered supply shocks destination market for the raided good.
                ds.stock[main_good] = fxl_max(0, ds.stock[main_good] - fxl_mul(ds.stock[main_good], F(55, 100)));
                ds.safety = fx_max(F(15, 100), fx_sub(ds.safety, by_standing(F(10, 100), deed_standing(w, c.issuer))));
                refresh_good_price(w, ds, main_good, lost_ev, true);
                // Ensure a noticeable market spike even if destination stock started high.
                fx maxp = fx_mul(kGoodBase[main_good], w.P.price_band);
                fx bumped = fx_min(maxp, fx_mul(ds.price[main_good], F(135, 100)));
                if (bumped > ds.price[main_good]) {
                    ds.price[main_good] = bumped;
                    ds.price_smoothed[main_good] = fx_smooth(ds.price_smoothed[main_good], bumped, F(40, 100));
                }
                nudge_locals_for_deed(w, dest, c.issuer, ev, -100, 210);
                nudge_locals_for_deed(w, dest, c.issuer, lost_ev, 0, 200);
                if (!has_open_situation(w, dest, SK_CARAVAN_MISSING)) {
                    EntityId howner = w.settlement(home).owner;
                    EntityId ruler = howner && (w.faction(howner).flags & FF_ALIVE) ? w.faction(howner).leader : 0;
                    SituationPredicate pred{0, pid, PF_PARTY_ARRIVED, CMP_EQ, FX_ONE};
                    open_m4_situation(w, SK_CARAVAN_MISSING, dest, leader ? leader : ruler, ruler, 0,
                                      pid, 0, c.issuer, lost_ev, ev, F(60, 100), main_good, pred);
                }
            }
            if (home != dest && valid_settlement_id(w, home)) {
                w.settlement(home).safety = fx_max(F(15, 100), fx_sub(w.settlement(home).safety, F(6, 100)));
                nudge_locals_for_deed(w, home, c.issuer, ev, -80, 190);
            }
        } else if ((sub == DS_ESCORT_CARAVAN || kind == DK_ESCORT) && in_transit_caravan(w, targets[0])) {
            EntityId pid = targets[0];
            Party& p = w.party(pid);
            if (c.issuer) {
                auto it = std::lower_bound(p.notables.begin(), p.notables.end(), c.issuer);
                if (it == p.notables.end() || *it != c.issuer) p.notables.insert(it, c.issuer);
            }
            p.strength = fx_add(p.strength > 0 ? p.strength : fx_from_int(p.troops), fx_from_int(10));
            p.morale = fx_min(F(12, 10), fx_add(p.morale, F(15, 100)));
            EntityId dest = p.goal;
            EntityId home = p.home;
            EntityId leader = p.leader;
            u8 prev_order = p.order;
            fxl revenue = 0;
            u8 delivered_mask = 0;
            {
                Settlement& ds = w.settlement(dest);
                for (u8 g = 0; g < NUM_GOODS; ++g) {
                    if (p.cargo[g] > 0) {
                        ds.stock[g] += p.cargo[g];
                        revenue += fxl_mul(p.cargo[g], ds.price_smoothed[g]);
                        p.cargo[g] = 0;
                        delivered_mask |= (u8)(1u << g);
                    }
                }
                // Follow SIM_CONTRACT §6.8 leg semantics (matching OP_CARAVAN_ARRIVE):
                // outbound PO_TRADE loads return cargo and begins PO_RETURN from dest -> home;
                // inbound PO_RETURN parks PO_IDLE at home.pos with goal = 0 and cargo = 0.
                if (prev_order == PO_TRADE && valid_settlement_id(w, home) && home != dest) {
                    Settlement& h = w.settlement(home);
                    const fx cap = fx_from_int(40 + 30 * h.tier);
                    for (u8 g = 0; g < NUM_GOODS; ++g) {
                        fxl surplus = ds.stock[g] - ds.demand[g] * 3 / 2;
                        if (surplus <= 0 || h.price_smoothed[g] <= fx_mul(ds.price_smoothed[g], F(115, 100))) continue;
                        fxl amt = fxl_max(0, fxl_min(fxl_min(surplus / 4, h.demand[g] / 3 + FX_ONE), fxl_mul(cap, FX_ONE)));
                        ds.stock[g] -= amt;
                        p.cargo[g] = amt;
                    }
                    i32 spd = p.speed > 0 ? p.speed : 400;
                    p.x = ds.x; p.z = ds.z; p.goal = h.id; p.order = PO_RETURN; p.depart = w.tick;
                    p.arrive = w.tick + TICKS_PER_DAY + caravan_dist(ds.x, ds.z, h.x, h.z) / spd;
                    h.prosperity = fx_min(FX_ONE, fx_add(h.prosperity, fx_min(F(1, 100), fx_narrow(revenue / (fxl)(1 + h.population) / 64))));
                } else {
                    const Settlement& hs = valid_settlement_id(w, home) ? w.settlement(home) : ds;
                    p.x = hs.x; p.z = hs.z; p.goal = 0; p.order = PO_IDLE;
                    p.depart = w.tick; p.arrive = w.tick + 2 * TICKS_PER_DAY;
                }
                ds.safety = fx_min(FX_ONE, fx_add(ds.safety, by_standing(F(8, 100), deed_standing(w, c.issuer))));
            }
            if (home != dest && valid_settlement_id(w, home))
                w.settlement(home).safety = fx_min(FX_ONE, fx_add(w.settlement(home).safety, F(4, 100)));
            fxl fee = fxl_max(fxl_from_int(15), revenue / 8);
            if (alive_person(w, c.issuer)) {
                w.person(c.issuer).wealth += fee;
                w.person(c.issuer).fame = fx_add(w.person(c.issuer).fame, F(20, 100));
            }
            EventId rec_ev = w.emit(EK_CARAVAN_RECOVERED, dest,
                                    {{c.issuer, AR_AGENT}, {pid, AR_TARGET}, {leader, AR_BENEFICIARY}},
                                    ev, 0, FX_ONE, F(35, 100), fxl_floor(fee), 0, is_plr ? EF_PLAYER : 0);
            if (valid_settlement_id(w, dest)) {
                Settlement& ds = w.settlement(dest);
                for (u8 g = 0; g < NUM_GOODS; ++g) if (delivered_mask & (1u << g)) refresh_good_price(w, ds, g, rec_ev, false);
                nudge_locals_for_deed(w, dest, c.issuer, ev, 50, 190);
                // Close any open caravan_missing Situation for this caravan or settlement.
                std::vector<EntityId> to_close;
                for (EntityId osid : w.open_situations) {
                    const Situation& sit = w.situation(osid);
                    if (sit.kind == SK_CARAVAN_MISSING && (sit.subjects[0] == pid || sit.place == dest)) to_close.push_back(osid);
                }
                for (EntityId osid : to_close) close_m4_situation(w, osid, SS_RESOLVED, SO_RESOLVED, c.issuer, rec_ev, is_plr);
                EntityId sh_id = find_open_situation(w, dest, SK_SHORTAGE);
                if (sh_id && w.settlement(dest).food_security >= F(35, 100))
                    close_m4_situation(w, sh_id, SS_RESOLVED, SO_RESOLVED, c.issuer, rec_ev, is_plr);
            }
        } else if (sub == DS_KILL_BANDIT_CAPTAIN && valid_settlement_id(w, place)) {
            if (targets[0] && id_type(targets[0]) == T_PERSON && alive_person(w, targets[0]) && !w.is_player(targets[0])) {
                const Person& vp = w.person(targets[0]);
                EventId dev = w.emit(EK_DEATH, place, {{targets[0], AR_VICTIM}, {c.issuer, AR_AGENT}},
                                     ev, 0, FX_ONE, F(35, 100), w.age_years(vp.birth_tick), vp.role,
                                     (u16)(EF_GORE | (is_plr ? EF_PLAYER : 0)));
                w.kill_person(targets[0], dev);
            } else if (targets[0] && id_type(targets[0]) == T_ANIMAL && w.animal_exists(targets[0])) {
                animal_reduce_count(w, targets[0], w.animal(targets[0]).count);
            }
            Settlement& s = w.settlement(place);
            const fx kst = deed_standing(w, c.issuer);
            s.safety = fx_min(FX_ONE, fx_add(s.safety, by_standing(F(25, 100), kst)));
            Province& pv = w.province(s.province);
            pv.danger = fx_max(0, fx_sub(pv.danger, by_standing(F(15, 100), kst)));
            if (alive_person(w, c.issuer)) {
                w.person(c.issuer).wealth += fxl_from_int(40);
                w.person(c.issuer).fame = fx_add(w.person(c.issuer).fame, F(30, 100));
            }
            EventId clr_ev = w.emit(EK_SITE_CLEARED, place,
                                    {{c.issuer, AR_AGENT}, {targets[0] ? targets[0] : place, AR_TARGET}, {place, AR_BENEFICIARY}},
                                    ev, 0, FX_ONE, F(45, 100), 40, 0, is_plr ? EF_PLAYER : 0);
            nudge_locals_for_deed(w, place, c.issuer, ev, 75, 200);
            EntityId tid = find_open_situation(w, place, SK_THREAT);
            if (!tid && valid_open_m4_situation(w, targets[0], SK_THREAT, place)) tid = targets[0];
            if (tid) close_m4_situation(w, tid, SS_RESOLVED, SO_RESOLVED, c.issuer, clr_ev, is_plr);
        } else if (sub == DS_CLEAR_LAIR && valid_settlement_id(w, place)) {
            const EntityId den = lair_alive(w, targets[0]) ? targets[0] : lair_of_town(w, place);
            if (den) lair_cull(w, den, w.site(den).population);
            Settlement& s = w.settlement(place);
            const fx kst = deed_standing(w, c.issuer);
            s.safety = fx_min(FX_ONE, fx_add(s.safety, by_standing(F(12, 100), kst)));
            if (alive_person(w, c.issuer)) w.person(c.issuer).fame = fx_add(w.person(c.issuer).fame, F(10, 100));
            EventId clr_ev = w.emit(EK_SITE_CLEARED, place, {{c.issuer, AR_AGENT}, {den ? den : place, AR_TARGET}, {place, AR_BENEFICIARY}},
                                    ev, 0, FX_ONE, F(35, 100), 0, 0, is_plr ? EF_PLAYER : 0);
            nudge_locals_for_deed(w, place, c.issuer, ev, 30, 170);
            // Only a need that names beasts is answered by it; brigands on the road are another matter.
            EntityId tid = find_open_situation(w, place, SK_THREAT);
            if (tid && w.situation(tid).subkind == 1) close_m4_situation(w, tid, SS_RESOLVED, SO_RESOLVED, c.issuer, clr_ev, is_plr);
        } else if ((sub == DS_MEDIATE_FEUD || kind == DK_MEDIATE) && valid_settlement_id(w, place)) {
            EntityId fid = find_open_situation(w, place, SK_FEUD);
            if (!fid && valid_open_m4_situation(w, targets[0], SK_FEUD, place)) fid = targets[0];
            if (fid && w.situation(fid).state == SS_OPEN) {
                EntityId a = w.situation(fid).subjects[0], b = w.situation(fid).subjects[1];
                if (alive_person(w, a) && alive_person(w, b)) {
                    w.set_opinion(w.person(a), b, (i16)std::max<i32>(w.opinion(w.person(a), b), 30));
                    w.set_opinion(w.person(b), a, (i16)std::max<i32>(w.opinion(w.person(b), a), 30));
                }
                EventId rev = w.emit(EK_RECONCILED, place, {{c.issuer, AR_AGENT}, {a, AR_BENEFICIARY}, {b, AR_BENEFICIARY}},
                                     ev, 0, FX_ONE, F(30, 100), 0, 0, is_plr ? EF_PLAYER : 0);
                close_m4_situation(w, fid, SS_RESOLVED, SO_RESOLVED, c.issuer, rev, is_plr);
                nudge_locals_for_deed(w, place, c.issuer, ev, 40, 180);
            }
        } else if (sub == DS_SETTLE_DEBT && valid_settlement_id(w, place)) {
            EntityId did = find_open_situation(w, place, SK_DEBT);
            if (!did && valid_open_m4_situation(w, targets[0], SK_DEBT, place)) did = targets[0];
            if (did && w.situation(did).state == SS_OPEN) {
                EntityId debtor = w.situation(did).subjects[0], cred = w.situation(did).subjects[1];
                EventId dev = w.emit(EK_DEBT_FORGIVEN, place, {{c.issuer, AR_AGENT}, {debtor, AR_BENEFICIARY}, {cred, AR_TARGET}},
                                     ev, 0, FX_ONE, F(30, 100), 0, 0, is_plr ? EF_PLAYER : 0);
                close_m4_situation(w, did, SS_RESOLVED, SO_RESOLVED, c.issuer, dev, is_plr);
                nudge_locals_for_deed(w, place, c.issuer, ev, 35, 180);
            }
        } else if ((sub == DS_RESCUE_MISSING || kind == DK_RESCUE) && valid_settlement_id(w, place)) {
            EntityId mid = find_open_situation(w, place, SK_MISSING);
            if (!mid && valid_open_m4_situation(w, targets[0], SK_MISSING, place)) mid = targets[0];
            if (mid && w.situation(mid).state == SS_OPEN) {
                close_m4_situation(w, mid, SS_RESOLVED, SO_RESOLVED, c.issuer, ev, is_plr);
                nudge_locals_for_deed(w, place, c.issuer, ev, 60, 195);
            }
        }
        return true;
    }
    default: return false;
    }
}
} // namespace chr

// ---------------------------------------------------------------- player directives (P5 leader verbs)
// A directive is a leader's order that biases the realm AI for politics.directive_days: raise or lower taxes
// (tax rate and unrest), make peace (monthly peace chance), muster (levy multiplier; the host is raised at once
// and kept under arms in peace) or build a wall (treasury pays, a town's walls rise one level). Biases change
// chances and amounts of existing draws only; no directive adds a draw, and with an empty DIRV table every
// system takes exactly the pre-directive path (goldens unchanged).
namespace chr {
void resolve_directive_params(World& w, const Knobs& k) {
    Params& P = w.P;
    P.dir_days = std::max<i32>(1, fx_floor(k.fixed(KnobId::politics_directive_days, fx_from_int(180))));
    P.dir_tax_raise = k.fixed(KnobId::politics_directive_tax_raise, F(3, 2));
    P.dir_tax_lower = k.fixed(KnobId::politics_directive_tax_lower, F(1, 2));
    P.dir_unrest_raise = k.fixed(KnobId::politics_directive_unrest_raise, F(1, 10));
    P.dir_unrest_lower = k.fixed(KnobId::politics_directive_unrest_lower, F(5, 100));
    P.dir_peace_bonus = k.fixed(KnobId::politics_directive_peace_bonus, F(15, 100));
    P.dir_muster_levy = k.fixed(KnobId::politics_directive_muster_levy, F(3, 2));
    P.dir_wall_cost = fxl_from_int(std::max<i32>(0, fx_floor(k.fixed(KnobId::politics_directive_wall_cost, fx_from_int(1000)))));
    P.dir_wall_max = std::max<i32>(1, fx_floor(k.fixed(KnobId::politics_directive_wall_max, fx_from_int(3))));
    P.dir_min_fame = k.fixed(KnobId::politics_directive_min_fame, FX_ONE);
    P.war_upkeep = fx_clamp(k.fixed(KnobId::politics_war_upkeep, FX_ONE), 0, fx_from_int(10));
    P.war_feed_days = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_war_feed_days, fx_from_int(90))), 0, 360);
    P.war_white_days = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_war_white_peace_days, fx_from_int(7))), 0, 90);
    P.war_march_hour = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_war_march_hour, fx_from_int(8))), 0, 23);
    P.war_tribute = fx_clamp(k.fixed(KnobId::politics_war_tribute_share, F(1, 10)), 0, F(3, 10));
    P.war_answer_max = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_war_answer_max, fx_from_int(2))), 0, 6);
    P.war_siege_days = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_war_siege_days, fx_from_int(6))), 1, 360);
    P.court_initiative = fx_clamp(k.fixed(KnobId::politics_court_initiative, FX_ONE), 0, fx_from_int(4));
    P.court_subjects = fx_clamp(k.fixed(KnobId::politics_court_subjects, FX_ONE), 0, fx_from_int(4));
    P.war_league_max = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_war_league_max, fx_from_int(3))), 0, 6);
    P.war_floor = fx_clamp(k.fixed(KnobId::politics_war_levy_floor_share, 0), 0, F(3, 10));
    P.war_fear = fx_clamp(k.fixed(KnobId::politics_war_answer_fear, F(3, 2)), FX_ONE, fx_from_int(10));
}

// Live cadence (§20.9): staged world knobs read only while a player slot is active (World::live_politics,
// sys_politics.cpp, chronicle.cpp P7). Clamped to the schema ranges.
void resolve_live_params(World& w, const Knobs& k) {
    Params& P = w.P;
    P.live_pol_days = std::clamp<i32>(fx_floor(k.fixed(KnobId::time_live_politics_days, fx_from_int(30))), 1, 30);
    P.live_war_boost = fx_clamp(k.fixed(KnobId::politics_live_war_boost, FX_ONE), 0, fx_from_int(1000));
    P.live_peace_boost = fx_clamp(k.fixed(KnobId::politics_live_peace_boost, FX_ONE), 0, fx_from_int(1000));
    P.army_speed = fx_clamp(k.fixed(KnobId::politics_army_speed, FX_ONE), F(1, 4), fx_from_int(20));
    P.siege_rate = fx_clamp(k.fixed(KnobId::politics_siege_rate, FX_ONE), F(1, 4), fx_from_int(20));
    // Tax at the collector (§20.10) and live caravan hazards (§20.11): staged, read at every use.
    P.tax_cp_per_coin = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_tax_cp_per_coin, fx_from_int(10))), 1, 1000);
    P.tax_refuse_unrest = fx_clamp(k.fixed(KnobId::politics_tax_refuse_unrest, F(5, 100)), 0, FX_ONE);
    P.tax_refuse_opinion = std::clamp<i32>(fx_floor(k.fixed(KnobId::politics_tax_refuse_opinion, fx_from_int(80))), 0, 1000);
    P.car_weather = fx_clamp(k.fixed(KnobId::economy_caravan_weather_delay, FX_ONE), 0, fx_from_int(10));
    P.car_war = fx_clamp(k.fixed(KnobId::economy_caravan_war_delay, FX_ONE), 0, fx_from_int(10));
    P.car_raid = fx_clamp(k.fixed(KnobId::economy_caravan_raid_rate, FX_ONE), 0, fx_from_int(10));
}

const char* directive_kind_token(u8 kind) {
    static const char* n[DIR_COUNT] = {"none", "raise_taxes", "lower_taxes", "make_peace", "muster", "build_wall", "declare_war",
                              "terms_white", "terms_take_tribute", "terms_pay_tribute", "terms_take_town", "terms_cede_town",
                              "recall_war", "terms_dictated", "call_league", "leave_league", "envoy_gift", "envoy_pact", "break_pact", "pay_demand", "send_home",
                              "bear_as_is", "bear_kinder", "bear_ruder", "bear_paid",
                              "works_roofs", "works_granary", "works_well", "works_road", "works_bridge"};
    return kind < DIR_COUNT ? n[kind] : "unknown";
}
const char* directive_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_kind", "bad_realm", "not_sworn", "not_officer", "active",
                              "at_peace", "treasury", "bad_settlement", "walls_max", "not_ruler", "not_neighbour",
                              "at_war", "pacted", "cant_feed", "terms", "no_partner", "not_feared", "cold", "nothing_to_mend"};
    return r < DR_COUNT ? n[r] : "unknown";
}

// Who may direct a realm (the rule, SIM_CONTRACT §20.8): a living person sworn to it (liege == faction) who is
// its ruler or heir, holds an office (governs a province), has a ruler/heir/noble/official role, or has earned
// politics.directive_min_fame. Players are Persons, so an adopted noble directs at once and a newcomer earns it.
bool directive_officer(const World& w, EntityId pid, EntityId fid, bool count_fame) {
    const Person* p = w.find_person(pid);
    if (!p || !(p->flags & PF_ALIVE) || p->liege != fid || !fid) return false;
    if (id_type(fid) != T_FACTION || id_index(fid) >= w.factions.size()) return false;
    const Faction& f = w.faction(fid);
    if (f.leader == pid || f.heir == pid || p->office) return true;
    if (p->role == ROLE_RULER || p->role == ROLE_HEIR || p->role == ROLE_NOBLE || p->role == ROLE_OFFICIAL) return true;
    return count_fame && p->fame >= w.P.dir_min_fame;
}

// The realm a declare-war directive names: its target is a town of that realm, or the realm itself.
EntityId directive_war_target(const World& w, EntityId target) {
    if (valid_settlement_id(w, target)) target = w.settlement(target).owner;
    if (!target || id_type(target) != T_FACTION || id_index(target) >= w.factions.size()) return 0;
    const Faction& e = w.faction(target);
    return (e.flags & FF_ALIVE) && e.kind == FK_REALM ? target : 0;
}

// The realm a war decree is a war with. The decree names a town, and its owner is the enemy until that town changes hands:
// then the war is known by the hour it was declared (War::since is the decree's own tick). Without this a decree war was one no
// more once the named town had been taken: its hosts were fed by nobody, and a lost siege stood for months.
EntityId directive_enemy(const World& w, const Directive& d) {
    if (d.kind != DIR_DECLARE_WAR || !d.faction || id_index(d.faction) >= w.factions.size()) return 0;
    const EntityId t = directive_war_target(w, d.target);
    if (t && w.at_war(d.faction, t)) return t;
    for (const War& x : w.faction(d.faction).wars) if (x.since == d.since) return x.other;
    return 0;
}

static Embassy waiting_demand(const World& w, EntityId fid, EntityId from) {
    for (const Embassy& e : embassies(w, fid)) if (e.demand && e.from == from) return e;
    return {};
}

DirectiveReject directive_check(const World& w, EntityId issuer, EntityId fid, u8 kind, EntityId target) {
    const Person* p = w.find_person(issuer);
    if (!p || !(p->flags & PF_ALIVE) || (p->flags & PF_CAPTIVE)) return DR_NO_ACTOR;
    if (kind == DIR_NONE || kind >= DIR_COUNT) return DR_BAD_KIND;
    if (!fid || id_type(fid) != T_FACTION || id_serial(fid) == 0 || id_index(fid) >= w.factions.size()) return DR_BAD_REALM;
    const Faction& f = w.faction(fid);
    if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM || !valid_settlement_id(w, f.capital)) return DR_BAD_REALM;
    if (p->liege != fid) return DR_NOT_SWORN;
    if (kind >= DIR_BEAR_AS_IS && kind <= DIR_BEAR_PAID) {           // a ruler's answer carried to an envoy: any man of his may, no office wanted
        if (!f.leader || w.is_player(f.leader) || w.P.court_subjects <= 0) return DR_NOT_RULER;
        return waiting_demand(w, fid, directive_war_target(w, target)).from ? DR_OK : DR_NO_PARTNER;
    }
    if (!directive_officer(w, issuer, fid)) return DR_NOT_OFFICER;
    if (kind == DIR_CALL_LEAGUE) {                                   // a league: the crown's alone
        if (f.leader != issuer) return DR_NOT_RULER;
        const EntityId threat = directive_war_target(w, target);
        return threat && threat != fid ? league_check(w, fid, threat).why : DR_BAD_SETTLEMENT;
    }
    if (kind == DIR_LEAVE_LEAGUE) {
        if (f.leader != issuer) return DR_NOT_RULER;
        const EntityId threat = directive_war_target(w, target);
        if (threat) for (const WarCall& k : war_calls(w, fid)) if (k.threat == threat) return DR_OK;
        return threat && !league_with(w, fid, threat).empty() ? DR_OK : DR_NO_PARTNER;
    }
    if (kind >= DIR_ENVOY_GIFT && kind <= DIR_SEND_HOME) {
        if (f.leader != issuer) return DR_NOT_RULER;
        return envoy_check(w, fid, directive_war_target(w, target), kind).why;
    }
    if (kind >= DIR_WORKS_ROOFS && kind <= DIR_WORKS_BRIDGE) {        // work in one of his towns: his own coin, so his alone (sys_economy.cpp)
        if (f.leader != issuer) return DR_NOT_RULER;
        if (!valid_settlement_id(w, target) || w.settlement(target).owner != fid) return DR_BAD_SETTLEMENT;
        return works_check(w, target, (u16)(kind - DIR_WORKS_ROOFS + WK_ROOFS));
    }
    if (kind >= DIR_TERMS_WHITE) {                                   // terms of peace: the crown's alone
        if (f.leader != issuer) return DR_NOT_RULER;
        return terms_check(w, fid, kind, target).why;
    }
    for (const Directive& d : w.directives)                          // one decree of each kind holds at a time
        if (d.faction == fid && d.kind == kind && !((kind == DIR_BUILD_WALL || kind == DIR_DECLARE_WAR) && d.target != target))
            return DR_ACTIVE;                                        // (walls and wars: one per town)
    if (kind == DIR_MAKE_PEACE && f.wars.empty()) return DR_AT_PEACE;
    if (kind == DIR_MUSTER && f.treasury <= 0) return DR_TREASURY;
    if (kind == DIR_DECLARE_WAR) {                                    // only the crown declares war, on a neighbour
        if (f.leader != issuer) return DR_NOT_RULER;
        const EntityId enemy = directive_war_target(w, target);
        if (!enemy || enemy == fid) return DR_BAD_SETTLEMENT;
        bool nb = false;
        for (EntityId s : f.settlements) {
            for (u32 j : w.routes[id_index(s)]) if (w.settlements[j].owner == enemy) { nb = true; break; }
            if (nb) break;
        }
        for (const WarCall& k : nb ? std::vector<WarCall>() : war_calls(w, fid)) if (k.threat == enemy) nb = true;   // a partner's call carries a host further than the border
        if (!nb) return DR_NOT_NEIGHBOUR;
        if (w.at_war(fid, enemy)) return DR_AT_WAR;
        if (w.pacted(fid, enemy)) return DR_PACTED;
        // A realm already at war declares another only while its treasury can keep both hosts for
        // kWarFeedDays (cloud U: wars are not free and not unlimited; the card shows the numbers).
        if (!f.wars.empty() && f.treasury < fxl_from_int(war_feed_need(w, fid))) return DR_CANT_FEED;
    }
    if (kind == DIR_BUILD_WALL) {
        if (!valid_settlement_id(w, target) || w.settlement(target).owner != fid) return DR_BAD_SETTLEMENT;
        if ((i32)w.settlement(target).walls >= w.P.dir_wall_max) return DR_WALLS_MAX;
        if (f.treasury < w.P.dir_wall_cost) return DR_TREASURY;
    }
    return DR_OK;
}

// The host a decree calls up at once (a war decree by war_levy_estimate, a muster at politics.directive_muster_levy, at
// most half the treasury's worth of men), 0 when the realm's host is already under arms or too few would answer.
static i64 directive_host(const World& w, const Faction& f, u8 kind) {
    if (kind != DIR_MUSTER && kind != DIR_DECLARE_WAR) return 0;
    if (kind == DIR_DECLARE_WAR) return war_levy_estimate(w, f.id);    // cloud U: a small crown calls out its townsfolk, as its card says
    if (f.army && id_index(f.army) < w.parties.size() && (w.party(f.army).flags & PTF_ALIVE)) return 0;
    fx levy = fx_add(F(6, 10), fx_mul(F(4, 10), f.cohesion));
    levy = fx_mul(levy, w.P.dir_muster_levy);
    const i64 troops = fxl_floor(fxl_mul(fxl_from_int(w.realm_population(f.id) * 25 / 1000), levy));
    const i64 host = std::min<i64>(troops, fxl_floor(f.treasury) / 2);
    return host >= HOST_MIN_TROOPS ? host : 0;
}

// What a decree takes from the treasury the moment it is enacted: the one price, charged by apply_directive below
// (the masons; raise_realm_army for a host) and quoted by the binding's directive_check.
fxl directive_cost(const World& w, EntityId fid, u8 kind, i64* host) {
    if (host) *host = 0;
    if (!fid || id_type(fid) != T_FACTION || id_index(fid) >= w.factions.size()) return 0;
    if (kind == DIR_BUILD_WALL) return w.P.dir_wall_cost;
    const i64 n = directive_host(w, w.faction(fid), kind);
    if (host) *host = n;
    return host_cost((u32)n);
}

// OP_P_DIRECTIVE (P0, a PlayerCommand): target = faction, a0 = DirectiveKind, a1 = target settlement (build_wall).
static void apply_league_call(World& w, const Command& c, EntityId fid, EntityId threat);
static void leave_league(World& w, EntityId fid, EntityId threat, EntityId who);
static void apply_envoy(World& w, const Command& c, EntityId fid, EntityId other, u8 kind);
static void bear_answer(World& w, EntityId bearer, EntityId fid, const Embassy& e, u8 kind);
void apply_directive(World& w, const Command& c) {
    if (c.op != OP_P_DIRECTIVE) return;
    const u8 kind = (c.a[0] > 0 && c.a[0] < DIR_COUNT) ? (u8)c.a[0] : (u8)DIR_NONE;
    const EntityId fid = c.target, target = (kind == DIR_BUILD_WALL || kind >= DIR_DECLARE_WAR) ? (EntityId)c.a[1] : 0;
    const DirectiveReject why = directive_check(w, c.issuer, fid, kind, target);
    if (why != DR_OK) {                                              // the reason reaches the player (diagnostics)
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
        w.diagnostics.push_back(c.seq); w.diagnostics.push_back(100 + (i64)why);
        return;
    }
    if (kind == DIR_CALL_LEAGUE) { apply_league_call(w, c, fid, directive_war_target(w, target)); return; }
    if (kind >= DIR_ENVOY_GIFT && kind <= DIR_SEND_HOME) { apply_envoy(w, c, fid, directive_war_target(w, target), kind); return; }
    if (kind >= DIR_BEAR_AS_IS && kind <= DIR_BEAR_PAID) { bear_answer(w, c.issuer, fid, waiting_demand(w, fid, directive_war_target(w, target)), kind); return; }
    if (kind >= DIR_WORKS_ROOFS && kind <= DIR_WORKS_BRIDGE) { apply_works(w, c.issuer, target, (u16)(kind - DIR_WORKS_ROOFS + WK_ROOFS)); return; }
    if (kind == DIR_LEAVE_LEAGUE) { leave_league(w, fid, directive_war_target(w, target), c.issuer); return; }
    if (kind >= DIR_TERMS_WHITE) { apply_terms(w, c, kind, fid, target); return; }
    Faction& f = w.faction(fid);
    const EntityId place = kind == DIR_BUILD_WALL ? target : f.capital;
    const EntityId enemy = kind == DIR_DECLARE_WAR ? directive_war_target(w, target) : 0;
    const Tick until = w.tick + (Tick)w.P.dir_days * TICKS_PER_DAY;
    const u16 fl = w.is_player(c.issuer) ? (u16)EF_PLAYER : (u16)0;
    EventId ev = w.emit(EK_POLICY_ENACTED, place, {{c.issuer, AR_AGENT}, {fid, AR_BENEFICIARY}, {enemy ? enemy : target, AR_TARGET}},
                        0, 0, FX_ONE, F(6, 10), (i64)kind, (i64)until, fl, fl ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = kind;
    // Raising the taxes ends a decree that lowered them, and lowering ends a raise: the old one is repealed now.
    const u8 undo = kind == DIR_RAISE_TAXES ? (u8)DIR_LOWER_TAXES : kind == DIR_LOWER_TAXES ? (u8)DIR_RAISE_TAXES : (u8)DIR_NONE;
    for (size_t i = 0; undo && i < w.directives.size(); ++i) {
        const Directive o = w.directives[i];
        if (o.faction != fid || o.kind != undo) continue;
        w.directives.erase(w.directives.begin() + (long)i);
        const u16 ofl = w.is_player(o.issuer) ? (u16)EF_PLAYER : (u16)0;
        w.emit(EK_POLICY_REPEALED, f.capital, {{o.issuer, AR_AGENT}, {o.faction, AR_BENEFICIARY}, {o.target, AR_TARGET}},
               ev, 0, FX_ONE, F(35, 100), (i64)o.kind, (i64)o.since, ofl);
        w.events.back().subkind = o.kind;
        break;
    }
    Directive d;
    d.faction = fid; d.kind = kind; d.issuer = c.issuer; d.since = w.tick; d.until = until; d.target = target; d.event = ev;
    auto it = std::lower_bound(w.directives.begin(), w.directives.end(), d, [](const Directive& x, const Directive& v) {
        if (x.faction != v.faction) return x.faction < v.faction;
        if (x.kind != v.kind) return x.kind < v.kind;
        return x.target < v.target;
    });
    w.directives.insert(it, d);
    w.witness(ev);
    if (alive_person(w, c.issuer)) w.learn(w.person(c.issuer), w.event(ev), 0, 200);
    if (kind == DIR_BUILD_WALL) {                                    // the treasury pays and the walls rise at once
        Settlement& s = w.settlement(target);
        f.treasury -= directive_cost(w, fid, kind);
        s.walls = (u8)(s.walls + 1);
    }
    if (kind == DIR_DECLARE_WAR) {                                   // the crown's own war: the decree is its cause
        Command wc{fid, c.seq, OP_DECLARE_WAR, 0, enemy, {0, 0, 0, 0}, ev, 0, 0, 0};
        apply_command(w, wc, nullptr);
    }
    // Muster, and a war the crown declares: the host is called up at once (a war decree at the plain levy, a muster
    // at politics.directive_muster_levy), paid from the treasury (at most half of it), unless one is under arms.
    if (kind == DIR_MUSTER || kind == DIR_DECLARE_WAR) {
        const i64 troops = directive_host(w, f, kind);
        if (troops > 0) raise_realm_army(w, fid, (u32)troops, ev);
    }
    // Their realm answers in arms (cloud U, AUDIT_2 #1): a decree war's enemy calls up its host at once, as the
    // decree card says, at its plain levy (at least 40 of its townsfolk), paid or not: its treasury may go into debt, and an
    // unpaid host melts away by a twentieth a day (war_upkeep).
    // Both hosts wait at home until the next morning at 08:00 (war_host_holds), so the town has a night's warning.
    if (kind == DIR_DECLARE_WAR && enemy && faction_alive_u(w, enemy) && !party_alive_u(w, w.faction(enemy).army)) {
        const i64 troops = war_levy_estimate(w, enemy, true);
        if (troops >= 40) raise_realm_army(w, enemy, (u32)troops, ev);
    }
    ++w.faction_gen;
}

// Daily, serial (chronicle.cpp P5): a directive lapses at its `until` (PolicyRepealed, caused by its enactment);
// a directive of a realm that fell is dropped without an event.
void expire_directives(World& w, Tick t) {
    for (size_t i = 0; i < w.directives.size();) {
        const Directive d = w.directives[i];
        const bool alive = id_index(d.faction) < w.factions.size() && (w.faction(d.faction).flags & FF_ALIVE);
        if (alive && (d.until > t || (d.kind == DIR_DECLARE_WAR && directive_enemy(w, d)))) { ++i; continue; }   // a war decree holds until its peace
        w.directives.erase(w.directives.begin() + (long)i);
        if (!alive) continue;
        const Faction& f = w.faction(d.faction);
        const EntityId place = d.kind == DIR_BUILD_WALL && valid_settlement_id(w, d.target) ? d.target : f.capital;
        const u16 fl = w.is_player(d.issuer) ? (u16)EF_PLAYER : (u16)0;
        w.emit(EK_POLICY_REPEALED, place, {{d.issuer, AR_AGENT}, {d.faction, AR_BENEFICIARY}, {d.target, AR_TARGET}},
               d.event, 0, FX_ONE, F(35, 100), (i64)d.kind, (i64)d.since, fl);
        w.events.back().subkind = d.kind;
        ++w.faction_gen;
    }
}

// ---------------------------------------------------------------- tax at the collector (OP_P_TAX, §20.10)
// The realm's collector stood in a town of the realm and asked a player for the realm's own rate (GDScript:
// realm_collectors.gd assesses the purse and holdings in copper pennies; the purse is the GDScript valley's, so
// the player's Chronicle wealth is not touched). Paid (or paid after a plea): the coin enters the treasury,
// a0 cp / politics.tax_cp_per_coin (1 coin = 1 crown = 10 cp). Refused: the town's unrest rises by
// politics.tax_refuse_unrest at once (it eases back to its daily target, sys_economy.cpp) and every officer of
// the realm (ruler, heir, office holder, noble or official sworn to it) thinks politics.tax_refuse_opinion worse
// of the refuser; a0 of a refusal is how much of both a small sum costs, in 1/10000 (0: the whole, as every journal
// before it says). No draw, no event (the GDScript side tells it); rejections push {tick, slot, seq, 300 + code}.
const char* tax_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_realm", "bad_outcome", "bad_amount", "bad_settlement"};
    return r < TR_COUNT ? n[r] : "unknown";
}
const char* tax_outcome_token(u8 o) {
    static const char* n[] = {"paid", "pleaded", "refused"};
    return o < TAX_OUTCOME_COUNT ? n[o] : "unknown";
}
static constexpr i64 TAX_WHOLE = 10000;
TaxReject tax_check(const World& w, EntityId issuer, EntityId fid, i64 paid_cp, i64 outcome, EntityId sid) {
    if (!w.is_player(issuer) || !(w.person(issuer).flags & PF_ALIVE)) return TR_NO_ACTOR;
    if (!fid || id_type(fid) != T_FACTION || id_serial(fid) == 0 || id_index(fid) >= w.factions.size()) return TR_BAD_REALM;
    const Faction& f = w.faction(fid);
    if (!(f.flags & FF_ALIVE) || f.kind != FK_REALM) return TR_BAD_REALM;
    if (outcome < 0 || outcome >= TAX_OUTCOME_COUNT) return TR_BAD_OUTCOME;
    if (paid_cp < 0 || paid_cp > 100000000 || (outcome == TAX_REFUSED && paid_cp > TAX_WHOLE)) return TR_BAD_AMOUNT;
    if (!valid_settlement_id(w, sid) || w.settlement(sid).owner != fid) return TR_BAD_SETTLEMENT;
    return TR_OK;
}
// Whose opinion is the refuser's standing with the realm (the same officers who may direct it, §20.8).
static bool tax_officer(const World& w, const Person& p, EntityId fid) {
    if (!(p.flags & PF_ALIVE) || p.liege != fid) return false;
    const Faction& f = w.faction(fid);
    if (f.leader == p.id || f.heir == p.id || p.office) return true;
    return p.role == ROLE_RULER || p.role == ROLE_HEIR || p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL;
}
TaxStanding tax_standing(const World& w, EntityId fid, EntityId person) {
    TaxStanding st;
    if (!fid || id_type(fid) != T_FACTION || id_index(fid) >= w.factions.size()) return st;
    const Faction& f = w.faction(fid);
    if (f.leader && w.person_exists(f.leader)) st.ruler = w.opinion(w.person(f.leader), person);
    i64 sum = 0;
    w.each_faction_living(fid, [&](const Person& p) {
        if (p.id == person || !tax_officer(w, p, fid)) return;
        sum += w.opinion(p, person); ++st.officers;
    });
    st.mean = st.officers ? (i32)(sum / st.officers) : 0;
    return st;
}
void apply_player_tax(World& w, const Command& c) {
    const EntityId fid = c.target, sid = (EntityId)c.a[2];
    const TaxReject why = tax_check(w, c.issuer, fid, c.a[0], c.a[1], sid);
    if (why != TR_OK) {
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
        w.diagnostics.push_back(c.seq); w.diagnostics.push_back(300 + (i64)why);
        return;
    }
    Faction& f = w.faction(fid);
    if (c.a[1] != TAX_REFUSED) {
        if (c.a[0] > 0) f.treasury += fxl_from_int(c.a[0]) / w.P.tax_cp_per_coin;
        return;
    }
    Settlement& s = w.settlement(sid);
    const i64 share = c.a[0] > 0 ? c.a[0] : TAX_WHOLE;
    s.unrest = fx_min(FX_ONE, fx_add(s.unrest, (fx)((i64)w.P.tax_refuse_unrest * share / TAX_WHOLE)));
    const i32 cost = (i32)((i64)w.P.tax_refuse_opinion * share / TAX_WHOLE);
    if (cost <= 0) return;
    w.each_faction_living(fid, [&](Person& p) {
        if (p.id == c.issuer || !tax_officer(w, p, fid)) return;
        const i32 op = std::clamp<i32>(w.opinion(p, c.issuer) - cost, -1000, 1000);
        w.set_opinion(p, c.issuer, (i16)op);
    });
}
} // namespace chr

// ---------------------------------------------------------------- plots against a ruler (OP_P_PLOT, §20.12)
// The levers a player has to overturn a ruler, scaled by standing (deed_standing, 1..4; docs/VISION.md section 2.1:
// a nobody can carry messages and lose their head, a great lord can take the seat). All of it runs on the existing
// plot machinery: a plot is an SK_PLOT Situation (wanting[0] its leader, subjects[0] the realm), members carry
// Person.plot, the court's monthly draw may uncover it (sys_politics.cpp faction_decide) and OP_REVEAL_PLOT
// sentences the plotters. What a player adds, in the same rows:
//   wanting[1]  the claimant the plot means to seat (0: the leader), wanting[2] the player who organises it when the
//               leader is someone else (a backed claimant), subjects[1..2] players sentenced to prison when it was
//               revealed, `due` the day they go free and close_event their sentence.
// Odds (plot_odds, plot_approach_odds) are plain sums of the realm's state and the people's opinions and traits,
// clamped to 0..1, and drawn once per act on POL_Plot keyed by the player and the act (no other draw moves). A
// world with no OP_P_PLOT is unchanged: every path below starts from a player's command or a player's membership.
namespace chr {
namespace {
constexpr i32 kStandLead = 2;          // standing needed to start a plot, back a claimant, call the strike or a rising
constexpr i32 kStandSeatSelf = 3;      // ... and to take the seat oneself (a great lord); below it, a claimant sits
constexpr i32 kRopeDays = 1;           // the condemned hang at the first midnight after a whole day: time enough for every way out
constexpr i32 kPrisonDays = 365;       // a plotter of middling standing waits a year in the ruler's prison
constexpr i64 kBountyPerStanding = 150;   // the price on an exile's head, per point of standing (whole units)

bool plot_realm_ok(const World& w, EntityId fid) {
    if (!fid || id_type(fid) != T_FACTION || id_serial(fid) == 0 || id_index(fid) >= w.factions.size()) return false;
    const Faction& f = w.faction(fid);
    return (f.flags & FF_ALIVE) && f.kind == FK_REALM && valid_settlement_id(w, f.capital) && f.leader && w.person_exists(f.leader);
}
const Situation* open_plot_row(const World& w, EntityId sid, EntityId fid) {
    if (!sid || id_type(sid) != T_SITUATION || id_serial(sid) == 0 || id_index(sid) >= w.situations.size()) return nullptr;
    const Situation& s = w.situation(sid);
    return s.kind == SK_PLOT && s.state == SS_OPEN && s.subjects[0] == fid ? &s : nullptr;
}
EntityId organizer_of(const Situation& s) { return s.wanting[2] ? s.wanting[2] : s.wanting[0]; }
// The ruler's own family keep faith unless they already hate the ruler.
bool ruler_kin(const World& w, const Person& n, const Person& r) {
    const bool kin = n.spouse == r.id || n.parent == r.id || r.parent == n.id || (n.parent && n.parent == r.parent);
    return kin && w.opinion(n, r.id) > -300;
}
// The share of the realm's people living in the plotters' lands (sys_people.cpp plot_share).
fx share_of_plot(const World& w, const Situation& s) {
    const EntityId f = s.subjects[0];
    const u32 total = w.realm_population(f);
    if (!total) return 0;
    std::vector<EntityId> provs, setts;
    w.each_faction_living(f, [&](const Person& p) {
        if (!(p.flags & PF_ALIVE) || p.plot != s.id) return;
        if (p.office) provs.push_back(p.office); else setts.push_back(p.residence);
    });
    std::sort(provs.begin(), provs.end()); provs.erase(std::unique(provs.begin(), provs.end()), provs.end());
    std::sort(setts.begin(), setts.end()); setts.erase(std::unique(setts.begin(), setts.end()), setts.end());
    u32 held = 0;
    for (EntityId pv : provs) held += w.province_population(pv, f);
    for (EntityId st : setts) {
        const Settlement& x = w.settlement(st);
        if (x.owner == f && !std::binary_search(provs.begin(), provs.end(), x.province)) held += x.population;
    }
    return FXR(held, total);
}
// Whether a rising of this plot would hold any land (OP_DECLARE_REVOLT: governors' provinces, else home towns; never
// the capital).
bool plot_has_lands(const World& w, const Situation& s) {
    const EntityId f = s.subjects[0], cap = w.faction(f).capital;
    bool any = false;
    w.each_faction_living(f, [&](const Person& p) {
        if (any || !(p.flags & PF_ALIVE) || p.plot != s.id) return;
        if (p.office) { for (EntityId st : w.province(p.office).settlements) if (w.settlement(st).owner == f && st != cap) any = true; }
        else if (valid_settlement_id(w, p.residence) && w.settlement(p.residence).owner == f && p.residence != cap) any = true;
    });
    return any;
}
// Who the plot would seat: its claimant while they live, serve the realm and stand in the plot, else its leader.
EntityId seat_of(const World& w, const Situation& s) {
    const EntityId cl = s.wanting[1];
    if (cl && alive_person(w, cl) && w.person(cl).liege == s.subjects[0] && w.person(cl).plot == s.id) return cl;
    return s.wanting[0];
}
// A plot is known to a person who is in it, knows its leader or a friend in it, has heard of it, or stands high
// enough to be reached by letter at court (standing 2, as office holders are in sys_people.cpp).
bool plot_known(const World& w, const Person& p, const Situation& s, fx st) {
    if (p.plot == s.id || st >= fx_from_int(kStandLead)) return true;
    if (w.rel(p, s.wanting[0])) return true;
    for (const Fact& f : p.facts) if (f.event == s.event) return true;
    for (const Rel& r : p.rels)
        if (r.opinion > 200) { const Person* q = w.find_person(r.to); if (q && (q->flags & PF_ALIVE) && q->plot == s.id) return true; }
    return false;
}
void plot_end(World& w, EntityId sid) {                            // apply.cpp close_plot
    Situation& s = w.situation(sid);
    s.state = SS_CLOSED;
    w.each_faction_living(s.subjects[0], [&](Person& p) { if (p.plot == sid) p.plot = 0; });
    if (w.faction(s.subjects[0]).plot == sid) { w.faction(s.subjects[0]).plot = 0; ++w.faction_gen; }
}
EntityId plot_open(World& w, EntityId leader, EntityId fid, u8 action, EntityId claimant) {   // apply.cpp open_plot
    Situation s;
    s.id = make_id(T_SITUATION, w.situations.size() + 1);
    s.created = w.tick; s.clock_start = w.tick; s.kind = SK_PLOT; s.wanting[0] = leader; s.subjects[0] = fid;
    s.place = w.person(leader).residence; s.causes[1] = w.faction(fid).last_succession;
    s.event = w.emit(EK_PLOT_FORMED, s.place, {{leader, AR_AGENT}, {fid, AR_TARGET}, {claimant, AR_BENEFICIARY}}, 0, s.causes[1],
                     FX_ONE, F(3, 10), 0, 0, EF_SECRET | EF_PLAYER, EO_PLAYER);
    w.events.back().subkind = action;
    w.situations.push_back(s);
    w.person(leader).plot = s.id;
    w.faction(fid).plot = s.id;
    ++w.faction_gen;
    w.learn(w.person(leader), w.event(s.event), 0, 220);
    return s.id;
}
void plot_diag(World& w, const Command& c, PlotReject r) {
    w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
    w.diagnostics.push_back(c.seq); w.diagnostics.push_back(400 + (i64)r);
}
bool plot_officer(const World& w, const Person& p, EntityId fid) {   // tax_officer: ruler, heir, office, noble, official
    if (!(p.flags & PF_ALIVE) || p.liege != fid) return false;
    const Faction& f = w.faction(fid);
    if (f.leader == p.id || f.heir == p.id || p.office) return true;
    return p.role == ROLE_RULER || p.role == ROLE_HEIR || p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL;
}
// Reveals the plot through the court's own applier (OP_REVEAL_PLOT): `how` (PlotReveal) and `informer` are recorded
// on the PlotRevealed event; `cause` is its second cause (the act that gave it away).
void plot_reveal(World& w, EntityId fid, EntityId sid, EntityId informer, u8 how, EventId cause, u32 seq) {
    const EntityId ruler = w.faction(fid).leader;
    const bool cruel = ruler && w.person_exists(ruler) && w.person(ruler).traits[T_KIND] < -20;   // as faction_decide
    Command rc{fid, seq, OP_REVEAL_PLOT, 0, sid, {cruel ? 1 : 0, (i64)informer, (i64)how, 0}, cause, 0, 0, 0};
    apply_command(w, rc, nullptr);
}
// Banished from the realm `fid` with a price on their head; the row (when there is one free) says until when and by whom.
void banish(World& w, EntityId fid, Situation* s, int slot, EntityId pid, EventId cause) {
    const EntityId ruler = w.faction(fid).leader, cap = w.faction(fid).capital;
    const fx st = deed_standing(w, pid);
    Person& p = w.person(pid);
    const EntityId office = p.office;
    w.set_person_liege(p, 0); p.office = 0; p.flags |= PF_OUTLAW; p.flags &= ~PF_CAPTIVE;
    if (p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL || p.role == ROLE_HEIR) p.role = ROLE_NONE;
    const EventId ex = w.emit(EK_EXILE, w.person(pid).residence, {{pid, AR_VICTIM}, {ruler, AR_AGENT}}, cause, 0, FX_ONE, F(4, 10),
                              0, 0, EF_PLAYER, EO_PLAYER);
    if (s && slot) { s->subjects[slot] = pid; s->due = w.tick + (Tick)kPrisonDays * TICKS_PER_DAY; s->close_event = ex; }
    w.witness(ex);
    const i64 price = kBountyPerStanding * (i64)fx_round(st);
    const EventId bo = w.emit(EK_BOUNTY_POSTED, cap, {{pid, AR_TARGET}, {fid, AR_AGENT}, {ruler, AR_AGENT}}, ex, 0, fx_from_int((i32)price),
                              F(45, 100), price, 0, EF_PLAYER, EO_PLAYER);
    w.witness(bo);
    if (office) w.appoint_governor(office, ex);
}
void hang(World& w, EntityId fid, EntityId pid, EventId cause) {
    const EventId ex = w.emit(EK_EXECUTION, w.faction(fid).capital, {{pid, AR_VICTIM}, {w.faction(fid).leader, AR_AGENT}}, cause, 0, FX_ONE, F(6, 10), 0, 0,
                              EF_GORE | EF_PLAYER, EO_PLAYER);
    w.witness(ex);
    w.kill_person(pid, ex);
}
// The sentence of a player among revealed plotters, by standing: below 2 (a nobody) the gallows, kRopeDays from now; below 3 a year in
// prison (the gallows for a leader under a cruel ruler); a great lord is banished with a price on their head. Half their wealth goes to
// the realm's treasury. Each has its ways out (sentence_check).
void sentence_plotter(World& w, EntityId fid, EntityId sid, EntityId pid, EventId reveal, bool leader) {
    if (!alive_person(w, pid)) return;
    const fx st = deed_standing(w, pid);
    const EntityId ruler = w.faction(fid).leader, cap = w.faction(fid).capital;
    const bool cruel = ruler && w.person_exists(ruler) && w.person(ruler).traits[T_KIND] < -20;
    {
        Person& p = w.person(pid);
        p.infamy = fx_min(FX_ONE, fx_add(p.infamy, F(2, 10)));
        const fxl half = p.wealth > 0 ? p.wealth / 2 : 0;
        p.wealth -= half;
        w.faction(fid).treasury += half;
    }
    Situation& s = w.situation(sid);
    const int slot = s.subjects[1] == 0 ? 1 : (s.subjects[2] == 0 ? 2 : 0);
    const bool rope = st < fx_from_int(kStandLead) || (cruel && leader && st < fx_from_int(kStandSeatSelf));
    if (rope && !slot) { hang(w, fid, pid, reveal); return; }
    if (st < fx_from_int(kStandSeatSelf) && slot) {
        const Tick until = w.tick + (Tick)(rope ? kRopeDays : kPrisonDays) * TICKS_PER_DAY;
        Person& p = w.person(pid);
        p.flags |= PF_CAPTIVE; p.location = cap;
        EventId ev = w.emit(EK_VERDICT, cap, {{pid, AR_VICTIM}, {ruler, AR_AGENT}, {fid, AR_TARGET}}, reveal, 0, FX_ONE, F(5, 10),
                            (i64)until, 0, EF_PLAYER, EO_PLAYER);
        w.events.back().subkind = rope ? PS_GALLOWS : PS_PRISON;
        Situation& s2 = w.situation(sid);
        s2.subjects[slot] = pid; s2.due = until; s2.close_event = ev;
        w.witness(ev);
        return;
    }
    banish(w, fid, &s, slot, pid, reveal);
}
// The seat taken by force (PA_STRIKE won): the plot closes, its claimant (or its leader) succeeds through
// OP_SUCCEED (EK_SUCCESSION, subkind SH_COUP, the organiser as its fourth actor, caused by the plot), the old ruler
// is driven into exile, legitimacy and cohesion fall, the plotters stand by the new ruler and the old court resents
// the usurper (the loop back: a seat taken by force invites the next plot).
void plot_coup(World& w, const Command& c, EntityId fid, EntityId sid) {
    const Situation s = w.situation(sid);
    const EntityId seat = seat_of(w, s), org = organizer_of(s), old = w.faction(fid).leader;
    const u16 fl = w.is_player(org) || w.is_player(old) || w.is_player(seat) ? (u16)EF_PLAYER : (u16)0;
    std::vector<EntityId> members;
    w.each_faction_living(fid, [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.plot == sid) members.push_back(p.id); });
    plot_end(w, sid);
    Command sc{fid, c.seq, OP_SUCCEED, 0, fid, {(i64)seat, 0, 0, 0}, s.event, 0, 0, 0};
    apply_command(w, sc, nullptr);
    if (w.faction(fid).leader != seat) return;
    const EventId ev = w.faction(fid).last_succession;
    {
        Event& e = w.events[id_index(ev)];
        e.subkind = SH_COUP; e.payload[0] = 2; e.flags |= fl;
        e.actors[3] = Actor{org, AR_AGENT};
        e.base_importance = F(8, 10);
    }
    if (w.is_player(old)) { w.person(old).role = ROLE_NOBLE; w.person(old).plot = 0; }   // a player put down lives on in the town, without the crown
    else if (alive_person(w, old)) {
        Person& r = w.person(old);
        r.role = ROLE_NOBLE; r.plot = 0;
        w.set_person_liege(r, 0); r.flags |= PF_OUTLAW;
        if (r.office) { const EntityId off = r.office; r.office = 0; w.appoint_governor(off, ev); }
        EventId ex = w.emit(EK_EXILE, w.faction(fid).capital, {{old, AR_VICTIM}, {seat, AR_AGENT}}, ev, 0, FX_ONE, F(5, 10), 0, 0, fl, fl ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
        w.witness(ex);
    }
    Faction& f = w.faction(fid);
    f.legitimacy = fx_max(0, fx_sub(f.legitimacy, F(10, 100)));
    f.cohesion = fx_max(0, fx_sub(f.cohesion, F(10, 100)));
    ++w.faction_gen;
    std::vector<EntityId> court;
    w.each_faction_living(fid, [&](const Person& p) { if (p.id != seat && plot_officer(w, p, fid)) court.push_back(p.id); });
    for (EntityId m : members) {
        if (m == seat || !alive_person(w, m)) continue;
        Person& p = w.person(m);
        w.set_opinion(p, seat, (i16)std::clamp<i32>(w.opinion(p, seat) + 200, -1000, 1000));
    }
    for (EntityId m : court) {
        if (std::find(members.begin(), members.end(), m) != members.end()) continue;
        Person& p = w.person(m);
        w.set_opinion(p, seat, (i16)std::clamp<i32>(w.opinion(p, seat) - 150, -1000, 1000));
    }
    if (org != seat && alive_person(w, org) && alive_person(w, seat)) {
        Person& o = w.person(org);
        o.fame = fx_add(o.fame, F(3, 10));
        w.set_opinion(w.person(seat), org, (i16)std::clamp<i32>(w.opinion(w.person(seat), org) + 400, -1000, 1000));
    }
    for (EntityId m : members) {              // a player who stood in another's plot is thanked by the new crown as an informer would have been by the old
        if (m == seat || m == org || !w.is_player(m) || !alive_person(w, m) || !alive_person(w, seat)) continue;
        const fxl reward = fxl_from_int(plot_reward(w, m, fid));
        Person& o = w.person(m);
        o.fame = fx_add(o.fame, F(3, 10));
        w.faction(fid).treasury -= reward; o.wealth += reward;
        w.set_opinion(w.person(seat), m, (i16)std::clamp<i32>(w.opinion(w.person(seat), m) + 400, -1000, 1000));
    }
    w.witness(ev);
}
} // namespace

// ---- a plot strikes without a player (cloud U, SPEC_LEDGER S04)
constexpr i32 kAcclaimSworn = 4;           // so many sworn, half of the court among them, seat a lord of lesser standing
constexpr i64 kStrikeAge = 60;             // days a plot gathers before its leader dares
bool plot_holds_land(const World& w, const Situation& s) { return plot_has_lands(w, s); }
bool plot_may_strike(const World& w, EntityId fid) {
    if (!plot_realm_ok(w, fid)) return false;
    const Situation* s = open_plot_row(w, w.faction(fid).plot, fid);
    if (!s || !s->event || w.tick - w.event(s->event).tick < kStrikeAge * TICKS_PER_DAY) return false;
    const EntityId lead = s->wanting[0], org = organizer_of(*s);
    if (!alive_person(w, lead) || w.person(lead).liege != fid || w.is_player(lead) || w.is_player(org)) return false;
    int members = 0;                       // a player among them joined it by his own word and knew the risk; the leader's hour is the leader's
    w.each_faction_living(fid, [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.plot == s->id) ++members; });
    return members >= 2;
}
// Whether the leader of a plot a player has joined strikes when the player gives the word: a blow with a tenth of a chance, less for
// the bold, more for the timid (1/20 .. 3/20).
bool leader_dares(const World& w, EntityId actor, EntityId fid, const Situation& s) {
    if (!alive_person(w, s.wanting[0]) || w.person(s.wanting[0]).liege != fid) return false;
    const fx bar = fx_sub(F(10, 100), fx_mul(F(5, 100), FXR(w.person(s.wanting[0]).traits[T_BOLD], 100)));
    return plot_odds(w, actor, fid).strike >= bar;
}
void apply_strike(World& w, const Command& c) {
    const EntityId fid = c.target;
    if (!plot_may_strike(w, fid)) return;
    const EntityId sid = w.faction(fid).plot, lead = w.situation(sid).wanting[0];
    if ((fx)c.a[0] < plot_odds(w, lead, fid).strike) plot_coup(w, c, fid, sid);
    else plot_reveal(w, fid, sid, 0, PRV_CRUSHED, 0, c.seq);
}

fx player_standing(const World& w, EntityId person) { return deed_standing(w, person); }

// Below a great lord's standing one may still take the seat oneself when most of the court has sworn to it: kAcclaimSworn people at least,
// and half or more of the realm's officers, or nobody left who would stand up for the ruler (the strike's odds at 1) (cloud U; politics.model living). The strike's own odds are drawn as ever.
bool acclaimed(const World& w, EntityId actor, EntityId fid) {
    if (!w.P.politics_living) return false;
    const PlotOdds o = plot_odds(w, actor, fid);
    return o.members >= kAcclaimSworn && (o.officers_in * 2 >= o.officers || o.strike >= FX_ONE);
}

// What a player in a revealed plot would suffer, by standing (sentence_plotter's own rule).
PlotFate plot_fate(const World& w, EntityId actor, EntityId fid, bool leads) {
    if (!plot_realm_ok(w, fid)) return PFA_GALLOWS;
    const fx st = deed_standing(w, actor);
    const bool cruel = w.person(w.faction(fid).leader).traits[T_KIND] < -20;
    if (st < fx_from_int(kStandLead) || (cruel && leads && st < fx_from_int(kStandSeatSelf))) return PFA_GALLOWS;
    return st < fx_from_int(kStandSeatSelf) ? PFA_PRISON : PFA_EXILE;
}
// What the ruler's purse pays an informer now, in whole coin (PA_EXPOSE).
i64 plot_reward(const World& w, EntityId actor, EntityId fid) {
    const Faction& f = w.faction(fid);
    return fxl_floor(std::min<fxl>(f.treasury > 0 ? f.treasury / 10 : 0, fxl_from_int(50 * fx_round(deed_standing(w, actor)))));
}

const char* plot_action_token(u8 a) {
    static const char* n[] = {"none", "start", "join", "back", "win_persuade", "win_pay", "strike", "revolt", "expose", "leave", "hear", "served", "ransom", "friend", "escape", "plead", "pardon"};
    return a < PA_COUNT ? n[a] : "unknown";
}
const char* plot_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_action", "bad_realm", "not_sworn", "is_ruler", "standing", "no_plot",
                              "plot_exists", "in_plot", "not_member", "not_organizer", "bad_target", "funds", "unknown_plot",
                              "no_lands", "not_ready", "not_held", "tried"};
    return r < PR_COUNT ? n[r] : "unknown";
}

// A claimant a plot may name: a living adult of the realm, not its ruler and not a player, who holds an office, is
// its heir, a noble or an official, or is of the ruler's blood.
bool plot_claimant_ok(const World& w, EntityId fid, EntityId pid) {
    if (!plot_realm_ok(w, fid) || !alive_person(w, pid) || w.is_player(pid)) return false;
    const Person& n = w.person(pid);
    const Faction& f = w.faction(fid);
    if (n.liege != fid || f.leader == pid || n.role == ROLE_CHILD || (n.flags & PF_CAPTIVE) || w.age_years(n.birth_tick) < 16) return false;
    const Person& r = w.person(f.leader);
    return f.heir == pid || n.office || n.role == ROLE_HEIR || n.role == ROLE_NOBLE || n.role == ROLE_OFFICIAL ||
           n.parent == r.id || r.parent == pid || (n.parent && n.parent == r.parent);
}
// Someone a plotter may try to win over: a living adult sworn to the realm, not its ruler, not a player, in no plot.
bool plot_win_target_ok(const World& w, EntityId fid, EntityId actor, EntityId pid) {
    if (!plot_realm_ok(w, fid) || !alive_person(w, pid) || pid == actor || w.is_player(pid)) return false;
    const Person& n = w.person(pid);
    return n.liege == fid && w.faction(fid).leader != pid && n.role != ROLE_CHILD && !n.plot && !(n.flags & PF_CAPTIVE);
}

PlotOdds plot_odds(const World& w, EntityId actor, EntityId fid) {
    PlotOdds o;
    if (!plot_realm_ok(w, fid) || !alive_person(w, actor)) return o;
    const Faction& f = w.faction(fid);
    const Person& a = w.person(actor);
    const Situation* s = open_plot_row(w, a.plot, fid);
    if (!s) s = open_plot_row(w, f.plot, fid);
    o.standing = deed_standing(w, actor);
    const Person& r = w.person(f.leader);
    i64 ruler_sum = 0;
    w.each_faction_living(fid, [&](const Person& p) {
        if (s && (p.flags & PF_ALIVE) && p.plot == s->id) ++o.members;
        if (p.id == f.leader || !plot_officer(w, p, fid)) return;
        ++o.officers;
        ruler_sum += w.opinion(p, f.leader);
        if (s && p.plot == s->id) ++o.officers_in;
    });
    o.court = FXR(tax_standing(w, fid, actor).mean, 1000);
    if (s) {
        o.plot = s->id; o.leader = s->wanting[0]; o.claimant = s->wanting[1]; o.organizer = organizer_of(*s);
        o.seat = seat_of(w, *s); o.share = share_of_plot(w, *s); o.lands = plot_has_lands(w, *s);
    }
    const fx off_frac = o.officers ? FXR(o.officers_in, o.officers) : 0;
    const fx ruler_court = o.officers ? FXR(ruler_sum / o.officers, 1000) : 0;
    const fx st1 = fx_sub(o.standing, FX_ONE);
    // might: the people the plot holds, the officers in it, the plotter's standing and the court's regard for them.
    o.might = fx_add(fx_add(o.share, off_frac / 2), fx_add(fx_mul(F(15, 100), st1), fx_mul(F(15, 100), o.court)));
    // guard: what holds the ruler up: legitimacy, cohesion, a bold ruler and a court that likes them.
    o.guard = fx_add(fx_add(F(15, 100), fx_mul(F(30, 100), f.legitimacy)), fx_mul(F(30, 100), f.cohesion));
    o.guard = fx_add(o.guard, fx_add(fx_mul(F(1, 10), fx_max(0, FXR(r.traits[T_BOLD], 100))), fx_mul(F(1, 10), ruler_court)));
    o.strike = fx_clamp(fx_add(F(4, 10), fx_sub(o.might, o.guard)), 0, FX_ONE);
    // A rising needs land: the plotters' share of the people against the realm's cohesion.
    fx rv = fx_add(fx_add(F(35, 100), fx_mul(F(12, 10), o.share)), fx_mul(F(1, 10), st1));
    rv = fx_add(fx_sub(rv, fx_mul(F(1, 2), f.cohesion)), fx_mul(F(15, 100), o.court));
    o.revolt = o.lands ? fx_clamp(rv, 0, FX_ONE) : 0;
    return o;
}

PlotApproach plot_approach_odds(const World& w, EntityId actor, EntityId fid, EntityId target, u8 action, i64 amount) {
    PlotApproach q;
    if (!plot_realm_ok(w, fid) || !alive_person(w, actor) || !alive_person(w, target)) return q;
    const Faction& f = w.faction(fid);
    const Person& n = w.person(target);
    const Person& r = w.person(f.leader);
    // (a ruler who reads who would tell him: what they think of him counts once)
    const fx op_p = actor == f.leader ? 0 : FXR(w.opinion(n, actor), 1000), op_r = FXR(w.opinion(n, r.id), 1000);
    const fx st1 = fx_sub(deed_standing(w, actor), FX_ONE);
    auto trf = [&](int t) { return FXR(n.traits[t], 100); };
    fx a = fx_add(F(30, 100), fx_mul(F(15, 100), st1));
    a = fx_add(a, fx_sub(fx_mul(F(5, 10), op_p), fx_mul(F(4, 10), op_r)));
    a = fx_add(a, fx_sub(fx_mul(F(25, 100), trf(T_AMBITIOUS)), fx_mul(F(25, 100), trf(T_LOYAL))));
    a = fx_sub(a, fx_mul(F(2, 10), fx_sub(f.cohesion, F(1, 2))));
    const Person& me = w.person(actor);
    if (const Situation* s = open_plot_row(w, me.plot, fid)) {
        const Rel* lr = w.rel(n, s->wanting[0]);
        if (lr && lr->opinion > 200) a = fx_add(a, F(1, 10));   // a friend of the leader listens
    }
    if (action == PA_WIN_PAY && amount > 0) {
        // A gift weighs against what the person already has; the greedy take it gladly, the honest resent it.
        const i64 own = n.wealth > 0 ? fxl_floor(n.wealth) : 0;
        const i64 coin = std::max<i64>(1, amount / std::max<i32>(1, w.P.tax_cp_per_coin));
        fx g = FXR(coin, coin + 50 + own / 4);
        g = fx_mul(g, fx_add(F(1, 2), fx_mul(F(1, 2), fx_max(0, trf(T_GREEDY)))));
        a = fx_add(a, fx_sub(g, fx_mul(F(2, 10), fx_max(0, trf(T_HONEST)))));
    }
    if (action == PA_BACK) a = fx_add(a, fx_mul(F(3, 10), trf(T_AMBITIOUS)));   // a claimant is offered the seat
    q.kin = ruler_kin(w, n, r);
    q.accept = q.kin ? 0 : fx_clamp(a, 0, FX_ONE);
    fx t = fx_add(F(5, 100), fx_add(fx_mul(F(4, 10), trf(T_LOYAL)), fx_mul(F(4, 10), op_r)));
    q.tell = q.kin ? FX_ONE : fx_clamp(fx_sub(t, fx_mul(F(4, 10), op_p)), 0, FX_ONE);
    return q;
}

// ---- a sentenced plotter's ways out (cloud U; the walked world's cell and border)
constexpr i32 kFriendSpeaks = 200, kFriendsAsked = 3;
constexpr i64 kRansomCp = 150, kPardonCp = 500;        // a standing point
PlotDoom plot_doom(const World& w, EntityId pid) {
    PlotDoom d;
    const Person* p = w.find_person(pid);
    if (!p || !(p->flags & PF_ALIVE) || !(p->flags & (PF_CAPTIVE | PF_OUTLAW)) || !w.is_player(pid)) return d;
    for (size_t i = w.situations.size(); i-- > 0;) {
        const Situation& s = w.situations[i];
        if (s.kind != SK_PLOT || s.state == SS_OPEN || !s.close_event) continue;
        const int slot = s.subjects[1] == pid ? 1 : (s.subjects[2] == pid ? 2 : 0);
        if (!slot) continue;
        const Event& e = w.event(s.close_event);
        d.kind = e.kind == EK_EXILE ? PS_EXILE : (e.subkind == PS_GALLOWS ? PS_GALLOWS : PS_PRISON);
        d.row = s.id; d.slot = slot; d.realm = s.subjects[0]; d.by = e.actors[1].id; d.since = e.tick; d.due = s.due;
        break;
    }
    if (!d.kind) return d;
    const u32 bits = w.situation(d.row).flags >> ((d.slot - 1) * 8);
    d.tried_escape = bits & SITF_TRIED; d.tried_plea = bits & (SITF_TRIED << 1); d.friends = (i32)((bits / (SITF_TRIED << 2)) & 3);
    const fx st = deed_standing(w, pid), st1 = fx_sub(st, FX_ONE);
    d.ransom = fx_floor(fx_mul(fx_from_int((i32)kRansomCp), st)); d.pardon = fx_floor(fx_mul(fx_from_int((i32)kPardonCp), st));
    const EntityId ruler = w.faction(d.realm).leader;
    d.escape = fx_clamp(fx_add(d.kind == PS_GALLOWS ? F(30, 100) : F(40, 100), fx_mul(F(10, 100), st1)), 0, FX_ONE);
    if (ruler && w.person_exists(ruler)) {
        const Person& r = w.person(ruler);
        d.plea = fx_clamp(fx_add(fx_add(F(45, 100), fx_mul(F(35, 100), FXR(r.traits[T_KIND], 100))), fx_add(fx_mul(F(30, 100), FXR(w.opinion(r, pid), 1000)), fx_mul(F(10, 100), st1))), F(5, 100), F(95, 100));
    }
    return d;
}
// The chance that `who`, who thinks well of the prisoner, is heard: what the ruler thinks of them, how much they care, and less at the rope. 0: they do not speak.
fx friend_heard(const World& w, EntityId pid, EntityId who) {
    const PlotDoom d = plot_doom(w, pid);
    if (d.kind != PS_PRISON && d.kind != PS_GALLOWS) return 0;
    const EntityId ruler = w.faction(d.realm).leader;
    if (!alive_person(w, who) || who == pid || who == ruler || w.is_player(who) || !ruler || !w.person_exists(ruler)) return 0;
    const Person& n = w.person(who);
    if (n.liege != d.realm || n.role == ROLE_CHILD || (n.flags & PF_CAPTIVE) || w.opinion(n, pid) < kFriendSpeaks) return 0;
    fx a = fx_add(F(40, 100), fx_mul(F(40, 100), FXR(w.opinion(w.person(ruler), who), 1000)));
    a = fx_add(a, fx_mul(F(30, 100), FXR(w.opinion(n, pid), 1000)));
    if (d.kind == PS_GALLOWS) a = fx_sub(a, F(15, 100));
    return fx_clamp(a, F(5, 100), F(95, 100));
}
static PlotReject sentence_check(const World& w, EntityId actor, u8 action, EntityId target, i64 amount) {
    const Person* p = w.find_person(actor);
    if (!p || !(p->flags & PF_ALIVE) || !w.is_player(actor)) return PR_NO_ACTOR;
    const PlotDoom d = plot_doom(w, actor);
    const bool held = d.kind == PS_PRISON || d.kind == PS_GALLOWS;
    switch (action) {
    case PA_SERVED: return d.kind == PS_PRISON && w.tick - d.since >= TICKS_PER_DAY ? PR_OK : PR_NOT_HELD;
    case PA_RANSOM: return d.kind != PS_PRISON ? PR_NOT_HELD : (amount >= d.ransom ? PR_OK : PR_FUNDS);
    case PA_PARDON: return d.kind != PS_EXILE ? PR_NOT_HELD : (amount >= d.pardon ? PR_OK : PR_FUNDS);
    case PA_ESCAPE: return !held ? PR_NOT_HELD : (d.tried_escape ? PR_TRIED : PR_OK);
    case PA_PLEAD: return d.kind != PS_GALLOWS ? PR_NOT_HELD : (d.tried_plea ? PR_TRIED : PR_OK);
    case PA_FRIEND: return !held ? PR_NOT_HELD : (d.friends >= kFriendsAsked ? PR_TRIED : (friend_heard(w, actor, target) > 0 ? PR_OK : PR_BAD_TARGET));
    default: return PR_BAD_ACTION;
    }
}
static bool sentence_act(u8 a) { return a == PA_SERVED || (a >= PA_RANSOM && a <= PA_PARDON); }
// Free of it: out of the cell, or back over the border and sworn as before.
static void set_free(World& w, const PlotDoom& d, EntityId pid) {
    Situation& s = w.situation(d.row);
    const EventId verdict = s.close_event;
    s.subjects[d.slot] = 0;
    if (!s.subjects[1] && !s.subjects[2]) s.due = -1;
    const bool stands = d.realm && (w.faction(d.realm).flags & FF_ALIVE);
    {
        Person& p = w.person(pid);
        if (d.kind == PS_EXILE) { p.flags &= ~PF_OUTLAW; if (stands && !p.liege) w.set_person_liege(p, d.realm); }
        else p.flags &= ~PF_CAPTIVE;
    }
    const EntityId ruler = stands ? w.faction(d.realm).leader : 0;
    const EntityId place = stands ? w.faction(d.realm).capital : w.person(pid).residence;
    w.emit(EK_PARDON, place, {{pid, AR_BENEFICIARY}, {ruler, AR_AGENT}}, verdict, 0, FX_ONE, F(3, 10), 0, 0, EF_PLAYER, EO_PLAYER);
}
static void apply_sentence(World& w, const Command& c, u8 action, RngCursor& rng) {
    const EntityId me = c.issuer;
    const PlotDoom d = plot_doom(w, me);
    Situation& s = w.situation(d.row);
    const int sh = (d.slot - 1) * 8;
    switch (action) {
    case PA_SERVED: set_free(w, d, me); return;
    case PA_RANSOM: case PA_PARDON:
        if (d.realm && (w.faction(d.realm).flags & FF_ALIVE)) w.faction(d.realm).treasury += fxl_from_int(c.a[2]) / std::max<i32>(1, w.P.tax_cp_per_coin);
        set_free(w, d, me);
        return;
    case PA_FRIEND: {
        const EntityId who = (EntityId)c.a[1];
        const fx odds = friend_heard(w, me, who);
        s.flags += (SITF_TRIED << 2) << sh;
        const bool heard = rng.unit() < odds;
        Person& n = w.person(who);
        w.set_opinion(n, me, (i16)std::clamp<i32>(w.opinion(n, me) - (heard ? 50 : 150), -1000, 1000));      // a favour spent
        if (heard) set_free(w, d, me);
        return;
    }
    case PA_ESCAPE:
        s.flags |= SITF_TRIED << sh;
        if (rng.unit() < d.escape) { banish(w, d.realm, &s, d.slot, me, s.close_event); return; }
        { Person& p = w.person(me); p.infamy = fx_min(FX_ONE, fx_add(p.infamy, F(1, 10))); p.wealth /= 2; }
        if (d.kind == PS_GALLOWS) s.due = w.tick;             // they do not wait for the day
        return;
    case PA_PLEAD: {
        s.flags |= (SITF_TRIED << 1) << sh;
        { Person& p = w.person(me); if (p.wealth > 0) w.faction(d.realm).treasury += p.wealth; p.wealth = 0; }
        if (rng.unit() >= d.plea) return;
        const Tick until = w.tick + (Tick)kPrisonDays * TICKS_PER_DAY;
        const EventId ev = w.emit(EK_VERDICT, w.faction(d.realm).capital, {{me, AR_VICTIM}, {w.faction(d.realm).leader, AR_AGENT}, {d.realm, AR_TARGET}}, s.close_event, 0,
                                  FX_ONE, F(5, 10), (i64)until, 0, EF_PLAYER, EO_PLAYER);
        w.events.back().subkind = PS_PRISON;
        s.due = until; s.close_event = ev;
        w.witness(ev);
        return;
    }
    default: return;
    }
}

PlotReject plot_check(const World& w, EntityId actor, EntityId fid, u8 action, EntityId target, i64 amount) {
    const Person* p = w.find_person(actor);
    if (sentence_act(action)) return sentence_check(w, actor, action, target, amount);
    if (!p || !(p->flags & PF_ALIVE) || (p->flags & PF_CAPTIVE) || !w.is_player(actor)) return PR_NO_ACTOR;
    if (action == PA_NONE || action >= PA_COUNT) return PR_BAD_ACTION;
    if (!plot_realm_ok(w, fid)) return PR_BAD_REALM;
    if (p->liege != fid) return PR_NOT_SWORN;
    const Faction& f = w.faction(fid);
    if (f.leader == actor) {                       // a ruler does not plot against himself; warned of a plot, he may take its people
        if (action != PA_HEAR && action != PA_EXPOSE) return PR_IS_RULER;
        return open_plot_row(w, f.plot, fid) ? PR_OK : PR_NO_PLOT;
    }
    const fx st = deed_standing(w, actor);
    const bool lead = st >= fx_from_int(kStandLead);
    const Situation* mine = open_plot_row(w, p->plot, fid);
    const Situation* realm = open_plot_row(w, f.plot, fid);
    switch (action) {
    case PA_START:
        if (mine) return PR_IN_PLOT;
        if (realm) return PR_PLOT_EXISTS;
        return lead ? PR_OK : PR_STANDING;
    case PA_JOIN:
        if (mine) return PR_IN_PLOT;
        if (!realm) return PR_NO_PLOT;
        return plot_known(w, *p, *realm, st) ? PR_OK : PR_UNKNOWN_PLOT;
    case PA_BACK:
        if (!plot_claimant_ok(w, fid, target)) return PR_BAD_TARGET;
        if (!lead) return PR_STANDING;
        if (mine) {
            if (organizer_of(*mine) != actor) return PR_NOT_ORGANIZER;
            return mine->wanting[1] == target || mine->wanting[0] == target ? PR_BAD_TARGET : PR_OK;
        }
        if (realm) {
            if (realm->wanting[0] != target) return PR_PLOT_EXISTS;
            if (realm->wanting[2] && realm->wanting[2] != actor) return PR_PLOT_EXISTS;   // another already organises it
            return plot_known(w, *p, *realm, st) ? PR_OK : PR_UNKNOWN_PLOT;
        }
        return PR_OK;
    case PA_WIN_PERSUADE: case PA_WIN_PAY:
        if (!mine) return PR_NOT_MEMBER;
        if (!plot_win_target_ok(w, fid, actor, target)) return PR_BAD_TARGET;
        // The gift is copper pennies from the slot's purse (as OP_P_TAX, §20.10: the GDScript purse pays and is
        // checked there; PR_FUNDS is the desk's refusal when it cannot). Chronicle bounds the amount only.
        if (action == PA_WIN_PAY && (amount <= 0 || amount > 100000000)) return PR_BAD_TARGET;
        return PR_OK;
    case PA_STRIKE: case PA_REVOLT:
        if (!mine) return PR_NOT_MEMBER;
        if (organizer_of(*mine) != actor) {        // politics.model living: one of the plot gives the word, its own leader strikes (or not yet)
            if (action != PA_STRIKE || !w.P.politics_living || w.is_player(organizer_of(*mine))) return PR_NOT_ORGANIZER;
            return leader_dares(w, actor, fid, *mine) ? PR_OK : PR_NOT_READY;
        }
        if (!lead) return PR_STANDING;
        if (action == PA_STRIKE && seat_of(w, *mine) == actor && st < fx_from_int(kStandSeatSelf) && !acclaimed(w, actor, fid)) return PR_STANDING;
        if (action == PA_REVOLT && !plot_has_lands(w, *mine)) return PR_NO_LANDS;
        return PR_OK;
    case PA_EXPOSE:
        if (!realm) return PR_NO_PLOT;
        if (realm->wanting[0] == actor || organizer_of(*realm) == actor) return PR_BAD_ACTION;   // one does not inform on oneself
        return plot_known(w, *p, *realm, st) ? PR_OK : PR_UNKNOWN_PLOT;
    case PA_LEAVE:
        return mine ? PR_OK : PR_NOT_MEMBER;
    case PA_HEAR:
        if (mine) return PR_IN_PLOT;
        return realm ? PR_OK : PR_NO_PLOT;
    default: return PR_BAD_ACTION;
    }
}

// OP_P_PLOT (P0, a PlayerCommand): target = the realm, a0 = PlotAction, a1 = the person acted on, a2 = the gift in
// copper pennies (win_pay; the slot's purse paid it, as OP_P_TAX). Rejections push {tick, slot, seq, 400 + PlotReject}.
void apply_player_plot(World& w, const Command& c) {
    if (c.op != OP_P_PLOT) return;
    const EntityId fid = c.target, target = (EntityId)c.a[1];
    const u8 action = (c.a[0] > 0 && c.a[0] < PA_COUNT) ? (u8)c.a[0] : (u8)PA_NONE;
    const PlotReject why = plot_check(w, c.issuer, fid, action, target, c.a[2]);
    if (why != PR_OK) { plot_diag(w, c, why); return; }
    const EntityId me = c.issuer;
    // One keyed draw stream per act: the player, the tick and the command's sequence number (POL_Plot).
    RngCursor rng(w.R, me, Stream::POL_Plot, ((u64)w.tick << 20) ^ (u64)c.seq ^ ((u64)action << 56));
    if (sentence_act(action)) { apply_sentence(w, c, action, rng); return; }
    // A person asked to join (a claimant offered the seat, a notable persuaded or paid): yes, no, or no and tell.
    auto approach = [&](EntityId sid, EntityId who, u8 act) {
        const PlotApproach q = plot_approach_odds(w, me, fid, who, act, c.a[2]);
        const bool yes = rng.unit() < q.accept;
        const bool tells = !yes && rng.unit() < q.tell;
        const u16 dk = act == PA_WIN_PAY ? (u16)DK_BRIBE : (u16)DK_RECRUIT;
        const EntityId place = valid_settlement_id(w, w.person(who).residence) ? w.person(who).residence : w.person(me).location;
        EventId dv = w.emit(EK_DEED, place, {{me, AR_AGENT}, {who, AR_TARGET}}, w.situation(sid).event, 0, FX_ONE, F(2, 10),
                            yes ? 1 : (tells ? 2 : 0), act == PA_WIN_PAY ? c.a[2] : 0, EF_DEED | EF_SECRET | EF_PLAYER, EO_PLAYER);
        w.events.back().deed_kind = dk;
        w.learn(w.person(me), w.event(dv), 0, 200);
        w.learn(w.person(who), w.event(dv), 0, 200);
        if (yes) {
            Person& n = w.person(who);
            if (act == PA_WIN_PAY) n.wealth += fxl_from_int(c.a[2]) / std::max<i32>(1, w.P.tax_cp_per_coin);   // cp -> coin
            n.plot = sid;
            w.set_opinion(n, me, (i16)std::clamp<i32>(w.opinion(n, me) + 100, -1000, 1000));
            if (act == PA_BACK) w.situation(sid).wanting[1] = who;
            EventId jv = w.emit(EK_PLOT_JOINED, n.residence, {{who, AR_AGENT}, {w.situation(sid).wanting[0], AR_BENEFICIARY}, {me, AR_INSTRUMENT}},
                                w.situation(sid).event, dv, FX_ONE, F(1, 10), 0, 0, EF_SECRET | EF_PLAYER, EO_PLAYER);
            w.events.back().subkind = act;
            w.learn(w.person(me), w.event(jv), 0, 200);
            return;
        }
        Person& n = w.person(who);
        w.set_opinion(n, me, (i16)std::clamp<i32>(w.opinion(n, me) - (act == PA_WIN_PAY ? 150 : 100), -1000, 1000));
        if (tells) plot_reveal(w, fid, sid, who, PRV_BETRAYED, dv, c.seq);
    };
    Person& p = w.person(me);
    switch (action) {
    case PA_START:
        plot_open(w, me, fid, PA_START, 0);
        return;
    case PA_JOIN: {
        const EntityId sid = w.faction(fid).plot;
        p.plot = sid;
        const Situation& s = w.situation(sid);
        EventId jv = w.emit(EK_PLOT_JOINED, p.residence, {{me, AR_AGENT}, {s.wanting[0], AR_BENEFICIARY}}, s.event, 0, FX_ONE, F(1, 10),
                            0, 0, EF_SECRET | EF_PLAYER, EO_PLAYER);
        w.events.back().subkind = PA_JOIN;
        w.learn(w.person(me), w.event(s.event), 0, 220);
        w.learn(w.person(me), w.event(jv), 0, 200);
        if (alive_person(w, s.wanting[0])) w.learn(w.person(s.wanting[0]), w.event(jv), 0, 200);
        return;
    }
    case PA_BACK: {
        const Situation* mine = open_plot_row(w, p.plot, fid);
        if (!mine && w.faction(fid).plot) {                          // the claimant already leads the realm's plot
            const EntityId sid = w.faction(fid).plot;
            Situation& s = w.situation(sid);
            p.plot = sid; s.wanting[1] = target; s.wanting[2] = me;
            EventId jv = w.emit(EK_PLOT_JOINED, p.residence, {{me, AR_AGENT}, {target, AR_BENEFICIARY}}, s.event, 0, FX_ONE, F(1, 10),
                                0, 0, EF_SECRET | EF_PLAYER, EO_PLAYER);
            w.events.back().subkind = PA_BACK;
            w.learn(w.person(me), w.event(s.event), 0, 220);
            w.learn(w.person(me), w.event(jv), 0, 200);
            w.learn(w.person(target), w.event(jv), 0, 200);
            return;
        }
        const EntityId sid = mine ? mine->id : plot_open(w, me, fid, PA_BACK, target);
        approach(sid, target, PA_BACK);
        return;
    }
    case PA_WIN_PERSUADE: case PA_WIN_PAY:
        approach(p.plot, target, action);
        return;
    case PA_STRIKE: case PA_REVOLT: {
        const EntityId sid = p.plot;
        const PlotOdds o = plot_odds(w, me, fid);
        const fx odds = action == PA_STRIKE ? o.strike : o.revolt;
        if (rng.unit() < odds) {
            if (action == PA_STRIKE) { plot_coup(w, c, fid, sid); return; }
            const EventId pe = w.situation(sid).event;
            Command rc{w.situation(sid).wanting[0], c.seq, OP_DECLARE_REVOLT, 0, sid, {0, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(w, rc, nullptr);
            for (size_t i = w.events.size(); i-- > 0 && w.events.size() - i < 64;) {   // mark the rising the player called
                Event& e = w.events[i];
                if (e.kind == EK_REVOLT && e.causes[0] == pe) { e.flags |= EF_PLAYER; e.actors[3] = Actor{me, AR_AGENT}; w.witness(e.id); break; }
            }
            return;
        }
        plot_reveal(w, fid, sid, me, PRV_CRUSHED, 0, c.seq);   // the blow fails: the plot is crushed and its people judged
        return;
    }
    case PA_EXPOSE: {
        // The informer leaves the plot first and is spared; the ruler rewards them (opinion, the court's regard,
        // fame, and a purse from the treasury by standing).
        const EntityId sid = w.faction(fid).plot;
        const fx st = deed_standing(w, me);
        p.plot = 0;
        const EntityId ruler = w.faction(fid).leader;
        if (ruler == me) {                                           // his own word on their fate: a2 = 1 the gallows, else exile
            Command rc{fid, c.seq, OP_REVEAL_PLOT, 0, sid, {c.a[2] == 1 ? 1 : 0, (i64)me, (i64)PRV_RULER, 0}, 0, 0, 0, 0};
            apply_command(w, rc, nullptr);
            return;
        }
        std::vector<EntityId> sold;
        w.each_faction_living(fid, [&](const Person& o) { if ((o.flags & PF_ALIVE) && o.plot == sid) sold.push_back(o.id); });
        plot_reveal(w, fid, sid, me, PRV_INFORMER, 0, c.seq);
        for (EntityId o : sold) if (alive_person(w, o)) w.set_opinion(w.person(o), me, (i16)std::max<i32>(-1000, w.opinion(w.person(o), me) - 400));   // those he sold do not forget
        if (!alive_person(w, me)) return;
        Person& q = w.person(me);
        q.fame = fx_add(q.fame, F(2, 10));
        Faction& f = w.faction(fid);
        const fxl reward = std::min<fxl>(f.treasury > 0 ? f.treasury / 10 : 0, fxl_from_int(50 * fx_round(st)));
        if (reward > 0) { f.treasury -= reward; q.wealth += reward; }
        if (alive_person(w, ruler)) w.set_opinion(w.person(ruler), me, (i16)std::clamp<i32>(w.opinion(w.person(ruler), me) + 300, -1000, 1000));
        w.each_faction_living(fid, [&](Person& o) {
            if (o.id == me || o.id == ruler || !plot_officer(w, o, fid)) return;
            w.set_opinion(o, me, (i16)std::clamp<i32>(w.opinion(o, me) + 100, -1000, 1000));
        });
        return;
    }
    case PA_HEAR: {                                              // no event: a word in the ear is nobody else's news
        const EntityId lead = w.situation(w.faction(fid).plot).wanting[0];
        if (lead != me && !w.rel(p, lead)) w.set_opinion(p, lead, 20);
        return;
    }
    case PA_LEAVE: {
        const EntityId sid = p.plot;
        Situation& s = w.situation(sid);
        if (s.wanting[0] == me) {
            w.emit(EK_PLOT_ABANDONED, p.residence, {{me, AR_AGENT}}, s.event, 0, FX_ONE, F(2, 10), 0, 0, EF_SECRET | EF_PLAYER, EO_PLAYER);
            plot_end(w, sid);
            return;
        }
        if (s.wanting[2] == me) { s.wanting[2] = 0; s.wanting[1] = 0; }
        p.plot = 0;
        return;
    }
    default: return;
    }
}

bool plot_reveal_players(World& w, EntityId fid, EntityId sid, EventId reveal, const std::vector<EntityId>& members, EntityId leader) {
    if (w.slots.empty()) return false;
    bool lead_player = false;
    for (EntityId m : members) {
        if (!w.is_player(m) || !alive_person(w, m)) continue;
        if (m == leader) lead_player = true;
        sentence_plotter(w, fid, sid, m, reveal, m == leader);
    }
    return lead_player;
}

// The plot in a player's realm whose leader has died or serves another crown: the most ambitious of its people takes it up, or, when
// nobody is left, it is over. Only where a player is sworn, so no history without one moves.
static void pass_on_plot(World& w, EntityId fid) {
    if (!plot_realm_ok(w, fid) || !w.P.politics_living) return;
    const EntityId sid = w.faction(fid).plot;
    const Situation* s = open_plot_row(w, sid, fid);
    if (!s || (alive_person(w, s->wanting[0]) && w.person(s->wanting[0]).liege == fid)) return;
    EntityId next = 0;
    w.each_faction_living(fid, [&](const Person& p) {
        if ((p.flags & PF_ALIVE) && p.plot == sid && !(p.flags & PF_PLAYER) && (!next || p.traits[T_AMBITIOUS] > w.person(next).traits[T_AMBITIOUS])) next = p.id;
    });
    if (next) w.situation(sid).wanting[0] = next;
    else plot_end(w, sid);
}
void release_plot_prisoners(World& w, Tick t) {
    for (size_t k = 0; k < w.slots.size(); ++k)
        if (alive_person(w, w.slots[k].person)) pass_on_plot(w, w.person(w.slots[k].person).liege);
    for (size_t k = 0; k < w.slots.size(); ++k) {
        const EntityId pid = w.slots[k].person;
        const PlotDoom d = plot_doom(w, pid);
        if (!d.kind) continue;
        const Faction& f = w.faction(d.realm);
        const bool new_ruler = !(f.flags & FF_ALIVE) || f.leader != d.by;      // whom the old crown sentenced the new one lets go
        if (d.due > t && !new_ruler) continue;
        if (d.kind == PS_GALLOWS && !new_ruler) hang(w, d.realm, pid, w.situation(d.row).close_event);
        else set_free(w, d, pid);
    }
}
// ---------------------------------------------------------------- a ruler's war (cloud U, AUDIT_2 #1)
// A war a decree began (DIR_DECLARE_WAR) must come to something within a day or two of play, cost the realm while it
// lasts, and end with a price. Every rule below touches only realms in such a war (a directive in World::directives),
// so a world without directives (every golden, every AI-only run) is unchanged. No draw anywhere: the order of events
// decides, so replay and save/load stay exact.
namespace {
// Tunable (politics.war_*, staged knobs, World::Params): upkeep a man a day, the days a second war must be fed, the days
// before an even war may end plainly, the hour the hosts march (after the inn's 07:00), the tribute's share of the
// payer's treasury per point of score (up to 3), how many neighbours answer a declaration and what makes them afraid.
constexpr i64 kTributeMin = 50;
constexpr fx kTermsLiftTribute = FXR(5, 100), kTermsLiftTown = FXR(8, 100), kTermsLossTown = FXR(10, 100);
constexpr fx kRecallLoss = FXR(3, 100), kDictatedLoss = FXR(15, 100);
constexpr i32 kFriendOpinion = 300;        // a ruler who thinks this well of the declaring crown stays at home (-1000..1000)

const War* war_between(const World& w, EntityId a, EntityId b) {
    if (!faction_alive_u(w, a)) return nullptr;
    for (const War& x : w.faction(a).wars) if (x.other == b) return &x;
    return nullptr;
}
i64 tribute_of(const World& w, fxl treasury, i32 score) {
    const i64 t = fxl_floor(treasury);
    if (t <= 0) return 0;
    const i64 amt = fxl_floor(fxl_mul(fxl_from_int(t * std::min<i32>(std::max<i32>(score, 1), 3)), w.P.war_tribute));
    return std::min<i64>(t, std::max<i64>(amt, kTributeMin));
}
// The town the loser gives up: its own town nearest to the winner's capital, never its own capital.
EntityId cede_town(const World& w, EntityId loser, EntityId winner) {
    const Faction& f = w.faction(loser);
    const Faction& e = w.faction(winner);
    if (!valid_settlement_id(w, e.capital)) return 0;
    const Settlement& ec = w.settlement(e.capital);
    EntityId best = 0; i64 bd = -1;
    for (EntityId sid : f.settlements) {
        if (sid == f.capital) continue;
        const Settlement& s = w.settlement(sid);
        const i64 dx = (i64)s.x - ec.x, dz = (i64)s.z - ec.z, d2 = dx * dx + dz * dz;
        if (bd < 0 || d2 < bd || (d2 == bd && sid < best)) { bd = d2; best = sid; }
    }
    return best;
}
} // namespace

// The fewest hands a declared war calls out: 40, or politics.war_levy_floor_share of the realm's people up to
// kLevyFloorMost (townsfolk with bills, not a trained host: a great realm's own levy is larger).
static constexpr i64 kLevyFloorLeast = 40, kLevyFloorMost = 120;
static i64 war_levy_floor(const World& w, u32 people) {
    return std::clamp<i64>(fxl_floor(fxl_mul(fxl_from_int(people), w.P.war_floor)), kLevyFloorLeast, kLevyFloorMost);
}

static i64 plain_levy(const World& w, EntityId fid) {
    const fx levy = fx_add(F(6, 10), fx_mul(F(4, 10), w.faction(fid).cohesion));
    return fxl_floor(fxl_mul(fxl_from_int(w.realm_population(fid) * 25 / 1000), levy));
}

i64 war_levy_estimate(const World& w, EntityId fid, bool defend) {
    if (!faction_alive_u(w, fid)) return 0;
    const Faction& f = w.faction(fid);
    if (party_alive_u(w, f.army)) return 0;
    const u32 pop = w.realm_population(fid);
    i64 troops = plain_levy(w, fid);
    const i64 afford = fxl_floor(f.treasury) / 2;
    if (troops > afford && !defend) troops = afford;            // a realm attacked calls out every hand, paid or not
    const i64 least = war_levy_floor(w, pop);
    if (troops < least) troops = least;                         // the townsfolk are called out, paid or not
    return troops;
}

i64 war_upkeep_day(const World& w, EntityId fid) {
    if (!faction_alive_u(w, fid)) return 0;
    const Faction& f = w.faction(fid);
    return party_alive_u(w, f.army) ? fxl_floor(fxl_mul(fxl_from_int(w.party(f.army).troops), w.P.war_upkeep)) : 0;
}

i64 war_feed_need(const World& w, EntityId fid) {
    if (!faction_alive_u(w, fid) || w.faction(fid).wars.empty()) return 0;
    const i64 men = (party_alive_u(w, w.faction(fid).army) ? (i64)w.party(w.faction(fid).army).troops : 0) + war_levy_estimate(w, fid);
    return fxl_floor(fxl_mul(fxl_from_int(men * w.P.war_feed_days * (i64)(w.faction(fid).wars.size() + 1)), w.P.war_upkeep));
}

i32 war_score(const World& w, EntityId a, EntityId b, i32* won, i32* lost, i32* took, i32* gave) {
    i32 nw = 0, nl = 0, nt = 0, ng = 0;
    if (const War* war = war_between(w, a, b)) {
        for (size_t i = w.events.size(); i-- > 0;) {
            const Event& e = w.events[i];
            if (e.tick < war->since) break;
            if (e.kind != EK_BATTLE && e.kind != EK_SETTLEMENT_CAPTURED) continue;
            const EntityId x = e.actors[0].id, y = e.actors[1].id;
            if (x == a && y == b) { if (e.kind == EK_BATTLE) ++nw; else ++nt; }
            else if (x == b && y == a) { if (e.kind == EK_BATTLE) ++nl; else ++ng; }
        }
    }
    if (won) *won = nw;
    if (lost) *lost = nl;
    if (took) *took = nt;
    if (gave) *gave = ng;
    return nw - nl + 2 * (nt - ng);
}

bool directive_war(const World& w, EntityId a, EntityId b) {
    if (w.directives.empty() || !w.at_war(a, b)) return false;
    for (const Directive& d : w.directives) {
        if (d.kind != DIR_DECLARE_WAR) continue;
        const EntityId t = directive_enemy(w, d);
        if ((d.faction == a && t == b) || (d.faction == b && t == a)) return true;
    }
    return false;
}

WarTerms terms_check(const World& w, EntityId fid, u8 kind, EntityId enemy_town) {
    WarTerms r;
    const EntityId enemy = directive_war_target(w, enemy_town);
    if (!enemy || enemy == fid || !faction_alive_u(w, fid)) { r.why = DR_BAD_SETTLEMENT; return r; }
    const War* war = war_between(w, fid, enemy);
    if (!war) { r.why = DR_AT_PEACE; return r; }
    const Faction& f = w.faction(fid);
    const Faction& e = w.faction(enemy);
    const i32 sc = war_score(w, fid, enemy);
    switch (kind) {
    case DIR_TERMS_WHITE:
        if (sc < 0 || (sc == 0 && w.tick - war->since < w.P.war_white_days * TICKS_PER_DAY)) r.why = DR_TERMS;
        break;
    case DIR_TERMS_TAKE_TRIBUTE:
        r.amount = sc >= 1 ? tribute_of(w, e.treasury, sc) : 0;
        if (r.amount <= 0) r.why = DR_TERMS;
        break;
    case DIR_TERMS_PAY_TRIBUTE:
        r.amount = sc <= -1 ? tribute_of(w, f.treasury, -sc) : 0;
        if (r.amount <= 0) r.why = sc <= -1 ? DR_TREASURY : DR_TERMS;
        break;
    case DIR_TERMS_TAKE_TOWN:
        if (sc < 2) { r.why = DR_TERMS; break; }
        if (!valid_settlement_id(w, enemy_town) || w.settlement(enemy_town).owner != enemy || enemy_town == e.capital) r.why = DR_BAD_SETTLEMENT;
        else r.town = enemy_town;
        break;
    case DIR_TERMS_CEDE_TOWN:
        r.town = sc <= -2 ? cede_town(w, fid, enemy) : 0;
        if (!r.town) r.why = DR_TERMS;
        break;
    case DIR_RECALL_WAR: {                                          // the heralds called back before the hosts march
        r.why = DR_TERMS;
        i32 nw = 0, nl = 0;
        war_score(w, fid, enemy, &nw, &nl);
        for (const Directive& d : w.directives)
            if (d.faction == fid && d.kind == DIR_DECLARE_WAR && directive_enemy(w, d) == enemy && nw + nl == 0 &&
                w.tick < war_march_tick(w, d.since)) r.why = DR_OK;
        break;
    }
    default: r.why = DR_BAD_KIND;
    }
    return r;
}

namespace {
void apply_terms(World& w, const Command& c, u8 kind, EntityId fid, EntityId town) {
    const WarTerms t = terms_check(w, fid, kind, town);
    if (t.why != DR_OK) return;                                    // directive_check already refused it
    const EntityId enemy = directive_war_target(w, town);
    const War* war = war_between(w, fid, enemy);
    const EventId war_cause = war ? war->cause : 0;
    Faction& f = w.faction(fid);
    Faction& e = w.faction(enemy);
    const u16 fl = w.is_player(c.issuer) ? (u16)EF_PLAYER : (u16)0;
    const EntityId place = t.town ? t.town : f.capital;
    EventId ev = w.emit(EK_POLICY_ENACTED, place, {{c.issuer, AR_AGENT}, {fid, AR_BENEFICIARY}, {enemy, AR_TARGET}},
                        war_cause, 0, FX_ONE, F(8, 10), (i64)kind, t.amount, fl, fl ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = kind;
    auto lift = [](Faction& x, fx d) { x.legitimacy = fx_clamp(fx_add(x.legitimacy, d), 0, FX_ONE); };
    switch (kind) {
    case DIR_TERMS_TAKE_TRIBUTE:
        e.treasury -= fxl_from_int(t.amount); f.treasury += fxl_from_int(t.amount);
        lift(f, kTermsLiftTribute); lift(e, -kTermsLiftTribute);
        break;
    case DIR_TERMS_PAY_TRIBUTE:
        f.treasury -= fxl_from_int(t.amount); e.treasury += fxl_from_int(t.amount);
        lift(f, -kTermsLiftTribute); lift(e, kTermsLiftTribute);
        break;
    case DIR_TERMS_TAKE_TOWN:
        w.set_settlement_owner(t.town, fid, ev);
        lift(w.faction(fid), kTermsLiftTown); lift(w.faction(enemy), -kTermsLiftTown);
        break;
    case DIR_TERMS_CEDE_TOWN:
        w.set_settlement_owner(t.town, enemy, ev);
        lift(w.faction(fid), -kTermsLossTown); lift(w.faction(enemy), kTermsLiftTown);
        break;
    case DIR_RECALL_WAR: lift(f, -kRecallLoss); break;
    default: break;
    }
    w.witness(ev);
    if (alive_person(w, c.issuer)) w.learn(w.person(c.issuer), w.event(ev), 0, 200);
    for (auto& s : w.settlements)                                  // the siege lines between the two are struck
        if (s.besieger && id_index(s.besieger) < w.parties.size()) {
            const EntityId o = w.party(s.besieger).owner;
            if ((o == fid && s.owner == enemy) || (o == enemy && s.owner == fid)) { siege_lifted(w, s.id, SE_PEACE); s.siege_progress = 0; }
        }
    Command pc{fid, c.seq, OP_MAKE_PEACE, 0, enemy, {(i64)ev, 0, 0, 0}, war_cause, 0, 0, 0};
    apply_command(w, pc, nullptr);
    ++w.faction_gen;
}
} // namespace

bool war_host_holds(const World& w, const Party& a) {
    if (w.directives.empty() || !faction_alive_u(w, a.owner)) return false;
    bool decree = false;
    for (const War& x : w.faction(a.owner).wars) if (directive_war(w, a.owner, x.other)) { decree = true; break; }
    if (!decree) return false;
    return w.tick < war_march_tick(w, a.created);
}

// "The next morning" (SIM_CONTRACT, the knob's own words): declared at half past six, the hosts marched at eight, and who wished to call
// his heralds back had 44 minutes after the envoys' card (SK, 1 January). The morning he declares it in is no next morning.
constexpr Tick kWarNotice = 6 * TICKS_PER_HOUR;

Tick war_march_tick(const World& w, Tick since) {
    Tick dawn = since - minute_of_day(since) + w.P.war_march_hour * TICKS_PER_HOUR;
    if (since + kWarNotice > dawn) dawn += TICKS_PER_DAY;
    return dawn;
}

i64 war_power(const World& w, EntityId fid) {
    if (!faction_alive_u(w, fid)) return 0;
    const EntityId a = w.faction(fid).army;
    return party_alive_u(w, a) ? (i64)w.party(a).troops : war_levy_estimate(w, fid, true);
}

// What `fid` sends to a neighbour's side: its host, or its levy at the plain 40; townsfolk called out by
// politics.war_levy_floor_share hold their own walls and march for nobody else's.
i64 war_answer_men(const World& w, EntityId fid) {
    if (!faction_alive_u(w, fid)) return 0;
    if (party_alive_u(w, w.faction(fid).army)) return war_power(w, fid);
    return std::max<i64>(kLevyFloorLeast, plain_levy(w, fid));
}

// ---- a league called by decree (cloud U): the road a small crown has beside its own forty men. The Chronicle's realms
// league by themselves (sys_politics.cpp "Roads up" 1); a ruler who is a player calls one. The same treaties (TK_LEAGUE), so
// partners send men to each other's walls, and an ill-will the threat's ruler bears the caller afterwards. No draw.
constexpr i64 kEnvoyCoin = 25;             // gifts for each realm that answers
constexpr i32 kLeagueGrudge = 200;         // what the threat's ruler thinks the worse of the caller (-1000..1000)

std::vector<EntityId> league_with(const World& w, EntityId fid, EntityId threat) {
    std::vector<EntityId> out;
    if (!faction_alive_u(w, fid)) return out;
    for (auto& t : w.faction(fid).treaties)
        if (t.kind == TK_LEAGUE && t.cause && id_index(t.cause) < w.events.size() && w.event(t.cause).actors[1].id == threat && faction_alive_u(w, t.other))
            out.push_back(t.other);
    return out;
}

// Of the realms bound to one league, those with a free hand; at most politics.war_league_max march to a partner's war, the
// strongest first. The rest keep to the walls (sys_politics.cpp intent_army), so ten small realms are not one great host.
std::vector<EntityId> league_marchers(const World& w, const std::vector<EntityId>& bound) {
    std::vector<std::pair<i64, EntityId>> k;
    for (EntityId x : bound) if (faction_alive_u(w, x) && w.faction(x).wars.empty()) k.push_back({-war_answer_men(w, x), x});
    std::sort(k.begin(), k.end());
    std::vector<EntityId> out;
    for (size_t i = 0; i < k.size() && (i32)i < w.P.war_league_max; ++i) out.push_back(k[i].second);
    return out;
}

LeagueCall league_check(const World& w, EntityId fid, EntityId threat) {
    LeagueCall c;
    if (!faction_alive_u(w, fid) || !faction_alive_u(w, threat) || fid == threat) { c.why = DR_BAD_SETTLEMENT; return c; }
    const i64 theirs = war_power(w, threat);
    const auto outweighed = [&](EntityId x) { return fxl_from_int(theirs) >= fxl_mul(fxl_from_int(war_power(w, x)), w.P.war_fear); };
    if (!outweighed(fid)) { c.why = DR_NOT_FEARED; return c; }
    if (w.pacted(fid, threat)) { c.why = DR_PACTED; return c; }
    if (!league_with(w, fid, threat).empty()) { c.why = DR_ACTIVE; return c; }
    c.why = DR_NO_PARTNER;
    const std::vector<EntityId> friends = pact_friends(w, fid);    // a pact becomes the closer bond
    const auto friend_of = [&](EntityId x) { return std::find(friends.begin(), friends.end(), x) != friends.end(); };
    if (!w.P.politics_living || w.P.war_league_max <= 0) return c;
    std::vector<EntityId> near;
    for (EntityId side : {fid, threat})
        for (EntityId s : w.faction(side).settlements)
            for (u32 j : w.routes[id_index(s)]) {
                const EntityId o = w.settlements[j].owner;
                if (o && o != fid && o != threat && faction_alive_u(w, o) && w.faction(o).kind == FK_REALM) near.push_back(o);
            }
    std::sort(near.begin(), near.end()); near.erase(std::unique(near.begin(), near.end()), near.end());
    std::vector<std::pair<i64, EntityId>> k;
    for (EntityId x : near) {
        const Faction& f = w.faction(x);
        // It fears the same neighbour, owes it nothing, has its hands free, and its ruler bears the caller no grudge.
        if (!f.leader || !f.wars.empty() || w.pacted(x, threat) || (w.pacted(x, fid) && !friend_of(x)) || !outweighed(x)) continue;
        if (w.faction(fid).leader && w.opinion(w.person(f.leader), w.faction(fid).leader) < -kFriendOpinion) continue;
        k.push_back({-war_answer_men(w, x), x});
    }
    std::sort(k.begin(), k.end());
    for (size_t i = 0; i < k.size() && (i32)i < w.P.war_league_max; ++i) c.partners.push_back(k[i].second);
    // One of them already stands in a league against it: whoever joins him joins them all (apply.cpp apply_league).
    for (size_t i = 0, n = c.partners.size(); i < n; ++i)
        for (EntityId m : league_with(w, c.partners[i], threat))
            if (m != fid && std::find(c.partners.begin(), c.partners.end(), m) == c.partners.end()) c.partners.push_back(m);
    c.cost = fxl_from_int(kEnvoyCoin * (i64)c.partners.size());
    if (!c.partners.empty()) c.why = w.faction(fid).treasury >= c.cost ? DR_OK : DR_TREASURY;
    return c;
}

// ---- envoys in peace (cloud U): a ruler who is a player has more than war to say to his neighbours.
constexpr i64 kGiftCoin = 60, kGiftMost = 500;   // a gift worth showing at another court: a twentieth of the treasury between these
constexpr i64 kGiftDays = 30;              // and not twice in a month to the same one
constexpr i32 kGiftWarms = 120, kPactWants = 100, kPactGreat = 150,   // a court that outweighs his has less need of him
               kPactWarms = 60, kPactBroken = 300, kFaithless = 60;

std::vector<EntityId> pact_friends(const World& w, EntityId fid) {
    std::vector<EntityId> out;
    if (!faction_alive_u(w, fid)) return out;
    for (auto& t : w.faction(fid).treaties) if (t.kind == TK_PACT && faction_alive_u(w, t.other)) out.push_back(t.other);
    return out;
}
static void drop_pact(World& w, EntityId a, EntityId b) {
    for (auto [x, y] : {std::pair<EntityId, EntityId>{a, b}, {b, a}}) {
        auto& v = w.faction(x).treaties;
        v.erase(std::remove_if(v.begin(), v.end(), [&, o = y](const War& t) { return t.kind == TK_PACT && t.other == o; }), v.end());
    }
}
static bool outweighs(const World& w, EntityId big, EntityId small) {
    return fxl_from_int(war_power(w, big)) >= fxl_mul(fxl_from_int(war_power(w, small)), w.P.war_fear);
}
// ---- courts that come to him: a strong neighbour asks a tribute, a friendly or a threatened one offers a pact. The Chronicle's
// own rulers have no need of it (their wars and leagues are drawn). One embassy at a time, and two months between two of them.
constexpr i64 kEmbassyDays = 5, kEmbassyGap = 60, kServedGap = 360;     // (at the court of a ruler he only serves, once a year at most)
constexpr i64 kDemandLeast = 50, kDemandMost = 400;

std::vector<Embassy> embassies(const World& w, EntityId fid) {
    std::vector<Embassy> out;
    if (!faction_alive_u(w, fid)) return out;
    std::vector<EntityId> answered;
    for (size_t i = w.events.size(); i-- > 0 && w.events[i].tick > w.tick - (kEmbassyDays + 1) * TICKS_PER_DAY;) {
        const Event& e = w.events[i];
        if (e.kind == EK_POLICY_ENACTED && e.actors[1].id == fid && (e.subkind == DIR_ENVOY_PACT || e.subkind == DIR_PAY_DEMAND || e.subkind == DIR_SEND_HOME)) answered.push_back(e.actors[2].id);
        if (e.kind != EK_ALLIANCE_CALL || (e.subkind != AC_PACT_OFFERED && e.subkind != AC_TRIBUTE_ASKED) || e.actors[1].id != fid) continue;
        const EntityId x = e.actors[0].id;
        if (std::find(answered.begin(), answered.end(), x) != answered.end() || !faction_alive_u(w, x) || w.at_war(fid, x)) continue;
        out.push_back({x, e.subkind == AC_TRIBUTE_ASKED, e.payload[0], e.tick, e.tick + kEmbassyDays * TICKS_PER_DAY, e.id});
    }
    return out;
}
static std::vector<EntityId> played_realms(const World& w) {
    std::vector<EntityId> out;
    for (const PlayerSlot& s : w.slots)
        if (s.person && w.person_exists(s.person) && (w.person(s.person).flags & PF_ALIVE)) {
            const EntityId f = w.person(s.person).liege;
            if (f && faction_alive_u(w, f) && w.faction(f).leader == s.person && std::find(out.begin(), out.end(), f) == out.end()) out.push_back(f);
        }
    return out;
}
// The realms a player serves and does not rule: his own ruler's court, where he may carry an answer (cloud W; politics.court_subjects).
static std::vector<EntityId> served_realms(const World& w) {
    std::vector<EntityId> out;
    if (w.P.court_subjects <= 0) return out;
    for (const PlayerSlot& s : w.slots)
        if (s.person && w.person_exists(s.person) && (w.person(s.person).flags & PF_ALIVE)) {
            const EntityId f = w.person(s.person).liege;
            if (f && faction_alive_u(w, f) && w.faction(f).kind == FK_REALM && w.faction(f).leader && !w.is_player(w.faction(f).leader) && std::find(out.begin(), out.end(), f) == out.end()) out.push_back(f);
        }
    return out;
}
void court_initiative(World& w, Tick t) {
    if (w.P.court_initiative <= 0 || !w.P.politics_living) return;
    std::vector<EntityId> courts = played_realms(w);
    const size_t played = courts.size();
    for (EntityId f : served_realms(w)) courts.push_back(f);
    for (size_t ci = 0; ci < courts.size(); ++ci) {
        const EntityId fid = courts[ci];
        const bool serves = ci >= played;
        if (!w.faction(fid).wars.empty()) continue;
        Tick last = -1;
        for (size_t i = w.events.size(); i-- > 0 && last < 0 && w.events[i].tick > t - (serves ? kServedGap : kEmbassyGap) * TICKS_PER_DAY;) {
            const Event& e = w.events[i];
            if (e.kind == EK_ALLIANCE_CALL && (e.subkind == AC_PACT_OFFERED || e.subkind == AC_TRIBUTE_ASKED) && e.actors[1].id == fid) last = e.tick;
        }
        if (last >= 0) continue;
        std::vector<EntityId> near;
        for (EntityId s : w.faction(fid).settlements)
            for (u32 j : w.routes[id_index(s)]) {
                const EntityId o = w.settlements[j].owner;
                if (o && o != fid && faction_alive_u(w, o) && w.faction(o).kind == FK_REALM) near.push_back(o);
            }
        std::sort(near.begin(), near.end()); near.erase(std::unique(near.begin(), near.end()), near.end());
        for (EntityId x : near) {
            const Faction& f = w.faction(x);
            if (!f.leader || w.is_player(f.leader) || !f.wars.empty() || w.pacted(x, fid)) continue;
            const Person& r = w.person(f.leader);
            const i32 op = w.opinion(r, w.faction(fid).leader);
            const bool strong = outweighs(w, x, fid);
            bool shared = false;                                 // somebody who outweighs them both, at their borders
            for (EntityId y : near) if (y != x && outweighs(w, y, x) && outweighs(w, y, fid)) shared = true;
            const fx temper = fx_max(F(2, 10), fx_add(FX_ONE, fx_mul(F(1, 2), FXR((i64)r.traits[T_GREEDY] + r.traits[T_BOLD] - r.traits[T_KIND], 100))));
            fx p = 0; bool demand = false;
            if (strong && op < kPactWants) { p = fx_mul(F(15, 100), temper); demand = true; }
            else if (op >= kPactWants + (strong ? kPactGreat : 0)) p = F(25, 100);
            else if (shared && op >= 0) p = F(15, 100);
            p = fx_mul(p, w.P.court_initiative);
            if (serves) { if (!demand) continue; p = fx_mul(p, w.P.court_subjects); }   // (an offered pact wants a ruler's own word)
            // A counter draw on the realm's own diplomacy stream, at a key no monthly pass uses.
            if ((fx)((rng(w.R, x, Stream::POL_Diplomacy, 0xE0B0000000ull + (u64)(t / TICKS_PER_MONTH), 0) >> 48)) >= p) continue;
            const i64 coin = demand ? std::clamp<i64>(fxl_floor(w.faction(fid).treasury) / 10, kDemandLeast, kDemandMost) : 0;
            const EventId ev = w.emit(EK_ALLIANCE_CALL, w.faction(fid).capital, {{x, AR_AGENT}, {fid, AR_TARGET}, {f.leader, AR_AGENT}}, 0, 0, FX_ONE, F(5, 10), coin);
            w.events.back().subkind = demand ? AC_TRIBUTE_ASKED : AC_PACT_OFFERED;
            w.witness(ev);
            ++w.faction_gen;
            break;
        }
    }
}
static void send_home(World& w, EntityId fid, const Embassy& e, u8 way, EventId ev);
// The answer of a ruler who is no player: he pays when he can spare it, the sooner the kinder and the less bold he is. Fixed for an embassy.
bool court_pays(const World& w, EntityId fid, const Embassy& e) {
    const Faction& f = w.faction(fid);
    if (!f.leader || f.treasury < fxl_from_int(e.coin * 2)) return false;
    const Person& r = w.person(f.leader);
    const fx p = fx_clamp(fx_add(F(1, 2), fx_mul(F(1, 3), FXR((i64)r.traits[T_KIND] - r.traits[T_BOLD], 100))), F(1, 10), F(9, 10));
    return (fx)((rng(w.R, fid, Stream::POL_Diplomacy, 0xE0D0000000ull + (u64)id_index(e.event), 0) >> 48)) < p;
}
// An answer reaches the envoy at a court whose ruler is no player. `bearer`: who brought it; the ruler himself when the five days are up.
static void bear_answer(World& w, EntityId bearer, EntityId fid, const Embassy& e, u8 kind) {
    if (!e.from) return;
    const EntityId me = w.faction(fid).leader, them = w.faction(e.from).leader;
    const bool own = kind == DIR_BEAR_PAID, pays = own || court_pays(w, fid, e), man = w.is_player(bearer);
    const EventId ev = w.emit(EK_POLICY_ENACTED, pays ? w.faction(e.from).capital : w.faction(fid).capital, {{bearer, AR_AGENT}, {fid, AR_BENEFICIARY}, {e.from, AR_TARGET}, {them, AR_WITNESS}}, e.event, 0, FX_ONE,
                              F(5, 10), pays ? (i64)kind : 1, pays ? e.coin : (i64)kind, man ? EF_PLAYER : 0, man ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = pays ? DIR_PAY_DEMAND : DIR_SEND_HOME;
    w.witness(ev);
    if (pays) {
        const fxl sum = fxl_from_int(e.coin);
        if (!own) w.faction(fid).treasury -= sum;                    // (his own coin left his own purse)
        w.faction(e.from).treasury += sum;
        const i32 warm = kind == DIR_BEAR_KINDER ? kPactWarms * 2 : kind == DIR_BEAR_RUDER ? 0 : kPactWarms;
        if (them && me) w.set_opinion(w.person(them), me, (i16)std::clamp<i32>(w.opinion(w.person(them), me) + warm, -1000, 1000));
    } else {
        send_home(w, fid, e, kind, ev);
    }
    ++w.faction_gen;
}
void embassies_lapse(World& w, Tick t) {
    for (EntityId fid : served_realms(w))
        for (const Embassy& e : embassies(w, fid))
            if (e.demand && t >= e.until) bear_answer(w, w.faction(fid).leader, fid, e, DIR_NONE);
    for (EntityId fid : played_realms(w))
        for (const Embassy& e : embassies(w, fid))
            if (t >= e.until) {
                const EntityId lead = w.faction(fid).leader;
                const EventId ev = w.emit(EK_POLICY_ENACTED, w.faction(fid).capital, {{lead, AR_AGENT}, {fid, AR_BENEFICIARY}, {e.from, AR_TARGET}}, e.event, 0, FX_ONE, F(4, 10), e.demand ? 1 : 0, 0,
                                          EF_PLAYER, (u8)EO_PLAYER);
                w.events.back().subkind = DIR_SEND_HOME;
                w.witness(ev);
                send_home(w, fid, e, DIR_SEND_HOME, ev);
            }
}
Envoy envoy_check(const World& w, EntityId fid, EntityId other, u8 kind) {
    Envoy r;
    if (!other || other == fid || !faction_alive_u(w, fid) || !faction_alive_u(w, other) || w.faction(other).kind != FK_REALM) { r.why = DR_BAD_SETTLEMENT; return r; }
    const Faction& f = w.faction(fid);
    const Faction& o = w.faction(other);
    r.opinion = f.leader && o.leader ? w.opinion(w.person(o.leader), f.leader) : 0;
    const std::vector<EntityId> fr = pact_friends(w, fid);
    const bool bound = std::find(fr.begin(), fr.end(), other) != fr.end();
    if (kind == DIR_BREAK_PACT) { r.why = bound ? DR_OK : DR_NO_PARTNER; return r; }
    if (kind == DIR_ENVOY_GIFT) r.cost = fxl_from_int(std::clamp<i64>(fxl_floor(f.treasury) / 20, kGiftCoin, kGiftMost));
    if (!o.leader) { r.why = DR_NO_PARTNER; return r; }
    if (w.at_war(fid, other)) { r.why = DR_AT_WAR; return r; }
    if (kind == DIR_ENVOY_GIFT) {
        for (size_t i = w.events.size(); i-- > 0 && w.events[i].tick > w.tick - kGiftDays * TICKS_PER_DAY;) {
            const Event& e = w.events[i];
            if (e.kind == EK_POLICY_ENACTED && e.subkind == DIR_ENVOY_GIFT && e.actors[1].id == fid && e.actors[2].id == other) { r.why = DR_ACTIVE; r.again = e.tick + kGiftDays * TICKS_PER_DAY; return r; }
        }
        if (f.treasury < r.cost) r.why = DR_TREASURY;
        return r;
    }
    const Embassy* sent = nullptr;
    const std::vector<Embassy> here = embassies(w, fid);
    for (const Embassy& e : here) if (e.from == other) sent = &e;
    if (kind == DIR_PAY_DEMAND) {
        if (!sent || !sent->demand) { r.why = DR_NO_PARTNER; return r; }
        r.cost = fxl_from_int(sent->coin);
        if (f.treasury < r.cost) r.why = DR_TREASURY;
        return r;
    }
    if (kind == DIR_SEND_HOME) { if (!sent) r.why = DR_NO_PARTNER; return r; }
    r.wants = kPactWants + (outweighs(w, other, fid) ? kPactGreat : 0);
    if (w.pacted(fid, other)) { r.why = DR_PACTED; return r; }
    if (sent && !sent->demand) return r;                         // they offered it themselves
    if (r.opinion < r.wants) r.why = DR_COLD;
    return r;
}
// An embassy goes home without what it came for: an offer refused cools, a tribute refused is a grievance, and a bold ruler makes war of it.
static void send_home(World& w, EntityId fid, const Embassy& e, u8 way, EventId ev) {
    const EntityId them = w.faction(e.from).leader, me = w.faction(fid).leader;
    if (!them || !me) return;
    // Word for word it is the ruler's own temper. Brought kinder it loses half its sting and most of the war, brought ruder it gains half
    // of both; the letter his clerks send on the fifth day (DIR_NONE) is cool, and a quarter of the wars come of it (cloud W).
    i32 sting = e.demand ? kPactWants : kPactWarms / 2;
    if (way == DIR_BEAR_KINDER) sting /= 2;
    if (way == DIR_BEAR_RUDER) sting += sting / 2;
    w.set_opinion(w.person(them), me, (i16)std::max<i32>(-1000, w.opinion(w.person(them), me) - sting));
    if (!e.demand) return;
    fx p = fx_clamp(fx_add(F(1, 2), fx_mul(F(1, 4), FXR((i64)w.person(them).traits[T_BOLD] - w.person(them).traits[T_KIND], 100))), F(1, 10), F(9, 10));
    if (way == DIR_BEAR_KINDER) p = fx_mul(p, F(1, 8));
    if (way == DIR_NONE) p = fx_mul(p, F(1, 4));
    if (way == DIR_BEAR_RUDER) p = fx_min(fx_add(p, fx_mul(p, F(1, 2))), F(95, 100));
    if ((fx)((rng(w.R, e.from, Stream::POL_Diplomacy, 0xE0C0000000ull + (u64)id_index(e.event), 0) >> 48)) >= p) return;
    Command wc{e.from, 0, OP_DECLARE_WAR, 0, fid, {0, 0, 0, 0}, ev, 0, 0, 0};
    apply_command(w, wc, nullptr);
}
static void apply_envoy(World& w, const Command& c, EntityId fid, EntityId other, u8 kind) {
    const Envoy q = envoy_check(w, fid, other, kind);
    if (q.why != DR_OK) return;
    const EntityId me = w.faction(fid).leader, them = w.faction(other).leader;
    Embassy asked;
    for (const Embassy& e : embassies(w, fid)) if (e.from == other) asked = e;
    const EventId ev = w.emit(EK_POLICY_ENACTED, w.faction(other).capital, {{c.issuer, AR_AGENT}, {fid, AR_BENEFICIARY}, {other, AR_TARGET}, {them, AR_WITNESS}}, 0, 0, FX_ONE,
                              F(5, 10), (i64)kind, fxl_floor(q.cost), w.is_player(c.issuer) ? EF_PLAYER : 0, w.is_player(c.issuer) ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = kind;
    auto warm = [&](EntityId ruler, i32 by) {
        if (ruler && me) w.set_opinion(w.person(ruler), me, (i16)std::clamp<i32>(w.opinion(w.person(ruler), me) + by, -1000, 1000));
    };
    if (kind == DIR_ENVOY_GIFT) {
        w.faction(fid).treasury -= q.cost; w.faction(other).treasury += q.cost;
        warm(them, kGiftWarms);
    } else if (kind == DIR_ENVOY_PACT) {
        for (auto [x, y] : {std::pair<EntityId, EntityId>{fid, other}, {other, fid}}) {
            auto& v = w.faction(x).treaties;
            War t{y, TK_PACT, w.tick, ev};
            v.insert(std::lower_bound(v.begin(), v.end(), t, [](const War& p, const War& s) { return p.other < s.other; }), t);
        }
        warm(them, kPactWarms);
    } else if (kind == DIR_PAY_DEMAND) {
        w.faction(fid).treasury -= q.cost; w.faction(other).treasury += q.cost;
        warm(them, kPactWarms);
        w.faction(fid).legitimacy = fx_clamp(fx_sub(w.faction(fid).legitimacy, F(1, 100)), 0, FX_ONE);
    } else if (kind == DIR_SEND_HOME) {
        w.events.back().payload[0] = asked.demand ? 1 : 0;
        w.witness(ev);
        send_home(w, fid, asked, DIR_SEND_HOME, ev);
        ++w.faction_gen;
        return;
    } else {
        drop_pact(w, fid, other);
        warm(them, -std::max(kPactBroken, q.opinion + kPactWants));    // however dear he was, he is not forgiven
        for (auto& g : w.factions)                               // the other courts take note of a broken word
            if ((g.flags & FF_ALIVE) && g.kind == FK_REALM && g.id != fid && g.id != other) warm(g.leader, -kFaithless);
        w.faction(fid).legitimacy = fx_clamp(fx_sub(w.faction(fid).legitimacy, kRecallLoss), 0, FX_ONE);
    }
    w.witness(ev);
    ++w.faction_gen;
}

static void apply_league_call(World& w, const Command& c, EntityId fid, EntityId threat) {
    const LeagueCall call = league_check(w, fid, threat);
    if (call.why != DR_OK) return;
    i64 men = 0;
    for (EntityId x : league_marchers(w, call.partners)) men += war_answer_men(w, x);
    w.faction(fid).treasury -= call.cost;
    const EventId ev = w.emit(EK_POLICY_ENACTED, w.faction(fid).capital, {{c.issuer, AR_AGENT}, {fid, AR_BENEFICIARY}, {threat, AR_TARGET}}, 0, 0, FX_ONE,
                              F(6, 10), (i64)call.partners.size(), men, w.is_player(c.issuer) ? EF_PLAYER : 0, w.is_player(c.issuer) ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = DIR_CALL_LEAGUE;
    w.witness(ev);
    u32 held = 0;
    for (auto& g : w.factions) if (g.flags & FF_ALIVE) held += (u32)g.settlements.size();
    const fx share = FXR((i64)w.faction(threat).settlements.size(), held ? held : 1);
    for (EntityId x : call.partners) {
        drop_pact(w, fid, x);
        Command lc{fid, c.seq, OP_LEAGUE, 0, threat, {0, (i64)x, (i64)share, 0}, ev, 0, 0, 0};
        apply_command(w, lc, nullptr);
    }
    if (const EntityId tl = w.faction(threat).leader; tl && w.faction(fid).leader)
        w.set_opinion(w.person(tl), w.faction(fid).leader, (i16)std::max<i32>(-1000, w.opinion(w.person(tl), w.faction(fid).leader) - kLeagueGrudge));
    ++w.faction_gen;
}

// ---- a call to arms (cloud U): the Chronicle's own rulers answer or refuse a partner's war by a draw (sys_politics.cpp). A
// ruler who is a player is asked, has kCallDays to answer, and a silence is a refusal.
constexpr i64 kCallDays = 3;
constexpr i32 kCallRefused = 150;          // what each partner's ruler thinks the worse of one who does not come

std::vector<WarCall> war_calls(const World& w, EntityId fid) {
    std::vector<WarCall> out;
    if (!faction_alive_u(w, fid) || !w.is_player(w.faction(fid).leader)) return out;
    const Faction& f = w.faction(fid);
    Tick reign = 0;                                               // a war older than his reign calls from its first day
    for (const PlayerSlot& s : w.slots) if (s.person == f.leader) reign = s.joined;
    for (auto& t : f.treaties) {
        if (!faction_alive_u(w, t.other)) continue;
        std::vector<EntityId> foes;                               // a league calls against its one threat; a pact against whoever attacks the friend
        if (t.kind == TK_LEAGUE && t.cause && id_index(t.cause) < w.events.size()) foes.push_back(w.event(t.cause).actors[1].id);
        if (t.kind == TK_PACT)
            for (const War& x : w.faction(t.other).wars)
                if (x.cause && id_index(x.cause) < w.events.size() && w.event(x.cause).kind == EK_WAR_DECLARED && w.event(x.cause).actors[0].id == x.other) foes.push_back(x.other);
        for (EntityId th : foes) {
        if (!faction_alive_u(w, th) || w.at_war(fid, th) || w.pacted(fid, th) || !w.at_war(t.other, th)) continue;
        const War* war = war_between(w, t.other, th);
        WarCall k; k.partner = t.other; k.threat = th; k.pact = t.kind == TK_PACT;
        k.since = std::max(std::max(war ? war->since : 0, t.since), reign);
        k.until = k.since + kCallDays * TICKS_PER_DAY;
        bool seen = false;
        for (auto& o : out) if (o.threat == th) { seen = true; if (k.since < o.since) o = k; }   // one answer for each enemy
        if (!seen) out.push_back(k);
        }
    }
    return out;
}

static void leave_league(World& w, EntityId fid, EntityId threat, EntityId who) {
    std::vector<EntityId> in = league_with(w, fid, threat);
    for (EntityId x : pact_friends(w, fid)) if (w.at_war(x, threat)) in.push_back(x);
    if (in.empty()) return;
    const bool said = who != 0;                                    // by his own word, or by his silence
    const EntityId lead = w.faction(fid).leader;
    const EventId ev = w.emit(EK_POLICY_ENACTED, w.faction(fid).capital, {{lead, AR_AGENT}, {fid, AR_BENEFICIARY}, {threat, AR_TARGET}, {in[0], AR_TARGET}}, 0, 0, FX_ONE,
                              F(6, 10), (i64)in.size(), (said ? 1 : 0) + (league_with(w, fid, threat).empty() ? 2 : 0), w.is_player(lead) ? EF_PLAYER : 0, w.is_player(lead) ? (u8)EO_PLAYER : (u8)EO_CHRONICLE);
    w.events.back().subkind = DIR_LEAVE_LEAGUE;
    auto drop = [&](EntityId a, EntityId b) {
        auto& v = w.faction(a).treaties;
        v.erase(std::remove_if(v.begin(), v.end(), [&](const War& t) {
            return t.kind == TK_LEAGUE && t.other == b && t.cause && id_index(t.cause) < w.events.size() && w.event(t.cause).actors[1].id == threat; }), v.end());
    };
    for (EntityId x : in) {
        drop(fid, x); drop(x, fid);
        drop_pact(w, fid, x);
        if (const EntityId l = w.faction(x).leader; l && lead)
            w.set_opinion(w.person(l), lead, (i16)std::max<i32>(-1000, w.opinion(w.person(l), lead) - kCallRefused));
    }
    ++w.faction_gen;
    w.witness(ev);
}

void war_calls_lapse(World& w, Tick t) {
    std::vector<EntityId> realms;
    for (const PlayerSlot& s : w.slots)
        if (s.person && w.person_exists(s.person) && (w.person(s.person).flags & PF_ALIVE)) {
            const EntityId f = w.person(s.person).liege;
            if (f && faction_alive_u(w, f) && w.faction(f).leader == s.person) realms.push_back(f);
        }
    for (EntityId f : realms)
        for (const WarCall& k : war_calls(w, f)) if (t >= k.until) leave_league(w, f, k.threat, 0);
}

// A war another ruler declares on a player's realm is the same large event as one he declares himself: it stands as that
// ruler's decree, so both hosts are called up at once and wait for the morning, are fed by the day, meet on the road, and
// those who fear the attacker or are leagued against him send their men (war_answer).
void war_brought(World& w, EntityId a, EntityId b, EventId ev) {
    if (!faction_alive_u(w, a) || !faction_alive_u(w, b) || !w.is_player(w.faction(b).leader) || w.is_player(w.faction(a).leader)) return;
    if (directive_war(w, a, b)) return;
    Directive d;
    d.faction = a; d.kind = DIR_DECLARE_WAR; d.issuer = w.faction(a).leader; d.since = w.tick;
    d.until = w.tick + (Tick)w.P.dir_days * TICKS_PER_DAY; d.target = w.faction(b).capital; d.event = ev;
    auto it = std::lower_bound(w.directives.begin(), w.directives.end(), d, [](const Directive& x, const Directive& v) {
        if (x.faction != v.faction) return x.faction < v.faction;
        if (x.kind != v.kind) return x.kind < v.kind;
        return x.target < v.target;
    });
    w.directives.insert(it, d);
    for (EntityId x : {a, b})
        if (!party_alive_u(w, w.faction(x).army)) {
            const i64 troops = war_levy_estimate(w, x, x == b);
            if (troops >= HOST_MIN_TROOPS) raise_realm_army(w, x, (u32)troops, ev);
        }
    ++w.faction_gen;
}

// ---- sieges and quarrels in the history (cloud U, SPEC_LEDGER S02 and S06)
void siege_lifted(World& w, EntityId sid, u8 how) {
    const EntityId host = w.settlement(sid).besieger;
    w.settlement(sid).besieger = 0;
    if (!host || !w.P.politics_living) return;
    EventId laid = 0;
    for (size_t i = w.events.size(); i-- > 0 && w.events[i].tick > w.tick - 3 * TICKS_PER_YEAR;)
        if (w.events[i].kind == EK_SIEGE_LAID && w.events[i].place == sid) { laid = w.events[i].id; break; }
    const Settlement& s = w.settlement(sid);
    const EventId ev = w.emit(EK_SIEGE_LIFTED, sid, {{s.owner, AR_BENEFICIARY}, {w.party(host).owner, AR_AGENT}, {host, AR_INSTRUMENT}}, laid, 0, FX_ONE,
                              fx_add(F(2, 10), FXR(s.tier * 10, 100)), laid ? (w.tick - w.event(laid).tick) / TICKS_PER_DAY : 0);
    w.events.back().subkind = how;
    w.witness(ev);
}
void sieges_day(World& w) {
    if (!w.P.politics_living) return;
    for (size_t i = 0; i < w.settlements.size(); ++i) {
        const Settlement& s = w.settlements[i];
        if (!s.besieger || id_index(s.besieger) >= w.parties.size()) continue;
        const Party& a = w.party(s.besieger);
        if ((a.flags & PTF_ALIVE) && a.goal == s.id && w.at_war(a.owner, s.owner)) continue;
        siege_lifted(w, s.id, !(a.flags & PTF_ALIVE) ? SE_HOST_GONE : !w.at_war(a.owner, s.owner) ? SE_PEACE : SE_MARCHED_OFF);
    }
}
// Why a town rises: hunger of these two years, the day it was taken or sacked (within sixty years), else the war its crown is in, or
// a crown newly come by. No draw: it names a rising already decided.
EventId town_grievance(const World& w, EntityId sid, EntityId crown) {
    EventId war = 0, seat = 0;
    for (size_t i = w.events.size(); i-- > 0 && w.events[i].tick > w.tick - 60 * TICKS_PER_YEAR;) {
        const Event& e = w.events[i];
        if (e.place == sid && (e.kind == EK_SETTLEMENT_CAPTURED || e.kind == EK_SACKED || (e.kind == EK_FAMINE && w.tick - e.tick < 2 * TICKS_PER_YEAR))) return e.id;
        if (!war && e.kind == EK_WAR_DECLARED && w.tick - e.tick < 5 * TICKS_PER_YEAR && (e.actors[0].id == crown || e.actors[1].id == crown)) war = e.id;
        if (!seat && e.kind == EK_SUCCESSION && e.actors[0].id == crown && w.tick - e.tick < 5 * TICKS_PER_YEAR) seat = e.id;
    }
    return war ? war : seat;
}
// The nearest thing in thirty years that a holds against b: a town taken or sacked, a rising or a claim, a league, an old war; or
// hunger at home, or a new ruler with a name to make. No draw: it names a war already decided.
EventId war_grievance(const World& w, EntityId a, EntityId b) {
    EventId hunger = 0, crown = 0;
    for (size_t i = w.events.size(); i-- > 0 && w.events[i].tick > w.tick - 30 * TICKS_PER_YEAR;) {
        const Event& e = w.events[i];
        const EntityId x = e.actors[0].id, y = e.actors[1].id;
        const bool both = (x == a && y == b) || (x == b && y == a);
        switch (e.kind) {
        case EK_SETTLEMENT_CAPTURED: case EK_SACKED: case EK_REVOLT: case EK_INHERITANCE: case EK_BATTLE: case EK_PEACE: case EK_SIEGE_LAID:
            if (both) return e.id;
            break;
        case EK_ALLIANCE_CALL: if (both || (y == a && e.actors[2].id == b)) return e.id; break;
        case EK_FAMINE: if (!hunger && w.tick - e.tick < TICKS_PER_YEAR && valid_settlement_id(w, e.place) && w.settlement(e.place).owner == a) hunger = e.id; break;
        case EK_SUCCESSION: if (!crown && x == a && w.tick - e.tick < 5 * TICKS_PER_YEAR) crown = e.id; break;
        default: break;
        }
    }
    return hunger ? hunger : crown;
}

// Who would stand beside `enemy` if `fid` marches on it: realms bordering either, at peace with everyone, bound by no
// pact to `fid` and with no warm feeling for its ruler, that `fid` outweighs by politics.war_answer_fear. An enemy that
// is not itself outweighed so needs no help and gets none. The strongest come first, then the lowest id. No draw.
std::vector<EntityId> war_answerers(const World& w, EntityId fid, EntityId enemy) {
    std::vector<EntityId> out;
    if (w.P.war_answer_max <= 0 || !faction_alive_u(w, fid) || !faction_alive_u(w, enemy) || fid == enemy) return out;
    const i64 mine = war_power(w, fid);
    auto afraid = [&](EntityId x) { return fxl_from_int(mine) >= fxl_mul(fxl_from_int(war_power(w, x)), w.P.war_fear); };
    if (!afraid(enemy)) return out;
    std::vector<EntityId> near;
    for (EntityId side : {fid, enemy})
        for (EntityId s : w.faction(side).settlements)
            for (u32 j : w.routes[id_index(s)]) {
                const EntityId o = w.settlements[j].owner;
                if (o && o != fid && o != enemy && faction_alive_u(w, o) && w.faction(o).kind == FK_REALM) near.push_back(o);
            }
    std::sort(near.begin(), near.end()); near.erase(std::unique(near.begin(), near.end()), near.end());
    std::vector<std::pair<i64, EntityId>> k;
    for (EntityId x : near) {
        const Faction& f = w.faction(x);
        if (!f.wars.empty() || !f.leader || w.pacted(x, fid) || !afraid(x)) continue;
        if (w.faction(fid).leader && w.opinion(w.person(f.leader), w.faction(fid).leader) > kFriendOpinion) continue;
        k.push_back({-war_power(w, x), x});
    }
    std::sort(k.begin(), k.end());
    for (size_t i = 0; i < k.size() && (i32)i < w.P.war_answer_max; ++i) out.push_back(k[i].second);
    return out;
}

i64 war_levy_cost(const World& w, EntityId fid, Tick since) {
    i64 n = 0;
    for (size_t i = w.events.size(); i-- > 0 && w.events[i].tick >= since;)
        if (w.events[i].kind == EK_ARMY_RAISED && w.events[i].actors[0].id == fid) n += 2 * w.events[i].payload[0];
    return n;
}

// The realms leagued with the declaring one against the enemy join its host at the same hour, in the same way.
// At the hour the hosts of a decree war march, the neighbours who fear the declaring realm send their men to the
// realm it named: one joint host, so the war stays one large event. Each pays its own men's hire.
// His league against the attacker and his friends by pact, those with a free hand, at most politics.war_league_max.
std::vector<EntityId> defenders_of(const World& w, EntityId fid, EntityId attacker) {
    std::vector<EntityId> all = league_with(w, fid, attacker);
    for (EntityId x : pact_friends(w, fid)) if (x != attacker && !w.pacted(x, attacker)) all.push_back(x);
    return league_marchers(w, all);
}

void war_answer(World& w, Tick t) {
    bool any = false;
    for (size_t i = 0; i < w.directives.size(); ++i) {
        const Directive d = w.directives[i];
        if (d.kind != DIR_DECLARE_WAR || t != war_march_tick(w, d.since)) continue;
        const EntityId enemy = directive_enemy(w, d);
        if (!enemy || !w.at_war(d.faction, enemy) || !party_alive_u(w, w.faction(enemy).army)) continue;
        const std::vector<EntityId> afraid = war_answerers(w, d.faction, enemy), bound = league_marchers(w, league_with(w, d.faction, enemy));
        std::vector<std::pair<EntityId, EntityId>> come;               // {the side it joins, who comes}
        for (EntityId x : afraid) come.push_back({enemy, x});
        for (EntityId x : bound) come.push_back({d.faction, x});
        if (w.is_player(w.faction(enemy).leader))                      // a player attacked: his own league stands with him
            for (EntityId x : defenders_of(w, enemy, d.faction))
                if (std::find(afraid.begin(), afraid.end(), x) == afraid.end()) come.push_back({enemy, x});
        for (auto [side, x] : come) {
            const EntityId host = w.faction(side).army;
            if (!party_alive_u(w, host) || (w.party(host).flags & PTF_IN_BUBBLE)) continue;
            const i64 men = war_answer_men(w, x);
            if (men <= 0) continue;
            w.faction(x).treasury -= fxl_from_int(men * 2);
            Party& p = w.party(host);
            p.troops += (u32)men;
            p.strength = fx_mul(fx_from_int((i32)p.troops), p.morale);
            const EventId ev = w.emit(EK_ALLIANCE_CALL, w.faction(enemy).capital, {{side, AR_AGENT}, {side == enemy ? d.faction : enemy, AR_TARGET}, {x, AR_AGENT}},
                                      d.event, 0, FX_ONE, F(5, 10), men);
            w.events.back().subkind = AC_WAR_ANSWERED;
            w.witness(ev);
            any = true;
        }
    }
    if (any) ++w.faction_gen;
}

// The siege of a player's capital has succeeded: while the realm has a town besides it or coin to pay with, the victor
// takes those and a peace, and the reign goes on, poorer. False: nothing is left, and the town falls (apply.cpp OP_SIEGE).
bool war_dictate(World& w, EntityId winner, EntityId loser, EventId cause) {
    if (!faction_alive_u(w, winner) || !faction_alive_u(w, loser)) return false;
    const EntityId town = cede_town(w, loser, winner), cap = w.faction(loser).capital, lead = w.faction(loser).leader;
    const i64 coin = w.faction(loser).treasury >= fxl_from_int(kTributeMin) ? tribute_of(w, w.faction(loser).treasury, 3) : 0;
    if (!town && coin <= 0) return false;
    EventId ev = w.emit(EK_POLICY_ENACTED, cap, {{lead, AR_AGENT}, {loser, AR_BENEFICIARY}, {winner, AR_TARGET}, {town, AR_TARGET}},
                        cause, 0, FX_ONE, F(9, 10), (i64)DIR_TERMS_DICTATED, coin, EF_PLAYER, EO_CHRONICLE);
    w.events.back().subkind = DIR_TERMS_DICTATED;
    w.faction(loser).treasury -= fxl_from_int(coin);
    w.faction(winner).treasury += fxl_from_int(coin);
    if (town) w.set_settlement_owner(town, winner, ev);
    Faction& f = w.faction(loser);
    Faction& e = w.faction(winner);
    f.legitimacy = fx_clamp(fx_sub(f.legitimacy, kDictatedLoss), 0, FX_ONE);
    e.legitimacy = fx_clamp(fx_add(e.legitimacy, kTermsLiftTown), 0, FX_ONE);
    for (auto& s : w.settlements)                                  // the lines before every town of the loser are struck
        if (s.owner == loser && s.besieger && id_index(s.besieger) < w.parties.size() && w.party(s.besieger).owner == winner) {
            siege_lifted(w, s.id, SE_PEACE); s.siege_progress = 0;
        }
    w.witness(ev);
    Command pc{winner, 0, OP_MAKE_PEACE, 0, loser, {(i64)ev, 0, 0, 0}, cause, 0, 0, 0};
    apply_command(w, pc, nullptr);
    ++w.faction_gen;
    return true;
}

EntityId war_intercept(const World& w, const Party& a) {
    if (w.directives.empty() || !faction_alive_u(w, a.owner)) return 0;
    for (const Directive& d : w.directives) {                     // a realm a decree made war on goes out to meet the host
        if (d.kind != DIR_DECLARE_WAR || directive_enemy(w, d) != a.owner || !w.at_war(a.owner, d.faction)) continue;
        const EntityId o = faction_alive_u(w, d.faction) ? w.faction(d.faction).army : 0;
        if (party_alive_u(w, o) && !(w.party(o).flags & PTF_IN_BUBBLE)) return o;
    }
    return 0;
}

void war_upkeep(World& w, Tick t) {
    (void)t;
    std::vector<EntityId> paid;
    for (const Directive& d : w.directives) {
        if (d.kind != DIR_DECLARE_WAR) continue;
        const EntityId enemy = directive_enemy(w, d);
        if (!enemy || !w.at_war(d.faction, enemy)) continue;
        for (EntityId x : {d.faction, enemy}) {
            if (std::find(paid.begin(), paid.end(), x) != paid.end()) continue;
            paid.push_back(x);
            const i64 cost = war_upkeep_day(w, x);
            if (cost <= 0) continue;
            Faction& f = w.faction(x);
            if (f.treasury >= fxl_from_int(cost)) { f.treasury -= fxl_from_int(cost); continue; }
            // An empty war chest: what is there is paid, and a twentieth of the unpaid host goes home.
            if (f.treasury > 0) f.treasury = 0;
            Party& p = w.party(f.army);
            const u32 gone = p.troops / 20;
            if (p.troops - gone >= 40) { p.troops -= gone; p.strength = fx_mul(fx_from_int((i32)p.troops), p.morale); }
        }
    }
    if (!paid.empty()) ++w.faction_gen;
}

void drop_war_directives(World& w, EntityId a, EntityId b) {
    for (size_t i = 0; i < w.directives.size();) {
        const Directive& d = w.directives[i];
        const EntityId t = directive_enemy(w, d);
        if (t && ((d.faction == a && t == b) || (d.faction == b && t == a))) { w.directives.erase(w.directives.begin() + (long)i); continue; }
        ++i;
    }
}

// ---------------------------------------------------------------- the heir takes up the road (OP_P_SUCCEED, 20.17)
// The whole game knows a player by one person id (commands, deeds, the seat, the decrees), so the id goes to the heir, and the parent
// moves into a record of their own: name, years, spouse, parents, health. What the heir inherits he has by keeping the id: the
// seat, the purse, the decrees in force, what people think of the house. A crown handed on is a succession by right, witnessed like any.
// The heir is a grown child of twenty; his temper is his own (genesis, from the parent). A world without the op is unchanged.
constexpr i64 kHeirYears = 20;
void apply_player_succeed(World& w, const Command& c) {
    if (c.op != OP_P_SUCCEED || !w.is_player(c.issuer) || !alive_person(w, c.issuer) || !c.a[0]) return;
    const EntityId me = c.issuer;
    const Person was = w.person(me);
    const EntityId old = w.spawn_person(was.residence, was.liege, ROLE_NOBLE, was.parent, was.birth_tick);
    {
        Person& o = w.person(old);
        o.name_seed = was.name_seed; o.sex = was.sex; o.spouse = was.spouse; o.culture = was.culture; o.has_child = 1; o.wealth = 0;
        for (int i = 0; i < NUM_TRAITS; ++i) o.traits[i] = was.traits[i];
        if (was.spouse && w.person_exists(was.spouse)) w.person(was.spouse).spouse = old;
    }
    Heir h; h.person = me; h.parent = old; h.since = w.tick; h.was = was.name_seed;
    for (int i = 0; i < 3; ++i) h.name[i] = (u64)c.a[i];
    const Heir* mine = nullptr;                                 // an heir who hands on in turn keeps his name in his own record
    for (auto& x : w.heirs) if (x.person == me) mine = &x;
    Heir own; if (mine) own = *mine;
    w.heirs.push_back(h);
    if (own.person) { own.person = old; own.parent = 0; own.since = 0; w.heirs.push_back(own); }
    {
        Person& p = w.person(me);
        p.parent = old; p.spouse = 0; p.has_child = 0; p.birth_tick = w.tick - kHeirYears * TICKS_PER_YEAR;
    }
    w.set_opinion(w.person(me), old, 500, BOND_KIN); w.set_opinion(w.person(old), me, 600, BOND_KIN);
    EventId ev = 0;
    const EntityId fid = was.liege;
    if (faction_alive_u(w, fid) && w.faction(fid).leader == me) {
        ev = w.emit(EK_SUCCESSION, w.faction(fid).capital, {{fid, AR_TARGET}, {me, AR_BENEFICIARY}, {old, AR_VICTIM}},
                    w.faction(fid).last_succession, 0, FX_ONE, F(7, 10), 0, 0, EF_PLAYER, EO_PLAYER);
        w.events.back().subkind = SH_RIGHT;
        w.faction(fid).last_succession = ev;
        ++w.faction_gen;
        w.witness(ev);
    }
    if (c.target == 1) w.kill_person(old, ev);
}

// ---------------------------------------------------------------- succession by claim (OP_P_SEAT, §20.13)
// A player's act seats a chosen living claimant on a realm's throne (a story's ending that names its claimant). The
// claimant must be alive, sworn to the realm, not its ruler already, and not a player's person (a player takes a
// seat only through the plot machinery, by standing). The seat changes hands like a coup, with the usual marks: an
// EK_SUCCESSION (subkind SH_CLAIM; the player its fourth actor; caused by the act that opened the way, else the
// realm's open plot or its last succession), legitimacy and cohesion down, unrest up in every town of the realm, the
// old ruler (when alive) exiled and outlawed, the claimant's own plot closed, the old court resentful, the new ruler
// grateful to the player. No draw: nothing here is left to chance. A world with no OP_P_SEAT is unchanged.
namespace {
constexpr i32 kSeatLegitimacyPct = 12;   // the seat taken by a claim costs the realm this much legitimacy
constexpr i32 kSeatCohesionPct = 8;      // ... and cohesion
constexpr i32 kSeatUnrestPct = 8;        // ... and adds this much unrest in each of its towns
void seat_diag(World& w, const Command& c, SeatReject r) {
    w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
    w.diagnostics.push_back(c.seq); w.diagnostics.push_back(500 + (i64)r);
}
} // namespace

SeatReject seat_check(const World& w, EntityId actor, EntityId fid, EntityId claimant) {
    // The claimant's own reasons first (dead, a player's person), then the realm's.
    if (!alive_person(w, actor)) return SEATR_NO_ACTOR;
    if (!claimant || id_type(claimant) != T_PERSON || !w.person_exists(claimant) || !alive_person(w, claimant)) return SEATR_DEAD;
    if (w.is_player(claimant)) return SEATR_PLAYER;
    if (!plot_realm_ok(w, fid)) return SEATR_BAD_REALM;
    if (w.faction(fid).leader == claimant || w.person(claimant).role == ROLE_RULER) return SEATR_RULES;
    if (w.person(claimant).liege != fid) return SEATR_NOT_SWORN;
    return SEATR_OK;
}

const char* seat_reject_token(u8 r) {
    static const char* n[] = {"ok", "no_actor", "bad_realm", "dead", "rules", "player", "not_sworn"};
    return r < SEATR_COUNT ? n[r] : "unknown";
}

void apply_player_seat(World& w, const Command& c) {
    if (c.op != OP_P_SEAT) return;
    const EntityId fid = c.target, pick = (EntityId)c.a[0], me = c.issuer;
    const SeatReject why = seat_check(w, me, fid, pick);
    if (why != SEATR_OK) { seat_diag(w, c, why); return; }
    const EntityId old = w.faction(fid).leader;
    const bool old_alive = alive_person(w, old);
    EventId cause = (EventId)c.a[1];
    if (cause && (id_index(cause) >= w.events.size() || w.events[id_index(cause)].id != cause)) cause = 0;
    const Situation* plot = open_plot_row(w, w.faction(fid).plot, fid);
    const EventId cause2 = plot ? plot->event : w.faction(fid).last_succession;
    if (plot && (plot->wanting[0] == pick || plot->wanting[1] == pick)) plot_end(w, plot->id);   // the claim is won
    std::vector<EntityId> court;
    w.each_faction_living(fid, [&](const Person& p) { if (p.id != pick && p.id != me && plot_officer(w, p, fid)) court.push_back(p.id); });
    {
        Faction& f = w.faction(fid);
        if (f.heir == pick) f.heir = 0;
        f.leader = pick;
        Person& r = w.person(pick);
        r.role = ROLE_RULER; r.plot = 0;
        f.legitimacy = fx_max(0, fx_sub(f.legitimacy, F(kSeatLegitimacyPct, 100)));
        f.cohesion = fx_max(0, fx_sub(f.cohesion, F(kSeatCohesionPct, 100)));
        ++w.faction_gen;
    }
    const EventId ev = w.emit(EK_SUCCESSION, w.faction(fid).capital, {{fid, AR_TARGET}, {pick, AR_BENEFICIARY}, {old, AR_VICTIM}, {me, AR_AGENT}},
                              cause ? cause : cause2, cause ? cause2 : 0, FX_ONE, F(8, 10), 2, 0, EF_PLAYER, EO_PLAYER);
    w.events.back().subkind = SH_CLAIM;
    w.faction(fid).last_succession = ev;
    if (old_alive && old != pick) {
        Person& r = w.person(old);
        r.role = ROLE_NOBLE; r.plot = 0;
        w.set_person_liege(r, 0); r.flags |= PF_OUTLAW;
        if (r.office) { const EntityId off = r.office; r.office = 0; w.appoint_governor(off, ev); }
        EventId ex = w.emit(EK_EXILE, w.faction(fid).capital, {{old, AR_VICTIM}, {pick, AR_AGENT}}, ev, 0, FX_ONE, F(5, 10), 0, 0, EF_PLAYER, EO_PLAYER);
        w.witness(ex);
    }
    {   // the heir: the new ruler's eldest child sworn to the realm, else whoever was heir (if not the new ruler)
        EntityId kid = 0; Tick bt = 0;
        w.each_faction_living(fid, [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.parent == pick && p.liege == fid && (!kid || p.birth_tick < bt)) { kid = p.id; bt = p.birth_tick; } });
        const EntityId h0 = w.faction(fid).heir;
        if (kid && kid != h0) {
            if (h0 && w.person_exists(h0) && w.person(h0).role == ROLE_HEIR) w.person(h0).role = ROLE_NOBLE;
            w.faction(fid).heir = kid;
            if (w.person(kid).role != ROLE_CHILD) w.person(kid).role = ROLE_HEIR;
        }
    }
    for (EntityId st : w.faction(fid).settlements) {
        Settlement& s = w.settlement(st);
        s.unrest = fx_min(FX_ONE, fx_add(s.unrest, F(kSeatUnrestPct, 100)));
    }
    for (EntityId m : court) {
        Person& p = w.person(m);
        const i32 was = old ? w.opinion(p, old) : 0;
        if (was > 0) w.set_opinion(p, pick, (i16)std::clamp<i32>(w.opinion(p, pick) - 150, -1000, 1000));
    }
    if (alive_person(w, me)) {
        Person& r = w.person(pick);
        w.set_opinion(r, me, (i16)std::clamp<i32>(w.opinion(r, me) + 300, -1000, 1000));
    }
    w.witness(ev);
}
} // namespace chr
