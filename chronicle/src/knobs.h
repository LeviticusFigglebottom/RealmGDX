// Resolved knob table (SIM_CONTRACT §13, CONFIG_SCHEMA §4-5).
// resolved = schema defaults <- preset chain (root first) <- --set overrides.
// Decimal text -> fx happens ONLY here (SIM_CONTRACT §3.3 crossing point 1), with integer math.
#pragma once
#include <map>
#include <string>
#include <vector>
#include "fixed.h"
#include "json.h"
#include "knob_ids.h"

namespace chr {
// round-half-even(digits * 65536 / 10^k), saturating; ok=false on malformed text.
fx parse_decimal_fx(const std::string& text, bool& ok);

class Knobs {
public:
    bool load(const std::string& schema_path, const std::string& preset_path,
              const std::vector<std::pair<std::string, std::string>>& sets, std::string& err);
    // Restore a resolved table (save header: sorted key=json lines) on top of the schema.
    bool load_resolved(const std::string& schema_path, const std::string& text, std::string& err);
    bool has(const std::string& key) const { return values_.count(key) != 0; }
    // Numeric value: numbers parse directly; enums map through the schema's values{} table;
    // bools are 0/1. A key absent from the schema returns `fallback` and is recorded in missing().
    fx fixed(const std::string& key, fx fallback) const;
    std::string option(const std::string& key, const std::string& fallback) const;
    void int_range(const std::string& key, i32& lo, i32& hi, i32 dlo, i32 dhi) const;
    bool set_contains(const std::string& key, const std::string& item, bool fallback) const;
    // Typed-id overloads (knob_ids.h, generated from schema.json): a key that is not in the schema
    // does not compile.
    fx fixed(KnobId id, fx fallback) const { return fixed(std::string(knob_key(id)), fallback); }
    std::string option(KnobId id, const std::string& fallback) const { return option(std::string(knob_key(id)), fallback); }
    void int_range(KnobId id, i32& lo, i32& hi, i32 dlo, i32 dhi) const { int_range(std::string(knob_key(id)), lo, hi, dlo, dhi); }
    bool set_contains(KnobId id, const std::string& item, bool fallback) const { return set_contains(std::string(knob_key(id)), item, fallback); }
    bool has(KnobId id) const { return has(std::string(knob_key(id))); }
    // Raw resolved value (nullptr if absent) and override, for the rule evaluator (rules.cpp).
    const json::Value* raw(const std::string& key) const { auto it = values_.find(key); return it == values_.end() ? nullptr : &it->second; }
    void set_raw(const std::string& key, const json::Value& v) { values_[key] = v; }
    std::string canonical_text() const;               // sorted key=value lines (save header, hash)
    const std::vector<std::string>& missing() const { return missing_; }
    std::string preset_id;
private:
    bool load_schema(const std::string& schema_path, std::string& err);
    std::map<std::string, json::Value> values_;
    std::map<std::string, json::Value> enum_values_;
    mutable std::vector<std::string> missing_;
    void note_missing(const std::string& k) const;
};
} // namespace chr
