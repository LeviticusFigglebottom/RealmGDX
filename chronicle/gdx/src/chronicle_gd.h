// Godot binding of the Chronicle (M1 Track S). Read-only query views + journaled commands only:
// Godot never mutates World directly (SIM_CONTRACT §15.3). Floats appear only at this boundary.
#pragma once
#include <memory>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include "chronicle.h"
#include "pool.h"

namespace godot {

class ChronicleView;

class Chronicle : public RefCounted {
    GDCLASS(Chronicle, RefCounted)

public:
    Chronicle();
    ~Chronicle() override;

    // Lifecycle
    bool create(const String& preset_path, int64_t seed, const String& schema_path);
    bool create_with(const String& preset_path, int64_t seed, const String& schema_path, const Dictionary& sets);
    String get_error() const { return err_; }
    String get_rule_report() const { return rule_report_; }    // last create(): rule hits + derived values
    void set_threads(int n);
    bool save_snapshot(const String& path) const;
    bool load_snapshot(const String& path, const String& schema_path);

    // Time
    void advance_days(int64_t days);
    void run_years(int64_t years);
    void run_to_tick(int64_t tick);
    int64_t get_tick() const;
    int64_t get_year() const;
    String get_date() const;
    int64_t get_seed() const;

    // Hashes (§16.1): same text as chronicle_cli --hash
    String state_hash() const;
    String hash_line() const;

    // Views
    Array get_realms() const;
    Array get_settlements() const;
    Array get_provinces() const;
    Array get_notables(int64_t limit) const;
    Array commoners(int64_t settlement_id) const;
    Array household_people(int64_t household_id) const;
    bool promote(int64_t household_id, int64_t member, const String& role);
    Array get_parties() const;
    // Players (SIM_CONTRACT §20; the M1 binding of MULTIPLAYER_READY's API).
    bool player_join(int64_t slot, int64_t settlement_id, int64_t adopt_person);
    bool player_leave(int64_t slot, int64_t client_seq);
    bool submit_command(int64_t actor_id, int64_t slot, int64_t op, const PackedInt64Array& args, int64_t client_seq);
    bool set_focus_province(int64_t slot, int64_t province_id, int64_t client_seq);
    bool request_compression(int64_t slot, int64_t factor, int64_t client_seq);
    Array get_players() const;
    PackedInt64Array region_provinces() const;
    int64_t compression_factor() const;
    // Player directives (P5 leader verbs; chronicle/src/players.cpp). Journaled like every player command.
    bool submit_directive(int64_t actor_id, int64_t slot, int64_t kind, int64_t settlement_id, int64_t client_seq);
    Dictionary directive_check(int64_t actor_id, int64_t kind, int64_t settlement_id) const;
    Array get_directives() const;
    Array war_targets(int64_t actor_id) const;
    Array war_terms(int64_t actor_id) const;          // cloud U: the actor's realm's wars, their score and the terms open
    Dictionary get_realm_policy(int64_t faction_id) const;
    Array directive_rejections(int64_t since_index) const;
    bool submit_battle(int64_t actor_id, int64_t slot, int64_t our_army, int64_t enemy_army, int64_t phase_outcome, int64_t counts, int64_t client_seq);
    Array battle_rejections(int64_t since_index) const;
    bool submit_tax(int64_t actor_id, int64_t slot, int64_t realm_id, int64_t paid_cp, int64_t outcome, int64_t settlement_id, int64_t client_seq);
    Array tax_rejections(int64_t since_index) const;
    int64_t opinion_of(int64_t who, int64_t whom) const;   // what one living person thinks of another, -1000..1000; 0 for a stranger (cloud PR, for X)
    Dictionary realm_standing(int64_t realm_id, int64_t person_id) const;
    // A town that has risen for bread (OP_P_RIOT, SIM_CONTRACT §20.28): way = RiotWay (1 bread, 2 a word to the ruler, 3 with the crowd, 4 with
    // the watch). riot_state: {} while the town is quiet, else {rose, since, until, ruler, from, load, days: the cart that would leave tonight}.
    bool submit_riot(int64_t actor_id, int64_t slot, int64_t settlement_id, int64_t way, int64_t amount, int64_t client_seq);
    String riot_check(int64_t actor_id, int64_t settlement_id, int64_t way, int64_t amount) const;
    Dictionary riot_state(int64_t settlement_id, int64_t pledge_cp) const;
    // Whoever spoke for a risen town before the bench (OP_P_TRIAL, SIM_CONTRACT §20.30): verdict = TrialStep (2 let go, 3 fined, 4 sent away), side =
    // TrialSide (1 for, 2 against, 3 paid the fine). trial_state: {} when nobody is called there, else {called, who, who_name, ruler, day, how, weight, age, sex, alive}.
    bool submit_trial(int64_t actor_id, int64_t slot, int64_t settlement_id, int64_t verdict, int64_t side, int64_t amount, int64_t client_seq);
    String trial_check(int64_t actor_id, int64_t settlement_id, int64_t verdict, int64_t side, int64_t amount) const;
    Dictionary trial_state(int64_t settlement_id) const;
    // A player's place (OP_P_PLACE, SIM_CONTRACT §20.19; chronicle/src/places.cpp). action = PlaceAction (1 found, 2 state,
    // 3 rename, 4 give); args = its words without the name (core_tokens.h). Journaled like every player command.
    bool submit_place(int64_t actor_id, int64_t slot, int64_t place_id, int64_t action, const PackedInt64Array& args, const String& name, int64_t client_seq);
    String place_check(int64_t actor_id, int64_t place_id, int64_t action, const PackedInt64Array& args, const String& name) const;   // "ok" or why not
    Array place_rejections(int64_t since_index) const;
    Array get_places() const;
    // Plots against a ruler (OP_P_PLOT, SIM_CONTRACT §20.12; chronicle/src/players.cpp). Journaled like every player command.
    bool submit_plot(int64_t actor_id, int64_t slot, int64_t action, int64_t target_id, int64_t amount_cp, int64_t client_seq);
    Dictionary plot_check(int64_t actor_id, int64_t action, int64_t target_id, int64_t amount_cp) const;
    Dictionary plot_state(int64_t actor_id) const;
    Array plot_targets(int64_t actor_id, int64_t action, int64_t amount_cp) const;
    Array plot_people(int64_t actor_id) const;
    Array plot_friends(int64_t actor_id) const;
    Array plot_rejections(int64_t since_index) const;
    PackedStringArray plot_actions() const;
    // Succession by claim (OP_P_SEAT, SIM_CONTRACT §20.13; chronicle/src/players.cpp). Journaled like every player command.
    bool submit_succeed(int64_t actor_id, int64_t slot, const String& name, bool died, int64_t client_seq);   // OP_P_SUCCEED
    bool submit_seat(int64_t actor_id, int64_t slot, int64_t realm_id, int64_t claimant_id, int64_t cause_event, int64_t client_seq);
    Dictionary seat_check(int64_t actor_id, int64_t realm_id, int64_t claimant_id) const;
    Array seat_rejections(int64_t since_index) const;
    PackedStringArray directive_kinds() const;
    int64_t event_count() const;
    Array events_since(int64_t index, double min_importance, bool major_only) const;
    Array why(int64_t event_id) const;              // cause chain as text, newest first
    Array why_events(int64_t event_id) const;       // M4: structured cause chain
    bool worldline(int64_t event_id) const;         // M4 (§9.2): player-linked within 12 hops
    Dictionary get_summary() const;

    // M4 Living Valley views (SIM_CONTRACT v0.4 §6.4, §6.8, §6.11, §6.13, §11.4, §17.2)
    Ref<ChronicleView> view();
    Dictionary animal(int64_t animal_id) const;
    PackedInt64Array animals_at(int64_t place_id) const;
    PackedInt64Array animals_in_settlement(int64_t settlement_id) const;
    int64_t animal_head_seed(int64_t animal_id, int64_t head_index) const;
    Dictionary get_settlement_prices(int64_t settlement_id) const;
    Dictionary prices(int64_t settlement_id) const;
    Array get_active_caravans() const;
    Dictionary party(int64_t party_id) const;
    Array parties_near(Vector2i vpos, int64_t radius_vox) const;
    Array get_active_situations(int64_t settlement_id) const;
    Array get_all_situations(int64_t settlement_id) const;
    Dictionary situation(int64_t situation_id) const;
    Dictionary schedule_of(int64_t person_id, int64_t tick) const;

    // M4 Player Deed submission (journaled through P0 two-phase queue, §10.1, §17.3)
    bool submit_deed(const Dictionary& deed);

    // Map (cells of 16 m): biome/height raster, provinces, realm borders
    Vector2i map_size() const;
    int64_t world_size_vox() const;
    int64_t cell_vox() const;
    Ref<Image> render_map(int64_t mode) const;      // 0 political, 1 terrain, 2 provinces
    PackedByteArray biome_raster() const;
    PackedInt32Array province_raster() const;
    // Worldgen lane (docs/prod/worldgen/RECORDS.md section 1): every Map layer in one Dictionary, and one cell of it.
    Dictionary map_layers() const;
    Dictionary cell_at(int64_t x_vox, int64_t z_vox) const;

    // M3 content view (SIM_CONTRACT §17.2 `site_descriptor`; chronicle/src/sites.h): the SiteDescriptor of a
    // settlement (footprint, roads, plots, buildings with types/roles and per-building history). Ids are int.
    Dictionary get_site_descriptor(int64_t settlement_id) const;
    String get_site_descriptor_json(int64_t settlement_id) const;   // byte-identical to chronicle_cli --site <id> --json
    String get_site_plan_json(int64_t settlement_id) const;         // the descriptor's v2 `plan` alone ("null" on classic)
    // Worldgen / Cloud K & L pure read-only site & positioned-event views (RECORDS.md §4; world_sites.h).
    Array get_sites(const String& kind = String()) const;
    Array get_poi_events() const;
    Array get_fates(int64_t settlement_id, int64_t max_days) const;   // §20.15: thrones, fallen realms and plagues still remembered there
    bool is_living() const;                                            // politics.model or economy.model is living

    // Commands (journaled)
    bool nudge(int64_t target, int64_t trait, int64_t delta);   // target 0 => ruler of realm #1; <0 => ruler of realm #-target
    // Debug fire (host journal entry, OP_FIRE_IGNITE at the next tick), as chronicle_cli --ignite.
    bool debug_ignite(int64_t settlement_id, int64_t intensity, int64_t delay_hours);
    bool debug_declare_war(int64_t realm_id, int64_t on_realm_id);   // cloud U: journaled test setup (a war another ruler brings)
    Array envoys(int64_t actor_id) const;                     // cloud U: the courts a ruler may send to
    Array embassies(int64_t actor_id) const;                  // cloud U: those that wait for a ruler's answer
    Array court_embassies(int64_t actor_id) const;            // cloud W: those at the court of the ruler the actor serves
    Array war_calls(int64_t actor_id) const;                  // cloud U: calls to arms not yet answered
    bool set_road_weather(bool known, int64_t pass, const godot::String &why, double haul_loss, double host_loss);   // cloud WE, §20.18
    godot::Dictionary get_road_weather() const;
    bool road_over_mountain(int64_t from_id, int64_t to_id) const;
    bool debug_set_host_troops(int64_t army_id, int64_t troops);   // cloud U: journaled test setup (a stronger host)

protected:
    static void _bind_methods();

private:
    std::unique_ptr<ThreadPool> pool_;
    std::unique_ptr<chr::Chronicle> ch_;
    String err_, rule_report_;
    int threads_ = 4;
    bool ok() const { return ch_ && !ch_->world().settlements.empty(); }
    chr::Tick next_arrival() const;
};

// Read-only ChronicleView facade (SIM_CONTRACT v0.4 §17.2), returned by Chronicle.view().
class ChronicleView : public RefCounted {
    GDCLASS(ChronicleView, RefCounted)

public:
    ChronicleView() = default;
    ~ChronicleView() override = default;
    void bind_owner(const Ref<Chronicle>& owner) { owner_ = owner; }

    Dictionary animal(int64_t animal_id) const;
    PackedInt64Array animals_at(int64_t place_id) const;
    PackedInt64Array animals_in_settlement(int64_t settlement_id) const;
    int64_t animal_head_seed(int64_t animal_id, int64_t head_index) const;
    Dictionary prices(int64_t settlement_id) const;
    Dictionary get_settlement_prices(int64_t settlement_id) const;
    Array get_active_caravans() const;
    Dictionary party(int64_t party_id) const;
    Array parties_near(Vector2i vpos, int64_t radius_vox) const;
    Array get_active_situations(int64_t settlement_id) const;
    Array get_all_situations(int64_t settlement_id) const;
    Dictionary situation(int64_t situation_id) const;
    Dictionary schedule_of(int64_t person_id, int64_t tick) const;
    Array why(int64_t event_id) const;
    Array why_events(int64_t event_id) const;
    bool worldline(int64_t event_id) const;
    Dictionary site_descriptor(int64_t settlement_id) const;
    Dictionary get_site_descriptor(int64_t settlement_id) const;
    String get_site_descriptor_json(int64_t settlement_id) const;
    Array get_sites(const String& kind = String()) const;
    Array get_poi_events() const;
    Array get_fates(int64_t settlement_id, int64_t max_days) const;   // §20.15: thrones, fallen realms and plagues still remembered there

protected:
    static void _bind_methods();

private:
    Ref<Chronicle> owner_;
};

} // namespace godot
