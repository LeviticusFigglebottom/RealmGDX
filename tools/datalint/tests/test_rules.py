"""One negative (clean tree) and one or more positive cases per rule.

Each case in fixtures/cases/<RULE>.json patches the clean fixture tree and lists the findings it must produce
as [rule, severity, text that must appear in the subject or message]. An empty list is a negative case: the
patch is legal and the rule must stay silent.
"""
import os

import pytest

from conftest import CASES, lint, load_cases

ALL_RULES = sorted(os.path.splitext(n)[0] for n in os.listdir(CASES))


def test_clean_fixture_has_no_findings(tree):
    findings = lint(tree())
    assert findings == [], "\n".join(f"{f.rule} {f.file}: {f.message}" for f in findings)


@pytest.mark.parametrize("rule", ALL_RULES)
def test_rule_negative_on_clean_tree(tree, rule):
    assert [f for f in lint(tree(), {rule}) if f.rule == rule] == []


@pytest.mark.parametrize("rule,case", load_cases())
def test_rule_case(tree, rule, case):
    findings = lint(tree(case))
    mine = [f for f in findings if f.rule == rule]
    if not case["expect"]:
        assert mine == [], "\n".join(f"{f.severity} {f.subject}: {f.message}" for f in mine)
        return
    for exp_rule, sev, *text in case["expect"]:
        hits = [f for f in findings if f.rule == exp_rule and f.severity == sev
                and (not text or text[0] in f.subject or text[0] in f.message)]
        assert hits, (f"expected {exp_rule}/{sev} {text} in:\n"
                      + "\n".join(f"{f.rule}/{f.severity} {f.subject}: {f.message}" for f in findings))


def test_every_rule_has_a_positive_case():
    import json
    for rule in ALL_RULES:
        with open(os.path.join(CASES, f"{rule}.json"), encoding="utf-8") as f:
            cases = json.load(f)["cases"]
        assert any(c["expect"] for c in cases), rule
