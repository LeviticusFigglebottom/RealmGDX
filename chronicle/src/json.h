// Minimal JSON reader for config files (CONFIG_SCHEMA §1). Numbers are kept as their decimal TEXT
// so knobs can be converted to fixed point with integer arithmetic only (SIM_CONTRACT §3.3).
#pragma once
#include <string>
#include <utility>
#include <vector>

namespace chr::json {
struct Value {
    enum Type { Null, Bool, Num, Str, Arr, Obj } type = Null;
    bool b = false;
    std::string s;                                      // Num: decimal text; Str: the string
    std::vector<Value> a;
    std::vector<std::pair<std::string, Value>> o;       // insertion order kept
    const Value* get(const std::string& key) const;
};
bool parse(const std::string& text, Value& out, std::string& err);
std::string canonical(const Value& v);                  // compact, object keys sorted
bool read_file(const std::string& path, std::string& out);
} // namespace chr::json
