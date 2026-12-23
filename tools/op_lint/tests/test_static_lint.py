"""static_lint on the shapes that crashed, and on their cures."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import static_lint  # noqa: E402

D = "static var _c := \"\"\nstatic var _m := Mutex.new()\n"


def bad(src, *reached):
    return [(n, s, w) for _, n, s, w in static_lint.judge(src.split("\n"), set(reached))]


def test_the_folder_every_worker_asked_for_first():
    src = D + "static func dir() -> String:\n\tif _c != \"\":\n\t\treturn _c\n\t_c = find()\n\treturn _c\n"
    assert bad(src, "dir") == [("dir", "_c", "is read")]
    assert bad(src, "other") == []


def test_a_look_before_the_lock_is_one_look_too_many():
    src = D + "static func dir() -> String:\n\tif _c == \"\":\n\t\t_m.lock()\n\t\t_c = find()\n\t\t_m.unlock()\n\treturn _c\n"
    assert bad(src, "dir") == [("dir", "_c", "is read")]


def test_under_the_lock():
    src = D + "static func dir() -> String:\n\t_m.lock()\n\tif _c == \"\":\n\t\t_c = find()\n\tvar o := _c\n\t_m.unlock()\n\treturn o\n"
    assert bad(src, "dir") == []


def test_every_way_to_fill():
    for w in ("_c = {}", "_c[k] = 1", "_c[k][2] += 1", "_c.append(3)", "_c[k].push_back(1)", "_c.clear()", "if a: _c = b"):
        assert bad(D + "static func f() -> void:\n\t%s\n" % w, "f") == [("f", "_c", "is written")], w
    for w in ("return _c == x", "var b := _c", "x._c = 3", "return _c[k] != 2", "g(_c)", "var s := \"_c = 1\"", "# _c = 1"):
        assert bad(D + "static func f() -> void:\n\t%s\n" % w, "f") == [], w


def test_called_with_the_lock_held():
    held = "static func _f_locked() -> void:\n\t_c = \"a\"\n"
    assert bad(D + held + "static func f() -> void:\n\t_m.lock()\n\t_f_locked()\n\t_m.unlock()\n", "f", "_f_locked") == []
    assert bad(D + held + "static func f() -> void:\n\t_f_locked()\n", "f", "_f_locked") == [("f", "_f_locked()", "is called without the lock")]


def test_filled_whole_then_read():
    src = D + "static func ensure() -> void:\n\t_m.lock()\n\t_c = \"a\"\n\t_m.unlock()\nstatic func f() -> String:\n\tensure()\n\treturn _c\n"
    assert bad(src, "ensure", "f") == []
    assert bad(src.replace("\tensure()\n\treturn _c", "\tensure()\n\t_c = \"b\""), "ensure", "f") == [("f", "_c", "is written")]


def test_only_the_lambda_is_the_workers():
    src = D + "static func go() -> void:\n\t_c = \"a\"\n\tvar t := start(func() -> void:\n\t\twork())\n\t_c = \"b\"\n"
    assert bad(src, "go:lambda") == []
    assert bad(src.replace("work()", "_c = \"x\""), "go:lambda") == [("go", "_c", "is written")]


def test_marked():
    src = "static var _c := 0      # op_lint: static ok, filled before the first worker\nstatic func f() -> void:\n\t_c = 1\n"
    assert bad(src, "f") == []
    assert bad(src.replace(", filled before the first worker", ""), "f") != []


def test_lambdas_the_reader_once_could_not_read():
    from gdparse import Parser
    comma = "func f() -> void:\n\tg(func(j: int) -> void:\n\t\tif j > 1:\n\t\t\th(j)\n\t\tk()\n\t\t, 6)\n\tlast()\n"
    two = ("func f() -> void:\n\tif a:\n\t\tprint([str(l.map(func(p: int) -> Array:\n\t\t\treturn [p])), str(l.map(func(r: int) -> Array:\n"
           "\t\t\treturn [r, 2]))])\n\tlast()\n")
    for src, n in ((comma, 2), (two, 2)):
        body = Parser("x.gd", src).file().funcs["f"].body
        assert len(body) == n and body[-1][0] == "expr", src
    assert len(Parser("x.gd", comma).file().funcs["f"].body[0][1][2][0][1].body) == 2      # the lambda's own two statements
