// Tax at the collector (OP_P_TAX, SIM_CONTRACT §20.10): a player pays, pleads or refuses the realm's collector.
//   [1] neutral: a world without OP_P_TAX has no politics.tax_* line in KNOB; a set staged knob enters KNOB and,
//       without a player, changes no chunk but KNOB;
//   [2] validation: bad realm, bad outcome, bad amount, foreign settlement; a rejection reaches diagnostics as
//       300 + TaxReject and changes nothing but the slot's sequence number;
//   [3] effects vs a twin (same seed, same player): a paid 250 cp adds exactly 250 / politics.tax_cp_per_coin coin to
//       the treasury; a plea with 0 cp changes no treasury; a refusal raises the town's unrest by
//       politics.tax_refuse_unrest and lowers the ruler's and officers' opinion of the player by
//       politics.tax_refuse_opinion; the knobs scale both;
//   [4] save/load round trip after a refusal and a payment; the run continues bit-identically; a delta round trip.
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
using Sets = std::vector<std::pair<std::string, std::string>>;

int g_fails = 0;
void check(bool cond, const char* tag, const std::string& detail = "") {
    std::printf("%s [%s]%s%s\n", cond ? "PASS" : "FAIL", tag, detail.empty() ? "" : ": ", detail.c_str());
    if (!cond) ++g_fails;
}
std::string hex(u64 v) { char b[24]; std::snprintf(b, sizeof b, "0x%016llx", (unsigned long long)v); return b; }
bool make_world(Chronicle& ch, const Sets& sets = {}) {
    Knobs k; std::string err;
    if (!k.load(kSchema, kPreset, sets, err)) { std::fprintf(stderr, "knobs: %s\n", err.c_str()); return false; }
    return ch.create(k, kSeed);
}
std::vector<u64> chunks_but(const Chronicle& ch, std::vector<std::string> skip) {
    std::vector<ChunkHash> v;
    ch.state_hash(&v);
    std::vector<u64> out;
    for (auto& c : v) {
        bool keep = true;
        for (auto& s : skip) if (s == c.tag) keep = false;
        if (keep) out.push_back(c.hash);
    }
    return out;
}
EntityId pick_realm(const World& w) {
    for (auto& f : w.factions)
        if ((f.flags & FF_ALIVE) && f.kind == FK_REALM && f.capital && f.leader && f.settlements.size() >= 2) return f.id;
    return 0;
}
EntityId join(Chronicle& ch, EntityId sid) {
    ch.player_join(0, sid, 0, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
    for (auto& s : ch.world().slots) if (s.slot == 0) return s.person;
    return 0;
}
void tax(Chronicle& ch, EntityId pid, u32 seq, EntityId fid, i64 cp, i64 outcome, EntityId sid) {
    PlayerCommand pc; pc.actor_id = pid; pc.slot = 0; pc.client_seq = seq; pc.op = OP_P_TAX;
    pc.args[0] = (i64)fid; pc.args[1] = cp; pc.args[2] = outcome; pc.args[3] = (i64)sid;
    ch.submit_command(pc, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 1, nullptr);
}
void idle(Chronicle& ch) { ch.run_until(ch.world().tick + 1, nullptr); }
i64 last_reject(const World& w) { return w.diagnostics.size() >= 4 ? w.diagnostics.back() : -1; }
} // namespace

int main() {
    // Mid-month, mid-morning: no monthly faction pass (treasury) and no daily pass (unrest) in the minutes we look.
    const Tick T0 = 2 * TICKS_PER_YEAR + 7 * TICKS_PER_DAY + 9 * TICKS_PER_HOUR;
    // ---------------------------------------------------------------- [1] neutral
    {
        Chronicle a(nullptr, 64), b(nullptr, 64);
        if (!make_world(a) || !make_world(b, {{"politics.tax_refuse_unrest", "0.2"}, {"politics.tax_cp_per_coin", "20"}})) return 2;
        check(a.world().knob_text.find("politics.tax_") == std::string::npos, "neutral.knob_text_omits_staged_defaults");
        check(b.world().knob_text.find("politics.tax_cp_per_coin=20") != std::string::npos && b.world().P.tax_cp_per_coin == 20,
              "neutral.nondefault_staged_knob_in_knob_text");
        a.run_until(T0, nullptr); b.run_until(T0, nullptr);
        check(chunks_but(a, {"KNOB"}) == chunks_but(b, {"KNOB"}) && a.state_hash(nullptr) != b.state_hash(nullptr), "neutral.no_player_same_world");
    }
    // ---------------------------------------------------------------- [2] validation
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId fid = pick_realm(ch.world());
        check(fid != 0, "valid.realm_found");
        if (!fid) return 1;
        const World& w = ch.world();
        const EntityId cap = w.faction(fid).capital;
        const EntityId pid = join(ch, cap);
        check(pid && w.is_player(pid), "valid.player_joined");
        EntityId other = 0;
        for (auto& f : w.factions) if (f.id != fid && (f.flags & FF_ALIVE) && f.kind == FK_REALM && f.capital) { other = f.id; break; }
        check(tax_check(w, w.faction(fid).leader, fid, 10, TAX_PAID, cap) == TR_NO_ACTOR, "valid.not_a_player");
        check(tax_check(w, pid, 0, 10, TAX_PAID, cap) == TR_BAD_REALM, "valid.bad_realm");
        check(tax_check(w, pid, fid, 10, 7, cap) == TR_BAD_OUTCOME, "valid.bad_outcome");
        check(tax_check(w, pid, fid, -5, TAX_PAID, cap) == TR_BAD_AMOUNT && tax_check(w, pid, fid, 10001, TAX_REFUSED, cap) == TR_BAD_AMOUNT && tax_check(w, pid, fid, 10000, TAX_REFUSED, cap) == TR_OK,
              "valid.bad_amount");
        check(other && tax_check(w, pid, fid, 10, TAX_PAID, w.faction(other).capital) == TR_BAD_SETTLEMENT, "valid.foreign_town");
        check(tax_check(w, pid, fid, 10, TAX_PAID, cap) == TR_OK, "valid.ok");
        const fxl t0 = w.faction(fid).treasury;
        tax(ch, pid, 1, fid, 100, TAX_PAID, other ? w.faction(other).capital : 0);
        check(last_reject(w) == 300 + TR_BAD_SETTLEMENT && w.faction(fid).treasury == t0, "valid.reject_reaches_diagnostics",
              std::to_string(last_reject(w)));
        tax(ch, pid, 2, fid, 100, TAX_PAID, cap);
        check(w.faction(fid).treasury == t0 + fxl_from_int(10), "valid.next_seq_applies");
    }
    // ---------------------------------------------------------------- [3] effects vs a twin
    {
        Chronicle base(nullptr, 64), paid(nullptr, 64), refused(nullptr, 64), harsh(nullptr, 64);
        if (!make_world(base) || !make_world(paid) || !make_world(refused) ||
            !make_world(harsh, {{"politics.tax_refuse_unrest", "0.2"}, {"politics.tax_refuse_opinion", "300"}, {"politics.tax_cp_per_coin", "5"}}))
            return 2;
        for (Chronicle* c : {&base, &paid, &refused, &harsh}) c->run_until(T0, nullptr);
        const EntityId fid = pick_realm(base.world()), cap = base.world().faction(fid).capital;
        const EntityId p0 = join(base, cap), p1 = join(paid, cap), p2 = join(refused, cap), p3 = join(harsh, cap);
        check(p0 == p1 && p1 == p2 && p2 == p3 && base.state_hash(nullptr) == paid.state_hash(nullptr), "effect.twins_identical_before");
        // The officers (ruler, heir, office holders, nobles, officials) know the newcomer a little first.
        const TaxStanding s0 = tax_standing(base.world(), fid, p0);
        idle(base);
        tax(paid, p1, 1, fid, 250, TAX_PAID, cap);
        tax(refused, p2, 1, fid, 0, TAX_REFUSED, cap);
        tax(harsh, p3, 1, fid, 0, TAX_REFUSED, cap);
        const World& wb = base.world(); const World& wp = paid.world(); const World& wr = refused.world(); const World& wh = harsh.world();
        const fxl dt = wp.faction(fid).treasury - wb.faction(fid).treasury;
        char b[256];
        std::snprintf(b, sizeof b, "treasury %lld -> %lld coin (+%lld/65536)", (long long)fxl_floor(wb.faction(fid).treasury),
                      (long long)fxl_floor(wp.faction(fid).treasury), (long long)dt);
        check(dt == fxl_from_int(25), "effect.paid_250cp_is_25_coin", b);
        std::string diff;
        {
            std::vector<ChunkHash> va, vb;
            base.state_hash(&va); paid.state_hash(&vb);
            for (size_t i = 0; i < va.size() && i < vb.size(); ++i) if (va[i].hash != vb[i].hash) diff += std::string(va[i].tag) + " ";
        }
        check(chunks_but(base, {"FCTN", "PSLT", "JRNL", "SCHD"}) == chunks_but(paid, {"FCTN", "PSLT", "JRNL", "SCHD"}), "effect.paid_touches_only_the_treasury",
              "differs: " + diff);
        const fx u0 = wb.settlement(cap).unrest, u1 = wr.settlement(cap).unrest, u2 = wh.settlement(cap).unrest;
        std::snprintf(b, sizeof b, "unrest x1000 %d -> %d (harsh %d)", (int)((i64)u0 * 1000 / 65536), (int)((i64)u1 * 1000 / 65536),
                      (int)((i64)u2 * 1000 / 65536));
        check(u1 == fx_min(FX_ONE, fx_add(u0, FXR(5, 100))) && u2 == fx_min(FX_ONE, fx_add(u0, FXR(2, 10))), "effect.refusal_unrest", b);
        check(wr.faction(fid).treasury == wb.faction(fid).treasury, "effect.refusal_pays_nothing");
        const TaxStanding sb = tax_standing(wb, fid, p0), sr = tax_standing(wr, fid, p2), sh = tax_standing(wh, fid, p3);
        std::snprintf(b, sizeof b, "ruler %d -> %d (harsh %d); officers %d, mean %d -> %d (harsh %d)", sb.ruler, sr.ruler, sh.ruler,
                      sb.officers, sb.mean, sr.mean, sh.mean);
        check(sb.officers > 0 && sr.ruler == std::max(-1000, sb.ruler - 80) && sh.ruler == std::max(-1000, sb.ruler - 300) &&
              sr.mean < sb.mean && sh.mean < sr.mean, "effect.refusal_standing", b);
        (void)s0;
        // A small sum refused costs its share of both (a0, 1/10000), not the whole.
        {
            Chronicle sm(nullptr, 64);
            make_world(sm); sm.run_until(T0, nullptr);
            const EntityId ps = join(sm, cap);
            tax(sm, ps, 1, fid, 1000, TAX_REFUSED, cap);
            const TaxStanding ss = tax_standing(sm.world(), fid, ps);
            const fx us = sm.world().settlement(cap).unrest;
            std::snprintf(b, sizeof b, "ruler %d -> %d, unrest raw %d -> %d", sb.ruler, ss.ruler, (int)u0, (int)us);
            check(ss.ruler == std::max(-1000, sb.ruler - 8) && us == fx_min(FX_ONE, fx_add(u0, FXR(5, 100) / 10)) &&
                  sm.world().faction(fid).treasury == wb.faction(fid).treasury, "effect.refusal_by_its_share", b);
        }
        // A plea that ends at 0 cp pays nothing; a plea that pays pays.
        Chronicle pl(nullptr, 64);
        make_world(pl); pl.run_until(T0, nullptr);
        const EntityId p4 = join(pl, cap);
        const fxl tp = pl.world().faction(fid).treasury;
        tax(pl, p4, 1, fid, 0, TAX_PLEADED, cap);
        const bool none = pl.world().faction(fid).treasury == tp;
        tax(pl, p4, 2, fid, 30, TAX_PLEADED, cap);
        check(none && pl.world().faction(fid).treasury == tp + fxl_from_int(3), "effect.plea_pays_what_it_pays");
        // Harsh: 5 cp a coin.
        Chronicle hp(nullptr, 64);
        make_world(hp, {{"politics.tax_cp_per_coin", "5"}}); hp.run_until(T0, nullptr);
        const EntityId p5 = join(hp, cap);
        const fxl th = hp.world().faction(fid).treasury;
        tax(hp, p5, 1, fid, 250, TAX_PAID, cap);
        check(hp.world().faction(fid).treasury == th + fxl_from_int(50), "effect.cp_per_coin_knob");
    }
    // ---------------------------------------------------------------- [4] save/load and delta
    {
        Chronicle ch(nullptr, 64);
        if (!make_world(ch)) return 2;
        ch.run_until(T0, nullptr);
        const EntityId fid = pick_realm(ch.world()), cap = ch.world().faction(fid).capital;
        const EntityId pid = join(ch, cap);
        std::vector<u8> before = ch.save_bytes();
        tax(ch, pid, 1, fid, 0, TAX_REFUSED, cap);
        tax(ch, pid, 2, fid, 480, TAX_PAID, cap);
        const u64 h = ch.state_hash(nullptr);
        std::vector<u8> snap = ch.save_bytes();
        Chronicle re(nullptr, 64); std::string err;
        check(re.load_bytes(snap, kSchema, err) && re.state_hash(nullptr) == h, "save.round_trip", err);
        const Tick end = ch.world().tick + 2 * TICKS_PER_MONTH;
        ch.run_until(end, nullptr); re.run_until(end, nullptr);
        check(ch.state_hash(nullptr) == re.state_hash(nullptr), "save.continues_identically", hex(ch.state_hash(nullptr)));
        Chronicle b0(nullptr, 64), cur(nullptr, 64);
        check(b0.load_bytes(before, kSchema, err) && cur.load_bytes(snap, kSchema, err), "delta.load", err);
        std::vector<u8> d = cur.encode_delta(b0);
        check(b0.apply_delta(d, err) && b0.state_hash(nullptr) == cur.state_hash(nullptr), "delta.round_trip", err);
    }
    std::printf("tax: %s (%d failure%s)\n", g_fails ? "FAIL" : "ok", g_fails, g_fails == 1 ? "" : "s");
    return g_fails ? 1 : 0;
}
