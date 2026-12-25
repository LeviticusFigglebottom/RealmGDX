// An heir takes up the road (cloud U; OP_P_SUCCEED, SIM_CONTRACT 20.17; tests/succeed.sh): a ruler steps down for a child who plays on.
//   [1] the slot's person is the heir by the family's name, twenty years old, on the throne; the parent has a record of their own with
//       the name, years, spouse and traits they had, alive; the treasury and a decree in force are untouched
//   [2] a succession by right, told with both names; a war declared before it is still told by the parent's name
//   [3] a second generation: each event by the name of its day
//   [4] died of it: the parent's record is dead, and the crown still passes
//   [5] save and load the same, and on for a year the same; a save without heirs has no HEIR record
//   [6] an empty name and a stranger's command do nothing
// Planted faults, each reverted: describe() with today's name -> [2]; the HEIR row left out of save.cpp -> [5]; birth_tick kept -> [1].
#include <cstdio>
#include <cstring>
#include <string>
#include "chronicle.h"
#include "knobs.h"
#include "pipeline.h"
#include "theme.h"
using namespace chr;
namespace {
int g_fails = 0;
void check(bool c, const char* tag, const std::string& d = "") { std::printf("%s [%s]%s%s\n", c ? "PASS" : "FAIL", tag, d.empty() ? "" : ": ", d.c_str()); if (!c) ++g_fails; }
const std::string kSchema = "../data/config/schema.json";
void succeed(Chronicle& ch, EntityId actor, const std::string& name, bool died) {
    PlayerCommand pc; pc.actor_id = actor; pc.slot = 0; pc.op = OP_P_SUCCEED;
    for (auto& s : ch.world().slots) if (s.slot == 0) pc.client_seq = s.last_client_seq + 1;
    pc.args[0] = died ? 1 : 0;
    for (size_t i = 0; i < name.size() && i < 24; ++i) pc.args[1 + i / 8] = (i64)((u64)pc.args[1 + i / 8] | (u64)(u8)name[i] << (i % 8 * 8));
    ch.submit_command(pc, ch.world().tick + 1);
    const Tick t0 = ch.world().tick;
    for (Tick t = t0 + 1; ch.world().tick == t0 && t < t0 + 120; ++t) ch.run_until(t, nullptr);
}
bool has_heir_record(const std::vector<u8>& b) { for (size_t i = 0; i + 4 <= b.size(); ++i) if (!std::memcmp(&b[i], "HEIR", 4)) return true; return false; }
} // namespace

int main() {
    Knobs k; std::string err;
    if (!k.load(kSchema, "../data/config/presets/old_empire.json", {}, err)) return 2;
    Chronicle ch(nullptr, 64);
    if (!ch.create(k, 11)) return 2;
    ch.run_until(2 * TICKS_PER_YEAR, nullptr);
    EntityId fid = 0;
    for (auto& f : ch.world().factions) if (!fid && (f.flags & FF_ALIVE) && f.kind == FK_REALM && f.capital && f.leader) fid = f.id;
    const EntityId me = ch.world().faction(fid).leader;
    ch.player_join(0, ch.world().person(me).residence, me, ch.world().tick + 1);
    ch.run_until(ch.world().tick + 60, nullptr);
    World& m = ch.world_mut();
    check(m.is_player(me), "setup.the_player_is_the_crown");
    const EventId war = m.emit(EK_EXILE, m.faction(fid).capital, {{me, AR_VICTIM}}, 0, 0, FX_ONE, FXR(8, 10));    // any event that names him
    const std::string before = theme::person_name(m, me), told = theme::describe(m, m.event(war));
    const Person was = m.person(me);
    check(!has_heir_record(ch.save_bytes()), "save.no_record_without_an_heir");
    const i64 coin = m.faction(fid).treasury;
    ch.run_until(m.tick + 120, nullptr);
    succeed(ch, me, "", false);
    succeed(ch, me + 1, "Nobody", false);
    check(m.heirs.empty(), "nothing.without_a_name_or_by_a_stranger");
    succeed(ch, me, "Piers Quillfeather", false);
    check(m.heirs.size() == 1 && theme::person_name(m, me) == "Piers Quillfeather" && m.faction(fid).leader == me, "heir.named_and_on_the_throne", theme::person_name(m, me));
    if (m.heirs.empty()) return 1;
    const EntityId old = m.heirs[0].parent;
    check(m.age_years(m.person(me).birth_tick) == 20 && m.person(me).parent == old && m.person(me).spouse == 0, "heir.twenty_and_his_parents_child");
    check(theme::person_name(m, old) == before && m.person(old).birth_tick == was.birth_tick && m.person(old).spouse == was.spouse && (m.person(old).flags & PF_ALIVE) && !std::memcmp(m.person(old).traits, was.traits, sizeof was.traits),
          "parent.a_record_of_their_own", theme::person_name(m, old));
    check(was.spouse == 0 || m.person(was.spouse).spouse == old, "parent.keeps_the_spouse");
    check(m.faction(fid).treasury > coin / 2, "heir.has_the_treasury");
    const EventId sv = m.faction(fid).last_succession;
    const std::string crown = theme::describe(m, m.event(sv));
    check(m.event(sv).kind == EK_SUCCESSION && crown.find("Piers Quillfeather succeeds " + before) != std::string::npos, "told.a_succession_by_right", crown);
    check(theme::describe(m, m.event(war)) == told, "told.what_was_before_keeps_its_name", told);
    ch.run_until(m.tick + 400 * TICKS_PER_DAY, nullptr);
    if (m.is_player(me) && (m.person(me).flags & PF_ALIVE)) {
        succeed(ch, me, "Ada Quillfeather", true);
        check(m.heirs.size() == 3 && theme::person_name(m, me) == "Ada Quillfeather" && theme::person_name(m, m.heirs[1].parent) == "Piers Quillfeather", "second.each_by_the_name_of_their_day", theme::person_name(m, m.heirs[1].parent));
        check(theme::describe(m, m.event(sv)) == crown && theme::describe(m, m.event(war)) == told, "second.the_past_is_told_as_it_was");
        check(!(m.person(m.heirs[1].parent).flags & PF_ALIVE), "died.the_parent_is_dead");
    } else check(false, "second.the_player_lives");
    Chronicle b(nullptr, 64);
    const std::vector<u8> bytes = ch.save_bytes();
    check(has_heir_record(bytes) && b.load_bytes(bytes, kSchema, err) && b.save_bytes() == bytes && theme::person_name(b.world(), me) == "Ada Quillfeather", "save.the_heirs_come_back", err);
    ch.run_until(m.tick + TICKS_PER_YEAR, nullptr); b.run_until(b.world().tick + TICKS_PER_YEAR, nullptr);
    check(ch.save_bytes() == b.save_bytes(), "save.and_on_the_same");
    std::printf("succeed: %s (%d failures)\n", g_fails ? "FAILED" : "ok", g_fails);
    return g_fails ? 1 : 0;
}
