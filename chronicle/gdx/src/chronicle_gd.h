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
    int64_t event_count() const;
    Array events_since(int64_t index, double min_importance, bool major_only) const;
    Array why(int64_t event_id) const;              // cause chain as text, newest first
    Dictionary get_summary() const;

    // Map (cells of 16 m): biome/height raster, provinces, realm borders
    Vector2i map_size() const;
    int64_t world_size_vox() const;
    int64_t cell_vox() const;
    Ref<Image> render_map(int64_t mode) const;      // 0 political, 1 terrain, 2 provinces
    PackedByteArray biome_raster() const;
    PackedInt32Array province_raster() const;

    // M3 content view (SIM_CONTRACT §17.2 `site_descriptor`; chronicle/src/sites.h): the SiteDescriptor of a
    // settlement (footprint, roads, plots, buildings with types/roles and per-building history). Ids are int.
    Dictionary get_site_descriptor(int64_t settlement_id) const;
    String get_site_descriptor_json(int64_t settlement_id) const;   // byte-identical to chronicle_cli --site <id> --json

    // Commands (journaled)
    bool nudge(int64_t target, int64_t trait, int64_t delta);   // target 0 => ruler of realm #1; <0 => ruler of realm #-target
    // Debug fire (host journal entry, OP_FIRE_IGNITE at the next tick), as chronicle_cli --ignite.
    bool debug_ignite(int64_t settlement_id, int64_t intensity, int64_t delay_hours);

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

} // namespace godot
