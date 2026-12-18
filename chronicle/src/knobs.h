// Resolved knob table (SIM_CONTRACT §13, CONFIG_SCHEMA §4-5).
// resolved = schema defaults <- preset chain (root first) <- --set overrides.
// Decimal text -> fx happens ONLY here (SIM_CONTRACT §3.3 crossing point 1), with integer math.
//
// Storage is a flat table indexed by KnobId (knob_ids.h, generated from the schema). Text keys are
// turned into ids once, at the config boundary (schema, presets, --set, the save header and the
// data-driven rule evaluator); systems only ever look knobs up by KnobId.
#pragma once
#include <string>
#include <vector>
#include "fixed.h"
#include "json.h"
#include "knob_ids.h"

namespace chr {
// round-half-even(decimal * 65536), saturating; accepts standard JSON exponents (e.g. 5e-1, 1E+2);
// exact integer/fixed-point arithmetic only. ok=false on malformed text.
fx parse_decimal_fx(const std::string& text, bool& ok);

class Knobs {
public:
    bool load(const std::string& schema_path, const std::string& preset_path,
              const std::vector<std::pair<std::string, std::string>>& sets, std::string& err);
    // Restore a resolved world table (save header: sorted key=json lines) on top of the schema.
    // player/machine knobs are not in a save (§13.1) and keep their schema defaults.
    bool load_resolved(const std::string& schema_path, const std::string& text, std::string& err);

    // Text key -> id (binary search over the generated key-sorted index). The only string lookup.
    static bool find(const std::string& key, KnobId& out);

    // Numeric value: numbers parse directly; enums map through the schema's values{} table;
    // bools are 0/1. Unparsable values return `fallback` and are recorded in missing().
    fx fixed(KnobId id, fx fallback) const;
    std::string option(KnobId id, const std::string& fallback) const;
    void int_range(KnobId id, i32& lo, i32& hi, i32 dlo, i32 dhi) const;
    bool set_contains(KnobId id, const std::string& item, bool fallback) const;
    const json::Value& raw(KnobId id) const { return values_[(u16)id]; }
    void set_raw(KnobId id, const json::Value& v) { values_[(u16)id] = v; }
    // For the data-driven rule evaluator (rules.cpp), whose expressions name knobs as text.
    const json::Value* raw_by_key(const std::string& key) const { KnobId id; return find(key, id) ? &raw(id) : nullptr; }
    const json::Value* enum_values(KnobId id) const { const json::Value& v = enum_values_[(u16)id]; return v.type == json::Value::Obj ? &v : nullptr; }

    std::string canonical_text() const;               // sorted key=value lines, scope world only (save header, KNOB)
    const std::vector<std::string>& missing() const { return missing_; }
    std::string preset_id;
    // <schema dir>/.. : where the registries live (data/biomes, data/cultures, data/structures). Not a knob.
    const std::string& data_dir() const { return data_dir_; }
private:
    std::string data_dir_;
    bool load_schema(const std::string& schema_path, std::string& err);
    bool assign(const std::string& key, const json::Value& v, std::string& err, bool from_preset = false, bool from_save = false);
    std::vector<json::Value> values_;                 // [kKnobCount]
    std::vector<json::Value> enum_values_;            // [kKnobCount] schema values{} (enums), else Null
    // Staged world knobs (schema `"staged": true`, CONFIG_SCHEMA §3): their line enters KNOB (and so the state
    // hash) only when the value differs from the schema default, so adding one moves no golden and an older
    // save (which lacks the line) still round-trips. staged_default_ holds the canonical default text.
    std::vector<std::string> staged_default_;        // [kKnobCount] canonical default of a staged knob, else ""
    std::vector<std::pair<std::string, std::string>> aliases_;                 // requested_aliases (rejected with hint)
    std::vector<std::string> biome_ids_;              // sorted biome registry ids (for biome_set / biome_registry weights)
    mutable std::vector<std::string> missing_;
    void note_missing(const std::string& k) const;
};
} // namespace chr
