import importlib.util
from pathlib import Path

_s = importlib.util.spec_from_file_location("shader_lint", Path(__file__).resolve().parents[1] / "shader_lint.py")
L = importlib.util.module_from_spec(_s)
_s.loader.exec_module(L)

INC = "// a\nfloat by_a_way(vec2 xz, float px) {\n\treturn 0.0;\n}\nuniform float wet : hint_range(0.0, 1.0) = 0.5;\nvarying vec3 at;\nconst int M_DIRT = 4;\n"
HEAD = 'shader_type spatial;\n#include "res://inc/a.gdshaderinc"\n'


def told(text, files=None):
    files = files or {"inc/a.gdshaderinc": INC}
    return L.doubles(text, "x/s.gdshader", files.get)


def test_a_whole_shader_is_quiet():
    assert told(HEAD + "uniform vec4 c : source_color = vec4(1.0, 1.0, 1.0, 1.0);\nvoid fragment() {\n\tfloat wet = 1.0;\n\tconst int M_DIRT = 1;\n}\n") == []


def test_the_fault_of_30_december():
    out = told(HEAD + "float by_a_way(vec2 where, float px) {\n\treturn 1.0;\n}\n")
    assert len(out) == 1 and "by_a_way(vec2, float)" in out[0] and "2 times" in out[0]


def test_each_other_kind_twice():
    for line in ["uniform float wet;", "varying vec3 at;", "varying flat vec3 at;", "const int M_DIRT = 4;", "const int A = 1, M_DIRT = 2;", "uniform vec4 wet[3];"]:
        assert len(told(HEAD + line + "\n")) == 1, line
    assert len(told("shader_type spatial;\nstruct P {\n\tfloat a;\n};\nstruct P {\n\tfloat b;\n};\n")) == 1
    assert len(told("shader_type spatial;\n#define N 3\n#define N 4\n")) == 1


def test_same_name_other_parameters_is_no_fault():
    assert told(HEAD + "float by_a_way(vec3 p) {\n\treturn 0.0;\n}\n") == []


def test_an_include_opened_twice_on_two_ways():
    files = {"inc/a.gdshaderinc": INC, "inc/b.gdshaderinc": '#include "a.gdshaderinc"\n'}
    assert len(told(HEAD + '#include "res://inc/b.gdshaderinc"\n', files)) == 4


def test_missing_and_circular_includes():
    assert "not there" in told('shader_type spatial;\n#include "res://inc/none.gdshaderinc"\n')[0]
    files = {"inc/a.gdshaderinc": '#include "res://inc/b.gdshaderinc"\n', "inc/b.gdshaderinc": '#include "res://inc/a.gdshaderinc"\n'}
    assert any("back to itself" in f for f in told(HEAD, files))


def test_comments_do_not_count():
    assert told(HEAD + "// float by_a_way(vec2 xz, float px) {\n/* uniform float wet; */\n") == []


def test_the_games_own_ground_shader_and_a_double_planted_in_it():
    game = Path(__file__).resolve().parents[3] / "game"
    name = "world/grammar/voxel_terrain.gdshader"
    read = lambda p: (game / p).read_text(encoding="utf-8") if (game / p).is_file() else None
    text = read(name)
    assert L.doubles(text, name, read) == []
    assert len(L.unit(text, name, read, [])) > 60
    assert len(L.doubles(text + "\nfloat by_a_way(vec2 xz, float px) {\n\treturn 0.0;\n}\n", name, read)) == 1


def test_the_fault_of_31_december():
    hid = "void fragment() {\n\tbool by_a_way = false;\n\tif (by_a_way) {\n\t\tALPHA = by_a_way(UV, 1.0);\n\t}\n}\n"
    out = told(HEAD + hid)
    assert len(out) == 1 and "by_a_way is a value and a function" in out[0]
    assert told(HEAD + hid.replace("by_a_way(UV, 1.0)", "1.0")) == []
    assert told(HEAD + hid.replace("bool by_a_way = false", "float b = by_a_way(UV, 2.0)").replace("(by_a_way)", "(b > 0.0)")) == []
    assert told(HEAD + "void fragment() {\n\tALPHA = by_a_way(UV, 1.0);\n\tif (ALPHA > 0.5) {\n\t\tfloat by_a_way = 1.0;\n\t}\n\tALPHA += by_a_way(UV, 2.0);\n}\n") == []      # only known in its own block
    game = Path(__file__).resolve().parents[3] / "game"
    name = "world/grammar/voxel_terrain.gdshader"
    read = lambda p: (game / p).read_text(encoding="utf-8") if (game / p).is_file() else None
    assert len(L.doubles(read(name).replace("bool bared = false;", "bool bare_skin = false;"), name, read)) == 1
