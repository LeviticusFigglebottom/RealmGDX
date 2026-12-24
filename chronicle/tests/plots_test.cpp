// Plots against a ruler (OP_P_PLOT, SIM_CONTRACT §20.12): the levers a player has to overturn a ruler, by standing.
//   [1] neutrality: a refused plot command changes nothing but the diagnostics (same state hash as a twin);
//   [2] validation: standing gates (a newcomer may not start a plot, a lord of standing 2 may not seat himself),
//       not sworn, the ruler, no plot, not a member, not the organiser; rejections reach diagnostics as 400 + code;
//   [3] a coup that succeeds: a great lord wins the court, strikes at odds 1 and takes the seat of the SAME realm
//       (EK_SUCCESSION subkind coup, the organiser its fourth actor, caused by the player's plot), the old ruler exiled
//       and outlawed, legitimacy down; a backed claimant is seated instead of the organiser when one stands;
//   [4] a strike that fails (odds 0): the plot is crushed (PlotRevealed subkind crushed, the player named), a lord of
//       standing 2 goes to prison for a year (Verdict), is released by the daily pass (Pardon), a great lord is exiled,
//       outlawed and has a price on his head (Exile, BountyPosted), a leader under a cruel ruler hangs;
//   [5] betrayed: the ruler's own kin, sounded out, always tells (PlotRevealed subkind betrayed, the approach its cause);
//   [6] a nobody who carries a plot's messages loses their head when the court uncovers it; a member who exposes a plot
//       is spared and rewarded (subkind informer);
//   [7] a rising (revolt) at odds 1 founds a breakaway realm ruled by the player (EK_REVOLT marked as the player's);
//   [9] a word in the ear, the leader who strikes on a member's word or in his own hour, a warned ruler (cloud U plot);
//   [8] save/load and a delta in the middle of a plot; the strike after reload is bit-identical to a twin's.
#include <algorithm>
#include <cstdio>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"

using namespace chr;

namespace {
const std::string kSchema = "../data/config/schema.json";
int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string hex(u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return b; }
std::string f2(fx v) { char b[24]; std::snprintf(b, sizeof b, "%.2f", (double)v / 65536.0); return b; }

bool make_world(Chronicle& ch, const char* preset = "old_empire", u64 seed = 1) {
    Knobs k; std::string err;
    if (!k.load(kSchema, std::string("../data/config/presets/") + preset + ".json",
                {{"politics.model", "living"}, {"economy.model", "living"}}, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, seed);
}
EntityId realm_of_s1(const World& w) { return w.settlement(make_id(T_SETTLEMENT, 1)).owner; }
// The realm's most famous office holder other than its ruler and heir (a lord to adopt).
EntityId pick_lord(const World& w, EntityId f) {
    const Faction& fa = w.faction(f);
    EntityId best = 0; fx bf = FX_MIN;
    w.each_faction_living(f, [&](const Person& p) {
        if ((p.flags & PF_ALIVE) && p.liege == f && p.office && p.id != fa.leader && p.id != fa.heir && (!best || p.fame > bf)) { bf = p.fame; best = p.id; }
    });
    return best;
}
bool ruler_kin(const World& w, const Person& n, EntityId ruler) {
    const Person& r = w.person(ruler);
    return n.spouse == ruler || n.parent == ruler || r.parent == n.id || (n.parent && n.parent == r.parent);
}
EntityId join(Chronicle& ch, EntityId at, EntityId adopt) {
    ch.player_join(0, at, adopt, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
struct Seq { u32 n = 1; };
void plot(Chronicle& ch, Seq& q, EntityId pid, EntityId fid, u8 action, EntityId target = 0, i64 amount = 0) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = q.n++; pc.op = OP_P_PLOT;
    pc.args[0] = (i64)fid; pc.args[1] = action; pc.args[2] = (i64)target; pc.args[3] = amount;
    ch.submit_command(pc, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
}
i64 last_reject(const World& w) { return w.diagnostics.size() >= 4 ? w.diagnostics.back() : -1; }
const Event* last_event(const World& w, u16 kind, size_t since = 0) {
    for (size_t i = w.events.size(); i-- > since;) if (w.events[i].kind == kind) return &w.events[i];
    return nullptr;
}
bool caused_by(const World& w, EventId ev, EventId want, int depth = 6) {
    if (!ev || depth < 0) return false;
    if (ev == want) return true;
    const Event& e = w.event(ev);
    return caused_by(w, e.causes[0], want, depth - 1) || caused_by(w, e.causes[1], want, depth - 1);
}
// Officers of the realm a plotter can win, most willing first (by the odds the applier draws against).
std::vector<EntityId> court(const World& w, EntityId f, EntityId pid) {
    std::vector<std::pair<fx, EntityId>> v;
    w.each_faction_living(f, [&](const Person& p) {
        if (!plot_win_target_ok(w, f, pid, p.id) || ruler_kin(w, p, w.faction(f).leader)) return;
        if (!(p.office || p.role == ROLE_NOBLE || p.role == ROLE_OFFICIAL)) return;
        v.push_back({plot_approach_odds(w, pid, f, p.id, PA_WIN_PERSUADE, 0).accept, p.id});
    });
    std::sort(v.begin(), v.end(), [](auto& a, auto& b) { return a.first != b.first ? a.first > b.first : a.second < b.second; });
    std::vector<EntityId> out;
    for (auto& x : v) out.push_back(x.second);
    return out;
}
// A realm the test can steer: weak legitimacy and cohesion, officers who think little of the ruler and well of the
// player (the state a long campaign of deeds and gifts would reach), so the odds reach 0 or 1 on purpose.
void soften(Chronicle& ch, EntityId f, EntityId pid, bool weak) {
    World& w = ch.world_mut();
    Faction& fa = w.faction(f);
    fa.legitimacy = weak ? FXR(2, 10) : FXR(9, 10);
    fa.cohesion = weak ? FXR(2, 10) : FXR(95, 100);
    w.each_faction_living(f, [&](Person& p) {
        if (p.id == pid || p.id == fa.leader) return;
        if (weak) { w.set_opinion(p, fa.leader, -600); w.set_opinion(p, pid, 700); p.traits[T_LOYAL] = -50; p.traits[T_AMBITIOUS] = 50; }
        else { w.set_opinion(p, fa.leader, 700); w.set_opinion(p, pid, -200); }
    });
    w.person(fa.leader).traits[T_BOLD] = weak ? -50 : 100;
}
} // namespace

int main() {
    const Tick T0 = 5 * TICKS_PER_YEAR;
    // ---------------------------------------------------------------- [1] neutrality + [2] validation
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        if (!make_world(a) || !make_world(b)) return 2;
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(a.world());
        const EntityId cap = a.world().faction(f).capital;
        const EntityId pa = join(a, cap, 0), pb = join(b, cap, 0);
        check(pa && pa == pb && a.world().person(pa).liege == f, "valid.newcomer_sworn_to_realm");
        check(plot_check(a.world(), pa, f, PA_START, 0, 0) == PR_STANDING, "valid.newcomer_cannot_start",
              "standing " + f2(player_standing(a.world(), pa)));
        Seq q;
        plot(a, q, pa, f, PA_START);
        check(last_reject(a.world()) == 400 + PR_STANDING && !a.world().person(pa).plot, "valid.reject_reaches_diagnostics", std::to_string(last_reject(a.world())));
        {   // the twin spends the same client_seq on a rest (a command that changes nothing)
            PlayerCommand pc; pc.actor_id = pb; pc.slot = 0; pc.client_seq = 1; pc.op = OP_P_REST;
            b.submit_command(pc, b.world().tick + 1);
            b.run_until(a.world().tick, nullptr);
        }
        check(a.state_hash(nullptr) == b.state_hash(nullptr), "neutral.refused_plot_changes_nothing", hex(a.state_hash(nullptr)));
        const World& w = a.world();
        check(plot_check(w, pa, f, PA_JOIN, 0, 0) == (w.faction(f).plot ? PR_UNKNOWN_PLOT : PR_NO_PLOT), "valid.join_needs_a_known_plot");
        check(plot_check(w, pa, f, PA_WIN_PERSUADE, w.faction(f).heir, 0) == PR_NOT_MEMBER, "valid.win_needs_membership");
        check(plot_check(w, pa, f, PA_STRIKE, 0, 0) == PR_NOT_MEMBER, "valid.strike_needs_membership");
        check(plot_check(w, pa, f, 0, 0, 0) == PR_BAD_ACTION && plot_check(w, pa, f, PA_COUNT, 0, 0) == PR_BAD_ACTION, "valid.bad_action");
        EntityId other = 0;
        for (auto& x : w.factions) if (x.id != f && (x.flags & FF_ALIVE) && x.kind == FK_REALM && x.leader) { other = x.id; break; }
        check(plot_check(w, pa, other, PA_START, 0, 0) == PR_NOT_SWORN, "valid.not_sworn_elsewhere");
        check(plot_check(w, w.faction(f).leader, f, PA_START, 0, 0) == PR_NO_ACTOR, "valid.not_a_player");
    }
    // ---------------------------------------------------------------- [3] a coup that succeeds (and [8] save/load)
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId lord = pick_lord(ch.world(), f);
        check(lord != 0, "coup.lord_found");
        if (!lord) return 1;
        const EntityId pid = join(ch, ch.world().person(lord).residence, lord);
        const World& w = ch.world();
        check(pid == lord && w.is_player(pid), "coup.lord_adopted");
        ch.world_mut().person(pid).fame = FX_ONE;                      // a great lord: office 1 + fame 1 + 1
        const fx st = player_standing(w, pid);
        check(st >= fx_from_int(3), "coup.great_lord_standing_3", f2(st));
        Seq q;
        check(plot_check(w, pid, f, PA_STRIKE, 0, 0) == PR_NOT_MEMBER, "coup.no_strike_before_plot");
        plot(ch, q, pid, f, PA_START);
        const EntityId sid = w.person(pid).plot;
        check(sid && w.faction(f).plot == sid && w.situation(sid).wanting[0] == pid, "coup.plot_started");
        const EventId formed = sid ? w.situation(sid).event : 0;
        check(formed && w.event(formed).kind == EK_PLOT_FORMED && (w.event(formed).flags & EF_SECRET) && w.event(formed).actors[0].id == pid,
              "coup.plot_formed_secret_by_player");
        soften(ch, f, pid, true);
        int won = 0;
        for (EntityId t : court(w, f, pid)) {
            if (won >= 6 || !w.person(pid).plot) break;
            const size_t ev0 = w.events.size();
            plot(ch, q, pid, f, PA_WIN_PERSUADE, t);
            if (last_event(w, EK_PLOT_JOINED, ev0)) ++won;
        }
        const PlotOdds o = plot_odds(w, pid, f);
        check(won >= 3 && w.person(pid).plot == sid, "coup.court_won", std::to_string(won) + " won, members " + std::to_string(o.members));
        check(o.strike == FX_ONE, "coup.odds_one", "might " + f2(o.might) + " guard " + f2(o.guard) + " share " + f2(o.share));
        // [8] save, reload, delta: the plot survives and the strike after reload is identical to the live one.
        std::vector<u8> snap = ch.save_bytes();
        Chronicle re(nullptr, 64); std::string err;
        const bool ok = re.load_bytes(snap, kSchema, err);
        check(ok && re.state_hash(nullptr) == ch.state_hash(nullptr) && re.world().person(pid).plot == sid &&
              re.world().situation(sid).wanting[0] == pid && re.world().faction(f).plot == sid, "save.plot_round_trips", err);
        Chronicle base(nullptr, 64);
        check(base.load_bytes(snap, kSchema, err), "save.base_load", err);
        const EntityId old_ruler = w.faction(f).leader;
        const fx leg0 = w.faction(f).legitimacy;
        const size_t ev0 = w.events.size();
        Seq q2 = q;
        plot(ch, q, pid, f, PA_STRIKE);
        plot(re, q2, pid, f, PA_STRIKE);
        check(re.state_hash(nullptr) == ch.state_hash(nullptr), "save.strike_after_reload_identical", hex(ch.state_hash(nullptr)));
        std::vector<u8> d = ch.encode_delta(base);
        check(base.apply_delta(d, err) && base.state_hash(nullptr) == ch.state_hash(nullptr), "save.delta_over_the_coup", err);
        const Event* su = last_event(w, EK_SUCCESSION, ev0);
        check(w.faction(f).leader == pid && w.person(pid).role == ROLE_RULER && !w.faction(f).plot, "coup.player_takes_the_seat_of_the_same_realm");
        check(su && su->subkind == SH_COUP && su->actors[3].id == pid && su->actors[2].id == old_ruler && (su->flags & EF_PLAYER),
              "coup.succession_event_is_a_coup");
        check(su && caused_by(w, su->id, formed), "coup.why_leads_to_the_players_plot");
        const Person& old = w.person(old_ruler);
        check((old.flags & PF_ALIVE) && old.liege == 0 && (old.flags & PF_OUTLAW) && last_event(w, EK_EXILE, ev0), "coup.old_ruler_exiled");
        check(w.faction(f).legitimacy < leg0, "coup.legitimacy_falls", f2(leg0) + " -> " + f2(w.faction(f).legitimacy));
        check(plot_check(w, pid, f, PA_START, 0, 0) == PR_IS_RULER, "coup.a_ruler_does_not_plot");
    }
    // ---------------------------------------------------------------- [3b] a backed claimant is seated
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId lord = pick_lord(ch.world(), f);
        const EntityId pid = join(ch, ch.world().person(lord).residence, lord);
        const World& w = ch.world();
        Seq q;
        EntityId cl = 0;
        w.each_faction_living(f, [&](const Person& p) { if (!cl && p.id != pid && plot_claimant_ok(w, f, p.id) && !ruler_kin(w, p, w.faction(f).leader)) cl = p.id; });
        check(cl != 0, "claimant.found");
        check(player_standing(w, pid) < fx_from_int(3) && player_standing(w, pid) >= fx_from_int(2), "claimant.lord_of_standing_2",
              f2(player_standing(w, pid)));
        soften(ch, f, pid, true);
        plot(ch, q, pid, f, PA_BACK, cl);
        const EntityId sid = w.person(pid).plot;
        check(sid && w.situation(sid).wanting[1] == cl && w.person(cl).plot == sid, "claimant.agrees_to_stand",
              "accept " + f2(plot_approach_odds(w, pid, f, cl, PA_BACK, 0).accept));
        for (EntityId t : court(w, f, pid)) { if (plot_odds(w, pid, f).strike == FX_ONE || !w.person(pid).plot) break; plot(ch, q, pid, f, PA_WIN_PERSUADE, t); }
        check(plot_odds(w, pid, f).strike == FX_ONE && plot_odds(w, pid, f).seat == cl, "claimant.odds_one_for_the_claimant",
              "might " + f2(plot_odds(w, pid, f).might) + " guard " + f2(plot_odds(w, pid, f).guard) + " members " + std::to_string(plot_odds(w, pid, f).members));
        const size_t ev0 = w.events.size();
        plot(ch, q, pid, f, PA_STRIKE);
        const Event* su = last_event(w, EK_SUCCESSION, ev0);
        check(w.faction(f).leader == cl && su && su->subkind == SH_COUP && su->actors[3].id == pid, "claimant.seated_by_the_players_plot");
        check(w.person(pid).liege == f && w.opinion(w.person(cl), pid) >= 400, "claimant.new_ruler_owes_the_player");
    }
    // ---------------------------------------------------------------- [4] a strike that fails: prison, exile, gallows
    for (int variant = 0; variant < 3; ++variant) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId lord = pick_lord(ch.world(), f);
        const EntityId pid = join(ch, ch.world().person(lord).residence, lord);
        const World& w = ch.world();
        if (variant == 1) ch.world_mut().person(pid).fame = FX_ONE;      // a great lord: exile and a price
        ch.world_mut().person(w.faction(f).leader).traits[T_KIND] = variant == 2 ? -60 : 20;   // variant 2: a cruel ruler
        Seq q;
        EntityId cl = 0;
        w.each_faction_living(f, [&](const Person& p) { if (!cl && p.id != pid && plot_claimant_ok(w, f, p.id) && !ruler_kin(w, p, w.faction(f).leader)) cl = p.id; });
        soften(ch, f, pid, true);
        plot(ch, q, pid, f, variant == 1 ? PA_START : PA_BACK, cl);
        soften(ch, f, pid, false);                                       // the court turns: odds 0
        const PlotOdds o = plot_odds(w, pid, f);
        check(w.person(pid).plot && o.strike == 0, "fail.odds_zero", "variant " + std::to_string(variant) + " might " + f2(o.might) + " guard " + f2(o.guard));
        const fxl wealth0 = w.person(pid).wealth;
        const size_t ev0 = w.events.size();
        plot(ch, q, pid, f, PA_STRIKE);
        const Event* rv = last_event(w, EK_PLOT_REVEALED, ev0);
        check(rv && rv->subkind == PRV_CRUSHED && rv->actors[2].id == pid && !w.faction(f).plot && w.faction(f).leader != pid, "fail.plot_crushed");
        const Person& p = w.person(pid);
        if (variant == 0) {
            const Event* vd = last_event(w, EK_VERDICT, ev0);
            check((p.flags & PF_ALIVE) && (p.flags & PF_CAPTIVE) && vd && vd->subkind == PS_PRISON && caused_by(w, vd->id, rv->id), "fail.standing_2_prison");
            check(plot_check(w, pid, f, PA_START, 0, 0) == PR_NO_ACTOR && p.wealth <= wealth0 / 2 + 1, "fail.prisoner_cannot_act_and_pays");
            ch.run_until(w.tick + 366 * TICKS_PER_DAY, nullptr);
            check(!(w.person(pid).flags & PF_CAPTIVE) && last_event(w, EK_PARDON, ev0), "fail.released_after_a_year");
        } else if (variant == 1) {
            const Event* bo = last_event(w, EK_BOUNTY_POSTED, ev0);
            check((p.flags & PF_ALIVE) && p.liege == 0 && (p.flags & PF_OUTLAW) && !p.office && last_event(w, EK_EXILE, ev0), "fail.great_lord_exiled");
            check(bo && bo->actors[0].id == pid && bo->payload[0] >= 450, "fail.price_on_the_head", bo ? std::to_string(bo->payload[0]) : "");
            check(plot_check(w, pid, f, PA_START, 0, 0) == PR_NOT_SWORN, "fail.exile_has_no_realm_to_plot_in");
        } else {
            check((p.flags & PF_ALIVE) && plot_doom(w, pid).kind == PS_GALLOWS, "fail.the_condemned_have_a_day");
            ch.run_until(w.tick + 3 * TICKS_PER_DAY, nullptr);
            check(!(w.person(pid).flags & PF_ALIVE) && last_event(w, EK_EXECUTION, ev0), "fail.cruel_ruler_hangs_the_leader");
        }
    }
    // ---------------------------------------------------------------- [5] betrayed by the ruler's kin
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId lord = pick_lord(ch.world(), f);
        const EntityId pid = join(ch, ch.world().person(lord).residence, lord);
        const World& w = ch.world();
        Seq q;
        plot(ch, q, pid, f, PA_START);
        EntityId kin = 0;
        w.each_faction_living(f, [&](const Person& p) { if (!kin && p.id != pid && plot_win_target_ok(w, f, pid, p.id) && ruler_kin(w, p, w.faction(f).leader)) kin = p.id; });
        check(kin != 0, "betray.kin_found");
        const i64 gift = 500;   // cp from the purse
        const PlotApproach a = plot_approach_odds(w, pid, f, kin, PA_WIN_PAY, gift);
        check(a.kin && a.accept == 0 && a.tell == FX_ONE, "betray.kin_keep_faith_and_tell");
        const size_t ev0 = w.events.size();
        plot(ch, q, pid, f, PA_WIN_PAY, kin, gift);
        const Event* rv = last_event(w, EK_PLOT_REVEALED, ev0);
        const Event* ap = nullptr;
        for (size_t i = ev0; i < w.events.size(); ++i) if (w.events[i].kind == EK_DEED && w.events[i].deed_kind == DK_BRIBE) ap = &w.events[i];
        check(rv && rv->subkind == PRV_BETRAYED && rv->actors[2].id == kin && ap && rv->causes[0] == ap->id && caused_by(w, ap->id, w.event(rv->id).causes[1]) && ap->payload[0] == 2,
              "betray.revealed_by_the_approached_kin", "reject " + std::to_string(last_reject(w)) + " rv " + std::to_string(rv != nullptr) + " ap " + std::to_string(ap != nullptr) + " gift " + std::to_string(gift));
        check(!w.faction(f).plot && (!(w.person(pid).flags & PF_ALIVE) || (w.person(pid).flags & (PF_CAPTIVE | PF_OUTLAW))), "betray.player_sentenced");
    }
    // ---------------------------------------------------------------- [6] a nobody's head; an informer's reward
    for (int variant = 0; variant < 2; ++variant) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        World& wm = ch.world_mut();
        // An NPC lord's plot (the court's own OP_FORM_PLOT).
        const EntityId npc = pick_lord(wm, f);
        if (wm.faction(f).plot) { Command lv{wm.situation(wm.faction(f).plot).wanting[0], 0, OP_LEAVE_PLOT, 0, wm.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0}; apply_command(wm, lv, nullptr); }
        Command fc{npc, 0, OP_FORM_PLOT, 0, f, {0, 0, 0, 0}, 0, 0, 0, 0};
        apply_command(wm, fc, nullptr);
        const EntityId sid = wm.faction(f).plot;
        check(sid && wm.situation(sid).wanting[0] == npc, "nobody.npc_plot_formed");
        const EntityId pid = join(ch, wm.faction(f).capital, 0);
        const World& w = ch.world();
        check(plot_check(w, pid, f, PA_JOIN, 0, 0) == PR_UNKNOWN_PLOT, "nobody.unknown_plot");
        wm.set_opinion(wm.person(pid), npc, 300);                      // they know the lord: a messenger's way in
        Seq q;
        plot(ch, q, pid, f, PA_JOIN);
        check(w.person(pid).plot == sid && player_standing(w, pid) < fx_from_int(2), "nobody.joins_as_a_messenger");
        if (variant == 0) {
            const size_t ev0 = w.events.size();
            Command rc{f, 0, OP_REVEAL_PLOT, 0, sid, {0, 0, 0, 0}, 0, 0, 0, 0};   // the court uncovers it
            apply_command(wm, rc, nullptr);
            check((w.person(pid).flags & PF_ALIVE) && plot_doom(w, pid).kind == PS_GALLOWS, "nobody.condemned");
            ch.run_until(w.tick + 3 * TICKS_PER_DAY, nullptr);
            check(!(w.person(pid).flags & PF_ALIVE) && last_event(w, EK_EXECUTION, ev0) &&
                  last_event(w, EK_EXECUTION, ev0)->actors[0].id == pid, "nobody.loses_their_head");
            check((w.person(npc).flags & PF_OUTLAW) || !(w.person(npc).flags & PF_ALIVE), "nobody.npc_leader_judged_as_before");
        } else {
            const EntityId ruler = w.faction(f).leader;
            const i32 op0 = w.opinion(w.person(ruler), pid);
            const fx fame0 = w.person(pid).fame;
            const size_t ev0 = w.events.size();
            plot(ch, q, pid, f, PA_EXPOSE);
            const Event* rv = last_event(w, EK_PLOT_REVEALED, ev0);
            check(rv && rv->subkind == PRV_INFORMER && rv->actors[2].id == pid && (rv->flags & EF_PLAYER), "expose.plot_revealed_by_the_player");
            check((w.person(pid).flags & PF_ALIVE) && !(w.person(pid).flags & (PF_CAPTIVE | PF_OUTLAW)) && w.person(pid).liege == f, "expose.informer_spared");
            check(w.opinion(w.person(ruler), pid) >= op0 + 300 && w.person(pid).fame > fame0, "expose.ruler_rewards_the_informer",
                  std::to_string(op0) + " -> " + std::to_string(w.opinion(w.person(ruler), pid)));
            check(!(w.person(npc).flags & PF_ALIVE) || w.opinion(w.person(npc), pid) < 0, "expose.those_he_sold_do_not_forget");
            check(!w.faction(f).plot && ((w.person(npc).flags & PF_OUTLAW) || !(w.person(npc).flags & PF_ALIVE)), "expose.leader_judged");
        }
    }
    // ---------------------------------------------------------------- [7] a rising that founds a realm
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        const EntityId lord = pick_lord(ch.world(), f);
        const EntityId pid = join(ch, ch.world().person(lord).residence, lord);
        const World& w = ch.world();
        Seq q;
        plot(ch, q, pid, f, PA_START);
        soften(ch, f, pid, true);
        for (EntityId t : court(w, f, pid)) { if (plot_odds(w, pid, f).revolt == FX_ONE || !w.person(pid).plot) break; plot(ch, q, pid, f, PA_WIN_PERSUADE, t); }
        const PlotOdds o = plot_odds(w, pid, f);
        check(o.lands && o.revolt == FX_ONE, "revolt.odds_one", "share " + f2(o.share));
        const size_t nf0 = w.factions.size(), ev0 = w.events.size();
        plot(ch, q, pid, f, PA_REVOLT);
        const Event* rv = last_event(w, EK_REVOLT, ev0);
        const EntityId nf = w.person(pid).liege;
        check(w.factions.size() == nf0 + 1 && nf != f && w.faction(nf).leader == pid && rv && (rv->flags & EF_PLAYER) && rv->actors[3].id == pid,
              "revolt.breakaway_realm_ruled_by_the_player");
        check(w.faction(f).flags & FF_ALIVE, "revolt.old_realm_stands");
    }
    // ---------------------------------------------------------------- [9] a word in the ear; the leader strikes on a member's word;
    // the leader's own hour comes also with a player among them; a warned ruler takes them first (cloud U plot)
    for (int variant = 0; variant < 4; ++variant) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId f = realm_of_s1(ch.world());
        World& wm = ch.world_mut();
        const EntityId npc = pick_lord(wm, f);
        if (wm.faction(f).plot) { Command lv{wm.situation(wm.faction(f).plot).wanting[0], 0, OP_LEAVE_PLOT, 0, wm.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0}; apply_command(wm, lv, nullptr); }
        const EntityId old = wm.faction(f).leader;
        const EntityId pid = variant == 3 ? join(ch, wm.faction(f).capital, old) : join(ch, wm.faction(f).capital, 0);
        const World& w = ch.world();
        Seq q;
        if (variant == 0) { plot(ch, q, pid, f, PA_HEAR); check(last_reject(w) == 400 + PR_NO_PLOT, "hear.nothing_to_hear"); }
        Command fc{npc, 0, OP_FORM_PLOT, 0, f, {0, 0, 0, 0}, 0, 0, 0, 0};
        apply_command(wm, fc, nullptr);
        const EntityId sid = w.faction(f).plot;
        if (variant == 3) {
            check(plot_check(w, pid, f, PA_JOIN, 0, 0) == PR_IS_RULER && plot_check(w, pid, f, PA_EXPOSE, 0, 0) == PR_OK, "ruler.may_take_them_not_join_them");
            const size_t ev0 = w.events.size();
            plot(ch, q, pid, f, PA_EXPOSE, 0, 1);
            const Event* rv = last_event(w, EK_PLOT_REVEALED, ev0);
            check(rv && rv->subkind == PRV_RULER && rv->actors[2].id == pid && !w.faction(f).plot && w.faction(f).leader == pid, "ruler.takes_the_plotters");
            check(!(w.person(npc).flags & PF_ALIVE) && last_event(w, EK_EXECUTION, ev0), "ruler.his_word_is_the_gallows");
            continue;
        }
        check(plot_check(w, pid, f, PA_JOIN, 0, 0) == PR_UNKNOWN_PLOT && plot_check(w, pid, f, PA_EXPOSE, 0, 0) == PR_UNKNOWN_PLOT, "hear.unknown_before");
        const size_t evh = w.events.size();
        plot(ch, q, pid, f, PA_HEAR);
        bool told = false;
        for (size_t i = evh; i < w.events.size(); ++i) if (w.events[i].flags & EF_PLAYER) told = true;
        check(!told && !w.person(pid).plot && plot_check(w, pid, f, PA_JOIN, 0, 0) == PR_OK && plot_check(w, pid, f, PA_EXPOSE, 0, 0) == PR_OK, "hear.may_join_or_expose_after");
        plot(ch, q, pid, f, PA_JOIN);
        check(w.person(pid).plot == sid && plot_fate(w, pid, f, false) == PFA_GALLOWS, "hear.joined_at_a_nobody's_risk");
        soften(ch, f, pid, false);
        check(plot_check(w, pid, f, PA_STRIKE, 0, 0) == PR_NOT_READY && plot_check(w, pid, f, PA_REVOLT, 0, 0) == PR_NOT_ORGANIZER, "word.leader_will_not_throw_it_away");
        plot(ch, q, pid, f, PA_STRIKE);
        check(last_reject(w) == 400 + PR_NOT_READY && w.person(pid).plot == sid, "word.refused_and_nothing_lost");
        soften(ch, f, pid, true);
        for (EntityId t : court(w, f, pid)) { if (plot_odds(w, pid, f).strike == FX_ONE || !w.person(pid).plot) break; plot(ch, q, pid, f, PA_WIN_PERSUADE, t); }
        check(plot_odds(w, pid, f).strike == FX_ONE && plot_check(w, pid, f, PA_STRIKE, 0, 0) == PR_OK, "word.a_nobody_wins_the_court_for_him");
        const size_t ev0 = w.events.size();
        if (variant == 0) plot(ch, q, pid, f, PA_STRIKE);
        else {                                     // nobody gives the word: his own hour, two months on
            wm.events[id_index(w.situation(sid).event)].tick -= 61 * TICKS_PER_DAY;
            check(plot_may_strike(w, f), "hour.also_with_a_player_among_them");
            Command st{f, 0, OP_STRIKE, 0, f, {variant == 1 ? 0 : (i64)FX_ONE, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(wm, st, nullptr);
        }
        const Event* su = last_event(w, EK_SUCCESSION, ev0);
        if (variant < 2) check(w.opinion(w.person(npc), pid) >= 400 && w.person(pid).fame >= FXR(3, 10), "word.the_new_crown_owes_him");
        if (variant < 2) check(su && su->subkind == SH_COUP && w.faction(f).leader == npc && su->actors[3].id == npc && (w.person(pid).flags & PF_ALIVE), "word.his_leader_sits_on_the_same_realm's_seat");
        if (variant == 2) ch.run_until(w.tick + 3 * TICKS_PER_DAY, nullptr);
        if (variant == 2) check(!su && w.faction(f).leader == old && !(w.person(pid).flags & PF_ALIVE), "hour.lost_and_the_messenger_hangs");
    }
    // ---------------------------------------------------------------- [10] a lord of lesser standing whom most of the court has sworn to
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        World& wm = ch.world_mut(); const World& w = ch.world();
        const EntityId f = realm_of_s1(w);
        if (wm.faction(f).plot) { Command lv{wm.situation(wm.faction(f).plot).wanting[0], 0, OP_LEAVE_PLOT, 0, wm.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0}; apply_command(wm, lv, nullptr); }
        const EntityId lord = pick_lord(wm, f);
        const EntityId pid = join(ch, w.person(lord).residence, lord);
        wm.person(pid).fame = 0; wm.person(pid).wealth = 0;
        Seq q;
        plot(ch, q, pid, f, PA_START);
        const PlotOdds o0 = plot_odds(w, pid, f);
        check(player_standing(w, pid) < fx_from_int(3) && plot_check(w, pid, f, PA_STRIKE, 0, 0) == PR_STANDING, "acclaim.alone_he_may_not_sit");
        i32 in = 1; bool before_half = true;
        w.each_faction_living(f, [&](const Person& n) {
            if (n.id == pid || n.id == w.faction(f).leader || !(n.flags & PF_ALIVE) || !(n.office || n.role == ROLE_NOBLE || n.role == ROLE_OFFICIAL || n.role == ROLE_HEIR)) return;
            if (in * 2 > o0.officers) return;
            if (plot_check(w, pid, f, PA_STRIKE, 0, 0) != PR_STANDING) before_half = false;
            wm.person(n.id).plot = w.person(pid).plot; ++in;
        });
        check(before_half && plot_check(w, pid, f, PA_STRIKE, 0, 0) == PR_OK, "acclaim.most_of_the_court_seats_him", std::to_string(in) + " of " + std::to_string(o0.officers));
    }
    // ---------------------------------------------------------------- [11] bought out of prison by what was taken (the walked world's cell)
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        World& wm = ch.world_mut(); const World& w = ch.world();
        const EntityId f = realm_of_s1(w), lord = pick_lord(wm, f);
        if (wm.faction(f).plot) { Command lv{wm.situation(wm.faction(f).plot).wanting[0], 0, OP_LEAVE_PLOT, 0, wm.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0}; apply_command(wm, lv, nullptr); }
        const EntityId pid = join(ch, w.person(lord).residence, lord);
        wm.person(pid).fame = 0; wm.person(w.faction(f).leader).traits[T_KIND] = 0;
        Seq q;
        check(plot_check(w, pid, f, PA_SERVED, 0, 0) == PR_NOT_HELD, "served.a_free_man_is_not_held");
        plot(ch, q, pid, f, PA_START);
        Command rc{f, 0, OP_REVEAL_PLOT, 0, w.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0};
        apply_command(wm, rc, nullptr);
        check((w.person(pid).flags & PF_CAPTIVE) != 0, "served.held");
        plot(ch, q, pid, f, PA_SERVED);
        check(last_reject(w) == 400 + PR_NOT_HELD && (w.person(pid).flags & PF_CAPTIVE), "served.not_before_a_day");
        ch.run_until(w.tick + 2 * TICKS_PER_DAY, nullptr);
        const size_t ev0 = w.events.size();
        plot(ch, q, pid, f, PA_SERVED);
        ch.run_until(w.tick + 60, nullptr);          // it arrives at the next step
        check(!(w.person(pid).flags & PF_CAPTIVE) && last_event(w, EK_PARDON, ev0), "served.free_and_pardoned", std::to_string(last_reject(w)) + " captive " + std::to_string((w.person(pid).flags & PF_CAPTIVE) != 0));
    }
    // ---------------------------------------------------------------- [12] the ways out of a sentence: ransom, friends, escape, the plea, a
    // pardon bought, a new ruler, the day; each once, at the odds that are read before
    {
        // A player judged for the plot he joined (stand 1: the rope) or led (2: prison, 3: banished); `hours` moves the draws.
        auto judged = [&](Chronicle& ch, int stand, int hours, Seq& q, EntityId& f) -> EntityId {
            if (!make_world(ch)) return 0;
            ch.run_until(T0 + hours * 60, nullptr);
            World& wm = ch.world_mut(); const World& w = ch.world();
            f = realm_of_s1(w);
            const EntityId lord = pick_lord(wm, f);
            if (wm.faction(f).plot) { Command lv{wm.situation(wm.faction(f).plot).wanting[0], 0, OP_LEAVE_PLOT, 0, wm.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0}; apply_command(wm, lv, nullptr); }
            wm.person(w.faction(f).leader).traits[T_KIND] = 0;
            EntityId pid;
            if (stand == 1) {
                Command fc{lord, 0, OP_FORM_PLOT, 0, f, {0, 0, 0, 0}, 0, 0, 0, 0};
                apply_command(wm, fc, nullptr);
                pid = join(ch, w.faction(f).capital, 0);
                plot(ch, q, pid, f, PA_HEAR); ch.run_until(w.tick + 60, nullptr);
                plot(ch, q, pid, f, PA_JOIN); ch.run_until(w.tick + 60, nullptr);
            } else {
                pid = join(ch, w.person(lord).residence, lord);
                wm.person(pid).fame = stand == 3 ? FX_ONE : 0;
                plot(ch, q, pid, f, PA_START); ch.run_until(w.tick + 60, nullptr);
            }
            Command rc{f, 0, OP_REVEAL_PLOT, 0, w.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0};
            apply_command(wm, rc, nullptr);
            return pid;
        };
        auto act = [&](Chronicle& ch, Seq& q, EntityId pid, u8 a, EntityId t = 0, i64 n = 0) { plot(ch, q, pid, ch.world().person(pid).liege, a, t, n); ch.run_until(ch.world().tick + 60, nullptr); };
        {   // prison: ransom
            Chronicle ch(nullptr, 64); Seq q; EntityId f; const EntityId pid = judged(ch, 2, 0, q, f); const World& w = ch.world();
            const PlotDoom d = plot_doom(w, pid);
            check(d.kind == PS_PRISON && d.ransom >= 300 && plot_check(w, pid, f, PA_RANSOM, 0, d.ransom - 1) == PR_FUNDS && plot_check(w, pid, f, PA_PLEAD, 0, 0) == PR_NOT_HELD, "out.a_ransom_has_its_price", std::to_string(d.ransom));
            const fxl t0 = w.faction(f).treasury;
            act(ch, q, pid, PA_RANSOM, 0, d.ransom);
            check(!plot_doom(w, pid).kind && !(w.person(pid).flags & PF_CAPTIVE) && w.faction(f).treasury > t0, "out.ransomed");
        }
        int won[4] = {}, lost[4] = {}; bool sound = true;       // friend, escape, escape from the rope, the plea
        for (int h = 0; h < 14; ++h) for (int k = 0; k < 4; ++k) {
            if (won[k] && lost[k]) continue;
            Chronicle ch(nullptr, 64); Seq q; EntityId f; const EntityId pid = judged(ch, k < 2 ? 2 : 1, h, q, f); const World& w = ch.world();
            const PlotDoom d = plot_doom(w, pid);
            if (k == 0) {
                EntityId fr = 0; w.each_faction_living(f, [&](const Person& n) { if (!fr && n.office && n.id != pid && n.id != w.faction(f).leader) fr = n.id; });
                ch.world_mut().set_opinion(ch.world_mut().person(fr), pid, 100);
                sound = sound && plot_check(w, pid, f, PA_FRIEND, fr, 0) == PR_BAD_TARGET;
                ch.world_mut().set_opinion(ch.world_mut().person(fr), pid, 500);
                ch.world_mut().set_opinion(ch.world_mut().person(w.faction(f).leader), fr, 0);
                sound = sound && friend_heard(w, pid, fr) == fx_add(FXR(40, 100), fx_mul(FXR(30, 100), FXR(500, 1000)));
                act(ch, q, pid, PA_FRIEND, fr);
                if (!plot_doom(w, pid).kind) ++won[k]; else { ++lost[k]; sound = sound && plot_doom(w, pid).friends == 1 && w.opinion(w.person(fr), pid) < 400; }
            } else if (k < 3) {
                sound = sound && d.escape > 0 && d.escape < FXR(6, 10);
                act(ch, q, pid, PA_ESCAPE);
                const PlotDoom e = plot_doom(w, pid);
                if (e.kind == PS_EXILE) { ++won[k]; sound = sound && (w.person(pid).flags & PF_OUTLAW) && !(w.person(pid).flags & PF_CAPTIVE) && !w.person(pid).liege; }
                else {
                    ++lost[k]; sound = sound && e.tried_escape && plot_check(w, pid, f, PA_ESCAPE, 0, 0) == PR_TRIED;
                    if (k == 2) { ch.run_until(w.tick + TICKS_PER_DAY + 60, nullptr); sound = sound && !(w.person(pid).flags & PF_ALIVE); }
                }
            } else {
                act(ch, q, pid, PA_PLEAD);
                const PlotDoom e = plot_doom(w, pid);
                sound = sound && w.person(pid).wealth == 0;
                if (e.kind == PS_PRISON) ++won[k]; else { ++lost[k]; sound = sound && e.kind == PS_GALLOWS && plot_check(w, pid, f, PA_PLEAD, 0, 0) == PR_TRIED; }
            }
        }
        for (int k = 0; k < 4; ++k) { static const char* n[] = {"out.a_friend_is_heard_or_not", "out.escape_or_caught", "out.from_under_the_rope_or_not", "out.the_plea_heard_or_not"};
            check(won[k] && lost[k], n[k], std::to_string(won[k]) + " / " + std::to_string(lost[k])); }
        check(sound, "out.each_way_costs_what_it_says_and_is_tried_once");
        for (int k = 0; k < 3; ++k) {   // banished: a pardon bought, a new ruler, the year
            Chronicle ch(nullptr, 64); Seq q; EntityId f; const EntityId pid = judged(ch, 3, 0, q, f); const World& w = ch.world();
            const PlotDoom d = plot_doom(w, pid);
            if (k == 0) {
                check(d.kind == PS_EXILE && d.realm == f && d.pardon > d.ransom && plot_check(w, pid, f, PA_ESCAPE, 0, 0) == PR_NOT_HELD, "border.its_price", std::to_string(d.pardon));
                act(ch, q, pid, PA_PARDON, 0, d.pardon);
            } else if (k == 1) {
                Command sc{f, 0, OP_SUCCEED, 0, f, {0, 0, 0, 0}, 0, 0, 0, 0};
                apply_command(ch.world_mut(), sc, nullptr);
                ch.run_until(w.tick + 2 * TICKS_PER_DAY, nullptr);
            } else {
                ch.run_until(w.tick + 300 * TICKS_PER_DAY, nullptr);
                if (w.faction(f).leader == d.by && plot_doom(w, pid).kind != PS_EXILE) check(false, "border.holds_for_the_year");
                ch.run_until(w.tick + 70 * TICKS_PER_DAY, nullptr);
            }
            check(!plot_doom(w, pid).kind && !(w.person(pid).flags & PF_OUTLAW) && w.person(pid).liege == f, k == 0 ? "border.a_pardon_bought" : (k == 1 ? "border.a_new_ruler_forgives" : "border.the_year_is_up"));
        }
    }
    // ---------------------------------------------------------------- [13] a plot whose leader is gone passes to another, or is over
    for (int k = 0; k < 2; ++k) {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        World& wm = ch.world_mut(); const World& w = ch.world();
        const EntityId f = realm_of_s1(w), lord = pick_lord(wm, f);
        if (wm.faction(f).plot) { Command lv{wm.situation(wm.faction(f).plot).wanting[0], 0, OP_LEAVE_PLOT, 0, wm.faction(f).plot, {0, 0, 0, 0}, 0, 0, 0, 0}; apply_command(wm, lv, nullptr); }
        Command fc{lord, 0, OP_FORM_PLOT, 0, f, {0, 0, 0, 0}, 0, 0, 0, 0};
        apply_command(wm, fc, nullptr);
        const EntityId sid = w.faction(f).plot;
        EntityId other = 0;
        w.each_faction_living(f, [&](const Person& n) { if (!other && n.office && n.id != lord && n.id != w.faction(f).leader) other = n.id; });
        if (k == 0) wm.person(other).plot = sid;
        join(ch, w.faction(f).capital, 0);
        wm.person(lord).plot = 0; wm.set_person_liege(wm.person(lord), 0);
        ch.run_until(w.tick + 2 * TICKS_PER_DAY, nullptr);
        if (k == 0) check(w.faction(f).plot == sid && w.situation(sid).wanting[0] == other, "orphan.another_takes_it_up");
        else check(w.faction(f).plot == 0 && w.situation(sid).state != SS_OPEN, "orphan.with_nobody_left_it_is_over");
    }
    std::printf(g_fails ? "PLOTS: %d FAILED\n" : "PLOTS: ALL PASS\n", g_fails);
    return g_fails ? 1 : 0;
}
