// Player directives (P5 leader verbs: OP_P_DIRECTIVE, the DIRV table, PolicyEnacted/PolicyRepealed).
//   [1] hash neutrality: a world with no directive has no DIRV in its hash, save or delta, and its KNOB holds
//       no staged politics.directive_* line (a non-default staged knob does enter KNOB);
//   [2] validation: not sworn, not an officer, one decree of each kind per realm (raise repeals lower), at peace, bad settlement,
//       treasury; rejections reach diagnostics as 100 + DirectiveReject;
//   [3] effects on the same seed vs a twin without the directive: raise_taxes lifts treasury and unrest,
//       lower_taxes lowers both; muster raises the host at once in peace and keeps it; build_wall pays and
//       raises the walls; the directive lapses after politics.directive_days with a PolicyRepealed event;
//   [4] save/load round trip and a delta with an active directive; the run continues bit-identically.
#include <cstdio>
#include <string>
#include <vector>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"

using namespace chr;

namespace {
const std::string kPreset = "../data/config/presets/old_empire.json";
const std::string kSchema = "../data/config/schema.json";
const u64 kSeed = 1;

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string hex(u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return b; }

bool make_world(Chronicle& ch, const std::vector<std::pair<std::string, std::string>>& sets = {}) {
    Knobs k; std::string err;
    if (!k.load(kSchema, kPreset, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, kSeed);
}
// The first living realm with a capital and at least two towns (deterministic).
EntityId pick_realm(const World& w, bool want_peace) {
    for (auto& f : w.factions)
        if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && f.capital && f.settlements.size() >= 2 && f.treasury > fxl_from_int(500) &&
            (!want_peace || f.wars.empty()))
            return f.id;
    return 0;
}
// Run to `t`, join slot 0 as a newcomer at the realm's capital, and make the newcomer famous enough to direct.
EntityId setup_player(Chronicle& ch, EntityId fid, Tick t, bool famous = true) {
    ch.run_until(t, nullptr);
    ch.player_join(0, ch.world().faction(fid).capital, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    EntityId pid = 0;
    for (auto& s : ch.world().slots) if (s.slot == 0) pid = s.person;
    if (pid && famous) ch.world_mut().person(pid).fame = fx_from_int(2);
    return pid;
}
void directive(Chronicle& ch, EntityId pid, u32 seq, EntityId fid, u8 kind, EntityId target = 0) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq; pc.op = OP_P_DIRECTIVE;
    pc.args[0] = (i64)fid; pc.args[1] = kind; pc.args[2] = (i64)target;
    ch.submit_command(pc, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
}
i64 last_reject(const World& w) { return w.diagnostics.size() >= 4 ? w.diagnostics.back() : -1; }
fx mean_unrest(const World& w, EntityId fid) {
    i64 sum = 0, n = 0;
    for (EntityId sid : w.faction(fid).settlements) { sum += w.settlement(sid).unrest; ++n; }
    return n ? (fx)(sum / n) : 0;
}
bool has_chunk(const std::vector<ChunkHash>& v, const char* tag) {
    for (auto& c : v) if (std::string(c.tag) == tag) return true;
    return false;
}
size_t count_events(const World& w, u16 kind) { size_t n = 0; for (auto& e : w.events) if (e.kind == kind) ++n; return n; }
const Event* last_event(const World& w, u16 kind) {
    for (size_t i = w.events.size(); i-- > 0;) if (w.events[i].kind == kind) return &w.events[i];
    return nullptr;
}
} // namespace

int main() {
    const Tick T0 = 2 * TICKS_PER_YEAR;
    // ---------------------------------------------------------------- [1] hash neutrality
    {
        Chronicle a(nullptr, 64);
        if (!make_world(a)) return 2;
        a.run_until(T0, nullptr);
        std::vector<ChunkHash> chunks;
        a.state_hash(&chunks);
        check(!has_chunk(chunks, "DIRV") && has_chunk(chunks, "PSLT"), "neutral.hash_skips_empty_dirv", std::to_string(chunks.size()) + " chunks");
        std::vector<u8> b = a.save_bytes();
        std::string bytes(b.begin(), b.end());
        check(bytes.find("DIRV") == std::string::npos, "neutral.save_without_dirv");
        check(a.world().knob_text.find("politics.directive_") == std::string::npos, "neutral.knob_text_omits_staged_defaults");
        Chronicle c(nullptr, 64);
        if (!make_world(c, {{"politics.directive_days", "30"}})) return 2;
        check(c.world().knob_text.find("politics.directive_days=30") != std::string::npos && c.world().P.dir_days == 30,
              "neutral.nondefault_staged_knob_in_knob_text");
        Chronicle d(nullptr, 64); std::string err;
        check(d.load_bytes(b, kSchema, err) && d.state_hash(nullptr) == a.state_hash(nullptr), "neutral.reload_no_dirv", err);
    }
    // ---------------------------------------------------------------- [2] validation
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId fid = pick_realm(ch.world(), true);
        check(fid != 0, "valid.realm_found");
        if (!fid) return 1;
        const EntityId pid = setup_player(ch, fid, T0, false);
        const World& w = ch.world();
        check(pid && w.person(pid).liege == fid, "valid.player_sworn_to_realm");
        check(directive_check(w, pid, fid, DIR_RAISE_TAXES, 0) == DR_NOT_OFFICER, "valid.newcomer_not_officer");
        directive(ch, pid, 1, fid, DIR_RAISE_TAXES);
        check(w.directives.empty() && last_reject(w) == 100 + DR_NOT_OFFICER, "valid.reject_reaches_diagnostics",
              std::to_string(last_reject(w)));
        ch.world_mut().person(pid).fame = fx_from_int(2);
        EntityId other = 0;
        for (auto& f : w.factions) if (f.id != fid && (f.flags & FF_ALIVE) && f.kind == FK_REALM) { other = f.id; break; }
        check(directive_check(w, pid, other, DIR_RAISE_TAXES, 0) == DR_NOT_SWORN, "valid.not_sworn_elsewhere");
        check(directive_check(w, pid, fid, DIR_MAKE_PEACE, 0) == DR_AT_PEACE, "valid.make_peace_needs_war");
        EntityId foreign = other ? w.faction(other).capital : 0;
        check(directive_check(w, pid, fid, DIR_BUILD_WALL, foreign) == DR_BAD_SETTLEMENT, "valid.wall_needs_own_town");
        check(directive_check(w, pid, fid, DIR_NONE, 0) == DR_BAD_KIND, "valid.bad_kind");
        ch.world_mut().faction(fid).treasury = 0;
        check(directive_check(w, pid, fid, DIR_BUILD_WALL, w.faction(fid).capital) == DR_TREASURY, "valid.wall_needs_coin");
        ch.world_mut().faction(fid).treasury = fxl_from_int(5000);
        directive(ch, pid, 2, fid, DIR_LOWER_TAXES);
        check(w.directives.size() == 1 && w.directives[0].kind == DIR_LOWER_TAXES, "valid.famous_sworn_member_directs");
        const Event* en = last_event(w, EK_POLICY_ENACTED);
        check(en && en->actors[0].id == pid && en->actors[1].id == fid && en->subkind == DIR_LOWER_TAXES &&
              en->base_importance >= FXR(1, 2) && en->place == w.faction(fid).capital && (en->flags & EF_PLAYER),
              "valid.policy_enacted_event");
        directive(ch, pid, 3, fid, DIR_LOWER_TAXES);
        check(w.directives.size() == 1 && last_reject(w) == 100 + DR_ACTIVE, "valid.one_active_per_kind");
        // Several measures in a season: a muster beside the tax decree; raising the taxes repeals the lowering.
        directive(ch, pid, 4, fid, DIR_MUSTER);
        check(w.directives.size() == 2 && w.directive_of(fid, DIR_MUSTER) && w.directive_of(fid, DIR_LOWER_TAXES),
              "valid.two_kinds_hold_together");
        const size_t ev_before = w.events.size();
        directive(ch, pid, 5, fid, DIR_RAISE_TAXES);
        bool repealed = false;
        for (size_t i = ev_before; i < w.events.size(); ++i)
            if (w.events[i].kind == EK_POLICY_REPEALED && w.events[i].subkind == DIR_LOWER_TAXES) repealed = true;
        check(w.directives.size() == 2 && w.directive_of(fid, DIR_RAISE_TAXES) && !w.directive_of(fid, DIR_LOWER_TAXES) &&
              repealed, "valid.raise_repeals_lower");
        bool sorted = true;
        for (size_t i = 1; i < w.directives.size(); ++i)
            if (w.directives[i - 1].faction == w.directives[i].faction && w.directives[i - 1].kind >= w.directives[i].kind) sorted = false;
        check(sorted, "valid.table_sorted_by_kind");
    }
    // ---------------------------------------------------------------- [3] effects vs a twin (same seed, same player)
    {
        Chronicle base(nullptr, 64), up(nullptr, 64), down(nullptr, 64);
        if (!make_world(base) || !make_world(up) || !make_world(down)) return 2;
        base.run_until(T0, nullptr);
        const EntityId fid = pick_realm(base.world(), true);
        const EntityId p0 = setup_player(base, fid, T0), p1 = setup_player(up, fid, T0), p2 = setup_player(down, fid, T0);
        check(p0 == p1 && p1 == p2 && base.state_hash(nullptr) == up.state_hash(nullptr), "effect.twins_identical_before");
        directive(up, p1, 1, fid, DIR_RAISE_TAXES);
        directive(down, p2, 1, fid, DIR_LOWER_TAXES);
        base.run_until(base.world().tick + 1, nullptr);
        const Tick end = T0 + 4 * TICKS_PER_MONTH;
        base.run_until(end, nullptr); up.run_until(end, nullptr); down.run_until(end, nullptr);
        const Faction& fb = base.world().faction(fid); const Faction& fu = up.world().faction(fid); const Faction& fd = down.world().faction(fid);
        const fx ub = mean_unrest(base.world(), fid), uu = mean_unrest(up.world(), fid), ud = mean_unrest(down.world(), fid);
        char b[256];
        std::snprintf(b, sizeof b, "treasury base %lld raise %lld lower %lld; unrest x1000 base %d raise %d lower %d; tax x10000 %d/%d/%d",
                      (long long)fxl_floor(fb.treasury), (long long)fxl_floor(fu.treasury), (long long)fxl_floor(fd.treasury),
                      (int)(ub * 1000 / 65536), (int)(uu * 1000 / 65536), (int)(ud * 1000 / 65536),
                      (int)((i64)realm_tax_rate(base.world(), fb) * 10000 / 65536), (int)((i64)realm_tax_rate(up.world(), fu) * 10000 / 65536),
                      (int)((i64)realm_tax_rate(down.world(), fd) * 10000 / 65536));
        check(fu.treasury > fb.treasury && fd.treasury < fb.treasury, "effect.taxes_move_treasury", b);
        check(uu > ub && ud < ub, "effect.taxes_move_unrest", b);
    }
    {   // muster + lapse (politics.directive_days = 30, obeyed)
        Chronicle ch(nullptr, 64);
        if (!make_world(ch, {{"politics.directive_days", "30"}})) return 2;
        ch.run_until(T0, nullptr);
        const EntityId fid = pick_realm(ch.world(), true);
        const EntityId pid = setup_player(ch, fid, T0);
        const World& w = ch.world();
        const bool had_army = w.faction(fid).army && (w.party(w.faction(fid).army).flags & PTF_ALIVE);
        i64 host = 0;
        const fxl quote = directive_cost(w, fid, DIR_MUSTER, &host), before = w.faction(fid).treasury;
        directive(ch, pid, 1, fid, DIR_MUSTER);
        const EntityId army = w.faction(fid).army;
        check(quote > 0 && before - w.faction(fid).treasury == quote && army && (i64)w.party(army).troops == host,
              "muster.charged_as_quoted", std::to_string(fxl_floor(quote)) + " for " + std::to_string(host) + " men");
        check(directive_cost(w, fid, DIR_MUSTER) == 0, "muster.host_under_arms_costs_nothing_more");
        const bool up = army && (w.party(army).flags & PTF_ALIVE);
        check(!had_army && up && w.faction(fid).wars.empty(), "muster.host_raised_in_peace",
              up ? std::to_string(w.party(army).troops) + " troops" : "none");
        const Event* ar = last_event(w, EK_ARMY_RAISED);
        check(ar && ar->causes[0] == w.directives[0].event, "muster.army_caused_by_decree");
        ch.run_until(w.tick + 10 * TICKS_PER_DAY, nullptr);
        check(army && (w.party(army).flags & PTF_ALIVE), "muster.host_kept_under_arms");
        const size_t rep0 = count_events(w, EK_POLICY_REPEALED);
        ch.run_until(T0 + 40 * TICKS_PER_DAY, nullptr);
        const Event* rp = last_event(w, EK_POLICY_REPEALED);
        check(w.directives.empty() && count_events(w, EK_POLICY_REPEALED) == rep0 + 1 && rp && rp->subkind == DIR_MUSTER &&
              rp->actors[0].id == pid, "lapse.policy_repealed_after_directive_days");
        ch.run_until(w.tick + 2 * TICKS_PER_DAY, nullptr);
        check(!(w.party(army).flags & PTF_ALIVE) || !w.faction(fid).wars.empty(), "lapse.host_disbands_after");
    }
    {   // build_wall
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId fid = pick_realm(ch.world(), false);
        const EntityId pid = setup_player(ch, fid, T0);
        const World& w = ch.world();
        EntityId town = 0;
        for (EntityId sid : w.faction(fid).settlements) if (sid != w.faction(fid).capital && w.settlement(sid).walls < 3) { town = sid; break; }
        const u8 walls0 = town ? w.settlement(town).walls : 0;
        const fxl t0 = w.faction(fid).treasury;
        const fxl quote = directive_cost(w, fid, DIR_BUILD_WALL);
        directive(ch, pid, 1, fid, DIR_BUILD_WALL, town);
        check(quote > 0 && w.faction(fid).treasury == t0 - quote, "wall.charged_as_quoted", std::to_string(fxl_floor(quote)));
        check(town && w.settlement(town).walls == walls0 + 1 && w.faction(fid).treasury == t0 - w.P.dir_wall_cost,
              "wall.walls_rise_treasury_pays", std::to_string(walls0) + "->" + std::to_string(town ? w.settlement(town).walls : 0));
        const Event* en = last_event(w, EK_POLICY_ENACTED);
        check(en && en->place == town && en->actors[2].id == town, "wall.event_at_target_town");
    }
    // ---------------------------------------------------------------- [4] save/load and delta with a directive
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId fid = pick_realm(ch.world(), true);
        const EntityId pid = setup_player(ch, fid, T0);
        std::vector<u8> before = ch.save_bytes();
        directive(ch, pid, 1, fid, DIR_RAISE_TAXES);
        ch.run_until(ch.world().tick + 5 * TICKS_PER_DAY, nullptr);
        std::vector<ChunkHash> chunks;
        const u64 h = ch.state_hash(&chunks);
        check(has_chunk(chunks, "DIRV"), "save.dirv_hashed_when_active");
        std::vector<u8> snap = ch.save_bytes();
        Chronicle re(nullptr, 64); std::string err;
        const bool ok = re.load_bytes(snap, kSchema, err);
        check(ok && re.state_hash(nullptr) == h && re.world().directives.size() == 1 &&
              re.world().directives[0].kind == DIR_RAISE_TAXES && re.world().directives[0].issuer == pid, "save.round_trip", err);
        const Tick end = ch.world().tick + 3 * TICKS_PER_MONTH;
        ch.run_until(end, nullptr); re.run_until(end, nullptr);
        check(ch.state_hash(nullptr) == re.state_hash(nullptr), "save.continues_identically", hex(ch.state_hash(nullptr)));
        Chronicle b0(nullptr, 64), b1(nullptr, 64), cur(nullptr, 64);
        check(b0.load_bytes(before, kSchema, err) && b1.load_bytes(before, kSchema, err) && cur.load_bytes(snap, kSchema, err), "delta.load", err);
        std::vector<u8> d = cur.encode_delta(b0);
        check(b0.apply_delta(d, err) && b0.state_hash(nullptr) == cur.state_hash(nullptr) && b0.world().directives.size() == 1,
              "delta.base_to_active", err);
        ch.run_until(T0 + 200 * TICKS_PER_DAY, nullptr);                 // past politics.directive_days: lapsed
        check(ch.world().directives.empty(), "delta.lapsed_by_day_200");
        std::vector<u8> fwd = ch.encode_delta(cur);
        check(cur.apply_delta(fwd, err) && cur.state_hash(nullptr) == ch.state_hash(nullptr) && cur.world().directives.empty(),
              "delta.active_to_empty", err);
        (void)b1;
    }
    std::printf("directives: %s (%d failure%s)\n", g_fails ? "FAIL" : "ok", g_fails, g_fails == 1 ? "" : "s");
    return g_fails ? 1 : 0;
}
