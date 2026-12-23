"""signal_fit: every fault here is planted and must be found; every sound line must pass; every doubt must be on the list."""
import os
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(os.path.dirname(HERE), "signal_fit.py")
API = os.path.join(HERE, "..", "..", "..", "gdx", "extension_api.json")
sys.path.insert(0, os.path.dirname(HERE))
import signal_fit  # noqa: E402

HEAD = "class_name Thing\nextends Node\nsignal gone(slot: int, id: int, row: Dictionary)\nsignal bare\nsignal said(text: String)\nvar cb: Callable = Callable()\n" \
       "func one(_a: int) -> void:\n\tpass\nfunc three(_a: int, _b: int, _c: Dictionary) -> void:\n\tpass\nfunc spare(_a: int, _b := 2) -> void:\n\tpass\n" \
       "func none() -> void:\n\tpass\nfunc word(_a: String) -> void:\n\tpass\nfunc node(_a: Node) -> void:\n\tpass\nfunc all_of(..._r: Array) -> void:\n\tpass\n"

FAULTS = {
    "asked for, and called by its name": ("class A:\n\tpass\nfunc f(a: A) -> Variant:\n\treturn a.later(1) if a.has_method(&\"later\") else {}", "what stands behind it never runs"),
    "asked for, and nothing called": ("func f(v: Variant) -> bool:\n\treturn v.has_method(\"later\")", "what stands behind it never runs"),
    "asked for, and nobody has it": ("func f(v: Variant) -> void:\n\tif v.has_method(&\"later\"):\n\t\tv.call(&\"later\", 1)", "what stands behind it never runs"),
    "the map's travel button": ("func f() -> void:\n\tgone.connect(one)", "one takes 1, is given 3"),
    "by a value of its class": ("func f(t: Thing) -> void:\n\tt.gone.connect(one)", "one takes 1, is given 3"),
    "Callable by name": ("func f() -> void:\n\tgone.connect(Callable(self, &\"one\"))", "one takes 1, is given 3"),
    "a function that is not there": ("func f() -> void:\n\tgone.connect(Callable(self, &\"onee\"))", "no function onee anywhere"),
    "Object.connect": ("func f() -> void:\n\tconnect(&\"gone\", one)", "one takes 1, is given 3"),
    "Object.connect to no signal": ("func f() -> void:\n\tconnect(&\"goen\", three)", "no signal goen anywhere"),
    "a bind too many": ("func f() -> void:\n\tgone.connect(three.bind(1))", "three takes 3, is given 4"),
    "an unbind too many": ("func f() -> void:\n\tgone.connect(three.unbind(1))", "three takes 3, is given 2"),
    "an engine signal": ("func f(b: Button) -> void:\n\tb.pressed.connect(one)", "one takes 1, is given 0"),
    "an engine signal's type": ("func f(b: Button) -> void:\n\tb.toggled.connect(node)", "bool into Node"),
    "a lambda": ("func f(b: Button) -> void:\n\tb.toggled.connect(func() -> void: pass)", "takes 0, is given 1"),
    "the bound value's type": ("func f(b: Button) -> void:\n\tb.pressed.connect(one.bind(\"x\"))", "String into int"),
    "what is given, not what is declared": ("func f() -> void:\n\tbare.connect(none)\nfunc g() -> void:\n\tbare.emit(4)", "none takes 0, is given 1"),
    "through a dictionary": ("func f() -> void:\n\tg({\"travel_callback\": Callable(self, &\"one\")})\nfunc g(ctx: Dictionary) -> void:\n\tvar c: Callable = ctx.get(\"travel_callback\", Callable())\n"
                             "\tif c.is_valid():\n\t\tc.call(1, 2, {})", "one takes 1, is given 3"),
    "through a parameter and a member": ("func f() -> void:\n\tset_cb(one)\nfunc set_cb(c: Callable) -> void:\n\tcb = c\nfunc g() -> void:\n\tcb.call(1, 2)", "one takes 1, is given 2"),
    "through new()": ("class Box:\n\tvar cb: Callable\n\tfunc _init(c: Callable) -> void:\n\t\tcb = c\n\tfunc go() -> void:\n\t\tcb.call()\nfunc f() -> Box:\n\treturn Box.new(one)", "one takes 1, is given 0"),
    "through what a function gives": ("func h() -> Callable:\n\treturn one\nfunc f() -> void:\n\tgone.connect(h())", "one takes 1, is given 3"),
    "through a variable": ("func f() -> void:\n\tvar c := one\n\tc.call()", "one takes 1, is given 0"),
    "call by name": ("func f() -> void:\n\tcall(&\"one\")", "one takes 1, is given 0"),
    "call by name, no such function": ("func f() -> void:\n\tcall(&\"onee\", 1)", "no function onee anywhere"),
    "call by name on anything": ("func f(v: Variant) -> void:\n\tv.call(&\"three\", 1)", "three takes 3, is given 1"),
    "call by name on anything, nobody has it": ("func f(v: Variant) -> void:\n\tv.call(&\"threee\", 1)", "no function of that name anywhere"),
    "call_deferred": ("func f(t: Thing) -> void:\n\tt.call_deferred(&\"word\")", "word takes 1, is given 0"),
    "callv": ("func f() -> void:\n\tcallv(&\"three\", [1, 2])", "three takes 3, is given 2"),
    "an engine function by name": ("func f(n: Node) -> void:\n\tn.call(&\"add_child\")", "add_child takes 1 to 3, is given 0"),
    "sort_custom": ("func f(l: Array) -> void:\n\tl.sort_custom(one)", "one takes 1, is given 2"),
    "tween_callback": ("func f(t: Tween) -> void:\n\tt.tween_callback(one)", "one takes 1, is given 0"),
    "a member's own value": ("var m: Callable = Callable(self, &\"one\")\nfunc f() -> void:\n\tm.call()", "one takes 1, is given 0"),
}
SOUND = {
    "as declared": "func f() -> void:\n\tgone.connect(three)",
    "a default": "func f(b: Button) -> void:\n\tb.toggled.connect(func(_on: bool, _x := 1) -> void: pass)\n\tspare(1)\n\tcall(&\"spare\", 1)",
    "bind and unbind": "func f(b: Button) -> void:\n\tb.pressed.connect(one.bind(2))\n\tgone.connect(one.unbind(2))\n\tgone.connect(none.unbind(3))\n\tb.toggled.connect(one.bind(3).unbind(1))",
    "flags": "func f(b: Button) -> void:\n\tb.pressed.connect(none, CONNECT_ONE_SHOT)",
    "all that is left": "func f() -> void:\n\tgone.connect(all_of)",
    "whole numbers into decimals": "func g(_x: float) -> void:\n\tpass\nfunc f() -> void:\n\tcall(&\"g\", 1)",
    "a word for a name": "func g(_x: StringName) -> void:\n\tpass\nfunc f() -> void:\n\tcall(&\"g\", \"x\")",
    "nothing for an object": "func f() -> void:\n\tcall(&\"node\", null)",
    "a child for its parent": "func f(b: Button) -> void:\n\tcall(&\"node\", b)",
    "asked for, the engine has it": "func f(v: Variant) -> void:\n\tif v.has_method(&\"queue_free\"):\n\t\tv.call(&\"queue_free\")",
    "asked for, our native class has it": "func f(v: Variant) -> void:\n\tif v.has_method(&\"get_realms\"):\n\t\tv.call(&\"get_realms\")",
    "asked for, a seam that says so": "func f(v: Variant) -> bool:\n\t# signal_fit: ok a mod may bring it\n\treturn v.has_method(&\"later\")",
    "asked for by a name worked out": "func f(v: Variant, n: StringName) -> bool:\n\treturn v.has_method(n)",
    "asked first": "class A:\n\tfunc later(_a: int) -> void:\n\t\tpass\nfunc f(v: Variant) -> void:\n\tif v.has_method(&\"later\"):\n\t\tv.call(&\"later\", 1)",
    "options set by name": "class Nav:\n\tvar on_close: Callable = Callable()\n\tfunc go() -> void:\n\t\ton_close.call()\nfunc f(o: Dictionary) -> void:\n\tvar n: Nav = Nav.new()\n\tfor k: String in o:\n\t\tn.set(k, o[k])\n"
                           "func g() -> void:\n\tf({on_close = none})\nfunc h(b: Dictionary) -> void:\n\tb[\"on_close\"].call(1, 2)",
    "a callable called with a word": "func f(c: Callable) -> void:\n\tc.call(\"x\")\nfunc g() -> void:\n\tf(word)",
    "a dictionary's callable": "func f() -> void:\n\tg({\"on_pick\": one})\nfunc g(d: Dictionary) -> void:\n\t(d[\"on_pick\"] as Callable).call(3)",
    "said to be right": "func f() -> void:\n\t# signal_fit: ok the emitter unbinds two\n\tgone.connect(one)",
    "a shadowed name": "func f() -> void:\n\tif true:\n\t\tvar c := one\n\t\tc.call(1)\n\tvar c := none\n\tc.call()",
}
DOUBTS = {
    "nobody knows who": ("func f(v: Variant) -> void:\n\tv.call(&\"pick\", 1)\nclass A:\n\tfunc pick(_a: int) -> void:\n\t\tpass\nclass B:\n\tfunc pick() -> void:\n\t\tpass", "by its name some functions fit"),
    "into a list": ("func f() -> Array:\n\treturn [one]", "put into a list"),
    "from outside": ("func f(c: Callable) -> void:\n\tc.call()", "whose maker I cannot find"),
    "a name that is worked out": ("func f(n: String) -> void:\n\tcall(n + \"_x\", 1)", "name is worked out"),
    "a key used twice": ("func f() -> void:\n\tg({\"fn\": one})\nfunc g(d: Dictionary) -> void:\n\td[\"fn\"].call(1)\nfunc h(d: Dictionary) -> void:\n\td[\"fn\"].call(1, 2)", "some callables under that key"),
    "a plain list into a typed one": ("func g(_x: Array[int]) -> void:\n\tpass\nfunc f(l: Array) -> void:\n\tcall(&\"g\", l)", "only known in play"),
}


def look(tmp_path, body):
    (tmp_path / "thing.gd").write_text(HEAD + body + "\n", encoding="utf-8")
    w, _fit, faults, unsure = signal_fit.scan(str(tmp_path), API)
    assert not w.errors, w.errors
    return faults, unsure


@pytest.mark.parametrize("name", FAULTS)
def test_planted_fault_is_found(tmp_path, name):
    body, want = FAULTS[name]
    faults, unsure = look(tmp_path, body)
    assert len(faults) == 1 and want in faults[0][1], (faults, unsure)


@pytest.mark.parametrize("name", SOUND)
def test_sound_line_passes(tmp_path, name):
    faults, _unsure = look(tmp_path, SOUND[name])
    assert faults == []


@pytest.mark.parametrize("name", DOUBTS)
def test_doubt_is_listed(tmp_path, name):
    body, want = DOUBTS[name]
    faults, unsure = look(tmp_path, body)
    assert faults == [] and any(want in u[1] for u in unsure), (faults, unsure)


def test_a_function_only_a_test_has_is_nobodys(tmp_path):
    (tmp_path / "tests").mkdir()
    (tmp_path / "tests" / "stub.gd").write_text(
        "extends Node\nfunc later(_a: int) -> void:\n\tpass\nfunc g(v: Variant) -> bool:\n\treturn v.has_method(&\"not_yet\")\n", encoding="utf-8")
    faults, _unsure = look(tmp_path, "func f(v: Variant) -> void:\n\tif v.has_method(&\"later\"):\n\t\tv.call(&\"later\", 1)")
    assert len(faults) == 1 and "only a test has it" in faults[0][1], faults


SCENE = '[gd_scene format=3]\n[ext_resource type="Script" path="res://thing.gd" id="1"]\n[node name="T" type="Node"]\nscript = ExtResource("1")\n' \
        '[node name="B" type="Button" parent="."]\n[connection signal="pressed" from="B" to="." method="%s"%s]\n'


@pytest.mark.parametrize("method,more,bad", [("one", "", "one takes 1, is given 0"), ("gone_away", "", "no function gone_away"), ("none", "", None), ("one", " binds= [3]", None)])
def test_scene_connections(tmp_path, method, more, bad):
    (tmp_path / "s.tscn").write_text(SCENE % (method, more), encoding="utf-8")
    faults, _unsure = look(tmp_path, "")
    assert ([] if bad is None else [bad]) == [bad for f in faults if bad in f[1]] and len(faults) == (bad is not None), faults


def test_the_tool_fails_on_a_fault(tmp_path):
    (tmp_path / "thing.gd").write_text(HEAD + FAULTS["the map's travel button"][0] + "\n", encoding="utf-8")
    r = subprocess.run([sys.executable, "-I", "-B", TOOL, "--root", str(tmp_path), "--api", API], capture_output=True, text=True, check=False)
    assert r.returncode == 1 and "FAIL" in r.stdout, r.stdout + r.stderr
