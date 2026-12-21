"""Unit tests for tools/l10n_lint/l10n_lint.py (G-35 localisation lint)."""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL_DIR = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL_DIR))
if TOOL_DIR not in sys.path:
    sys.path.insert(0, TOOL_DIR)

import l10n_lint as ll  # noqa: E402


def _write_table(directory: str, locale: str, strings: dict, **extra) -> str:
    os.makedirs(directory, exist_ok=True)
    payload = {
        "format": ll.FORMAT_ID,
        "schema_version": 1,
        "locale": locale,
        "display_name": locale.upper(),
        "direction": "ltr",
        "plural_forms": ["one", "other"],
        "strings": strings,
    }
    payload.update(extra)
    path = os.path.join(directory, f"{locale}_ui.json")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(payload, fh, indent=2)
    return path


def test_repo_en_table_and_models_clean():
    summary, findings = ll.audit(REPO, ["game/ui/strings"], ["game/ui/models"])
    errs = [f for f in findings if f.severity == "error"]
    assert summary["en_keys"] >= 700
    assert summary["callsites_checked"] >= 50
    assert errs == [], f"Unexpected l10n_lint errors: {errs}"


def test_placeholder_extraction_and_escapes():
    names, errs = ll.extract_placeholders("Hello {name}, {{escaped}} {count}!")
    assert names == {"name", "count"}
    assert errs == []

    _, errs_bad = ll.extract_placeholders("Broken {unclosed")
    assert errs_bad

    _, errs_stray = ll.extract_placeholders("Stray } brace")
    assert errs_stray

    _, errs_inv = ll.extract_placeholders("Bad {UPPER}")
    assert errs_inv


def test_catches_bom_dup_keys_and_jargon(tmp_path):
    sdir = tmp_path / "strings"
    sdir.mkdir()
    raw = '\ufeff{"format":"realm-ui-strings/1","schema_version":1,"locale":"en","display_name":"EN","direction":"ltr","strings":{"a.b":"TODO fix","a.b":"second"}}'
    (sdir / "en_ui.json").write_bytes(raw.encode("utf-8"))
    summary, findings = ll.audit(str(tmp_path), [str(sdir)], [])
    rules = {f.rule for f in findings}
    assert "L001" in rules
    assert "L002" in rules
    assert summary["errors"] >= 2


def test_catches_jargon_and_missing_plural_form(tmp_path):
    sdir = str(tmp_path / "strings")
    _write_table(
        sdir,
        "en",
        {
            "ok.line": "Opened vault door.",
            "bad.toast": "Opened alchemy overlay.",
            "bad.plural": {"one": "1 coin"},
        },
    )
    _, findings = ll.audit(str(tmp_path), [sdir], [])
    rules = {f.rule for f in findings}
    assert "L005" in rules
    assert "L006" in rules


def test_non_en_parity_and_placeholder_mismatch(tmp_path):
    sdir = str(tmp_path / "strings")
    _write_table(sdir, "en", {"hud.gold": "{amount} coins", "hud.day": {"one": "{n} day", "other": "{n} days"}})
    _write_table(
        sdir,
        "fr",
        {
            "hud.gold": "{wrong} pieces",
            "hud.day": "not a plural dict",
            "hud.extra_only_in_fr": "oops",
        },
    )
    _, findings = ll.audit(str(tmp_path), [sdir], [])
    l007 = [f for f in findings if f.rule == "L007"]
    assert len(l007) == 3


def test_gd_callsite_checker_catches_missing_and_non_plural(tmp_path):
    sdir = str(tmp_path / "strings")
    gdir = tmp_path / "models"
    gdir.mkdir()
    _write_table(sdir, "en", {"ok.title": "Title", "ok.items": {"one": "{n} item", "other": "{n} items"}})
    (gdir / "sample_model.gd").write_text(
        'func f():\n\tvar a = t("ok.title")\n\tvar b = tp("ok.items", 2)\n\tvar c = t("missing.key")\n\tvar d = tp("ok.title", 2)\n',
        encoding="utf-8",
    )
    summary, findings = ll.audit(str(tmp_path), [sdir], [str(gdir)])
    assert summary["callsites_checked"] == 4
    l008 = [f for f in findings if f.rule == "L008"]
    assert len(l008) == 2
