// Players (SIM_CONTRACT §20, docs/MULTIPLAYER_READY.md): the PlayerSlot table, the P0 Inbox (journal
// entries sorted by (arrival, slot, seq)), PlayerCommands and Deeds. There is no player singleton: a
// player is an ordinary Person with flag PLAYER and a slot row; every player action arrives here as a
// journaled entry and is applied serially in P0, like every other command (§8.2, §8.4).
#include <algorithm>
#include "pipeline.h"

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
} // namespace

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
    case OP_P_REST: return true;                       // time passes; nothing to validate in M1
    case OP_P_SELL: case OP_P_CRAFT: case OP_P_EAT: case OP_P_DIG: case OP_P_BUILD_PIECE:
        return true;                                   // reserved: their systems land at M4/M5 (ledger, needs, building)
    case OP_DEED: {
        // a0 = kind | subkind << 16, a1 = magnitude (fx); ext = {targets[3], witness_count, witnesses...}
        u16 kind = (u16)(c.a[0] & 0xFFFF);
        TagId sub = (TagId)((c.a[0] >> 16) & 0xFFFF);
        if (kind == DK_NONE || kind >= DK_COUNT) return true;
        EntityId targets[3] = {};
        u32 nw = 0;
        if (ext && c.n_ext >= 4) { for (int i = 0; i < 3; ++i) targets[i] = (EntityId)ext[i]; nw = (u32)std::min<i64>(8, ext[3]); }
        if (ext && c.n_ext < 4 + nw) nw = 0;
        EventId ev = w.emit(EK_DEED, c.target, {{c.issuer, AR_AGENT}, {targets[0], AR_TARGET}, {targets[1], AR_TARGET}, {targets[2], AR_TARGET}},
                            0, 0, (fx)c.a[1], F(2, 10), 0, 0, (u16)(EF_DEED | (nw == 0 ? EF_SECRET : 0) | (w.is_player(c.issuer) ? EF_PLAYER : 0)), EO_DEED);
        Event& e = w.events.back();
        e.subkind = sub; e.deed_kind = kind;
        u8 sal = 160;
        auto remember = [&](EntityId pid) { if (alive_person(w, pid)) w.learn(w.person(pid), w.event(ev), 0, sal); };
        remember(c.issuer);
        for (EntityId t : targets) remember(t);
        for (u32 i = 0; i < nw; ++i) remember((EntityId)ext[4 + i]);
        return true;
    }
    default: return false;
    }
}
} // namespace chr
