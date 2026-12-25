// Config validation rules (CONFIG_SCHEMA §7, M1 task S14): the C++ evaluator for schema.json -> rules[].
// Grammar: {"all":[c..]} | {"any":[c..]} | {"not":c} | leaf {"k":key,"op":op,"v":value}, op in
// == != < <= > >= in contains; k/v may name a knob, "<int_range knob>.min|.max" or a "$derived" value.
// Numbers are Q47.16 (no floats: SIM_CONTRACT §3.3). The Python twin is chronicle/tools/rules_ref.py;
// tests/rules.sh checks that both give the same hits for every preset, example and a knob sweep.
#pragma once
#include <string>
#include <utility>
#include <vector>
#include "fixed.h"

namespace chr {
class Knobs;

struct RuleHit {
    std::string id, severity, message;
    std::string action;              // "suggest k=v, ...", "auto <name>: k a -> b" or ""
};
struct RuleReport {
    std::vector<RuleHit> hits;       // in schema order
    std::vector<std::pair<std::string, fxl>> derived;   // every $derived value that was computed
    int errors = 0, warnings = 0, infos = 0, adjusts = 0;
};

// Evaluate every rule against the resolved knobs. With apply_adjust, rules of severity "adjust"
// apply their named auto fix to `k` (recorded in the hit's action). The biome registry is read
// from <schema dir>/../biomes. Returns false (err set) only if the schema or registry is unreadable.
bool evaluate_rules(Knobs& k, const std::string& schema_path, bool apply_adjust, RuleReport& out, std::string& err);
std::string format_rule_report(const RuleReport& r);   // one line per hit + a totals line
} // namespace chr
