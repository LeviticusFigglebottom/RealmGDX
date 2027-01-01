// APPLY phase (SIM_CONTRACT §8.1 step 3): serial, in sorted command order. Each op validates its
// preconditions against the CURRENT state (an earlier command may have changed it) and silently
// drops the command if they fail. Only here (and the Inbox) are Events created (§9.1).
#include <algorithm>
#include "pipeline.h"
#include "lairs.h"

namespace chr {
namespace {
constexpr fx F(i64 n, i64 d) { return FXR(n, d); }
// Roads up 2 (politics.model=living, sys_politics.cpp): a capture lifts the victor's legitimacy by this much (twice
// for a breakaway against its old lord), tapering to nothing at Params::fear_share of the world's towns (and no union may pass it, OP_SUCCEED); it
// drifts back to its mean within a few years. (Lifting cohesion too shielded big realms from their uprisings and
// cost the convergence band in the soak.)
constexpr fx kMomentumLift = FXR(2, 100);
bool faction_alive(const World& w, EntityId id) { return id && (w.faction(id).flags & FF_ALIVE); }
bool party_alive(const World& w, EntityId id) { return id && (w.party(id).flags & PTF_ALIVE); }
void touch(World& w, EntityId sid, bool bld = true) {
    Settlement& s = w.settlement(sid);
    s.eldest_ok = false;
    s.next_worker_tick = 0;
    if (bld) s.buildings_dirty = true;
    if (w.touched.empty() || w.touched.back() != sid) w.touched.push_back(sid);
}
void close_plot(World& w, EntityId sid) {
    Situation& s = w.situation(sid);
    s.state = SS_CLOSED;
    w.each_faction_living(s.subjects[0], [&](Person& p) { if (p.plot == sid) p.plot = 0; });   // the dead hold no plot (kill_person)
    if (faction_alive(w, s.subjects[0]) && w.faction(s.subjects[0]).plot == sid) { w.faction(s.subjects[0]).plot = 0; ++w.faction_gen; }
}
EntityId open_plot(World& w, EntityId leader, EntityId fid, EventId cause, u16 kind) {
    Situation s;
    s.id = make_id(T_SITUATION, w.situations.size() + 1);
    s.created = w.tick; s.clock_start = w.tick; s.kind = SK_PLOT; s.wanting[0] = leader; s.subjects[0] = fid;
    s.place = w.person(leader).residence; s.causes[0] = cause; s.causes[1] = w.faction(fid).last_succession;
    s.event = w.emit(kind, s.place, {{leader, AR_AGENT}, {fid, AR_TARGET}}, cause, s.causes[1], FX_ONE,
                     kind == EK_SUCCESSION_CRISIS ? F(7, 10) : F(3, 10), 0, 0, kind == EK_PLOT_FORMED ? EF_SECRET : 0);
    w.situations.push_back(s);
    w.person(leader).plot = s.id;
    w.faction(fid).plot = s.id;
    ++w.faction_gen;
    return s.id;
}
// The realm's commander: a Bold adult ruler leads in person, else the boldest office holder.
EntityId commander(const World& w, EntityId fid) {
    const Faction& f = w.faction(fid);
    // A player who wears the crown (cloud U) rides to a battle on his own feet or not at all: his host is led by an
    // officer, or by nobody. The dice of a battle he never saw may not kill him.
    const bool played = f.leader && (w.person(f.leader).flags & PF_PLAYER);
    if (f.leader && !played) {
        const Person& r = w.person(f.leader);
        i64 age = w.age_years(r.birth_tick);
        if (r.traits[T_BOLD] > 0 && age >= 18 && age <= 65) return r.id;
    }
    EntityId best = 0; i32 bb = -1000;
    w.each_faction_living(fid, [&](const Person& p) {
        if ((p.flags & PF_ALIVE) && p.liege == fid && p.office && p.id != f.leader && p.traits[T_BOLD] > bb) { best = p.id; bb = p.traits[T_BOLD]; }
    });
    return best ? best : played ? 0 : f.leader;
}
fx command_mult(const World& w, const Party& p) {
    if (!p.leader || !w.person_exists(p.leader) || !(w.person(p.leader).flags & PF_ALIVE)) return FX_ONE;
    const Person& l = w.person(p.leader);
    fx m = fx_add(FX_ONE, fx_add(fx_mul(F(25, 100), FXR(l.traits[T_BOLD], 100)), FXR((i32)l.attributes[2] - 50, 300)));
    return fx_clamp(m, F(6, 10), F(15, 10));
}
fx importance_of_death(const World& w, const Person& p) {
    if (p.liege && faction_alive(w, p.liege) && w.faction(p.liege).leader == p.id) return F(7, 10);
    return p.office ? F(25, 100) : F(1, 10);
}
} // namespace

// ---------------------------------------------------------------- the instanced battle (OP_P_BATTLE)
// GAME_PLAN §4.5: inside the Bubble a battle is instantiated around the player with real soldiers and only that
// slice is simulated physically; both paths feed results back the same way. OPEN marks both armies PTF_IN_BUBBLE
// (intent_army holds them: no march, no siege, no auto-battle) so the World tier does not settle the same battle
// while the slice is fought. CLOSE clears the marks and applies the slice: each army loses the share of its troops
// that its slice lost (dead or fled), scaled by OP_BATTLE's loser share (45 %), so a slice wiped out costs the
// army what an auto-resolved defeat costs it. A decided slice moves morale and sends the loser home exactly as
// OP_BATTLE does, and disbands a host under 40; the event is OP_BATTLE's EK_BATTLE, placed where the player stood
// and marked PLAYER. No draw anywhere (the commanders stay off the slice's field: no fate roll).
// Rejections push {tick, slot, seq, 200 + reason} to diagnostics (1 not a player, 2 bad army, 3 not at war,
// 4 already in a battle, 5 no battle open).
static u32 slice_loss(u32 troops, u32 n, u32 lost) {
    if (!n || !lost) return 0;
    if (lost > n) lost = n;
    return (u32)((u64)troops * lost * 45 / ((u64)n * 100));
}
// BP_SIEGE (cloud U): what a player did at the walls today moves the Chronicle's own siege (OP_SIEGE's progress), so a
// siege can be won, lost and broken by play. The town falls, and the peace is dictated, only by OP_SIEGE as ever.
//   STORM  the besiegers go at the walls. Theirs: a third of the siege is done; thrown back: an eighth is lost.
//   SALLY  the town comes out at the camp. Theirs: a third of the work burns; thrown back: an eighth is gained.
//   PRESS  the engines and the hunger do a day's more work (a twelfth); MEND: the town makes good as much.
//   YIELD  the town opens its gates to a besieger halfway through; earlier it is refused.
// A ruler of either realm moves it so far, anyone else a third as far. Besiegers beaten in their own camp with no more than a third of the siege done are
// thrown back: the siege is raised, a battle won for the town (war_score), and in a decree war the host rests a day before it
// comes again. No draw. Rejections: 6 no such siege, 7 not theirs to order, or refused.
static constexpr u32 kSiegeSliceShare = 3;    // a day's fight costs a third of what a battle costs
static void apply_player_siege(World& w, const Command& c, Party& a) {
    auto reject = [&](i64 why) {
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
        w.diagnostics.push_back(c.seq); w.diagnostics.push_back(200 + why);
    };
    const EntityId sid = (EntityId)c.a[0];
    if (!sid || id_type(sid) != T_SETTLEMENT || id_serial(sid) == 0 || id_index(sid) >= w.settlements.size() ||
        w.settlement(sid).besieger != a.id || a.goal != sid || !w.at_war(a.owner, w.settlement(sid).owner)) { reject(6); return; }
    Settlement& s = w.settlement(sid);
    const EntityId town_realm = s.owner, host_realm = a.owner;
    const u8 outcome = (u8)((c.a[1] >> 4) & 15), act = (u8)((c.a[1] >> 8) & 15);
    const bool with_town = (c.a[1] >> 12) & 1;
    const bool leads_host = w.faction(host_realm).leader == c.issuer, leads_town = w.faction(town_realm).leader == c.issuer;
    const auto part = [&](fx x) { return leads_host || leads_town ? x : x / 3; };
    if (act == SA_PRESS || act == SA_YIELD || act == SA_MEND) {
        if (act == SA_MEND ? !leads_town : !leads_host) { reject(7); return; }
        if (act == SA_YIELD && s.siege_progress < F(1, 2)) { reject(7); return; }
        s.siege_progress = act == SA_YIELD ? FX_ONE - 1                    // the host's next hour opens the gates
                         : act == SA_PRESS ? fx_min(FX_ONE - 1, fx_add(s.siege_progress, F(1, 12)))
                                           : fx_max(0, fx_sub(s.siege_progress, F(1, 12)));
        ++w.faction_gen;
        return;
    }
    if (act != SA_STORM && act != SA_SALLY) { reject(7); return; }
    if (outcome != BO_OURS && outcome != BO_THEIRS && outcome != BO_UNDECIDED) return;
    const u64 cnt = (u64)c.a[2];
    const u32 n0 = (u32)(cnt & 0xFFFF), l0 = (u32)((cnt >> 16) & 0xFFFF), n1 = (u32)((cnt >> 32) & 0xFFFF), l1 = (u32)((cnt >> 48) & 0xFFFF);
    const u32 host_n = with_town ? n1 : n0, host_l = with_town ? l1 : l0, town_n = with_town ? n0 : n1, town_l = with_town ? l0 : l1;
    const u32 lost = slice_loss(a.troops, host_n, host_l) / kSiegeSliceShare;
    const u32 fell = slice_loss(s.garrison, town_n, town_l) / kSiegeSliceShare;
    a.troops -= lost; s.garrison = (u16)(s.garrison - fell);
    a.strength = fx_mul(fx_from_int((i32)a.troops), a.morale);
    ++w.faction_gen;
    if (outcome == BO_UNDECIDED) return;
    const bool host_won = (outcome == BO_OURS) != with_town;
    const bool storm = act == SA_STORM;
    if (host_won) {
        s.siege_progress = fx_min(FX_ONE - 1, fx_add(s.siege_progress, part(storm ? F(1, 3) : F(1, 8))));
        a.morale = fx_min(F(12, 10), fx_add(a.morale, F(5, 100)));
    } else {
        const fx back = part(storm ? F(1, 8) : F(1, 3));
        // A host in good heart is not driven off by one sally (QA ROWS_1: a siege was over in a day): it has to have been
        // beaten back at these walls once before. The first defeat takes its heart below 1, whatever the wars gave it.
        const bool raised = !storm && s.siege_progress < back && a.morale < FX_ONE;
        s.siege_progress = raised ? 0 : fx_max(0, fx_sub(s.siege_progress, back));
        a.morale = fx_min(F(95, 100), fx_max(F(2, 10), fx_sub(a.morale, F(1, 10))));
        if (raised) {
            const Settlement& home = w.settlement(a.home);
            const i64 dx = home.x - a.x, dz = home.z - a.z, d = (i64)isqrt_u64((u64)(dx * dx + dz * dz));
            if (d > 0) { const i64 st = d < 32000 ? d : 32000; a.x += (i32)(dx * st / d); a.z += (i32)(dz * st / d); }
            a.goal = 0; a.created = w.tick + TICKS_PER_DAY; siege_lifted(w, sid, SE_DRIVEN_OFF);
            const EventId ev = w.emit(EK_BATTLE, sid, {{town_realm, AR_AGENT}, {host_realm, AR_VICTIM}, {a.id, AR_INSTRUMENT}, {0, AR_INSTRUMENT}, {c.issuer, AR_WITNESS}},
                                      0, 0, fx_from_int((i32)(lost + fell)), F(4, 10), lost + fell, 1, EF_GORE | EF_PLAYER, EO_PLAYER);
            w.witness(ev);
        }
    }
    a.strength = fx_mul(fx_from_int((i32)a.troops), a.morale);
    if (a.troops < 40) {
        if (s.besieger == a.id) { siege_lifted(w, sid, SE_HOST_GONE); s.siege_progress = 0; }
        w.party_died(a);
        if (w.faction(host_realm).army == a.id) w.faction(host_realm).army = 0;
        w.emit(EK_ARMY_DISBANDED, 0, {{host_realm, AR_VICTIM}, {a.id, AR_INSTRUMENT}}, 0, 0, FX_ONE, F(2, 10));
    }
}

void apply_player_battle(World& w, const Command& c) {
    auto reject = [&](i64 why) {
        w.diagnostics.push_back(w.tick); w.diagnostics.push_back(w.slot_of(c.issuer));
        w.diagnostics.push_back(c.seq); w.diagnostics.push_back(200 + why);
    };
    if (!w.is_player(c.issuer) || !(w.person(c.issuer).flags & PF_ALIVE)) { reject(1); return; }
    const EntityId aid = c.target, bid = (EntityId)c.a[0];
    auto army_ok = [&](EntityId id) {
        return id && id_type(id) == T_PARTY && id_serial(id) > 0 && id_index(id) < w.parties.size() &&
               w.party(id).kind == PK_ARMY && (w.party(id).flags & PTF_ALIVE);
    };
    if ((c.a[1] & 15) == BP_SIEGE) {
        if (!army_ok(aid) || (w.party(aid).flags & PTF_IN_BUBBLE)) { reject(2); return; }
        apply_player_siege(w, c, w.party(aid));
        return;
    }
    if (!army_ok(aid) || !army_ok(bid) || aid == bid) { reject(2); return; }
    const u8 phase = (u8)(c.a[1] & 15), outcome = (u8)((c.a[1] >> 4) & 15);
    Party& a = w.party(aid);
    Party& b = w.party(bid);
    if (phase == BP_OPEN) {
        if (!w.at_war(a.owner, b.owner)) { reject(3); return; }
        if ((a.flags & PTF_IN_BUBBLE) || (b.flags & PTF_IN_BUBBLE)) { reject(4); return; }
        a.flags |= PTF_IN_BUBBLE; b.flags |= PTF_IN_BUBBLE;
        return;
    }
    if (!(a.flags & PTF_IN_BUBBLE) || !(b.flags & PTF_IN_BUBBLE)) { reject(5); return; }
    a.flags &= ~(u32)PTF_IN_BUBBLE; b.flags &= ~(u32)PTF_IN_BUBBLE;
    if (outcome == BO_ABANDONED) return;                       // the slice was never fought out (a load): released as it was
    const u64 cnt = (u64)c.a[2];
    const u32 an = (u32)(cnt & 0xFFFF), al = (u32)((cnt >> 16) & 0xFFFF), bn = (u32)((cnt >> 32) & 0xFFFF), bl = (u32)((cnt >> 48) & 0xFFFF);
    const u32 la = slice_loss(a.troops, an, al), lb = slice_loss(b.troops, bn, bl);
    a.troops -= la; b.troops -= lb;
    const bool decided = outcome == BO_OURS || outcome == BO_THEIRS;
    // Undecided (the player left the field): the side that lost the smaller share of its slice is named the victor
    // in the record; nobody retreats and morale is left as it was.
    const bool a_wins = decided ? outcome == BO_OURS : (u64)al * (bn ? bn : 1) <= (u64)bl * (an ? an : 1);
    Party& win = a_wins ? a : b;
    Party& lose = a_wins ? b : a;
    if (decided) {
        win.morale = fx_min(F(12, 10), fx_add(win.morale, F(5, 100)));
        lose.morale = fx_max(F(2, 10), fx_sub(lose.morale, F(3, 10)));
        const Settlement& home = w.settlement(lose.home);
        i64 dx = home.x - lose.x, dz = home.z - lose.z, d = (i64)isqrt_u64((u64)(dx * dx + dz * dz));
        if (d > 0) { i64 st = d < 32000 ? d : 32000; lose.x += (i32)(dx * st / d); lose.z += (i32)(dz * st / d); }
        lose.goal = 0;
    }
    win.strength = fx_mul(fx_from_int((i32)win.troops), win.morale);
    lose.strength = fx_mul(fx_from_int((i32)lose.troops), lose.morale);
    const u32 losses = la + lb;
    const EntityId place = w.person(c.issuer).location;
    EventId ev = w.emit(EK_BATTLE, place, {{win.owner, AR_AGENT}, {lose.owner, AR_VICTIM}, {win.id, AR_INSTRUMENT}, {lose.id, AR_INSTRUMENT},
                        {c.issuer, AR_WITNESS}}, 0, 0, fx_from_int((i32)(losses > 30000 ? 30000 : losses)),
                        fx_min(FX_ONE, fx_add(F(3, 10), FXR(losses, 3000))), losses, decided ? 1 : 0, EF_GORE | EF_PLAYER, EO_PLAYER);
    w.witness(ev);
    for (EntityId pid : {aid, bid}) {
        Party& p = w.party(pid);
        if (p.troops < 40 && (p.flags & PTF_ALIVE)) {
            w.party_died(p);
            if (w.faction(p.owner).army == p.id) w.faction(p.owner).army = 0;
            w.emit(EK_ARMY_DISBANDED, 0, {{p.owner, AR_VICTIM}, {p.id, AR_INSTRUMENT}}, ev, 0, FX_ONE, F(2, 10));
        }
    }
}

EntityId raise_realm_army(World& w, EntityId fid, u32 troops, EventId cause) {
    if (troops < HOST_MIN_TROOPS) return 0;
    Party a;
    a.id = make_id(T_PARTY, w.parties.size() + 1);
    a.flags = PTF_ALIVE; a.created = w.tick; a.kind = PK_ARMY; a.owner = fid;
    Faction& f = w.faction(fid);
    const Settlement& cap = w.settlement(f.capital);
    a.leader = commander(w, fid); a.troops = troops; a.x = cap.x; a.z = cap.z; a.home = f.capital;
    a.speed = 160; a.strength = fx_from_int(troops); a.morale = FX_ONE; a.supplies = FX_ONE; a.cause = cause;
    f.army = a.id;
    f.treasury -= host_cost(troops);
    w.parties.push_back(a);
    w.party_added(w.parties.back());
    w.emit(EK_ARMY_RAISED, a.home, {{fid, AR_AGENT}, {a.id, AR_INSTRUMENT}}, cause, 0, fx_from_int((i32)(troops > 30000 ? 30000 : troops)), F(2, 10), troops);
    return a.id;
}

// Roads up 1 (politics.model=living, sys_politics.cpp): a league against the strongest realm. a0 = 0: the issuer
// calls (or joins) a league with the partner a1 against the target; every member of a league against the target is
// then bound to every other by a TK_LEAGUE treaty whose cause is this EK_ALLIANCE_CALL (actors[1] names the threat,
// payload[0] its share of the world's towns). a0 = 1: the threat has waned or fallen; every member's TK_LEAGUE
// treaties against it are dropped and the league disbands. No draw.
static EntityId league_threat_of(const World& w, const War& t) {
    return t.kind == TK_LEAGUE && t.cause && id_index(t.cause) < w.events.size() ? w.event(t.cause).actors[1].id : 0;
}
void apply_league(World& w, const Command& c) {
    const EntityId f = c.issuer, th = c.target;
    if (!w.P.politics_living || !faction_alive(w, f) || !th || th == f) return;
    std::vector<EntityId> m;                                        // the league's members, ascending
    for (auto& g : w.factions)
        if (g.flags & FF_ALIVE)
            for (auto& t : g.treaties) if (league_threat_of(w, t) == th) { m.push_back(g.id); break; }
    if (c.a[0] == 1) {
        if (m.empty()) return;
        for (EntityId x : m) {
            auto& v = w.faction(x).treaties;
            v.erase(std::remove_if(v.begin(), v.end(), [&](const War& t) { return league_threat_of(w, t) == th; }), v.end());
        }
        ++w.faction_gen;
        EventId ev = w.emit(EK_ALLIANCE_CALL, w.faction(f).capital, {{f, AR_AGENT}, {th, AR_TARGET}}, c.cause, 0, FX_ONE, F(3, 10), (i64)m.size());
        w.events.back().subkind = AC_LEAGUE_DISBANDED;
        w.witness(ev);
        return;
    }
    const EntityId g = (EntityId)c.a[1];
    if (!faction_alive(w, th) || !faction_alive(w, g) || g == f || g == th || w.at_war(f, g) || w.pacted(f, g)) return;
    for (EntityId x : {f, g}) if (!std::binary_search(m.begin(), m.end(), x)) m.insert(std::lower_bound(m.begin(), m.end(), x), x);
    EventId ev = w.emit(EK_ALLIANCE_CALL, w.faction(th).capital, {{f, AR_AGENT}, {th, AR_TARGET}, {g, AR_AGENT}, {w.faction(f).leader, AR_AGENT}},
                        c.cause, 0, FX_ONE, F(6, 10), c.a[2], (i64)m.size());
    w.events.back().subkind = AC_LEAGUE_FORMED;
    for (EntityId x : m)
        for (EntityId y : m) {
            if (x == y || w.pacted(x, y) || w.at_war(x, y)) continue;
            auto& v = w.faction(x).treaties;
            War t{y, TK_LEAGUE, w.tick, ev};
            v.insert(std::lower_bound(v.begin(), v.end(), t, [](const War& p, const War& q) { return p.other < q.other; }), t);
        }
    ++w.faction_gen;
    w.witness(ev);
}

// economy.model=living: a household that is gone, moved or died out, frees a roof, and one that lost its own to a fire
// takes it: `ruined` counts the roofs still wanted. Before, 200 old ruins kept 26 households at half work for decades,
// and the town starved among them. The ruins themselves stay as they are (sites.cpp).
static void roof_freed(World& w, EntityId sid) {
    Settlement& s = w.settlement(sid);
    if (w.P.economy_living && s.ruined && !s.fire_active) s.ruined--;
}

namespace {
// The one somebody who founds a house in a player's town founds it with: a grown person of another house of the town, eighteen to forty-five,
// at most ten years older or younger, not one of the two who keep their house; of the other sex in nineteen of twenty; who it is a hash decides, no
// draw. They move in. Returns the seed of their name, 0 when there is nobody.
u64 partner_for(World& w, EntityId sid, EntityId nh, EntityId parents) {
    const Household& n = w.household(nh);
    if (n.members.empty() || n.members.size() >= MAX_MEMBERS) return 0;
    size_t e = 0;
    for (size_t i = 1; i < n.members.size(); ++i) if (n.members[i].birth_tick < n.members[e].birth_tick) e = i;
    const Member me = n.members[e];
    const bool same = mix64(nh ^ 0x50414952ull) % 20 == 0;
    const int today = (int)((w.tick - town_year_begin(sid, w.tick)) / TICKS_PER_DAY);
    EntityId bh = 0; u32 bi = 0; u64 bk = ~0ull;
    for (EntityId hid : w.settlement(sid).households) {
        if (hid == nh || hid == parents) continue;
        const Household& h = w.household(hid);
        u32 grown = 0; Tick b1 = w.tick, b2 = w.tick;                 // the two eldest keep the house: nobody is taken from a marriage
        for (const Member& m : h.members) {
            grown += w.tick - m.birth_tick >= 18 * TICKS_PER_YEAR;
            if (m.birth_tick < b1) { b2 = b1; b1 = m.birth_tick; } else if (m.birth_tick < b2) b2 = m.birth_tick;
        }
        if (grown < 3) continue;
        const bool done = town_day_of(hid) <= today;                  // whose house has had its day this year: their year is reckoned, as the house's is
        for (u32 i = 0; i < h.members.size(); ++i) {
            const Member& m = h.members[i];
            const Tick age = w.tick - m.birth_tick, gap = m.birth_tick > me.birth_tick ? m.birth_tick - me.birth_tick : me.birth_tick - m.birth_tick;
            if (m.promoted_id || m.birth_tick <= b2 || age < 18 * TICKS_PER_YEAR || age >= 46 * TICKS_PER_YEAR || gap > 10 * TICKS_PER_YEAR || (m.sex == me.sex) != same) continue;
            const u64 k = (mix64(mix64(hid ^ nh) + (u64)m.birth_tick + m.twin_index) >> 1) | (done ? 0 : 1ull << 63);
            if (k >= bk) continue;
            if (can_have_children(w, h.members)) {                    // the only woman or man of a house stays: no house is left without children for a wedding
                std::vector<Member> left = h.members;
                left.erase(left.begin() + i);
                if (!can_have_children(w, left)) continue;
            }
            bk = k; bh = hid; bi = i;
        }
    }
    if (!bh) return 0;
    const Person p = w.member_person(bh, bi);
    if (!p.id) return 0;
    Household& h = w.household(bh);
    Member m = h.members[bi];
    h.members.erase(h.members.begin() + bi);
    m.role = w.household(nh).role;
    Household& house = w.household(nh);
    const bool before = can_have_children(w, house.members);
    house.members.push_back(m);
    if (!before && can_have_children(w, house.members)) house.flags |= HF_WED;
    return p.name_seed ? p.name_seed : 1;
}
} // namespace

void apply_command(World& w, const Command& c, const i64* ext) {
    if (c.op == OP_LEAGUE) { apply_league(w, c); return; }
    if (c.op == OP_FEAST) { apply_people(w, c, ext); return; }
    if (c.op == OP_DEBUG_HOST) {                                  // test setup only (Chronicle.debug_set_host_troops)
        if (c.target && id_type(c.target) == T_FACTION && id_index(c.target) < w.factions.size() && c.a[0]) {   // Chronicle.debug_declare_war
            Command dc{c.target, c.seq, OP_DECLARE_WAR, 0, (EntityId)c.a[0], {0, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(w, dc, nullptr);
            return;
        }
        if (c.target && id_type(c.target) == T_PARTY && id_index(c.target) < w.parties.size()) {
            Party& p = w.party(c.target);
            if ((p.flags & PTF_ALIVE) && p.kind == PK_ARMY && c.a[0] >= 40 && c.a[0] <= 100000) {
                p.troops = (u32)c.a[0]; p.strength = fx_mul(fx_from_int((i32)p.troops), p.morale); ++w.faction_gen;
            }
        }
        return;
    }
    if (c.op == OP_STRIKE) { apply_strike(w, c); return; }
    if (c.op == OP_ROAD_WEATHER) {                                // the host's sky over the players (§20.18)
        const i64 v = c.a[1], pass = v & 255, why = v >> 8 & 255, cart = v >> 16 & 65535, host = v >> 32 & 65535;
        if (c.issuer || (c.flags & CF_PLAYER) || c.a[0] < 0 || c.a[0] > 1) return;       // host/system input only
        if (!c.a[0]) { w.road_weather = RoadWeather{}; return; }
        if (pass >= RP_COUNT || cart > 10000 || host > 10000) return;
        if (why != CH_WEATHER && why != CH_MUD && why != CH_SNOW && why != CH_STORM) return;
        w.road_weather = RoadWeather{1, (u8)pass, (u8)why, (u16)cart, (u16)host, w.tick};
        return;
    }
    if (c.op == OP_P_BATTLE) { apply_player_battle(w, c); return; }
    if (c.op == OP_P_TAX) { apply_player_tax(w, c); return; }
    if (c.op == OP_P_TRIAL) { apply_player_trial(w, c); return; }
    if (c.op == OP_P_RIOT) { apply_player_riot(w, c); return; }
    if (c.op == OP_P_PLOT) { apply_player_plot(w, c); return; }
    if (c.op == OP_P_SEAT) { apply_player_seat(w, c); return; }
    if (c.op == OP_P_SUCCEED) { apply_player_succeed(w, c); return; }
    if (c.op >= OP_P_DIRECTIVE) { apply_directive(w, c); return; }
    if (c.op != OP_UPRISING) {                                    // OP_UPRISING (v2 politics) is applied below
        if (c.op >= OP_ANIMAL_SEASON) { apply_m4(w, c, ext); return; }
        if (c.op >= OP_P_TRAVEL) { apply_player(w, c, ext); return; }
        if (c.op >= OP_ECO_DAY) { if (apply_economy(w, c, ext) || apply_people(w, c, ext)) return; }
    }
    switch (c.op) {
    case OP_NUDGE_TRAIT: {                            // journaled debug input (§16.3 divergence gate)
        EntityId pid = c.target;
        if (!pid) {                                   // alias: ruler of realm #a3 (or first alive realm)
            EntityId f = make_id(T_FACTION, (u64)(c.a[3] > 0 ? c.a[3] : 1));
            if (id_index(f) >= w.factions.size() || !faction_alive(w, f))
                for (auto& x : w.factions) if (x.flags & FF_ALIVE) { f = x.id; break; }
            pid = w.faction(f).leader;
        }
        if (!w.person_exists(pid)) return;
        Person& p = w.person(pid);
        i32 t = (i32)c.a[0];
        if (t < 0 || t >= NUM_TRAITS) return;
        i32 v = p.traits[t] + (i32)c.a[1];
        p.traits[t] = (i8)(v < -100 ? -100 : (v > 100 ? 100 : v));
        w.emit(EK_DEBUG_NUDGE, p.residence, {{pid, AR_TARGET}}, 0, 0, fx_from_int((i32)c.a[1]), F(1, 2), t, c.a[1], 0, EO_PLAYER);
        return;
    }
    // OP_ECO_STOCK, OP_ECO_INDICES and OP_TRADE are retired (3-good economy, M0); see OP_ECO_DAY.
    case OP_HOUSEHOLD_YEAR: {
        Household& h0 = w.household(c.target);
        if (!(h0.flags & HF_ALIVE)) return;
        const u32 dmask = (u32)c.a[0], births = (u32)c.a[1] & 0xFF, sexbits = (u32)c.a[1] >> 8, smask = (u32)c.a[2];
        const EntityId hid = h0.id, sid = h0.settlement;
        const TagId hrole = h0.role;
        // A player's town tells of it (EK_TOWN_*): who they were, before the house is another. Nothing is drawn, nobody gets a row.
        struct Told { u16 kind; u64 seed; i64 what; };
        std::vector<Told> told;
        const bool tell = (c.a[3] >> 32) & 1;
        if (tell) {
            const u32 nm = (u32)h0.members.size();
            int eldest = -1; u32 out = 0;
            for (u32 i = 0; i < nm; ++i) {
                if (dmask & (1u << i)) {
                    const Person p = w.member_person(hid, i);
                    if (p.id) told.push_back({EK_TOWN_DEATH, p.name_seed, (i64)w.age_years(p.birth_tick) | ((i64)p.sex << 8) | (1ll << 16)});
                } else if (smask & (1u << i)) { ++out; if (eldest < 0 || h0.members[i].birth_tick < h0.members[(size_t)eldest].birth_tick) eldest = (int)i; }
            }
            if (eldest >= 0) {
                const Person p = w.member_person(hid, (u32)eldest);
                if (p.id) told.push_back({EK_TOWN_HOUSE, p.name_seed, (i64)w.age_years(p.birth_tick) | ((i64)p.sex << 8) | ((i64)out << 16)});
            }
        }
        std::vector<Member>& moved = w.scratch_moved;
        moved.clear();
        if (dmask || smask) {
            u32 wr = 0;
            const u32 nm = (u32)h0.members.size();
            for (u32 i = 0; i < nm; ++i) {
                if (dmask & (1u << i)) continue;
                if (smask & (1u << i)) moved.push_back(h0.members[i]);
                else { if (wr != i) h0.members[wr] = h0.members[i]; ++wr; }
            }
            h0.members.resize(wr);
        }
        for (u32 b = 0; b < births && h0.members.size() < MAX_MEMBERS; ++b)
            h0.members.push_back(Member{w.tick, (u8)b, (u8)((sexbits >> b) & 1), 0, hrole, 0, 0});
        if (tell && births) {
            for (u32 i = 0; i < h0.members.size(); ++i) if (h0.members[i].birth_tick == w.tick) {
                const Person p = w.member_person(hid, i);
                if (p.id) told.push_back({EK_TOWN_BIRTH, p.name_seed, ((i64)p.sex << 8) | ((i64)births << 16)});
                if (births > 1) break;                                    // two at once are one piece of news
            }
        }
        EntityId new_house = 0;
        const bool empty_now = h0.members.empty();
        if (!moved.empty()) {
            u8 good = (u8)c.a[3];
            EntityId nh = w.spawn_household(sid, role_of_good(good), good);          // invalidates h0
            Household& n = w.household(nh);
            new_house = nh;
            n.members = moved;
            for (auto& m : n.members) m.role = n.role;
            n.food = fx_from_int(10);
            if (tell) {                                    // a player's town: who moves out does so with somebody (§20.23)
                const u64 with = partner_for(w, sid, nh, hid);
                for (Told& x : told) if (with && x.kind == EK_TOWN_HOUSE) x.seed |= with << 32;
            }
        }
        if (empty_now) {
            w.household(hid).flags &= ~HF_ALIVE;
            auto& v = w.settlement(sid).households;
            auto it = std::lower_bound(v.begin(), v.end(), hid);
            if (it != v.end() && *it == hid) v.erase(it);
            roof_freed(w, sid);
        }
        const u8 new_trade = (u8)((c.a[3] >> 8) & 0xFF);
        bool retrade = false;
        if (new_trade && !empty_now) {                     // economy.model=living: the household takes up another trade
            Household& hh = w.household(hid);
            if ((hh.flags & HF_ALIVE) && new_trade - 1 < NUM_GOODS && hh.good != new_trade - 1) {
                hh.good = (u8)(new_trade - 1); hh.role = role_of_good(hh.good);
                for (auto& m : hh.members) if (!m.promoted_id) m.role = hh.role;
                retrade = true;
            }
        }
        for (const Told& e : told)
            w.emit(e.kind, sid, {{sid, AR_WITNESS}, {hid, AR_AGENT}, {e.kind == EK_TOWN_HOUSE ? new_house : 0, AR_TARGET}}, 0, 0, FX_ONE, F(4, 100), (i64)e.seed, e.what);
        touch(w, sid, (births > 0 && w.household(hid).members.size() >= 6) || !moved.empty() || empty_now || retrade);
        return;
    }
    case OP_MIGRATE: {
        Household& h = w.household(c.target);
        EntityId dest = (EntityId)c.a[0];
        if (!(h.flags & HF_ALIVE) || h.settlement != c.issuer || h.members.empty()) return;
        for (auto& m : h.members) if (m.promoted_id) return;          // promoted members stay (M1 rule)
        auto& v = w.settlement(h.settlement).households;
        auto it = std::lower_bound(v.begin(), v.end(), h.id);
        if (it != v.end() && *it == h.id) v.erase(it);
        roof_freed(w, h.settlement);
        Settlement& d = w.settlement(dest);
        h.settlement = dest; h.household_slot = d.next_household_slot++;
        w.on_household_migrated(h.id, c.issuer, dest);
        d.households.insert(std::lower_bound(d.households.begin(), d.households.end(), h.id), h.id);
        touch(w, c.issuer); touch(w, dest);
        return;
    }
    case OP_PERSON_DIES: {
        Person& p = w.person(c.target);
        if (!(p.flags & PF_ALIVE)) return;
        EventId ev = w.emit(EK_DEATH, p.residence, {{p.id, AR_VICTIM}, {p.liege, AR_WITNESS}}, c.cause, 0, FX_ONE,
                            importance_of_death(w, p), w.age_years(p.birth_tick), p.role);
        w.kill_person(p.id, ev);
        return;
    }
    case OP_SET_OPINION: {
        Person& p = w.person(c.issuer);
        if (!(p.flags & PF_ALIVE)) return;
        bool liege = p.liege && faction_alive(w, p.liege) && w.faction(p.liege).leader == c.target;
        w.set_opinion(p, c.target, (i16)c.a[0], liege ? BOND_LIEGE : 0);
        return;
    }
    case OP_FORM_PLOT: {
        Person& p = w.person(c.issuer);
        if (!(p.flags & PF_ALIVE) || p.liege != c.target || p.plot || !faction_alive(w, c.target)) return;
        if (w.faction(c.target).plot || w.faction(c.target).leader == p.id) return;
        open_plot(w, p.id, c.target, c.cause, EK_PLOT_FORMED);
        w.events.back().payload[0] = c.a[0];                      // Grudge: the wrong it began with (§20.22), its event the first cause
        return;
    }
    case OP_JOIN_PLOT: {
        Person& p = w.person(c.issuer);
        Situation& s = w.situation(c.target);
        if (!(p.flags & PF_ALIVE) || p.plot || s.state != SS_OPEN || p.liege != s.subjects[0]) return;
        p.plot = s.id;
        w.set_opinion(p, s.wanting[0], (i16)std::max<i32>(w.opinion(p, s.wanting[0]), 300));
        w.emit(EK_PLOT_JOINED, p.residence, {{p.id, AR_AGENT}, {s.wanting[0], AR_BENEFICIARY}}, s.event, 0, FX_ONE, F(1, 10), 0, 0, EF_SECRET);
        return;
    }
    case OP_LEAVE_PLOT: {
        Person& p = w.person(c.issuer);
        Situation& s = w.situation(c.target);
        if (p.plot != s.id || s.state != SS_OPEN) return;
        if (s.wanting[0] == p.id) {
            w.emit(EK_PLOT_ABANDONED, p.residence, {{p.id, AR_AGENT}}, s.event, 0, FX_ONE, F(2, 10), 0, 0, EF_SECRET);
            close_plot(w, s.id);
        } else p.plot = 0;
        return;
    }
    case OP_DECLARE_REVOLT: {
        Situation& s = w.situation(c.target);
        EntityId lid = s.wanting[0], old = s.subjects[0];
        if (s.state != SS_OPEN || lid != c.issuer || !faction_alive(w, old)) return;
        if (!(w.person(lid).flags & PF_ALIVE) || w.person(lid).liege != old || w.faction(old).leader == lid) return;
        // Lands of the conspirators: whole provinces for governors, the home town otherwise.
        std::vector<EntityId> members, lands;
        EntityId plot_id = s.id;
        w.each_faction_living(old, [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.plot == plot_id) members.push_back(p.id); });
        for (EntityId m : members) {
            const Person& p = w.person(m);
            if (p.office) { for (EntityId st : w.province(p.office).settlements) if (w.settlement(st).owner == old) lands.push_back(st); }
            else if (w.settlement(p.residence).owner == old) lands.push_back(p.residence);
        }
        std::sort(lands.begin(), lands.end()); lands.erase(std::unique(lands.begin(), lands.end()), lands.end());
        lands.erase(std::remove(lands.begin(), lands.end(), w.faction(old).capital), lands.end());
        if (lands.empty()) { close_plot(w, plot_id); return; }
        u32 pop_before = w.realm_population(old), pop_lands = 0;
        EntityId capital = lands[0];
        for (EntityId st : lands) {
            pop_lands += w.settlement(st).population;
            if (w.settlement(st).population > w.settlement(capital).population) capital = st;
        }
        Faction nf;
        nf.id = make_id(T_FACTION, w.factions.size() + 1);
        nf.flags = FF_ALIVE; nf.created = w.tick; nf.kind = FK_REALM;
        nf.name_seed = (u32)(rng(w.R, nf.id, Stream::WG_Factions, 0, 0) >> 32);   // genesis: entity = id, key = 0
        nf.culture = w.person(lid).culture; nf.leader = lid;
        nf.lineage_seed = w.person(lid).lineage_seed; nf.parent_seed = w.faction(old).name_seed;   // NameRef v0.3
        nf.government = w.faction(old).government; nf.succession_law = w.faction(old).succession_law;
        nf.legitimacy = F(45, 100); nf.cohesion = F(75, 100);
        nf.capital = capital; nf.origin = old;
        w.factions.push_back(nf);                                   // invalidates Faction refs
        ++w.faction_gen;
        EventId ev = w.emit(EK_REVOLT, capital, {{nf.id, AR_AGENT}, {old, AR_VICTIM}, {lid, AR_AGENT}}, w.situation(plot_id).event,
                            w.faction(old).last_succession, FXR(pop_lands, pop_before ? pop_before : 1), FX_ONE,
                            (i64)lands.size(), (i64)members.size());
        for (EntityId m : members) {                                 // conspirators follow the new crown
            Person& p = w.person(m);
            w.set_person_liege(p, nf.id); p.plot = 0;
            if (!std::binary_search(lands.begin(), lands.end(), p.residence)) { w.set_person_residence(p, capital); p.location = capital; }
        }
        Person& lead = w.person(lid);
        lead.role = ROLE_RULER; w.set_person_residence(lead, capital); lead.location = capital;
        for (EntityId st : lands) w.set_settlement_owner(st, nf.id, ev);
        Faction& o = w.faction(old);
        fxl share = o.treasury > 0 ? fxl_mul(o.treasury, FXR(pop_lands, pop_before ? pop_before : 1)) : 0;
        o.treasury -= share;
        o.claims.insert(std::lower_bound(o.claims.begin(), o.claims.end(), nf.id), nf.id);
        o.legitimacy = fx_max(0, fx_sub(o.legitimacy, F(1, 10)));
        o.cohesion = fx_min(FX_ONE, fx_add(o.cohesion, F(15, 100)));
        close_plot(w, plot_id);
        Faction& n = w.faction(nf.id);
        n.treasury = share;
        n.heir = 0;
        {
            EntityId kid = 0; Tick bt = 0;                          // the rebel's eldest child, else a new heir
            w.each_living([&](const Person& p) { if ((p.flags & PF_ALIVE) && p.parent == lid && (!kid || p.birth_tick < bt)) { kid = p.id; bt = p.birth_tick; } });
            if (kid) { w.faction(nf.id).heir = kid; Person& k = w.person(kid); w.set_person_liege(k, nf.id); w.set_person_residence(k, capital); if (k.role != ROLE_CHILD) k.role = ROLE_HEIR; }
            else w.faction(nf.id).heir = w.spawn_person(capital, nf.id, ROLE_HEIR, lid, w.tick - 10 * TICKS_PER_YEAR, w.person(lid).spouse);
        }
        for (size_t i = 0; i < w.provinces.size(); ++i) if (w.provinces[i].owner == nf.id) w.appoint_governor(w.provinces[i].id, ev);
        w.witness(ev);
        w.queue_reaction(old, ev, RK_RESPOND_REVOLT);
        return;
    }
    case OP_UPRISING: {                                           // v2: a town throws off its lord and stands free
        const EntityId old = c.issuer, sid = c.target;
        if (!faction_alive(w, old) || w.settlement(sid).owner != old || w.faction(old).capital == sid) return;
        if (w.faction(old).settlements.size() < 2) return;
        Faction nf;
        nf.id = make_id(T_FACTION, w.factions.size() + 1);
        nf.flags = FF_ALIVE; nf.created = w.tick; nf.kind = FK_REALM;
        nf.name_seed = (u32)(rng(w.R, nf.id, Stream::WG_Factions, 0, 0) >> 32);   // genesis: entity = id, key = 0
        nf.culture = w.settlement(sid).culture;
        nf.parent_seed = w.faction(old).name_seed;
        nf.legitimacy = F(40, 100); nf.cohesion = F(80, 100);
        nf.capital = sid; nf.origin = old;
        // The town's leader: its most famous free notable of the old allegiance, else a new one.
        EntityId lid = 0; fx best = FX_MIN; const EntityId oldr = w.faction(old).leader, oldh = w.faction(old).heir;
        w.each_settlement_living(sid, [&](const Person& p) {
            if (!(p.flags & PF_ALIVE) || p.residence != sid || p.liege != old || p.id == oldr || p.id == oldh || p.role == ROLE_CHILD) return;
            if (p.fame > best || (p.fame == best && p.id < lid)) { best = p.fame; lid = p.id; }
        });
        w.factions.push_back(nf);                                    // invalidates Faction refs
        ++w.faction_gen;
        if (!lid) lid = w.spawn_person(sid, nf.id, ROLE_NOBLE, 0, w.tick - 35 * TICKS_PER_YEAR);
        w.faction(nf.id).leader = lid;
        {   // Who led the rising decides what it founds: a governor or noble claimant founds a house of their own
            // (a principality or duchy by name), a priest a holy see, the burghers a free city.
            const Person& pl = w.person(lid);
            Faction& n0 = w.faction(nf.id);
            if (pl.office || pl.role == ROLE_NOBLE || pl.role == ROLE_HEIR) { n0.government = GOV_MONARCHY; n0.succession_law = SUCC_PRIMOGENITURE; n0.culture = pl.culture; }
            else if (pl.role == ROLE_PRIEST) { n0.government = GOV_THEOCRACY; n0.succession_law = SUCC_ELECTIVE; }
            else { n0.government = GOV_FREE_CITY; n0.succession_law = SUCC_ELECTIVE; }
        }
        w.faction(nf.id).lineage_seed = w.person(lid).lineage_seed;
        EventId ev = w.emit(EK_REVOLT, sid, {{nf.id, AR_AGENT}, {old, AR_VICTIM}, {lid, AR_AGENT}}, w.P.politics_living ? town_grievance(w, sid, old) : 0, 0,
                            FXR(w.settlement(sid).population, std::max<u32>(1, w.realm_population(old))), FX_ONE, 1, 0);
        w.set_settlement_owner(sid, nf.id, ev);
        if (c.a[0] > 0) {                                            // its neighbours go with it, nearest first, never the capital
            const u32 at = (u32)id_index(w.settlement(sid).province);
            std::vector<std::pair<u32, EntityId>> near;
            for (EntityId x : w.faction(old).settlements)
                if (x != w.faction(old).capital && !w.settlement(x).besieger) near.push_back({w.province_hops[at][id_index(w.settlement(x).province)], x});
            std::sort(near.begin(), near.end());
            for (size_t i = 0; i < near.size() && i < (size_t)c.a[0]; ++i) w.set_settlement_owner(near[i].second, nf.id, ev);
        }
        Person& lead = w.person(lid);
        w.set_person_liege(lead, nf.id); lead.role = ROLE_RULER; lead.plot = 0;
        w.faction(nf.id).heir = w.spawn_person(sid, nf.id, ROLE_HEIR, lid, w.tick - 10 * TICKS_PER_YEAR, lead.spouse);
        Faction& o = w.faction(old);
        o.claims.insert(std::lower_bound(o.claims.begin(), o.claims.end(), nf.id), nf.id);
        o.legitimacy = fx_max(0, fx_sub(o.legitimacy, F(5, 100)));
        for (size_t i = 0; i < w.provinces.size(); ++i) if (w.provinces[i].owner == nf.id) w.appoint_governor(w.provinces[i].id, ev);
        w.witness(ev);
        w.queue_reaction(old, ev, RK_RESPOND_REVOLT);
        return;
    }
    case OP_FACTION_STATS: {
        Faction& f = w.faction(c.target);
        if (!(f.flags & FF_ALIVE)) return;
        if (c.flags == 1) { f.treasury = c.a[0]; return; }
        f.cohesion = (fx)c.a[0]; f.legitimacy = (fx)c.a[1];
        f.admin_capacity = (fx)(u32)(u64)c.a[2]; f.admin_load = (fx)(u32)((u64)c.a[2] >> 32);
        f.war_weariness = (fx)c.a[3];
        ++w.faction_gen;
        return;
    }
    case OP_DECLARE_WAR: {
        EntityId a = c.issuer, b = c.target;
        if (a == b || !faction_alive(w, a) || !faction_alive(w, b) || w.at_war(a, b) || (w.pacted(a, b) && !c.cause)) return;
        const EventId why = c.cause || !w.P.politics_living ? c.cause : war_grievance(w, a, b);   // cloud U: "why" has an answer
        EventId ev = w.emit(EK_WAR_DECLARED, w.faction(b).capital, {{a, AR_AGENT}, {b, AR_TARGET}, {w.faction(a).leader, AR_AGENT}},
                            why, 0, FX_ONE, F(9, 10));
        auto add = [&](EntityId x, EntityId y) {
            auto& v = w.faction(x).wars;
            War war{y, 0, w.tick, ev};
            v.insert(std::lower_bound(v.begin(), v.end(), war, [](const War& p, const War& q) { return p.other < q.other; }), war);
        };
        add(a, b); add(b, a);
        w.witness(ev);
        war_brought(w, a, b, ev);                                 // players.cpp: a war on a player's realm (cloud U)
        return;
    }
    case OP_MAKE_PEACE: {
        EntityId a = c.issuer, b = c.target;
        if (!faction_alive(w, a) || !faction_alive(w, b) || !w.at_war(a, b)) return;
        if (!w.directives.empty()) drop_war_directives(w, a, b);   // a decree war ends with its peace (cloud U); while the war still stands
        w.end_war(a, b);
        if (w.P.politics_living) {
            // Roads up 4 and 6 (sys_politics.cpp), the loop back: a claim is pressed by one war. At the peace each
            // side gives up its claim on the other, so a claim drives a war, not a feud without end.
            for (EntityId x : {a, b}) {
                auto& cl = w.faction(x).claims;
                cl.erase(std::remove(cl.begin(), cl.end(), x == a ? b : a), cl.end());
            }
        }
        // a0: a make-peace directive behind the treaty (its PolicyEnacted event, the second cause), else 0.
        EventId ev = w.emit(EK_PEACE, w.faction(a).capital, {{a, AR_AGENT}, {b, AR_TARGET}}, c.cause, (EventId)c.a[0], FX_ONE, F(7, 10));
        w.witness(ev);
        return;
    }
    case OP_RAISE_ARMY: {
        if (!faction_alive(w, c.issuer) || party_alive(w, w.faction(c.issuer).army) || w.faction(c.issuer).wars.empty()) return;
        raise_realm_army(w, c.issuer, (u32)c.a[0], c.cause);
        return;
    }
    case OP_ANNEX: {
        EntityId a = c.issuer, b = c.target;
        if (!faction_alive(w, a) || !faction_alive(w, b) || w.at_war(a, b)) return;
        if (w.realm_population(b) * 4 >= w.realm_population(a)) return;
        if (w.is_player(w.faction(b).leader)) return;             // a player's crown is not signed away behind their back
        EventId ev = w.emit(EK_ANNEXED, w.faction(b).capital, {{a, AR_AGENT}, {b, AR_VICTIM}}, 0, 0, FX_ONE, F(9, 10),
                            (i64)w.faction(b).settlements.size());
        std::vector<EntityId> lands = w.faction(b).settlements;
        for (EntityId st : lands) w.set_settlement_owner(st, a, ev);
        w.witness(ev);
        return;
    }
    case OP_REVEAL_PLOT: {
        Situation& s = w.situation(c.target);
        EntityId f = c.issuer, lid = s.wanting[0];
        if (s.state != SS_OPEN || s.subjects[0] != f || !faction_alive(w, f)) return;
        // A player's act that gave the plot away (c.cause, §20.12) leads the chain (why: the act, then the plot).
        EventId ev = w.emit(EK_PLOT_REVEALED, w.person(lid).residence, {{f, AR_AGENT}, {lid, AR_VICTIM}}, c.cause ? c.cause : s.event,
                            c.cause ? s.event : 0, FX_ONE, F(6, 10));
        if (c.a[1]) {                                            // a player's plot (§20.12): who told, and how it came out
            Event& re = w.events.back();
            re.actors[2] = Actor{(EntityId)c.a[1], AR_WITNESS};
            re.subkind = (TagId)c.a[2];
            if (w.is_player((EntityId)c.a[1])) re.flags |= EF_PLAYER;
        }
        std::vector<EntityId> members;
        EntityId plot_id = s.id;
        w.each_faction_living(f, [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.plot == plot_id) members.push_back(p.id); });
        close_plot(w, plot_id);
        w.witness(ev);
        EntityId ruler = w.faction(f).leader;
        for (EntityId m : members) {
            Person& p = w.person(m);
            if (ruler) w.set_opinion(p, ruler, (i16)std::max<i32>(-1000, w.opinion(p, ruler) - 150));
        }
        if (plot_reveal_players(w, f, plot_id, ev, members, lid)) return;   // players.cpp: a player's fate goes by standing
        if (c.a[0]) {                                            // the gallows (a dark, remembered event)
            EventId ex = w.emit(EK_EXECUTION, w.faction(f).capital, {{lid, AR_VICTIM}, {ruler, AR_AGENT}}, ev, 0, FX_ONE, F(6, 10),
                                0, 0, EF_GORE);
            w.remember_wrong(ex, f);
            w.witness(ex);
            w.kill_person(lid, ex);
        } else {
            Person& p = w.person(lid);
            EntityId office = p.office;
            w.set_person_liege(p, 0); p.office = 0; p.flags |= PF_OUTLAW;
            w.emit(EK_EXILE, p.residence, {{lid, AR_VICTIM}, {ruler, AR_AGENT}}, ev, 0, FX_ONE, F(4, 10));
            if (office) w.appoint_governor(office, ev);
        }
        return;
    }
    case OP_SUCCEED: {
        EntityId fid = c.target;
        if (!faction_alive(w, fid)) return;
        EntityId pick = (EntityId)c.a[0], old = w.faction(fid).leader;
        if (pick && (!(w.person(pick).flags & PF_ALIVE) || w.person(pick).liege != fid)) pick = 0;
        // Roads up 4 (politics.model=living, sys_politics.cpp): claims by marriage. A realm bound to this one by a
        // marriage pact whose ruler (or the ruler's spouse) is a child of the late ruler descends from them. With
        // no heir of the blood at home (neither the named heir nor the late ruler's own child takes the throne),
        // that realm takes this one whole (a union); otherwise it gains a claim on it.
        EntityId kin_realm = 0, kin = 0; EventId kin_pact = 0;
        if (w.P.politics_living && old) {
            for (auto& t : w.faction(fid).treaties) {
                if (t.kind != TK_MARRIAGE_PACT || !faction_alive(w, t.other) || !w.faction(t.other).leader) continue;
                const Person& rb = w.person(w.faction(t.other).leader);
                EntityId k = rb.parent == old ? rb.id : (rb.spouse && w.person_exists(rb.spouse) && w.person(rb.spouse).parent == old ? rb.spouse : 0);
                if (k) { kin_realm = t.other; kin = k; kin_pact = t.cause; break; }
            }
            const bool blood_home = pick && (pick == w.faction(fid).heir || w.person(pick).parent == old);
            // The great houses will not hand the throne to a realm the union would make feared: past
            // fear_share of the world's towns the descendant's realm gains only the claim.
            u32 held = 0;
            for (auto& g : w.factions) if (g.flags & FF_ALIVE) held += (u32)g.settlements.size();
            const bool too_great = kin_realm && FXR((i64)(w.faction(kin_realm).settlements.size() + w.faction(fid).settlements.size()),
                                                    held ? held : 1) > w.P.fear_share;
            if (kin_realm && !blood_home && !too_great && !w.at_war(fid, kin_realm)) {
                EventId ue = w.emit(EK_INHERITANCE, w.faction(fid).capital, {{kin_realm, AR_BENEFICIARY}, {fid, AR_VICTIM}, {kin, AR_AGENT}, {old, AR_VICTIM}},
                                    c.cause, kin_pact, FX_ONE, F(8, 10), (i64)w.faction(fid).settlements.size());
                w.events.back().subkind = IK_UNION;
                w.witness(ue);
                std::vector<EntityId> lands = w.faction(fid).settlements;
                for (EntityId st : lands) w.set_settlement_owner(st, kin_realm, ue);     // the last one ends the realm
                return;
            }
        }
        if (!pick) pick = w.spawn_person(w.faction(fid).capital, fid, ROLE_NOBLE, 0, w.tick - 30 * TICKS_PER_YEAR);
        Faction& f = w.faction(fid);
        bool by_heir = pick == f.heir;
        f.leader = pick;
        if (by_heir) f.heir = 0;
        Person& r = w.person(pick);
        r.role = ROLE_RULER; r.plot = 0;
        f.legitimacy = fx_max(0, fx_sub(f.legitimacy, by_heir ? F(3, 100) : F(10, 100)));
        ++w.faction_gen;
        EventId ev = w.emit(EK_SUCCESSION, f.capital, {{fid, AR_TARGET}, {pick, AR_BENEFICIARY}, {old, AR_VICTIM}}, c.cause, 0,
                            FX_ONE, F(6, 10), by_heir ? 0 : 1);
        w.faction(fid).last_succession = ev;
        if (const EntityId rv = (EntityId)c.a[2]) if (rv != pick && w.person_alive(rv) && w.person(rv).liege == fid) w.events.back().actors[3] = Actor{rv, AR_VICTIM};
        w.remember_wrong(ev, fid);                                // the late ruler's blood, set aside (§20.22)
        if (w.P.politics_living) w.witness(ev);                   // the realm's notables remember it (§20.15)
        if (kin_realm && faction_alive(w, kin_realm)) {
            auto& cl = w.faction(kin_realm).claims;
            if (!std::binary_search(cl.begin(), cl.end(), fid)) {
                cl.insert(std::lower_bound(cl.begin(), cl.end(), fid), fid);
                EventId ce = w.emit(EK_INHERITANCE, w.faction(fid).capital, {{kin_realm, AR_AGENT}, {fid, AR_TARGET}, {kin, AR_BENEFICIARY}, {old, AR_VICTIM}},
                                    ev, kin_pact, FX_ONE, F(5, 10));
                w.events.back().subkind = IK_CLAIM;
                w.witness(ce);
            }
        }
        {
            // Primogeniture: the new ruler's eldest living child; otherwise a younger kinsman.
            EntityId kid = 0; Tick bt = 0;
            w.each_faction_living(fid, [&](const Person& p) { if ((p.flags & PF_ALIVE) && p.parent == pick && p.liege == fid && (!kid || p.birth_tick < bt)) { kid = p.id; bt = p.birth_tick; } });
            EntityId h0 = w.faction(fid).heir;
            if (kid && kid != h0) {
                if (h0 && w.person_exists(h0) && w.person(h0).role == ROLE_HEIR) w.person(h0).role = ROLE_NOBLE;
                w.faction(fid).heir = kid;
                if (w.person(kid).role != ROLE_CHILD) w.person(kid).role = ROLE_HEIR;
            } else if (!h0) {
                EntityId h = w.spawn_person(w.person(pick).residence, fid, ROLE_HEIR, pick, w.tick - 8 * TICKS_PER_YEAR, w.person(pick).spouse);
                w.faction(fid).heir = h;
            }
        }
        EntityId cl = (EntityId)c.a[1];
        if (cl && cl != pick && (w.person(cl).flags & PF_ALIVE) && w.person(cl).liege == fid && !w.faction(fid).plot) {
            w.faction(fid).legitimacy = fx_max(0, fx_sub(w.faction(fid).legitimacy, F(1, 10)));
            open_plot(w, cl, fid, ev, EK_SUCCESSION_CRISIS);
        }
        return;
    }
    case OP_FOUND_COLONY: {                                       // S10: a charter for the free holds of a province
        Settlement& s0 = w.settlement(c.target);
        EntityId lid = (EntityId)c.a[0], sid = s0.id;
        if (s0.owner || !lid || !w.person_exists(lid)) return;
        {
            const Person& L = w.person(lid);
            if (!(L.flags & PF_ALIVE) || L.liege || L.residence != sid || (L.flags & PF_OUTLAW)) return;
        }
        std::vector<EntityId> lands;
        for (EntityId st : w.province(s0.province).settlements) if (!w.settlement(st).owner) lands.push_back(st);
        // No charter covers more than the world's own rule lets one realm hold: the holds past it stay free (cloud PR, 2026-12-24).
        while ((i32)lands.size() > w.towns_allowed()) lands.erase(lands.back() == sid ? lands.end() - 2 : lands.end() - 1);
        u32 pop_lands = 0;
        for (EntityId st : lands) pop_lands += w.settlement(st).population;
        Faction nf;
        nf.id = make_id(T_FACTION, w.factions.size() + 1);
        nf.flags = FF_ALIVE; nf.created = w.tick; nf.kind = FK_REALM;
        nf.name_seed = (u32)(rng(w.R, nf.id, Stream::WG_Factions, 0, 0) >> 32);   // genesis: entity = id, key = 0
        nf.culture = w.person(lid).culture; nf.leader = lid;
        nf.lineage_seed = w.person(lid).lineage_seed;              // NameRef v0.3; a colony has no parent realm
        nf.government = 3;                                          // colony charter
        nf.succession_law = w.P.succ_primo ? SUCC_PRIMOGENITURE : SUCC_ELECTIVE;
        nf.legitimacy = F(5, 10); nf.cohesion = F(8, 10);
        nf.capital = sid;
        nf.treasury = fxl_mul(fxl_from_int(pop_lands), w.P.starting_wealth);
        w.factions.push_back(nf);                                   // invalidates Faction refs
        ++w.faction_gen;
        EventId ev = w.emit(EK_COLONY_FOUNDED, sid, {{nf.id, AR_AGENT}, {lid, AR_AGENT}}, 0, 0, FX_ONE, F(8, 10),
                            (i64)lands.size(), (i64)pop_lands);
        Person& lead = w.person(lid);
        lead.role = ROLE_RULER; lead.office = w.settlement(sid).province;
        for (EntityId st : lands) w.set_settlement_owner(st, nf.id, ev);
        {
            EntityId kid = 0; Tick bt = 0;                          // the founder's eldest child, else a kinsman
            w.each_living([&](const Person& p) { if ((p.flags & PF_ALIVE) && p.parent == lid && (!kid || p.birth_tick < bt)) { kid = p.id; bt = p.birth_tick; } });
            if (kid) { w.faction(nf.id).heir = kid; Person& k = w.person(kid); w.set_person_liege(k, nf.id); if (k.role != ROLE_CHILD) k.role = ROLE_HEIR; }
            else w.faction(nf.id).heir = w.spawn_person(sid, nf.id, ROLE_HEIR, lid, w.tick - 10 * TICKS_PER_YEAR, w.person(lid).spouse);
        }
        w.witness(ev);
        return;
    }
    case OP_JOIN_COLONY: {                                        // S10: a free hold swears fealty
        if (!faction_alive(w, c.issuer) || w.settlement(c.target).owner) return;
        EventId ev = w.emit(EK_COLONY_JOINED, c.target, {{c.issuer, AR_AGENT}, {c.target, AR_TARGET}}, 0, 0, FX_ONE, F(5, 10),
                            (i64)w.settlement(c.target).population);
        w.set_settlement_owner(c.target, c.issuer, ev);
        w.witness(ev);
        return;
    }
    case OP_RESPOND_REVOLT: {                                     // recognise the rebels' independence
        Faction& f = w.faction(c.issuer);
        if (!(f.flags & FF_ALIVE)) return;
        f.claims.erase(std::remove(f.claims.begin(), f.claims.end(), c.target), f.claims.end());
        w.emit(EK_REVOLT_RECOGNISED, f.capital, {{c.issuer, AR_AGENT}, {c.target, AR_BENEFICIARY}}, c.cause, 0, FX_ONE, F(8, 10));
        return;
    }
    case OP_INJECTOR: {
        Province& pv = w.province(c.target);
        if (c.a[0] == 0) {
            EventId ev = w.emit(EK_PLAGUE, pv.capital, {{pv.id, AR_VICTIM}}, 0, 0, FX_ONE, F(6, 10), 0, 0, EF_GORE, EO_INJECTOR);
            w.province(c.target).plague_until = w.tick + c.a[1]; w.province(c.target).plague_event = ev;
            if (w.P.politics_living) w.witness(ev);               // §20.15
        } else if (c.a[0] == 1) {
            EventId ev = w.emit(EK_DROUGHT, pv.capital, {{pv.id, AR_VICTIM}}, 0, 0, FX_ONE, F(4, 10), 0, 0, 0, EO_INJECTOR);
            w.province(c.target).drought_until = w.tick + c.a[1]; w.province(c.target).drought_event = ev;
        } else if (c.a[0] == INK_MONSTER_MIGRATION) {
            beasts_migrate(w, c.target);
        } else if (c.a[0] == INK_PROPHET) {
            prophet_arises(w, c.target);
        } else {
            Settlement& s = w.settlement((EntityId)c.a[1]);
            s.yield[GOOD_METAL] = fx_add(s.yield[GOOD_METAL], F(1, 2));
            s.land[GOOD_METAL] += 20;
            w.emit(EK_ORE_STRIKE, s.id, {{s.id, AR_BENEFICIARY}}, 0, 0, F(1, 2), F(3, 10), 0, 0, 0, EO_INJECTOR);
        }
        return;
    }
    case OP_ARMY_MOVE: {
        Party& a = w.party(c.issuer);
        if (!(a.flags & PTF_ALIVE)) return;
        a.x = (i32)c.a[0]; a.z = (i32)c.a[1];
        return;
    }
    case OP_ARMY_TARGET: {
        Party& a = w.party(c.issuer);
        if (a.flags & PTF_ALIVE) a.goal = c.target;
        return;
    }
    case OP_BATTLE: {
        Party& a = w.party(c.issuer);
        Party& b = w.party(c.target);
        if (!(a.flags & PTF_ALIVE) || !(b.flags & PTF_ALIVE) || !w.at_war(a.owner, b.owner)) return;
        if ((a.flags | b.flags) & PTF_IN_BUBBLE) return;             // fought as an instanced battle (OP_P_BATTLE)
        // Strength = troops x morale x luck x the commander (Bold presses, Wits manoeuvres; §7.1).
        fxl pa = fxl_mul(fxl_mul(fxl_mul(fxl_from_int(a.troops), a.morale), fx_add(FX_ONE, (fx)c.a[0])), command_mult(w, a));
        fxl pb = fxl_mul(fxl_mul(fxl_mul(fxl_from_int(b.troops), b.morale), fx_add(FX_ONE, (fx)c.a[1])), command_mult(w, b));
        bool a_wins = pa >= pb;
        Party& win = a_wins ? a : b;
        Party& lose = a_wins ? b : a;
        u32 lw = win.troops * 15 / 100, ll = lose.troops * 45 / 100;
        win.troops -= lw; lose.troops -= ll;
        win.morale = fx_min(F(12, 10), fx_add(win.morale, F(5, 100)));
        lose.morale = fx_max(F(2, 10), fx_sub(lose.morale, F(3, 10)));
        win.strength = fx_mul(fx_from_int(win.troops), win.morale);
        lose.strength = fx_mul(fx_from_int(lose.troops), lose.morale);
        const Settlement& home = w.settlement(lose.home);
        i64 dx = home.x - lose.x, dz = home.z - lose.z, d = (i64)isqrt_u64((u64)(dx * dx + dz * dz));
        if (d > 0) { i64 st = d < 32000 ? d : 32000; lose.x += (i32)(dx * st / d); lose.z += (i32)(dz * st / d); }
        lose.goal = 0;
        u32 losses = lw + ll;
        EntityId win_id = win.id, lose_id = lose.id, win_owner = win.owner, lose_owner = lose.owner;
        EventId ev = w.emit(EK_BATTLE, 0, {{win_owner, AR_AGENT}, {lose_owner, AR_VICTIM}, {win_id, AR_INSTRUMENT}, {lose_id, AR_INSTRUMENT}},
                            c.cause, 0, fx_from_int((i32)(losses > 30000 ? 30000 : losses)),
                            fx_min(FX_ONE, fx_add(F(3, 10), FXR(losses, 3000))), losses, 0, EF_GORE);
        w.witness(ev);
        // Commanders who lead from the front may fall (Bold more often; losers more often).
        for (int k = 0; k < 2; ++k) {
            Party& p = w.party(k == 0 ? c.issuer : c.target);
            EntityId lid = p.leader;
            if (!lid || !w.person_exists(lid) || !(w.person(lid).flags & PF_ALIVE)) continue;
            if (w.person(lid).flags & PF_PLAYER) continue;            // a host raised before he was a player's (cloud U)
            bool lost = p.id == lose_id;
            fx pd = fx_add(lost ? F(25, 1000) : F(5, 1000), fx_mul(lost ? F(5, 100) : F(2, 100), fx_max(0, FXR(w.person(lid).traits[T_BOLD], 100))));
            if ((fx)c.a[2 + k] >= pd) continue;
            const Person& l = w.person(lid);
            bool ruler = l.liege && faction_alive(w, l.liege) && w.faction(l.liege).leader == lid;
            EventId fe = w.emit(EK_FELL_IN_BATTLE, 0, {{lid, AR_VICTIM}, {p.owner, AR_WITNESS}, {p.id, AR_INSTRUMENT}}, ev, 0, FX_ONE,
                                ruler ? F(8, 10) : F(3, 10), w.age_years(l.birth_tick), l.role, EF_GORE);
            w.witness(fe);
            w.party(p.id).leader = 0;
            w.kill_person(lid, fe);
            Party& q = w.party(k == 0 ? c.issuer : c.target);
            if (faction_alive(w, q.owner)) q.leader = commander(w, q.owner);
        }
        for (EntityId pid : {c.issuer, c.target}) {
            Party& p = w.party(pid);
            if (p.troops < 40 && (p.flags & PTF_ALIVE)) {
                w.party_died(p);
                if (w.faction(p.owner).army == p.id) w.faction(p.owner).army = 0;
                w.emit(EK_ARMY_DISBANDED, 0, {{p.owner, AR_VICTIM}, {p.id, AR_INSTRUMENT}}, ev, 0, FX_ONE, F(2, 10));
            }
        }
        return;
    }
    case OP_SIEGE: {
        Party& a = w.party(c.issuer);
        Settlement& s = w.settlement(c.target);
        if (!(a.flags & PTF_ALIVE) || !w.at_war(a.owner, s.owner)) return;
        // Two hosts before one town: the first keeps the siege, the other helps it on.
        const bool held = w.P.politics_living && s.besieger && s.besieger != a.id && (w.party(s.besieger).flags & PTF_ALIVE) &&
                          w.party(s.besieger).goal == s.id && w.at_war(w.party(s.besieger).owner, s.owner);
        if (w.P.politics_living && s.besieger != a.id && !held) {
            const EventId lv = w.emit(EK_SIEGE_LAID, s.id, {{a.owner, AR_AGENT}, {s.owner, AR_VICTIM}, {a.id, AR_INSTRUMENT}}, c.cause, 0, FX_ONE,
                                      fx_add(F(25, 100), FXR(s.tier * 10, 100)), a.troops, s.tier);
            w.witness(lv);
        }
        if (!held) s.besieger = a.id;
        s.siege_progress = fx_add(s.siege_progress, (fx)c.a[0]);
        a.troops -= a.troops / 2000;                          // hourly attrition
        if (w.road_weather.why == CH_SNOW && w.road_weather.host_loss && w.road_weather_at(s.x, s.z))
            a.troops -= (u32)((u64)a.troops * w.road_weather.host_loss / 10000 / 500);   // §20.18: a winter siege: frost and hunger
        if (s.siege_progress < FX_ONE) return;
        EntityId loser = s.owner, sid = s.id, aid = a.id, owner = a.owner;
        // A player's realm does not end while it has anything left to give (cloud U): under the walls of its capital
        // the victor dictates a peace instead (land, coin, standing). With nothing left the town falls, and the crown.
        if (loser && faction_alive(w, loser) && w.faction(loser).capital == sid && w.is_player(w.faction(loser).leader) &&
            war_dictate(w, owner, loser, c.cause)) return;
        // A crown that already holds all the world's rule allows (Params::bounded) can storm a town and not keep it: it is stripped,
        // the share of the treasury goes with the host, its lord has the walls back, and the war has had its victory (cloud PR,
        // 2026-12-24). A player's realm keeps what he takes.
        if (w.P.bounded && loser && faction_alive(w, loser) && faction_alive(w, owner) && !w.is_player(w.faction(owner).leader)) {
            if ((i32)w.faction(owner).settlements.size() >= w.towns_allowed()) {
                const EventId se = w.emit(EK_SACKED, sid, {{owner, AR_AGENT}, {loser, AR_VICTIM}, {a.leader, AR_AGENT}}, c.cause, 0, FX_ONE, F(7, 10), 0, 0, EF_GORE);
                w.witness(se);
                for (EntityId x : {owner, loser})
                    for (auto& war : w.faction(x).wars)
                        if (war.other == (x == owner ? loser : owner)) war.kind = (u8)std::min<int>(255, war.kind + 3);
                if (w.faction(loser).treasury > 0) {
                    const u32 lp = w.realm_population(loser);
                    const fxl take = fxl_mul(w.faction(loser).treasury, FXR(s.population, lp ? lp : 1));
                    w.faction(loser).treasury -= take; w.faction(owner).treasury += take;
                    ++w.faction_gen;
                }
                s.besieger = 0; s.siege_progress = 0;
                a.goal = 0;
                return;
            }
        }
        EventId ev = w.emit(EK_SETTLEMENT_CAPTURED, sid, {{owner, AR_AGENT}, {loser, AR_VICTIM}, {aid, AR_INSTRUMENT}}, c.cause, 0,
                            FX_ONE, fx_add(F(3, 10), FXR(s.tier * 15, 100)), s.tier, (i64)s.population);
        w.witness(ev);
        if (w.P.politics_v2)                                  // v2: War.kind counts the towns taken in this war
            for (EntityId x : {owner, loser})
                if (faction_alive(w, x))
                    for (auto& war : w.faction(x).wars)
                        if (war.other == (x == owner ? loser : owner) && war.kind < 255) ++war.kind;
        w.set_settlement_owner(sid, owner, ev);
        if (w.P.politics_living && faction_alive(w, owner)) {
            // Roads up 2 and 6 (sys_politics.cpp): a conquest's momentum. The victor takes the town's share of the
            // loser's treasury and its legitimacy lifts (fading as it drifts back to its mean); a breakaway taking a
            // town from its old lord gains twice the lift and a claim on the rest.
            const bool rebel = w.faction(owner).origin == loser;
            // The lift tapers with the victor's size: a small realm's victory heartens it; a realm already holding
            // fear_share of the world's towns gains nothing more from one (its momentum is spent).
            u32 held = 0;
            for (auto& g : w.factions) if (g.flags & FF_ALIVE) held += (u32)g.settlements.size();
            const fx share = FXR((i64)w.faction(owner).settlements.size(), held ? held : 1);
            fx lift = fx_mul(rebel ? kMomentumLift * 2 : kMomentumLift, fx_max(0, fx_sub(FX_ONE, fx_div(share, w.P.fear_share))));
            if (faction_alive(w, loser) && w.faction(loser).treasury > 0) {
                const u32 tp = w.settlement(sid).population, lp = w.realm_population(loser) + tp;
                const fxl take = fxl_mul(w.faction(loser).treasury, FXR(tp, lp ? lp : 1));
                w.faction(loser).treasury -= take;
                w.faction(owner).treasury += take;
            }
            Faction& v = w.faction(owner);
            v.legitimacy = fx_min(FX_ONE, fx_add(v.legitimacy, lift));
            if (rebel && faction_alive(w, loser) && !std::binary_search(v.claims.begin(), v.claims.end(), loser))
                v.claims.insert(std::lower_bound(v.claims.begin(), v.claims.end(), loser), loser);
            ++w.faction_gen;
        }
        Settlement& t = w.settlement(sid);
        Party& b = w.party(aid);
        u32 gar = b.troops / 10;
        t.garrison = (u16)(gar > 65535 ? 65535 : gar);
        b.troops -= gar; b.goal = 0;
        // The sack: cruel or vengeful commanders put the town to the torch (FIRE_Ignite draw, a[1]).
        const Person* cmd = b.leader && w.person_exists(b.leader) ? &w.person(b.leader) : nullptr;
        fx p = F(2, 10);
        if (cmd) p = fx_add(p, fx_mul(F(4, 10), fx_max(0, FXR(-cmd->traits[T_KIND], 100))));
        if ((fx)c.a[1] < fx_mul(p, w.R.chance_scale[stream_slot(Stream::FIRE_Ignite)]) && !t.fire_active && t.population > 0) {
            EventId se = w.emit(EK_SACKED, sid, {{owner, AR_AGENT}, {loser, AR_VICTIM}, {b.leader, AR_AGENT}}, ev, 0, FX_ONE, F(7, 10), 0, 0, EF_GORE);
            w.witness(se);
            t.fire_active = 1; ++w.fires_burning; t.fire_intensity = 140; t.fire_burned = 0; t.fire_flags = 0; t.fire_response = w.P.fire_response;
            t.fire_started = w.tick;
            // The soldiers hold the streets while they loot: hours before the townsfolk may fight the
            // flames, longer under a cruel commander.
            t.fire_delay = (u8)(4 + (cmd ? std::max(0, -(i32)cmd->traits[T_KIND]) / 15 : 2));
            t.fire_event = w.emit(EK_FIRE_STARTED, sid, {{sid, AR_VICTIM}, {owner, AR_AGENT}}, se, 0, FXR(140, 255), F(4, 10), 140, 0, 0);
        }
        return;
    }
    case OP_DISBAND: {
        Party& a = w.party(c.issuer);
        if (!(a.flags & PTF_ALIVE)) return;
        w.party_died(a);
        if (faction_alive(w, a.owner) && w.faction(a.owner).army == a.id) w.faction(a.owner).army = 0;
        return;
    }
    case OP_SET_TIER: {
        Settlement& s = w.settlement(c.target);
        u8 old = s.tier;
        s.tier = (u8)c.a[0];
        if (s.tier > s.caravans && s.caravans < 3 && s.tier >= 1) spawn_caravan(w, s.id);
        w.emit(EK_TIER_CHANGE, s.id, {{s.id, AR_BENEFICIARY}}, 0, 0, FX_ONE, fx_add(F(15, 100), FXR(s.tier, 10)), old, s.tier);
        return;
    }
    default: return;
    }
}
} // namespace chr
