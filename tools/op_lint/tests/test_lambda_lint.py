import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import lambda_lint  # noqa: E402

API = {"classes": [
    {"name": "Object", "methods": [{"name": "get_class"}]},
    {"name": "RefCounted", "inherits": "Object"},
    {"name": "Node", "inherits": "Object", "methods": [{"name": "get_viewport"}], "properties": [{"name": "owner"}]},
]}
HEAD = "extends %s\nstatic var shared: Array = []\nvar mine: Array = []\nvar fn: Callable\nvar hp := 3\nfunc hurt() -> int:\n\treturn 1\nfunc go(c: Object) -> void:\n"


def found(tmp_path, body, base="Node", more=()):
    g = tmp_path / "game"
    g.mkdir(exist_ok=True)
    api = tmp_path / "api.json"
    api.write_text(json.dumps(API), encoding="utf-8")
    (g / "a.gd").write_text(HEAD % base + body, encoding="utf-8")
    for name, src in more:
        (g / name).write_text(src, encoding="utf-8")
    return [r[1:] for r in lambda_lint.sweep(str(g), str(api)).get("a.gd", [])]


def test_what_keeps_it(tmp_path):
    for line, to in [("c.fn = func() -> int: return hp", "c"), ("c.by[&\"x\"] = func() -> int: return hp", "c"),
                     ("(c as Node).fn = func() -> int: return hp", "(c as Node)"), ("c.lock.add_provider(func() -> int: return hp)", "c.lock"),
                     ("c.list.append(func() -> int: return hp)", "c.list"), ("c.register(&\"x\", func() -> int: return hp)", "c"),
                     ("shared.append(func() -> int: return hp)", "static shared")]:
        assert found(tmp_path, "\t%s\n" % line) == [(to, "hp")], line


def test_what_may_be(tmp_path):
    for line in ["c.fn = hurt", "fn = func() -> int: return hp", "self.fn = func() -> int: return hp", "mine.append(func() -> int: return hp)",
                 "c.fn = func(hp: int) -> int: return hp", "c.fn = func() -> int: return 1", "mine.sort_custom(func(a, b): return hp < a)",
                 "c.fn = func() -> Dictionary: return {hp = 1}", "c.fn = func() -> int: return c.hp", "c.fn = func() -> String: return \"hp\" # hp",
                 "var l := []\n\tl.append(func() -> int: return hp)"]:
        assert found(tmp_path, "\t%s\n" % line) == [], line


def test_ways_to_use_the_owner(tmp_path):
    for body, used in [("return self", "self"), ("return hurt()", "hurt"), ("return get_viewport()", "get_viewport"), ("return get_class()", "get_class")]:
        assert found(tmp_path, "\tc.fn = func(): %s\n" % body) == [("c", used)]
    assert found(tmp_path, "\tc.fn = func() -> void:\n\t\tvar x := 1\n\t\thp = x\n\tprint(hp)\n") == [("c", "hp")]
    assert found(tmp_path, "\tc.fn = func() -> void:\n\t\tprint(1)\n\tprint(hp)\n") == []           # its own lines only


def test_the_owner(tmp_path):
    body = "\tc.fn = func() -> int: return hp\n"
    assert found(tmp_path, body, "RefCounted") == []
    kid = [("base.gd", "\ufeffclass_name Base\nextends Node\nvar above := 1\n")]                  # a byte order mark before it
    assert found(tmp_path, body, "Base", kid) == [("c", "hp")]
    assert found(tmp_path, "\tc.fn = func() -> int: return above\n", "Base", kid) == [("c", "above")]


def test_only_more_fails(tmp_path):
    found(tmp_path, "\tc.fn = func() -> int: return hp\n")
    base = tmp_path / "base.json"
    args = (str(tmp_path / "game"), str(tmp_path / "api.json"), str(base))
    base.write_text('{"a.gd": 1}', encoding="utf-8")
    assert lambda_lint.check(*args) == []
    base.write_text("{}", encoding="utf-8")
    assert len(lambda_lint.check(*args)) == 1


def test_the_game():
    r = subprocess.run([sys.executable, "-B", os.path.join(os.path.dirname(HERE), "lambda_lint.py")], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout
