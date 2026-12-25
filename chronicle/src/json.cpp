#include "json.h"
#include <algorithm>
#include <cctype>
#include <cstdio>

namespace chr::json {
const Value* Value::get(const std::string& key) const {
    for (auto& kv : o) if (kv.first == key) return &kv.second;
    return nullptr;
}

namespace {
struct Parser {
    const std::string& t; size_t i = 0; std::string err;
    explicit Parser(const std::string& s) : t(s) {}
    void ws() { while (i < t.size() && (t[i] == ' ' || t[i] == '\n' || t[i] == '\r' || t[i] == '\t')) ++i; }
    bool fail(const char* m) { if (err.empty()) err = std::string(m) + " at offset " + std::to_string(i); return false; }
    bool str(std::string& out) {
        if (t[i] != '"') return fail("expected string");
        ++i;
        while (i < t.size() && t[i] != '"') {
            char c = t[i++];
            if (c == '\\' && i < t.size()) {
                char e = t[i++];
                switch (e) {
                case 'n': out += '\n'; break; case 't': out += '\t'; break; case 'r': out += '\r'; break;
                case 'b': out += '\b'; break; case 'f': out += '\f'; break;
                case 'u': {                                   // keep BMP code points as UTF-8
                    if (i + 4 > t.size()) return fail("bad \\u");
                    unsigned cp = (unsigned)std::stoul(t.substr(i, 4), nullptr, 16); i += 4;
                    if (cp < 0x80) out += (char)cp;
                    else if (cp < 0x800) { out += (char)(0xC0 | (cp >> 6)); out += (char)(0x80 | (cp & 63)); }
                    else { out += (char)(0xE0 | (cp >> 12)); out += (char)(0x80 | ((cp >> 6) & 63)); out += (char)(0x80 | (cp & 63)); }
                    break;
                }
                default: out += e;
                }
            } else out += c;
        }
        if (i >= t.size()) return fail("unterminated string");
        ++i; return true;
    }
    bool val(Value& v) {
        ws();
        if (i >= t.size()) return fail("unexpected end");
        char c = t[i];
        if (c == '{') {
            v.type = Value::Obj; ++i; ws();
            if (t[i] == '}') { ++i; return true; }
            for (;;) {
                ws(); std::string k; if (!str(k)) return false;
                ws(); if (t[i] != ':') return fail("expected ':'"); ++i;
                Value x; if (!val(x)) return false;
                v.o.emplace_back(std::move(k), std::move(x));
                ws(); if (t[i] == ',') { ++i; continue; }
                if (t[i] == '}') { ++i; return true; }
                return fail("expected ',' or '}'");
            }
        }
        if (c == '[') {
            v.type = Value::Arr; ++i; ws();
            if (t[i] == ']') { ++i; return true; }
            for (;;) {
                Value x; if (!val(x)) return false;
                v.a.push_back(std::move(x));
                ws(); if (t[i] == ',') { ++i; continue; }
                if (t[i] == ']') { ++i; return true; }
                return fail("expected ',' or ']'");
            }
        }
        if (c == '"') { v.type = Value::Str; return str(v.s); }
        if (t.compare(i, 4, "true") == 0) { v.type = Value::Bool; v.b = true; i += 4; return true; }
        if (t.compare(i, 5, "false") == 0) { v.type = Value::Bool; v.b = false; i += 5; return true; }
        if (t.compare(i, 4, "null") == 0) { v.type = Value::Null; i += 4; return true; }
        size_t s = i;
        while (i < t.size() && (std::isdigit((unsigned char)t[i]) || t[i] == '-' || t[i] == '+' || t[i] == '.' || t[i] == 'e' || t[i] == 'E')) ++i;
        if (s == i) return fail("unexpected character");
        v.type = Value::Num; v.s = t.substr(s, i - s); return true;
    }
};
void canon(const Value& v, std::string& out) {
    switch (v.type) {
    case Value::Null: out += "null"; break;
    case Value::Bool: out += v.b ? "true" : "false"; break;
    case Value::Num: out += v.s; break;
    case Value::Str: out += '"'; out += v.s; out += '"'; break;
    case Value::Arr: out += '['; for (size_t k = 0; k < v.a.size(); ++k) { if (k) out += ','; canon(v.a[k], out); } out += ']'; break;
    case Value::Obj: {
        std::vector<const std::pair<std::string, Value>*> kv;
        for (auto& p : v.o) kv.push_back(&p);
        std::sort(kv.begin(), kv.end(), [](auto* a, auto* b) { return a->first < b->first; });
        out += '{';
        for (size_t k = 0; k < kv.size(); ++k) { if (k) out += ','; out += '"' + kv[k]->first + "\":"; canon(kv[k]->second, out); }
        out += '}'; break;
    }
    }
}
} // namespace

bool parse(const std::string& text, Value& out, std::string& err) {
    Parser p(text);
    if (!p.val(out)) { err = p.err; return false; }
    return true;
}
std::string canonical(const Value& v) { std::string s; canon(v, s); return s; }
bool read_file(const std::string& path, std::string& out) {
    FILE* f = std::fopen(path.c_str(), "rb");
    if (!f) return false;
    char buf[65536]; size_t n;
    while ((n = std::fread(buf, 1, sizeof buf, f)) > 0) out.append(buf, n);
    std::fclose(f);
    return true;
}
} // namespace chr::json
