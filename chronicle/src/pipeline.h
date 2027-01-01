// Intent context and system entry points (SIM_CONTRACT §8).
// An intent function READS the world and EMITS commands. It must be pure: no statics, no
// mutation, all randomness through ctx.rng(stream) (one cursor per stream per call).
#pragma once
#include <vector>
#include "world.h"

namespace chr {
// One sink per intent task: commands plus their variable-length payload (M1: an 8-good settlement
// day is ONE command with ~30 words instead of nine commands; rebased when sinks are merged).
struct alignas(64) Sink {
    std::vector<Command> cmds;
    std::vector<i64> ext;
    void clear() { cmds.clear(); ext.clear(); ext.push_back(0); }   // offset 0 = "no payload"
};

struct Ctx {
    const World& w;
    Tick tick;
    EntityId issuer;
    Sink& out;
    u64 order_key;
    const Reaction* reaction = nullptr;
    u32 seq = 0;

    // Lazy prefix and sort key (perf, S11 round 3). The scheduler leaves both unset: the issuer's entity prefix
    // rng_entity(w.R, issuer) is computed on the first cursor, and order_key = rng(seed, issuer, SYS_ApplyOrder,
    // tick, key_pass) on the first emit. Most issuers of some passes never draw or never emit (a resting
    // caravan, a town with no fire), and a draw that is never made changes nothing: same bits.
    mutable u64 issuer_h = 0;            // rng_entity(w.R, issuer) once computed (0 = not yet)
    u32 key_pass = 0;                    // pass index of the lazy order_key
    bool key_lazy = false;               // order_key is not computed yet
    u64 entity_h() const { if (!issuer_h) issuer_h = rng_entity(w.R, issuer); return issuer_h; }
    RngCursor rng(Stream s) const { return RngCursor(w.R, issuer, entity_h(), s, (u64)tick); }
    RngCursor rng(Stream s, EntityId entity) const {
        return entity == issuer ? RngCursor(w.R, entity, entity_h(), s, (u64)tick) : RngCursor(w.R, entity, s, (u64)tick);
    }
    u64 key() {
        if (key_lazy) { order_key = RngCursor(w.R, issuer, entity_h(), Stream::SYS_ApplyOrder, (u64)tick).at(key_pass); key_lazy = false; }
        return order_key;
    }
    void emit(u16 op, EntityId target, i64 a0 = 0, i64 a1 = 0, i64 a2 = 0, i64 a3 = 0, EventId cause = 0, u16 flags = 0) {
        out.cmds.push_back(Command{issuer, seq++, op, flags, target, {a0, a1, a2, a3}, cause, key(), 0, 0});
    }
    // Command with a variable payload (values copied into the sink's ext buffer).
    void emit_ext(u16 op, EntityId target, const i64* v, u32 n, i64 a0 = 0, i64 a1 = 0, EventId cause = 0) {
        u32 off = (u32)out.ext.size();
        out.ext.insert(out.ext.end(), v, v + n);
        out.cmds.push_back(Command{issuer, seq++, op, 0, target, {a0, a1, 0, 0}, cause, key(), off, n});
    }
};
using IntentFn = void (*)(Ctx&);
// Optional per-system warm-up, run before a run of intents (perf only: it reads, never draws for real).
using WarmFn = void (*)(const World&, const EntityId* ids, size_t n, Tick tick);
void warm_notable(const World&, const EntityId*, size_t, Tick);    // sys_people.cpp

// Systems. Each is one pass in the scheduler (chronicle.cpp).
void intent_army(Ctx&);         // P4 hourly   : armies move, besiege, fight           (sys_politics.cpp)
void intent_fire_hour(Ctx&);    // P4 hourly   : burning settlements (abstract fire)    (sys_economy.cpp)
void intent_economy(Ctx&);      // P5 daily    : production, consumption, prices, indices
struct EcoPassCache {
    fx sp_prod = 0, sp_price = 0, band = 0, band_lo = 0, shock_min_staple = 0, shock_min_tool = 0;
    struct Fac { fx coh, wear, greedy_ut, kind_ut; u8 at_war; fx dir_ut; };   // dir_ut: tax directive (0 = none)
    struct SettSnap { EntityId owner; i32 x, z; fx price_sm[NUM_GOODS]; fxl dem_base[NUM_GOODS]; };
    std::vector<Fac> fac;
    std::vector<SettSnap> sett;
};
void prepare_economy_pass(const World& w, EcoPassCache& ec);
void economy_day_settlement(World& w, u32 si, Tick tick, u32 pass, Sink& out, const EcoPassCache& ec, EcoPassCache::SettSnap* snap);
struct CaravanOp {
    u64 order_key;
    EntityId issuer;
    EntityId target;
    u32 party_idx;
    u32 home_idx;
    u32 target_idx;
    u32 leader_row;
    i64 a0;
    EventId cause;
    u32 cargo_idx;
    u8 kind;             // 0 = ARRIVE, 1 = DEPART, 2 = LOST
    u8 cargo_mask;
    u8 has_leader_row;
};
struct CaravanCargo { fxl v[NUM_GOODS]; };
struct alignas(64) CaravanSink {
    std::vector<CaravanOp> ops;
    std::vector<CaravanCargo> cargos;
    u32 inline_cmds = 0;
    void clear() { ops.clear(); cargos.clear(); inline_cmds = 0; }
};
void run_caravan_chunk(World& w, const EcoPassCache::SettSnap* sett, const EntityId* ids, size_t n,
                       Tick tick, u32 pass, fx caravan_q, bool any_hostile, CaravanSink& out);
void apply_caravan_op(World& w, const EcoPassCache::SettSnap* sett, const CaravanOp& op, const CaravanCargo* cargo);
void intent_caravan(Ctx&);      // P5 daily    : caravan parties load, travel, sell, return
void intent_fire_day(Ctx&);     // P5 daily    : accidental ignition, rebuilding
void fire_day_serial_pass(const World& w, Tick tick, u32 pass, Sink& out);
void intent_notable(Ctx&);      // P6 weekly   : opinions, rumours, plots, marriage, births (sys_people.cpp)
struct NotablePassCache {
    fx rumour_q = 0, op_spread_10 = 0, op_spread_15 = 0;
    u8 cur_week = 0;
    u64 fac_gen = 0, fac_seed = 0;
    struct Fac { u32 leader_row; EntityId leader_id; EntityId plot; fx coh; i32 leg_coh_op; u8 alive; u8 has_leader; u8 vast; };
    std::vector<Fac> fac;
};
struct OpinionOp {
    u32 row_ref;
    EntityId issuer;
    EntityId target;
    u32 seq;
    i16 value;
    u16 add_bonds;
    u8 hint;
    u64 h_apply;
};
struct alignas(64) NotableSink {
    struct ItemMeta { u32 other_row; u16 cmd_b, cmd_e, op_b, op_e, undo_b, undo_e; u8 reads_other_facts; u8 noop_cnt; u8 inplace_cnt; };
    struct RelUndo { u32 row_ref; u8 hint; u8 old_fam; i16 old_op; u16 old_bonds; };
    std::vector<OpinionOp> opinions;
    std::vector<ItemMeta> meta;
    std::vector<RelUndo> undos;
    u32 noop_cmds = 0;
    u32 inplace_op_cmds = 0;
    bool has_complex = false;
    bool has_non_death_complex = false;
    bool has_trait_or_move = false;
    bool had_valence_skip = false;
    void clear() {
        opinions.clear(); meta.clear(); undos.clear();
        noop_cmds = 0; inplace_op_cmds = 0;
        has_complex = false; has_non_death_complex = false; has_trait_or_move = false; had_valence_skip = false;
    }
};
void prepare_notable_pass(const World& w, Tick tick, NotablePassCache& nc);
void run_notable_chunk(World& w, const World::NotableSlotEntry* entries, size_t n, Tick tick, u32 pass,
                       const NotablePassCache& nc, Sink& out, NotableSink& nout,
                       bool record_meta = false, bool allow_valence_skip = true, bool allow_inplace_op = false);
void refresh_notable_rumour_only(const World& w, const World::NotableSlotEntry& e, u32 other_row, Tick tick, u32 pass,
                                 std::vector<Command>& out_cmds, u32& out_noop);
void intent_faction(Ctx&);      // P7 monthly  : admin, cohesion, legitimacy, war, peace, annexation
void intent_injector(Ctx&);     // P7 monthly  : plague, drought, ore strike (also the live passes, §20.9)
void intent_faction_live(Ctx&); // live pass (§20.9): the faction's draws only, every time.live_politics_days
void intent_demography(Ctx&);   // P8 yearly   : births, deaths, splits, migration
// A player's town, day by day (YEAR_TO_DAYS.md): the year that begins with the town's own day (the first of its month) is reckoned
// household by household on the 360 days from it, each on its own (its id's hash), with the same chances. Only while a player lives
// there, and only from the town's first own day after he came: nobody twice in one year, nobody left out.
Tick town_year_begin(EntityId town, Tick t);                          // the last own day of the town, today's included
bool town_by_days(const World& w, EntityId town, Tick t);             // is this year of the town's reckoned by days?
int town_day_of(EntityId household);                                  // 0..359, from the town's own day
bool can_have_children(const World& w, const std::vector<Member>& members);   // a mother and a father of an age for it, as demography asks
void intent_town_day(Ctx&);     // P8 daily    : the households whose day it is
void intent_town_rest(Ctx&);    // P8          : all whose day is still to come this year (he has left)
void intent_feast(Ctx&);        // P7 yearly   : the harvest feast of a town (kFeastDay; economy.model=living only)
void intent_reaction(Ctx&);     // P1          : succession, response to revolt
void intent_animal_season(Ctx&);     // P7 seasonal : livestock grazing/growth + wild biome packs/predation (animals.cpp)
void intent_situation_detect(Ctx&);  // P5 daily-sl : detect M4 6-kind Situations from world conditions (situations.cpp)
void intent_situation_tick(Ctx&);    // P5 daily    : advance visible clocks, strikes, organic moot transitions (situations.cpp)
void situation_tick_serial_pass(World& w, Tick tick, u32 pass, Sink& out, u64& inline_cmds);

// The day of the year (0-based) the harvest feast begins, at midnight: the day data/cultures sets harvest_home on
// (year_frac 0.55), which the walked town's calendar keeps too (game: TownFeast). Poorer than kFeastFood keeps none
// (that calendar's own gate); fewer than kFeastHouses is no town to hold one.
constexpr i64 kFeastDay = 198;
constexpr fx kFeastFood = FXR(35, 100);
constexpr i64 kFeastPlenty = 75;          // days of food in store that make a feast a rich one: about one town in three
constexpr size_t kFeastHouses = 5;

// Applier (apply*.cpp): validate against the current state, then mutate. Serial only.
// `ext` points at the command's payload (n_ext words) or is null.
void apply_command(World& w, const Command& c, const i64* ext);
void apply_journal_entry(World& w, const JournalEntry& e);
// Lair passes (§19.1): hooks only; lair rows and their MON_* draws land with the monster tables.
inline void intent_lair_month(Ctx&) {}
inline void intent_lair_stir(Ctx&) {}   // P6 weekly stir
bool apply_player(World& w, const Command& c, const i64* ext);   // player ops and deeds (players.cpp)
// Player directives (players.cpp, P5 leader verbs). directive_check is the whole validation rule, shared by the
// applier and the bindings (DirectiveReject). The applier pushes {tick, slot, seq, 100 + reason} to diagnostics.
void resolve_directive_params(World& w, const Knobs& k);
void resolve_live_params(World& w, const Knobs& k);   // time.live_politics_days, politics.live_war_boost/army_speed/siege_rate
DirectiveReject directive_check(const World& w, EntityId issuer, EntityId faction, u8 kind, EntityId target);
// count_fame = false: only office, crown, heir or a ruler/heir/noble/official role (the "station" of the person).
bool directive_officer(const World& w, EntityId person, EntityId faction, bool count_fame = true);
void apply_directive(World& w, const Command& c);
// What a decree takes from the treasury when enacted (0: nothing at once); `host` gets the men it calls up. The one
// price: apply_directive charges by it and the bindings quote it.
fxl directive_cost(const World& w, EntityId faction, u8 kind, i64* host = nullptr);
constexpr i64 HOST_MIN_TROOPS = 40;                                                    // fewer never take the field
inline fxl host_cost(u32 troops) { return fxl_from_int(troops * 2); }                  // raising a host, coin a man
// The instanced battle (apply.cpp, OP_P_BATTLE open/close; GAME_PLAN §4.5). Diagnostics reason = 200 + code.
void apply_player_battle(World& w, const Command& c);
void expire_directives(World& w, Tick t);
// A ruler's war (cloud U, AUDIT_2 #1; players.cpp). Only realms in a war a directive declared are touched, so a world
// without directives (every golden) is unchanged.
struct WarTerms { DirectiveReject why = DR_OK; i64 amount = 0; EntityId town = 0; };
i64 war_levy_estimate(const World& w, EntityId faction, bool defend = false);   // the host a war decree raises now (0: one is out)
i64 war_upkeep_day(const World& w, EntityId faction);          // coin a day its host costs in a directive war
i64 war_feed_need(const World& w, EntityId faction);           // treasury a second war needs (0: no war yet)
i32 war_score(const World& w, EntityId a, EntityId b, i32* won = nullptr, i32* lost = nullptr, i32* took = nullptr, i32* gave = nullptr);
bool directive_war(const World& w, EntityId a, EntityId b);    // a and b are at war and a decree of either began it
WarTerms terms_check(const World& w, EntityId faction, u8 kind, EntityId enemy_town);
bool war_host_holds(const World& w, const Party& army);        // a decree war's host waits at home until 08:00 next morning
EntityId war_intercept(const World& w, const Party& army);     // the enemy host a defender marches to meet (0: none)
Tick war_march_tick(const World& w, Tick since);                // the morning a decree war's hosts march
i64 war_power(const World& w, EntityId faction);               // men under arms, else the men it could call out in defence
struct LeagueCall { DirectiveReject why = DR_NOT_FEARED; std::vector<EntityId> partners; fxl cost = 0; };
LeagueCall league_check(const World& w, EntityId faction, EntityId threat);   // who would answer a call against it, and its price
std::vector<EntityId> league_with(const World& w, EntityId faction, EntityId threat);   // those already bound to it against that realm
std::vector<EntityId> league_marchers(const World& w, const std::vector<EntityId>& bound);   // those of them who send men to a partner's war
// The calls to arms a player's realm has not answered: a league partner is at war with the realm they are leagued against.
struct WarCall { EntityId partner = 0, threat = 0; Tick since = 0, until = 0; bool pact = false; };   // pact: a friend attacked, not a league
struct Envoy { DirectiveReject why = DR_OK; fxl cost = 0; i32 opinion = 0, wants = 0; Tick again = 0; };
Envoy envoy_check(const World& w, EntityId faction, EntityId other, u8 kind);   // a gift, a pact or its breaking: may he, and at what price
std::vector<EntityId> pact_friends(const World& w, EntityId faction);           // the realms a TK_PACT binds to it
struct Embassy { EntityId from = 0; bool demand = false; i64 coin = 0; Tick since = 0, until = 0; EventId event = 0; };
std::vector<Embassy> embassies(const World& w, EntityId faction);                // those that wait for a player's answer
bool court_pays(const World& w, EntityId faction, const Embassy& e);           // what a ruler who is no player answers to a tribute asked
void court_initiative(World& w, Tick t);                        // monthly, serial: a neighbour's court turns to a player's
void embassies_lapse(World& w, Tick t);                         // daily, serial: five days without an answer
std::vector<WarCall> war_calls(const World& w, EntityId faction);
void war_calls_lapse(World& w, Tick t);                         // daily, serial: a call left unanswered ends the league for him
void war_brought(World& w, EntityId attacker, EntityId defender, EventId ev);   // a war declared on a player's realm is held like a decree war
std::vector<EntityId> defenders_of(const World& w, EntityId faction, EntityId attacker);   // who comes when it is attacked
void siege_lifted(World& w, EntityId town, u8 how);              // the lines are struck: the event, and the town free of its besieger
void sieges_day(World& w);                                       // daily, serial: hosts that went away from a town they held
void apply_strike(World& w, const Command& c);                  // OP_STRIKE
bool plot_holds_land(const World& w, const Situation& s);        // a town outside the capital that would rise with it
bool plot_may_strike(const World& w, EntityId faction);         // a plot old and strong enough, led by no player
bool leader_dares(const World& w, EntityId actor, EntityId faction, const Situation& s);   // its leader strikes on a player member's word
EventId town_grievance(const World& w, EntityId town, EntityId crown);   // what a rising town holds against its crown (0: nothing)
EventId war_grievance(const World& w, EntityId a, EntityId b);  // what a holds against b, from the history (0: nothing)
void news_day(World& w, Tick t);                                // daily, serial: a player's deeds reach the towns they are told in
i64 news_days(const World& w, EntityId from, EntityId to);      // how many days word takes between two towns
i64 war_answer_men(const World& w, EntityId faction);         // the men it sends to a neighbour's side
// The neighbours who would answer a declaration together with `enemy` (at most politics.war_answer_max), and their men.
std::vector<EntityId> war_answerers(const World& w, EntityId faction, EntityId enemy);
i64 war_levy_cost(const World& w, EntityId faction, Tick since);   // coin its hosts cost to raise since then
void war_answer(World& w, Tick t);                              // hourly, serial: at the march the neighbours' men join
bool war_dictate(World& w, EntityId winner, EntityId loser, EventId cause);   // a peace under a player's walls (false: nothing left)
void war_upkeep(World& w, Tick t);                              // daily, serial: the hosts of decree wars are paid
void drop_war_directives(World& w, EntityId a, EntityId b);   // at the peace: the decree war between a and b ends
// Tax at the collector (players.cpp, OP_P_TAX, §20.10). Diagnostics reason = 300 + TaxReject.
TaxReject tax_check(const World& w, EntityId issuer, EntityId faction, i64 paid_cp, i64 outcome, EntityId settlement);
void apply_player_tax(World& w, const Command& c);
const char* tax_reject_token(u8 reason);          // "bad_settlement" ...
const char* tax_outcome_token(u8 outcome);        // "paid" | "pleaded" | "refused"
// A person's standing with a realm: its ruler's opinion of them and the mean of its officers' (ruler, heir, office
// holders, nobles and officials sworn to it; the person excluded), of -1000..1000.
struct TaxStanding { i32 ruler = 0, mean = 0, officers = 0; };
TaxStanding tax_standing(const World& w, EntityId faction, EntityId person);
// A town that has risen (sys_economy.cpp, OP_P_RIOT, §20.28). Diagnostics reason = 700 + RiotReject. riot_state is what the bindings show:
// the rising (0: the town is quiet), and the cart that would leave tonight if the ruler were moved with `pledge_cp` on top of his purse (0: none).
struct RiotState { EventId rose = 0; Tick since = 0, until = 0; EntityId ruler = 0, from = 0; i64 load = 0, days = 0; };
RiotState riot_state(const World& w, EntityId town, i64 pledge_cp);
RiotReject riot_check(const World& w, EntityId actor, EntityId town, i64 way, i64 amount);
void apply_player_riot(World& w, const Command& c);
const char* riot_reject_token(u8 reason);         // "no_riot" | "none_to_send" | ...
// Whoever spoke for a risen town before the bench (trials.cpp, §20.30). riot_voice: {household, member} of who speaks for the town that rose with `rose`,
// as of `at` (nobody is raised by asking). trial_weight: what it weighs against him, of a hundred, when nobody comes. Diagnostics reason = 800 + TrialReject.
struct TrialState { EventId called = 0; EntityId who = 0, ruler = 0; i64 day = 0; u16 how = 0; i32 weight = 0; };
std::pair<EntityId, u32> riot_voice(const World& w, EntityId town, EventId rose, Tick at);
i32 trial_weight(const World& w, const Event& called);
TrialState trial_state(const World& w, EntityId town);
TrialReject trial_check(const World& w, EntityId actor, EntityId town, i64 verdict, i64 side, i64 amount);
void apply_player_trial(World& w, const Command& c);
void trial_day(World& w, Tick t);                 // daily, serial, after riot_day
const char* trial_reject_token(u8 reason);
// Plots against a ruler (players.cpp, OP_P_PLOT, §20.12). plot_check is the whole validation rule, shared by the
// applier and the bindings; the applier pushes {tick, slot, seq, 400 + PlotReject} to diagnostics.
PlotReject plot_check(const World& w, EntityId actor, EntityId faction, u8 action, EntityId target, i64 amount);
void apply_player_plot(World& w, const Command& c);
// Succession by claim (players.cpp, OP_P_SEAT, §20.13): seat_check is the whole validation rule, shared by the
// applier and the bindings; the applier pushes {tick, slot, seq, 500 + SeatReject} to diagnostics.
SeatReject seat_check(const World& w, EntityId actor, EntityId faction, EntityId claimant);
void apply_player_seat(World& w, const Command& c);
void apply_player_succeed(World& w, const Command& c);           // OP_P_SUCCEED: the slot's heir takes up the road
const char* seat_reject_token(u8 reason);        // "dead" | "rules" | "player" | ...
const char* plot_action_token(u8 action);         // "start" | "join" | "back" | ...
const char* plot_reject_token(u8 reason);         // "standing" | "no_plot" | ...
// What a player's plot can do now (the binding's options and the odds the applier draws against). All fx in 0..1
// except standing (1..4) and court (-1..1).
struct PlotOdds {
    EntityId plot = 0, leader = 0, claimant = 0, organizer = 0, seat = 0;
    i32 members = 0, officers = 0, officers_in = 0;
    fx standing = 0, share = 0, court = 0, might = 0, guard = 0, strike = 0, revolt = 0;
    bool lands = false;
};
PlotOdds plot_odds(const World& w, EntityId actor, EntityId faction);
bool acclaimed(const World& w, EntityId actor, EntityId faction);   // most of the court has sworn: the organiser may sit himself below standing 3
enum PlotFate : u8 { PFA_GALLOWS = 0, PFA_PRISON = 1, PFA_EXILE = 2 };
PlotFate plot_fate(const World& w, EntityId actor, EntityId faction, bool leads);
// The sentence that holds a player among a closed plot's people, and the odds and prices of its ways out (players.cpp).
struct PlotDoom {
    u8 kind = 0; EntityId row = 0, realm = 0, by = 0; int slot = 0; Tick since = 0, due = 0;     // kind: PlotSentence; by: the ruler who gave it
    bool tried_escape = false, tried_plea = false; i32 friends = 0; i64 ransom = 0, pardon = 0;  // cp
    fx escape = 0, plea = 0;
};
PlotDoom plot_doom(const World& w, EntityId person);
fx friend_heard(const World& w, EntityId person, EntityId who);
i64 plot_reward(const World& w, EntityId actor, EntityId faction);
fx plot_leak(const World& w, const Situation& s);              // sys_politics.cpp: found out by the court, a month
// Winning a person over (persuade, pay `amount` cp, or a claimant asked to stand): the chance they say yes, and the
// chance they tell the ruler if they say no. `kin`: the ruler's own family, who keep faith.
struct PlotApproach { fx accept = 0, tell = 0; bool kin = false; };
PlotApproach plot_approach_odds(const World& w, EntityId actor, EntityId faction, EntityId target, u8 action, i64 amount);
bool plot_claimant_ok(const World& w, EntityId faction, EntityId person);
bool plot_win_target_ok(const World& w, EntityId faction, EntityId actor, EntityId person);
fx player_standing(const World& w, EntityId person);   // deed_standing (1..4): what a player's acts carry
// OP_REVEAL_PLOT hook: players among the revealed plotters meet their fate by standing (death, prison, exile and a
// price on their head). Returns true when the plot's leader is a player (the applier's own sentence is skipped).
bool plot_reveal_players(World& w, EntityId faction, EntityId plot, EventId reveal, const std::vector<EntityId>& members, EntityId leader);
void release_plot_prisoners(World& w, Tick t);    // daily, serial, only with player slots: prison terms end
// A player's place (places.cpp, OP_P_PLACE, §20.19). place_check is the whole validation rule, shared by the applier and
// the bindings; the applier pushes {tick, slot, seq, 600 + PlaceReject} to diagnostics. `a` = the ext words after the action.
PlaceReject place_check(const World& w, EntityId actor, EntityId place, u8 action, const std::vector<i64>& a);
void apply_player_place(World& w, EntityId actor, u8 slot, u32 seq, const std::vector<i64>& ext);
void place_day(World& w, Tick t);                 // daily, serial, only with places: help, raids, one household comes or goes
// A den's raid of `town`'s ground falls on a place there instead: the raid's event, 0 when the town is the victim.
EventId place_takes_raid(World& w, EntityId lair, EntityId town, Tick t);
bool empty_place(const World& w, const Settlement& s);   // a founded place nobody lives in: hosts pass it by
u8 place_needs(const World& w, const Place& p);   // PlaceNeed bits: 0 = a household would come
void attach_place_roads(World& w);                // routes of settlements beyond the generated ones (a pure function of SETL)
std::vector<i64> pack_place_name(const std::string& name);
const char* place_reject_token(u8 reason);        // "too_close" ...
const char* place_reason_token(u8 reason);        // "hunger" | "fire" | ...
// Live caravan hazards (sys_economy.cpp, §20.11): serial, daily before the caravan pass, only while a player slot
// is active (the caller checks World::live_player). Weather, war detours and road raids on TRV_* streams.
void caravan_hazards(World& w, Tick t);
void relief_day(World& w, Tick t);        // sys_economy.cpp: a ruler sends grain to a hungry town (§20.21)
// A ruler's own works (sys_economy.cpp, §20.29): what a month's work in the town costs his chest, and whether it can be begun now.
fxl works_cost(const World& w, EntityId town);
DirectiveReject works_check(const World& w, EntityId town, u16 work);
void apply_works(World& w, EntityId ruler, EntityId town, u16 work);
u16 works_wanted(const World& w, EntityId town);  // what the town lacks most, as works_month sees it (TownWork)
void riot_day(World& w, Tick t);          // sys_economy.cpp: a hungry town whose ruler sent nothing rises (§20.27)
void works_month(World& w, Tick t);       // sys_economy.cpp: what lies over a crown's reserve is paid out as wages (§20.26)
fx outlaw_danger(const World& w, const Settlement& s);   // 0..1: outlaws on the way to a town (§20.11)
const char* caravan_hazard_token(u8 hazard);      // "weather" | "war" | "bandits" | "beasts" | "mud" | "snow" | "storm" | "pass_shut"
const char* directive_kind_token(u8 kind);        // "raise_taxes" ...
const char* directive_reject_token(u8 reason);    // "not_officer" ...
// The realm's monthly tax rate (sys_politics.cpp): the ruler's greed, then an active tax directive.
fx realm_tax_rate(const World& w, const Faction& f);
// Where a council or a free city rules the seat is voted on once a year, on the realm's own day (sys_politics.cpp, §20.24): mostly the
// same head again, and somebody with a name stood against him. Only while a player is joined; a player's own seat is not voted on.
int election_day_of(EntityId realm);                      // 0..359, the day of the year
void elections_day(World& w, Tick t);
void tax_day(World& w, Tick t);           // sys_politics.cpp: the turn of the year, a vast realm's governors reckon the levy (§20.22)
struct GrudgeView { fx weight = 0; EventId event = 0; u8 kind = GR_NONE; };
GrudgeView grudge_of(const World& w, const Person& p, Tick t);   // sys_people.cpp: the heaviest wrong of his own he holds against his ruler
const char* grudge_token(u8 g);
// Raises the realm's host at its capital (apply.cpp OP_RAISE_ARMY; also a muster directive). 0 if none raised.
EntityId raise_realm_army(World& w, EntityId faction, u32 troops, EventId cause);
bool apply_economy(World& w, const Command& c, const i64* ext);    // ops of sys_economy.cpp
bool apply_people(World& w, const Command& c, const i64* ext);     // ops of sys_people.cpp
bool apply_m4(World& w, const Command& c, const i64* ext);         // M4 ops: animals + situations (situations.cpp / animals.cpp)
bool apply_animal_season(World& w, const Command& c);              // animals.cpp
u32 settlement_tier_for_pop(u32 pop);
TagId role_of_good(u8 good);                                       // sys_people.cpp
void site_resources(const World& w, i32 x, i32 z, fx* out);        // worldgen.cpp: the land around a spot (NUM_RES)
EntityId hostile_host_near(const World& w, EntityId owner, i32 x, i32 z, i64 range);                    // sys_economy.cpp
void spawn_caravan(World& w, EntityId settlement);                 // worldgen.cpp (also on tier growth)

// Shared numbers (sys_economy.cpp) used by worldgen and views.
extern const fx kGoodBase[NUM_GOODS];
} // namespace chr
